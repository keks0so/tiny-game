extends Control
## Auto-chess combat view/controller. Rules live in AutoBattleSim; this node
## renders the board, advances fixed ticks, and handles player card pause/play.

const AutoBattleSimScript = preload("res://core/auto_battle_sim.gd")

const CELL: int = 56
const TICK_SECONDS: float = 0.35
const MAX_TICKS: int = 240

var _state
var _paused: bool = false
var _ended: bool = false
var _tick_accum: float = 0.0
var _played_player_ids: Array = []
var _played_enemy_ids: Array = []

var _board: Control
var _hud: Label
var _log: Label
var _card_row: HBoxContainer
var _end_panel: VBoxContainer
var _markers: Dictionary = {}


func _ready() -> void:
	RunManager.ensure_run()
	if RunManager.run.player_hand.is_empty() and RunManager.run.enemy_hand.is_empty():
		RunManager.commit_auto_draft(
			[CardLibrary.tasty_spring(), CardLibrary.poison_glands()],
			[CardLibrary.miss(), CardLibrary.boot()],
			[])
	_state = RunManager.build_auto_battle_state()
	_build_ui()
	_refresh()
	EventBus.combat_started.emit(_state)


func _process(delta: float) -> void:
	if _ended or _paused:
		return
	_tick_accum += delta
	if _tick_accum < TICK_SECONDS:
		return
	_tick_accum = 0.0
	_apply_events(AutoBattleSimScript.step(_state))
	_play_enemy_cards()
	_refresh()
	var winner: int = AutoBattleSimScript.winner(_state)
	if winner != -1:
		_end_combat(winner)
	elif _state.tick >= MAX_TICKS:
		_end_combat(Enums.Team.ENEMY)


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	_hud = _mk_label(root, "", 16, HORIZONTAL_ALIGNMENT_CENTER)

	var board_center := CenterContainer.new()
	board_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(board_center)

	_board = Control.new()
	_board.custom_minimum_size = Vector2(_state.grid_size.x * CELL, _state.grid_size.y * CELL)
	board_center.add_child(_board)
	_build_board_cells()

	_log = _mk_label(root, "Auto battle running", 15, HORIZONTAL_ALIGNMENT_CENTER)

	_card_row = HBoxContainer.new()
	_card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_row.add_theme_constant_override("separation", 8)
	root.add_child(_card_row)
	_build_cards()

	_end_panel = VBoxContainer.new()
	_end_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_panel.visible = false
	root.add_child(_end_panel)


func _build_board_cells() -> void:
	for y in _state.grid_size.y:
		for x in _state.grid_size.x:
			var cell := ColorRect.new()
			cell.size = Vector2(CELL - 2, CELL - 2)
			cell.position = Vector2(x * CELL, y * CELL)
			cell.color = Color(0.17, 0.19, 0.21) if (x + y) % 2 == 0 else Color(0.12, 0.14, 0.16)
			if y >= _state.grid_size.y - 2:
				cell.color = cell.color.lerp(Color(0.15, 0.3, 0.5), 0.35)
			elif y <= 1:
				cell.color = cell.color.lerp(Color(0.45, 0.16, 0.14), 0.35)
			_board.add_child(cell)


func _build_cards() -> void:
	for child in _card_row.get_children():
		child.queue_free()
	for inst in _state.player_hand:
		if inst.played:
			continue
		var b := Button.new()
		b.text = "%s\nwt %d" % [inst.card.display_name, inst.card.weight]
		b.custom_minimum_size = Vector2(112, 56)
		b.pressed.connect(_play_player_card.bind(inst, b))
		_card_row.add_child(b)


