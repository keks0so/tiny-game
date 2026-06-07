# Auto-Chess Redesign Brainstorming Notes

Working notes for changing the current `snake-swipe` prototype from sequential 1v1 grid combat into an auto-chess battle stage with race/class units, simultaneous card play, and post-battle weapon rewards.

This is not the final implementation spec. The final approved design should later be written to `docs/superpowers/specs/YYYY-MM-DD-auto-chess-redesign-design.md`.

## Current Repo Context

- The Godot project lives in `snake-swipe/`.
- There is no `.git` directory in this workspace, so recent commit inspection is unavailable.
- Current docs are `DESIGN.md` and `CARDS.md`.
- Current prototype loop:
  - Draft 10 cards.
  - Swipe left to take, right to give to enemy, up to skip.
  - Fight is sequential 1v1 grid combat.
  - Lower total accumulated weight acts first.
  - Player manually chooses movement direction.
  - Player HP persists across rounds; each enemy is fresh.
- Current code has a useful pure-rules foundation:
  - `snake-swipe/core/combat_sim.gd`
  - `snake-swipe/data/combat_state.gd`
  - `snake-swipe/data/combat_unit.gd`
  - `snake-swipe/resources/card.gd`
  - `snake-swipe/resources/card_effect.gd`
  - `snake-swipe/core/effect_resolver.gd`
- Main current limitation:
  - Combat code and UI effectively assume one player unit and one enemy unit.
  - Status durations are turn-based, not real-time/tick-based.
  - Enemy AI is 1v1 direction choice, not autonomous squad behavior.

## Proposed Direction

The new direction shifts the battle skill from manual turn decisions to:

- Building and positioning an allied squad before combat.
- Letting units fight automatically during the battle stage.
- Giving both player and enemy visible hands.
- Allowing both sides to play cards during battle at any moment.
- Carrying the player's unplayed cards into the next deck-building round.
- Discarding enemy unplayed cards after combat because each fight has a new enemy.
- Adding unit races:
  - Snakes
  - Hedgehogs
  - Frogs
  - Mouses
- Adding unit classes:
  - Warrior
  - Rogue
  - Mage
  - Priest
- Adding one class weapon slot per unit:
  - Warrior: shield
  - Rogue: dagger
  - Mage: magician's staff
  - Priest: amulet
- After each successful battle, the player chooses 1 of 3 weapons.
- A weapon can be equipped only by a matching class unit.
- If all matching units already have a weapon and there is no other matching unit to receive it, equipping the new weapon replaces one old weapon and the old weapon disappears.

## Design Tensions To Resolve

1. **Scope**
   - Full auto-chess implies multi-unit combat, positioning UI, targeting AI, and real-time/tick simulation.
   - That is larger than a small tweak to the existing turn-based combat.

2. **Card Economy**
   - Current cards are mostly draft inventory/build cards.
   - New cards need to be split or clarified:
     - Unit cards?
     - Battle hand cards?
     - Permanent build cards?
     - Weapons?
     - Curses/give-to-enemy cards?
   - Clarified: battle/deck cards are not locked by unit class.
     - Player and enemy may take any card they can afford by weight/cost rules.
     - A team may take priest-oriented cards even if it currently has no priest units.
     - Class-oriented cards should therefore be playable but only reach full value with matching units, or have a weaker fallback.

3. **Unplayed Card Carryover**
   - Player carryover is a strong advantage.
   - Enemy disappearing cards are simpler and match "fresh enemy every fight."
   - The design needs a cap or pressure so the player cannot hoard too many perfect answers.

4. **Race/Class Identity**
   - Races should give simple always-on traits.
   - Classes should define battlefield role and weapon compatibility.
   - Weapons should reinforce class identity without becoming too complex.

5. **Weight System**
   - Existing design uses weight as burden/power and XP economy.
   - New design needs to decide whether weight still controls:
     - Unit stats.
     - Card play cost.
     - Reward XP.
     - Auto-battle speed/cooldowns.

## Initial Race Trait Ideas

These should stay simple enough to read on mobile.

| Race | Default Trait Idea | Design Purpose |
| --- | --- | --- |
| Hedgehog | Returns 10% of received hit damage to attacker. | Durable counter-damage frontliner identity. |
| Snake | Applies 1 poison stack on basic attacks, or has poison duration +1. | Damage-over-time and pressure identity. |
| Frog | First jump/engage ignores collision or leaps to a backline target. | Mobility and disruption identity. |
| Mouse | Gains dodge/evasion or faster card energy while outnumbered. | Fragile, evasive, tempo identity. |

