# Auto-Chess Vertical Slice Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build and test the first playable auto-chess vertical slice: persistent 3-unit squad, swipe draft, 5-card visible hands, fixed-tick 5x6 battle, card pause/play, and player-only weapon rewards.

**Architecture:** Add a new `AutoBattle*` rules layer beside the existing turn-based `CombatSim` instead of stretching the 1v1 sim. Keep content/data as `Resource` or `RefCounted`, rules in `core/`, and scenes as simple controllers/renderers.

**Tech Stack:** Godot 4 GDScript, existing headless `tests/test_main.gd`, existing autoloads (`RunManager`, `GameManager`, `EventBus`).

---

## File Map

- Create `snake-swipe/data/unit_def.gd`: authorable race/class/base-stat unit definition.
- Create `snake-swipe/data/weapon_def.gd`: player-only weapon reward definition.
- Create `snake-swipe/data/battle_card_instance.gd`: runtime hand card wrapper with ownership/carryover state.
- Create `snake-swipe/data/auto_battle_unit.gd`: runtime unit state for auto-battle.
- Create `snake-swipe/data/auto_battle_state.gd`: fixed-tick board, unit list, hands, RNG, event log.
- Create `snake-swipe/core/auto_battle_sim.gd`: pure fixed-tick movement, targeting, attacks, card play, winner detection.
- Create `snake-swipe/core/auto_content.gd`: small vertical-slice unit/card/weapon content.
- Modify `snake-swipe/core/enums.gd`: add race/class/card target enums.
- Modify `snake-swipe/core/balance.gd`: add auto-battle constants and weight cap curve.
- Modify `snake-swipe/data/run_state.gd`: add squad, hands, carried cards, weapons, new round state.
- Modify `snake-swipe/autoload/run_manager.gd`: build auto-battle state, commit draft to hands, carry player cards, discard enemy cards, assign weapons.
- Modify `snake-swipe/scenes/draft/draft_controller.gd`: enforce 5-card hand cap and real swipe behavior; keep buttons as helpers.
- Modify `snake-swipe/scenes/combat/combat_controller.gd`: replace turn UI with 5x6 auto-battle view and card pause/play controls.
- Modify `snake-swipe/scenes/result/result_screen.gd`: add simple weapon reward choice after victory.
- Modify `snake-swipe/tests/test_main.gd`: add red/green tests for pure auto-battle and run-management rules.

## Task 1: Core Data And Enums

**Files:**
- Modify: `snake-swipe/core/enums.gd`
- Create: `snake-swipe/data/unit_def.gd`
- Create: `snake-swipe/data/weapon_def.gd`
- Create: `snake-swipe/data/battle_card_instance.gd`
- Create: `snake-swipe/data/auto_battle_unit.gd`
- Create: `snake-swipe/data/auto_battle_state.gd`
- Test: `snake-swipe/tests/test_main.gd`

- [ ] **Step 1: Add failing tests for auto-battle state basics**

Add tests that construct a 5x6 `AutoBattleState`, verify bounds, add two units, and clone independently.

- [ ] **Step 2: Run tests and verify failure**

Run: `/Applications/Godot.app/Contents/MacOS/Godot --headless --path snake-swipe res://tests/test_main.tscn`

Expected: failure because `AutoBattleState`, `AutoBattleUnit`, and `UnitDef` do not exist.

- [ ] **Step 3: Implement minimal data classes**

Add race/class enums, unit definitions, weapon definitions, card instances, battle units, and battle state with clone/in-bounds helpers.

- [ ] **Step 4: Run tests and verify pass**

Run the same headless command. Existing tests plus new state basics should pass.

## Task 2: Fixed-Tick Movement, Targeting, And Attacks

**Files:**
- Create: `snake-swipe/core/auto_battle_sim.gd`
- Modify: `snake-swipe/tests/test_main.gd`

- [ ] **Step 1: Add failing tests for nearest-target movement and range**

Tests should verify:
- Non-priest melee unit moves 4-directionally toward nearest enemy.
- Melee attacks adjacent enemy.
- Mage attacks enemy within range 3 without line of sight.
- Priest heals damaged ally first and weak-attacks enemy when no ally is damaged.

- [ ] **Step 2: Run tests and verify failure**

Expected: failure because `AutoBattleSim.step()` is missing.

- [ ] **Step 3: Implement minimal `AutoBattleSim.step()`**

Implement fixed tick, simple cooldowns, nearest-target selection, 4-direction movement, melee attack, range-3 attacks, priest healing fallback, and winner detection.

- [ ] **Step 4: Run tests and verify pass**

Run headless tests and fix only issues required by these behaviors.

## Task 3: Hands, Card Play, Weight Cap, And Carryover

**Files:**
- Create: `snake-swipe/core/auto_content.gd`
- Modify: `snake-swipe/core/balance.gd`
- Modify: `snake-swipe/data/run_state.gd`
- Modify: `snake-swipe/autoload/run_manager.gd`
- Modify: `snake-swipe/tests/test_main.gd`

- [ ] **Step 1: Add failing tests for hand and draft rules**

