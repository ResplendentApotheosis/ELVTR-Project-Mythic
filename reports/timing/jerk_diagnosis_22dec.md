# Why movement looks jerky: diagnosis, 22 Dec 2026

Measured with `tools/timing/jerk_probe.gd` (new; nothing in `src/` or `scenes/` was changed). Real window 540 x 960, throwaway save, level 10 board, NVIDIA RTX 5070 laptop (a fast machine: phones will be several times slower).
Run it: `"$GODOT_BIN" --headless --path . -s res://tools/timing/jerk_probe.gd -- plans` (step lists and dead time) and `"$GODOT_BIN" --path . --resolution 540x960 -s res://tools/timing/jerk_probe.gd -- frames` (per-frame times; add `--disable-vsync` for uncapped).

## Bottom line

1. On this PC the frame rate is not the main problem. Normal frames are a steady 16.7 ms (60 Hz vsync); uncapped they average 0.7 ms. Only a handful of frames go over 20 ms (table below).
2. The "hanging" feeling has a real bug behind it: in Orb + Firecracker the blast pictures play up to 1.2 s LATE (after the move is over). See A.
3. The "shaking" feeling has four real causes: overlapping thud tweens on the same pieces, spark spin that flips direction every pixel, a 3 to 4 px board shake on every blast and landing, and 256 px pictures drawn at about 53 px with no mipmaps (shimmer while moving). See B, C, D, E.
4. Two stalls are real and will be worse on phones: about 50 to 60 ms in the first frame of an Orb + special swap, and 30 ms in the last frame of Orb + Orb. See F, G.

## (1) Project settings (project.godot)

| Setting | Value | Effect |
|---|---|---|
| low_processor_mode | not set (off) | fine |
| vsync | not set = default ON (60 Hz lock) | frame times quantised to 16.7 ms; any slow frame costs 2 or 3 whole frames |
| physics_ticks_per_second | not set = 60 | unused: nothing moves in physics |
| max_fps | not set (no cap) | fine |
| stretch | canvas_items, expand, viewport 1080 x 1920, window override 540 x 960 (project.godot:18-26) | the board is drawn at half scale |
| delta | all motion is Tween (frame-time based) or `_process(delta)` (fire_fx.gd:188, debris_fx.gd:24, greybox_board_view.gd:54); no fixed steps | fine; but a long frame makes the first tween step jump (see F) |
| Mipmaps | `generate=false` on piece and special pictures (e.g. assets/board/piece_b.png.import:26) | 256 px pictures drawn at 53 px (4.8 times smaller) with plain bilinear: shimmer when moving (E) |

## (2) Per-frame numbers (warm pass; vsync on; full table in the probe output)

| Move | Frames | Max frame | Over 20 ms | Over 33 ms | What was in the worst frame |
|---|---|---|---|---|---|
| Plain swap | 57 | 16.8 | 0 | 0 | nothing |
| Cascade | 81 | 16.9 | 0 | 0 | nothing |
| Rocket tap | 168 | 16.9 | 0 | 0 | uncapped run: one 27 ms frame, probably the end-of-move sync (not confirmed) |
| Firecracker tap | 48 | 16.8 | 0 | 0 | nothing |
| Crane tap | 81 | 17.0 | 0 | 0 | nothing (fire/crane_takeoff costs 1.5 to 2 ms to start) |
| Orb + Rocket | 580 | 48.1 | 1 | 1 | first frame: `_do()` 44 ms |
| Orb + Firecracker | 611 | 53.6 | 1 | 1 | first frame: `_do()` 49 ms |
| Orb + Crane | 649 | 63.3 | 1 | 1 | first frame: `_do()` 52 ms |
| Orb + Orb | 273 | 30.6 | 1 | 0 | LAST frame: the final `sync` step, 30 ms |
| Crane + Crane | 93 | 16.9 | 0 | 0 | nothing |

Cold pass (first time anything is used): plain swap had one 33 ms frame (first "special" picture upload), Rocket 37 ms in its first frame, Orb + Orb 35 ms at the end. Nodes: +10 for a Rocket, up to +100 for Orb + special (balls, rings, flames), all freed after. Draw calls 115 to 190; texture memory flat (58 to 60 MB). No leak.

Where the first-frame stall goes (BREAKDOWN lines, Orb combos, 270 to 320 events, 330 to 410 steps): resolving the move `session.swap` 27 to 31 ms, `AnimationSteps.build` 9 to 10 ms, retime and skip checks 2.5 to 3 ms, starting the first steps (`scene._play`, mostly convert balls and crane take-offs) 12 to 16 ms. HUD `_refresh` 0.4 ms. Total 50 to 60 ms in one frame.