## Race Count Synergy Ideas

Because squad max is 3, synergies should use 2-unit and 3-unit breakpoints.

| Race | 2-Unit Synergy | 3-Unit Synergy |
| --- | --- | --- |
| Snake | Poison lasts +1 tick. | First poisoned enemy each battle spreads 1 poison to the nearest enemy. |
| Hedgehog | Reflect damage increases slightly. | First time a hedgehog drops below half HP, all hedgehogs curl up for brief damage reduction. |
| Frog | First jump/leap starts sooner. | First frog leap creates a splash that slows nearby enemies. |
| Mouse | Mouse units gain a small dodge bonus. | When the first mouse drops below half HP, all mice briefly scurry faster. |

## Initial Class Identity Ideas

| Class | Role | Class Weapon Slot |
| --- | --- | --- |
| Warrior | Tank/frontline control. | Shield |
| Rogue | Burst, dodge, backline pressure. | Dagger |
| Mage | Area damage, control, scaling spells. | Magician's staff |
| Priest | Healing, shields, cleansing, resurrection-lite effects. | Amulet |

## Default Class Attack Decision

Classes have different default attack behaviors.

- Warrior: melee attacks adjacent enemies.
- Rogue: melee attacks adjacent enemies.
- Mage: ranged attacks enemies.
- Priest: ranged support attack targeting allies first.
  - If any ally is alive and damaged, priest attacks that ally to heal it.
  - If allies are alive but full HP, priest can idle, reposition, or use a weak enemy attack depending on implementation tuning.
  - If all other allies are dead, priest deals damage to enemies.
- Mage and priest default range: 3 cells.
- Ranged attacks can hit any valid target within range.
- No line-of-sight blocking for the first implementation.

This makes priest a healer-first unit rather than just a damage caster with heal cards.

## Default Targeting Decision

Keep default unit targeting simple for the first implementation.

- All non-priest units target the nearest enemy by default.
- Priests target the lowest-HP damaged ally in range by default.
- If no damaged ally is available, priests make a weak enemy attack.
- More class-specific targeting can be added later through cards, weapons, and AI improvements.

## Class Count Synergy Ideas

| Class | 2-Unit Synergy | 3-Unit Synergy |
| --- | --- | --- |
| Warrior | Warriors start with a small shield. | First warrior shield break deals 1 damage to adjacent enemies. |
| Rogue | Rogues deal +1 damage on first hit. | First rogue kill gives all rogues brief attack speed. |
| Mage | Mage AoE/card effects gain +1 radius only where safe/readable; otherwise +1 damage to one extra target. | First mage card played each battle repeats at 50% value on a nearby valid target. |
| Priest | Priest heals/shields are slightly stronger. | First allied death each battle triggers a small team heal, not a revive unless a card says so. |

Design caution: these synergies should be weaker than weapons and specific cards, so squad stacking is viable but not mandatory.

Synergy application decision:

- Player and enemy squads both receive race/class count synergies.
- Synergies are computed from the active squad at battle start.
- This keeps combat rules symmetric and makes enemy squad identity readable.

## First Clarifying Decision

Should the redesign's first playable version already support **a squad of multiple allied units**, or should it start with **one hero unit plus auto-battle/card timing**, then add squads later?

Recommended answer: start with a small squad immediately, because auto-chess positioning only becomes meaningful when there are multiple allied units.

Decision: start with a squad of multiple allied units.

## Card Game Reference Patterns

Reference games inspected for design patterns:

- Magic: The Gathering
  - Useful patterns: clear reusable keywords, attached equipment/aura effects, colors/factions as identity, costs as tempo pressure, instants as timing tension.
  - Good fit here: compact reusable combat keywords like shield, poison, jump, smoke, slow, pull, revive.
  - Risk to avoid: too many exceptions and timing layers.
- Pokemon TCG
  - Useful patterns: active/bench distinction, attached energy/tools, evolution/upgrades, prize/reward loop, status conditions.
  - Good fit here: squad/bench thinking, one weapon/tool per unit, statuses that are easy to understand.
  - Risk to avoid: requiring too much card attachment bookkeeping during mobile combat.
