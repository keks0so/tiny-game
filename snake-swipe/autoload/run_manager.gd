extends Node
## Owns the live RunState and orchestrates round flow (DESIGN.md §5.2).
## Holds the bridge between the draft result and the combat setup, plus the
## persistent-HP carryover and the XP award.

var run: RunState = null
var last_result: Dictionary = {}   ## filled by report_combat_result()


func begin_run(seed_value: int = 12345) -> void:
	run = RunState.new()
	run.rng_seed = seed_value
	run.round_index = 0
	run.persistent_player_hp = -1
	EventBus.run_started.emit()


func ensure_run() -> void:
	if run == null:
		begin_run()


## A fresh hand drawn from the real card pool for the current round, and sets
## this round's (non-linear) weight cap.
func new_hand() -> Array:
	ensure_run()
	run.draft_weight_cap = Balance.weight_cap_for_round(run.round_index, run.rng_seed)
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
