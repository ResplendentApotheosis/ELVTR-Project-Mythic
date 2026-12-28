# Animation timing log and plan (Phase 1: log and plan, nothing fixed yet), 26 Dec 2026

Written by the Animation and Juice agent. Nothing in `src/`, `scenes/`, `tests/`, `spec/`, `docs/`, `levels/` or `assets/` was changed. The only new file in code is the log tool `tools/timing/timeline_log.gd`. The raw log of every case below is in `handoffs/evidence/animation-2026-12-26/timeline_log_raw.txt` (about 1100 lines).

## 0. The tool

`"$GODOT_BIN" --headless --path . -s res://tools/timing/timeline_log.gd -- <case|all|list> [seed] [view]`

- Builds a board by hand (unique filler pieces, so nothing matches by accident), plays one move with the real `BoardModel`, `MatchResolver` and `AnimationSteps`, and prints every step of the plan: type, start, end, cells, whether it blocks, **which step it waited for** and **which steps wait for it**.
- Also prints: the cause of every Crane take-off (read from the event list), the wait between the pop and the first falling piece, and a plan-level check of how long each cleared cell stays empty and when a fading sprite shares a cell with a moving piece.
- With the extra word `view` it also plays the move in a **real `GreyboxBoardView` and `AnimationQueue`** (headless, real time) and samples every frame: pictures freed while still full size and opaque ("hard vanish"), Crane picture on screen or not, two pictures on one cell, cells empty for more than 0.15 s, slowest frame.
- Cases: `rocket_crane_in`, `rocket_crane_next`, `rocket_firecracker`, `orb_hit_rocket`, `orb_hit_crane`, `firecracker_crane`, `merge4`, `merge_square`, `cascade_merge`, `multi_hit`, `orb_tap`, `tail_slam`, `plain3`, `level30` (bot moves, shows the first two moves with two Crane take-offs).
- No debug switch was needed: it only reads. It writes no save file (level 30 uses the throwaway `user://zf_timeline_log_save.json`).
- Limit: the view check follows wall-clock frames in a headless run. It sees pictures, scale and alpha, not pixels. Whether a swap looks like a "flash" still needs frame strips from a real window (planned for each fix in Phase 2).

## 1. The four questions of section 7

### Q1. What waits before the fall starts?

For a plain move almost nothing: the fall starts 0.017 s (one frame) after the pop ends (plain 3-match: pop 0.12 to 0.24, fall at 0.257). Merge: the fall starts when the 0.15 s glide ends. What does hold things back:

| Hold | Where it comes from | Seen in |
|---|---|---|
| **Serial obstacle steps.** Every `hit` and `obstacle_cleared` step is 0.1 s and **blocks**, one after the other, starting only after the clear's lead (about 0.34 s for a Rocket line). 12 steps = 1.2 s in which the board is still and only one obstacle changes picture at a time. The next chain step (the next Rocket) waits for all of them. | `animation_steps.gd` `"hit"` / `"obstacle_cleared"` branches (`HIT`, `OBSTACLE_GONE`, no `with`) | `multi_hit` (hits at 0.34, 0.44, 0.54, 0.64); level 30 seed 3 move 8: fall ends at 0.78 s, then **1.1 s of serial hits** (0.82 to 1.92), then a 0.14 s `wait`, then the next Rocket at 2.06 s |
| `wait` hold (LIFT_HOLD) before a set-off special fires, after the squash | `_hold_for_ghost` | same level 30 move: 1.92 to 2.06 |
| `crane_target` hold (0.3 s) before a Crane takes off, placed **after** the fall and refill of the merge | `CRANE_TARGET` | `rocket_crane_in`: merge 0.12 to 0.27, fall and refill to 0.57, target marker 0.57 to 0.87, take-off 0.87 |
| Spin (0.4 s) and a column wait in combos: a cell is refilled only when every cleared cell above it on its path has popped (IR-188) | `_stagger_falls`, `_spawn_waits` | Rocket + Firecracker: pop starts 0.52, fall starts 0.80, centre cells empty for 0.58 s |
| Orb balls: the pops follow the balls (0 to 0.45 s), fall starts 0.34 after the tap | `_add_projectiles` | `orb_tap` |

Finding 1 ("cascades start late"): a cascade clear starts exactly when the previous fall and refill have landed (0.557 in `cascade_merge`), i.e. 0.44 s after the previous pop started. No extra wait is in the plan. The S1 reference video has about 0.3 s. Cause: the fall (0.25 to 0.30 s) is ease-in, so the chain waits for the full fall.

### Q2. Where does the 1 s merge come from?

**It does not come from the plan.** A 4-line merge (`merge4`), a 2x2 merge (`merge_square`) and a cascade merge (`cascade_merge`): swap 0.12, glide 0.15 (0.12 to 0.27), special grows 0.35 (does not block), fall at 0.27. The whole move is 0.64 s (view playback: 0.64 s, slowest frame 9 ms). The merge itself is 0.15 s and the new special is at full size 0.35 s after it starts. I could not reproduce any 1 s stretch. Likely suspects, all unverified because the crew has no device log:
1. Real frame time on the phone or web (the headless run has 8 to 17 ms frames); `FrameLog` exists for this: ask the owner for one on-device frame log of a merge.
2. The pieces glide, then vanish at full size (see finding 2 below), so the merge reads as "sits there, then pops".
3. In clips 14 and 17 the merge was probably the tail of a longer move (a Firecracker, Crane flights): the owner times from the swap, not from the merge. Clip 14, 7 to 8 s is in the middle of the Firecracker + Crane move of finding 13.

### Q3. Are pieces removed from the model before their fade sprites finish?

