class_name AutoBattleUnit
extends RefCounted
## Runtime unit state for the fixed-tick auto-chess simulation.

var unit_def = null
var team: int = Enums.Team.PLAYER
var cell: Vector2i = Vector2i.ZERO
var health: int = 1
var max_health: int = 1
var attack: int = 1
var defense: int = 0
var move_cooldown: int = 2
var attack_cooldown: int = 3
var move_ready_tick: int = 0
var attack_ready_tick: int = 0
var range: int = 1
var weapon = null
var statuses: Array = []
var shield: int = 0


static func from_def(def, unit_team: int, start_cell: Vector2i):
	var unit = load("res://data/auto_battle_unit.gd").new()
	unit.unit_def = def
	unit.team = unit_team
	unit.cell = start_cell
	unit.max_health = def.max_health
	unit.health = def.max_health
	unit.attack = def.attack
	unit.defense = def.defense
	unit.move_cooldown = max(1, def.move_cooldown)
	unit.attack_cooldown = max(1, def.attack_cooldown)
	unit.range = def.range
	return unit


func is_alive() -> bool:
	return health > 0


func race() -> int:
	return unit_def.race if unit_def != null else Enums.Race.SNAKE


func unit_class() -> int:
	return unit_def.unit_class if unit_def != null else Enums.UnitClass.WARRIOR


func clone():
	var unit = get_script().new()
	unit.unit_def = unit_def
	unit.team = team
	unit.cell = cell
	unit.health = health
	unit.max_health = max_health
	unit.attack = attack
	unit.defense = defense
	unit.move_cooldown = move_cooldown
	unit.attack_cooldown = attack_cooldown
	unit.move_ready_tick = move_ready_tick
	unit.attack_ready_tick = attack_ready_tick
	unit.range = range
	unit.weapon = weapon
	unit.statuses = statuses.duplicate()
	unit.shield = shield
	return unit
