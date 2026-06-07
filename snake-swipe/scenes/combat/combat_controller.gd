extends Control
## Turn-based grid combat (programmer art). Lower total weight strikes first.
## Player picks a direction (buttons or arrow keys / WASD); enemy is the
## greedy EnemyAI. All rules live in CombatSim — this is just orchestration + view.

const CELL: int = 64
const MARKER_RATIO: float = 0.7

var _state: CombatState
var _turn_queue: Array = []
var _current: int = -1
var _awaiting_input: bool = false
var _ended: bool = false
var _actions_remaining: int = 0

# view
var _board: Control
var _player_marker: ColorRect
var _enemy_marker: ColorRect
var _hud: Label
var _turn_label: Label
var _log: Label
var _end_panel: VBoxContainer


func _ready() -> void:
	RunManager.ensure_run()
	# Standalone-playable: if opened directly with no draft, seed a quick fight
	# that shows off some Tier-1 effects (Boot start-center + Poison Glands).
	if RunManager.run.player_inventory.is_empty() and RunManager.run.enemy_inventory.is_empty():
		# Demo build: Tasty Spring (active ability) + Poison Glands; lighter than the enemy.
		RunManager.run.player_inventory = [CardLibrary.tasty_spring(), CardLibrary.poison_glands()]
		RunManager.run.enemy_inventory = [CardFactory.make_blank(0, 5), CardFactory.make_blank(1, 4)]

	_state = RunManager.build_combat_state()
	_build_ui()
	# Fire ON_COMBAT_START effects (placement, block grants, AWP, Shed Skin...).
	for e in CombatSim.process_combat_start(_state, RunManager.run):
		_emit(e)
	_refresh_markers()
	_update_hud()
	EventBus.combat_started.emit(_state)
	if CombatSim.winner(_state) != -1:
		_end_combat(CombatSim.winner(_state))
	else:
		_begin_turn()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	_hud = _mk_label(root, "", 18, HORIZONTAL_ALIGNMENT_CENTER)
	_turn_label = _mk_label(root, "", 22, HORIZONTAL_ALIGNMENT_CENTER)

	# board, centered
	var board_center := CenterContainer.new()
	board_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(board_center)

	_board = Control.new()
	_board.custom_minimum_size = Vector2(_state.grid_size.x * CELL, _state.grid_size.y * CELL)
	board_center.add_child(_board)
	_build_board_cells()

	var ms := int(CELL * MARKER_RATIO)
	var off := int((CELL - ms) / 2.0)
	_player_marker = _mk_marker(Color(0.3, 0.6, 1.0), ms)
	_enemy_marker = _mk_marker(Color(1.0, 0.4, 0.35), ms)
	_marker_off = off

	_log = _mk_label(root, "", 16, HORIZONTAL_ALIGNMENT_CENTER)

	# direction buttons
	var dir_row := HBoxContainer.new()
	dir_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dir_row.add_theme_constant_override("separation", 10)
	root.add_child(dir_row)
	_mk_dir_button(dir_row, "↑", Enums.Facing.NORTH)
	_mk_dir_button(dir_row, "←", Enums.Facing.WEST)
	_mk_dir_button(dir_row, "↓", Enums.Facing.SOUTH)
	_mk_dir_button(dir_row, "→", Enums.Facing.EAST)

	# Active-ability bar at the bottom: the player's ACTIVE cards.
	var actives_row := HBoxContainer.new()
	actives_row.alignment = BoxContainer.ALIGNMENT_CENTER
	actives_row.add_theme_constant_override("separation", 10)
	root.add_child(actives_row)
	var player: CombatUnit = _state.unit_for_team(Enums.Team.PLAYER)
	if player != null:
		for e in player.effects:
			if e.hook == Enums.EffectHook.ACTIVE:
				var b := Button.new()
				b.text = "Use: " + e.ability_label()
				b.custom_minimum_size = Vector2(150, 48)
				b.pressed.connect(_use_active.bind(e, b))
				actives_row.add_child(b)

	_end_panel = VBoxContainer.new()
	_end_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_panel.visible = false
	root.add_child(_end_panel)


var _marker_off: int = 0