Three layers, three answers:
- **BoardModel**: yes, always. Logic resolves instantly (by design), so the model is final before the first step plays.
- **BoardSnapshot**: the piece grid is only taken *before* the move; obstacles are a copy updated per step. No problem there.
- **The view (`GreyboxBoardView`)**: yes, and this is the real cause of findings 3 and 7. `_pop_away` erases `_tiles[cell]` **at the start** of the pop and parks the sprite in `_dying`; for a beam, the sprite stays visible for `delay + 0.12 s`. From then on the cell counts as empty: `_play_fall` and `_play_spawn` put new pieces there. Dying sprites are on the same layer as live pieces, so a new piece draws **on top** of an old one. Measured in the real view: level 30 seed 3 move 8: 26 cells with two visible pictures for more than 0.03 s, worst 0.26 s at (0,0); `orb_hit_rocket` 0.10 s at (2,6); every merge 0.08 s at the special's cell (the gliding pieces and the growing special).
- Part of it is deliberate (IR-188: a new piece may start 95% of its fall before the cells above it are clear, `SPAWN_HEAD_START`). The GDD fix is the fade layer under the board, which makes the overlap legal and invisible.
- Related: `_remove_tile(cell)` does `queue_free` with no fade. It is called in `_glide_away` (end of glide), `_play_fall` (`_remove_tile(to)`), `_play_spawn`, `_play_special`, `_fly_crane`. That is where "tiles vanish on one frame" comes from (finding 2: the 4 peaches slide into the Rocket's cell, then are freed full size and opaque on one frame, measured: 4 hard vanishes at 0.28 s on the special's cell).

### Q4. Are obstacle pictures swapped by `queue_free` plus a new sprite on the same frame?

Not by sprites at all. Obstacles are **drawn directly** in `GreyboxBoardView._draw()` and `_draw_overlays()` from the `_obstacles` dictionary through `ObstacleTheme.draw_content` / `draw_underlay` / `draw_overlay`. A `hit` step runs `BoardSnapshot.apply_step` (changes `hp` in the dictionary), then `_flash([cell], 0.1)` (a white overlay) and `queue_redraw()`. The next frame draws the new picture (`lantern_key`, `pillar_stage`, `OB07_<hp>`, ...). So the swap is a **hard one-frame change with no old picture left to fade**. Pillars: one `hit` step per pillar, and `pillar_plan` redraws all 3 blocks with the new stage on that one frame. Cells hit by the same line are not on the same frame in the plan (they are serial, section Q1), but each one is a hard swap.

## 2. Timelines (excerpts; full text in the raw log)

Times in seconds from the swap or tap. `with` = starts with another step.

**Plain 3-match (reference):** swap 0 to 0.12, clear 0.12 to 0.24, fall + spawn 0.257 to 0.55, squash, still at 0.63. Cells empty 0.20 s each (view-measured).

**Merge 4 (`merge4`):** swap 0.00 to 0.12 | clear (glide to cell) 0.12 to 0.27 | special grow with the clear, 0.12 to 0.47, does not block | spark 0.12 to 0.47 | fall + spawn 0.27 to 0.56 | squash | total 0.64.

**Crane swapped, completes a 4-line (`rocket_crane_in`, findings 2 and 19):**

| # | step | start | end |
|---|---|---|---|
| 0 | swap | 0.000 | 0.120 |
| 1 | clear (4 pieces glide to (3,6)) | 0.120 | 0.270 |
| 2 | special: Rocket grows | 0.120 | 0.470 |
| 4 | fall (23 moves) + spawn | 0.270 | 0.570 |
| 7 | crane_target marker | 0.570 | 0.870 |
| 8 | **crane_takeoff** | 0.870 | 1.370 |
| 10 | crane_landing | 1.370 | 1.520 |

View playback: Crane picture on its cell until 0.27, **no Crane picture on screen from 0.28 to 0.88 s (0.60 s)**, then it flies. Same for `orb_hit_crane` (0.28 to 0.88).

**Rocket + Firecracker (`rocket_firecracker`, finding 4):** swap 0 to 0.12 | combo | spin 0.12 to 0.52 | clear 45 cells, delays up to 0.35 (0.52 to 0.64) | fall 0.797 to 1.307 | total 1.39. Centre cells (4,4), (5,4) are empty 0.58 s, (5,5) 0.61 s. The Orb at (1,2) is simply one of the 45 cleared cells (no effect shown: finding 4 "the Orb disappears with no effect").

**Orb made, then hit by a column Rocket (`orb_hit_rocket`, findings 6 and 20):** swap 0 to 0.12 | glide + Orb grows 0.12 to 0.47 | fall 0.27 to 0.52 | Rocket fire 0.57 to 0.82 (its column line covers the new Orb, which is lifted and waits) | pops 0.57 to 0.92 | refill of that column 0.707 to 1.19 | **orb_fire 1.19 to 1.34** (5 pieces, pops delayed up to 0.37) | fall at 1.64 | total 2.0. So the Orb waits about 0.4 s glowing at its cell, then fires with a 0.15 s flash and **no ball picture** (see Orb root cause).

**Tail Slam (`tail_slam`, finding 10):** events: `booster`, `clear[booster:9]`, `fall`, `refill`. The `booster` event produces **no step**. Plan: clear 0 to 0.12, fall 0.137 to 0.477, total 0.56. Nothing is drawn for the slam itself.

**Multi-hit Rocket line (`multi_hit`, findings 5 and 12):** rocket_fire 0 to 0.25, line clear with beam delays up to 0.22 | pillar hit 0.342, cocoon hit 0.442, lantern hit 0.542, moss hit 0.642 (each 0.1 s, blocking, serial) | fall already started at 0.137 | squash 0.742. The obstacles change picture 0.2 to 0.5 s **after** the flame passed and after the pieces around them have already fallen.

**Level 30 (finding 15):** see section 3.

## 3. Root cause per finding

