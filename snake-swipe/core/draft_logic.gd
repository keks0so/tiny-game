class_name DraftLogic
extends RefCounted
## Pure draft-constraint rules. No engine deps.
##
## Confirmed rules (DESIGN.md §2.6):
##  - WEIGHT cap applies to carried weight + this round's taken weight.
##  - COUNT cap applies only to cards taken THIS round; carried reward
##    cards are EXCLUDED from the count cap but their weight IS counted.

## Can a card of `card_weight` be assigned to a side, given how much it has
## already taken this round and the weight it carried in from prior rounds?
static func can_assign(
		round_count: int,
		round_weight: int,
		carried_weight: int,
		card_weight: int,
		weight_cap: int = Balance.DRAFT_WEIGHT_CAP,
		count_cap: int = Balance.DRAFT_CARD_MAX) -> bool:
	if round_count + 1 > count_cap:
		return false
	if carried_weight + round_weight + card_weight > weight_cap:
		return false
	return true


## Why an assignment is illegal (for UI feedback). "" means it is legal.
static func reject_reason(
		round_count: int,
		round_weight: int,
		carried_weight: int,
		card_weight: int,
		weight_cap: int = Balance.DRAFT_WEIGHT_CAP,
		count_cap: int = Balance.DRAFT_CARD_MAX) -> String:
	if round_count + 1 > count_cap:
		return "count_cap"
	if carried_weight + round_weight + card_weight > weight_cap:
		return "weight_cap"
	return ""
