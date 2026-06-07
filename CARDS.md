# SnakeSwipe — Card Pack 1 Analysis

*Companion to DESIGN.md. Analysis of the first 14-card set: required systems, ambiguities, proposed effect mapping, and tentative weights. Weights are UNSET by the designer — §3 proposes a method, not final values.*

---

## 1. Stat model (proposal)

The designer's hero stats — **Damage, Density, Toughness, Dexterity, Persuasion** — plus **Coolness** (from Black Glasses) need concrete definitions. Proposed mapping onto the runtime `StatBlock`:

| Hero stat | Combat meaning (proposed) | Maps to |
|---|---|---|
| **Damage** | Base hit damage you deal | `attack` |
| **Toughness** | Max HP / how much you can absorb | `max_health` |
| **Density** | Flat damage reduction per hit (armor) | `defense` |
| **Dexterity** | Movement reach + initiative tie-break (agility) | `move_range`, `move_speed_mult` |
| **Persuasion** | Class stat (rattlesnake "wizard") — summon/charm power | *deferred, placeholder* |
| **Coolness** | Compound: Critical Damage % + Evasion % | new `crit`, `evasion` (decision-gated) |

**How this reconciles with weight = power (DESIGN §1):** total weight sets a *baseline* (`StatBlock.from_weight` already gives HP + attack from weight). Card effects then layer on top via the EffectResolver flat→mult stack (DESIGN §5.3). So weight is the floor; cards tune the shape.

---

## 2. Weight model refinement — "weight = burden", not just "power"

Two of these cards (**Miss**, **Snack**) are *sabotage* cards you GIVE to the enemy. Pure "weight = power" breaks for them (their power is negative for the holder). The clean resolution:

> **Weight = burden/mass.** Beneficial cards trade weight for power (you accept being slower & lower-XP for strength). Curse cards are *heavy harmful payloads* — giving the enemy a heavy curse makes them **worse AND heavier** (so you get first-strike + more XP, and they suffer the effect). This keeps the give-lane meaningful instead of a free weight-dump (the trap from DESIGN §2.1).

This is a real design decision — see Open Question A.

---

## 3. Card-by-card breakdown

Categories: **EQ**=equipment · **AB**=ability/active · **ST**=style · **SUM**=summon · **CRS**=curse (give-to-enemy).
Tentative weight = a *power-budget guess* to react to, not final.

| # | Card | Cat | New systems needed | Key ambiguity (→ proposed default) | Effect mapping (hook) | Tent. wt |
|---|---|---|---|---|---|---|
| 1 | **Shed Skin** | AB | inventory mutation, heal-to-full | One-shot consumable? When? → activatable, once per battle | on-activate: remove 1 random card from player_inventory, set hp = max | 2 |
| 2 | **Laying** | SUM/ST | **multi-unit**, summon 3×(1/1), turn-skip | Do you control the snakes or are they auto? → autonomous allies | ON_COMBAT_START: spawn 3 allied 1/1; skip your first 2 turns | 3 |
| 3 | **Poison Glands** | AB | **status DoT**, next-battle scope, on-hit trigger | "your response" = only your counter-hits? → any hit you deal | next battle, ON_HIT_DEALT: apply poison(1 dmg ×3 turns) | 3 |
| 4 | **Boot** | EQ | start-position override | "+2 damage" passive or one-time? → +2 attack passive | PASSIVE_STAT attack+2; ON_COMBAT_START place at center | 2 |
| 5 | **Warming** | ST | **creature typing**, battle-wide speed buff | Buffs ALL reptiles incl. enemy? magnitude? → yes, all reptiles, +1 speed | ON_COMBAT_START: speed buff to every unit tagged `reptile` | 1 |
| 6 | **AWP** | EQ | on-start ranged dmg, **random-target** (multi-enemy) | Needs >1 enemy to be "random"; vs single enemy = 7 to enemy? → hits a random enemy unit | ON_COMBAT_START: 7 dmg to a random enemy | 5 |
| 7 | **+Fang** | EQ | **multi-action turn** | Extra *attack* only, or full action? → one extra attack action | actions_per_turn += 1 (attack-only) | 4 |
| 8 | **Mecha-Paws** | ST | **special movement** | "snake-like motion" = trailing body? zigzag? leap? → **needs your definition** | movement-model swap | 2? |
| 9 | **Chained Sock** | EQ | **block charge** status | Blocks next 1 hit fully? → yes, negate 1 incoming hit | ON_HIT_TAKEN: if block>0, consume & negate | 2 |
| 10 | **Black Glasses** | EQ | **crit + evasion (Coolness)** | Determinism? (see Q) → seeded RNG or flat | PASSIVE_STAT coolness += 10 | 3 |
| 11 | **Tasty Spring** | AB | heal, **jump/leap** movement | "jump over a space" = move 2 / leap obstacle? → leap 1 cell (range-2 hop) | on-activate: heal 3; grants a leap move | 2 |
| 12 | **Blood Spit** | AB | self-damage cost, **ranged attack** | "3 Cl" = 3 cells? (Cl elsewhere = Coolness) → 3 cells range | on-activate: self -1 hp → 3 dmg to enemy within range 3 | 3 |
| 13 | **Miss** | CRS | **advanced conditional status**, transfer/scaling | Designed to be GIVEN? → yes, sabotage card | self-poison(2 dmg ×2); if holder deals dmg, remove & reflect (n+1)×2 | 3 |
| 14 | **Snack** | CRS/SUM | **multi-unit**, summon on enemy side, **deathrattle** | Pure give-to-enemy card? → yes | summon allied-to-enemy 2/1; deathrattle: heal enemy 3 | 3 |

