# Crew note for the animation agent: owner playtest, 17 Dec 2026

Status: presentation requirements only. None of these change a game rule. Written by the rules keeper. Related questions for the owner: OQ-200 and OQ-201 in `spec/open_questions.md` (not yet answered; do not build anything from them).

How the game works, in one line: the game logic runs instantly and returns a list of events. Your animation plays them afterwards and decides the timing. Logic code never waits.

## 1. Specials appear in their own cell and act from there (owner note 3)

When a Jade Orb combo turns pieces into specials (Orb + Rocket, Orb + Firecracker, Orb + Crane), each new special must visibly appear in the cell where the Orb put it. It then takes effect from that cell.

- The rules already say this (IR-25, IR-94). Each converted Rocket or Firecracker fires from the cell it was converted in, lowest first, then left-most, and each one finishes (fall and refill included) before the next starts. Each converted Crane takes off from its own cell and flies on its own.
- Events to read: `orb_fire` (the Orb's conversion), then the events of each converted special in turn (`rocket_fire`, `blast`, `crane_takeoff`, `crane_target`, `crane_landing`). Use the cell on each event as the place to show the special and as the start of its effect.

## 2. Dew splashes together with the special's effect (owner note 4)

Dew should appear when the special has done its job, in sync with that effect. Example: the Orb turns pieces into Firecrackers in the top left. The dew should splash with that Firecracker's blast, not afterwards.

- The rules already give the dew in the same step as the special's effect (IR-53, IR-105). Nothing is delayed in the logic, so the sync is yours to build in the AnimationQueue: play each dew splash with the effect step that caused it.
- Opening a water gourd (IR-105): events come in this order: the hit, `gourd_opened` (cell), then one `dew_given` for each cell that got dew. `dew_given` carries `data.source` (the gourd uses `"gourd"`). Splash these together with the special's blast or line.

## 3. Gaps in the animation code today

- `src/presentation/animation_steps.gd` has no step for `gourd_opened` or `dew_given`. They are ignored, so nothing plays when a gourd opens or when dew appears from a gourd. Add steps for both.
- Dew given by a match or by a special clearing a piece on dew (IR-53) sends no event at all. The animation cannot splash it in sync. This needs a small change by the godot-engineer: an event such as `dew_given` with a `data.source` (for example `"match"` or `"special"`). It changes no rule. Ask the producer to route it.

## 4. The visual reading of "specials appear at the box they merge into" (owner note 2, reading a)

Likely meaning: the matched pieces slide together into the cell where the special appears, then the special shows there. This is animation only and does not move the special. Where the special appears is still decided by the rules (IR-40) until the owner answers OQ-201. If she says she meant a rule change, this note will be updated.

Build it so the converging target is read from the `special_created` event's cell, not hard-coded. Then a later rule change (OQ-200 / OQ-201) needs no animation change.

## Added 17 Dec 2026 (second playtest round)

### A. Dew picture lags the dew goal (levels 30, 38, and every dew level)
Owner saw the dew goal read DONE (e.g. "73 / 73") while a few playable cells still had no dew picture. Checked: the MODEL is right (40 bot runs each on levels 30 and 38: whenever the goal said done, every playable cell had dew, 0 mismatches). The picture is what lags.
- The board view draws dew from its own snapshot (`scenes/greybox/greybox_board_view.gd`, `_obstacles`). It only changes on `hit`, `obstacle_cleared`, and the last `sync` step.
- Dew given by a match or a special (`HealingDew.spread_by_match`, `spread_to_covered`, `board_damage.gd`) emits NO event. The gourd emits `dew_given` but `AnimationSteps` has no case for it.
- `_on_goal_reached` (`greybox.gd`) shows DONE as soon as the model is done, before the animation catches up.
- Fix for the animator: (1) emit `dew_given` with the cell from `HealingDew._give_unless_goo` and the gourd path, only when the cell had no dew; (2) add a step in `AnimationSteps` and have the board view apply it. Dew should appear when the special or match has done its job (see the earlier note below), and a win must not show until the last dew has appeared. Also check the last `sync` step is never skipped by the win finale: if the cells stay bare AFTER the animation ends, that is a second bug.

### B. Rocket icon facing (IR-106, drawn only; OQ-206 for defaults)
The Rocket icon faces the way it will shoot, by where it sits: column Rocket faces down in the upper half, up in the lower half; row Rocket faces right in the left half, left in the right half; the exact middle line either way. The helper `RocketFacing.facing(kind, cell, width, height)` gives up/down/left/right. Recompute whenever the Rocket moves or falls. Art needs four facings: either four images or the two existing images turned 180 degrees.

### C. Idle hint (PAUSED until art, UI and animation are done)
If a player waits too long and no move is made (the level 24 case: the player can't find a move), show a small hint on one valid swap (the bot's `choose_move` or the tutorial hint cells can pick it). Needs: an idle timer (suggest 8 to 10 seconds, tune in playtest), a gentle pulse on the two cells, cancelled by any touch. No rule change. Owner decision 17 Dec 2026: ok to pause.

### D. Tutorial hint on level 4 and other levels
Owner could not see the level 4 Rocket hint (`"tutorial": {"teach": "rocket", "hint_cells": [[4,4],[5,4]]}`) in the grey box. Keep it; it should show once the tutorial art and UI exist.

## Status 17 Dec 2026: dew animation built (branch build/dew-animation)
Done in code (placeholder look, timings DEW and GOURD_OPEN = 0.2 s, provisional):
- The model emits `dew_given` (cell, source match/special/gourd) for every newly dewed cell (IR-53, IR-105).
- `AnimationSteps` has `dew_given` and `gourd_opened` steps. A step may carry `with` (index of an earlier step it plays together with); a dew splash plays with the clear or fire step that caused it. `start_times`, `play_order` and `AnimationQueue` follow this.
- The board view draws dew from the steps (`BoardSnapshot.apply_step`) and shows a scale-pop-and-fade splash. `goal_done` always comes after every dew step before it, and the last step is always `sync`.
- Goals in the grey-box HUD show one short of their total until their `goal_done` step plays.
Left for the animator / art pass:
- Real splash art and sound; the gourd opening only flashes the cell for now.
- The gourd stays drawn until the final `sync` step (the view has no step that removes it when `gourd_opened` plays). Cosmetic; remove the gourd in `apply_step` for `gourd_opened`.
- The goal HUD hold logic is now the pure helper `src/presentation/goal_hud.gd` (`GoalHud.shown_progress`, `is_done_shown`, `next_was_done`), tested in `tests/presentation/test_goal_hud_ir56.gd` including a replay of levels 30 and 38. `_show_goals` in `greybox.gd` only calls it.
- Eyes-on check of splash size, fade, timing and DONE timing on levels 30 and 38 (set `slow_motion` to 2).
