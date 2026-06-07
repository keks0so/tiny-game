class_name UnitDef
extends Resource
## Authorable unit identity for auto-chess battles.

@export var id: StringName = &""
@export var display_name: String = ""
@export var race: int = Enums.Race.SNAKE
@export var unit_class: int = Enums.UnitClass.WARRIOR
@export var max_health: int = 10
@export var attack: int = 2
@export var defense: int = 0
@export var move_cooldown: int = 2
@export var attack_cooldown: int = 3
@export var range: int = 1


func duplicate_def():
	var copy = get_script().new()
	copy.id = id
	copy.display_name = display_name
	copy.race = race
	copy.unit_class = unit_class
	copy.max_health = max_health
	copy.attack = attack
	copy.defense = defense
	copy.move_cooldown = move_cooldown
	copy.attack_cooldown = attack_cooldown
	copy.range = range
	return copy