- Hearthstone
  - Useful patterns: digital-first effects, minions/spells/weapons/secrets, simple triggered effects, immediate readable outcomes.
  - Good fit here: battle-start effects, death effects, secret/trap cards, one-line card effects.
  - Risk to avoid: too many random effects that make auto-battle feel out of player control.

Design takeaway: cards should usually have one simple trigger and one visible outcome. Prefer deterministic effects where possible, then use seeded RNG only for effects where uncertainty is part of the fantasy.

## Weapon Candidate Set

These are post-battle rewards. The player chooses 1 of 3 offered weapons. Each weapon can be equipped only by a matching class unit.

### Warrior Shields

| Weapon | Effect | Purpose | Balance Note |
| --- | --- | --- | --- |
| Holdfast Shield | First time this unit drops below 50% HP, gain a shield. | Main defensive sustain option. | Once per battle to prevent stalls. |
| Taunt Buckler | At battle start, nearby enemies prefer targeting this unit briefly. | Makes formation and tank placement matter. | Short duration so it does not erase rogue play. |
| Spiked Guard | When hit, deal small flat damage back to the attacker. | Tank damage without making warrior bursty. | Keep flat and low; hedgehogs already reflect damage. |

### Rogue Daggers

| Weapon | Effect | Purpose | Balance Note |
| --- | --- | --- | --- |
| Backstab Dagger | First hit from side/behind deals bonus direct damage. | Rewards positioning. | Needs clear facing/flank rules. |
| Quickfang Dagger | After killing a unit, gain brief attack speed. | Cleanup/snowball identity. | Duration should not stack. |
| Smoke Dagger | Once per battle after taking damage, dodge the next hit. | Rogue survival without tank stats. | Deterministic dodge is more readable than random. |

### Mage Staffs

| Weapon | Effect | Purpose | Balance Note |
| --- | --- | --- | --- |
| Spark Staff | Every third attack chains small damage to a nearby enemy. | Light AoE pressure. | Keep modest versus clustered teams. |
| Frost Staff | First enemy hit is slowed briefly. | Control utility. | Avoid permanent slow loops. |
| Ember Staff | Attacks apply a tiny burn for a few seconds. | Damage-over-time caster. | Refresh duration instead of stacking too high. |

### Priest Amulets

| Weapon | Effect | Purpose | Balance Note |
| --- | --- | --- | --- |
| Mercy Amulet | Every few seconds, heal the lowest-HP ally. | Steady support. | Cooldown must be slower than incoming damage pace. |
| Ward Amulet | At battle start, shield the nearest ally. | Formation support. | Shield should be small but reliable. |
| Cleanse Amulet | Once per battle, remove a harmful status from the lowest-HP ally; if none, heal a little. | Status counter. | Needs enough status cards to be worth offering. |

## 45 Candidate Card Ideas

This is a candidate pool, not final content. Effects are intentionally short and auto-chess-friendly.

Theme rule: card names and effects should feel like they belong to the animal identity first, with class tags describing the best synergy. Class tags are not play restrictions.

Weight scale for this candidate pool:

- 1-2: light, narrow, or risky-low-power.
- 3-4: normal useful cards.
- 5-6: heavy/high-impact cards.
- Risky or curse cards can still be heavy when they create strong tactical leverage or strong enemy sabotage.

### 32 Race/Class Combo Cards

