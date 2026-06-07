extends Node
## Top-level screen router. The only place that calls change_scene
## (DESIGN.md §5.2).

const MENU: String = "res://scenes/menu/main_menu.tscn"
const DRAFT: String = "res://scenes/draft/draft_screen.tscn"
const COMBAT: String = "res://scenes/combat/combat_screen.tscn"
const RESULT: String = "res://scenes/result/result_screen.tscn"


func goto_menu() -> void:
	get_tree().change_scene_to_file(MENU)


func goto_draft() -> void:
	get_tree().change_scene_to_file(DRAFT)


func goto_combat() -> void:
	get_tree().change_scene_to_file(COMBAT)


func goto_result() -> void:
	get_tree().change_scene_to_file(RESULT)
