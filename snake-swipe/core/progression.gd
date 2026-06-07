class_name Progression
extends RefCounted
## Pure XP / leveling math. No engine deps.

## Adds `gained` XP to (level, xp) and resolves any level-ups.
## Returns { "level": int, "xp": int, "level_ups": int }.
static func add_xp(level: int, xp: int, gained: int) -> Dictionary:
	level = max(1, level)
	xp = max(0, xp + gained)
	var ups: int = 0
	while xp >= Balance.xp_cost_for_level(level):
		xp -= Balance.xp_cost_for_level(level)
		level += 1
		ups += 1
	return { "level": level, "xp": xp, "level_ups": ups }
