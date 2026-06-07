class_name WeaponDef
extends Resource
## Player-only class-slot weapon reward.

@export var id: StringName = &""
@export var display_name: String = ""
@export var slot: int = Enums.WeaponSlot.SHIELD
@export var effect_kind: StringName = &""
@export var amount: int = 0


func duplicate_def():
	var copy = get_script().new()
	copy.id = id
	copy.display_name = display_name
	copy.slot = slot
	copy.effect_kind = effect_kind
	copy.amount = amount
	return copy