| # | Card | Wt | One-line effect | Tags |
| ---: | --- | ---: | --- | --- |
| 1 | Coiled Watch | 4 | Coil around nearest ally; while that ally lives, holder takes 1 less damage. | snake, warrior, guard |
| 2 | Shed Scale Shield | 3 | Give a unit a scale shield; snake targets also cleanse one harmful status. | snake, warrior, shield |
| 3 | Venom Kiss | 4 | Holder's first hit applies poison for 3 ticks; snake holders add +1 tick. | snake, rogue, poison |
| 4 | Sidewinder Feint | 3 | First time targeted, sidestep and counterattack; snake holders poison the counter target. | snake, rogue, counter |
| 5 | Rattle Curse | 3 | Target has reduced attack briefly, then attacks faster briefly. | snake, mage, curse |
| 6 | Viper Idol | 5 | Nearby units take poison damage when they receive healing. | snake, mage, anti-heal, curse |
| 7 | Fresh Shed | 3 | Cleanse a low-HP unit and heal 1; snake allies also lose one harmful status. | snake, priest, cleanse |
| 8 | Warm Coil | 4 | First time holder is healed, gain a small shield; snake holders also poison nearby enemies for 1 tick. | snake, priest, shield |
| 9 | Quillcoat | 3 | Frontmost unit grows a quill shield that blocks the next hit. | hedgehog, warrior, shield |
| 10 | Bristleback | 4 | Holder returns 1 damage when hit by melee; hedgehog holders return +1 more once per battle. | hedgehog, warrior, retaliate |
| 11 | Spine Snare | 3 | Trap a tile with spines; first unit crossing it is rooted and damaged. | hedgehog, rogue, trap, curse |
| 12 | Burrow Needle | 2 | Lowest-HP unit hides briefly, then deals 1 damage to its next attacker. | hedgehog, rogue, ambush |
| 13 | Quillstorm | 4 | Every third attack scatters quills for 1 splash damage near the target. | hedgehog, mage, splash |
| 14 | Static Bristles | 3 | The next unit that hits holder is slowed; hedgehog holders also reflect 1 damage. | hedgehog, mage, slow |
| 15 | Soft Belly Guard | 3 | Shield the lowest-HP unit; hedgehog targets also gain brief reflect. | hedgehog, priest, shield |
| 16 | Hedge Nest | 4 | Create a nest tile; first unit standing there heals 1 but cannot move briefly. | hedgehog, priest, terrain, risky |
| 17 | Tongue Hook | 3 | First attack pulls a distant enemy 1 tile closer; frog holders slow the pulled target. | frog, warrior, pull |
| 18 | Splash Landing | 3 | First landing after movement splashes adjacent units for 1 damage. | frog, warrior, aoe, risky |
| 19 | Pond Pounce | 4 | Leap beside the farthest enemy if a tile is open; frog holders leap 1 tile farther. | frog, rogue, jump |
| 20 | Mudslide Escape | 3 | First time hit, jump backward and leave a slow puddle. | frog, rogue, slow |
| 21 | Ribbit Rift | 5 | Open a pond portal and swap holder with the lowest-HP ally. | frog, mage, portal |
| 22 | Rain Pond | 4 | Rain heals a random unit and shocks a different random unit every few seconds. | frog, mage, risky |
| 23 | Lily Pad Ward | 3 | Create a lily pad; first unit stepping on it gains shield but is pulled toward center. | frog, priest, terrain, risky |
| 24 | Croak of Spring | 2 | Nearby allies heal 1; frog allies also gain brief move speed. | frog, priest, heal |
| 25 | Thimble Armor | 3 | Target gains a small shield for each adjacent ally; mouse targets count diagonal allies too. | mouse, warrior, shield |
| 26 | Loud Squeak | 2 | Target squeaks loudly: nearest enemy targets it first; mouse targets dodge first incoming hit. | mouse, warrior, taunt, curse |
| 27 | Mousehole | 4 | First lethal hit is avoided; holder slips into a hole and reappears nearby with 1 HP. | mouse, rogue, blink |
| 28 | Pantry Smoke | 3 | Scatter flour smoke; nearby units, friend or enemy, miss their next basic attack. | mouse, rogue, smoke, curse |
| 29 | Borrowed Burrow | 5 | Swap frontmost ally with rearmost ally through a tunnel; mouse holders reduce reset time. | mouse, mage, portal |
| 30 | Bell on a Thread | 3 | Every third card play shields a random unit for 1 and taunts it briefly. | mouse, mage, risky |
| 31 | Cheese Crumbs | 2 | Lowest-HP unit heals 2, then nearby enemies retarget toward it briefly. | mouse, priest, heal, bait |
| 32 | Nest Prayer | 6 | First allied death returns after 2 seconds with 25% HP; priest holders heal it for +1. | mouse, priest, revive |

### 13 Flexible Cards