| # | Finding | Root cause (reproduced unless marked) |
|---|---|---|
| 1 | Cascades start late | The chain step waits for the full ease-in fall (0.25 to 0.30 s). Cascade clear starts 0.44 s after the previous pop started. No extra wait in the plan. |
| 2, 19 | Crane vanishes at a merge, comes back to fly | **Reproduced (`rocket_crane_in`, `orb_hit_crane`).** When a Crane is swapped, the *logic* empties its cell at once and the pieces above fall into it (`fall` event `(3,4)>(3,5)`), then a later `crane_takeoff` event clears whatever fell in. The *plan* keeps the Crane picture until the take-off step (after fall, refill, 0.3 s target marker). When the fall step runs, `_play_fall` calls `_remove_tile(to)` on the Crane's cell: the Crane picture is freed at 0.28 s and only reappears as the flying Crane at 0.88 s: a **0.60 s gap**. The 4 peaches vanish on one frame because `_glide_away` ends with `_finish_dying` at full size. |
| 3 | Tiles vanish abruptly, reappear jerkily, old tiles fade under new ones | Dying sprites share the layer with live pieces and the cell is treated as empty when the pop *starts* (Q3). Hard `queue_free` calls (Q3). Measured double occupancy up to 0.26 s. |
| 4 | Rocket + Firecracker refill jerky, Orb gone with no effect, "everything hangs" | The combo spin is 0.4 s, then cells pop along the lines (delay up to 0.35), then fall starts 0.28 after the pop start because each column waits for all its cleared cells: centre cells empty 0.58 to 0.61 s. Obstacle steps on top of that are serial (Q1). The Orb in the area is just one more cleared piece: it is not fired, so nothing is shown (it has no colour clear to make). |
| 5, 12 | Jerky recovery with multi-hit obstacles, worst pillars | Hard one-frame picture swap through `queue_redraw` (Q4), serial 0.1 s blocking hit steps (Q1), a pillar's three blocks change on one frame, hits come 0.2 to 0.5 s after the flame has passed. |
| 6, 20 | Orb gone after 0.8 s with no effect; colour fades later | **Two causes.** (a) **Presentation:** a plain `orb_fire` step carries a ball plan (`projectiles`, 0.25 s flight, spread 0.2 s) and the pops are timed to the balls, but `GreyboxBoardView._play_fire` never draws `projectiles` (only `_play_wave` and `_play_convert` do). So the pieces fade at staggered times (0.0 to 0.45 s) with no visible cause. (b) **Rule behaviour to tell the owner (not a presentation bug):** after a Crane is swapped, its emptied cell lets the new Orb fall onto it; the Crane's take-off then "covers its own cell" (OQ-34), which sets the Orb off. In `orb_hit_crane` the Orb is made at (2,6), falls to (2,7), is set off by the Crane's take-off clear and fires at 1.91 s. In `orb_hit_rocket` the Rocket's column covers it (chain row 04). Both are rule outcomes; the fix is to show them. The owner's option in the findings note (an Orb made this move is not set off by the same move) is a rules-keeper question. |
| 7 | Tapped Firecracker, old tiles not cleared before new appear | Same as 3 (not reproduced separately; the tapped Firecracker "pops with the pieces it clears" and the plan lets new pieces enter 0.95 of their fall early). |
| 9, 18 | Board empty after a clearance; tiles settle abruptly | Cells empty 0.18 to 0.30 s in ordinary moves (the ease-in fall needs 71% of its time to reach the next cell), 0.58 s in combos. Landing squash is 0.12 s (12% squash). Not reproduced as "abrupt". |
| 10 | Tail Slam shows splinters only | `booster` event has no step in `AnimationSteps` (the comment says so); only the clear is drawn. |
| 13 | Firecracker blast crosses a Crane: no reaction, vanishes, flies | Plan: Crane `crane_react` 0 to 0.35 (hop and flap), blast clears at 0.20 and lifts the Crane into the waiting layer (`_lift` ends its hop tween), take-off at 0.35 frees that picture and starts the flying picture in the same frame (different picture: closed wings, then `crane_fly_*`). View log: Crane picture present all the time (ghost layer from 0.2), one hard swap at 0.36. **I could not reproduce a vanish.** The same-frame swap between two different pictures is the likely "split second". Unverified until there is a pixel strip. |
| 14, 17 | Merge takes ~1 s | Not in the plan (Q2). Unverified. |
| 15 | Level 30: Cranes fly, second one unexplained | See below. |
| 16 | Orb fires as a flash, one colour gone on one frame | Same as 6 (a): balls planned, never drawn. In the log the pops are staggered 0.32 to 0.77 s (9 cells), but the only thing the player can see is a 0.15 s white flash on all targets (`_flash(step.cells)`) and then pieces vanishing one by one. The clip shows them going at 1.95 s together; possible if a frame hitch eats the stagger (the pop uses the real clock). |

### Finding 15: which rule sets off each Crane (level 30, bot moves)

