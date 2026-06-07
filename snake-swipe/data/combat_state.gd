class_name CombatState
extends RefCounted
## The full grid-combat snapshot. Pure data; cloneable for AI dry-runs.

var grid_size: Vector2i = Vector2i(7, 7)
var cell_shape: int = Enums.CellShape.SQUARE
var units: Array = []   ## Array[CombatUnit]; exactly [player, enemy] for now
var rng: RandomNumberGenerator = null  ## seeded per combat; null => deterministic (no crit/dodge)


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < grid_size.x and c.y < grid_size.y


## The living unit occupying a cell, or null.
func unit_at(c: Vector2i) -> CombatUnit:
	for u in units:
		if u.is_alive() and u.cell == c:
			return u
	return null


func living_units() -> Array:
	return units.filter(func(u): return u.is_alive())


func unit_for_team(team: int) -> CombatUnit:
	for u in units:
		if u.team == team:
			return u
	return null


func first_other(me: CombatUnit) -> CombatUnit:
	for u in units:
		if u != me and u.is_alive():
			return u
	return null


## Turn order: LOWER total weight strikes first (locked decision #9).
## Ties broken by higher move_speed_mult, then PLAYER before ENEMY (stable).
func turn_order() -> Array:
	var order: Array = units.duplicate()
	order.sort_custom(func(a, b):
		if a.stats.total_weight != b.stats.total_weight:
			return a.stats.total_weight < b.stats.total_weight
		if a.stats.move_speed_mult != b.stats.move_speed_mult:
			return a.stats.move_speed_mult > b.stats.move_speed_mult
		return a.team < b.team
	)
	return order


func clone() -> CombatState:
	var c := CombatState.new()
	c.grid_size = grid_size
	c.cell_shape = cell_shape
	c.rng = null  # dry-runs stay deterministic; never consume the live rng
	for u in units:
		c.units.append(u.clone())
	return c
