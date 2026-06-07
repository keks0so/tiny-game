extends Node
## Headless test runner. Run with:
##   Godot --headless res://tests/test_main.tscn
## Exits 0 if all pass, 1 otherwise. Covers the pure core/ logic plus a
## smoke pass that instantiates every screen.

var _pass: int = 0
var _fail: int = 0
var _fails: Array = []

const UnitDefScript = preload("res://data/unit_def.gd")
const AutoBattleUnitScript = preload("res://data/auto_battle_unit.gd")
const AutoBattleStateScript = preload("res://data/auto_battle_state.gd")
const WeaponDefScript = preload("res://data/weapon_def.gd")


func _ready() -> void:
	_run_unit_tests()
	await _run_scene_smoke()

	print("\n==================================")
	print("RESULTS: %d passed, %d failed" % [_pass, _fail])
	for f in _fails:
		print("  FAIL: ", f)
	print("==================================")
	get_tree().quit(1 if _fail > 0 else 0)


# ---- assertions ----
func ok(cond: bool, msg: String) -> void:
	if cond:
		_pass += 1
	else:
		_fail += 1
		_fails.append(msg)
		print("  x ", msg)


func eq(a, b, msg: String) -> void:
	ok(a == b, "%s (expected %s, got %s)" % [msg, str(b), str(a)])


# ====================== UNIT TESTS ======================
func _run_unit_tests() -> void:
	_test_balance()
	_test_progression()
	_test_draft_logic()
	_test_combat_sim()
	_test_combat_state()
	_test_enemy_ai()
	_test_full_fight()
	_test_vertical_arena()
	_test_effects()
	_test_status_poison()
	_test_block()
	_test_poison_on_hit()
	_test_crit_evasion_seeded()
	_test_cap_schedule()
	_test_first_mover_strikes_first()
	_test_boot()
	_test_awp()
	_test_warming()
	_test_shed_skin()
	_test_zigzag()
	_test_miss()
	_test_tasty_spring()
	_test_blood_spit()
	_test_auto_battle_state_basics()
	_test_auto_battle_movement_and_attacks()
	_test_auto_battle_priest_behavior()
	_test_auto_weight_cap_curve()
	_test_auto_hand_carryover_and_discard()
	_test_auto_synergies()
	_test_auto_weapon_rewards()


func _test_balance() -> void:
	eq(Balance.max_hp_for_weight(0), Balance.BASE_MAX_HP, "max_hp at weight 0 == base")
	ok(Balance.max_hp_for_weight(5) > Balance.max_hp_for_weight(0), "more weight -> more hp")
	ok(Balance.max_hp_for_weight(10) > Balance.max_hp_for_weight(5), "hp monotonic")
	eq(Balance.attack_for_weight(0), Balance.BASE_ATTACK, "attack at weight 0 == base")
	ok(Balance.attack_for_weight(10) > Balance.attack_for_weight(2), "more weight -> more attack")

	# XP: fighting a heavier enemy / fighting up pays more; gap floored at 0
	eq(Balance.xp_for_win(10, 5), Balance.XP_BASE + Balance.XP_PER_ENEMY_WEIGHT * 5, "no gap when you outweigh foe")
	ok(Balance.xp_for_win(5, 10) > Balance.xp_for_win(10, 5), "fighting up pays more")
	ok(Balance.xp_for_win(5, 10) > Balance.xp_for_win(5, 5), "heavier enemy pays more")

	eq(Balance.xp_cost_for_level(1), Balance.LEVEL_BASE_COST, "level 1 cost == base")
	ok(Balance.xp_cost_for_level(3) > Balance.xp_cost_for_level(1), "level cost grows")


func _test_progression() -> void:
	var a: Dictionary = Progression.add_xp(1, 0, 40)
	eq(a["level"], 1, "40xp -> no level up"); eq(a["xp"], 40, "40xp banked"); eq(a["level_ups"], 0, "0 ups")

	var b: Dictionary = Progression.add_xp(1, 0, Balance.xp_cost_for_level(1))
	eq(b["level"], 2, "exact cost -> level 2"); eq(b["xp"], 0, "xp consumed"); eq(b["level_ups"], 1, "1 up")

	# 50 (->L2, 80 left) + 75 (->L3, 5 left) ; 100 > 5 stop
	var c: Dictionary = Progression.add_xp(1, 0, 130)
	eq(c["level"], 3, "130xp -> level 3"); eq(c["xp"], 5, "5 xp left"); eq(c["level_ups"], 2, "2 ups")