The log prints the cause for each take-off from the event list. Causes seen in sampled level 30 moves (bot play, seeds 1 to 4; the bot does not pull, so the Crane bump never occurred):
- **Rocket line reach (chain row 04):** "Rocket at (5,5), column line, its cells include (5,6)": the second Crane was in the Rocket's line (seed 1, move 13). Also "Rocket at (6,1), column line, its cells include (6,8)" (seed 1, move 12).
- **Rocket + Firecracker combo lines:** "clear[combo] listed its cell: combo rocket_firecracker" (the white wide band: the combo's 3-wide lines cover the Crane). Seen in two separate moves.
- **Firecracker blast (chain row 04):** both Cranes in seed 3 move 8 were set off by the blast at (6,8), at different times.
- **A Crane's landing hit (chain row 04):** the second Crane in seed 4 move 10 was hit by the first Crane's landing at (0,8).
- **Crane bump (row 225):** not seen; it needs a pulled swap, which the bot never makes. The owner's clip 15 therefore most likely shows the combo line reach or a Rocket line (as the findings note guessed), but the cause of the exact second Crane is **not verified**.

## 4. PLAN (order: specials, fall and refill, obstacle cross-fades, hero boosters)

Rule for all of it: events stay identical (R3.check_events in every test), the 3 s cap, `MoveWatchdog`, `plan_timing` floors and `ViewAudit` are untouched, no new game numbers (numbers below are from the GDD Feel table).

### P1. Specials

**P1a. A Crane never vanishes.**
- Change: when the logic empties a swapped or hit Crane's cell, the view keeps the Crane picture (lift it into the waiting layer at the swap or hit frame, the way `_lift` does for set-off specials) and the fall must **not** call `_remove_tile` on a cell that holds a waiting Crane; the falling piece waits in `_hidden_under` as it already does for ghosts. The Crane starts to lift off (wings open `crane_fly_a/b/c`) at the swap/merge, not after the refill. Move the take-off step (and drop the 0.3 s `crane_target` hold in front of it for this case) so it **starts with the merge** (offset 0.12 s) and flies while the merge, fall and refill play. A hit Crane flinches (`crane_fly_hit` plus a 0.1 s hop) at the moment of contact, then curves out.
- Meets: GDD "Chain reactions: reacts at the moment of contact", "Special created 0.25 s merge and glow", "Smooth playback: no dead time over 0.05 s", "Crane carrying a special" (the item leaves its cell at take-off).
- Tests (test-engineer): (1) in a swapped-Crane move with a merge, at every 1/60 s sample from the swap to the landing at least one Crane picture (standing, waiting or flying) exists; (2) no Crane picture is freed while at full size and opaque except at its landing pop; (3) the take-off step starts no later than the merge's glide end; (4) the move still ends by 3.0 s and the final sync equals the real board; (5) a Crane hit by a blast or a Rocket line has a `crane_react` that starts at the hit time and is not cut short by `_lift`.
- Pictures: none (crane_fly_a/b/c and crane_fly_hit exist).

**P1b. Merge into a special: no hard vanish.**
- Change: the gliding pieces shrink to 0.6x and fade over the last 0.05 s of the 0.15 s glide, then are freed (`_glide_away`); the special's cell is the target so nothing is freed at full size.
- Meets: GDD "New special appears: matched pieces glide into its cell over 0.15 s, grows 0.4x to 1.0x over 0.35 s", "no abrupt vanish".
- Tests: during the glide each gliding piece's centre reaches the special cell and its alpha at the last frame is 0 (or scale under 0.7); no gliding picture is freed at scale above 0.7; special scale is 0.4 at the first frame and never above 1.04.
- Pictures: none (`fx_spark` exists).

**P1c. Jade Orb: armed glow, ball wave, dissolve last.**
- Change: (1) draw `step.projectiles` for a plain `orb_fire` (call `_play_projectiles` in `_play_fire` for `orb_fire`): it is already planned, only not drawn. (2) While a lifted Orb waits (hit by a Rocket, a blast or a landing, or after the 0.25 s hold), it glows and shakes (`_glow` exists; add a small shake and a soft halo picture). (3) Pulse 0.15 s (`FIRE`), then balls to targets, nearest first, each target pops as its ball arrives. (4) The Orb dissolves last, 0.15 s after the last ball launches. (5) Keep the whole chain step under 0.4 s: shorten `PROJECTILE_SPREAD` 0.20 to 0.15 and `PROJECTILE` 0.25 to 0.22 (balls land within about 0.37 s of the pulse). No more `_flash` on all targets at once.
- Meets: GDD "Chain reactions", "Chain speed: each step at most 0.4 s", the S2 video "light and reactive", the finding's 0.3 to 0.4 s spread.
- Tests: an `orb_fire` step draws one ball per target (count equals targets) in a view test; each target's pop start is within 0.05 s of its ball's landing; balls launch nearest first; the first target pop is after the pulse (0.15 s); the Orb picture is the last one removed; the `orb_fire` step including balls is at most 0.4 s; an Orb that is lifted shows a glow state for the whole wait (never plain).
- Pictures: `fx_orb_glow` (see list). `fx_orb_ball` and `fx_orb_glitter` exist.
- Rule question for the rules-keeper and the owner, not for this plan: the Orb made by a swapped-Crane move falls into the Crane's emptied cell and is set off by the Crane's take-off (and a new Orb in the path of a Rocket fires). Presentation will show it; whether it should happen is the owner's call (the findings note's optional rule).

### P2. Fall and refill: one continuous flow

**P2a. Obstacle steps stop blocking.** Make `hit` and `obstacle_cleared` steps start `with` the clear that caused them, at the cell's own pop time (the beam delay or ball landing), non-blocking (`blocks: false`, `lead` 0). Cap the whole group at 0.4 s. The next chain step starts when the fall lands, not after N x 0.1 s.
- Meets: GDD "Chain steps: the next step starts the moment the previous lands", "Smooth playback: no dead time over 0.05 s", chain step at most 0.4 s.
- Tests: a move with 6 hits has no stretch over 0.05 s where only `hit` flashes play; the last `hit` step starts no later than 0.4 s after the first; the step after the fall starts at the fall's end (no hit chain between); plan total for level-30-style move shrinks (assert at most 3.0 s and the hit steps add less than 0.3 s to `total_duration`).

**P2b. A new fade layer under the board.** Dying sprites (`_pop_tile`, `_glide_away`, `_collect`) are reparented to a new `FadeLayer` (a `Node2D` added before the pieces layer). New and falling pieces draw above them; a sprite and a piece sharing a cell is then not a defect. Keep `SPAWN_HEAD_START`.
- Meets: finding section 4 (4) "Fade sprites live on a layer under the board"; GDD "Match clear: pop to 120%, gone in 0.12 s".
- Tests: after a pop starts, the dying sprite's parent is the fade layer, and its z-order is below every live piece; no live piece is ever under a dying sprite; ViewAudit counts still pass (IR-177: one picture per occupied cell, nothing left over).

**P2c. Pieces fall in the same frame as the pop starts.** The fall of a column starts when its cell's pop starts (not when it ends), because the dying sprite is now under the board. The new piece spawns above the board at the same frame. Cells stay empty at most 0.25 s (GDD) and I will aim for 0.15 s (the findings note); the GDD number wins if both cannot be met.
- Meets: GDD "Fall and refill: a cleared cell stays empty at most 0.25 s", finding 4.
- Tests: with the real view, the longest time a cleared cell has no picture standing or falling in it is at most 0.25 s (plain 3-match, Rocket line, Tail Slam, Orb tap, Rocket + Firecracker), at most 0.15 s for the plain 3-match; columns still start 0.02 s apart (max 0.05 s); a piece passing through a cell gets no squash; only a piece that rests gets the 12% squash and 4% overshoot.
- Open item: today Rocket + Firecracker leaves the centre cells empty 0.58 s because each column waits for its whole clear. That needs the per-cell pop time (already there for beams) to also drive spawn: planned, but check the 3 s cap with a test.

### P3. Obstacle pictures cross-fade