---

## 4. New systems required (grouped & prioritized)

**Foundational (build first — most cards depend on these):**
1. **Stat model v2 + EffectResolver** (PASSIVE_STAT flat→mult stack, DESIGN §5.3) → Boot, +Fang, Black Glasses, Warming, Dexterity.
2. **Runtime status-effect system** — durable instances on a unit with duration + lifecycle hooks (ON_COMBAT_START / ON_TURN_START / ON_HIT_DEALT / ON_HIT_TAKEN) → Poison Glands, Chained Sock, Miss, all buffs.
3. **Heal / self-damage / on-start actions** → Shed Skin, Tasty Spring, Blood Spit, Boot, AWP.
4. **Ranged / targeted attacks** (range param) → Blood Spit, AWP.

**Milestone-sized (defer to their own pass):**
5. **Multi-unit combat** — N units/side, summons, deathrattles, minion AI, view for many markers → Laying, Snack, AWP(random-among-many).
6. **Crit / Evasion (Coolness)** — decision-gated (RNG vs flat).
7. **Special movement** — Mecha-Paws, jump/leap.
8. **Creature typing in the draft UI** — show reptile/non-reptile so Warming is legible.

---

## 5. Implementation status

**✅ BUILT & TESTED (12 of 14 cards, 133 unit tests, headless):**
- Passive / ON_COMBAT_START: Shed Skin (discard+heal), Boot (self-dmg+center — now a CURSE),
  AWP (7 burst), Warming (reptile speed buff + creature typing), Miss (self-poison curse + reflect).
- Passive stat: +Fang (extra attack), Black Glasses (seeded crit/evasion), Mecha-Paws (zigzag movement).
- Triggered: Poison Glands (poison on hit), Chained Sock (block 1).
- Active (ability bar at bottom of arena): Tasty Spring (heal+leap), Blood Spit (AoE r2 + self-cost).
- Engine: CardEffect hooks + resolver, StatBlock v2, runtime statuses (poison/block/miss),
  seeded crit/evasion, zigzag movement, multi-action turns, non-linear per-round weight cap,
  odd-gap map so the first mover strikes first.

**⏳ DEFERRED — Tier 2 (need multi-unit combat):** Laying (3 summons + skip turns), Snack (enemy-side summon + deathrattle).
- **Tier 2 — "Multi-unit milestone":** Laying, Snack, AWP (random target), minion AI, deathrattles.
- **Tier 3 — "Polish systems":** Mecha-Paws movement, Warming + creature-type draft UI, Miss (advanced conditional), Coolness RNG.

Tier 1 proves the composable effect system end-to-end with the smallest surface, then Tiers 2–3 layer the big systems.

---

## 6. Decisions & open questions

**Locked (2026-06-01):**
- **A. Curse-card weight → "weight = burden".** Miss & Snack are heavy harmful payloads; gifting a heavy curse makes the enemy worse AND heavier (you gain first-strike + more XP).
- **B. Summons / multi-unit → DEFER to Tier 2.** Build the 1v1-compatible cards + effect engine first.
- **C. Coolness → SEEDED RNG.** Real crit/evasion rolls, seeded per combat so fights stay reproducible/learnable.
- **D. Stat model → ADOPT the 5 hero stats now** with the §1 definitions (Persuasion = deferred class placeholder).

**Resolved by designer (2026-06-01):**
- **E. Mecha-Paws** → zigzag: random diagonal (L/R) + one forward, on a forward move. ✅ implemented.
- **F. Poison Glands** → only the hit made by moving toward the enemy (our motion-strike). ✅
- **G. Boot** → damages its OWN holder by 2 and moves it to center (a downside card). ✅ reclassified CURSE.
- Warming → buffs enemy too if the enemy is a reptile. AWP → hits the single enemy. +Fang → extra ATTACK only.
  Tasty Spring → move 2 / leap. Blood Spit → radius 2. Miss → usable by self or gifted. Snack → self-takeable. ✅
- **H. Persuasion / classes** — rattlesnake "wizard" still later; Persuasion stays a placeholder.