Tests should verify:
- Weight cap curve returns 10, 12, 14, 16 for rounds 0, 1, 2, 3+.
- Player hand max is 5.
- New player cards replace older carried cards when over 5.
- Enemy unplayed cards are discarded after battle.
- Skipped cards are not stored.

- [ ] **Step 2: Run tests and verify failure**

Expected: failure because new hand/carryover helpers do not exist.

- [ ] **Step 3: Implement minimal run hand logic**

Add vertical-slice cards in `AutoContent` and add `RunManager` helpers for committing auto-draft, carrying player unplayed cards, discarding enemy cards, and building auto-battle state.

- [ ] **Step 4: Run tests and verify pass**

Run headless tests.

## Task 4: Race/Class Synergies And Weapons

**Files:**
- Modify: `snake-swipe/core/auto_battle_sim.gd`
- Modify: `snake-swipe/core/auto_content.gd`
- Modify: `snake-swipe/autoload/run_manager.gd`
- Modify: `snake-swipe/tests/test_main.gd`

- [ ] **Step 1: Add failing tests for synergies and weapons**

Tests should verify:
- Two snakes extend poison duration.
- Two warriors start with shield.
- Weapon reward offers only classes present in squad.
- Weapon assignment fills empty matching slot first.
- If all matching slots are full, replacement uses seeded random and old weapon disappears.

- [ ] **Step 2: Run tests and verify failure**

Expected: missing synergy/weapon behavior.

- [ ] **Step 3: Implement minimal synergies and weapon rewards**

Implement only the tested synergy subset and 12 candidate weapon definitions. Do not implement every future synergy effect if not needed for vertical slice.

- [ ] **Step 4: Run tests and verify pass**

Run headless tests.

## Task 5: Draft Screen And Real Swipe Flow

**Files:**
- Modify: `snake-swipe/scenes/draft/draft_controller.gd`
- Modify: `snake-swipe/tests/test_main.gd`

- [ ] **Step 1: Add focused draft logic tests**

Add pure tests for action assignment with 5-card hand cap, weight cap, take/give/skip, and skip disappearance.

- [ ] **Step 2: Run tests and verify failure where behavior changed**

Expected: old draft count/skip behavior does not match new design.

- [ ] **Step 3: Update draft controller**

Keep left/take, right/give, up/skip. Support touch drag as the primary path. Keep buttons as debug helpers. Show 5-card hand counts and current weight cap.

- [ ] **Step 4: Run tests and smoke test draft scene**

Run headless tests. Scene smoke should still instantiate draft screen.

## Task 6: Auto-Battle Screen And Card Pause

**Files:**
- Modify: `snake-swipe/scenes/combat/combat_controller.gd`
- Modify: `snake-swipe/tests/test_main.gd`

- [ ] **Step 1: Add scene smoke expectations**

Ensure combat scene can instantiate with auto-battle state, up to 6 markers, 5x6 board, and visible player hand buttons.

- [ ] **Step 2: Run tests and verify failure**

Expected: current combat screen is turn-based and only supports two markers.

- [ ] **Step 3: Replace combat controller orchestration**

Render 5x6 board, unit markers, HUD, card row. Drive `AutoBattleSim.step()` on a timer. Pause when a player card is selected. Allow multiple card plays before resume.

- [ ] **Step 4: Run tests and manually smoke run scene if Godot GUI/headless permits**

Run headless tests. If GUI is available, start project and verify draft -> battle -> result loop.

## Task 7: Result Screen Weapon Rewards

**Files:**
- Modify: `snake-swipe/scenes/result/result_screen.gd`
- Modify: `snake-swipe/tests/test_main.gd`

- [ ] **Step 1: Add tests for result reward helpers**

Test that victory creates 3 usable weapon offers where possible and applies chosen weapon.

- [ ] **Step 2: Run tests and verify failure**

Expected: result screen has no weapon reward behavior.

- [ ] **Step 3: Implement minimal reward UI**

On victory, show 3 weapon buttons filtered by squad class. Apply chosen weapon and continue to next draft.

- [ ] **Step 4: Run full headless suite**

Run: `/Applications/Godot.app/Contents/MacOS/Godot --headless --path snake-swipe res://tests/test_main.tscn`

Expected: all tests pass.

## Task 8: Final Verification And Commit

**Files:**
- All changed implementation/test files.

- [ ] **Step 1: Run full test suite**

Run: `/Applications/Godot.app/Contents/MacOS/Godot --headless --path snake-swipe res://tests/test_main.tscn`

Expected: all tests pass.

- [ ] **Step 2: Review git diff**

Run: `git diff --stat` and `git status --short`.

Expected: only implementation, tests, and plan files changed.

- [ ] **Step 3: Commit on `dev`**

Run:

```bash
git add docs/superpowers/plans/2026-06-08-auto-chess-vertical-slice.md snake-swipe
git commit -m "Implement auto-chess vertical slice"
```

- [ ] **Step 4: Push if requested/needed**

Run:

```bash
git push -u origin dev
```

Only push after local tests pass.

