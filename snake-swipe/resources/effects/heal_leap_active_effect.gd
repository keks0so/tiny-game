class_name HealLeapActiveEffect
extends CardEffect
## ACTIVE (Tasty Spring): heal, then leap `leap` cells forward (jump over a gap)
## if the landing cell is in-bounds and empty.

@export var heal: int = 3
@export var leap: int = 2


func _init() -> void:
	hook = Enums.EffectHook.ACTIVE


func ability_label() -> String:
	return "Tasty Spring"


func activate(ctx: Dictionary) -> Array:
	var state: CombatState = ctx["state"]
	var u: CombatUnit = ctx["self_unit"]
	u.health = min(u.health + heal, u.stats.max_health)
	var ev: Array = [{ "type": "heal", "unit": u.team, "amount": heal, "hp": u.health }]
	var dest: Vector2i = u.cell + CombatSim.facing_to_vec(u.facing) * leap
	if state.in_bounds(dest) and state.unit_at(dest) == null:
		u.cell = dest
		ev.append({ "type": "leap", "unit": u.team, "to": dest })
	return ev
