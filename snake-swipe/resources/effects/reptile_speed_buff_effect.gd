class_name ReptileSpeedBuffEffect
extends CardEffect
## ON_COMBAT_START: speed up EVERY reptile in the battle — including enemy
## reptiles (Warming's double edge).

@export var amount: float = 0.5


func _init() -> void:
	hook = Enums.EffectHook.ON_COMBAT_START


func on_event(ctx: Dictionary) -> Array:
	var state: CombatState = ctx["state"]
	var ev: Array = []
	for u in state.units:
		if u.reptile:
			u.stats.move_speed_mult += amount
			ev.append({ "type": "speed_buff", "unit": u.team, "amount": amount })
	return ev


func describe() -> String:
	return "all reptiles +%.1f speed" % amount
