class_name CombatSim
extends RefCounted
## Pure combat rules (DESIGN.md §5.2). No nodes, no rendering. Handles seeded
## crit/evasion, block, poison/miss statuses, zigzag movement, and the
## combat/turn-start hooks + active abilities.

static func facing_to_vec(facing: int) -> Vector2i:
	match facing:
		Enums.Facing.NORTH: return Vector2i(0, -1)
		Enums.Facing.EAST: return Vector2i(1, 0)
		Enums.Facing.SOUTH: return Vector2i(0, 1)
		Enums.Facing.WEST: return Vector2i(-1, 0)
	return Vector2i.ZERO


static func vec_to_facing(v: Vector2i) -> int:
	if v == Vector2i(0, -1): return Enums.Facing.NORTH
	if v == Vector2i(1, 0): return Enums.Facing.EAST
	if v == Vector2i(0, 1): return Enums.Facing.SOUTH
	return Enums.Facing.WEST


static func resolve_intent(state: CombatState, unit: CombatUnit, facing: int) -> Array:
	var events: Array = []
	unit.facing = facing
	var target_cell: Vector2i = unit.cell + facing_to_vec(facing)
	var occupant: CombatUnit = state.unit_at(target_cell)

	if occupant != null and occupant != unit:
		events.append_array(_strike(state, unit, occupant))
	else:
		events.append_array(_move(state, unit, facing))
	return events


# ---- strike resolution ----
static func _strike(state: CombatState, unit: CombatUnit, occupant: CombatUnit) -> Array:
	var events: Array = []
	# evasion (seeded)
	if state.rng != null and state.rng.randf() < occupant.stats.evasion_chance():
		events.append({ "type": "dodge", "attacker": unit.team, "defender": occupant.team })
		return events
	# block charge negates the hit
	if _consume_block(occupant):
		events.append({ "type": "block", "defender": occupant.team })
		return events
	# damage (+ seeded crit)
	var dmg: int = max(Balance.MIN_HIT_DAMAGE, unit.stats.attack - occupant.stats.defense)
	var crit: bool = false
	if state.rng != null and state.rng.randf() < unit.stats.crit_chance():
		dmg = int(round(float(dmg) * unit.stats.crit_multiplier()))
		crit = true
	occupant.health -= dmg
	events.append({
		"type": "strike", "attacker": unit.team, "defender": occupant.team,
		"damage": dmg, "defender_hp": occupant.health, "crit": crit,
	})
	if not occupant.is_alive():
		events.append({ "type": "death", "unit": occupant.team })
		return events
	# ON_HIT_DEALT effects (poison) fire only on a landed, non-lethal hit
	for e in unit.effects:
		if e.hook == Enums.EffectHook.ON_HIT_DEALT:
			events.append_array(e.on_event({ "state": state, "self_unit": unit, "other_unit": occupant }))
	# Miss reflect: landing a hit while cursed removes it and reflects (n+1)
	events.append_array(_resolve_miss_reflect(unit, occupant))
	return events


static func _resolve_miss_reflect(attacker: CombatUnit, victim: CombatUnit) -> Array:
	for s in attacker.statuses:
		if s.kind == Enums.StatusKind.MISS:
			attacker.statuses.erase(s)
			victim.statuses.append(StatusEffect.poison(s.magnitude + 1, s.turns_left if s.turns_left > 0 else 2))
			return [{ "type": "miss_reflected", "from": attacker.team, "to": victim.team }]
	return []


# ---- movement (with zigzag) ----
static func _move(state: CombatState, unit: CombatUnit, facing: int) -> Array:
	var fwd: Vector2i = facing_to_vec(facing)
	if unit.stats.movement_style == Enums.MovementStyle.ZIGZAG:
		var lateral: Vector2i = Vector2i(fwd.y, fwd.x)
		var side: int = 1
		if state.rng != null and state.rng.randf() < 0.5:
			side = -1
		var diag: Vector2i = unit.cell + fwd + lateral * side
		var dest: Vector2i = diag + fwd
		if state.in_bounds(diag) and state.unit_at(diag) == null \
				and state.in_bounds(dest) and state.unit_at(dest) == null:
			unit.cell = dest
			return [{ "type": "move", "unit": unit.team, "to": dest, "zigzag": true }]
		# fall through to a normal step if the zigzag path is blocked

	var target: Vector2i = unit.cell + fwd
	if state.in_bounds(target) and state.unit_at(target) == null:
		unit.cell = target
		return [{ "type": "move", "unit": unit.team, "to": target }]
	return [{ "type": "bump", "unit": unit.team }]


# ---- lifecycle ----
static func process_combat_start(state: CombatState, run = null) -> Array:
	var events: Array = []
	for u in state.units:
		for e in u.effects:
			if e.hook == Enums.EffectHook.ON_COMBAT_START:
				events.append_array(e.on_event({
					"state": state, "self_unit": u,
					"other_unit": state.first_other(u), "run": run,
				}))
	return events


static func process_turn_start(state: CombatState, unit: CombatUnit) -> Array:
	var events: Array = []
	var survivors: Array = []
	for s in unit.statuses:
		if s.kind == Enums.StatusKind.POISON or s.kind == Enums.StatusKind.MISS:
			unit.health -= s.magnitude
			s.turns_left -= 1
			var tag: String = "poison_tick" if s.kind == Enums.StatusKind.POISON else "miss_tick"
			events.append({ "type": tag, "unit": unit.team, "damage": s.magnitude, "hp": unit.health })
			if s.turns_left > 0:
				survivors.append(s)
		else:
			survivors.append(s)
	unit.statuses = survivors
	if not unit.is_alive():
		events.append({ "type": "death", "unit": unit.team })
	return events


## Invoke an ACTIVE ability for the player (from the ability bar).
static func activate(state: CombatState, unit: CombatUnit, effect: CardEffect) -> Array:
	return effect.activate({ "state": state, "self_unit": unit, "other_unit": state.first_other(unit) })


## Is combat over? Returns the winning team, or -1 if still going.
static func winner(state: CombatState) -> int:
	var alive: Array = state.living_units()
	if alive.size() == 1:
		return alive[0].team
	return -1


static func _consume_block(unit: CombatUnit) -> bool:
	for s in unit.statuses:
		if s.kind == Enums.StatusKind.BLOCK and s.magnitude > 0:
			s.magnitude -= 1
			if s.magnitude <= 0:
				unit.statuses.erase(s)
			return true
	return false
