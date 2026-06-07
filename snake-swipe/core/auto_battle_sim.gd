class_name AutoBattleSim
extends RefCounted
## Pure fixed-tick auto-chess rules. No scene nodes or rendering.

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0),
]


static func step(state) -> Array:
	var events: Array = []
	state.tick += 1
	for unit in state.living_units():
		if not unit.is_alive():
			continue
		if unit.unit_class() == Enums.UnitClass.PRIEST:
			events.append_array(_step_priest(state, unit))
		else:
			events.append_array(_step_combat_unit(state, unit))
	return events


static func winner(state) -> int:
	var player_alive: bool = not state.living_units_for_team(Enums.Team.PLAYER).is_empty()
	var enemy_alive: bool = not state.living_units_for_team(Enums.Team.ENEMY).is_empty()
	if player_alive and not enemy_alive:
		return Enums.Team.PLAYER
	if enemy_alive and not player_alive:
		return Enums.Team.ENEMY
	return -1


static func play_card(state, card_instance, _target = null) -> Array:
	if card_instance == null or card_instance.card == null or card_instance.played:
		return []
	card_instance.played = true
	var card: Card = card_instance.card
	var actor_team: int = card_instance.owner_team
	var events: Array = []
	var id_text: String = String(card.id)
	if id_text.contains("heal") or id_text.contains("spring") or id_text.contains("shed"):
		var ally = _lowest_damaged_ally_any_range(state, actor_team)
		if ally != null:
			ally.health = min(ally.max_health, ally.health + 3)
			events.append({ "type": "card_heal", "card": card.id, "unit": ally.team, "hp": ally.health })
	elif id_text.contains("miss") or id_text.contains("boot") or id_text.contains("curse"):
		var victim = _nearest_unit_for_curse(state, actor_team)
		if victim != null:
			victim.health -= 2
			events.append({ "type": "card_curse", "card": card.id, "unit": victim.team, "hp": victim.health })
			if not victim.is_alive():
				events.append({ "type": "auto_death", "unit": victim.team })
	else:
		var source = _first_living_for_team(state, actor_team)
		var enemy = _nearest_enemy(state, source) if source != null else null
		if enemy != null:
			enemy.health -= max(1, min(4, card.weight))
			events.append({ "type": "card_damage", "card": card.id, "unit": enemy.team, "hp": enemy.health })
			if not enemy.is_alive():
				events.append({ "type": "auto_death", "unit": enemy.team })
	return events


static func apply_start_synergies(state) -> Array:
	var events: Array = []
	for team in [Enums.Team.PLAYER, Enums.Team.ENEMY]:
		var units: Array = state.living_units_for_team(team)
		if _class_count(units, Enums.UnitClass.WARRIOR) >= 2:
			for unit in units:
				if unit.unit_class() == Enums.UnitClass.WARRIOR:
					unit.shield += 1
					events.append({ "type": "synergy_shield", "unit": unit.team, "shield": unit.shield })
	return events


static func poison_duration_for_team(state, team: int, base_duration: int) -> int:
	var snakes: int = 0
	for unit in state.living_units_for_team(team):
		if unit.race() == Enums.Race.SNAKE:
			snakes += 1
	return base_duration + (1 if snakes >= 2 else 0)


static func _step_combat_unit(state, unit) -> Array:
	var events: Array = []
	var target = _nearest_enemy(state, unit)
	if target == null:
		return events
	var dist: int = _manhattan(unit.cell, target.cell)
	if dist <= unit.range and state.tick >= unit.attack_ready_tick:
		events.append_array(_damage(unit, target, unit.attack, state.tick))
	elif dist > unit.range and state.tick >= unit.move_ready_tick:
		var next_cell: Vector2i = _next_step_toward(state, unit, target.cell)
		if next_cell != unit.cell:
			unit.cell = next_cell
			unit.move_ready_tick = state.tick + unit.move_cooldown
			events.append({ "type": "auto_move", "unit": unit.team, "to": unit.cell })
	return events


