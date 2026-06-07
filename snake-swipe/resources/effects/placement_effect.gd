class_name PlacementEffect
extends CardEffect
## ON_COMBAT_START: reposition the owner to the center of the grid (Boot).

func _init() -> void:
	hook = Enums.EffectHook.ON_COMBAT_START


func on_event(ctx: Dictionary) -> Array:
	var state: CombatState = ctx["state"]
	var u: CombatUnit = ctx["self_unit"]
	u.cell = Vector2i(state.grid_size.x / 2, state.grid_size.y / 2)
	return [{ "type": "placement", "unit": u.team, "to": u.cell }]


func describe() -> String:
	return "start at center"
