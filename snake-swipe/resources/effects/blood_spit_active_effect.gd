class_name BloodSpitActiveEffect
extends CardEffect
## ACTIVE (Blood Spit): pay `self_cost` HP, then deal `damage` to every enemy
## within `radius` cells (Chebyshev) of the owner.

@export var self_cost: int = 1
@export var damage: int = 3
@export var radius: int = 2


func _init() -> void:
	hook = Enums.EffectHook.ACTIVE


func ability_label() -> String:
	return "Blood Spit"


func activate(ctx: Dictionary) -> Array:
	var state: CombatState = ctx["state"]
	var u: CombatUnit = ctx["self_unit"]
	u.health -= self_cost
	var ev: Array = [{ "type": "self_damage", "unit": u.team, "damage": self_cost, "hp": u.health }]
	for o in state.units:
		if o == u or not o.is_alive() or o.team == u.team:
			continue
		var dist: int = maxi(absi(o.cell.x - u.cell.x), absi(o.cell.y - u.cell.y))
		if dist <= radius:
			o.health -= damage
			ev.append({
				"type": "strike", "attacker": u.team, "defender": o.team,
				"damage": damage, "defender_hp": o.health, "crit": false,
			})
			if not o.is_alive():
				ev.append({ "type": "death", "unit": o.team })
	if not u.is_alive():
		ev.append({ "type": "death", "unit": u.team })
	return ev