- Change: the view keeps the previous picture key of each obstacle that was hit and draws it fading out (alpha 1 to 0) while the new one fades in (0 to 1) over 0.12 s, same size, plus a 1.0 to 1.08 to 1.0 squash-and-pop on the hit. Cells that change on the same frame are staggered by 30 ms in reading order (pillar blocks: top block first). Done in `_draw` with an `ObstacleFade` helper (pure function of time, so a test can sample it), `queue_redraw` each frame only while a fade runs. Needs an alpha/tint parameter on `ObstacleTheme.draw_content`, `draw_underlay` and `draw_overlay` (drawing only; no rule changes).
- Applies to: pangolin wrap stages (OB07_3/2/1), lantern closed, torn, open (`lantern_key`), pillar fresh, cracked, crumbling (`pillar_stage`), cart tied/open, bramble and moss levels, goo.
- Meets: finding section 5 and the GDD "no hard picture swaps".
- Tests: `ObstacleFade.alpha_old(t)` and `alpha_new(t)` sum to 1 (cross-fade) and run for 0.12 s; scale never above 1.08; for N cells with the same hit frame the starts are 0, 0.03, 0.06 ...; at the first frame after a hit both the old and the new key are drawn (checked through a draw log or a keys-at-time function like `ObstacleTheme.content_keys`); after 0.12 s plus the stagger only the new one; Skip and the watchdog snap every fade to the final picture; the final `sync` equals `BoardSnapshot.obstacle_grid`.
- Pictures: none (every stage picture already exists). Optional: a tiny `fx_hit_flash` is not needed (the white overlay stays).

### P4. Hero booster effects

- Change: add a `booster` step to `AnimationSteps` (the event already carries `data.name`, the cell and the cells). It plays with the pops, as one non-blocking effect, then the clear and fall follow with the existing timing. No screen shake (the GDD allows shake only in the win finale and Orb + Orb). Total added time at most 0.25 s, never over the 3 s cap.
  - Hoof Tap: a hoof drops on the cell (0.08 s), shockwave ring (0.15 s), the piece pops at contact.
  - Tail Slam: a tail swoops down on the 3x3 block (0.12 s), shockwave, debris (reuse `DebrisFx` and `fx_break_rock` / `fx_break_dust`), pieces pop from the centre outward 0.02 s apart.
  - Peach Toss: a peach flies along the chosen line (0.25 s, uses the same beam-delay times as a Rocket line), each cell pops as the peach passes.
  - Feather Fan: a feather wave sweeps the board diagonally in 0.3 s (`SHUFFLE` = 0.3), each piece swaps picture when the wave passes (a simple wave is enough).
- Meets: finding section 6, GDD "Smooth playback" (effects pooled), "Match clear 0.12 s".
- Tests: a `booster` step exists for each of the four boosters with the cell(s) of the event; its effect starts at 0 and the first pop is after the contact time; the plan length with the effect is at most the old length + 0.25 s and at most 3.0 s; no `shake` step is produced; events are identical with and without the new step (R3.check_events); Feather Fan has no clear but changes every shuffled picture within 0.3 s; effects are acquired from `FxPool` and released (leak probe stays at 0).
- Pictures: see the list.

## 5. Pictures needed from the art chat

Convention (from `FxArt` and `assets/fx/`): square transparent PNG, one **256x256** file named `fx_<name>.png` and one **128x128** copy `fx_<name>_128.png`, drawn white or neutral so the game can tint them (the Orb, Rocket and Crane pictures already work this way). Keys are the names in `FxArt.KINDS` (`&"hoof_stamp"` maps to `fx_hoof_stamp`).

