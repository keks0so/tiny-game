class_name SelfDamageEffect
extends CardEffect
## ON_COMBAT_START: damage the owner (Boot's downside).

@export var amount: int = 2


func _init() -> void:
	hook = Enums.EffectHook.ON_COMBAT_START


func on_event(ctx: Dictionary) -> Array:
	var u: CombatUnit = ctx["self_unit"]
	u.health -= amount
	var ev: Array = [{ "type": "self_damage", "unit": u.team, "damage": amount, "hp": u.health }]
	if not u.is_alive():
		ev.append({ "type": "death", "unit": u.team })
	return ev


func describe() -> String:
	return "take %d damage at start" % amount
