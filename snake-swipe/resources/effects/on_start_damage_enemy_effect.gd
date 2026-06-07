class_name OnStartDamageEnemyEffect
extends CardEffect
## ON_COMBAT_START: deal burst damage to the (single) enemy (AWP).

@export var amount: int = 7


func _init() -> void:
	hook = Enums.EffectHook.ON_COMBAT_START


func on_event(ctx: Dictionary) -> Array:
	var target: CombatUnit = ctx.get("other_unit")
	if target == null:
		return []
	target.health -= amount
	var ev: Array = [{
		"type": "start_strike", "attacker": ctx["self_unit"].team,
		"defender": target.team, "damage": amount, "defender_hp": target.health,
	}]
	if not target.is_alive():
		ev.append({ "type": "death", "unit": target.team })
	return ev


func describe() -> String:
	return "deal %d to the enemy at start" % amount
