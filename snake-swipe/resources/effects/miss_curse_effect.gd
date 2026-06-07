class_name MissCurseEffect
extends CardEffect
## ON_COMBAT_START: afflict the owner with the Miss curse (self-poison that
## reflects to the enemy if the owner lands a hit). Works whether you keep it
## (risky combo) or gift it (sabotage).

@export var damage: int = 2
@export var turns: int = 2


func _init() -> void:
	hook = Enums.EffectHook.ON_COMBAT_START


func on_event(ctx: Dictionary) -> Array:
	var u: CombatUnit = ctx["self_unit"]
	u.statuses.append(StatusEffect.miss(damage, turns))
	return [{ "type": "miss_applied", "unit": u.team }]


func describe() -> String:
	return "self-poison %d for %d turns; reflect on hit" % [damage, turns]
