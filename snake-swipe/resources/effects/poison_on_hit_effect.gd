class_name PoisonOnHitEffect
extends CardEffect
## ON_HIT_DEALT: when the owner lands a hit, poison the target (Poison Glands).
## Default F (CARDS §6): any landed hit applies it, not just counters.

@export var magnitude: int = 1
@export var turns: int = 3


func _init() -> void:
	hook = Enums.EffectHook.ON_HIT_DEALT


func on_event(ctx: Dictionary) -> Array:
	var target: CombatUnit = ctx.get("other_unit")
	if target == null:
		return []
	target.statuses.append(StatusEffect.poison(magnitude, turns))
	return [{ "type": "poison_applied", "unit": target.team, "magnitude": magnitude, "turns": turns }]


func describe() -> String:
	return "on hit: poison %d for %d turns" % [magnitude, turns]
