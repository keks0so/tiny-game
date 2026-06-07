extends Control
## Post-combat summary. Reads RunManager.last_result.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var r: Dictionary = RunManager.last_result

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vb)

	var won: bool = r.get("won", false)
	_label(vb, "VICTORY" if won else "RUN OVER", 48)

	if won:
		_label(vb, "Your wt %d  vs  Enemy wt %d" % [r.get("player_weight", 0), r.get("enemy_weight", 0)], 18)
		_label(vb, "XP gained: %d   (total level %d)" % [r.get("xp_gain", 0), r.get("level", 1)], 18)
		if int(r.get("level_ups", 0)) > 0:
			_label(vb, "Level up! +%d  (modifier choice TODO)" % r.get("level_ups", 0), 18)
		var next := _button(vb, "Next Round")
		next.pressed.connect(_on_next)
	else:
		_label(vb, "Reached round %d" % r.get("round", 0), 18)

	var menu := _button(vb, "Main Menu")
	menu.pressed.connect(GameManager.goto_menu)


func _label(parent: Node, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)
	return l


func _button(parent: Node, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(240, 56)
	parent.add_child(b)
	return b


func _on_next() -> void:
	RunManager.advance_round()
	GameManager.goto_draft()
