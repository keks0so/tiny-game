class_name RunState
extends RefCounted
## Transient per-run state (DESIGN.md §5.1). Player HP + build accumulate
## across rounds; each enemy is fresh. Persisted to run.json later.

var round_index: int = 0
var player_inventory: Array = []   ## Array[Card] — the carried/accumulated build
var enemy_inventory: Array = []    ## Array[Card] — this round's enemy
var player_hand: Array = []        ## Array[Card] — visible auto-battle hand + carryover
var enemy_hand: Array = []         ## Array[Card] — visible enemy hand, discarded after battle
var player_squad: Array = []       ## Array[UnitDef]
var equipped_weapons: Dictionary = {} ## unit index -> WeaponDef
var skipped_cards: Array = []      ## Array[Card] — feeds the boss later
var persistent_player_hp: int = -1 ## -1 = not yet initialised (set on first combat)
var xp: int = 0
var level: int = 1
var rng_seed: int = 0
var draft_weight_cap: int = Balance.DRAFT_WEIGHT_CAP   ## set per round (non-linear)


static func _inventory_weight(inv: Array) -> int:
	var w: int = 0
	for c in inv:
		w += c.weight
	return w


func player_total_weight() -> int:
	return _inventory_weight(player_inventory)


func enemy_total_weight() -> int:
	return _inventory_weight(enemy_inventory)


func player_hand_weight() -> int:
	return _inventory_weight(player_hand)


func enemy_hand_weight() -> int:
	return _inventory_weight(enemy_hand)
