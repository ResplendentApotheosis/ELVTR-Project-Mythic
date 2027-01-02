# API contract h (1 Jan 2027): IR-380 to IR-390, combined build (branch final/combined)

Every test below is written to FAIL until the API exists. Names are what the tests call; if the engineer prefers other names, change the tests' one call site (each is a single `_rw` / `_rt` / `_api` helper or a `load(...).call(...)`), not the rule.

## H1 (IR-380, IR-382) Held pictures gone
- No `HELD_DIM`, `GHOST_ALPHA`, `LANTERN_ALPHA_FLOOR`, `LANTERN_ALPHA_FROM`, `_held_layer`, `_held_dead`, `_held_tiles` anywhere in `src/` or `scenes/` (test greps `\b...\b`).
- `PictureTimeline.held_pictures_at` may stay but returns only `kind == "floor"` entries with `alpha` 1.0 (or is removed: `PB.held_at` then returns `[]`).
- The built scene: a node `Held` under the board view (if it still exists) has no visible child with alpha below 1.0, modulate other than white, or a piece `look` (no held copy, no dead-cell tint).
- Lantern: `PictureTimeline.lantern_floats_at` rows keep `alpha` 1.0 for the whole float (AnimationSteps `LANTERN_FLOAT` dict `alpha_to` becomes 1.0) and are gone within 2 frames after the float's end.

## H2 (IR-382) `RuleWaits` (new file `src/presentation/rule_waits.gd`, `class_name RuleWaits`)
- `static func list(steps: Array, before: Dictionary) -> Array[Dictionary]`: one row per rule wait of the plan: `{class: String, group: "a", cell: Vector2i, from: float (s, when the cell starts showing the floor), bare: float (s), step: String (holding step id, e.g. "crane_flight#3", never empty), rule: String (e.g. "IR-353")}`. Classes: `lantern`, `crane_clears_first`, `slide_only`, `setoff_step`, `crane_flight`, `special_fire`, `other_visible`, `floor`.
- `static func report_lines(rows: Array) -> PackedStringArray`: one line per row containing `rule wait`, the class, the cell as `(c,r)`, the seconds, the holding step and `group a`; then three end counts whose text contains `rule waits (information)`, `group b hangs (failures)`, `non-rule bare cells (failures)`.
- `tools/timing/hang_log.gd` prints those rows and the three counts (the test greps the tool for `rule wait`, `RuleWaits`, `rule waits (information)`).

## H3 (IR-382) `PictureTimeline.floor_cells_at(steps: Array, t: float, before: Dictionary) -> Array[Vector2i]`
- The cells that show the plain floor tile at plan time `t` (a rule-wait cell after its clear effect; a never-filled cell). The floor has the unchanged floor colour (no darker modulate).

## H4 (IR-384) `FinalePlan.build(n)` new keys
- `counter_ticks: Array[Dictionary]` of `{t: float, value: int}`: N+1 entries (values N, N-1, ... 0, in order) for N of 20 or fewer, at equal spacing of at least 2 frames, the last at or before `fire_starts[0]` and within 1.0 s. For N over 30 the values may skip but the last is 0 and `t` is by take-off.
- `pop_up_at: float`: seconds from the first appearance to the pop-up's first frame; at most 2.5, at least `end`, at most `end + 0.1`.
- `end` at most 2.5 for every N (no pace factor); `appear_starts` span at most 0.15 s; `fire_starts` span at most one frame; `coins` 20 + 5 N unchanged.
- The built scene (levels 2 and 3 with 5 and 11 leftover moves): the Moves label (`GreyboxHud._moves_value`) shows every value in order; `scene._current_page() == "win"` at most 2.5 s (plus 0.1 s of frame slack) after the first finale appearance step starts.
- Superseded old tests were marked `pending` with the IR named (IR-109, IR-241, IR-242 tests listed in the report).

## H5 (IR-385, IR-386, IR-387) Report files the engineer writes under `reports/timing/`
- `fall_join_speed_level1.txt`: text containing `before`, `after`, `Level 1`, `min ... ratio`, `upward`, and at least 20 numeric data rows (frame, y, speed). The PNG graph goes to `screenshots/` (never committed).
- `crane_flight_speed.txt`: sections named `tapped`, `carry`, `Crane + Crane`, `Orb + Crane`, `wait` (the Crane that waits for an earlier fall: say on the slot or stretched), `min ... ratio`, at least 40 numeric rows (frame, speed, speed / mean).
- `crane_firecracker_case.txt`: `level N`, `seed N`, `move N`, `landing cell ...`, `blast count: 1`, `cleared cells: N`, and a `screenshots/...` path.

## H6 (IR-387) `PictureTimeline.blast_pictures_at(steps: Array, t: float, before: Dictionary) -> Array[Dictionary]`
- Rows `{cell: Vector2i (centre), cells: Array[Vector2i] (the 3x3 it covers)}` for every blast picture drawn at plan time `t`: one row at the landing cell for at least 0.20 s from the blast's start, none 0.5 s later. Crane + Firecracker (board in `test_crane_firecracker_ir387.gd`): exactly one blast event, one `blast` fire step, both at the landing cell.

## H7 (IR-388) Landing view
- `GreyboxHomeView.landing_ground_line() -> float` (global px y of the ground line) and `landing_path_band() -> Rect2` (global px). Every hero's lowest opaque pixel within 2 px of the line; the line inside the band, at 412x915 and 538x802.
- PNGs `screenshots/landing_ground_412x915.png` and `screenshots/landing_ground_538x802.png` with the line drawn (never committed).