| # | Card | Wt | One-line effect | Tags |
| ---: | --- | ---: | --- | --- |
| 33 | Iron Carapace | 4 | Give a unit a hard shell shield; it moves slower while shielded. Warrior targets also bash for 1. | hedgehog, warrior, burden |
| 34 | Flour Cloud | 3 | Cloud nearby tiles; all units inside have reduced accuracy, but mouse/rogue units may blink out. | mouse, rogue, curse |
| 35 | Reed Tripline | 3 | First unit crossing center line trips on reeds, takes 2 damage, and is slowed. | frog, rogue, trap |
| 36 | Venom Mark | 3 | Mark a unit; next hit against it deals +1 damage, or +2 if it is poisoned. | snake, rogue, mark |
| 37 | Stormfly Spark | 5 | Chain 1 lightning damage through up to three nearby units, friend or enemy. | frog, mage, aoe, risky |
| 38 | Sun-Warmed Stone | 4 | Heat center tiles; units standing near them take 1 damage. Snake holders add poison. | snake, mage, aoe, risky |
| 39 | Button Shiv | 2 | First attack against a shielded unit slips under guard for bonus direct damage. | mouse, rogue, direct |
| 40 | Rooted Burrow | 3 | Holder cannot be pushed/pulled and takes reduced damage while stationary. | hedgehog, warrior, control |
| 41 | Squeak Signal | 4 | If you have 3+ mouse cards/units, mouse allies gain +1 attack. | mouse, synergy |
| 42 | Fang Trail | 4 | Holder deals +1 damage to poisoned enemies; snake holders refresh poison on hit. | snake, poison |
| 43 | Quill Charge | 4 | On first engage, roll forward and damage adjacent units, friend or enemy, for 1. | hedgehog, aoe, risky |
| 44 | Bog Belly Ambush | 4 | Mud covers a row; units entering it are slowed and take 1 damage. | frog, trap, curse |
| 45 | Tuck and Roll | 3 | First time holder drops below half HP, curl up and gain damage reduction briefly. | hedgehog, reduction |

## Godot/GDScript Architecture Notes

Future implementation should keep the current repo's useful boundary:

- Content definitions as `Resource` classes.
- Runtime state as `RefCounted` classes.
- Pure simulation in `core/`, returning event dictionaries.
- Scene controllers as UI/orchestration only.

Likely future data/resource concepts:

- `RaceDef`: race id, name, innate trait effects.
- `ClassDef`: class id, role, weapon slot.
- `UnitDef`: race + class + base stats.
- `WeaponDef`: slot requirement + weapon effects.
- `BattleCardDef`: hand-played card definition.
- `AutoChessEffect`: effect hooks such as `PASSIVE_STAT`, `ON_BATTLE_START`, `ON_TICK`, `ON_ATTACK`, `ON_DAMAGE_TAKEN`, `ON_DEATH`, `ON_CARD_PLAY`.
- `BattleState`: fixed tick, board, units, hands, energy/cooldowns, event log.
- `BattleUnitState`: unit def, team, cell, hp, stats, weapon, statuses, target, attack cooldown.

Main implementation recommendation: build a new `AutoChessSim` beside the current `CombatSim` instead of stretching the existing 1v1 turn sim.

## Next Key Decision

How should the 45-card expansion be structured?

Option A: 15 race cards + 30 class cards.

Option B: 32 race/class-combo cards, 2 per race-class pair, plus 13 flexible neutral cards.

Option C: 45 fully mixed cards, each tagged by whatever race/class it fits.

Recommendation: Option B. It guarantees every race/class combination has identity while leaving room for flexible staples.

Decision: use Option B.

## Card Access Clarification

Cards are not bound to classes at draft or hand level.

- Any side may draft or play any battle card if it can afford the card.
- Class tags describe best synergy, not permission.
- A priest-oriented card can appear in a deck with no priest units.
- There is no in-battle mana/energy resource.
- If a card is in hand and timing/targeting rules allow it, the side may play it.
- The main cost pressure is draft/deck weight plus the risk of using a card now versus carrying it unplayed.
- This implies class-oriented cards need one of two patterns:
  - **Fallback pattern:** useful baseline effect for any team, stronger effect if the target or board includes the matching class.
  - **Risk pattern:** powerful but potentially dead card if the player drafts it without the matching class.

Recommendation: use the fallback pattern for most cards, and reserve dead/risky cards for a few high-power build-around cards.

## Card Play Cost Decision

There is no mana, energy, or separate in-battle card-play resource.

- Player and enemy may play available hand cards whenever they choose, as long as timing and target requirements are valid.
- Card affordability belongs to draft/deck-building through weight/caps, not to battle execution.
- This keeps battle controls simple and makes hand management about timing, target choice, and carryover.