func _test_draft_logic() -> void:
	# count cap (carried excluded from count)
	ok(not DraftLogic.can_assign(Balance.DRAFT_CARD_MAX, 0, 0, 1), "at count cap -> reject")
	ok(DraftLogic.can_assign(Balance.DRAFT_CARD_MAX - 1, 0, 0, 1), "below count cap -> ok")
	eq(DraftLogic.reject_reason(Balance.DRAFT_CARD_MAX, 0, 0, 1), "count_cap", "count_cap reason")

	# weight cap counts carried weight
	ok(not DraftLogic.can_assign(0, 0, 10, 3, 12, 6), "carried 10 + 3 > 12 -> reject")
	ok(DraftLogic.can_assign(0, 0, 10, 2, 12, 6), "carried 10 + 2 == 12 -> ok")
	eq(DraftLogic.reject_reason(0, 0, 10, 3, 12, 6), "weight_cap", "weight_cap reason")

	# carried weight is counted but does NOT consume a count slot
	ok(DraftLogic.can_assign(0, 0, 50, 1, 1000, 6), "heavy carried, count slot free -> ok")


func _test_combat_sim() -> void:
	eq(CombatSim.facing_to_vec(Enums.Facing.NORTH), Vector2i(0, -1), "north vec")
	eq(CombatSim.facing_to_vec(Enums.Facing.EAST), Vector2i(1, 0), "east vec")
	eq(CombatSim.facing_to_vec(Enums.Facing.SOUTH), Vector2i(0, 1), "south vec")
	eq(CombatSim.facing_to_vec(Enums.Facing.WEST), Vector2i(-1, 0), "west vec")

	# move into empty cell
	var s := _state_two(Vector2i(1, 1), Vector2i(5, 5))
	var p: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	var ev: Array = CombatSim.resolve_intent(s, p, Enums.Facing.EAST)
	eq(p.cell, Vector2i(2, 1), "moved east")
	eq(ev[0]["type"], "move", "move event")

	# strike adjacent (no move) + lethal -> death
	s = _state_two(Vector2i(1, 1), Vector2i(2, 1))
	p = s.unit_for_team(Enums.Team.PLAYER)
	var e: CombatUnit = s.unit_for_team(Enums.Team.ENEMY)
	p.stats.attack = 5; e.stats.defense = 1; e.health = 10
	ev = CombatSim.resolve_intent(s, p, Enums.Facing.EAST)
	eq(p.cell, Vector2i(1, 1), "attacker does not move")
	eq(ev[0]["type"], "strike", "strike event")
	eq(ev[0]["damage"], 4, "dmg = atk-def")
	eq(e.health, 6, "defender hp reduced")
	e.health = 3
	ev = CombatSim.resolve_intent(s, p, Enums.Facing.EAST)
	ok(not e.is_alive(), "defender dies")
	ok(_has_event(ev, "death"), "death event emitted")

	# bump a wall
	s = _state_two(Vector2i(0, 1), Vector2i(5, 5))
	p = s.unit_for_team(Enums.Team.PLAYER)
	ev = CombatSim.resolve_intent(s, p, Enums.Facing.WEST)
	eq(p.cell, Vector2i(0, 1), "no move into wall")
	eq(ev[0]["type"], "bump", "bump event")


func _test_combat_state() -> void:
	var s := _state_two(Vector2i(1, 1), Vector2i(2, 1))
	ok(s.in_bounds(Vector2i(0, 0)), "in bounds")
	ok(not s.in_bounds(Vector2i(-1, 0)), "out of bounds")
	ok(s.unit_at(Vector2i(1, 1)) != null, "unit_at finds living unit")
	s.unit_for_team(Enums.Team.PLAYER).health = 0
	ok(s.unit_at(Vector2i(1, 1)) == null, "dead unit not returned")

	# turn order: lower weight first
	s = _state_two(Vector2i(1, 1), Vector2i(2, 1))
	s.unit_for_team(Enums.Team.PLAYER).stats.total_weight = 5
	s.unit_for_team(Enums.Team.ENEMY).stats.total_weight = 8
	eq(s.turn_order()[0].team, Enums.Team.PLAYER, "lighter (player) acts first")
	# swap: enemy lighter
	s.unit_for_team(Enums.Team.PLAYER).stats.total_weight = 9
	eq(s.turn_order()[0].team, Enums.Team.ENEMY, "lighter (enemy) acts first")

	# clone independence
	var c := s.clone()
	c.unit_for_team(Enums.Team.PLAYER).health = 1
	ok(s.unit_for_team(Enums.Team.PLAYER).health != 1, "clone is independent")


func _test_enemy_ai() -> void:
	# adjacent -> choose the striking direction
	var s := _state_two(Vector2i(2, 1), Vector2i(1, 1))  # player at 2,1 ; foe(enemy) at 1,1
	var me: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	eq(EnemyAI.choose(s, me), Enums.Facing.WEST, "AI strikes adjacent foe")

	# far -> step closer (toward smaller x)
	s = _state_two(Vector2i(5, 1), Vector2i(1, 1))
	me = s.unit_for_team(Enums.Team.PLAYER)
	eq(EnemyAI.choose(s, me), Enums.Facing.WEST, "AI moves toward foe")


