class_name AutoBattleState
extends RefCounted
## Pure auto-chess battle state. No nodes or rendering.

var grid_size: Vector2i = Vector2i(5, 6)
var tick: int = 0
var units: Array = []          ## Array[AutoBattleUnit]
var player_hand: Array = []    ## Array[BattleCardInstance]
var enemy_hand: Array = []     ## Array[BattleCardInstance]
var rng: RandomNumberGenerator = null


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < grid_size.x and c.y < grid_size.y


func unit_at(c: Vector2i):
	for unit in units:
		if unit.is_alive() and unit.cell == c:
			return unit
	return null


func living_units_for_team(team: int) -> Array:
	return units.filter(func(unit): return unit.team == team and unit.is_alive())


func living_units() -> Array:
	return units.filter(func(unit): return unit.is_alive())


func clone():
	var state = get_script().new()
	state.grid_size = grid_size
	state.tick = tick
	state.rng = null
	for unit in units:
		state.units.append(unit.clone())
	for card in player_hand:
		state.player_hand.append(card.clone())
	for card in enemy_hand:
		state.enemy_hand.append(card.clone())
	return state
