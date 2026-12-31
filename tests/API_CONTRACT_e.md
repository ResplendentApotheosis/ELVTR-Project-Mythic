# API contract E (31 Dec 2026): what the tests for IR-368 to IR-372 expect godot-engineer to provide

Tests: `tests/greybox/test_hero_scale_ir368.gd` (and the edited IR-346 / IR-357 / IR-251-252 / IR-328 files), `tests/greybox/test_tutorial_banner_place_ir369.gd`,
`tests/story/test_binturong_old_ir370.gd` (and the edited IR-327 / IR-347-348 files), `tests/presentation/test_rocket_rocket_ir371.gd`, `tests/presentation/test_void_pictures_ir372.gd`.
Helpers: `tests/helpers/rr_cases.gd` (new), `tests/helpers/picture_bare.gd` (new optional `voids` argument, test side only).

## 0. IR-368 (numbers only)
- `HeroScale.HERO_PICTURE_SCALE = 1.05`, `SCREEN_FACTOR.tutorial = 1.0` (story, popup stay 1.0), `MONKEY_RATIO = 1.4`.
- The line of `const HERO_PICTURE_SCALE` or the `##` line directly above it contains the word `TRIAL`.
- `StoryScene.HERO_STORY_SCALE` keeps reading the one constant. `PromptBubble.hero_scale()` returns 1.05 (Monkey 1.47).
- Landing factor: the test reads `SCREEN_FACTOR.landing` (OQ-394 c is open), so any value passes as long as `HeroScale.square_side("landing", view)` = 512 x 1.05 x landing x view factor.
- Test 5 (cut pictures at 412x915 and 538x802) only prints (`IR368 cut by the edge ...`); the engineer reports the list.

## 1. IR-370 (data and assets)
- `HeroFacing.POSE_FACING["HERO_binturong_solemn"|"HERO_binturong_concern"] = "F"`, `POSE_TAIL = "R"`; the other six new keys stay R / L.
- `data/story/beat_007.json` ("Why would it do that?"), `beat_016.json` panel 3, `beat_030.json` panel 1: Binturong sprite `"mirror": true`.
- `assets/heroes/binturong_solemn.png` and `binturong_concern.png` are byte-equal to `art/backup-binturong-chibi-30dec/binturong_solemn_old_chibi.png` / `binturong_concern_old_chibi.png` (SHA-256 compared).

## 2. IR-371 Rocket + Rocket
Plan (`AnimationSteps.build`) for a swap of two Rockets:
- exactly two steps `{type:"fire", name:"rocket_fire"}`, `direction` "row" and "column"; `cell` = each Rocket's own cell (the two swapped cells, one each); `cells` = that line's playable cells through the swap's TARGET cell;
  `duration` and `travel` each between 0.15 and 0.46 s (IR-108 x 1.15 pace). The logic's `combo` event and board result are unchanged (17 cells on a plain 9x9 board).
- Exactly ONE step of the plan carries `first_motion: true`, it is a `rocket_fire` step, and it starts within 0.05 s of the swap's end (IR-170).
- A zero-length `combo` step may stay as a marker but never as the only step of the combo.
- Both Rocket pictures stay on their own cells (one `PictureTimeline.pictures_at` entry each, kind starting with `rocket`) from the swap's end until their own `rocket_fire` step starts; gone one frame later.
- `PictureTimeline.all_pictures_at`: a rocket_fire mark picture keeps `id` "mark:<step index>", `kind` rocket_row / rocket_col, `home` = the Rocket's cell, `alpha` 1.0 for the whole step, and NEW key
  `beam_pos: Vector2` (cell units), the mark's head: at the Rocket's cell in its first frame, then moving along its own line (row: y fixed, x changes; column: x fixed, y changes) by at least 1.0 cell in the first 8 frames.
  It must be on screen at least 8 frames and 0.15 s.
- Other plans (single Rocket) keep their existing mark behaviour; `beam_pos` may be present there too.

## 3. IR-369 Tutorial banner placement
- NEW `src/presentation/tutorial_banner_layout.gd`, `class_name TutorialBannerLayout`, pure and static:
  `static func choose(board: Rect2, rows: int, cols: int, demo_cells: Array[Vector2i], extra_points: Array[Vector2]) -> Dictionary` returning
  `{"place": "top" | "bottom", "hero_side": "left" | "right", "mean_row": float (1-based from the top), "mean_col": float (1-based from the left)}`.
  `demo_cells` are board cells (0-based); `extra_points` are view-pixel points (a must-tap booster button's centre) used only when there are no cells (a point's row = (y - board.y) / cell + 0.5).
  Rules: mean_row > 5 -> "top", else "bottom" (row 5 = bottom); mean_col < 5 -> hero "right", else "left" (column 5 = left); no demo item -> "bottom" and "left".
  Row and column numbers are counted from the board rect as for 9 (OQ-395 c option A); `rows` and `cols` are passed so a later scaling is possible.
- NEW `PromptBubble.banner_place() -> String` ("top" or "bottom") for the placement of the banner that shows.
- `PromptBubble.place_tutorial(view, board, anchor_y, side, hero_clear = [], banner_clear = [], at_top: bool = false)`: `anchor_y` is the BOTTOM edge when `at_top` is false (as today) and the TOP edge when true (the box then grows downward, one fixed top y per viewport size).
- Behaviour on the live scene (`GreyboxScene._place_prompt_bubble`): place chosen by `choose`; top banner ends no lower than the bottom of board row 3, bottom banner starts no higher than the top of row 7;
  hero side by `choose`; hero faces inward with its tail outside (existing `HeroFacing.tutorial_mirror`); the banner never intersects a demo cell, the Peach Toss pop-up and arrows, the hand rect at any frame, or a must-tap booster button.
  Where a hard clause overrides a row limit (must-tap button, Peach Toss pop-up) the test only prints `IR369 OVERRIDE <level> ...`; OQ-395 (d) has no default, so the engineer picks and reports.
- The hero's top may now be above the board when the banner is on top; IR-325 test 5 ("hero not above the board") in `test_tutorial_hero_ir251_252.gd` may need the owner's word (see report).

## 4. IR-372 Void cells
- Every picture dictionary of `PictureTimeline.all_pictures_at` whose centre (`cell`, cell units, integer = cell centre) lies in a non-playable cell must have `visible == false` (or `hidden == true`, `alpha == 0`, `scale == 0`). The `id` is kept for the whole fall (IR-336) and arrival times are the logic's (IR-337).
- Effects are exempt by id prefix: `mark:`, `crane:`, `carried:`, `throw:`, `ball:`, `dust:`, `debris:`, `beam:` and any picture on layer `flying`.
- `PictureTimeline.held_pictures_at` returns no held picture (floor, lantern, ghost) on a void cell; `PictureBare.measure` already ignores void cells (the grids hold no piece there).
- The view must draw the same: no sprite node of a piece over a void cell (view test not written here; the timeline is the contract, as for IR-367).