func _test_full_fight() -> void:
	# Lighter unit must land the first hit. Player wt 1, enemy wt 10, adjacent.
	var s := _state_two(Vector2i(3, 3), Vector2i(4, 3))
	s.unit_for_team(Enums.Team.PLAYER).stats.total_weight = 1
	s.unit_for_team(Enums.Team.ENEMY).stats.total_weight = 10
	eq(s.turn_order()[0].team, Enums.Team.PLAYER, "lighter strikes first in order")

	# Drive both sides with the greedy AI to completion; must terminate.
	s = _state_two(Vector2i(2, 3), Vector2i(4, 3))
	s.unit_for_team(Enums.Team.PLAYER).health = 30
	s.unit_for_team(Enums.Team.ENEMY).health = 30
	var winner: int = -1
	var actions: int = 0
	var max_actions: int = Balance.MAX_COMBAT_TURNS * 2
	while winner == -1 and actions < max_actions:
		for u in s.turn_order():
			if not u.is_alive():
				continue
			CombatSim.resolve_intent(s, u, EnemyAI.choose(s, u))
			actions += 1
			winner = CombatSim.winner(s)
			if winner != -1:
				break
	ok(winner != -1, "fight terminates with a winner")
	ok(actions < max_actions, "fight ends well under the safety cap")


func _test_vertical_arena() -> void:
	RunManager.begin_run(7)
	RunManager.run.player_inventory = [CardFactory.make_blank(0, 2)]
	RunManager.run.enemy_inventory = [CardFactory.make_blank(0, 3)]
	var cs: CombatState = RunManager.build_combat_state()
	ok(cs.grid_size.y > cs.grid_size.x, "arena is vertical (taller than wide)")
	var p: CombatUnit = cs.unit_for_team(Enums.Team.PLAYER)
	var e: CombatUnit = cs.unit_for_team(Enums.Team.ENEMY)
	ok(p.cell.y > e.cell.y, "player starts below enemy")
	eq(p.facing, Enums.Facing.NORTH, "player faces up")
	eq(e.facing, Enums.Facing.SOUTH, "enemy faces down")
	eq(p.cell.x, e.cell.x, "both start on the center column")


func _test_effects() -> void:
	# A passive +attack stat-mod resolves onto the block (placement-type effects ignored).
	var atk_card := Card.new(); atk_card.effects = [_stat_effect(&"attack", 2.0, false)]
	eq(EffectResolver.resolve_stats(0, [atk_card]).attack, Balance.BASE_ATTACK + 2, "stat-mod +2 attack")
	# +Fang: one extra action
	eq(EffectResolver.resolve_stats(0, [CardLibrary.fang()]).extra_actions, 1, "+Fang -> extra action")
	# Black Glasses: +10 coolness -> crit & evasion chances
	var g := EffectResolver.resolve_stats(0, [CardLibrary.black_glasses()])
	eq(g.coolness, 10, "Black Glasses -> coolness 10")
	ok(g.crit_chance() > 0.0 and g.evasion_chance() > 0.0, "coolness yields crit & evasion")

	# Deterministic stacking: ADDs before MULTs, regardless of card order.
	var add_card := Card.new(); add_card.effects = [_stat_effect(&"attack", 2.0, false)]
	var mul_card := Card.new(); mul_card.effects = [_stat_effect(&"attack", 2.0, true)]
	# base from_weight(2): attack = 1 + floor(2*0.5) = 2 ; +2 = 4 ; x2 = 8
	eq(EffectResolver.resolve_stats(2, [add_card, mul_card]).attack, 8, "add-then-mult ordering")
	eq(EffectResolver.resolve_stats(2, [mul_card, add_card]).attack, 8, "ordering independent of card order")


func _test_status_poison() -> void:
	var s := _state_two(Vector2i(1, 1), Vector2i(3, 3))
	var u: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	u.health = 10
	u.statuses = [StatusEffect.poison(2, 3)]
	CombatSim.process_turn_start(s, u); eq(u.health, 8, "poison tick 1")
	CombatSim.process_turn_start(s, u); eq(u.health, 6, "poison tick 2")
	CombatSim.process_turn_start(s, u); eq(u.health, 4, "poison tick 3")
	eq(u.statuses.size(), 0, "poison expires after its turns")
	CombatSim.process_turn_start(s, u); eq(u.health, 4, "no damage once expired")


