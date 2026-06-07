class_name Balance
extends RefCounted
## Central tunable constants + the core formulas. Pure & static so it is
## trivially unit-testable and has a single source of truth for balance.
##
## KEYSTONE INVARIANT (see DESIGN.md §1): weight buys combat power.
## More total weight -> more HP and more attack, but you move later
## (lower weight strikes first) and earn less XP. That is the core triangle.

# ---- Draft ----
const DRAFT_HAND_SIZE: int = 10
const DRAFT_WEIGHT_CAP: int = 12   ## fallback weight cap if no per-round value
const DRAFT_CARD_MAX: int = 5      ## max visible battle hand cards per side
const AUTO_HAND_MAX: int = 5

# ---- Non-linear weight-cap schedule ----
# Trends up with seeded dips so the player can't predict the next cap.
const CAP_BASE: int = 7
const CAP_GROWTH: int = 4          ## average rise per round
const CAP_JITTER_LO: int = -5      ## allows genuine downfalls
const CAP_JITTER_HI: int = 5
const CAP_FLOOR: int = 6

# ---- Weight -> combat power ----
const BASE_MAX_HP: int = 10
const HP_PER_WEIGHT: float = 2.0
const BASE_ATTACK: int = 1
const ATTACK_PER_WEIGHT: float = 0.5
const BASE_DEFENSE: int = 0

# ---- XP (uses TOTAL ACCUMULATED weight, per locked decision #9) ----
const XP_BASE: int = 10
const XP_PER_ENEMY_WEIGHT: int = 2   ## fighting a heavier enemy pays more
const XP_PER_GAP: int = 5            ## "fighting up" (enemy heavier than you) pays extra

# ---- Leveling (spend-XP model) ----
const LEVEL_BASE_COST: int = 50
const LEVEL_COST_STEP: int = 25

# ---- Combat ----
const MIN_HIT_DAMAGE: int = 1        ## a connected hit always does at least this
const MAX_COMBAT_TURNS: int = 200    ## safety cap against infinite stalemates


## Max HP a unit gets for a given total weight. Monotonic increasing.
static func max_hp_for_weight(total_weight: int) -> int:
	return BASE_MAX_HP + int(floor(float(total_weight) * HP_PER_WEIGHT))


## Attack a unit gets for a given total weight. Monotonic increasing.
static func attack_for_weight(total_weight: int) -> int:
	return BASE_ATTACK + int(floor(float(total_weight) * ATTACK_PER_WEIGHT))


## XP earned for winning a fight. Rewards heavier opponents and "fighting up".
static func xp_for_win(player_weight: int, enemy_weight: int) -> int:
	var gap: int = max(0, enemy_weight - player_weight)
	return XP_BASE + XP_PER_ENEMY_WEIGHT * enemy_weight + XP_PER_GAP * gap


## XP cost to advance FROM `level` to `level + 1`.
static func xp_cost_for_level(level: int) -> int:
	return LEVEL_BASE_COST + (max(1, level) - 1) * LEVEL_COST_STEP


## Per-round draft weight cap: an upward trend with seeded dips, so the player
## never knows the next round's budget. Deterministic per (run seed, round).
static func weight_cap_for_round(round_index: int, run_seed: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(run_seed) + round_index * 7919   # prime mix, stable per round
	var base: int = CAP_BASE + CAP_GROWTH * round_index
	var jitter: int = rng.randi_range(CAP_JITTER_LO, CAP_JITTER_HI)
	return max(CAP_FLOOR, base + jitter)


static func auto_weight_cap_for_round(round_index: int) -> int:
	if round_index <= 0:
		return 10
	if round_index == 1:
		return 12
	if round_index == 2:
		return 14
	return 16