Not a cause (checked): texture loading in FxArt (cached, 0.65 microseconds per call, fx_art.gd:54-63); ObstacleTheme and CharacterArt (cached in `_loaded`); nodes created per step are small (play_step over 1.5 ms only for crane take-off, 1.5 to 2.3 ms each); whole-board `queue_redraw` happens only on hit and obstacle steps (greybox_board_view.gd:239-249), not every frame, except while a cocoon holds a fragment (line 74-77).

## (3) Dead time and tweens that fight

Plan gaps over 0.05 s where nothing moves (jerk_probe plans; board at 9 x 9, pop-in counted as motion):

| Move | Gaps | Sum |
|---|---|---|
| Plain, cascade, Rocket, Firecracker | none | 0 |
| Crane tap | 0.00 to 0.30 s: only the yellow target box blinks (animation_steps.gd:31 CRANE_TARGET = 0.3) | 0.30 s |
| Crane + Crane | 0.24 to 0.44 s: only target boxes (COMBO_TARGET 0.2) | 0.20 s |
| Orb + Rocket, Crane, Orb | none | 0 |
| Orb + Firecracker | none in the plan, BUT see A: the pictures run up to 1.2 s late | up to 1.2 s |

Positions: nothing is rounded to whole pixels (no snap setting, no `round` on positions), so no integer snapping.

### A. Blast timing bug: Orb + Firecracker (the biggest "hang")
`blast_at` in the plan is an ABSOLUTE time in seconds (animation_steps.gd:814 and :936 `f + SWELL`; the test says "absolute seconds"). The board view treats it as a wait RELATIVE to the step start: greybox_board_view.gd:363 `wait = step.blast_at`, :365-366 `tween_interval(wait)`, :369-370 duration `d - wait` (becomes 0.1 s). Result in the Orb + Firecracker plan (22 blasts):
- blast 1: planned 1.015 s, drawn at 1.93 s
- blast 11: planned 1.52 s, drawn at 2.94 s
- blast 22: planned 2.08 s, drawn at 4.06 s, while the move ended at 2.82 s (the player can already swap).
Meanwhile the pieces were cleared and refilled on time, the swollen Firecracker stays glowing on screen until its callback frees it (line 368), and the flash, burst and 3 px shake (lines 369-371) arrive when the board already looks finished. Debris sparks use the correct relative `offset`, so sparks and bursts also disagree. Fix: wait `step.swell` (relative) instead of `step.blast_at`, or have the plan also store `blast_in`. Presentation only; no rule changes (IR-140 says swell 0.10 then blast).

### B. Overlapping position tweens on the same pieces (shake)
- `_thud` (greybox_board_view.gd:917-925) tweens each neighbour's `position` out and back (elastic) and does not use `_track_move` and kills nothing. Orb + Crane has 22 thuds 0.038 s apart (animation_steps.gd:680, `at` = each landing), each lasting 0.18 s, so a tile next to several landings gets up to 4 or 5 tweens writing `position` at once, each starting from the already-displaced position. Cascade `_drop` (line 644-645) only kills `move_tween`, not these, so a falling tile is also pulled by the leftover thud tween.
- `_slide` (613-617) and `pull_end` snap-back (1036-1038) create new position tweens without killing the old one (pull snap-back 0.2 s vs. an immediate swap).
- `_hop_tile` (861-869), `_react_crane` (885-889), `_knock_crane` (906-908) all tween `position` / `scale` on the same special without killing each other.
- `_swell_ghost` (829) and `_hop_tile` both write `scale` of a waiting Firecracker.

### C. Spark spin flips every pixel (twitch)
debris_fx.gd:42: `spin = t * (6.0 if int(pos.x) % 2 == 0 else -6.0)`. `pos.x` changes every frame, so the sign flips frame to frame; at t = 0.3 s the spark jumps about 100 degrees back and forth. Every Firecracker blast and every broken obstacle. Fix: pick the sign once per particle (for example from its index or a seed field).

### D. Board shake (greybox_board_view.gd:933-945)
`_shake` moves the whole board by 3 to 4 design px (about 1.5 to 2 real px) on: each Firecracker blast (:371 and :379, 3 or 4 px), each Crane thud (:929). In Orb + Firecracker that is up to 22 shakes in 2 s, sharing one home, so the board trembles continuously. The finale and Orb + Orb currently have no shake at all.