func _test_block() -> void:
	var s := _state_two(Vector2i(1, 1), Vector2i(2, 1))
	var p: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	var e: CombatUnit = s.unit_for_team(Enums.Team.ENEMY)
	p.stats.attack = 5; e.stats.defense = 0; e.health = 10
	e.statuses = [StatusEffect.block(1)]
	var ev := CombatSim.resolve_intent(s, p, Enums.Facing.EAST)
	ok(_has_event(ev, "block"), "first hit is blocked")
	eq(e.health, 10, "blocked hit deals no damage")
	eq(e.statuses.size(), 0, "block charge consumed")
	CombatSim.resolve_intent(s, p, Enums.Facing.EAST)
	eq(e.health, 5, "next hit lands")


func _test_poison_on_hit() -> void:
	var s := _state_two(Vector2i(1, 1), Vector2i(2, 1))
	var p: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	var e: CombatUnit = s.unit_for_team(Enums.Team.ENEMY)
	p.stats.attack = 5; e.stats.defense = 0; e.health = 10
	p.effects = CardLibrary.poison_glands().effects
	var ev := CombatSim.resolve_intent(s, p, Enums.Facing.EAST)
	eq(e.health, 5, "hit lands for 5")
	ok(_has_event(ev, "poison_applied"), "poison applied on hit")
	eq(e.statuses.size(), 1, "defender gains a status")
	eq(e.statuses[0].kind, Enums.StatusKind.POISON, "the status is poison")


func _test_crit_evasion_seeded() -> void:
	# Same seed -> identical outcome (reproducible), the promise of decision C.
	var h1: int = _run_seeded_attacks(123)
	var h2: int = _run_seeded_attacks(123)
	eq(h1, h2, "same seed -> identical combat outcome")


func _run_seeded_attacks(seed_value: int) -> int:
	var s := _state_two(Vector2i(1, 1), Vector2i(2, 1))
	var p: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	var e: CombatUnit = s.unit_for_team(Enums.Team.ENEMY)
	p.stats.attack = 5; p.stats.coolness = 100   # ~50% crit
	e.stats.defense = 0; e.health = 100
	s.rng = RandomNumberGenerator.new(); s.rng.seed = seed_value
	for i in 5:
		CombatSim.resolve_intent(s, p, Enums.Facing.EAST)
	return e.health


func _stat_effect(stat: StringName, value: float, mult: bool) -> StatModEffect:
	var ef := StatModEffect.new()
	ef.stat = stat
	ef.op = StatModEffect.Op.MULT if mult else StatModEffect.Op.ADD
	ef.value = value
	return ef


func _test_cap_schedule() -> void:
	eq(Balance.weight_cap_for_round(3, 99), Balance.weight_cap_for_round(3, 99), "cap is deterministic")
	var caps: Array = []
	for r in 16:
		var c: int = Balance.weight_cap_for_round(r, 12345)
		ok(c >= Balance.CAP_FLOOR, "cap respects floor at round %d" % r)
		caps.append(c)
	ok(caps[15] > caps[0], "cap trends up over a run")
	# Downfalls exist: across seeds, the schedule is not always monotonic.
	var has_dip: bool = false
	for seed_value in range(1, 13):
		var prev: int = Balance.weight_cap_for_round(0, seed_value)
		for r in range(1, 13):
			var c: int = Balance.weight_cap_for_round(r, seed_value)
			if c < prev:
				has_dip = true
			prev = c
	ok(has_dip, "cap schedule produces downfalls (non-monotonic)")


func _test_first_mover_strikes_first() -> void:
	RunManager.begin_run(2024)
	RunManager.run.player_inventory = [CardFactory.make_blank(0, 2)]   # light -> acts first
	RunManager.run.enemy_inventory = [CardFactory.make_blank(0, 9)]    # heavy
	var s: CombatState = RunManager.build_combat_state()
	eq(s.turn_order()[0].team, Enums.Team.PLAYER, "lighter player acts first")
	eq(_first_strike_attacker(s), Enums.Team.PLAYER, "first mover lands the first strike (odd gap)")


func _test_boot() -> void:
	var s := _state_two(Vector2i(1, 1), Vector2i(4, 4))
	var p: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	p.stats = StatBlock.from_weight(2); p.health = p.stats.max_health
	p.effects = CardLibrary.boot().effects
	var before: int = p.health
	CombatSim.process_combat_start(s)
	eq(p.health, before - 2, "Boot self-damages 2")
	eq(p.cell, Vector2i(s.grid_size.x / 2, s.grid_size.y / 2), "Boot moves to center")


func _test_awp() -> void:
	var s := _state_two(Vector2i(1, 1), Vector2i(2, 1))
	var p: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	var e: CombatUnit = s.unit_for_team(Enums.Team.ENEMY)
	e.health = 10
	p.effects = CardLibrary.awp().effects
	CombatSim.process_combat_start(s)
	eq(e.health, 3, "AWP deals 7 to the enemy at start")


