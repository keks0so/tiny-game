extends Node
## Owns the live RunState and orchestrates round flow (DESIGN.md §5.2).
## Holds the bridge between the draft result and the combat setup, plus the
## persistent-HP carryover and the XP award.

var run: RunState = null
var last_result: Dictionary = {}   ## filled by report_combat_result()

const AutoContentScript = preload("res://core/auto_content.gd")
const AutoBattleStateScript = preload("res://data/auto_battle_state.gd")
const AutoBattleUnitScript = preload("res://data/auto_battle_unit.gd")
const BattleCardInstanceScript = preload("res://data/battle_card_instance.gd")
const AutoBattleSimScript = preload("res://core/auto_battle_sim.gd")


func begin_run(seed_value: int = 12345) -> void:
	run = RunState.new()
	run.rng_seed = seed_value
	run.round_index = 0
	run.persistent_player_hp = -1
	EventBus.run_started.emit()


func ensure_run() -> void:
	if run == null:
		begin_run()
	if run.player_squad.is_empty():
		run.player_squad = AutoContentScript.default_player_squad()


## A fresh hand drawn from the real card pool for the current round, and sets
## this round's (non-linear) weight cap.
func new_hand() -> Array:
	ensure_run()
	run.draft_weight_cap = Balance.auto_weight_cap_for_round(run.round_index)
	var pool: Array = CardLibrary.pool()
	var rng := RandomNumberGenerator.new()
	rng.seed = run.rng_seed + run.round_index
	var hand: Array = []
	for i in Balance.DRAFT_HAND_SIZE:
		hand.append(pool[rng.randi() % pool.size()].duplicate())
	return hand


## Commit a finished draft into the run.
func commit_draft(player_cards: Array, enemy_cards: Array, skipped: Array) -> void:
	ensure_run()
	for c in player_cards:
		run.player_inventory.append(c)
	run.enemy_inventory = enemy_cards.duplicate()
	for c in skipped:
		run.skipped_cards.append(c)


func commit_auto_draft(player_cards: Array, enemy_cards: Array, _skipped: Array) -> void:
	ensure_run()
	for c in player_cards:
		run.player_hand.append(c)
	while run.player_hand.size() > Balance.AUTO_HAND_MAX:
		run.player_hand.pop_front()
	run.enemy_hand = enemy_cards.duplicate()
	while run.enemy_hand.size() > Balance.AUTO_HAND_MAX:
		run.enemy_hand.pop_front()
	run.skipped_cards = []


func finish_auto_battle(player_played_ids: Array, _enemy_played_ids: Array) -> void:
	ensure_run()
	var kept: Array = []
	for c in run.player_hand:
		if c.id not in player_played_ids:
			kept.append(c)
	run.player_hand = kept
	run.enemy_hand = []


func build_auto_battle_state():
	ensure_run()
	var state = AutoBattleStateScript.new()
	state.rng = RandomNumberGenerator.new()
	state.rng.seed = run.rng_seed + run.round_index * 101

	var player_starts: Array[Vector2i] = [Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5)]
	for i in min(run.player_squad.size(), 3):
		var unit = AutoBattleUnitScript.from_def(run.player_squad[i], Enums.Team.PLAYER, player_starts[i])
		if run.equipped_weapons.has(i):
			unit.weapon = run.equipped_weapons[i]
		state.units.append(unit)

	var enemy_defs: Array = AutoContentScript.enemy_squad(run.round_index)
	var enemy_starts: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	for i in min(enemy_defs.size(), 3):
		state.units.append(AutoBattleUnitScript.from_def(enemy_defs[i], Enums.Team.ENEMY, enemy_starts[i]))

	for c in run.player_hand:
		state.player_hand.append(BattleCardInstanceScript.from_card(c, Enums.Team.PLAYER, true))
	for c in run.enemy_hand:
		state.enemy_hand.append(BattleCardInstanceScript.from_card(c, Enums.Team.ENEMY, false))
	AutoBattleSimScript.apply_start_synergies(state)
	return state


func weapon_offers(count: int = 3) -> Array:
	ensure_run()
	var allowed_slots: Array = _squad_weapon_slots()
	var offers: Array = []
	for weapon in AutoContentScript.weapon_pool():
		if weapon.slot in allowed_slots:
			offers.append(weapon)
		if offers.size() >= count:
			break
	return offers


