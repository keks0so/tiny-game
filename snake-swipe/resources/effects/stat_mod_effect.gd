class_name StatModEffect
extends CardEffect
## PASSIVE_STAT: add to or multiply a named stat. Resolved by EffectResolver
## with all ADDs applied before all MULTs (deterministic stacking).

enum Op { ADD, MULT }

@export var stat: StringName = &"attack"
@export var op: int = Op.ADD
@export var value: float = 0.0


func apply_stats(stats: StatBlock) -> void:
	var cur: float = stats.get_stat(stat)
	if op == Op.ADD:
		stats.set_stat(stat, cur + value)
	else:
		stats.set_stat(stat, cur * value)


func describe() -> String:
	return "%s %s %s" % [stat, ("+" if op == Op.ADD else "x"), value]
