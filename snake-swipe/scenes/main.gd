extends Node
## Thin bootstrap. Hands off to the menu via the router.

func _ready() -> void:
	GameManager.goto_menu()