func _test_warming() -> void:
	var s := _state_two(Vector2i(1, 1), Vector2i(2, 1))
	var p: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	var e: CombatUnit = s.unit_for_team(Enums.Team.ENEMY)
	p.reptile = true; e.reptile = false
	var e_speed: float = e.stats.move_speed_mult
	p.effects = CardLibrary.warming().effects
	CombatSim.process_combat_start(s)
	ok(p.stats.move_speed_mult > 1.0, "Warming speeds up the reptile player")
	eq(e.stats.move_speed_mult, e_speed, "non-reptile enemy unaffected")


func _test_shed_skin() -> void:
	RunManager.begin_run(5)
	RunManager.run.player_inventory = [CardLibrary.shed_skin(), CardFactory.make_blank(1, 3)]
	var s := _state_two(Vector2i(1, 1), Vector2i(4, 4))
	var p: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	p.stats = StatBlock.from_weight(8); p.health = 1
	p.effects = CardLibrary.shed_skin().effects
	CombatSim.process_combat_start(s, RunManager.run)
	eq(RunManager.run.player_inventory.size(), 1, "Shed Skin discards one card")
	eq(RunManager.run.player_inventory[0].id, &"shed_skin", "it keeps itself, discards the other")
	eq(p.health, p.stats.max_health, "Shed Skin heals to full")


func _test_zigzag() -> void:
	var s := CombatState.new()
	s.grid_size = Vector2i(5, 8)
	s.rng = RandomNumberGenerator.new(); s.rng.seed = 77
	var u := CombatUnit.new()
	u.team = Enums.Team.PLAYER; u.cell = Vector2i(2, 4); u.stats = StatBlock.new()
	u.stats.movement_style = Enums.MovementStyle.ZIGZAG
	s.units = [u]
	var ev := CombatSim.resolve_intent(s, u, Enums.Facing.NORTH)
	ok(ev[0].get("zigzag", false), "zigzag move flagged")
	eq(u.cell.y, 2, "zigzag advances two cells forward")
	eq(absi(u.cell.x - 2), 1, "zigzag steps one cell to a side")


func _test_miss() -> void:
	# tick
	var s := _state_two(Vector2i(1, 1), Vector2i(4, 4))
	var u: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	u.health = 10; u.statuses = [StatusEffect.miss(2, 2)]
	CombatSim.process_turn_start(s, u); eq(u.health, 8, "miss tick 1")
	CombatSim.process_turn_start(s, u); eq(u.health, 6, "miss tick 2")
	eq(u.statuses.size(), 0, "miss expires")

	# reflect: landing a hit while cursed transfers scaled poison
	var s2 := _state_two(Vector2i(1, 1), Vector2i(2, 1))
	var p: CombatUnit = s2.unit_for_team(Enums.Team.PLAYER)
	var e: CombatUnit = s2.unit_for_team(Enums.Team.ENEMY)
	p.stats.attack = 5; e.stats.defense = 0; e.health = 20
	p.statuses = [StatusEffect.miss(2, 2)]
	var ev := CombatSim.resolve_intent(s2, p, Enums.Facing.EAST)
	ok(_has_event(ev, "miss_reflected"), "miss reflects on a landed hit")
	eq(p.statuses.size(), 0, "miss removed from attacker")
	ok(e.statuses.size() == 1 and e.statuses[0].kind == Enums.StatusKind.POISON, "victim gains reflected poison")
	eq(e.statuses[0].magnitude, 3, "reflected poison is n+1")


func _test_tasty_spring() -> void:
	var s := CombatState.new()
	s.grid_size = Vector2i(5, 8)
	var u := CombatUnit.new()
	u.team = Enums.Team.PLAYER; u.cell = Vector2i(2, 4); u.facing = Enums.Facing.NORTH
	u.stats = StatBlock.from_weight(4); u.health = 5
	s.units = [u]
	var ef: CardEffect = CardLibrary.tasty_spring().effects[0]
	CombatSim.activate(s, u, ef)
	eq(u.health, 8, "Tasty Spring heals 3")
	eq(u.cell, Vector2i(2, 2), "Tasty Spring leaps 2 forward")


