# Snake Roguelite — Master Design & Architecture Doc

*Synthesis of a multi-agent analysis (design critique, engine decision, boss-counter feasibility, technical architecture, scope/roadmap), revised with the designer's mechanic clarifications. Date: 2026-05-31.*

> **Revision note:** This version incorporates six confirmed decisions: (1) **card power scales directly with weight**; (2) the intended strategy is to draft light / gift heavy *once you already have a strong carried build*, to fight a heavier enemy for more XP; (3) **sequential** turn order; (4) **both sides have HP bars — the player's HP persists across rounds, each enemy is fresh**; (5) a carried reward card **does not consume the round's card-count cap but its weight counts toward the weight cap**; (6) **no LLM** — the boss uses a deterministic heuristic.

---

## 0. The Concept (confirmed)

A mobile 2D pixel-art roguelite, snake-themed, with three coupled loops:

- **Draft** — 10 cards shown per round; swipe **up = skip**, **left = take for self**, **right = give to opponent**. Each side has a max total **weight** and a max **count** of cards. **A card's power scales directly with its weight** (heavier = stronger). Cards are equipment / fighting-style / good-bad-funny misc (e.g. "One Boot" = move 2× faster).
- **Combat** — **sequential** turn-based grid combat; **whoever has lower total weight strikes first**. Each turn the active unit picks a direction; if it ends adjacent to and facing the opponent, it strikes. **Both sides have an HP bar; the player's HP carries over between rounds (persistent run health), while each round pits the player against a fresh enemy with a full HP bar.** Player picks cells manually; the enemy is a heuristic AI.
- **Progression** — lose (HP hits 0) = run over; win = steal one card from your or the enemy's inventory + gain XP (heavier opponent & bigger weight gap = more XP). Level-up = pick 1 of 3 arena/run modifiers (e.g. cell-shape change). After a few fights a **boss** uses a deterministic heuristic to pick the best counter from the player's **skipped** cards. Each successful run unlocks new cards.

---

## 1. The Core Tension (now coherent)

The original concern was a degenerate "draft nothing" line. **The clarifications resolve it.** Three confirmed rules combine into the intended risk/reward:

1. **Weight = power.** A light build is genuinely weak, so taking nothing is no longer "free initiative" — it's *fragility*.
2. **Your real strength is your accumulated, carried build** (reward cards persist across rounds), **and your HP persists**. So a single round's draft is only part of your power.
3. **XP rewards fighting an enemy heavier than you; the lighter side strikes first.**

This produces a genuine arc instead of a dominant strategy:

- **Early game** — you have no carried build, so you *must* draft weight to have any power. Drafting light = you die, and because HP is persistent, death is permanent. The exploit self-corrects.
- **Late game** — once you've banked a strong carried build and kept your HP healthy, you can *deliberately* draft light this round and **gift heavy cards to the enemy**, pushing the enemy's weight above yours. Now you strike first **and** earn bonus XP for "fighting up" — a **calculated gamble** that your accumulated build + first-strike can drop a heavier, fresher enemy before it grinds down your carried HP.

**Why the give-lane is no longer a trap (fixes the old §2.1 concern):** because weight = power, giving the enemy heavy cards *makes the enemy genuinely stronger*. Gifting weight is now a real cost with a real payoff (XP + initiative), not a free sabotage — exactly the meaningful decision the mechanic wanted.

**Natural balancing pressures already built in:**
- **Persistent HP** is the run-long resource that punishes greedy XP-farming: misjudge a "fight-up" gamble and you carry the damage forward toward death.
- **Carried weight counts toward the weight cap** (point 5), throttling how heavy/powerful you can get and forcing trade-offs each round.

