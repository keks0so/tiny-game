class_name ShedSkinEffect
extends CardEffect
## ON_COMBAT_START: discard a random OTHER card from the saved inventory and
## restore the owner to full health. Needs ctx["run"].

func _init() -> void:
	hook = Enums.EffectHook.ON_COMBAT_START


func on_event(ctx: Dictionary) -> Array:
	var u: CombatUnit = ctx["self_unit"]
	var run = ctx.get("run")
	var state: CombatState = ctx["state"]
	var ev: Array = []

	if run != null and u.team == Enums.Team.PLAYER and run.player_inventory.size() > 0:
		var idxs: Array = []
		for i in run.player_inventory.size():
			if run.player_inventory[i].id != &"shed_skin":
				idxs.append(i)
		if idxs.size() > 0:
			var pick: int = idxs[0]
			if state.rng != null:
				pick = idxs[state.rng.randi() % idxs.size()]
			var discarded = run.player_inventory[pick]
			run.player_inventory.remove_at(pick)
			ev.append({ "type": "discard", "card": discarded.id })

	u.health = u.stats.max_health
	ev.append({ "type": "heal_full", "unit": u.team, "hp": u.health })
	return ev


func describe() -> String:
	return "discard a random card, heal to full"
