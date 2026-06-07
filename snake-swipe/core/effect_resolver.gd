class_name EffectResolver
extends RefCounted
## Folds a unit's card effects into a resolved StatBlock and indexes triggered
## effects by hook (DESIGN.md §5.3). Pure & testable.

## Base stats from total weight, then PASSIVE_STAT effects: all ADDs, then all
## MULTs (deterministic order, no spaghetti).
static func resolve_stats(total_weight: int, cards: Array) -> StatBlock:
	var stats := StatBlock.from_weight(total_weight)
	var adds: Array = []
	var mults: Array = []
	for c in cards:
		for e in c.effects:
			if e.hook != Enums.EffectHook.PASSIVE_STAT:
				continue
			if e is StatModEffect and e.op == StatModEffect.Op.MULT:
				mults.append(e)
			else:
				adds.append(e)
	for e in adds:
		e.apply_stats(stats)
	for e in mults:
		e.apply_stats(stats)
	return stats


## All effects across a card list with the given hook (for runtime dispatch).
static func collect_effects(cards: Array, hook: int) -> Array:
	var out: Array = []
	for c in cards:
		for e in c.effects:
			if e.hook == hook:
				out.append(e)
	return out


## Every effect across a card list (attached to the combat unit).
static func all_effects(cards: Array) -> Array:
	var out: Array = []
	for c in cards:
		for e in c.effects:
			out.append(e)
	return out