func _mk_label(parent: Node, text: String, font_size: int, align: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	parent.add_child(l)
	return l


func _refresh() -> void:
	_hud.text = "Round %d  Tick %d  Hand %d/%d%s" % [
		RunManager.run.round_index + 1,
		_state.tick,
		_unplayed_player_cards(),
		Balance.AUTO_HAND_MAX,
		"  PAUSED" if _paused else "",
	]
	for unit in _state.units:
		if not _markers.has(unit):
			_markers[unit] = _make_marker(unit)
		var marker: ColorRect = _markers[unit]
		marker.position = Vector2(unit.cell.x * CELL + 9, unit.cell.y * CELL + 9)
		marker.visible = unit.is_alive()
		marker.tooltip_text = "%s HP %d/%d" % [unit.unit_def.display_name, max(0, unit.health), unit.max_health]


func _make_marker(unit) -> ColorRect:
	var marker := ColorRect.new()
	marker.size = Vector2(CELL - 18, CELL - 18)
	marker.color = Color(0.25, 0.58, 1.0) if unit.team == Enums.Team.PLAYER else Color(1.0, 0.35, 0.28)
	_board.add_child(marker)
	return marker


func _play_player_card(inst, button: Button) -> void:
	if _ended or inst.played:
		return
	_paused = true
	_apply_events(AutoBattleSimScript.play_card(_state, inst))
	_played_player_ids.append(inst.card.id)
	button.disabled = true
	_log.text = "Played %s. Tap board to resume." % inst.card.display_name
	_refresh()


func _play_enemy_cards() -> void:
	for inst in _state.enemy_hand:
		if inst.played:
			continue
		if _enemy_card_is_worth_playing(inst):
			_apply_events(AutoBattleSimScript.play_card(_state, inst))
			_played_enemy_ids.append(inst.card.id)


func _enemy_card_is_worth_playing(inst) -> bool:
	var id_text: String = String(inst.card.id)
	if id_text.contains("heal") or id_text.contains("spring") or id_text.contains("shed"):
		for unit in _state.living_units_for_team(Enums.Team.ENEMY):
			if unit.health <= unit.max_health - 3:
				return true
		return false
	if id_text.contains("miss") or id_text.contains("boot") or id_text.contains("curse"):
		return _state.tick >= 2
	return _state.tick >= 1


func _apply_events(events: Array) -> void:
	for e in events:
		_log.text = _event_text(e)


func _event_text(e: Dictionary) -> String:
	match e.get("type", ""):
		"auto_move": return "%s moves" % _team_name(e["unit"])
		"auto_attack": return "%s hits for %d" % [_team_name(e["attacker"]), e["damage"]]
		"auto_heal": return "%s heals %d" % [_team_name(e["healer"]), e["amount"]]
		"card_heal": return "Card heals %s" % _team_name(e["unit"])
		"card_damage": return "Card damages %s" % _team_name(e["unit"])
		"card_curse": return "Curse hits %s" % _team_name(e["unit"])
		"auto_death": return "%s falls" % _team_name(e["unit"])
	return "Battle continues"


func _team_name(team: int) -> String:
	return "YOU" if team == Enums.Team.PLAYER else "ENEMY"


func _unplayed_player_cards() -> int:
	var count: int = 0
	for inst in _state.player_hand:
		if not inst.played:
			count += 1
	return count


func _end_combat(winner_team: int) -> void:
	_ended = true
	_paused = false
	RunManager.finish_auto_battle(_played_player_ids, _played_enemy_ids)
	var won: bool = winner_team == Enums.Team.PLAYER
	RunManager.last_result = {
		"won": won,
		"xp_gain": 0,
		"level": RunManager.run.level,
		"level_ups": 0,
		"player_weight": RunManager.run.player_hand_weight(),
		"enemy_weight": RunManager.run.enemy_hand_weight(),
		"round": RunManager.run.round_index,
	}
	if won:
		RunManager.run.round_index += 1
	else:
		EventBus.run_ended.emit(false, RunManager.run.round_index)
	EventBus.combat_ended.emit(winner_team)

	var cont := Button.new()
	cont.text = "Continue"
	cont.custom_minimum_size = Vector2(0, 56)
	cont.pressed.connect(GameManager.goto_result)
	_end_panel.add_child(cont)
	_end_panel.visible = true


func _gui_input(event: InputEvent) -> void:
	if _paused and (event is InputEventMouseButton or event is InputEventScreenTouch):
		if event.is_pressed():
			_paused = false
			_log.text = "Battle resumed"
			_refresh()
