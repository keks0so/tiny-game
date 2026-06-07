class_name StatBlock
extends RefCounted
## Resolved combat stats for one unit. Runtime state (never persisted).
##
## Engine fields below are the canonical store; the designer-facing 5 hero
## stats map onto them (DESIGN/CARDS §1):
##   Damage -> attack   Toughness -> max_health   Density -> defense
##   Dexterity -> move_range / move_speed_mult     Persuasion -> (deferred)
## Coolness is a compound combat stat -> crit + evasion (seeded RNG).

var max_health: int = Balance.BASE_MAX_HP   ## Toughness
var attack: int = Balance.BASE_ATTACK       ## Damage
var defense: int = Balance.BASE_DEFENSE     ## Density (flat damage reduction)
var move_range: int = 1                     ## Dexterity (reach)
var move_speed_mult: float = 1.0            ## Dexterity (initiative tie-break)
var extra_actions: int = 0                  ## +Fang: extra ATTACK actions beyond the first
var coolness: int = 0                       ## Crit + Evasion pool
var movement_style: int = Enums.MovementStyle.NORMAL  ## Mecha-Paws = ZIGZAG
var total_weight: int = 0

## Names addressable by data-driven StatModEffect.
const STAT_NAMES := [
	&"attack", &"max_health", &"defense", &"move_range",
	&"move_speed_mult", &"extra_actions", &"coolness",
]


## Build a StatBlock purely from a unit's total weight (the power baseline).
static func from_weight(total_weight: int) -> StatBlock:
	var s := StatBlock.new()
	s.total_weight = total_weight
	s.max_health = Balance.max_hp_for_weight(total_weight)
	s.attack = Balance.attack_for_weight(total_weight)
	s.defense = Balance.BASE_DEFENSE
	return s


func get_stat(name: StringName) -> float:
	match name:
		&"attack": return attack
		&"max_health": return max_health
		&"defense": return defense
		&"move_range": return move_range
		&"move_speed_mult": return move_speed_mult
		&"extra_actions": return extra_actions
		&"coolness": return coolness
	return 0.0


func set_stat(name: StringName, value: float) -> void:
	match name:
		&"attack": attack = int(round(value))
		&"max_health": max_health = int(round(value))
		&"defense": defense = int(round(value))
		&"move_range": move_range = int(round(value))
		&"move_speed_mult": move_speed_mult = value
		&"extra_actions": extra_actions = int(round(value))
		&"coolness": coolness = int(round(value))


# Coolness -> derived combat chances (seeded RNG applies these).
func crit_chance() -> float:
	return clampf(float(coolness) * 0.5, 0.0, 75.0) / 100.0


func evasion_chance() -> float:
	return clampf(float(coolness) * 0.5, 0.0, 75.0) / 100.0


func crit_multiplier() -> float:
	return 1.5


func clone() -> StatBlock:
	var s := StatBlock.new()
	s.max_health = max_health
	s.attack = attack
	s.defense = defense
	s.move_range = move_range
	s.move_speed_mult = move_speed_mult
	s.extra_actions = extra_actions
	s.coolness = coolness
	s.movement_style = movement_style
	s.total_weight = total_weight
	return s