| Key | Files | Used by | What it looks like |
|---|---|---|---|
| `orb_glow` | `fx_orb_glow.png` 256, `_128` | Jade Orb waiting / armed | Soft round halo, bright white-jade centre fading out, no hard edge; the game pulses and shakes it |
| `shockwave` | `fx_shockwave.png` 256, `_128` | Hoof Tap, Tail Slam (also optional for the Crane landing) | Thin bright ring with a soft inner glow, seen from above; grows in code |
| `hoof_stamp` | `fx_hoof_stamp.png` 256, `_128` | Hoof Tap | A hoof (the Ox hero's style) seen from above, pressing down, with a few dust lines; fills about one cell when drawn |
| `tail_slam` | `fx_tail_slam.png` 256, `_128` | Tail Slam | A big bushy tail mid-swing, drawn as one picture that is scaled to about 3x3 cells; motion blur crescent behind it |
| `peach_trail` | `fx_peach_trail.png` 256, `_128` | Peach Toss | A glowing peach with a short pink-gold streak behind it, pointing right (the game rotates it) |
| `feather_wave` | `fx_feather_wave.png` 256, `_128` | Feather Fan | A soft diagonal sweep of feather-like light streaks, wider than tall, fades at both ends |
| `feather` | `fx_feather.png` 256, `_128` | Feather Fan (few drifting particles) | One feather, slightly curved, neutral colour |

Not needed (already in `assets/`): `crane_fly_a/b/c`, `crane_fly_hit`, `fx_spark`, `fx_orb_ball`, `fx_orb_glitter`, `fx_break_*`, `fx_dust_puff`, `fx_rocket_flame`, `fx_firecracker_burst`, `fx_wing_swish`. No new obstacle pictures for the cross-fades.

## 6. What is unverified and what the owner decides

- Finding 13 (Crane "vanishes for a split second" in a blast): the picture log shows the Crane on screen all the time, with a same-frame swap of two different pictures at take-off. Needs a real-window frame strip (I will make one for the "before" and "after" of each fix).
- Findings 14 and 17 (1 s merge): not in the plan; needs an on-device frame log of one merge.
- Finding 15: cause of the exact second Crane not verified (the bot never pulls, so Crane bump was not exercised).
- The headless view run cannot see pixels, only picture state per frame.
- **Rules question (owner or rules-keeper):** a swapped Crane's cell is emptied in the logic at once, so a new special made in the same move can fall into that cell and be set off by the Crane's take-off (OQ-34 "covers its own cell"). It is why a new Orb "disappears" in clips 6 and 20. Presentation will make it visible; change it only if the owner wants.
- **Number conflict:** the findings note says no cell empty more than about 0.15 s; the GDD Fall and refill row says at most 0.25 s (the build was 0.18 to 0.40). I will meet 0.25 s first and aim for 0.15 s for ordinary moves. Please confirm.
- Other agents have modified `levels/`, `tests/` and `data/` in the working tree during this run; none of those edits are mine.

### Finding 15 tally (level 30, 6 batches of 40 bot runs, 34 Crane take-offs)

Rocket line reach (row or column Rocket, chain row 04): 21. The take-off of another Crane covering its own cell (a Crane that was hit just before, then its landing or take-off clears the same cell): 5. Player swap or tap: 5. Firecracker blast (chain row 04): 2. Rocket + Firecracker combo line: 1. Crane bump (row 225): 0 (the bot never pulls). So two Cranes in one Rocket's line, as in clip 15, is the common case; "the second one flew" is almost certainly a Rocket line (or a combo line) crossing it.

## 7. P1 (specials) built, 26 Dec 2026: status and before/after

Built against IR-218 to IR-221 (OQ-306 provisional defaults). Events from `MatchResolver` are identical (the tests use `R3.check_events`). Files: `src/presentation/animation_steps.gd`, `picture_timeline.gd`, `fx_pool.gd`, `scenes/greybox/greybox_board_view.gd`, `piece_tile.gd`. Probe: `tools/timing/p1_probe.gd` (`-- removals`, `-- board <crane_orb|rocket_orb|firecracker_rocket> [t]`).

| Case (tool case) | Before | After |
|---|---|---|
| Crane swapped, merge in the same move (`rocket_crane_in`, `orb_hit_crane`) | no Crane picture for 0.60 s (emptied at the swap end 0.12 s, take-off picture at 0.87 s) | 0 s gap: from 0.12 s the Crane stands as a lifted copy half a cell up (wings open), the flying picture replaces it in the take-off frame, landing pop 1.0 to 1.35 to 0 |
| Made special falling into the Crane's cell (`orb_hit_crane`) | Orb hidden under the Crane, then removed by `_remove_tile` at take-off | Orb is drawn on top (z 2 over the lifted copy z 1) the whole time, never removed by the take-off |
| Plain Orb tap (`orb_tap`), 9 targets | balls planned, none drawn; one 0.15 s white flash on all targets; flight 0.25 s, spread 0.20 s, first launch at 0 | 0.15 s pulse with glow, one ball per target (drawn), flight 0.22 s, spread 0.15 s, each target pops at its own landing, Orb dissolves after the last landing. First launch 0.15 s, last landing 0.15 + 0.15 + 0.22 = 0.52 s from the tap, 0.37 s from the first launch (limit 0.4 s) |
| Orb + Orb | Orbs popped at the start of the wave | both Orbs glow, wait lifted and dissolve when the last wave pop starts |
| Orb + special (rocket, firecracker, crane) | no glow, first motion at the swap end | swapped Orb glows from the first slide frame; 0.04 s arm (inside IR-170's 0.05 s); partner special stays until its own fire |

Pictures: `fx_orb_glow` is still missing. A code-drawn placeholder is used (two tinted jade circles that pulse, plus a small turn). Nothing was added to `assets/`.

Real-window frame strips (throwaway save): `screenshots/2026-12-26/p1_rocket_crane.png` (the Crane is on screen in every frame), `screenshots/2026-12-26/p1_orb_firecracker.png` (jade halo on the Orb from the slide on).

Level 17 hitch (about 140 ms, owner report): cause found, not a rules issue. The freed pangolin (`AllyFx.start`) loads `PANGOLIN_freed` and `PANGOLIN_BALL` with `load()` the first time one is freed, in the middle of the move. Fix: `FxPool.prepare()` now loads both pictures with the other effect pictures. Unverified on a device (the headless run cannot time a GPU upload).

Old tests that now conflict (not edited):
- `tests/presentation/test_orb_projectiles_ir139.gd` asserts a 0.25 s ball flight (IR-219 replaces it with 0.22 s).
- `tests/presentation/test_fall_start_ir188.gd` "Orb tap": a refill starts 0.1 s after its cell is gone (limit 1 frame). It cannot be met together with IR-219 (5): two targets in one column land 0.1 s apart, so the cells between them can only refill once the later one is gone. Before, a column's targets popped together. Needs a rules decision (IR-188 or IR-219).

## 8. P2 (fall and refill), P3 (obstacle cross-fades), P4 (hero boosters) built

Regenerate: `"$GODOT_BIN" --headless --path . -s res://tools/timing/p2_probe.gd -- <case>`; real-window strips: `tools/timing/scene_probe.gd -- <case> - shots` (PNGs in screenshots/2026-12-26/, not committed).

| Case | Before | After |
|---|---|---|
| Plain 3-match, fall start | 0.14 s after pop start (0.017 s after pop end) | at the pop start; empty time 0.00 s (plan), under 0.25 s on screen |
| Column Rocket, cells empty on screen | 0.32 to 0.42 s | under 0.30 s |
| Crane + Crane, cell (4,4) empty | 0.87 s | 0.217 s |
| Rocket + Firecracker, own cell empty | 0.35 s | 0.175 s |
| Orb tap, idle | 0.22 s | 0 |
| Cascade step added time | 0.43 s | 0.29 s |
| Tail Slam | no booster step, cells empty up to 0.30 s | announcement 0.30 s, contact 0.40 s, pops 0.02 s apart, plan end 0.82 s, longest empty 0.02 s |
| Hoof / Tail booster step | none | 0.65 s |
| Peach (9 cells, 0.35 s flight) | none | about 0.86 s |
| Fan | none | 0.83 s (sweep 0.3 s) |
| Obstacle hits (multi_hit) | serial 0.1 s hit steps, about 1.1 s | non-blocking, at each cell's contact |
| Obstacle picture change | hard swap | cross-fade 0.12 s, stagger 0.03 s, peak scale 1.08; Skip snaps it |

Notes: PlanTiming now snaps a step that cannot finish at its own start (not always at 3.0 s). Nested booster times are not scaled by compression (matters only above 3 s). Provisional (OQ-309 b, e): frame-4 fade, shockwave tint, Tail scale, debris.

## 9. Playtest B, Phase A: diagnosis of the video clips (27 Dec 2026, nothing fixed)

**Which phases are merged where.** P1 (specials, commit 5a549b8), IR-217 (6a5b1b8) and P2, P3, P4 (fall/refill at pop start, obstacle cross-fades, hero boosters, IR-218 to IR-230, commit adf528e) are ONLY on branch `rules/made-special-ir217` (pushed, not merged). `git merge-base --is-ancestor adf528e origin/main` says no; `origin/main` has none of them. So a video recorded from main shows the pre-P1 to P4 animation; this diagnosis was done on the branch `fix/animation-playtest-b`, which has all four, and the findings below still happen there.

**Tools (new, read-only for the game, throwaway saves).** `tools/timing/clip_probe.gd` (headless: bot moves with a fixed seed through the real `LevelSession`, plan from `AnimationSteps.build`, measures plan total, standstill, empty time from pop start, snapped steps, falls; `-- <level> <seed range> <max moves> <all|fuzz|focus> [move]`, level 0 = hand-built `orb_orb`). `tools/timing/clip_view.gd` (real 540x960 window: every frame reads live and dying pictures and obstacle pictures; `-- <level> <moves> <seed>`; the real board seed is random, so those runs are samples, not exact replays). Raw logs: `handoffs/evidence/animation-2026-12-26/playtest-b/` (`fuzz_level_N.txt` = 8 seeds x up to 60 moves for levels 2, 3, 6, 10, 15, 18, 20, 21, 25: 927 moves; `clip_view_level_N.txt` = 104 real-window moves; `hang_probe_level_N.txt` = 9 levels x 25 moves; `flicker_run_level3.txt`). Reproduce one line: the line starts with `L<level> seed <s> move <n>`; run `clip_probe.gd -- <level> <s>-<s> <n> focus <n>` for its full step timeline.

**The owner's clips cannot be replayed exactly** (the video board is not saved, the bot plays differently). Each row is reproduced by TYPE: same level, same moves-left slot, 8 seeds. "Plan" = seconds of the built plan; "empty" = longest time a cell had no live tile, counted from its pop start (acceptance 0.25 s); "hit time" = seconds of obstacle hit steps that block the plan.

| Clip | Level / left | Reproduced? | Numbers (8 seeds, same slot) | Cause |
|---|---|---|---|---|
| 2:17 cascades slow | 2 / 21 | yes, by type | plan 1.2 to 3.4 s (median about 2.4), hit time up to 1.1 s, empty up to 0.98 s, 1 of 8 snapped | C1, C2 |
| 3:19 peach + 4-row, fans flicker | 3 / 19 | partly: slow yes, flicker only as a number | non-win plans 1.1 to 3.2 s, empty up to 0.52 s, hit time up to 0.7 s; real window level 3 `flicker_run`: move 4.89 % return share (target 1 %; the steady slide on the same tool scores 2.12 %, so the baseline is noisy too) | C1, C4 (made special replaces its piece at once) |
| 3:59 large combination | 3 / 7 | slot unreachable (bot wins by move 8 of 26); by type: L3 seed 2 move 8, 19 Rocket fires | plan 5.93 s: the win finale (IR-109 allows 6 s) | none: the Orb part is fine, the finale is by design |
| 5:28 several blasts, empty board | 6 / 24 | yes | 3 of 8 plans at 2.9 s or more, up to 15 fall steps in one move, empty up to 0.58 s (non-win), 3 of 8 snapped. L6 seed 2 move 3: no obstacle hits at all, yet 11 fall steps: four passes of one piece each (`6,2>7,3`, `6,1>7,2`, `6,0>6,1`), 0.19 s each, one after the other, 2.89 s | C2 |
| 10:04 blue fan over the lander after Orb + Orb | 10 / 17 | NO: bot wins level 10 in 13 moves, never reaches the slot. Hand-built Orb + Orb with a bramble at (7,1) (`clip_probe -- 0 1 0 orb_orb`) | wave 0.16 to 1.14 s, first fall 1.24 s, then 8 one-pass falls one after the other to 2.82 s, 2 snapped steps. No dying/live overlap in the plan (overlap count 0). The picture overlap itself (fan over lander) is NOT reproduced | C2 (the overlap: unverified) |
| 13:50 flicker, hang at 13:53, abrupt tiles 13:54 | 15 / 19 | yes, by type | worst of 8: plan 3.00 s, 63 fall steps, 30 cells empty over 0.25 s, worst empty 2.43 s, 3 of 8 snapped (up to 53 snapped steps in a move). Real window L15 move 10: wall 3.03 s, 9 full-size tiles appear at 2.94 s | C1, C2, C3 |
| 16:40 and 16:52, hang, pangolin flicker | 18 / 24 | slow and abrupt yes; pangolin flicker no (its picture is not in a measured group) | real window L18 move 1: 7 obstacle clears, 7 falls in series, nothing moves on the board for 0.78 s, empty 1.82 s, tiles appear at 2.98 s (the snap). Plan-only: plan 1.2 s, empty up to 0.97 s | C1, C2, C3 |
| 19:08 jerky cascade and replacement | 20 / 10 | yes (2 seeds reach the slot) | plan up to 2.33 s, hit time 0.6 s, empty 0.68 s, strict standstill 0.50 s | C1, C2 |
| 19:33, 19:35, 19:38 wobble, jerky new tiles | 21 / 25 | partly | 2 of 8 plans 3.43 s, up to 24 fall steps, hit time 1.1 s, empty 0.70 s. A squash (landing wobble, 0.08 s) follows EVERY pass, so a staircase of 7 passes wobbles 7 times: likely the wobble, not checked on screen | C1, C2, C4 |
| 20:00 pillar falling (loved) | 21 / 18 | one seed reaches it: plan 1.95 s, no break | reference: keep this behaviour | none |
| 25:19, 25:35 hangs, then abrupt tiles | 25 / 25 and 22 | yes | 5 of 8 plans at 2.9 s or more (max 3.23 s) in each slot, 5 of 8 with snapped steps, up to 46 fall steps, empty up to 2.39 s and 0.86 s | C1, C2, C3 |

**Whole fuzz (927 bot moves, levels 2 to 25).** Empty over 0.25 s from pop start: 715 moves; over 0.5 s: 544; over 1.0 s: 151. Moves where an obstacle hit step blocks the plan: 723 (hit time 0.4 s or more: 404). Plan over 3.0 s: 156, of which 71 are win finales and 85 are not (max 3.57 s: the cap in IR-171 is not kept). Moves with snapped steps: 257 (245 not wins); 72 of them have 10 or more steps snapped (the move plays until 3 s, then the rest jumps). Standstill over 0.4 s counting every step: 7 moves; counting only moving pieces (strict, obstacle fades do not count): 139 moves over 0.4 s, 317 over 0.25 s. Dying picture sharing a cell with a moving tile is allowed since IR-223 and is not counted as a fault. Real window (104 moves, 9 levels): nothing moving for over 0.4 s in 23 moves, over 0.25 s in 46; hard appearance of a full-size tile inside the board in 39 moves (nearly all at 2.8 to 3.05 s into the move = the snap); obstacle picture hard swaps 4 (all at 3.03 s, e.g. CART_tied to CART_open: the snap; every other obstacle change cross-faded, 0 swaps); frames over 40 ms: 6 of 104 (worst 99 ms, cause not found). `hang_probe` (9 levels x 25 moves, real window): no HANG and no SLOW move; only the 0.3 s first frame at boot. So the "hangs" are plan structure, not a stuck game.

**Causes, ranked by clips explained.**

- **C1. Obstacle hits next to a match are serial, blocking steps (explains 8 clips).** IR-222 says hit and cleared effects start with the cause and block nothing. `_time_hits` (animation_steps.gd line 2358) only finds a cause when the obstacle's cell is in a clear step's cell list or is struck by a beam, blast or landing. A bramble (OB02) or moss hit by a NEIGHBOURING match is in no clear list, so `_cause_time` returns -1 and the step stays a plain blocking step: hit 0.1 s, cleared 0.1 s, one after the other, each ending before the next step starts. Proof (L15 seed 3 move 8): clear at 0.12 s; hits at 0.24, 0.34, 0.44, 0.54 s; first fall at 0.74 s; cells empty 0.63 s. L2 seed 3 move 5: 5 brambles, 1.0 s of hit steps, plan 2.65 s, last fall lands at 1.27 s, the board then stands still to 2.65 s. 723 of 927 moves have such steps.
- **C2. Gravity passes are serial steps, one per pass (explains 8 clips).** Where an obstacle forces pieces to slide sideways, the resolver emits one `fall` event per pass; each becomes a step of 0.19 to 0.25 s that waits for the one before, each followed by a squash. A staircase of 1-piece passes (L6 seed 2 move 3: passes of 1 piece at 1.01, 1.20, 1.39 s) or 4 to 60 passes (L15 seed 4 move 10: 63) turns a one-second fall into 2 to 3 s. Pieces in other columns wait too. The empty time for such cells is 0.5 to 3 s. IR-189 (next step when the fall has landed) is read per pass; IR-224 only frees the FIRST fall.
- **C3. The 3 s cap snaps the end of the move (explains 5 clips).** `PlanTiming.compress` squeezes to the step floors, then turns what still ends after 3.0 s into instant snaps. With C1 and C2 filling the budget, 245 of 856 non-win moves snap steps (mostly `fall`/`spawn`), so the owner sees a still board (0.7 to 1.8 s), then 7 to 10 percent of the screen changes in one frame: new tiles appear full size at 2.8 to 3.05 s (clip_view: 39 of 104 moves). This is the owner's 13:50/13:53/13:54 sequence: it is built into the rule (IR-171), not a bug in the code. 85 non-win plans still run over 3.0 s because floors keep them long.
- **C4. A made special replaces its piece at once (explains 3 clips).** `_play_special` calls `_remove_tile(cell)` then adds the special at 0.4 scale (grow) or 0.3 scale (pop-in); the gliding pieces end at full size and vanish when they arrive (clip_view: 5 full-size pictures vanish in one frame at the special's cell, 392 such vanishes in 104 moves). 79 non-win moves have a made special with no grow at all (`_grow_with_clear` returns when the clear has delays, a `with`, no scale_keys, or skip_pop: cascade and effect clears), so it pops in from 0.3.
- **C5. Not a fault:** win finales run to 6 s by IR-109 (71 moves).

**Not reproduced / unverified.** Pixel flicker of fans and the pangolin (no per-picture reading of the ally; the only number is flicker_run 4.89 % on level 3, against a 2.12 % steady baseline); the blue fan over the lander at 10:04; the 1.8 s still frame at 13:50 (the real-window standstill for pieces was 0.6 to 0.87 s; obstacles fade meanwhile; 1.8 s needs a board I could not get: I saw empty up to 2.9 s and plans of 3 s, same family); exact boards of every clip; frame spikes (6 of 104 over 40 ms, worst 99 ms); anything on a device. The "empty" number is strict (a live tile within 0.75 cell): a plain 3-high vertical match fills its lowest cell at about 0.25 s by arithmetic (fall 0.25 s plus 0.025 s per cell), so the 0.25 s limit is met only when the test counts a tile overlapping the cell, as IR-180 does; read "over 0.5 s" (544 moves) as the clear failure.

**What the rules-keeper would need to change for the fixes (text only; no rule is changed here).**

1. IR-222: say that a hit or cleared effect whose cell holds no popping piece (neighbour hit by a match, moss, bramble, dew) starts at the pop start of the clear that caused it and blocks nothing; add a test with a bramble beside a 3-match (no blocking hit step, first fall within 1 frame of the pop).
2. IR-189 / IR-131 / IR-224: define a "fall stage" as ALL passes of one resolve stage and require them to play as one flow: a pass-k+1 piece starts when its target cell is vacated by pass k (at most 1 frame), the stage lasts at most 0.4 s (IR-171 link cap) and a squash plays once per landing, not per pass. Today every pass waits for the one before.
3. IR-171: an owner decision. Today a plan over 3.0 s snaps. Options: (a) keep the cap but forbid snapping any `fall`/`spawn`/`clear` (squeeze below floors instead, or let a non-finale move run over); (b) cap stays and C1 and C2 are fixed so the snap is rare (no non-win plan over 2.5 s on levels 2 to 25). Needs the owner.
4. IR-187 / IR-140: "no pop-in" for EVERY made special (cascade and effect clears too), and the gliding pieces fade into it instead of vanishing at full size.
5. IR-180 / IR-222 to 230: write down how "empty" is measured (tile overlapping the cell, or a tile centre within a distance), because 0.25 s is at the edge for a plain 3-high fall.
