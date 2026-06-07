extends Control
## Draft screen: swipe a hand of blank cards — left = take, right = give to
## enemy, up = skip. Enforces the weight + count caps (DraftLogic). Buttons
## mirror the swipes so it is testable with clicks too.

const SWIPE_THRESHOLD: float = 40.0

var _hand: Array = []
var _index: int = 0
var _player_taken: Array = []
var _enemy_given: Array = []
var _skipped: Array = []
var _carried_weight: int = 0

# UI refs
var _progress: Label
var _info: Label
var _card_name: Label
var _card_weight: Label
var _reject: Label
var _card_panel: Panel
var _action_row: HBoxContainer
var _fight_btn: Button

# swipe tracking
var _swipe_start: Vector2 = Vector2.ZERO
var _swiping: bool = false


func _ready() -> void:
	RunManager.ensure_run()
	_carried_weight = RunManager.run.player_total_weight()
	_hand = RunManager.new_hand()
	_build_ui()
	EventBus.draft_started.emit(_hand)
	_show_card()


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	_progress = _mk_label(vb, "", 20, HORIZONTAL_ALIGNMENT_CENTER)
	_info = _mk_label(vb, "", 16, HORIZONTAL_ALIGNMENT_CENTER)

	_card_panel = Panel.new()
	_card_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card_panel.custom_minimum_size = Vector2(0, 280)
	_card_panel.gui_input.connect(_on_card_input)
	vb.add_child(_card_panel)

	var card_center := CenterContainer.new()
	card_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card_panel.add_child(card_center)
	var card_vb := VBoxContainer.new()
	card_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	card_center.add_child(card_vb)
	_card_name = _mk_label(card_vb, "", 36, HORIZONTAL_ALIGNMENT_CENTER)
	_card_weight = _mk_label(card_vb, "", 24, HORIZONTAL_ALIGNMENT_CENTER)

	_reject = _mk_label(vb, "", 16, HORIZONTAL_ALIGNMENT_CENTER)
	_reject.modulate = Color(1, 0.4, 0.4)

	_action_row = HBoxContainer.new()
	_action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_row.add_theme_constant_override("separation", 12)
	vb.add_child(_action_row)
	_mk_action_button(_action_row, "← Take", _take)
	_mk_action_button(_action_row, "Skip ↑", _skip)
	_mk_action_button(_action_row, "Give →", _give)

	_fight_btn = Button.new()
	_fight_btn.text = "Fight!"
	_fight_btn.custom_minimum_size = Vector2(0, 64)
	_fight_btn.pressed.connect(_on_fight)
	_fight_btn.visible = false
	vb.add_child(_fight_btn)


func _mk_label(parent: Node, text: String, font_size: int, align: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font_size)
	parent.add_child(l)
	return l


func _mk_action_button(parent: Node, text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 56)
	b.pressed.connect(cb)
	parent.add_child(b)


# ---- actions ----
func _take() -> void: _try_assign(Enums.SwipeAction.TAKE)
func _give() -> void: _try_assign(Enums.SwipeAction.GIVE)
func _skip() -> void: _try_assign(Enums.SwipeAction.SKIP)


func _try_assign(action: int) -> void:
	if _index >= _hand.size():
		return
	var card: Card = _hand[_index]
	if action == Enums.SwipeAction.TAKE:
		var rc: int = _player_taken.size()
		var rw: int = _sum_weight(_player_taken)
		if not DraftLogic.can_assign(rc, rw, _carried_weight, card.weight, _cap()):
			_show_reject(DraftLogic.reject_reason(rc, rw, _carried_weight, card.weight, _cap()))
			return
		_player_taken.append(card)
	elif action == Enums.SwipeAction.GIVE:
		var rc: int = _enemy_given.size()
		var rw: int = _sum_weight(_enemy_given)
		if not DraftLogic.can_assign(rc, rw, 0, card.weight, _cap()):
			_show_reject(DraftLogic.reject_reason(rc, rw, 0, card.weight, _cap()))
			return
		_enemy_given.append(card)
	else:
		_skipped.append(card)

	EventBus.card_assigned.emit(card, action)
	_index += 1
	_show_card()


func _show_card() -> void:
	_reject.text = ""
	var you_wt: int = _carried_weight + _sum_weight(_player_taken)
	_info.text = "YOU  wt %d/%d  cards %d/%d     ENEMY  wt %d/%d  cards %d/%d" % [
		you_wt, _cap(), _player_taken.size(), Balance.DRAFT_CARD_MAX,
		_sum_weight(_enemy_given), _cap(), _enemy_given.size(), Balance.DRAFT_CARD_MAX,
	]

	if _index >= _hand.size():
		_progress.text = "Draft complete"
		_card_name.text = "Ready"
		_card_weight.text = "tap Fight"
		_action_row.visible = false
		_fight_btn.visible = true
		return

	var card: Card = _hand[_index]
	_progress.text = "Card %d / %d" % [_index + 1, _hand.size()]
	_card_name.text = card.display_name
	_card_weight.text = "weight %d\n%s" % [card.weight, _effects_text(card)]


func _cap() -> int:
	return RunManager.run.draft_weight_cap


func _effects_text(card: Card) -> String:
	var parts: PackedStringArray = []
	for e in card.effects:
		parts.append(e.describe())
	return " · ".join(parts)


func _show_reject(reason: String) -> void:
	match reason:
		"weight_cap": _reject.text = "Weight cap reached!"
		"count_cap": _reject.text = "Card limit reached!"
		_: _reject.text = "Can't do that."
	EventBus.draft_rejected.emit(reason)


func _on_fight() -> void:
	RunManager.commit_auto_draft(_player_taken, _enemy_given, _skipped)
	EventBus.draft_completed.emit()
	GameManager.goto_combat()


func _sum_weight(cards: Array) -> int:
	var w: int = 0
	for c in cards:
		w += c.weight
	return w


# ---- swipe ----
func _on_card_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed:
			_swipe_start = event.position
			_swiping = true
		elif _swiping:
			_swiping = false
			_resolve_swipe(event.position - _swipe_start)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_swipe_start = event.position
			_swiping = true
		elif _swiping:
			_swiping = false
			_resolve_swipe(event.position - _swipe_start)
	elif event is InputEventScreenDrag and _swiping:
		var delta: Vector2 = event.position - _swipe_start
		if delta.length() >= SWIPE_THRESHOLD:
			_swiping = false
			_resolve_swipe(delta)


func _resolve_swipe(delta: Vector2) -> void:
	if delta.length() < SWIPE_THRESHOLD:
		return
	if absf(delta.y) > absf(delta.x):
		if delta.y < 0:
			_skip()
	elif delta.x < 0:
		_take()
	else:
		_give()
