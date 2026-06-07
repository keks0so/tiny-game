# Auto-Chess Redesign Vertical Slice Design

Date: 2026-06-08

## Purpose

Redesign the current `snake-swipe` prototype from sequential 1v1 turn-based combat into a mobile-friendly auto-chess battle stage with persistent squad identity, swipe drafting, visible hands, weight-capped card selection, and player-only weapon rewards.

This spec defines the first playable vertical slice. It intentionally defers the boss system, full card pool implementation, save/meta progression, polished art, and complex enemy planning.

## Current Context

The existing Godot project lives in `snake-swipe/`.

Useful existing patterns:

- Pure combat rules in `core/combat_sim.gd`.
- Runtime data in `data/` as `RefCounted`.
- Card/effect definitions under `resources/`.
- `RunManager` owns run state and combat setup.
- Draft screen already supports take/give/skip interaction, but real mobile swipes need to become the primary interaction.

Important current limitations:

- Combat assumes effectively 1 player unit and 1 enemy unit.
- Combat is turn-based, not fixed-tick auto-battle.
- Status durations are turn-based.
- Enemy AI is 1v1 direction selection.
- Current battle view has two markers only.

## Core Loop

1. Before a run, the player chooses a squad.
2. Squad composition persists during the run.
3. Each round begins with swipe draft.
4. Drafted cards become visible battle hands for player and enemy.
5. Player positions allied units before battle.
6. Battle runs automatically on a fixed-tick simulation.
7. Player can pause battle by tapping cards and play one or more cards.
8. On victory, player chooses 1 usable weapon reward.
9. Next round increases weight cap and repeats.

## Squad Rules

- Max 3 player units.
- Max 3 enemy units.
- Battles may use fewer units on either side.
- Duplicate races are allowed.
- Duplicate classes are allowed.
- Player squad composition is chosen or changed before a run.
- During a run, squad composition remains stable.
- Between battles, the player may reposition units but not freely replace squad members.
- Unit HP refreshes to full at the start of each battle.
- Player units should not have substantially higher base stats than enemy units.
- Player advantage should come from deck building, card management, card timing, positioning, and weapons.

## Races

Races provide individual identity and count synergies.

| Race | Individual Trait |
| --- | --- |
| Snake | Poison pressure. Basic attacks or snake-tag effects interact with poison. |
| Hedgehog | Reflect/counter-damage identity. Baseline reflect target is 10% received hit damage. |
| Frog | Mobility/disruption identity through jumps, pulls, mud, and portals. |
| Mouse | Evasion/tempo identity through dodges, holes, smoke, and small tools. |

## Classes

Classes define default combat role and weapon slot.

| Class | Default Role | Weapon Slot |
| --- | --- | --- |
| Warrior | Melee frontline tank/control. | Shield |
| Rogue | Melee burst, traps, smoke, backline pressure. | Dagger |
| Mage | Ranged damage, AoE, control, portals. | Magician's staff |
| Priest | Ranged support, healing, shielding, cleansing, limited fallback damage. | Amulet |

Default attacks:

- Warrior: melee, adjacent enemies.
- Rogue: melee, adjacent enemies.
- Mage: range 3 damage, no line-of-sight requirement.
- Priest: range 3 support attack.
  - Heals lowest-HP damaged ally in range first.
  - If no damaged ally is available, makes a weak enemy attack.

Default targeting:

- All non-priest units target nearest enemy.
- Priests target lowest-HP damaged ally first.
- More advanced class targeting is deferred to cards, weapons, or later AI improvements.

## Count Synergies

Race and class count synergies apply symmetrically to player and enemy squads.

- Synergies are computed from active squad composition at battle start.
- Max squad size is 3, so synergies use 2-unit and 3-unit breakpoints.
- Synergies should be weaker than weapons and specific cards.

Race synergy direction:

| Race | 2-Unit Synergy | 3-Unit Synergy |
| --- | --- | --- |
| Snake | Poison lasts +1 tick. | First poisoned enemy each battle spreads 1 poison to nearest enemy. |
| Hedgehog | Reflect damage increases slightly. | First hedgehog below half HP makes all hedgehogs curl up briefly. |
| Frog | First jump/leap starts sooner. | First frog leap creates a splash that slows nearby enemies. |
| Mouse | Mouse units gain a small dodge bonus. | First mouse below half HP makes all mice scurry faster briefly. |

Class synergy direction:

| Class | 2-Unit Synergy | 3-Unit Synergy |
| --- | --- | --- |
| Warrior | Warriors start with a small shield. | First warrior shield break deals 1 damage to adjacent enemies. |
| Rogue | Rogues deal +1 damage on first hit. | First rogue kill gives all rogues brief attack speed. |
| Mage | Mage AoE/card effects affect one extra target where readable. | First mage card each battle repeats at 50% value on nearby valid target. |
| Priest | Priest heals/shields are slightly stronger. | First allied death triggers a small team heal, not a revive. |

## Board And Movement

- Board size: fixed 5x6 grid.
- Player deployment: bottom side.
- Enemy deployment: top side.
- Default deployment zone: 2 rows per side.
- Movement: 4-direction grid movement only.
- No diagonal movement by default.
- Special cards may jump, pull, swap, root, slow, or teleport.
- Ranged attacks use distance only and ignore line of sight.

## Battle Timing

Battle uses fixed simulation ticks.

- Pure simulation advances in fixed steps, not frame delta.
- Units act when movement, attack, or effect cooldowns are ready.
- Scene code animates emitted events but does not own rules.
- Card effects resolve on simulation ticks.
- Enemy card AI evaluates cards during fixed-tick simulation.

## Card Play

- No mana, energy, or separate in-battle play resource.
- If a card is in hand and timing/targeting is valid, it can be played.
- Most cards use automatic targeting.
- Manual targeting should be a minority and require at most one tap after card selection.
- Good manual-target candidates:
  - trap tile placement
  - portal/swap cards
  - direct damage cards
  - resurrection target choice when multiple dead allies exist

Player card pause:

- Tapping a card pauses battle simulation.
- While paused, player may play one or more cards.
- Tapping outside hand/targeting UI resumes battle.
- Played cards queue effects and resolve on the next simulation tick.

Enemy card play:

- Enemy does not dump cards immediately.
- Enemy uses utility timing.
- Heal waits for meaningful damage.
- Shield prefers pressured/frontline units.
- AoE prefers clusters.
- Traps prefer active paths.
- Curses should be played when they hurt player more than enemy.
- Since enemy unplayed cards disappear after battle, AI becomes more willing to spend cards as battle progresses.
- Start with simple utility scoring, not deep lookahead.

## Draft And Hands

Keep the swipe draft flow.

- Swipe left: take for player.
- Swipe right: give to enemy.
- Swipe up: skip.
- Real touch swipes must work on mobile.
- Buttons may remain only as debug/test helpers.
- Skipped cards disappear.
- Skipped cards do not feed a boss system in this vertical slice.

Battle hand:

- All drafted battle cards are visible immediately at battle start.
- Max 5 cards per side.
- No hidden draw pile in the first implementation.
- Player unplayed cards carry forward.
- Enemy unplayed cards disappear after battle.
- If player carryover plus new cards exceeds 5, newer cards automatically replace older carried cards.

## Weight Cap

Keep the draft weight-cap system.

- Cards have weights.
- Weight remains the main deck-building budget pressure alongside the 5-card hand cap.
- Weight represents burden, power budget, and draft cost.
- Curse/risky cards can be heavy when they create strong self-use or enemy-sabotage leverage.
- Initial candidate card weights use a 1-6 scale.

Chosen initial cap curve:

| Fight | Cap |
| --- | ---: |
| 1 | 10 |
| 2 | 12 |
| 3 | 14 |
| 4+ / future boss setup | 16 |

The 5-card hand cap stays fixed, so run progression means heavier hands rather than wider hands.

## Weapons

Weapons are player-only rewards for the first design.

- After victory, player chooses 1 of 3 offered weapons.
- Weapon offers are filtered to classes present in current squad.
- Player should not be offered unusable weapons.
- Weapon equips only to matching class slot:
  - Warrior: shield.
  - Rogue: dagger.
  - Mage: magician's staff.
  - Priest: amulet.
- If a matching unit has an empty slot, the new weapon goes to an empty matching slot.
- If only one matching unit exists and already has a weapon, the new weapon replaces the old one.
- If multiple matching units all already have weapons, the new weapon equips randomly to one matching unit and replaces that old weapon.
- Replaced weapons disappear.
- No weapon inventory in the first design.

Weapon candidate set:

| Class | Weapon | Effect |
| --- | --- | --- |
| Warrior | Holdfast Shield | First time below 50% HP, gain a shield. |
| Warrior | Taunt Buckler | Battle start: nearby enemies prefer targeting this unit briefly. |
| Warrior | Spiked Guard | When hit, deal small flat return damage. |
| Rogue | Backstab Dagger | First side/behind hit deals bonus direct damage. |
| Rogue | Quickfang Dagger | After a kill, gain brief attack speed. |
| Rogue | Smoke Dagger | Once per battle after taking damage, dodge next hit. |
| Mage | Spark Staff | Every third attack chains small damage nearby. |
| Mage | Frost Staff | First enemy hit is slowed briefly. |
| Mage | Ember Staff | Attacks apply tiny burn for a few seconds. |
| Priest | Mercy Amulet | Every few seconds, heal lowest-HP ally. |
| Priest | Ward Amulet | Battle start: shield nearest ally. |
| Priest | Cleanse Amulet | Once per battle, cleanse lowest-HP ally; if none, heal a little. |

## Card Pool Direction

The future full expansion uses Option B:

- 32 race/class-combo cards.
- Exactly 2 cards per race-class pair.
- 13 flexible cards.

Class tags are synergy labels, not play restrictions.

- Any side may draft/play any card it can afford.
- A priest-oriented card can be taken with no priest units.
- Most class-oriented cards should have a baseline effect plus stronger matching-class/race effect.
- A few high-power build-around cards may be risky or weak without matching units.

Curse/ambiguous cards are important.

- Some cards should be useful on yourself but risky.
- The same cards should often be useful on enemies as sabotage.
- Curse cards should create "who should hold this?" decisions, not pure trash.

## Vertical Slice Content Scope

Implement a small card subset first, not all 45 cards.

Recommended first subset should cover:

- At least one shield/defense card.
- At least one curse/risky card.
- At least one trap or tile card.
- At least one poison card.
- At least one heal card.
- At least one AoE/card with friendly-fire risk.

The 45-card candidate list remains in `docs/superpowers/brainstorming/auto-chess-redesign-notes.md` as a content backlog.

Summon cards may exist in the later full card pool, but summon implementation is deferred from the first vertical slice unless the implementation plan explicitly trades out another feature to include it.

## Technical Architecture

Create a new auto-chess simulation beside the current turn sim rather than stretching the existing 1v1 turn sim.

Preserve the current useful boundaries:

- Content definitions as `Resource`.
- Runtime state as `RefCounted`.
- Pure rules under `core/`.
- Scene controllers render state and collect user intent only.

Likely future classes:

- `RaceDef`: race id, name, innate trait effects.
- `ClassDef`: class id, role, weapon slot.
- `UnitDef`: race + class + base stats.
- `WeaponDef`: slot requirement and weapon effects.
- `BattleCardDef`: hand-played card definition.
- `AutoChessEffect`: effect hooks.
- `BattleState`: board, tick, RNG, units, hands, event log.
- `BattleUnitState`: unit def, team, cell, hp, stats, weapon, statuses, target, cooldowns.
- `HandState` or `CardInstance`: card ownership, played state, carryover metadata.
- `StatusInstance`: duration, stack, magnitude.

Core sim API direction:

- `AutoChessSim.step(state) -> Array[Dictionary]`
- `AutoChessSim.play_card(state, card_instance, optional_target) -> Array[Dictionary]`
- `AutoChessSim.winner(state) -> int`

Use seeded RNG and fixed ticks for deterministic tests.

## Testing Strategy

Add focused headless tests around pure rules.

Minimum test areas:

- 5x6 board bounds and deployment zones.
- 4-direction movement toward nearest target.
- Melee and ranged range checks.
- Priest healing-first behavior and weak attack fallback.
- Fixed-tick cooldown progression.
- Card hand cap and newer-card replacement.
- Take/give/skip draft assignment with weight cap.
- Player carryover vs enemy discard.
- Weapon reward filtering by squad class.
- Weapon assignment/replacement behavior.
- Race/class count synergy activation.
- Enemy utility card timing for a few simple card types.

Scene smoke tests can stay lightweight; rule confidence should come from pure core tests.

## Deferred Scope

Deferred from the vertical slice:

- Boss system.
- Full 45-card implementation.
- Save/meta progression.
- Polished art, animation, audio, and juice.
- Complex enemy lookahead.
- Larger boards.
- Diagonal movement.
- Line-of-sight blocking.
- Weapon inventory.
- Enemy weapons.
- Unit recruitment/replacement during a run.
- Summon cards and temporary summoned units.

## Open Implementation Tuning

These can be tuned during implementation without changing the design:

- Exact base stats per race/class.
- Exact fixed tick duration.
- Attack/move cooldown values.
- Exact shield/heal/damage numbers.
- Which small subset of cards to implement first.
- Whether deployment zone is exactly 2 rows per side or narrower per battle setup.