func _test_blood_spit() -> void:
	# enemy in radius -> hit; self pays 1
	var s := _state_two(Vector2i(2, 4), Vector2i(3, 5))
	var p: CombatUnit = s.unit_for_team(Enums.Team.PLAYER)
	var e: CombatUnit = s.unit_for_team(Enums.Team.ENEMY)
	p.health = 10; e.health = 10
	var ef: CardEffect = CardLibrary.blood_spit().effects[0]
	CombatSim.activate(s, p, ef)
	eq(p.health, 9, "Blood Spit costs 1 self")
	eq(e.health, 7, "Blood Spit hits enemy in radius for 3")
	# enemy out of radius -> unaffected
	var s2 := _state_two(Vector2i(2, 0), Vector2i(2, 7))
	var p2: CombatUnit = s2.unit_for_team(Enums.Team.PLAYER); p2.health = 10
	var e2: CombatUnit = s2.unit_for_team(Enums.Team.ENEMY); e2.health = 10
	CombatSim.activate(s2, p2, CardLibrary.blood_spit().effects[0])
	eq(e2.health, 10, "Blood Spit misses enemy outside radius")


func _test_auto_battle_state_basics() -> void:
	var warrior = UnitDefScript.new()
	warrior.id = &"snake_warrior"
	warrior.race = Enums.Race.SNAKE
	warrior.unit_class = Enums.UnitClass.WARRIOR
	warrior.max_health = 12
	warrior.attack = 3

	var mage = UnitDefScript.new()
	mage.id = &"frog_mage"
	mage.race = Enums.Race.FROG
	mage.unit_class = Enums.UnitClass.MAGE
	mage.max_health = 8
	mage.attack = 2

	var state = AutoBattleStateScript.new()
	eq(state.grid_size, Vector2i(5, 6), "auto board defaults to 5x6")
	ok(state.in_bounds(Vector2i(0, 0)), "auto board origin in bounds")
	ok(not state.in_bounds(Vector2i(5, 0)), "auto board right edge out of bounds")
	ok(not state.in_bounds(Vector2i(0, 6)), "auto board bottom edge out of bounds")

	var player = AutoBattleUnitScript.from_def(warrior, Enums.Team.PLAYER, Vector2i(2, 5))
	var enemy = AutoBattleUnitScript.from_def(mage, Enums.Team.ENEMY, Vector2i(2, 0))
	state.units = [player, enemy]

	eq(state.unit_at(Vector2i(2, 5)), player, "auto unit_at finds player")
	eq(state.living_units_for_team(Enums.Team.PLAYER).size(), 1, "auto living player count")
	eq(state.living_units_for_team(Enums.Team.ENEMY).size(), 1, "auto living enemy count")

	var cloned = state.clone()
	cloned.unit_at(Vector2i(2, 5)).health = 1
	eq(player.health, 12, "auto state clone does not mutate source")


func _test_auto_battle_movement_and_attacks() -> void:
	var state = AutoBattleStateScript.new()
	var warrior = _auto_unit_def(&"warrior", Enums.Race.HEDGEHOG, Enums.UnitClass.WARRIOR, 12, 3, 1)
	var mage = _auto_unit_def(&"mage", Enums.Race.FROG, Enums.UnitClass.MAGE, 8, 2, 3)
	var player = AutoBattleUnitScript.from_def(warrior, Enums.Team.PLAYER, Vector2i(2, 5))
	var enemy = AutoBattleUnitScript.from_def(mage, Enums.Team.ENEMY, Vector2i(2, 3))
	state.units = [player, enemy]

	var events: Array = _auto_step(state)
	eq(player.cell, Vector2i(2, 4), "auto melee moves one step toward nearest enemy")
	ok(_has_event(events, "auto_move"), "auto move event emitted")

	events = _auto_step(state)
	eq(enemy.health, 5, "auto melee attacks adjacent enemy")
	ok(_has_event(events, "auto_attack"), "auto attack event emitted")

	var ranged_state = AutoBattleStateScript.new()
	var ranged = AutoBattleUnitScript.from_def(mage, Enums.Team.PLAYER, Vector2i(0, 5))
	var target = AutoBattleUnitScript.from_def(warrior, Enums.Team.ENEMY, Vector2i(0, 2))
	ranged_state.units = [ranged, target]
	_auto_step(ranged_state)
	eq(target.health, 10, "range 3 attacks target without line of sight")


func _test_auto_battle_priest_behavior() -> void:
	var state = AutoBattleStateScript.new()
	var priest_def = _auto_unit_def(&"priest", Enums.Race.MOUSE, Enums.UnitClass.PRIEST, 9, 1, 3)
	var warrior_def = _auto_unit_def(&"ally", Enums.Race.HEDGEHOG, Enums.UnitClass.WARRIOR, 12, 3, 1)
	var enemy_def = _auto_unit_def(&"enemy", Enums.Race.SNAKE, Enums.UnitClass.ROGUE, 8, 2, 1)
	var priest = AutoBattleUnitScript.from_def(priest_def, Enums.Team.PLAYER, Vector2i(2, 5))
	var ally = AutoBattleUnitScript.from_def(warrior_def, Enums.Team.PLAYER, Vector2i(2, 4))
	var enemy = AutoBattleUnitScript.from_def(enemy_def, Enums.Team.ENEMY, Vector2i(4, 0))
	ally.health = 6
	state.units = [priest, ally, enemy]

	var events: Array = _auto_step(state)
	eq(ally.health, 8, "priest heals damaged ally first")
	ok(_has_event(events, "auto_heal"), "auto heal event emitted")

	var attack_state = AutoBattleStateScript.new()
	var solo_priest = AutoBattleUnitScript.from_def(priest_def, Enums.Team.PLAYER, Vector2i(2, 5))
	var close_enemy = AutoBattleUnitScript.from_def(enemy_def, Enums.Team.ENEMY, Vector2i(2, 2))
	attack_state.units = [solo_priest, close_enemy]
	_auto_step(attack_state)
	eq(close_enemy.health, 7, "priest weak-attacks enemy when no ally is damaged")