func assign_weapon(weapon) -> int:
	ensure_run()
	var matching_indexes: Array = []
	var empty_indexes: Array = []
	for i in run.player_squad.size():
		var unit_def = run.player_squad[i]
		if _slot_for_class(unit_def.unit_class) != weapon.slot:
			continue
		matching_indexes.append(i)
		if not run.equipped_weapons.has(i):
			empty_indexes.append(i)
	if matching_indexes.is_empty():
		return -1

	var target_index: int
	if not empty_indexes.is_empty():
		target_index = empty_indexes[0]
	else:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(run.rng_seed) + int(run.round_index) * 7919 + hash(String(weapon.id))
		target_index = matching_indexes[rng.randi() % matching_indexes.size()]
	run.equipped_weapons[target_index] = weapon
	return target_index


func _squad_weapon_slots() -> Array:
	var slots: Array = []
	for unit_def in run.player_squad:
		var slot: int = _slot_for_class(unit_def.unit_class)
		if slot not in slots:
			slots.append(slot)
	return slots


func _slot_for_class(unit_class: int) -> int:
	match unit_class:
		Enums.UnitClass.WARRIOR:
			return Enums.WeaponSlot.SHIELD
		Enums.UnitClass.ROGUE:
			return Enums.WeaponSlot.DAGGER
		Enums.UnitClass.MAGE:
			return Enums.WeaponSlot.STAFF
	return Enums.WeaponSlot.AMULET


## Build the combat snapshot from the current run (DESIGN.md §5.1).
## Player HP persists across rounds; the enemy is always fresh.
func build_combat_state() -> CombatState:
	ensure_run()
	var cs := CombatState.new()
	# Vertical arena. Height 8 => starting vertical gap is 7 (ODD), so the unit
	# that moves first reaches striking range on its own turn and hits first (#1).
	cs.grid_size = Vector2i(5, 8)
	var mid_x: int = cs.grid_size.x / 2
	# Seeded per combat so crit/evasion stay reproducible (decision C).
	cs.rng = RandomNumberGenerator.new()
	cs.rng.seed = run.rng_seed + run.round_index

	# Player starts at the BOTTOM, facing up toward the enemy.
	var pw: int = run.player_total_weight()
	var player := CombatUnit.new()
	player.team = Enums.Team.PLAYER
	player.cell = Vector2i(mid_x, cs.grid_size.y - 1)
	player.facing = Enums.Facing.NORTH
	player.stats = EffectResolver.resolve_stats(pw, run.player_inventory)
	player.effects = EffectResolver.all_effects(run.player_inventory)
	player.reptile = true   # the hero is a snake
	if run.persistent_player_hp < 0:
		run.persistent_player_hp = player.stats.max_health
	player.health = clampi(run.persistent_player_hp, 1, player.stats.max_health)

	# Enemy starts at the TOP, facing down toward the player.
	var ew: int = run.enemy_total_weight()
	var enemy := CombatUnit.new()
	enemy.team = Enums.Team.ENEMY
	enemy.cell = Vector2i(mid_x, 0)
	enemy.facing = Enums.Facing.SOUTH
	enemy.stats = EffectResolver.resolve_stats(ew, run.enemy_inventory)
	enemy.effects = EffectResolver.all_effects(run.enemy_inventory)
	# Enemy creature type varies per round (shown at draft later); seeded.
	enemy.reptile = ((run.rng_seed + run.round_index) % 2) == 0
	enemy.health = enemy.stats.max_health

	cs.units = [player, enemy]
	return cs


## Called by the combat screen when a fight ends. Carries HP forward, awards
## XP on a win, and stores a summary for the result screen.
func report_combat_result(winner_team: int, player_hp_left: int) -> Dictionary:
	ensure_run()
	var won: bool = winner_team == Enums.Team.PLAYER
	var pw: int = run.player_total_weight()
	var ew: int = run.enemy_total_weight()
	var xp_gain: int = 0
	var level_ups: int = 0

	if won:
		run.persistent_player_hp = max(1, player_hp_left)
		xp_gain = Balance.xp_for_win(pw, ew)
		var prog: Dictionary = Progression.add_xp(run.level, run.xp, xp_gain)
		run.level = prog["level"]
		run.xp = prog["xp"]
		level_ups = prog["level_ups"]
		run.round_index += 1
		EventBus.xp_gained.emit(xp_gain, run.xp)
		if level_ups > 0:
			EventBus.leveled_up.emit(run.level)
	else:
		EventBus.run_ended.emit(false, run.round_index)

	last_result = {
		"won": won,
		"xp_gain": xp_gain,
		"level": run.level,
		"level_ups": level_ups,
		"player_weight": pw,
		"enemy_weight": ew,
		"round": run.round_index,
	}
	EventBus.combat_ended.emit(winner_team)
	return last_result


## Prepare the next round (keep player inventory + HP, clear the enemy).
func advance_round() -> void:
	ensure_run()
	run.enemy_inventory = []
