class_name BlockGrantEffect
extends CardEffect
## ON_COMBAT_START: grant the owner N block charges; each negates one hit
## (Chained Sock).

@export var charges: int = 1


func _init() -> void:
	hook = Enums.EffectHook.ON_COMBAT_START


func on_event(ctx: Dictionary) -> Array:
	var u: CombatUnit = ctx["self_unit"]
	u.statuses.append(StatusEffect.block(charges))
	return [{ "type": "block_granted", "unit": u.team, "charges": charges }]


func describe() -> String:
	return "block %d attack(s)" % charges