func _test_auto_weight_cap_curve() -> void:
	eq(Balance.auto_weight_cap_for_round(0), 10, "auto cap fight 1")
	eq(Balance.auto_weight_cap_for_round(1), 12, "auto cap fight 2")
	eq(Balance.auto_weight_cap_for_round(2), 14, "auto cap fight 3")
	eq(Balance.auto_weight_cap_for_round(3), 16, "auto cap fight 4+")
	eq(Balance.auto_weight_cap_for_round(9), 16, "auto cap stays at 16 after fight 4")


func _test_auto_hand_carryover_and_discard() -> void:
	RunManager.begin_run(100)
	var old_cards: Array = [
		_weighted_card(&"old_1", 1), _weighted_card(&"old_2", 1),
		_weighted_card(&"old_3", 1),
	]
	RunManager.run.player_hand = old_cards.duplicate()
	var new_cards: Array = [
		_weighted_card(&"new_1", 1), _weighted_card(&"new_2", 1),
		_weighted_card(&"new_3", 1),
	]
	var enemy_cards: Array = [_weighted_card(&"enemy_1", 1), _weighted_card(&"enemy_2", 1)]
	var skipped: Array = [_weighted_card(&"skip_1", 1)]

	RunManager.commit_auto_draft(new_cards, enemy_cards, skipped)
	eq(RunManager.run.player_hand.size(), 5, "auto player hand capped at 5")
	eq(RunManager.run.player_hand[0].id, &"old_2", "new cards replace oldest carried card")
	eq(RunManager.run.player_hand[4].id, &"new_3", "newest card kept at end")
	eq(RunManager.run.enemy_hand.size(), 2, "auto enemy hand set from draft")
	eq(RunManager.run.skipped_cards.size(), 0, "auto skipped cards disappear")

	RunManager.finish_auto_battle([&"new_2", &"new_3"], [&"enemy_1"])
	eq(RunManager.run.player_hand.size(), 3, "played player cards removed, unplayed carry")
	eq(RunManager.run.player_hand[0].id, &"old_2", "old unplayed carried")
	eq(RunManager.run.enemy_hand.size(), 0, "enemy unplayed cards disappear")


func _test_auto_synergies() -> void:
	var state = AutoBattleStateScript.new()
	var snake_rogue = _auto_unit_def(&"snake_rogue", Enums.Race.SNAKE, Enums.UnitClass.ROGUE, 8, 2, 1)
	var snake_mage = _auto_unit_def(&"snake_mage", Enums.Race.SNAKE, Enums.UnitClass.MAGE, 8, 2, 3)
	var warrior_a = _auto_unit_def(&"warrior_a", Enums.Race.HEDGEHOG, Enums.UnitClass.WARRIOR, 12, 3, 1)
	var warrior_b = _auto_unit_def(&"warrior_b", Enums.Race.FROG, Enums.UnitClass.WARRIOR, 12, 3, 1)
	var enemy = _auto_unit_def(&"enemy", Enums.Race.MOUSE, Enums.UnitClass.ROGUE, 8, 2, 1)
	state.units = [
		AutoBattleUnitScript.from_def(snake_rogue, Enums.Team.PLAYER, Vector2i(0, 5)),
		AutoBattleUnitScript.from_def(snake_mage, Enums.Team.PLAYER, Vector2i(1, 5)),
		AutoBattleUnitScript.from_def(warrior_a, Enums.Team.ENEMY, Vector2i(0, 0)),
		AutoBattleUnitScript.from_def(warrior_b, Enums.Team.ENEMY, Vector2i(1, 0)),
		AutoBattleUnitScript.from_def(enemy, Enums.Team.ENEMY, Vector2i(2, 0)),
	]
	var sim = load("res://core/auto_battle_sim.gd")
	eq(sim.poison_duration_for_team(state, Enums.Team.PLAYER, 3), 4, "two snakes extend poison duration")
	sim.apply_start_synergies(state)
	eq(state.living_units_for_team(Enums.Team.ENEMY)[0].shield, 1, "two warriors start with shield")
	eq(state.living_units_for_team(Enums.Team.ENEMY)[1].shield, 1, "all warriors get start shield")