## Weight Cap Decision

Keep the draft weight-cap system.

- Cards still have weights.
- Weight remains the main deck-building budget pressure alongside the 5-card battle hand cap.
- A card's weight represents burden, power budget, and draft cost.
- Curse/risky cards can have meaningful weight because they may be useful self-tools or enemy sabotage.
- Final numeric weights should be balance-tested, but the candidate table uses an initial 1-6 range.
- The max weight cap should increase over the run so the player feels card progression.
- Keep the increase predictable for the first implementation instead of using random cap dips.
- Suggested initial curve:
  - Battle 1: cap 10
  - Battle 2: cap 12
  - Battle 3: cap 14
  - Boss/pre-boss: cap 16
- The 5-card hand cap remains fixed, so the player progresses into heavier cards rather than wider hands.

## Squad Size Decision

The first auto-chess version supports up to 3 units per side.

- Player squad max: 3 allied units.
- Enemy squad max: 3 enemy units.
- Individual battles may use fewer units on either side.
- This keeps the first implementation small while still making positioning, target choice, race/class roles, AoE, traps, and summons meaningful.

## Board Layout Decision

The first auto-chess board is a fixed 5x6 grid.

- Width: 5 cells.
- Height: 6 cells.
- Player deployment zone: bottom side of the board.
- Enemy deployment zone: top side of the board.
- Exact deployment row count can be finalized during implementation, but the default should be 2 rows per side.
- This board is small enough for mobile and large enough for 3v3 positioning, traps, pulls, jumps, portals, and AoE.

## Movement Decision

Units use 4-direction grid movement for the first auto-chess implementation.

- Allowed movement directions: up, down, left, right.
- No diagonal movement by default.
- Special cards may still create jumps, swaps, pulls, or teleports.
- This keeps pathfinding, trap rows, and targeting readable and testable.

## Battle Timing Decision

Auto-battle uses fixed simulation ticks.

- Units act when their movement, attack, or card-effect cooldowns are ready.
- The pure simulation should advance by fixed ticks, not variable frame delta.
- This keeps battles deterministic, replayable, and easy to test headlessly.
- The scene controller can animate events emitted by the fixed-tick simulation.

## Card Timing / Pause Decision

Card play resolves through the fixed-tick simulation, but player selection pauses battle time.

- Tapping a card enters card-selection mode and pauses the battle simulation.
- While paused, the player can:
  - play the selected card if targeting/timing is valid,
  - play additional cards if desired,
  - tap outside the hand/targeting UI to resume battle.
- Multiple cards may be played during one pause.
- Played cards queue their effects and resolve on the next simulation tick.
- Enemy card AI evaluates and plays cards during normal fixed-tick simulation.
- This keeps mobile card interaction comfortable without making the simulation frame-dependent.

## First Implementation Scope Decision

Build a focused vertical slice first.

In scope:

- Persistent player squad composition chosen before a run.
- Up to 3 units per side, with battles allowed to use fewer.
- 5x6 board with bottom/top deployment zones.
- Real swipe draft: take/give/skip.
- Weight cap that grows over the run.
- Max 5 visible battle cards per hand.
- Newer player cards replace older carryover cards when over cap.
- Enemy unplayed cards disappear after battle.
- Fixed-tick auto-battle.
- Player card-selection pause with multiple card plays allowed.
- Basic race/class traits and count synergies.
- A small implemented card subset from the 45-card candidate pool.
- Player-only weapon rewards after victory.

Deferred:

- Boss system.
- Full 45-card implementation.
- Polished art/animations.
- Save/meta progression.
- Complex enemy planning/lookahead.
- Line-of-sight, diagonal movement, larger boards.

## Curse / Ambiguous Card Direction

The card pool should include more cards with unclear positive value.

- Some cards should be useful when played on yourself but risky.
- The same cards should often be useful when played on the enemy as sabotage.
- Curse cards should not be pure trash; they should create interesting "who should hold this?" decisions.
- This matches the current `CARDS.md` direction where cards like Boot and Miss can be self-used or gifted.

Design pattern:

- **Burden cards:** heavy cards with a negative effect and maybe a narrow upside.
- **Tradeoff cards:** immediate upside plus delayed/self damage.
- **Contagion cards:** harmful status that can move, reflect, or be exploited.
- **Bait cards:** summon or buff something that helps now but creates later risk.