## H8 (IR-389) `RefusedTaps` (new file `src/presentation/refused_taps.gd`, `class_name RefusedTaps`)
- `const PATH := "user://refused_taps.txt"`; `static func reset()`; `static func count() -> int`; `static func lines() -> PackedStringArray`.
- `static func format_line(time_s: float, level: int, move: int, cell: Vector2i, step: String, reason: String) -> String` returns `time_s=<s> level=<id> move=<n> cell=<c,r> step=<id> reason=<closed|moving_tile>` (regex `^time_s=\d+(\.\d+)? level=\d+ move=\d+ cell=\d+,\d+ step=\S+ reason=(closed|moving_tile)$`).
- `static func report_lines() -> PackedStringArray`: contains `refused taps: <n>` (n = lines of the file) and the 10 most frequent holding steps. `tools/timing/hang_log.gd` prints it (test greps `RefusedTaps` and `refused taps:`).
- `GreyboxScene._unhandled_input`: when a left-button press/release on the board is refused because input is closed (`_can_play()` false, plan playing), append one line (`reason=closed`, `step` = the plan step that holds input closed at that moment, never empty); a tap on a piece that is still moving while early input is open: `reason=moving_tile`. A refused tap changes no board, moves, goals or coins; the file is never the save.
- `AnimationSteps.INPUT_EARLY_ENABLED` true by default (already so on this branch).

## H9 (IR-390) `BuildSettings` (new file `src/presentation/build_settings.gd`, `class_name BuildSettings`)
- `static func report_lines() -> PackedStringArray` containing (case-insensitive) `pace` with `1.0`, `early input` with `true`, `wobble`, `landing squash`, `hero scale`, `landing factor`. `tools/timing/hang_log.gd` prints them first.

## Questions (for rules-keeper)
- A1 (IR-390 test 1): "a fall of 1 cell takes 0.30 s (within 3 percent)" but the combined build's `FALL_BASE` is 0.25 x 1.0 = 0.25 s (IR-130 says 0.25 to 0.35 s for 1 to 3 cells). Which number is the rule? The test reads 0.30 s.
- A2 (IR-385 (3)): how does a test tell "a real landing that waits for a rule" from a join without the logic board? The test uses the piece's lowest point (final cell) as the landing; a stop above it counts as a join.
- A3 (IR-384 (2)/(5)): "counts in step with the firings" is read as in step with the appearances (IR-384 says so); the Moves counter tick times are an API ask (`counter_ticks`), the scene test checks values and order only.
- A4 (IR-382 test 4): a never-filled cell is listed with class `floor`; the test accepts `floor` in the class list.

## H10 (IR-391, IR-388 amended) Stillness and the landing ground line
- IR-391 tests use existing APIs only: `AnimationSteps.build/retime_finale/start_times/input_open_time`, `PictureTimeline.moving_at/lantern_floats_at`. Nothing new. A Rocket-beam fire step (`name == "rocket_fire"` with `beam`) followed later by a Crane fire step (`name` starts `crane_`) is what the tests call "beam then Crane"; if a regression seed gives a different board, the test sweeps seeds 1-8 of that level and prints the case used.
- The stillness limit is 0.25 s (`mid` gaps and `tail` after the last motion until `input_open_time`). Fading clear effects and all STRICT step kinds count as moving; rule-wait cells are NOT exempt.
- IR-388 tests (tests/screens/test_landing_heroes_ir376.gd) no longer use `landing_ground_line()` / `landing_path_band()` (H7 is no longer needed by the tests): each hero's lowest opaque pixel is 0.57 x view height +-2 percent of the height, and the four share one line within 2 px.

## H11 (IR-392, 1 Jan 2027) Landing page, Kancil two Binturong-feet closer
- NEW on the landing view (GreyboxHomeView): `func binturong_foot_px() -> float`, the engineer's stated F in PHONE px (virtual px x view width / phone width, as in tests/screens/main_pages_base.gd) at the current view size: the width of the unbroken opaque run holding Binturong's lowest opaque pixel, read 3 px above his lowest opaque row, at drawn scale 0.819 (OQ-412 (d)). The test measures F from the picture and it must match within 2 px. The engineer also writes the number in the report and in a comment. Tests in tests/screens/test_landing_gap_ir392.gd.
- D_old = 0.012 x view width (the IR-378 CHEEK_GAP, written as a literal in the test). The new head-band distance must be <= D_old - 2F and within 2 px of it. Kancil's opaque pixels may cover Binturong's fan (blue pixels grown by 3 px), at most 2F deep, 0 px of his face; 0 px of non-fan Binturong outside the head band (assumed IR-378 old count 0).
- Widths tested: 412x915, 538x802 and 540x960 (view 1080x1920).

### H11 AMENDED 2 Jan 2027 (IR-392: Kancil 0.5F and Binturong 0.5F toward each other, total F)
- The older H11 lines "2F", "fan depth at most 2F" and "Kancil moves alone" are REPLACED: D_new = D_old - F within 2 px; fan cover allowed, no limit; other fur printed only; face 0 px (hard).
- NEW reading hook (besides `binturong_foot_px()`): `GreyboxHomeView.landing_original_centre_x(key: String) -> float`: the global (virtual px) x of the centre of the hero's OPAQUE rect in the ORIGINAL IR-378 layout, i.e. what the code gives with both IR-392 shifts at 0 (same recentring, same view size). `key` is red_panda, kancil, binturong or peafowl. The tests compare: Kancil's centre = original + 0.5F toward Binturong, Binturong's = original - 0.5F, Red Panda's and Peafowl's = original, each within 2 phone px.
