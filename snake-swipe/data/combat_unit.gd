class_name CombatUnit
extends RefCounted
## One combatant on the grid. Pure runtime data so the sim/AI can clone and
## dry-run it without touching the scene tree.

var team: int = Enums.Team.PLAYER
var cell: Vector2i = Vector2i.ZERO
var facing: int = Enums.Facing.SOUTH
var health: int = 1
var stats: StatBlock = null
var effects: Array = []     ## resolved CardEffect list from this unit's cards
var statuses: Array = []    ## runtime StatusEffect instances (poison, block, miss)
var reptile: bool = false   ## creature typing (Warming buffs reptiles)
var used_actives: Array = []  ## active effects already spent this battle


func is_alive() -> bool:
	return health > 0


func clone() -> CombatUnit:
	var u := CombatUnit.new()
	u.team = team
	u.cell = cell
	u.facing = facing
	u.health = health
	u.stats = stats.clone() if stats != null else StatBlock.new()
	u.effects = effects   # effects are immutable shared resources
	u.reptile = reptile
	u.used_actives = used_actives.duplicate()
	for s in statuses:
		u.statuses.append(s.clone())
	return u
