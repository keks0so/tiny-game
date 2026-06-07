class_name AutoContent
extends RefCounted
## Small vertical-slice content helpers.

const WeaponDefScript = preload("res://data/weapon_def.gd")
const UnitDefScript = preload("res://data/unit_def.gd")


static func weapon_pool() -> Array:
	return [
		_weapon(&"holdfast_shield", "Holdfast Shield", Enums.WeaponSlot.SHIELD, &"threshold_shield", 1),
		_weapon(&"taunt_buckler", "Taunt Buckler", Enums.WeaponSlot.SHIELD, &"taunt", 1),
		_weapon(&"spiked_guard", "Spiked Guard", Enums.WeaponSlot.SHIELD, &"return_damage", 1),
		_weapon(&"backstab_dagger", "Backstab Dagger", Enums.WeaponSlot.DAGGER, &"backstab", 1),
		_weapon(&"quickfang_dagger", "Quickfang Dagger", Enums.WeaponSlot.DAGGER, &"kill_haste", 1),
		_weapon(&"smoke_dagger", "Smoke Dagger", Enums.WeaponSlot.DAGGER, &"dodge", 1),
		_weapon(&"spark_staff", "Spark Staff", Enums.WeaponSlot.STAFF, &"chain", 1),
		_weapon(&"frost_staff", "Frost Staff", Enums.WeaponSlot.STAFF, &"slow", 1),
		_weapon(&"ember_staff", "Ember Staff", Enums.WeaponSlot.STAFF, &"burn", 1),
		_weapon(&"mercy_amulet", "Mercy Amulet", Enums.WeaponSlot.AMULET, &"heal_tick", 1),
		_weapon(&"ward_amulet", "Ward Amulet", Enums.WeaponSlot.AMULET, &"start_shield", 1),
		_weapon(&"cleanse_amulet", "Cleanse Amulet", Enums.WeaponSlot.AMULET, &"cleanse", 1),
	]


static func default_player_squad() -> Array:
	return [
		_unit(&"snake_warrior", "Snake Warrior", Enums.Race.SNAKE, Enums.UnitClass.WARRIOR, 12, 3, 1),
		_unit(&"hedgehog_rogue", "Hedgehog Rogue", Enums.Race.HEDGEHOG, Enums.UnitClass.ROGUE, 9, 3, 1),
		_unit(&"frog_priest", "Frog Priest", Enums.Race.FROG, Enums.UnitClass.PRIEST, 9, 1, 3),
	]


static func enemy_squad(round_index: int) -> Array:
	if round_index <= 0:
		return [
			_unit(&"mouse_rogue_enemy", "Mouse Rogue", Enums.Race.MOUSE, Enums.UnitClass.ROGUE, 7, 2, 1),
			_unit(&"frog_mage_enemy", "Frog Mage", Enums.Race.FROG, Enums.UnitClass.MAGE, 7, 2, 3),
		]
	return [
		_unit(&"hedgehog_warrior_enemy", "Hedgehog Warrior", Enums.Race.HEDGEHOG, Enums.UnitClass.WARRIOR, 10, 2, 1),
		_unit(&"snake_rogue_enemy", "Snake Rogue", Enums.Race.SNAKE, Enums.UnitClass.ROGUE, 8, 3, 1),
		_unit(&"mouse_priest_enemy", "Mouse Priest", Enums.Race.MOUSE, Enums.UnitClass.PRIEST, 8, 1, 3),
	]


static func _weapon(id: StringName, name: String, slot: int, effect: StringName, amount: int):
	var weapon = WeaponDefScript.new()
	weapon.id = id
	weapon.display_name = name
	weapon.slot = slot
	weapon.effect_kind = effect
	weapon.amount = amount
	return weapon


static func _unit(id: StringName, name: String, race: int, unit_class: int, hp: int, attack: int, range: int):
	var unit = UnitDefScript.new()
	unit.id = id
	unit.display_name = name
	unit.race = race
	unit.unit_class = unit_class
	unit.max_health = hp
	unit.attack = attack
	unit.range = range
	unit.move_cooldown = 1
	unit.attack_cooldown = 2
	return unit
