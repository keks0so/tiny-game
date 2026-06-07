extends Control
## Minimal main menu (programmer art).

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 24)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vb)

	var title := Label.new()
	title.text = "SnakeSwipe"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	vb.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "skeleton build — blank cards"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	vb.add_child(subtitle)

	var start := Button.new()
	start.text = "Start Run"
	start.custom_minimum_size = Vector2(240, 64)
	start.pressed.connect(_on_start)
	vb.add_child(start)


func _on_start() -> void:
	RunManager.begin_run(randi())
	GameManager.goto_draft()