static func _step_priest(state, unit) -> Array:
	var events: Array = []
	var ally = _lowest_damaged_ally_in_range(state, unit)
	if ally != null and state.tick >= unit.attack_ready_tick:
		var amount: int = max(1, unit.attack + 1)
		ally.health = min(ally.max_health, ally.health + amount)
		unit.attack_ready_tick = state.tick + unit.attack_cooldown
		events.append({
			"type": "auto_heal", "healer": unit.team, "target": ally.team,
			"amount": amount, "hp": ally.health,
		})
		return events

	var target = _nearest_enemy(state, unit)
	if target == null:
		return events
	var dist: int = _manhattan(unit.cell, target.cell)
	if dist <= unit.range and state.tick >= unit.attack_ready_tick:
		events.append_array(_damage(unit, target, max(1, unit.attack), state.tick))
	elif dist > unit.range and state.tick >= unit.move_ready_tick:
		var next_cell: Vector2i = _next_step_toward(state, unit, target.cell)
		if next_cell != unit.cell:
			unit.cell = next_cell
			unit.move_ready_tick = state.tick + unit.move_cooldown
			events.append({ "type": "auto_move", "unit": unit.team, "to": unit.cell })
	return events


static func _damage(attacker, defender, amount: int, tick: int) -> Array:
	var dealt: int = max(1, amount - defender.defense)
	if defender.shield > 0:
		var blocked: int = min(defender.shield, dealt)
		defender.shield -= blocked
		dealt -= blocked
	if dealt > 0:
		defender.health -= dealt
	attacker.attack_ready_tick = tick + attacker.attack_cooldown
	var events: Array = [{
		"type": "auto_attack",
		"attacker": attacker.team,
		"defender": defender.team,
		"damage": dealt,
		"defender_hp": defender.health,
	}]
	if not defender.is_alive():
		events.append({ "type": "auto_death", "unit": defender.team })
	return events


static func _nearest_enemy(state, unit):
	var best = null
	var best_dist: int = 999999
	for other in state.living_units():
		if other.team == unit.team:
			continue
		var dist: int = _manhattan(unit.cell, other.cell)
		if dist < best_dist:
			best = other
			best_dist = dist
	return best


static func _class_count(units: Array, unit_class: int) -> int:
	var count: int = 0
	for unit in units:
		if unit.unit_class() == unit_class:
			count += 1
	return count


static func _lowest_damaged_ally_in_range(state, unit):
	var best = null
	var best_hp: int = 999999
	for other in state.living_units():
		if other.team != unit.team or other == unit:
			continue
		if other.health >= other.max_health:
			continue
		if _manhattan(unit.cell, other.cell) > unit.range:
			continue
		if other.health < best_hp:
			best = other
			best_hp = other.health
	return best


static func _lowest_damaged_ally_any_range(state, team: int):
	var best = null
	var best_hp: int = 999999
	for unit in state.living_units_for_team(team):
		if unit.health >= unit.max_health:
			continue
		if unit.health < best_hp:
			best = unit
			best_hp = unit.health
	return best


static func _first_living_for_team(state, team: int):
	var units: Array = state.living_units_for_team(team)
	return units[0] if not units.is_empty() else null


static func _nearest_unit_for_curse(state, actor_team: int):
	var actor = _first_living_for_team(state, actor_team)
	if actor == null:
		return null
	var best = null
	var best_dist: int = 999999
	for unit in state.living_units():
		if unit == actor:
			continue
		var dist: int = _manhattan(actor.cell, unit.cell)
		if dist < best_dist:
			best = unit
			best_dist = dist
	return best


static func _next_step_toward(state, unit, target: Vector2i) -> Vector2i:
	var best_cell: Vector2i = unit.cell
	var best_dist: int = _manhattan(unit.cell, target)
	for dir in DIRECTIONS:
		var candidate: Vector2i = unit.cell + dir
		if not state.in_bounds(candidate) or state.unit_at(candidate) != null:
			continue
		var dist: int = _manhattan(candidate, target)
		if dist < best_dist:
			best_cell = candidate
			best_dist = dist
	return best_cell


static func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)