### E. Shimmer from big pictures drawn small (no mipmaps)
Piece, special and Crane pictures are 256 px; the cell is 112 design px = 56 real px at 540 wide. With bilinear and no mipmaps a 4.8 times reduction samples only 4 of ~23 source pixels, so edges crawl as a piece moves by fractions of a pixel. Not measured on screen; it follows from the sizes (assets/board/*.png 256 x 256) and import settings. Remedy options: import with mipmaps and set the canvas default filter to "Linear mipmap", or ship 128 px pieces.

### H. Crane wing pictures are reloaded from disk about 32 times a second
PieceArt.fly_texture (piece_art.gd:251-267) calls `ResourceLoader.exists` and `load` on every call; fire_fx.gd:179 calls it from `_place_flyer`, which runs twice per frame (:36 from the progress setter, :191 from `_process`). The frame changes every 31 ms (a, b, c, b). The Crane only holds the current picture, so the previous one is freed and loaded again next time (checked: `has_cached` is false after the picture is dropped). In a real window one call costs 0.87 ms (65 microseconds of that is `ResourceLoader.exists`), against 1.3 microseconds for the closed Crane picture that something else holds. About 28 ms of main-thread time per second per flying Crane, plus a GPU upload each time; on a phone this is visible. Fix: keep the three pictures in a `static var` cache (like FxArt does) and skip `set_override` when the frame has not changed.

### F. First frame of every Orb + special swap (50 to 60 ms)
See the BREAKDOWN above. The swap tween starts in the same frame as that work, so its first update gets a delta of about 50 ms and the piece jumps about half of its 0.12 s slide. The wait loop in animation_queue.gd:96-99 is fine. Cheap relief: let the first `play_step` run one frame later (await one `process_frame` at the top of `AnimationQueue.play_steps`), so tweens start with a normal delta. The resolve (27 to 31 ms here, 9 to 11 ms headless) is logic, so it stays; part of the in-window cost may be debug tracing (`board.debug_trace = session.debug_enabled`, greybox.gd:388).

### G. Last frame of Orb + Orb (30 ms) and cold first use
The final `sync` step (greybox_board_view.gd:261-263 then `sync_to_board` :156-180) rebuilds or restyles about 70 tiles in one frame. Any spare time could instead be spent by creating those tiles earlier (the spawn step already created them). Cold first use of a picture (first special, first Rocket flame) adds a one-off 17 to 33 ms; FxArt and PieceArt could be warmed once at level start.

## (4) Skip, pop-in and landing squash on the same node

- Landing squash: `_drop` (643-661) kills the tile's `move_tween` first, so squash versus the fall does not fight.
- `_pop_tile` (721-738): kills `move_tween` only when the piece is within 0.15 cell of its cell; otherwise a landing `_land_piece` tween (sets `scale` and `position` every frame, 664-669) and the pop tween both write `scale` for a moment, and the landing tween's last callback (658-661) sets `scale = ONE; position = target` in the middle of the pop. This is the cascade case "piece lands, is matched at once".
- Spawn: `grow_tween` (691-696, scale) is not tracked; it ends before the fall (0.15 vs 0.25 s), so no overlap in normal use; a pop within 0.15 s of the spawn would overlap.
- `skip()` (animation_queue.gd:37-40, 73-82): stops the plan and plays only the final `sync` (`sync_to_board` sets position, scale, modulate and clears `move_tween` but does not kill running tweens): from reading the code (not measured), tweens still running keep writing `position`, `scale` and `modulate` after the sync, so the board can settle twice after Skip, and the delayed blast callbacks from A still fire after a skip.
- Convert pop-in (773-790): the pop-in `tween_method` writes `scale`; `_glow` then loops `modulate`; different properties, no fight. `_swell_ghost`/`_hop_tile` can overlap it on `scale`.
- FireFx crane: `_place_flyer` called twice per frame sets the same values (no fight, only waste); `land()` (127-140) sets scale then pop tween; `_landed` guards it.

## Proposed fixes, ranked by effect

| # | Fix | Where | Changes a rule? |
|---|---|---|---|
| 1 | Blast wait uses the relative swell, not the absolute `blast_at` (A) | greybox_board_view.gd:363-371 | No |
| 2 | Spark spin sign fixed per particle (C) | debris_fx.gd:42 | No |
| 3 | Thud: use `_track_move` and kill old tweens, or apply the push as an offset that adds up instead of absolute tweens (B) | greybox_board_view.gd:917-925, also 613-617, 861-908 | No |
| 4 | Cache the three flying wing pictures; set override only when the frame changes (H) | piece_art.gd:251-267, fire_fx.gd:169-191 | No |
| 5 | Mipmaps or smaller piece pictures (E) | import settings or art | No (art/settings) |
| 6 | Start the first plan step one frame later (F) | animation_queue.gd:53-60 | No |
| 7 | Kill running tweens on `sync`/Skip, cancel pending blast callbacks (A, 4) | greybox_board_view.gd:156-180 | No |
| 8 | Spread the final sync (G); warm pictures at level start | greybox_board_view.gd:156-180, fx_art.gd | No |
| 9 | Smaller shake and Crane target blink only 0.3 s (dead 0.3 s on a Crane tap) | animation_steps.gd:31, :681 | Yes: IR-152 numbers, IR-151 target preview |

Items 1 to 8 need no rule change. Test impact: 1 to 8 none expected (tests check plans, not tweens); 9 and the 5b items below change values the IR-147 and IR-152 tests assert.

## Round 5b questions: where it lives now and how big the change is

| Ask | Where now | Still-board / size of change |
|---|---|---|
| (1) squash and overshoot only when a piece comes to rest; one overshoot, 4 % | Squash 1.12 x 0.88 and 6 % dip: juice_curves.gd:9-12, `land_offset` 74-85; the LAND table animation_steps.gd:66 (overshoot 0.06); attached to EVERY fall (:1053) and spawn (:1084) piece; applied in greybox_board_view.gd:643-661 with a dust puff per landing (:654-656). The plan only skips pieces that leave their cell inside the same fall (`_landed_cells` :1112). | 4 %: two constants (juice_curves.gd:12, animation_steps.gd:66). "Rest only": medium, plan must mark each piece's final landing (it already walks all events) and the view must pass `land` only to those: about 30 lines. Test changes in the IR-147 tests. |
| (2) Crane bump: single back overshoot 0.18 s, neighbours 3 px | animation_steps.gd:680 (`push_px` 6, `ease` "elastic", `duration` THUD 0.18 at :63); view 911-929; curve names mapped in `tween_curve` (:1508); JuiceCurves.THUD_PX 6 (juice_curves.gd:18) | 3 constants: tiny. Tests for IR-152 change. |
| (3) no 3 px shake from the thud; shake only for finale and Orb + Orb, one at a time | `_shake` callers: thud greybox_board_view.gd:929, Firecracker blast :371 and :379 (blast also shakes, 3 to 4 px); plan side `shake_px` 3 (animation_steps.gd:681) and `shake_at` (:687). Finale and Orb + Orb currently have NO shake. | Removing: 3 lines. Adding shake to finale and Orb + Orb: new behaviour, about 10 lines plus a rule line (the spec has no shake for them). Note Firecracker blasts also shake today; the ask names only the thud, so confirm whether blasts keep theirs. |
| (4) 0.02 s stagger stays, no squash on a piece that is not landing | STAGGER 0.02 (animation_steps.gd:21) and `column_delays` (:1057-1064); squash is applied inside `_drop` to all moved pieces | Same change as (1). |
| (5) nothing moves on a still board; idle special pulse at most 3 % | Today a still board is motionless except: fragment glow pulse (greybox_board_view.gd:66-77, obstacle_theme.gd:154 and :330-336; glow radius +/-7 %, alpha 0.14 to 0.24; redraws the fragment tile every frame and the whole board layer while a cocoon holds a fragment); hint hand after 5 s idle (tutorial_hand.gd:143-155, intended); booster button glow pulse alpha 0.55 +/- 0.45 at 5 rad/s only for boosters flagged `pulse` (greybox_hud.gd:427-433, tutorial). No special idle pulse exists, no shimmer shader (only hue_shift.gdshader on story ribbons, static), tension view only while the finger is down, `face_rocket` only changes on a real move. Shimmer on a still board: none (static pictures). | Nothing to cap for specials (there is none). If wanted, a 3 % pulse is new work (about 10 lines). Fragment glow can be calmed by a constant. |

## Needs a decision

- Should Firecracker blasts keep their small shake? (5b item 3 only names the Crane thud.)
- Shake for the finale and Orb + Orb is new: needs a spec line from the rules keeper.
- The tests may assert the old numbers (6 %, 6 px, elastic, 3 px shake): test-engineer will need to update them if 5b goes ahead; I did not touch `tests/`.
