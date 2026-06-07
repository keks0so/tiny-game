class_name CardEffect
extends Resource
## Base class for composable card effects (DESIGN.md §5.3). Each effect declares
## one lifecycle hook. Subclasses override the relevant method. Adding a new
## card power = a new CardEffect subclass; combat/draft code never changes.
##
## on_event context dictionary keys:
##   "state"      -> CombatState
##   "self_unit"  -> the owner CombatUnit
##   "other_unit" -> the opposing CombatUnit (may be null)

@export var hook: int = Enums.EffectHook.PASSIVE_STAT


func describe() -> String:
	return "effect"


## PASSIVE_STAT effects fold themselves into the resolved StatBlock.
func apply_stats(_stats: StatBlock) -> void:
	pass


## Triggered effects act on the context and return a list of event dicts.
## ctx may also carry "run" (RunState) for effects that touch the inventory.
func on_event(_ctx: Dictionary) -> Array:
	return []


## ACTIVE effects: invoked by the player from the ability bar during combat.
func activate(_ctx: Dictionary) -> Array:
	return []


## Player-facing label for the ability bar (active effects).
func ability_label() -> String:
	return "Ability"

