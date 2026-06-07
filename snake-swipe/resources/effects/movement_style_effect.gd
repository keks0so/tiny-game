class_name MovementStyleEffect
extends CardEffect
## PASSIVE_STAT: sets the owner's movement style (Mecha-Paws = ZIGZAG).

@export var style: int = Enums.MovementStyle.ZIGZAG


func apply_stats(stats: StatBlock) -> void:
	stats.movement_style = style


func describe() -> String:
	return "zigzag movement"
