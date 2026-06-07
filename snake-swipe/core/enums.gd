class_name Enums
extends RefCounted
## Shared enums for the whole game. Pure data, no engine deps.

enum CardType { EQUIPMENT, STYLE, MISC, ABILITY, SUMMON, CURSE }
enum SwipeAction { SKIP, TAKE, GIVE }   ## up / left / right respectively
enum Facing { NORTH, EAST, SOUTH, WEST }
enum Team { PLAYER, ENEMY }
enum CellShape { SQUARE, HEX, DIAMOND }
enum MovementStyle { NORMAL, ZIGZAG }   ## Mecha-Paws = ZIGZAG
enum Race { SNAKE, HEDGEHOG, FROG, MOUSE }
enum UnitClass { WARRIOR, ROGUE, MAGE, PRIEST }
enum WeaponSlot { SHIELD, DAGGER, STAFF, AMULET }
enum BattleCardTarget { NONE, UNIT, CELL }

## Lifecycle points an effect can hook into (DESIGN.md §5.3).
enum EffectHook {
	PASSIVE_STAT,      ## folds into the resolved StatBlock
	ON_COMBAT_START,   ## fires once when the fight begins (most "passive" cards)
	ON_TURN_START,     ## fires at the start of the owner's turn
	ON_HIT_DEALT,      ## fires after the owner lands a hit
	ON_HIT_TAKEN,      ## fires before the owner takes a hit (can negate)
	ARENA_MODIFIER,    ## alters the grid / rules (level-up modifiers)
	ACTIVE,            ## player triggers it during combat (ability bar)
}

## Runtime status instances carried on a unit.
enum StatusKind { POISON, BLOCK, MISS }
