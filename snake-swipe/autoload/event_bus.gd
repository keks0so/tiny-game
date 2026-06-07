extends Node
## Global signal relay — the sole decoupling seam between sim, UI and
## progression (DESIGN.md §6). No logic lives here.

# Draft
signal draft_started(hand: Array)
signal card_assigned(card: Card, action: int)   ## action = Enums.SwipeAction
signal draft_rejected(reason: String)
signal draft_completed

# Combat
signal combat_started(state: CombatState)
signal turn_started(team: int)
signal combat_event(event: Dictionary)          ## move / strike / death / bump
signal combat_ended(winner_team: int)

# Progression
signal xp_gained(amount: int, total: int)
signal leveled_up(new_level: int)
signal run_started
signal run_ended(won: bool, round_reached: int)