### Confirmed: first-strike and XP use TOTAL ACCUMULATED weight
**Decided.** First-strike order and the XP formula both use **total accumulated weight** (carried inventory + this round's draft), because that equals total power — it's what should determine initiative and the "am I fighting up?" XP check.
- Gifting still works: you pile this round's cards onto the enemy to push their total above yours, and as your own accumulated weight climbs over the run you must out-gift by ever more to keep farming XP (a self-tightening curve).
- Tuning watch-items: a positive XP `base` so winning always pays even when you out-weigh the enemy; ensure first-strike is an *edge*, not an auto-kill (HP pools already handle this).

---

## 2. Remaining Design Weaknesses & Decisions

### 2.1 Combat is still the thinnest loop doing the most work
"Active unit moves; adjacent + facing = hit" risks degenerate standoffs and coin-flip trades, and the drafted build must visibly express in combat. **Fixes:** map every combat-relevant card to a concrete **combat verb** (extra move, ranged hit, block, terrain, the "One Boot" double-move, etc.) so that weight→power is *felt* on the grid; make the AI **telegraph intent** so the symmetric hit rule reads as skill, not luck. HP bars (confirmed) already prevent the one-hit coin-flip problem.

### 2.2 Boss "skipped cards" creates a perverse incentive
Once players learn the boss draws from skipped cards, they may *take* cards they don't want to deny the boss — and skipping only trash makes the boss weak. **Default:** give the boss a guaranteed baseline kit; skipped cards *augment* rather than wholly define its arsenal.

### 2.3 Arena shape-change modifiers threaten mastery
Changing adjacency topology (square→pentagon) mid-run can invalidate the combat skill the player just learned. **Default:** keep shape-changes as a *polish-stage* modifier, gated behind "is base adjacency combat deep enough to survive topology changes?"

### 2.4 Snowball is partly self-correcting now
Persistent HP is a natural counter-pressure to the "win → steal a card + XP + carry forward" spiral: a stronger build that took chip damage is still vulnerable. Confirmed rules already shape this:
- **Carried reward card: does NOT count against the round's card-COUNT cap, but its weight DOES count against the weight cap** (point 5) — so accumulation has an ongoing weight cost.
- Still decide whether *win XP* and *card-steal* both fire every win, or whether deep runs need a softer reward curve once playtested.

### 2.5 Draft cognitive load on mobile
Three-way swipe over 10 cards against two budgets (weight + count) plus a visible enemy build is a lot on a phone. **Recommend:** show the opponent's running build during the draft (the "give" decision requires it), and consider fewer cards or a confirm step if playtests show fumbling.

### 2.6 Decision table (status)
| # | Question | Decision |
|---|---|---|
| 1 | Turn order | **Sequential** ✅ (confirmed) |
| 2 | HP model | **Both have HP bars; player HP persists across rounds, enemy fresh each round** ✅ |
| 3 | Weight ↔ power | **Direct: more power = more weight** ✅ |
| 4 | Carried reward card vs caps | **Free vs count cap; weight counts toward weight cap** ✅ |
| 5 | Boss brain | **Deterministic heuristic, no LLM** ✅ |
| 6 | See opponent's build while drafting? | **Yes** (recommended) |
| 7 | Grid adjacency | **4-directional, range 1** (default) |
| 8 | Card power → combat verb mapping | **Small fixed verb set** (default) |
| 9 | Weight figure for first-strike & XP | **Total accumulated weight** (carried + this round) ✅ (confirmed) |
| 10 | XP formula | `XP = base + k·max(0, enemyW − playerW)`, positive `base` |
| 11 | Boss when player skipped only trash | **Boss has guaranteed minimum kit** |
| 12 | Literal growing snake-tail body? | **Decide explicitly** (affects combat unit + adjacency) |

---

## 3. Engine & Stack Decision (ADR-001)

> **Decision: Godot 4.4.x. Reject Unity DOTS/ECS as overkill.** Language: **C# preferred** (clean typing for save/serialization), GDScript a fine fallback — validate the iOS C# export in week 1.

**Why Godot for THIS game** (2D, mobile, pixel-art, ~2 entities, gesture UI, solo/indie, now **fully offline / no backend**):
- Native 2D-first renderer with proper pixel-art handling; much smaller build size (~25–40 MB vs ~60–90 MB+); faster solo iteration; free **MIT** license, no royalty/runtime-fee risk.
- Entity count makes ECS/DOTS pointless (it's for thousands of entities; you have two). A plain **finite-state-machine over scene nodes** is correct. Unity's own ECS guidance: *"don't over-architect — start simple."*

**Where Unity would still win** (none decisive): mature ad-mediation/IAP/live-ops SDKs (only if this becomes ad-heavy F2P), console ports, larger asset store, bigger contractor pool. Verify current Unity licensing directly before relying on numbers (2023 Runtime Fee → 2024 reversal); the strategic point (Godot's predictability) stands regardless.

### Full stack
- **Engine/lang:** Godot 4.4.x + C# (.NET 8); GDScript fallback.
- **Swipe UI:** `Control` nodes + `InputEventScreenTouch`/`ScreenDrag`; a reusable `SwipeCard` component emitting `swiped(direction)`; `Tween` snap-back.
- **Save:** versioned **JSON** under `user://`, atomic temp-write + rename; split `meta.json` (persistent unlocks/settings) vs `run.json` (resume the in-progress run, including persistent player HP and carried build). Optional platform-native cloud save (iCloud / Google Play Saved Games) later.
- **Backend:** **None required.** Dropping the LLM removes the proxy, API-key handling, rate-limiting, and cost concerns entirely — the game is fully client-side. Only optional third-party SaaS remains: Sentry (crash) + Firebase/PostHog (analytics).
- **CI:** `barichello/godot-ci` + GitHub Actions for Android; macOS runners + Fastlane for iOS/TestFlight.

**Top stack risks now:** (R1) Godot iOS C# export friction — spike a signed device build in week 1; GDScript is the contingency. (R2) pixel-art scaling across DPIs — disable texture filtering, integer/viewport stretch, test on real low/high-DPI devices. (R3) save corruption on app kill — atomic writes + versioned schema + safe-default on parse failure. *(The former LLM-related risks — key leak, latency, runaway cost — are eliminated.)*

---

## 4. The Boss Counter-Pick — Heuristic (no LLM)

> Confirmed: **no LLM.** Counter-picking 1-of-N from a small, fully-known card set against a known build is `argmax(score)` — a deterministic algorithm that is free, offline, instant, testable, and balanceable.

**The heuristic (the whole feature, ~50–150 lines, on-device):**
```
score(card, build) =
    base_power(card)                                              // ∝ weight
  + Σ_over_build_tags  C[card.tag][build.tag] * build.tag_weight  // counter matrix
  + synergy_disruption(card, build)                              // punishes a key synergy
  - fairness_term                                                // optional clamp
→ pick argmax over the player's skipped cards, deterministic tie-break
```
Pre-tag every card and build component with effect tags (`bleed`, `armor`, `evasion`, `aoe`, …) and maintain a counter matrix `C[attack_tag][defense_tag]`. Give the boss a **guaranteed baseline kit** so a player who skipped only trash still faces a real fight (see §2.2). Because it's deterministic, designers can inspect "why did the boss pick this?" and tune it, and players can learn/reproduce boss fights.

---

## 5. Technical Architecture (Godot 4)

**Core rule:** *content = Resources (`.tres`); runtime state = `RefCounted` data classes (never persisted as `.tres`); meta + in-progress run = JSON saves.* Keep the combat simulation as pure `RefCounted` (no nodes) so it's unit-testable and the AI/boss can dry-run it.

### 5.1 Data model (sketches)
- `Card` (Resource): `id: StringName`, `display_name`, `weight: int`, `type: enum{EQUIPMENT,STYLE,MISC}`, `effects: Array[CardEffect]`, `tags` (for the boss counter matrix), `snake_flavor`, `icon`, unlock/rarity. **Power is derived from weight** — keep a single `power_for_weight(weight)` curve so the weight↔power invariant lives in one place. Cards are immutable shared assets; inventories hold references.
- `CardEffect` (polymorphic Resource): `hook: enum{PASSIVE_STAT, ON_COMBAT_START, ON_TURN_START, ON_HIT_DEALT, ON_HIT_TAKEN, ON_MOVE, ARENA_MODIFIER}` + `apply_stats()`, `on_event(ctx)`, `apply_arena()`.
- `StatBlock` (RefCounted, resolved per unit): `move_range`, `move_speed_mult`, `attack`, `defense`, `max_health`, `total_weight`.
- `RunState` (RefCounted, **persisted to `run.json`**): round, **player_inventory (the carried/accumulated build)**, enemy_inventory, **persistent_player_hp**, `skipped_cards`, xp, level, `active_arena_modifiers`, `rng_seed`, draft caps. *This is where HP persistence and carried-build accumulation live.*
- `CombatState` / `CombatUnit` (RefCounted, transient): grid size, `cell_shape`, units, turn order, positions, facing, health. **Player unit's starting HP = `RunState.persistent_player_hp`; enemy unit always starts at full HP.** `first_striker()` sorts by `total_weight` (per §1 decision #9). On combat end, write the player's remaining HP back to `RunState`.
- Draft-cap logic must implement point 5: **carried reward cards are excluded from the count-cap check but included in the weight-cap sum.**
- `MetaSave` (persisted to `meta.json`): `save_version`, `unlocked_card_ids`, stats, settings.

### 5.2 Scene / autoload architecture
- **Autoloads:** `EventBus` (pure signal relay), `GameManager` (top FSM + the only caller of `change_scene`), `RunManager` (owns live `RunState`, XP/level math, persistent-HP carryover, boss trigger), `SaveManager` (meta + run JSON), `AudioManager`, `CardDB` (loads card `.tres` → id lookup).
- **Screen flow:** MainMenu → Draft → Combat → Reward (+optional LevelUp modal) → next Draft … every Nth round → BossDraft → BossCombat → GameOver.
- **Separation:** `*View` nodes are dumb renderers bound to data; `*Controller` nodes own data classes; pure `core/` sim logic does the rules.

### 5.3 Effect / modifier system (the trickiest part)
**Polymorphic Effect Resources + lifecycle-hook resolver + add/mult stat stack:**
1. **Passive stats** declare contributions; `EffectResolver` folds them deterministically (**flat adds first, then percent mults**) into a `StatBlock`.
2. **Behavioral effects** implement `on_event(ctx)`, dispatched by hook type (dictionary lookup).
3. **Arena modifiers** implement `apply_arena()` (e.g. `CellShapeEffect` swaps the `cell_shape` enum; shape-aware adjacency means no branching elsewhere).

Adding a card power = author a new `CardEffect` `.tres` and drop it in a Card's `effects` array. **Zero edits to combat/draft code** — the single highest-leverage decision for content velocity.

### 5.4 AI
Right-sized for 1v1 on a tiny grid: **utility AI with optional ≤1-ply minimax** over a cloned `CombatState` (the pure sim makes dry-runs cheap). Difficulty knob = lookahead depth. The **boss picker reuses the same dry-run** to score counter cards (§4). No behavior trees, no ECS.

### 5.5 Save
JSON (not `ResourceSaver`/`.tres`, not `store_var` — both carry script-binding/code-exec fragility). Atomic temp+rename, null-guarded parse → fresh defaults on corruption, `save_version` migration, optional `.bak`. `run.json` lets a killed app resume mid-run with persistent HP and carried build intact.

### 5.6 Folder structure
`autoload/` · `core/` (pure testable logic: combat_sim, effect_resolver, progression, boss_director) · `data/` (runtime RefCounted: run_state, combat_state, combat_unit, stat_block) · `resources/` (Resource class defs + effects) · `content/` (authored `.tres`: cards, effects, arenas, balance) · `scenes/` (menu, draft, combat, reward, gameover) · `assets/` · `tests/` (GUT unit tests for sim/resolver/progression).

---

## 6. Scope & Roadmap

**Honest ambition rating:** ~7.5/10 for a solo dev (dropping the LLM/backend trimmed it from ~8.5). The fun is *provable in 3–5 weeks* with hard cuts.

### Scope traps (defer)
| Feature | Verdict |
|---|---|
| Procedural arena modifiers | Ship 3–5 hand-authored in Alpha; proceduralize later |
| Large card pool | Cap MVP at ~12; launch ~50–60, not hundreds |
| Pixel art / juice | Programmer art until fun is proven; first art pass in Beta |
| Boss (heuristic) | Beta — after the core loop and a multi-fight run are proven |

### MVP / vertical slice — answers *"is the draft+fight loop fun enough to do twice?"*
**IN:** one 7×7 arena (no modifiers); swipe draft with weight + count caps and **weight = power**; sequential combat (directional move, adjacency-facing collision, lower-weight-first); **HP bars with persistent player HP across a short run**; greedy heuristic AI; win/lose + restart; **programmer art**; **data-driven cards (~12) from day one**.
**CUT:** all bosses, meta/persistence-between-sessions, XP/levels/modifiers, card-stealing, procedural modifiers, multiple arenas, pixel art/juice/audio, tutorial, monetization. *(LLM is gone entirely.)*
**Acceptance test:** 5 testers play 3+ loops; ≥3 say "one more run" unprompted.

### Phased roadmap
| Phase | Set | Question | Solo effort |
|---|---|---|---|
| **MVP** | Draft + sequential combat + persistent-HP run + restart, heuristic AI, ~12 data-driven cards, programmer art | Is the loop fun? | 3–5 wks |
| **Alpha** | Card-steal reward, XP + 1-of-3 modifiers (3–5 authored), full N-fight run, ~20 cards, readability art | Does a run escalate well? Is the weight/XP/HP economy tuned? | 6–10 wks |
| **Beta** | **Heuristic boss** (counter-picks skipped cards), meta-unlocks, persistence, first real pixel-art + juice + audio, ~35–45 cards | Does meta drive retention? Does the boss feel like a smart climax? | 8–14 wks |
| **Launch** | ~50–60 cards, full polish, store assets, analytics, balance/soft-launch pass | Will players retain & recommend? | 6–10 wks |

### Prototyping order (de-risk fastest)
1. **Combat-feel prototype FIRST** — hardcoded units, tune readability of the sequential directional-collision rules **on a real device with thumbs**. Highest-uncertainty mechanic.
2. **Draft-feel prototype** — swipe deck + caps + give-to-opponent + weight=power readout. Do players *understand* it (especially that gifting weight makes the enemy stronger) without a tutorial?
3. **Integrate** into the real loop with persistent HP. 4. Heuristic AI. 5. Heuristic boss (Beta).

### Content reality
Replayability = **synergy density × build variety**, not raw card count. 50 interacting cards out-replay 200 flat ones. **Data-driven cards from day one** with a *small composable effect vocabulary* (mapped to combat verbs) is the highest-leverage early investment.

---

## 7. Top Risks (consolidated)
1. **Core loop isn't fun** — novel sequential combat reads as confusing on mobile → prototype combat-feel first, on-device; pivot fast if the 2nd-run rate is low.
2. **Weight tuning** (§1, decided: total accumulated weight) → playtest that late-game "fighting up" via gifting is a real gamble, not trivial or impossible (persistent HP is the safety pressure); tune the XP `base`/`k` and the `power_for_weight` curve together.
3. **Combat doesn't express the build** → ensure weight→power is *felt* via concrete combat verbs, not just bigger numbers.
4. **Content/balance death march** → data-driven cards, capped counts, small effect vocabulary.
5. **Polish-as-procrastination** → programmer art until the acceptance test passes.
6. **Crowded mobile-roguelite market** → lean on the novel hook (snake + give-to-opponent + weight-initiative + persistent-HP attrition); soft-launch one region; validate retention before paying for UA.

---

## 8. Immediate Next Actions
1. ✅ Decision #9 locked: first-strike + XP use **total accumulated weight**.
2. Confirm the remaining defaults in §2.6 (adjacency, combat-verb set, snake-tail body question).
3. Define the **`power_for_weight()` curve** + the **XP formula constants** in a `RunConfig` `.tres`.
4. Spin up Godot 4.4.x; **week-1 spike: signed iOS device build** (C# vs GDScript go/no-go).
5. Build the **combat-feel prototype** on-device, then the **data-driven card schema** with ~12 cards.