## Targeting Decision

Most battle cards should use automatic targeting.

- Common automatic targets:
  - frontmost ally
  - lowest-HP ally
  - nearest enemy
  - farthest enemy
  - current target
  - first unit entering a trap tile/row
  - random valid unit only when uncertainty is part of the card identity
- Some cards may require manual targeting, but those should be a minority.
- Good candidates for manual targeting:
  - trap tile placement
  - portal/swap cards
  - direct damage cards
  - resurrection target choice if multiple dead allies exist
- Mobile rule: a card should usually need zero or one tap after being selected.

## Enemy Card-Play Decision

Enemy card play should be utility-driven and timed for maximum value.

- Enemy does not simply dump every valid card immediately.
- Enemy should hold cards until the current battle state makes them valuable.
- Examples:
  - Heal cards wait until an enemy unit is meaningfully damaged.
  - Shield cards prefer incoming pressure or frontliners.
  - Trap cards prefer active lanes/rows where units are likely to cross.
  - AoE cards prefer clustered player units.
  - Curse cards are played when they hurt the player more than the enemy.
- Enemy unplayed cards disappear after the fight, so the AI should still become more willing to play cards as battle goes on.
- The implementation can start with simple utility scoring per card rather than deep lookahead.

## Battle Hand Decision

All drafted battle cards are visible immediately at battle start.

- Each side has at most 5 cards in hand.
- No hidden draw pile is needed for the first implementation.
- Player and enemy can play from visible hands whenever timing/targeting rules allow.
- Player unplayed cards can carry forward, but the visible hand cap means carryover must fit within the 5-card limit.
- Enemy unplayed cards disappear after the fight.
- If player carryover plus newly drafted cards exceeds 5, newer cards automatically replace older carried cards.
- The player does not need a separate hand-management screen before battle.

## Draft Interaction Decision

Keep the existing draft swipe flow.

- Draft still presents cards one at a time.
- Swipe left: take for player.
- Swipe right: give to enemy.
- Swipe up: skip.
- Real touch swipes must work on mobile; buttons should not be the primary interaction.
- Buttons may remain as debug/test helpers if useful, but the playable flow should rely on swiping.
- The draft UI should show current player/enemy hand count and weight pressure clearly, especially because battle hand size is capped at 5.
- Skipped cards disappear for now.
- Skipped cards do not feed a boss counter-pick system in the first auto-chess design.

## Squad Persistence Decision

Player squad composition is persistent during a run.

- The player chooses or changes the squad before starting a run.
- Duplicate classes are allowed in the starting squad.
- Duplicate races are allowed in the starting squad.
- During the run, the squad remains stable so race/class identity and equipped weapons matter.
- Battles may still have fewer than 3 enemy units, and early/tutorial battles may use fewer active player units if needed.
- Between battles, the player can reposition allied units before combat, but not freely replace the squad unless a future reward/system explicitly supports that.

## HP Refresh Decision

Player unit HP refreshes each battle.

- Player and enemy units both start each battle at full HP.
- Player units should not have extremely higher baseline stats than enemy units.
- Player advantage should come from correct deck building, card timing, card carryover, positioning, and weapons equipped to persistent squad units.
- This removes heavy run-level HP attrition from the first auto-chess implementation and keeps focus on the card/weapon economy.
- Initial balancing target: a well-built squad should clear about 3 battles before a boss through build quality and tactical card play.
- Boss system is intentionally deferred for later design.

## Weapon Assignment Decision

Weapons can be replaced/reassigned between battles through automatic class-slot assignment.

- After a successful battle, the player chooses 1 of 3 offered weapons.
- Weapons are player-only rewards for the first design.
- Enemy squads do not use weapons yet.
- The chosen weapon can only equip to a unit with the matching class slot.
- If at least one matching-class unit has an empty weapon slot, the new weapon goes to one of those empty slots.
- If there is only one matching-class unit and it already has a weapon, the new weapon replaces the old one; the old weapon disappears.
- If multiple matching-class units all already have weapons, the new weapon equips randomly to one of them; the replaced weapon disappears.
- There is no weapon inventory in the first design.
- Weapon reward offers are filtered to classes present in the current player squad.
- The player should not be offered a weapon that cannot be equipped by any current squad unit.
