class_name StatusEffect
extends RefCounted
## A runtime status instance carried on a unit (poison DoT, block charges).
## Pure data; CombatSim ticks/consumes these.

var kind: int = Enums.StatusKind.POISON
var magnitude: int = 0   ## poison: damage per turn; block: remaining charges
var turns_left: int = 0  ## poison only


static func poison(damage: int, turns: int) -> StatusEffect:
	var s := StatusEffect.new()
	s.kind = Enums.StatusKind.POISON
	s.magnitude = damage
	s.turns_left = turns
	return s


static func block(charges: int) -> StatusEffect:
	var s := StatusEffect.new()
	s.kind = Enums.StatusKind.BLOCK
	s.magnitude = charges
	return s


## Miss: poisons the owner for `damage` per turn over `turns`. If the owner
## lands a hit while afflicted, it is removed and reflected to the victim as
## poison of (damage + 1) for `turns` (handled in CombatSim).
static func miss(damage: int, turns: int) -> StatusEffect:
	var s := StatusEffect.new()
	s.kind = Enums.StatusKind.MISS
	s.magnitude = damage
	s.turns_left = turns
	return s


func clone() -> StatusEffect:
	var s := StatusEffect.new()
	s.kind = kind
	s.magnitude = magnitude
	s.turns_left = turns_left
	return s