func _build_board_cells() -> void:
	for y in _state.grid_size.y:
		for x in _state.grid_size.x:
			var cell := ColorRect.new()
			cell.size = Vector2(CELL - 2, CELL - 2)
			cell.position = Vector2(x * CELL, y * CELL)
			cell.color = Color(0.18, 0.2, 0.22) if (x + y) % 2 == 0 else Color(0.13, 0.15, 0.17)
			_board.add_child(cell)


func _mk_marker(color: Color, ms: int) -> ColorRect:
	var m := ColorRect.new()
	m.color = color
	m.size = Vector2(ms, ms)
	_board.add_child(m)
	return m


func _mk_label(parent: Node, text: String, font_size: int, align: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	parent.add_child(l)
	return l


func _mk_dir_button(parent: Node, text: String, facing: int) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(64, 64)
	b.pressed.connect(_player_dir.bind(facing))
	parent.add_child(b)


func _refresh_markers() -> void:
	var p: CombatUnit = _state.unit_for_team(Enums.Team.PLAYER)
	var e: CombatUnit = _state.unit_for_team(Enums.Team.ENEMY)
	if p != null:
		_player_marker.position = Vector2(p.cell.x * CELL + _marker_off, p.cell.y * CELL + _marker_off)
		_player_marker.visible = p.is_alive()
	if e != null:
		_enemy_marker.position = Vector2(e.cell.x * CELL + _marker_off, e.cell.y * CELL + _marker_off)
		_enemy_marker.visible = e.is_alive()


func _update_hud() -> void:
	var p: CombatUnit = _state.unit_for_team(Enums.Team.PLAYER)
	var e: CombatUnit = _state.unit_for_team(Enums.Team.ENEMY)
	_hud.text = "Round %d    YOU  wt %d  hp %d/%d        ENEMY  wt %d  hp %d/%d" % [
		RunManager.run.round_index,
		p.stats.total_weight, p.health, p.stats.max_health,
		e.stats.total_weight, e.health, e.stats.max_health,
	]


# ---- turn loop ----
func _begin_turn() -> void:
	if _ended:
		return
	if _turn_queue.is_empty():
		for u in _state.turn_order():
			if u.is_alive():
				_turn_queue.append(u.team)
	if _turn_queue.is_empty():
		return
	_current = _turn_queue.pop_front()
	var unit: CombatUnit = _state.unit_for_team(_current)

	# Start-of-turn statuses (poison DoT).
	for e in CombatSim.process_turn_start(_state, unit):
		_emit(e)
	_refresh_markers()
	_update_hud()
	if CombatSim.winner(_state) != -1:
		_end_combat(CombatSim.winner(_state))
		return

	_actions_remaining = 1 + unit.stats.extra_actions
	_take_phase()


func _take_phase() -> void:
	if _ended:
		return
	if _actions_remaining <= 0:
		_begin_turn()
		return
	var extra: String = "  (+1)" if _actions_remaining > 1 else ""
	_turn_label.text = "Turn: %s%s" % [
		("YOU (pick a direction)" if _current == Enums.Team.PLAYER else "ENEMY"), extra]

	if _current == Enums.Team.PLAYER:
		_awaiting_input = true
	else:
		_awaiting_input = false
		await get_tree().create_timer(0.3).timeout
		if _ended:
			return
		var enemy: CombatUnit = _state.unit_for_team(Enums.Team.ENEMY)
		if enemy != null and enemy.is_alive():
			_apply(enemy, EnemyAI.choose(_state, enemy))
		_post_action()


func _player_dir(facing: int) -> void:
	if _ended or not _awaiting_input or _current != Enums.Team.PLAYER:
		return
	_awaiting_input = false
	_apply(_state.unit_for_team(Enums.Team.PLAYER), facing)
	_post_action()


func _use_active(effect: CardEffect, button: Button) -> void:
	if _ended or not _awaiting_input or _current != Enums.Team.PLAYER:
		return
	var p: CombatUnit = _state.unit_for_team(Enums.Team.PLAYER)
	if effect in p.used_actives:
		return
	_awaiting_input = false
	p.used_actives.append(effect)
	button.disabled = true
	for e in CombatSim.activate(_state, p, effect):
		_emit(e)
	_refresh_markers()
	_update_hud()
	_post_action()


func _apply(unit: CombatUnit, facing: int) -> void:
	for e in CombatSim.resolve_intent(_state, unit, facing):
		_emit(e)
	_refresh_markers()
	_update_hud()


func _post_action() -> void:
	if CombatSim.winner(_state) != -1:
		_end_combat(CombatSim.winner(_state))
		return
	_actions_remaining -= 1
	if _actions_remaining > 0:
		_take_phase()      # same unit acts again (+Fang)
	else:
		_begin_turn()


func _emit(e: Dictionary) -> void:
	EventBus.combat_event.emit(e)
	_log_event(e)


func _log_event(e: Dictionary) -> void:
	match e.get("type", ""):
		"strike":
			var c: String = " CRIT!" if e.get("crit", false) else ""
			_log.text = "%s hits for %d%s (hp %d)" % [_team_name(e["attacker"]), e["damage"], c, e["defender_hp"]]
		"move": _log.text = "%s moves" % _team_name(e["unit"])
		"bump": _log.text = "%s bumps a wall" % _team_name(e["unit"])
		"death": _log.text = "%s falls!" % _team_name(e["unit"])
		"dodge": _log.text = "%s dodges!" % _team_name(e["defender"])
		"block": _log.text = "%s blocks the hit!" % _team_name(e["defender"])
		"poison_tick": _log.text = "%s takes %d poison (hp %d)" % [_team_name(e["unit"]), e["damage"], e["hp"]]
		"poison_applied": _log.text = "%s is poisoned!" % _team_name(e["unit"])
		"block_granted": _log.text = "%s readies a block" % _team_name(e["unit"])
		"placement": _log.text = "%s repositions" % _team_name(e["unit"])
		"self_damage": _log.text = "%s takes %d self-damage (hp %d)" % [_team_name(e["unit"]), e["damage"], e["hp"]]
		"start_strike": _log.text = "%s blasts %s for %d (hp %d)" % [_team_name(e["attacker"]), _team_name(e["defender"]), e["damage"], e["defender_hp"]]
		"speed_buff": _log.text = "%s speeds up" % _team_name(e["unit"])
		"discard": _log.text = "Shed Skin discards a card"
		"heal_full": _log.text = "%s heals to full (hp %d)" % [_team_name(e["unit"]), e["hp"]]
		"heal": _log.text = "%s heals %d (hp %d)" % [_team_name(e["unit"]), e["amount"], e["hp"]]
		"leap": _log.text = "%s leaps forward" % _team_name(e["unit"])
		"miss_applied": _log.text = "%s is cursed (Miss)" % _team_name(e["unit"])
		"miss_tick": _log.text = "%s takes %d miss-poison (hp %d)" % [_team_name(e["unit"]), e["damage"], e["hp"]]
		"miss_reflected": _log.text = "Miss reflects onto %s!" % _team_name(e["to"])


func _team_name(team: int) -> String:
	return "YOU" if team == Enums.Team.PLAYER else "ENEMY"


func _end_combat(winner_team: int) -> void:
	_ended = true
	_awaiting_input = false
	var p: CombatUnit = _state.unit_for_team(Enums.Team.PLAYER)
	var hp_left: int = max(0, p.health)
	RunManager.report_combat_result(winner_team, hp_left)
	_turn_label.text = "YOU WIN!" if winner_team == Enums.Team.PLAYER else "DEFEATED"

	var cont := Button.new()
	cont.text = "Continue"
	cont.custom_minimum_size = Vector2(0, 56)
	cont.pressed.connect(GameManager.goto_result)
	_end_panel.add_child(cont)
	_end_panel.visible = true


# keyboard input
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_UP, KEY_W: _player_dir(Enums.Facing.NORTH)
		KEY_DOWN, KEY_S: _player_dir(Enums.Facing.SOUTH)
		KEY_LEFT, KEY_A: _player_dir(Enums.Facing.WEST)
		KEY_RIGHT, KEY_D: _player_dir(Enums.Facing.EAST)
