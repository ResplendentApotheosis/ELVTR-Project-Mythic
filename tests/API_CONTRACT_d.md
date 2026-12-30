# API contract, part D: no cell is ever drawn bare (IR-367, with IR-363, IR-364, IR-365, IR-366, IR-338, IR-349), 30 Dec 2026. Written by test-engineer; tests first, most FAIL today.
Run each file alone with `-gselect=<file name without .gd>`. Names marked NEW are proposals; the engineer may rename only by telling test-engineer.

## D1. PictureTimeline: held pictures (the engineer adds these; nothing else is needed from `src/` for the gate)
- NEW `PictureTimeline.held_pictures_at(steps: Array, t: float, before: Dictionary = {}) -> Array[Dictionary]`. One entry per HELD picture drawn at plan time `t`: `{"cell": Vector2i, "class": String, "alpha": float, "kind": String}`, optional `"pos": Vector2` (cell units; default = the cell) and `"scale": float` (default 1.0).
  - `kind` is one of `lantern | obstacle | fading | special_slot | crane_slot | floor` (the `held` column of the report; `none` is the report's word for an empty list). `class` is one of `lantern | crane_clears_first | slide_only | setoff_step | crane_flight | special_fire | other_visible` (IR-363 (3); `hang` is never held).
  - `alpha` is never below 0.50 while the picture is held (OQ-391 (a)); the held lantern's alpha stays at or above 0.50 until a piece is drawn in the cell. Two entries never share a cell (IR-367 (3b)).
  - Hand-over (IR-367 (3)): an entry is removed in the first frame another counted picture (live or the next held one) covers more than 25 percent of the same cell; no frame in which neither is drawn.
  - The list is a SEPARATE read from the same timeline: it must NOT be added to `all_pictures_at` or `pictures_at` (held pictures are on the fade layer, are not pieces, and IR-179, IR-224 T4 and the live reading `live_bare` stay as they are).
  - Held kinds, by rule: fading piece (IR-367 (2a)); obstacle last picture until the event that breaks it, then its break picture (2b); lantern lit/floating (2c); special or Crane on its slot until its own fire/take-off frame, then as fading (2d); `floor` for a dead cell (IR-367 (7)).
  - Pure logic: it reads the plan only; it adds no event, no random draw and changes no plan (IR-365 test is `test_invariant_ir365.gd`).
- NEW `PictureTimeline.blast_refill_start(steps: Array) -> float`: the first frame (s) in which a filling piece starts to move after the Orb + Orb blast; `-1.0` when the plan has no blast. (`tests/helpers/picture_bare.gd` falls back to "the first `spawn` or `fall` step at or after the `orb_blast` step" when this is absent; today that gives 1.53 s on the 9x9 Orb + Orb board.)
- IR-367 (3a), lantern: the float stays 0.25 s; the entering piece starts early enough to be drawn over 25 percent of the lantern's cell in the frame after the float's last frame, and while the float runs it covers the cell by 25 percent or less. The old rule "no fall starts before the float's last frame" is REMOVED from `test_lantern_order_ir296.gd` and `test_lantern_v2_plan_ir271.gd` (three asserts replaced by the overlap rule).

## D2. Dead cell (IR-367 (7), OQ-391 (d))
- Optional NEW `ObstacleTheme.dead_cell_tint() -> Color`: the darker `modulate` of the floor tile of a cell nothing can fill (RGB sum between 1.0 and 3.0, alpha 1.0). `test_IR367_14` is PENDING while it is absent (the engineer may instead report "the tint is not simple").
- A dead cell shows up as `kind "floor"` entries in `held_pictures_at` for every frame after it was cleared; the measure lists it in `floors` and it is never a breach. `test_IR367_9` scans levels 2 to 25 (seed 1, 30 moves) for a playable cell that is in `before` and absent from the final board; it is PENDING when the sample holds none (no built case exists: OQ-390).

## D3. The slow-move report (IR-351, IR-352 (7), (8), IR-356 (5), IR-363 (4)); file `tools/timing/slow_moves_report.txt`; test `tests/presentation/test_slow_moves_report_ir351.gd`
```
# slow moves report
runs: levels=1,2,3 seeds=1,2 moves=30
moves measured: N
plans over 2.5 s: K
none        <- or one row per move, below
L25 seed 1 move 8 col 5 row 3 bare 0.00 live_bare 0.63 held fading group a class other_visible cause logic rule IR-367
violations: V
group a covered (information): A
group a bare (failures): B
group b (failures): C
```
- One row per non-win move that FAILS (any bare run of 0.50 s or more, or over 2 frames, outside the exemption list: `PB.fails_move`) or has a cell without a live picture for 0.50 s or more (information). The row names the longest cell by `bare` (failing rows) or by `live_bare` (information rows); `bare` is never longer than `live_bare`.
- Exactly these 23 space-separated words, in this order (the format check parses them): `L<level> seed <s> move <n> col <c> row <r> bare <sec> live_bare <sec> held <kind|none> group <a|b> class <name> cause <logic|presentation> rule <IR-nnn>`. A row without `held` fails the format check. `held` is a kind of D1 (`none` when nothing was held). Only class `hang` is group b.
- End lines as above. `A + B + C = rows`, `V = B + C`, V = the moves this test measures as failing, A = the non-failing moves whose longest `live_bare` is 0.50 s or more. The old column layout (8 TAB columns, cause `hold`) is gone.
- The writer is the engineer's (`tools/timing/slow_report.gd`); it should use the same measure as the gate (`tests/helpers/picture_bare.gd`, or a copy that agrees with it frame for frame).

## D4. The closed named-exemption list (IR-367 (5a)); `PB.EXEMPTIONS` in the helper
| name | cell | frames | reason |
|---|---|---|---|
| `crane_lift_frame` | the Crane's slot at take-off (the `crane_takeoff` fire step's `from` cell, the bare run must START within 1 frame of the step's start) | at most 1 | the lifted copy has left and the column above is not yet drawn there (IR-353 (1)) |
Owner conditions (30 Dec 2026): (1) a run over 1 frame is not exempt and fails (`exemption_too_long`); (2) only the Crane's own slot cell; the cell directly above and below it must stay drawn, any bare frame there overlapping the take-off frames fails (`crane_neighbour_bare`); (3) no spread: a bare run not starting at the take-off on that slot cell fails normally; (4) `PB.crane_lift_summary(measures)` gives `{count, bug_rows}` per level; the slow report must print the `crane_lift_frame` count per level and a BUG row for every take-off over 1 frame (or bare neighbour); the gate fails it.
The helper counts the entries (test fails when a second one appears without an owner OK), never lets an entry lift the 0.50 s limit, and lists each exempted frame by name, cell and frame count in `r.exempted` (printed by `test_IR367_13`).

## D5. Question for rules-keeper (do not guess): IR-367 (5) against test case 13
(5) says a bare run of MORE than 2/60 s fails ("the 2-frame allowance is the measuring step"). Test case 13 says "1 bare frame in any other cell with no listed name -> FAILS", and (5a) says "the test fails on any bare frame not matched by a listed name". Both cannot hold. The tests follow (5) and the owner's brief to the producer (over 2/60 s fails). The helper constant `PB.STRICT_UNNAMED` (false now) flips the gate to the literal reading (any bare frame fails unless named). Which is meant?

## D6. Files in this round
New: `tests/presentation/test_bare_rules_ir367.gd` (IR-367 tests 1, 7, 8, 9, 12, 13, 14; IR-363 test 1; IR-364 tests 1, 2), `test_invariant_ir365.gd`, `test_holding_step_handcheck_ir363.gd`, `tests/data/holding_step_handcheck.md` (ten rows; the `verdict` column is left empty for the owner or producer; never asserted).
Edited: `tests/helpers/picture_bare.gd` (per frame at 1/60 s; live and held readings; `judge`, `fails_move`, `failing_runs`, `held_api`, `refill_start`, `drawn_at`, `EXEMPTIONS`; `measure` keeps its old keys and adds `live_by_cell`, `held_by_cell`, `exempted`, `floors`, `fails`, `refill_start`), `test_picture_bare_gate_ir352.gd`, `test_slow_moves_regression_ir356.gd` (test 2 uses `fails_move`; test 5 CHANGED: the lantern move passes because the lantern is drawn), `test_slow_moves_report_ir351.gd` (new format), `test_acceptance_fuzz_ir232.gd` (IR-338 gates read the `bare` reading; the tracker is printed only), `test_lantern_order_ir296.gd`, `test_lantern_v2_plan_ir271.gd`.
Unchanged on purpose (still the right assertions, nothing weakened): `test_fall_at_pop_ir224.gd` T8/T9, `test_fall_overlap_ir131.gd` combos, `test_chain_start_ir189.gd` T4, `test_fall_start_ir337.gd`, `test_crane_parallel_ir353.gd`, `test_fall_rework_ir336.gd` (the 0.29 s target of L25 seed 1 move 8 is the live reading and stays the printed target).
