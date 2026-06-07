class_name EnemyAI
extends RefCounted
## Greedy utility AI, right-sized for 1v1 on a tiny grid (DESIGN.md §5.4):
##   strike if a direction would hit the foe, else step closer, else avoid bumps.
## Pure: reads the state, returns a facing. No mutation, no nodes.

const _FACINGS: Array[int] = [
	Enums.Facing.NORTH, Enums.Facing.EAST, Enums.Facing.SOUTH, Enums.Facing.WEST,
]


static func choose(state: CombatState, me: CombatUnit) -> int:
	var foe: CombatUnit = state.first_other(me)
	if foe == null:
		return me.facing

	var best_facing: int = me.facing
	var best_score: float = -INF
	for f in _FACINGS:
		var target: Vector2i = me.cell + CombatSim.facing_to_vec(f)
		var score: float
		if target == foe.cell:
			score = 1000.0                     # land a hit — top priority
		elif state.in_bounds(target):
			var dist: int = _manhattan(target, foe.cell)
			score = 100.0 - float(dist)        # get closer
		else:
			score = -100.0                     # wasted turn into a wall
		if score > best_score:
			best_score = score
			best_facing = f
	return best_facing


static func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)