func _test_auto_weapon_rewards() -> void:
	RunManager.begin_run(7)
	var warrior_a = _auto_unit_def(&"warrior_a", Enums.Race.HEDGEHOG, Enums.UnitClass.WARRIOR, 12, 3, 1)
	var warrior_b = _auto_unit_def(&"warrior_b", Enums.Race.SNAKE, Enums.UnitClass.WARRIOR, 12, 3, 1)
	var mage = _auto_unit_def(&"mage", Enums.Race.FROG, Enums.UnitClass.MAGE, 8, 2, 3)
	RunManager.run.player_squad = [warrior_a, warrior_b, mage]
	var offers: Array = RunManager.weapon_offers(3)
	eq(offers.size(), 3, "weapon offers can return 3 usable weapons")
	for weapon in offers:
		ok(weapon.slot == Enums.WeaponSlot.SHIELD or weapon.slot == Enums.WeaponSlot.STAFF, "weapon offer filtered to squad classes")

	var shield_one = _weapon(&"shield_one", Enums.WeaponSlot.SHIELD)
	var shield_two = _weapon(&"shield_two", Enums.WeaponSlot.SHIELD)
	var shield_three = _weapon(&"shield_three", Enums.WeaponSlot.SHIELD)
	eq(RunManager.assign_weapon(shield_one), 0, "first warrior shield fills first empty slot")
	eq(RunManager.assign_weapon(shield_two), 1, "second warrior shield fills second empty slot")
	var replaced_index: int = RunManager.assign_weapon(shield_three)
	ok(replaced_index == 0 or replaced_index == 1, "full matching slots replace one warrior slot")
	eq(RunManager.run.equipped_weapons.size(), 2, "replacement keeps only one weapon per matching unit")
	eq(RunManager.run.equipped_weapons[replaced_index].id, &"shield_three", "new weapon replaces old weapon")


func _first_strike_attacker(state: CombatState) -> int:
	for t in 200:
		for u in state.turn_order():
			if not u.is_alive():
				continue
			var ev: Array = CombatSim.resolve_intent(state, u, EnemyAI.choose(state, u))
			for e in ev:
				if e.get("type", "") == "strike":
					return e["attacker"]
	return -1


# ====================== SCENE SMOKE ======================
func _run_scene_smoke() -> void:
	RunManager.begin_run(42)
	for path in [
			GameManager.MENU, GameManager.DRAFT, GameManager.COMBAT, GameManager.RESULT]:
		await _smoke_scene(path)


func _smoke_scene(path: String) -> void:
	var ps = load(path)
	ok(ps != null, "scene loads: " + path)
	if ps == null:
		return
	var inst = ps.instantiate()
	ok(inst != null, "scene instantiates: " + path)
	add_child(inst)
	await get_tree().process_frame
	ok(inst.get_child_count() > 0, "scene built UI children: " + path)
	inst.queue_free()
	await get_tree().process_frame


# ---- helpers ----
func _state_two(player_cell: Vector2i, enemy_cell: Vector2i) -> CombatState:
	var s := CombatState.new()
	s.grid_size = Vector2i(7, 7)
	var p := CombatUnit.new()
	p.team = Enums.Team.PLAYER; p.cell = player_cell; p.stats = StatBlock.new(); p.health = 10
	var e := CombatUnit.new()
	e.team = Enums.Team.ENEMY; e.cell = enemy_cell; e.stats = StatBlock.new(); e.health = 10
	s.units = [p, e]
	return s


func _has_event(events: Array, type: String) -> bool:
	for e in events:
		if e.get("type", "") == type:
			return true
	return false


func _auto_unit_def(id: StringName, race: int, unit_class: int, hp: int, attack: int, range: int):
	var def = UnitDefScript.new()
	def.id = id
	def.display_name = String(id)
	def.race = race
	def.unit_class = unit_class
	def.max_health = hp
	def.attack = attack
	def.range = range
	def.move_cooldown = 1
	def.attack_cooldown = 1
	return def


func _auto_step(state) -> Array:
	var sim = load("res://core/auto_battle_sim.gd")
	ok(sim != null, "auto battle sim script loads")
	if sim == null:
		return []
	return sim.step(state)


func _weighted_card(id: StringName, weight: int) -> Card:
	var card := Card.new()
	card.id = id
	card.display_name = String(id)
	card.weight = weight
	return card


func _weapon(id: StringName, slot: int):
	var weapon = WeaponDefScript.new()
	weapon.id = id
	weapon.display_name = String(id)
	weapon.slot = slot
	return weapon
