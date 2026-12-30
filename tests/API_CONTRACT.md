# API contract for the MatchResolver tests

The tests in `tests/match_resolver/` call exactly this API. godot-engineer implements it under `src/`; do not edit `tests/`. If a rule needs a change here, tell test-engineer.

Style: GDScript, static types, `class_name` on each class, no scenes/awaits/tweens/sounds. Coordinates are `(x, y)`, `x` = column, `y` = row, row 0 on top. Colours are plain strings: the four game colours are `"R"`, `"Y"`, `"B"`, `"G"`; a colour may be **any other string** (tests use unique filler colours like `"f3_4"`; the resolver treats every distinct string as its own colour; for Orb ties R, Y, B, G come first in that order, then any others).

## 1. Files and classes

| File | Class (`class_name`, extends `RefCounted`) |
|---|---|
| `src/board/board_model.gd` | `BoardModel` |
| `src/board/board_event.gd` | `BoardEvent` |
| `src/match/match_resolver.gd` | `MatchResolver` (static functions only) |
| `src/obstacles/ob02_withered_bramble.gd` etc. | one behaviour per script, internal (tests never touch them) |

## 2. BoardModel

```gdscript
func _init(width: int, height: int, seed_value: int = 1) -> void
var width: int
var height: int
var moves: int = 30
var auto_shuffle: bool = true      # false: the resolver never shuffles (tests set false except IR-33)
var goals: Array = []              # goal ids still wanted, e.g. ["OB02", "fragment"]; used by the Crane (IR-49)
var exit_columns: Array = []       # column numbers; empty = every column collects drop items (IR-30)
var spawners: Array = []           # Vector2i cells (not used by the first tests, OQ-35)
var palette: Array = ["R","Y","B","G"]   # colours used for refills
var rng: RandomNumberGenerator     # seeded from seed_value; the ONLY source of randomness
```

Setup (tests build boards with these; all start with every cell playable and empty):

```gdscript
func set_playable(x: int, y: int, playable: bool) -> void     # false also removes whatever is in the cell
func set_piece(x: int, y: int, kind: String, color: String = "") -> void   # kind "" = empty cell
func set_drop_item(x: int, y: int, item: String) -> void      # kind becomes "drop"; item "OB11" (lost hatchling) or "fragment"
func add_content(id: String, x: int, y: int, hp: int, w: int = 1, h: int = 1, fragment: bool = false) -> void
func set_overlay(x: int, y: int, id: String, hp: int) -> void    # e.g. "OB03" creep moss; keeps the piece in the cell
func set_underlay(x: int, y: int, id: String, hp: int) -> void   # e.g. "OB10" creep goo; keeps the piece
```

- Piece **kinds**: `""` (empty), `"plain"`, `"rocket_row"`, `"rocket_col"`, `"firecracker"`, `"crane"`, `"orb"`, `"drop"`. Rockets, Firecrackers and Cranes carry a colour; the Orb and drops have colour `""`.
- `add_content` = a content blocker/container (layer 2): `OB02` bramble (hp = layers), `OB05` shrine, `OB06` pillar, `OB07` cocoon/creature (`fragment = true` means a fragment is sealed inside), `OB12` idol. It occupies the whole `w x h` rectangle starting at `(x, y)` (top-left), removes pieces there, and the rectangle shares ONE hp. A cell holding content has kind `""` and is not "empty" for refill.
- `queue_refill` is deliberately **not** part of the contract: refills come from `board.rng` and `palette`, and **a refill must never create a match** (re-draw the colour if it would complete a 3-line or 2x2 with pieces already placed). This keeps tests deterministic without scripting colours.

Queries:

```gdscript
func is_playable(x: int, y: int) -> bool          # false when out of bounds too
func get_kind(x: int, y: int) -> String           # "" for empty, blocked, unplayable or out of bounds
func get_color(x: int, y: int) -> String
func get_drop_item(x: int, y: int) -> String      # "" if the cell is not a drop item
func content_id(x: int, y: int) -> String         # "" if none
func content_hp(x: int, y: int) -> int            # 0 if none (also 0 once cleared)
func overlay_hp(x: int, y: int) -> int            # 0 if none
func underlay_hp(x: int, y: int) -> int           # 0 if none
func collected_count(key: String) -> int          # keys: "fragment", "OB11", and any obstacle id freed/cleared as a goal, e.g. "OB07"
```

`collected_count("fragment")` goes up when a cocoon with a fragment is freed (IR-29) or a fragment drop item is collected; `"OB11"` when a hatchling is collected; `"OB07"` when a creature without a fragment is freed.

## 3. MatchResolver (all `static`, all instant, no awaits)

```gdscript
static func swap(board: BoardModel, from: Vector2i, to: Vector2i) -> Array[BoardEvent]
static func tap(board: BoardModel, cell: Vector2i) -> Array[BoardEvent]
static func settle(board: BoardModel) -> Array[BoardEvent]
static func has_possible_move(board: BoardModel) -> bool
```

- `swap(from, to)`: `from` is the start cell, `to` is the swap's target cell. Rules IR-01, IR-18, IR-22..27, IR-39, IR-52. Refused or snapped-back swaps change nothing, use no move, and return exactly one `invalid_swap` event. An accepted swap uses 1 move, then resolves everything (matches, specials, falls, refills, cascades) before returning.
- `tap(cell)`: IR-02. Tapping a non-special returns an empty array and changes nothing. A special tap uses 1 move.
- `settle(board)`: resolves a board that is already set up, with no move used: finds any existing matches (treated as cascade matches, IR-40/IR-42 placement), falls and refills, repeats until stable, then (only if `board.auto_shuffle`) shuffles if `has_possible_move` is false (IR-33). Tests use it to build cascade situations; cells set to `"X"` (empty) simply get filled.
- `has_possible_move(board)`: true if some swap would be accepted (makes a match, or involves a special) or any special is tappable.
- Obstacles never fall. Drop items and pieces fall straight down, with diagonal slides where a blocker stops a fill (IR-51); the order of slides is open (OQ-35), so tests only check "nothing playable is left empty".
- Any drop item that comes to rest on the bottom playable cell of its column (and the column is in `exit_columns` when that list is non-empty) is collected immediately (IR-30): count goes up, the cell empties, a `collected` event is returned.

## 4. BoardEvent

```gdscript
class_name BoardEvent extends RefCounted
var type: String
var cell: Vector2i = Vector2i(-1, -1)
var cells: Array[Vector2i] = []
var color: String = ""
var kind: String = ""
var source: String = ""
var data: Dictionary = {}
```

Events are returned in the order things happened. Types:

| type | fields | meaning |
|---|---|---|
| `swap` | `cells` = [from, to] | an accepted swap |
| `invalid_swap` | `cells` = [from, to], `data.reason` = `"no_match"` or `"refused"` | snap-back or refusal |
| `match` | `cells` = every piece in one match (including the piece that becomes a special), `color`, `data.shape` | one match found |
| `special_created` | `cell`, `kind`, `color` | a new special placed (position when created, before any fall) |
| `combo` | `cell` = target cell, `cells` = covered, `data.name` | two swapped specials made a combo (IR-22..26). Never emitted for Crane + special (IR-27) |
| `rocket_fire` | `cell` = rocket cell, `kind`, `cells` = every playable cell covered | a Rocket fires |
| `blast` | `cell` = centre, `cells` = every playable cell covered, `data.index` = 1 or 2 | one Firecracker blast |
| `orb_fire` | `cell`, `color` = colour cleared, `cells` | an Orb clears a colour |
| `crane_target` / `crane_takeoff` / `crane_landing` | `cell` | Crane flight, in this order; target and landing share the cell; take-off is the Crane's start cell |
| `clear` | `cells` = pieces removed, `source` = `"match"`, `"special"`, `"combo"`, `"orb"`, `"crane"` | pieces leaving the board. Includes the firing special's own cell when covered, the used-up Orb, and the Crane's start cell. Never lists fragments or drop items (IR-28) |
| `fall` | `data.moves` = Array of `{"from": Vector2i, "to": Vector2i}` | pieces fell |
| `refill` | `cells` | new pieces entered |
| `collected` | `cell`, `data.item` = `"fragment"`, `"OB11"` | a goal item collected |
| `shuffle` | - | free shuffle |

Hit events are optional; tests read hits from the board (`content_hp`, `overlay_hp`, `underlay_hp`).

## 5. Rules the tests assume (so they are not guesses)

- Specials made by a swap or a settle are placed after the match clears, at the cell given by IR-40; they may then fall like any piece, so tests read the position from `special_created`.
- Orb tap and Orb + plain swap clear only pieces whose colour matches (plain pieces; coloured-special handling is OQ-33, not tested).
- Crane target choice (IR-49): goal list is `board.goals`; a goal id is "unfinished" while an obstacle with that id (or, for `"fragment"`, a cocoon with a fragment; for `"OB11"`, a hatchling drop item) is on the board. Hits left = sum of `content_hp` of that goal's obstacles. With no unfinished goal, the nearest remaining obstacle of ANY layer (overlay such as moss, content blocker, or underlay such as goo) is aimed at (IR-49 spec text; tests currently only cover a content blocker); with none, a piece chosen with `board.rng`. "Closest" is only tested where every distance measure agrees (OQ-34). A Crane tapped or swapped with a plain piece uses `board.goals`; a Crane landing on a target hits it like a special (IR-09 / IR-48).
- Rules of damage (IR-09..15, 44, 45) are applied as written in `spec/interaction_rules.md`.

## 6. Test helpers (written and owned by test-engineer)

- `tests/helpers/board_builder.gd`: `blank(w, h, seed)` (every cell a unique filler colour, `auto_shuffle` off), `from_rows([...])`, `put(board, token, [[x, y], ...])`, `with_counts({...}, reserved)`, plus `snapshot`, `find_kind`, `find_drop`, `find_color`, `empty_cells`, `has_match`. Token legend is in that file's header.
- `tests/helpers/event_utils.gd`: queries over event arrays.

Run: `"$GODOT_BIN" --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit` (run `"$GODOT_BIN" --headless --import` once so `class_name`s register).

## 2b. Round 2 additions (OQ-23..OQ-38 answers: IR-53, IR-54 and changed IRs)

New or newly relied-on `BoardModel` members (everything else in section 2 is unchanged):

```gdscript
func underlay_id(x: int, y: int) -> String        # already exists; now part of the contract. "" if none
func overlay_id(x: int, y: int) -> String         # already exists; now part of the contract
func set_dew_target(x: int, y: int) -> void       # NEW: marks a dew-goal target cell (OB04 goal)
func dew_targets_left() -> int                    # NEW: target cells that do not have dew yet
func set_shrine_needs(x: int, y: int, needs: Dictionary) -> void   # NEW: lantern shrine (OB05) at that cell still needs e.g. {"R": 3, "B": 1}
func shrine_needs(x: int, y: int) -> Dictionary   # NEW: what it still needs (zero entries may be missing)
```

- **Healing dew (OB04)** is an underlay: `set_underlay(x, y, "OB04", 1)`. "Has dew" = `underlay_id == "OB04"` and `underlay_hp > 0`. A match or special that clears a piece on dew sets the same underlay (id "OB04", hp 1) on every cell it cleared (IR-53). Dew is never damaged. A Crane landing on an uncovered target cell sets dew there. A target cell counts as covered once it has dew. Goal id for the Crane: `"OB04"`.
- **Shrine goal** id `"OB05"`: hits left = sum of `shrine_needs`. A Crane landing takes one piece off the colour needed most (tie: OQ-43, not tested). Tests create it with `add_content("OB05", x, y, total_needs, w, h)` then `set_shrine_needs`.
- **Hatchling goal** `"OB11"`: hits left = drop items still on the board (OQ-34); **dew goal** `"OB04"`: uncovered target cells (counted by `dew_targets_left`).
- **Locked pieces (IR-54):** a piece in a cell with `overlay_hp > 0` is refused by `swap` (either side), never falls, but can be matched. An emptied cell under a surviving overlay is refilled by normal falling.
- **Spawners:** `board.spawners` (Array of Vector2i) are extra entry points; every column still refills at its top playable cell (IR-51).
- **Event meaning for firing order** (no new event types): `rocket_fire.cell`, `blast.cell` (centre, `data.index` 1 or 2), `crane_takeoff.cell` and `orb_fire.cell` are the cell the special fires from: after a swap with a plain piece, its NEW cell (IR-39); for a set-off special, the cell where it was hit (IR-41); in Crane + special, the Crane's cell after the swap. `rocket_fire.kind` is `"rocket_row"` or `"rocket_col"` (also for Rockets converted by Orb + Rocket). Events appear in firing order: the swap's match (`match`, `clear`, `special_created`), then the swapped special, then set-off specials lowest cell first then left-most, each fully (fire events, then `clear`, `fall`, `refill`) before the next.
- **Firecracker timing (IR-17, IR-24):** `blast(1)`, `clear`, `fall`, `refill`, then every cascade (`match`, `clear`, `fall`, `refill`...) until stable, then `blast(2)`. Same for the 5x5 combo.
- **Orb + Orb (IR-26, IR-41):** other specials are cleared with no `rocket_fire` / `blast` / `crane_*` events; a set-off Orb now fires like a tapped Orb (IR-41, changed 3 Dec 2026), only Orb + Orb does not fire other specials.
- **Orb counting (IR-18/19/25/47):** only plain pieces are counted, cleared or converted; coloured specials are left alone. Orb + drop item behaves as an Orb tap. Plain pieces under an overlay: OQ-42 (not tested).
- **Crane take-off (IR-48):** counts as a special covering its start cell, so the underlay under the Crane takes one hit when there is no overlay or blocker.

## 7. Round 3 additions (OQ-39..OQ-50 answers: IR-16 finale, IR-25, IR-41, IR-49, IR-53, IR-55)

New API (one function; everything else in sections 2 to 2b is unchanged):

```gdscript
static func fire_finale(board: BoardModel, directions: Array = []) -> Array[BoardEvent]   # on MatchResolver
```

- **Win finale (IR-16, IR-05):** the level was just won; `board.moves` leftover moves each become one Bamboo Rocket and fire one after another, each fully resolved (fire, `clear`, `fall`, `refill`, cascades) before the next. `board.moves` is 0 afterwards. With 0 moves left it returns no events.
- Each Rocket's direction is **row or column, picked from `board.rng`** (one draw per Rocket, in firing order). The same seed gives the same list. Odds and mix are OQ-53 (not tested).
- `directions` is the test seam for "the direction pick is stubbed": when not empty, element `i` (`"rocket_row"` or `"rocket_col"`) is used for the `i`-th Rocket instead of the RNG. Missing entries fall back to the RNG.
- Each Rocket emits a normal `rocket_fire` event: `kind` = `"rocket_row"` / `"rocket_col"`, `cell` = where it fires from, `cells` = the whole row or column. Where a finale Rocket is placed is the implementation's choice (not tested; the spec doesn't say).

Behaviour changes the tests now expect (no new members):

- **OQ-42 B:** the Orb (tap, swap, Orb + Rocket/Firecracker, tie-break counting) ignores plain pieces in a cell with `overlay_hp > 0`: not counted, not cleared (not in `orb_fire.cells`), not converted; their overlay is not hit.
- **OQ-43 B:** a Crane landing on a shrine with tied colour needs picks the colour with `board.rng` (not a fixed order). The tests only check "one of the tied colours", "same seed, same pick", and "both colours occur across seeds".
- **OQ-44 A:** for a swapped or matched special, `fall` and `refill` events come after the match's `clear` and before the special's first fire event; cascade `match` events come only after every waiting special has fired (set-off chains and converted Orb specials included).
- **OQ-46 B:** a special or match that clears a piece on dew sets dew (id `"OB04"`, hp 1) on every playable cell it covers, including cells with a content blocker (e.g. a bramble) and cells holding a drop item or fragment.
- **OQ-47 A:** one shared waiting list; the lowest, then left-most waiting special always fires next.
- **OQ-48 A:** Orb + Rocket/Firecracker: every converted piece leaves the board at once, its cell refills, and each fires from the cell it was converted in, lowest then left-most, each finishing (fall and refill included) before the next.
- **OQ-49 B:** a Crane landing on an uncovered dew target clears the piece there (it appears in a `clear` event with `source` `"crane"`) and the cell gets dew.
- **OQ-50 A (IR-55):** a special covering any cell of a lantern shrine lowers its hp (`content_hp`) by 1, at most once per special; `shrine_needs` does not change.

## 8. Round 4 additions (OQ-51..OQ-58 answers: IR-02, IR-16, IR-39, IR-48, IR-50, IR-53, IR-54, IR-55)

New API: one event type.

| type | fields | meaning |
|---|---|---|
| `shrine_lit` | `cell` = the shrine's top-left cell | a lantern shrine (OB05) became lit: it needs no more colours, or its hp reached 0 (OQ-55 A). Emitted once per shrine, in the resolve that lit it |

Behaviour changes the tests now expect (no new members):

- **OQ-54 A (IR-39, IR-50, IR-48):** when a swap makes a match, the swapped Rocket/Firecracker/Crane is lifted off the board at the moment the match clears (like a set-off special). Its cell is empty in the fall, so a column loses one extra piece (IR-39: column 4 pieces from (4,0)-(4,3) land in (4,2)-(4,5)) and the new pieces include that cell. It then fires from the cell it sat in right after the swap (`rocket_fire.cell`, `blast.cell`, `crane_takeoff.cell`), so a swapped row Rocket fires along the row of the cell it moved INTO. Event order: `match`/`clear`, `fall`, `refill`, fire events, then cascades. A swap that makes no match keeps the old behaviour (the special fires at once, no lifting). Matched specials were already lifted; the match `clear` event is expected to list only the matched PLAIN pieces: IR-50 counts 2 + 9 = 11 cleared pieces, so the lifted special's own cell is not counted in the match clear (code currently also lists it: 12).
- **OQ-55 A (IR-55, IR-48, IR-49, IR-14):** each piece of a colour the shrine still needs, in a match, with its own cell orthogonally next to a shrine cell, lowers `shrine_needs[colour]` by one; colours not needed fill nothing; a Crane landing takes one piece off the most-needed colour and does NOT lower `content_hp`; a special lowers `content_hp` by 1 (once per special). Lit = all needs 0 or `content_hp` 0: emit `shrine_lit`. What a lit shrine does on the board afterwards, whether matches also lower hp, and whether non-touching pieces of the match count: OQ-59 (settled in section 9).
- **OQ-56 A (IR-53, IR-15):** dew spreading onto a cell with goo: the goo takes its hit from that match or special first; the cell gets dew only if the goo was removed; otherwise the goo stays (`underlay_id` "OB10", reduced hp) and the cell gets no dew. A cell with moss over goo: moss takes the hit, goo untouched, no dew.
- **OQ-57 A (IR-02, IR-33, IR-40, IR-54):** a special created or lying in a cell with an overlay is locked: `swap` refuses it (either side), `tap` returns no events and uses no move, it never falls, `has_possible_move` does not count it. It still fires when another special covers it or when it is matched by colour.
- **OQ-53 A / OQ-58 A (IR-16 finale):** each Rocket's direction is one `board.rng.randi_range(0, 1)`-style draw (the FIRST draw of that Rocket; `0` = row; the test accepts `randi_range(0,1)` or `randf() < 0.5`, either mapping, as long as it is the first call on `board.rng` in `fire_finale`); then the cell is a second draw among uncovered `plain` pieces. A `directions[i]` stub replaces the direction (it may or may not consume a draw: not tested). Odds 48-52% over seeds 1-1000 x 10 Rockets (3x3 board, 12-colour palette). Coins (20 + 5 per Rocket) are not computed by MatchResolver and are not tested here. The fallback cell and settling between Rockets: OQ-60 (pending).

Test helper change: `BB.add_shrine(board, x, y, needs, w, h, hp)` takes an optional hp (default: total needs). New `EV.fall_map`, `EV.count_between`, `EV.sequence` in `tests/helpers/event_utils.gd`.

## 9. Round 5 additions (OQ-59..OQ-61 answers: IR-14, IR-16, IR-49, IR-50, IR-55)

New API: an optional third argument on the finale (test stub, like `directions`).

```
static func fire_finale(board: BoardModel, directions: Array = [], cells: Array = []) -> Array[BoardEvent]   # on MatchResolver
```

`cells[i]` (a `Vector2i`) replaces Rocket i's placement cell: the replaced plain piece in the normal case, or the fallback cell when no uncovered plain piece is left. Like `directions`, a stub may or may not consume an RNG draw (not tested).

Behaviour the tests now expect:

- **A lit shrine is removed (OQ-59 A c).** When `shrine_lit` is emitted, `content_id(x, y)` is `""` for every cell of the shrine rectangle and `content_hp` is 0. Those cells are ordinary playable cells: after the board settles each holds a `plain` piece that can be swapped, and none is empty. A removed shrine is not an unfinished `"OB05"` goal, so the Crane never targets its old cells. The `shrine_lit` event is still emitted once, at the shrine's top-left cell, BEFORE the `fall` that fills its cells (a match that lights it: `clear`, `shrine_lit`, `fall`, `refill`, then any lifted special's fire).
- **Matches fill the shrine through any touching piece (OQ-59 A a).** If at least one piece of a match is orthogonally next to a shrine cell, every piece of that match whose colour the shrine still needs fills one need (non-touching pieces included; colours not needed fill nothing). Matches never lower `content_hp` (IR-14).
- **Lifted coloured specials count (OQ-61 A).** A Rocket/Firecracker/Crane that is part of the match counts as a piece of its colour for the shrine, although it is lifted and not listed in the match `clear`.
- **Fallback finale Rocket (OQ-60 A a).** With no uncovered plain piece, the Rocket appears on a (seeded) playable cell replacing nothing: no `special_created` event with `data.finale`; it fires from that cell; a piece there is cleared, a Firecracker/Rocket/Crane there is set off, a fragment or drop item stays, the top layer (moss overlay or bramble layer) takes one hit.
- **One Rocket at a time (OQ-60 A b).** The whole resolution of Rocket i (fire, `clear`, `fall`, `refill`, set-off specials and their blasts, cascades) comes before any event of Rocket i+1; Rocket i+1's direction and cell are drawn on the settled board.

## 10. GoalTracker (round 6: IR-56, IR-57, IR-59, IR-60, IR-61, IR-62 and the goal parts of IR-14, 16, 29, 30, 31, 49, 53, 55)

Tests: `tests/goal_tracker/`, helpers `tests/helpers/goal_test_base.gd`. The tests load the classes by path, so a missing file fails a test with a clear message. Nothing here changes a MatchResolver call that has no tracker attached: every existing test must keep passing.

### 10.1 Files and classes

| File | Class (`extends RefCounted`) |
|---|---|
| `src/goals/goal_tracker.gd` | `GoalTracker` |
| `src/boosters/booster_service.gd` | `BoosterService` (static functions only; only the four calls in 10.6 are assumed) |

### 10.2 GoalTracker (instance)

```gdscript
func _init(goals: Array, level: int = 1) -> void
    # goals: Array of Dictionary, e.g. {"obstacle": "OB07", "count": 1, "fragment": true}; "fragment" is optional (default false)
var lives: int          # the attempt's lives (SaveService loads and saves it); the tracker lowers it on a fail
var coins: int          # coins available for continues (SaveService wires it)
func observe(event: BoardEvent) -> void      # MatchResolver / BoosterService feed every event they append (see 10.4)
func goal_units_done(index: int) -> int      # units finished for goals[index] (0..count)
func goal_units_total(index: int) -> int     # goals[index].count
func is_goal_done(index: int) -> bool
func is_won() -> bool                        # every goal done (the fragment goal included)
func moves_ran_out(board: BoardModel) -> void   # called by the resolver when board.moves hits 0 and the level is not won (10.4, 10.5)
func offer_price() -> int                    # price of the continue offer shown now: 300 (1st), 500 (2nd..5th); 0 = no offer
func accept_offer(board: BoardModel) -> bool # false if no offer or coins < price; else coins -= price, board.moves += 5
func decline_offer() -> void                 # attempt ends as a fail
func quit() -> void                          # attempt ends as a fail, no offer (IR-38)
```

Static (pure, used by LevelLoader and the validator):

```gdscript
static func win_coins(finale_rockets: int) -> int                          # 20 + 5 * rockets (IR-16, IR-56)
static func goal_errors(level: int, tier: String, goals: Array) -> Array   # [] = valid (IR-59, IR-31, IR-61)
static func goal_count_errors(goals: Array, board: BoardModel, spawn: Dictionary = {}) -> Array    # [] = every goal count equals the obstacles placed (IR-61, IR-31); `spawn` = the level file's "spawn" object
```

- `tier` is `"intro"`, `"easy"`, `"medium"`, `"hard"` or `"finale"`: intro exactly 1 goal, easy 1-2, medium 2-3, hard 3-4, finale exactly 4. The fragment entry counts inside those numbers.
- `goal_errors` also rejects: a goal with a `"color"` key (the message contains "color" or "colour"), and a fragment level (26, 30, 33, 35, 38, 40, 45, 50) with no entry that has `"fragment": true`.
- `goal_count_errors` counts units, not hp: two 2x2 pillars of hp 4 are 2 OB06 units; 17 brambles are 17 OB02 units. **Round 7 rules (OQ-66, OQ-71):** (a) a dew (OB04) goal is valid when `count <= 0.9 * playable cells` (81 cells: 72 ok, 73 rejected; 70 cells: 63 ok, 64 rejected); (b) a fragment OB07 goal needs exactly one OB07 content with `fragment == true` on the board (none or two: error), and the plain OB07 goal's count includes it (3 placed OB07, one marked: plain count 3 valid, 2 rejected); (c) a fragment OB11 goal needs `spawn.drop_items.fragment_item` in `1..total` (missing or above total: error), and the plain OB11 count equals the OB11 drop items on the board plus `spawn.drop_items.total` (the fragment item is one of them). The third argument `spawn` is NEW (default `{}`); it holds `{"drop_items": {"type": "OB11", "total": 3, "max_on_board": 1, "fragment_item": 2}}`.

### 10.3 What counts as one unit (IR-61, IR-31)

`observe` maps events to goals. A goal matches by `obstacle` id (entries with `"fragment": true` are the fragment goal):

| event | counts |
|---|---|
| `obstacle_cleared` with `data.id` = `"OBxx"` (already emitted today) | +1 to every non-fragment goal with that id |
| `shrine_lit` (already emitted today) | +1 to every non-fragment `"OB05"` goal |
| `collected`, `data.item` = `"OB11"` (already emitted today) | +1 to every non-fragment `"OB11"` goal |
| `collected`, `data.item` = `"fragment"` (already emitted today) with a **new field** `data.carrier` = `"OB07"` (freed cocoon) or `"OB11"` (drop item) | +1 to the fragment goal AND +1 to every non-fragment goal whose `obstacle` equals the carrier (IR-31, IR-34) |

A goal never goes above its `count`.

### 10.4 What MatchResolver (and BoosterService) must add

1. `BoardModel.goal_tracker: GoalTracker = null`. When null, nothing below happens (old behaviour).
2. When not null: every event the resolver appends is passed to `goal_tracker.observe(event)` as it is appended (swap, tap, settle, cascades, `fire_finale` too). **CHANGED (round 7, OQ-64 changed + OQ-72): the resolver does NOT stop when the last goal gets done.** The rest of that move plays out in full (rest of the match or special, falls, refills, waiting specials, both Firecracker blasts, flying Cranes, cascades, free shuffle). Only once the move has fully settled, if `goal_tracker.is_won()`, it appends one last event, `win`, with `data.moves_left = board.moves`; `win` is the LAST event of that call. A goal done part-way stays done. Event order examples: `match, fall, refill, win`; Firecracker tap `blast, fall, refill, blast, fall, refill, win`; a lifted Firecracker swap `match, fall, refill, blast, fall, refill, blast, fall, refill, win`; a free `shuffle` comes before `win`. Coins come only from the win (`win_coins(moves_left)`), not from extra clears. `GoalHook.stopped` / early-return in `cascade`, `double_blast`, `stabilise` must go.
3. **New field** on the existing `collected` event for a fragment: `data.carrier` (see 10.3). `data.item` stays `"fragment"`. A freed non-fragment cocoon keeps emitting `obstacle_cleared` with `data.id` `"OB07"`.
4. `shrine_lit` must be emitted exactly once per shrine and `obstacle_cleared` must NOT also be emitted for the shrine (so it is not counted twice).
5. Fail: at the end of `swap` (accepted swaps only) and `tap` (special taps only), after everything has settled, if `board.moves <= 0` and the tracker is not won: call `goal_tracker.moves_ran_out(board)` and append a `fail` event with `data.offer_price = goal_tracker.offer_price()` (0 = no offer). Never emitted for `invalid_swap`, a tap that does nothing, `settle`, `fire_finale` or a booster (IR-57, IR-62).
6. The finale stays a separate call: after a `win` the caller runs `MatchResolver.fire_finale(board)` (one Rocket per leftover move, IR-16). Win coins = `GoalTracker.win_coins(moves_left)`.
7. Moves: unchanged (`board.moves` is the source of truth; an accepted swap and a special tap each use 1; cascades, snap-backs, refused swaps, shuffles and boosters use 0).

### 10.5 Continue offers and lives (IR-37 prices, IR-60)

- `moves_ran_out(board)`: if fewer than 5 offers were accepted, an offer becomes pending (`offer_price()` 300 for the first, 500 for 2 to 5). Otherwise (6th time) no offer is pending and the attempt ends in a fail at once: `lives -= 1` (not on finales, levels 25 and 50).
- `accept_offer`: see 10.2. A player with fewer coins than the price still sees the offer (`offer_price()` stays above 0) but `accept_offer` returns false and nothing changes.
- A fail (declined offer, 6th run-out, `quit()`) lowers `lives` by 1, at most once per attempt, and not at all on levels 25 and 50. Accepting an offer and winning never cost a life.
- `decline_offer()` and `quit()` clear the pending offer.

### 10.6 BoosterService (only what IR-34, IR-35, IR-36, IR-57, IR-62 need)

```gdscript
static func hoof_tap(board: BoardModel, cell: Vector2i) -> Array[BoardEvent]
static func tail_slam(board: BoardModel, center: Vector2i) -> Array[BoardEvent]
static func peach_toss(board: BoardModel, cell: Vector2i, line: String) -> Array[BoardEvent]   # CHANGED 6 Dec 2026 (IR-99): the tapped cell + "row" | "col" | "diag_down_right" | "diag_down_left"; section 24
static func feather_fan(board: BoardModel) -> Array[BoardEvent]
```

They use no move, act like specials per IR-34/36, settle the board (IR-32), feed the tracker like the resolver (a `win` event can end the call), and never emit `fail`. If boosters get their own contract later, tell test-engineer so these tests can move.

### 10.7 Test helpers

`tests/helpers/goal_test_base.gd` (`extends GutTest`): `track(board, goals, level)` (creates the tracker and sets `board.goal_tracker`), `loose_tracker`, `tracker_static`, `booster`, `prime_row_match` / `swap_row_match(board, cx, cy)` (a 3-in-a-row swap clearing (cx-1..cx+1, cy) with fillers around it), `cascade_board` / `swap_cascade` (a swap whose fall forms a cascade match next to (6,6)), `obstacle_goal(id, count, fragment)`.

### 10.8 Dew goals (round 7, OQ-66 trial) - NEW API

- A dew level: every playable cell is a dew target (`set_dew_target` on each; the LevelLoader's job; test helper `BB.dew_level(board, bare_cells)` does it and gives dew to every cell except `bare_cells`). `dew_targets_left()` = playable cells without dew.
- NEW `GoalTracker.attach(board: BoardModel) -> void`. Called by whoever starts an attempt (LevelLoader; the test helper `track_dew`). After it, `goal_units_done(i)` of an `"OB04"` goal = the number of playable cells that have dew on that board RIGHT NOW (seed cells counted from the start, no double counting, kept up to date after every move; capped or not at `count` is OQ-73, not tested), and `is_goal_done` / `is_won` use it, so a move that gives the last cells dew ends in `win`. How it reads the board (live reference, a `dew_given` event, ...) is the coder's choice.
- `track()` in `goal_test_base.gd` is unchanged; `track_dew()` = `track()` + `attach(board)`. Set the seeds on the board BEFORE `track_dew`.
- `goal_count_errors` for OB04: see 10.2.

### 10.9 Goal done event and swap placement (28 Nov 2026: IR-56, IR-40) - NEW API

- **New event type `goal_done`.** `BoardEvent.type == "goal_done"`; `data.goal: int` = index of the goal in the tracker's goal list; `data.id: String` = the goal's obstacle id (`"OB07"`...); `data.fragment: bool` = true for the fragment goal; `cell` = the cell of the event that reached the count (optional, not tested). Emitted by MatchResolver and BoosterService the moment `GoalTracker` sees a goal reach its count, appended IMMEDIATELY after the event that reached it (so `goal_done` is at index `i + 1` of that `obstacle_cleared` / `collected` / `shrine_lit` event) and before the next event of the move. One per goal per attempt: never repeated. It is not a win: `win` still comes last, after the settle. Tested in `tests/goal_tracker/test_goal_done_event.gd`.
- **Order inside a swap.** `match`, `clear`, `obstacle_cleared`/`collected`, `goal_done`, `fall`, `refill`, ... `win`. Dew goals: `goal_done` comes inside the special that gives the last needed dew, before its `fall`.
- **Placement change (IR-40).** A swap-made special appears on the swapped cell that is in its match (target cell first, otherwise the start cell). All four swap-made specials (Rocket, Firecracker, Crane, Orb) follow it; a swap-made L or T never uses the crossing cell; cascades keep lowest then left-most, crossing cell for L/T (GDD round 10, OQ-100 closed). `special_created.cell` carries the cell.
- **Rocket direction (IR-05, changed 17 Dec 2026, OQ-205).** A match-made Rocket fires ACROSS its line, in swaps and cascades: a horizontal 4 makes `"rocket_col"` (clears its column), a vertical 4 makes `"rocket_row"` (clears its row). Placement (IR-40) is unchanged. Not changed: Orb + Rocket (IR-25), finale / pre-level / chest Rockets, pinned `line_h` / `line_v` tiles, Crane carrying a Rocket.
- Two goals finished by one hit: `goal_done` events in goal-bar order (file order); `data.goal` = index, `data.id` = obstacle id (IR-56, row 101).
- Other code that reads event lists (AnimationSteps, the bot) must ignore or handle `goal_done`; it adds no board change.

## 11. LevelLoader (round 8: IR-63 to IR-77, IR-31 and IR-58 level-file parts)

Tests: `tests/level_loader/`, helpers `tests/level_loader/level_fixtures.gd` (level dictionaries) and `tests/level_loader/level_loader_test_base.gd` (loads the classes by path, so a missing file fails a test with a clear message). The tests use only the calls below. godot-engineer owns the code, test-engineer owns the tests.

### 11.1 Files and classes

| File | Class (`extends RefCounted`) |
|---|---|
| `src/game/level_loader.gd` | `LevelLoader` (static functions only) |
| `src/game/level_attempt.gd` | `LevelAttempt` (plain data, one attempt) |

```gdscript
class_name LevelAttempt
var level_id: int
var seed_value: int                     # the seed this attempt used (IR-72); board.rng is seeded from it
var level: Dictionary                   # the level data it was built from
var source_path: String = ""            # "" when built from a Dictionary
var board: BoardModel                   # starting board, moves = level.moves, palette = the level's colours
var tracker: GoalTracker                # built from level.goals, level id passed in; board.goal_tracker == tracker;
                                        # attach(board) already called when the level has an OB04 goal
var fragment_guardian: String = ""      # "rat" on a level with a "fragment" field, else ""
var story_beat: String = ""             # level.story_beat: "intro" | "mini" | "chapter"; "" when null (IR-63)
var tutorial: Dictionary = {}           # level.tutorial copied unchanged ({"teach": String, "hint_cells": [[x,y],[x,y]]}); {} when null or absent (IR-89)
```

`retry` copies both again. Validator (11.4): a bad `tutorial` field is an error starting `"IR-89"` (teach not one of rocket/firecracker/crane/orb, hint_cells not exactly two different orthogonally adjacent in-board playable cells holding a plain piece, wrong types; `null`/absent is valid; it does NOT check the swap makes the special, OQ-98). A wrong `story_beat` is `"IR-63"`: level 1 must be `"intro"`, `"intro"` is rejected on every other level. Tests: `tests/level_loader/test_tutorial_ir89.gd`.

### 11.2 LevelLoader (all `static`)

```gdscript
static func level_path(id: int) -> String                                            # "res://levels/level_%03d.json"
static func load_level(level: Dictionary, options: Dictionary = {}) -> LevelAttempt   # never validates; assumes a valid level
static func load_file(path: String, options: Dictionary = {}) -> LevelAttempt         # JSON file (numbers arrive as floats: cast them); null if missing or not JSON
static func retry(previous: LevelAttempt, options: Dictionary = {}) -> LevelAttempt   # IR-58, IR-71
static func validate(level: Dictionary, file_id: int = -1) -> Array                   # [] = valid; else Strings (11.4)
```

Load errors (IR-77): `load_level` returns `null` when an option is invalid, here a `pre_specials` name other than `"rocket"`, `"crane"`, `"firecracker"`. Nothing is placed and no board is returned. `LevelLoader.last_errors` (`static var last_errors: Array`, Strings) is cleared at the start of every `load_level` / `load_file` / `retry` call. After a failed load it holds one String per problem, each starting `"IR-77: "` and naming the bad value, e.g. `IR-77: unknown pre_special "banana"`. A successful load leaves it `[]`. The validator never sees `pre_specials`.

`options` keys (all optional):

| key | type | meaning |
|---|---|---|
| `seed` | int | use this seed (IR-72). Absent: a new random seed |
| `pre_specials` | Array of String | `"rocket"`, `"crane"`, `"firecracker"`: pre-level / streak-chest specials placed on the finished starting board (IR-77) |
| `stub_drop_columns` | Array of int | test seam: the columns the seeded draw picks for the starting drop items, in draw order (IR-75). Items are still numbered left to right |
| `stub_special_cells` | Array of Vector2i | test seam: cell replaced by the i-th pre-level special instead of the seeded pick (IR-77) |
| `stub_tie_pick` | String | test seam: `"row"` or `"column"`: the 50/50 Rocket tie draw (IR-77, IR-86) |

`retry(previous, options)` rebuilds from `previous.source_path` (re-reads the file) when it is not empty, else from `previous.level`. The new attempt has a new seed (never `previous.seed_value`, unless `options.seed` says so) and copies `previous.tracker.lives` and `previous.tracker.coins` (those belong to SaveService, which wires them in later); every other tracker value starts fresh (offers back to the 1st, IR-71).

Level dictionary: exactly `level_agent_brief.md` section 5. Colour names `"red"`, `"yellow"`, `"blue"`, `"green"` become `"R"`, `"Y"`, `"B"`, `"G"` on the board. `colors` 4 = all four, `colors` 3 = the three in `color_set`.

### 11.3 What the loader builds (new members, everything else is the BoardModel of sections 2 and 2b)

```gdscript
# on BoardModel
func content_color(x: int, y: int) -> String     # OB08 paper-screen lantern colour as "R","Y","B","G"; "" otherwise
var drop_total: int = 0                          # spawn.drop_items.total (0 = no drop items)
var drop_max_on_board: int = 0
var drop_fragment_item: int = 0                  # spawn.drop_items.fragment_item (0 = none)
var drop_spawned: int = 0                        # drop items placed so far in this attempt (the starting ones count); MatchResolver adds to it later
```

- `cells` and `underlay` as IR-64 / IR-65: `#` playable, `.` not playable; underlay `1`-`3` = `set_underlay(x, y, "OB10", hp)`, `s` = `set_underlay(x, y, "OB04", 1)`.
- Dew goal (an `"OB04"` goal in `goals`): every playable cell is a dew target (`set_dew_target`), then `tracker.attach(board)`.
- Objects: OB02, OB05, OB06, OB07, OB08, OB12 = `add_content(id, x, y, hp, w, h, fragment)` (`w`, `h` default 1; `"fragment": true` on an OB07 entry sets the fragment flag); OB05 also `set_shrine_needs` with the `needs` colours converted to `"R"`.. letters; OB08 colour readable by `content_color`; OB03 = `set_overlay(x, y, "OB03", hp)`, keeps a plain piece under it.
- Order: shape, underlay, objects, fixed tiles, plain fill (seeded), drop items (IR-75), then pre-level specials (IR-77). So the same level and seed with and without `pre_specials` gives the same board except the cells the specials replaced.
- Fixed tiles (IR-76): `red`/`yellow`/`blue`/`green` = plain piece; `line_h` = `"rocket_row"`, `line_v` = `"rocket_col"`, `firecracker`, `crane` with the entry's `"color"` or a seeded colour; `orb` = `"orb"` (no colour).
- Starting drop items: kind `"drop"`, `get_drop_item` = `"OB11"`, or `"fragment"` for item number `fragment_item` (items numbered left to right, 1-based).
- Fragment cocoon: `board.get_content(x, y).fragment` (existing `BoardContent.fragment`).

### 11.4 Validator messages

`validate(level, file_id)` returns one String per problem. Each String starts with the IR it breaks, e.g. `"IR-64: row 3 of cells has 8 characters, width is 9"`. Problems found by `GoalTracker.goal_errors` / `goal_count_errors` (IR-59, IR-61, IR-31) are included as they are, prefixed with `"goals: "` (the tests only check that the list is not empty for these). `file_id` >= 0 is the number in the file name; a different `id` in the level is an IR-63 error. The validator builds a board with the loader (default options) only when the shape checks passed. Plan moves and plan tiers are read from `res://research/match-villains/levels_1_100_plan.csv`.

## 12. SaveService (round 9: IR-78 to IR-87 and the SaveService parts of IR-16, IR-37, IR-38, IR-56, IR-58, IR-60, IR-70, IR-71, IR-77)

Tests: `tests/save_service/`, base `tests/save_service/save_test_base.gd` (loads the class by path and checks every method below exists, so a missing one FAILS a test with a clear message). Pure logic: no scenes, no awaits, no tweens, no sounds. godot-engineer owns the code, test-engineer owns the tests.

### 12.1 File and construction

| File | Class (`extends RefCounted`) |
|---|---|
| `src/game/save_service.gd` | `SaveService` (an instance, not static) |

```gdscript
func _init(save_path: String, clock: Callable) -> void
```

- `save_path`: where the save is read from and written to. Tests use a temp `user://zf_test_save_N.json` (and delete `path`, `path + ".tmp"`, `path + ".bak"` afterwards). A missing file = a new player (500 coins, 5 lives, next level 1). The file is **JSON**, a Dictionary with a top-level integer `"schema_version"` >= 1 (other field names are the engineer's choice; the GDD example is a guide). Every change is written back at once (IR-78).
- `clock`: a `Callable` with no arguments that returns the current time as **unix seconds (int)**. The service never reads the system clock itself. Tests pass `Callable(fake_clock, "read")` and change `fake_clock.now`.
- Opening a save (`_init`): an attempt left open (the app was closed or killed, IR-38 / IR-92) is ended as a quit, with the `end_attempt("quit")` rules, logged as fail + quit. Lives are brought up to date lazily by `lives()` (12.4). "The game is closed and opened" in a test = drop the object and call `SaveService.new(same_path, clock)` again.
- `start_attempt` writes an "attempt open" mark to the file at once; `end_attempt` clears it.

### 12.2 Level progress and attempts (IR-79, IR-38, IR-86)

```gdscript
func next_level() -> int        # 1..50 = the only level that can be started; 51 once level 50 is won
func can_start(level: int) -> bool   # level == next_level() (1..50) AND (lives() > 0 OR unlimited_lives_active() OR level in [25, 50])
func start_attempt(level: int, tracker: GoalTracker, pre_boosters: Array = []) -> Dictionary
func sync_attempt() -> void     # writes the open attempt's coins (the tracker's) into the save; call after each accepted continue
func end_attempt(outcome: String, finale_rockets: int = 0) -> void   # outcome: "win" | "fail" | "quit"
func retry_choices(level: int) -> Array   # Strings: ["retry"] when can_start(level), else ["wait", "buy_lives"]
```

- `start_attempt(level, tracker, pre_boosters)`:
  - **Refused** when `can_start(level)` is false, when `pre_boosters` holds an unknown name (the bundle `"rocket_crane"` is unknown now) or the same item twice (OQ-136 b, owner decision, 5 Dec 2026), when pre-level boosters are not unlocked yet and `level < 16` (IR-83), or when the items not owned would cost more than the coins held: `150 x items not owned > coins` (IR-80, IR-83; OQ-136 a, owner decision, 5 Dec 2026: the whole request is refused). Returns `{"ok": false, "reason": String}`; the reason is `"not_enough_coins"` for the coins case (OQ-136 a). A refused start changes nothing: no coins spent, no owned count spent, no unlock, no attempt opened, nothing logged.
  - **Accepted**: returns `{"ok": true, "first_try": bool, "pre_specials": Array}`. In this order: unlock the hero boosters and the pre-level boosters whose level is `<= level` and not unlocked yet (12.6, 12.7); for each chosen item, spend 1 of its owned count if the count is 1 or more, else pay 150 coins (OQ-135, none free); use up a waiting chest (12.8); mark the attempt open; set `tracker.lives = lives()` and `tracker.coins = coins()`.
  - `first_try` is true when this is the first attempt ever started for that level (a quit or a killed app counts, IR-86).
  - `pre_specials` are the names LevelLoader takes (IR-77, section 11.2): the chosen items in the fixed order `rocket`, `crane`, `firecracker` whatever order the caller listed them (an API choice, OQ-136, owner decision, 5 Dec 2026), then, when a streak chest was waiting, `"rocket", "crane"`; `[]` otherwise. Examples: `["rocket"]`; `["rocket", "firecracker"]`; `["firecracker", "rocket", "crane"]`; `["rocket", "crane", "firecracker", "rocket", "crane"]` (all three items and the chest, 5 specials). The list is placed in order, the i-th name into the i-th cell (11.2 `stub_special_cells`); the items are paid as usual, the chest costs nothing and spends no owned count.
- `tracker` is the attempt's `GoalTracker`. The service keeps a reference to it while the attempt is open. **Every call that reads or spends coins (`sync_attempt`, `end_attempt`, `use_hero_booster`) first takes `tracker.coins` as the current balance** (so a continue accepted on the tracker is never lost), and `use_hero_booster` sets `tracker.coins` back to the new balance.
- `end_attempt(outcome, finale_rockets)` (does nothing if no attempt is open):
  - Always: take `tracker.coins`; log the attempt (12.5); close the attempt; afterwards set `tracker.lives = lives()` and `tracker.coins = coins()`.
  - `"win"`: coins += `GoalTracker.win_coins(finale_rockets)`; `next_level` += 1; streak += 1 and a chest at 6 (IR-84); a fragment level (26, 30, 33, 35, 38, 40, 45, 50) adds 1 to `fragments("rat")` and at 8 the Rat is added to `restored()` (IR-85); winning level 25 starts 10 minutes of unlimited lives (IR-81); no life is lost.
  - `"fail"` (declined offer, or the 6th run-out; the caller has already called `tracker.decline_offer()`) and `"quit"` (also used by the launch recovery): one life lost (IR-60) unless the level is 25 or 50 or `unlimited_lives_active()`; streak = 0; `next_level` unchanged; no fragment banked (IR-58). If this takes lives to 0, `"lives_ran_out"` is logged (12.5).
  - The service ignores `tracker.lives`: lives are the save's, because only the save knows the clock and the unlimited lives.
- A continue's spend survives a killed app only if `sync_attempt()` ran after the accept (IR-38: "coins spent stay spent"). The UI calls it after each `accept_offer`.

### 12.3 Coins (IR-80)

```gdscript
func coins() -> int
func buy_all_lives() -> Dictionary    # {"ok": true} (150 coins -> lives 5) or {"ok": false, "reason": String, "message": String} (nothing changes). Refused with fewer than 150 coins: reason "not_enough_coins"; refused at 5 lives (IR-81): reason "already_full", message exactly "You already have 5 lives", no coins charged, not logged
```

A purchase with fewer coins than its price is refused and changes nothing. Refusals come back the same way as `start_attempt` (12.2): a Dictionary with `"ok": false` and a `"reason"` code; `buy_all_lives` adds `"message"`, the text the UI shows (IR-81: `"You already have 5 lives"` for reason `"already_full"`). A success is `{"ok": true}`. `buy_all_lives` reads `lives()` (with the clock) first, so lives that came back by time count. Prices: buy all lives 150; hero boosters 12.6; pre-level boosters 12.7; continues 300/500 are the tracker's (IR-37).

### 12.4 Lives (IR-81, IR-60)

```gdscript
func lives() -> int                      # brings the refill up to date using the clock, then returns 0..5
func unlimited_lives_active() -> bool    # true while clock() < the unlimited end time (the map badge)
```

- State: `lives` and `refill_started_at` (0 = no countdown running; set when lives drop below 5). `lives()`: if `lives < 5`, the countdown runs and `clock() >= refill_started_at`: `n = (clock() - refill_started_at) / 1200`; `lives = min(5, lives + n)`; at 5 the countdown stops, else `refill_started_at += n * 1200`. If `clock() < refill_started_at` nothing happens (a life is never taken away).
- A loss at 5 lives starts the countdown at `clock()`; a loss with the countdown running leaves it alone. `buy_all_lives` sets lives 5 and stops the countdown.
- Winning level 25 sets the unlimited end time `U = clock() + 600` and drops a running countdown (`refill_started_at = 0`, not resumed). While `clock() < U` no life comes back. When `clock() >= U` and `lives < 5` with no countdown running, a fresh countdown starts at `U` (not at the time the game is opened), so a game closed through `U` counts from `U`: `lives()` uses `refill_started_at = U` and the usual formula. At 5 lives when they end, no countdown starts. A failed 25 sets nothing (IR-81, owner 28 Nov 2026). A loss while unlimited lives run costs no life, so it starts no countdown.

### 12.5 Logs (IR-86)

```gdscript
func attempt_log() -> Array   # in order; each entry {"level": int, "won": bool, "quit": bool, "first_try": bool}
func life_log() -> Array      # in order; Strings "lives_ran_out" (a fail or quit took lives to 0) and "lives_bought" (buy_all_lives succeeded)
```

Entries are added only when an attempt ends (or at the launch recovery). A continue adds none. Both logs are saved.

### 12.6 Hero boosters (IR-82; REVISED 5 Dec 2026, OQ-146: ONE free use per booster, in its tutorial level only)

```gdscript
func hero_unlocked(booster: String) -> bool          # "hoof_tap", "tail_slam", "peach_toss", "feather_fan"
func hero_free_available(booster: String) -> bool    # NEW: true while the booster's one free use is available in the attempt in progress
func use_hero_booster(booster: String) -> bool       # free use if available, else pays the price; false (nothing changes) when locked or unaffordable
```

Unlock level (= tutorial level) / price: Hoof Tap 11 / 100, Tail Slam 23 / 200, Peach Toss 29 / 150, Feather Fan 36 / 100. `start_attempt(level, ...)` unlocks every booster whose level is <= `level` and not unlocked yet.

The free use (session-only state held by the SaveService object, NEVER written to the file, never a count):
- `hero_free_available(b)` is true only when ALL hold: `b` is unlocked, an attempt is open, the open attempt's level equals `b`'s tutorial level (11, 23, 29, 36), and the free use has not been spent. With no attempt open, or on any other level: false. Unknown name: false.
- `use_hero_booster(b)`: if `hero_free_available(b)` -> mark it spent, take no coins, return true (even with 0 coins). Otherwise the paid path: locked -> false; coins < price -> false (nothing changes, free use untouched); else take the price (from `tracker.coins` first, then set it back, as 12.2) and return true.
- It stays spent across `end_attempt("fail")` / `end_attempt("quit")` and the retry that follows (same SaveService object). A retry with it unspent still has it. A new SaveService object (game closed and opened) has it again, whatever the file says.
- `end_attempt("win", ...)` of the tutorial level discards it (unused or not): nothing carries to a later level, and a later level is never its tutorial level anyway.
- `cancel_attempt()` (IR-88) restores the flag to what it was before that start: a use spent by the cancelled attempt is available again; a use spent in an earlier real attempt stays spent.
- Nothing about it is in the file: no key containing "free", and no hero count (an old `"boosters"` dictionary of numbers loads without error, the numbers are dropped, the unlocks kept, and the next write holds no count). `hero_free_uses` and the `hero_free` debug key stay REMOVED.
- The effect is BoosterService's job; this call only does the accounting.

### 12.7 Pre-level boosters (IR-83; REWRITTEN for OQ-135, 4 Dec 2026: three separate items, 150 coins each unless owned, none free)

```gdscript
func pre_boosters_unlocked() -> bool                 # true once a start of level >= 16 happened
func pre_owned(item: String) -> int                 # "rocket", "crane" or "firecracker": the owned count (0 in the MVP; spent before coins at attempt start). NEW (OQ-135). Replaces pre_free_uses, which is removed. Any other name: 0
```

The save keeps the owned count per item and writes it with the rest. A new save has 0 for every item. An old save with free uses (`"pre_boosters": {"rocket_crane": n, "firecracker": n}`) loads without error: the old free uses are dropped, owned counts start at 0, the rest is kept (OQ-136 c, owner decision, 5 Dec 2026). An unlisted item name gives 0.

### 12.8 Streak, chest, fragments, story beats (IR-84, IR-85, IR-87)

```gdscript
func streak() -> int
func chest_waiting() -> bool          # true after the 6th win in a row (not after level 50); cleared by the next start_attempt
func fragments(guardian: String) -> int   # "rat"
func restored() -> Array              # Strings, e.g. ["rat"]
func should_play_story_beat(level: int) -> bool   # true when the level has a beat (1, 15, 17, 20, 25, 30, 35, 40, 45, 50) and it is not marked seen
func mark_story_beat_seen(level: int) -> void     # the UI calls it when the beat was shown or skipped; saved
func seen_story_beats() -> Array      # ints, ascending
```

Starting an attempt never marks a beat seen by itself (the UI marks it).

### 12.9 Test seam (not for game code)

```gdscript
func debug_set(values: Dictionary) -> void   # sets the listed fields and writes the save; an unknown key is an error (push_error)
```

Keys: `next_level` int, `coins` int, `lives` int (when `lives < 5` and `refill_started_at` is not given, the countdown starts at `clock()`), `refill_started_at` int (unix seconds), `unlimited_until` int (unix seconds), `streak` int, `chest_waiting` bool, `fragments_rat` int (does not add to `restored`; give `restored` too), `restored` Array, `hero_unlocked` Array of booster names (`hero_free` is REMOVED, OQ-146), `pre_unlocked` bool, `pre_owned` Dictionary `"rocket"` / `"crane"` / `"firecracker"` -> int (owned counts; replaces `pre_free`, which is removed), `seen_beats` Array of ints. Setting `next_level` unlocks nothing and marks no level as tried (so the first start of that level has `first_try` true).

### 12.10 Not tested (spec "Not yet specified")

An attempt killed while unlimited lives ran, with the next launch after they ran out (IR-38); when a beat plays relative to its level (IR-87). (Settled and now tested: the countdown during unlimited lives and buying all 5 at 5 lives, IR-81; a pre-level booster on a chest board, IR-83/84; an unreadable save, IR-78; fragments by level number, IR-85.)

## 13. Grey-box logic (BoardSnapshot, AnimationSteps, BoardInput, LevelSession)

Tests: `tests/greybox/`. Pure logic, no scenes. `AnimationQueue` (tweens) is not tested.

- `BoardSnapshot` (static): `piece_grid(board)` -> `{cell: {kind, color, item}}` for cells with a piece or drop item; `look_at`; `obstacle_grid(board)` -> `{underlay, overlay, content}` (a multi-cell obstacle is ONE `content` entry keyed by its top-left cell); `apply_hit(obstacles, layer, cell, id, hp)` (hp 0 removes the layer; any cell of a multi-cell obstacle works); `apply_cleared(obstacles, cell, id)` (removes only a matching id); `content_key_at`. It copies: the real board is never changed.
- `AnimationSteps` (static): `build(events, before_grid, after_board)` -> steps in event order; `match` makes no step; a `wait` step precedes each `special_created` with `data.finale` (IR-16); `shrine_lit` -> `obstacle_cleared`; `win`/`fail` -> `outcome` then the final `sync` (the list always ends with `sync`); `new_piece_looks`, `apply_fall`, `total_duration`; durations SWAP 0.15, INVALID_SWAP 0.2, CLEAR 0.12, SPECIAL 0.25, BLAST 0.2, FINALE_GAP 0.15 (GDD).
- `BoardInput`: static `pixel_to_cell`, `cell_center`, `is_adjacent`, `drag_neighbour` (threshold 0.4 cell, longer axis wins, exact diagonal = sideways); instance `press/move/release/cancel` return `{"action": none|select|deselect|swap|tap, ...}`. Clicking a special with nothing selected is a `tap` (IR-02); only cells with a piece or drop item can be selected; a drag swaps once.
- `LevelSession.new(level_path, save)`: states `not_started/playing/offer/won/retry`; `start(opts)`, `swap`, `tap`, `offer_price`, `can_accept_offer`, `offer_message` ("you have less than N coins", IR-37), `accept_offer`, `decline_offer`, `retry`, `retry_choices`, `buy_lives`, HUD readers (`moves_left`, `coins`, `lives`, `goal_rows`, `board`, `level_id`), `win_coins`, `finale_rockets`. Tested against IR-37, IR-56, IR-57, IR-58/71, IR-60, IR-80, IR-81. Tests use `SaveService.debug_set`, a scratch save under `user://` and `tests/level_loader/fixtures/level_fixture_012.json` (a derived scratch level is written under `user://` for the win tests).

## 14. Owner decisions of 28 Nov 2026 (one board build, refill colours, debug gate, debug moves) - NEW API

None of these change a rule in `spec/interaction_rules.md` (IR-77 still places pre-level specials on the finished starting board).

### 14.1 One board build (tests: `tests/save_service/test_bind_tracker.gd`, `tests/greybox/test_level_session_one_build.gd`)

```gdscript
# SaveService
func start_attempt(level: int, tracker: GoalTracker = null, pre_boosters: Array = []) -> Dictionary
func bind_tracker(tracker: GoalTracker) -> void   # keeps the reference (as start_attempt did) and sets tracker.lives = lives(), tracker.coins = coins()
# LevelLoader
static var build_count: int = 0   # +1 each time a board is built (load_level, and so load_file and retry); tests reset it to 0
# LevelSession
func start(options: Dictionary = {}) -> bool   # options also take "pre_boosters": Array (stripped before LevelLoader sees them); retry() takes the same
```

- `start_attempt` with `tracker == null` does everything in 12.2 (accept or refuse, unlock, pay the booster, use the chest, mark the attempt open, return `pre_specials`) except the two `tracker.*` assignments. Existing calls that pass a tracker behave exactly as before (the tracker is bound at once, as if `bind_tracker` followed).
- `bind_tracker` may be called any time while an attempt is open; `sync_attempt` / `end_attempt` take coins from the bound tracker as in 12.2. With none bound they use the save's own coins.
- LevelSession order in `start` and `retry`: read the level id from the file, `save.start_attempt(id, null, pre_boosters)`; if refused, build NOTHING (`build_count` stays 0; state RETRY; `level_id()` still returns the id so the retry screen works; after `buy_lives()` a `retry()` works); else `LevelLoader` builds the board ONCE with `{"seed", "pre_specials": result.pre_specials}` plus the caller's options; then `save.bind_tracker(attempt.tracker)`. The board must equal what `LevelLoader.load_file(path, {"seed": n, "pre_specials": [...]})` gives (compare `BoardSnapshot.piece_grid`).

### 14.2 Refill events carry colours (tests: `tests/match_resolver/test_refill_colors.gd`, `tests/greybox/test_animation_steps.gd`)

- The `refill` event gets `data.colors: Array` of Strings, **parallel to `cells`**: each new piece's final colour (the real one chosen when it came to rest, never the `~new` stand-in). Refilled pieces are always `plain`. Nothing else about the event changes.
- The colours stay on the event even if a later blast destroys those pieces (Firecracker blast 2).
- `AnimationSteps.new_piece_looks`: a refill cell's look = `{"kind": "plain", "color": data.colors[i], "item": ""}` when `data.colors.size() == cells.size()`; otherwise the old behaviour (final board look, match colour, else `UNKNOWN_LOOK`). `shuffle` events are unchanged.

### 14.3 Debug gate and debug shortcuts (tests: `tests/greybox/test_debug_gate.gd`)

```gdscript
# src/game/debug_gate.gd
class_name DebugGate
static func enabled(is_debug: bool = OS.is_debug_build()) -> bool   # returns is_debug
# LevelSession
var debug_enabled: bool = DebugGate.enabled()      # tests set it; the grey box leaves the default
func debug_jump_to_level(level: int) -> bool       # gate on and 1 <= level <= 50: save.debug_set({"next_level": level}), true. Else false, nothing touched
func debug_play_again(options: Dictionary = {}) -> bool   # gate on: moves the save to this level (debug_set next_level) and start(options). Gate off: false, nothing changes
```

- The grey box's `_dev_make_level_playable` becomes `session.debug_jump_to_level(id)` and "Play again" becomes `session.debug_play_again()`; with the gate off both do nothing and the buttons should be hidden.
- Only the gate matters; `OS.is_debug_build()` itself is not tested.

### 14.4 Debug "moves" override (tests: `tests/greybox/test_debug_gate.gd`)

```gdscript
# LevelSession
var debug_moves: int = 0                 # 0 = off
func set_debug_moves(n: int) -> void     # n <= 0 stores 0 (off)
```

- On `start` and `retry` (after the board is built), if `debug_enabled and debug_moves > 0` the board's `moves` is set to `debug_moves`. The gate is checked when the attempt starts. Setting it during an attempt changes only the NEXT start or retry. It stays until set to 0.
- Nothing else changes: continues add +5 (IR-37), prices 300 then 500, a decline costs one life (IR-60), 0 lives still blocks retry (IR-81).

## 15. Level tools and the cancelled attempt (IR-88, validator, bot) - NEW API

### 15.1 Cancelled attempt (tests: `tests/save_service/test_cancel_attempt_ir88.gd`, `tests/greybox/test_level_session_cancel_ir88.gd`)

```gdscript
# SaveService
func cancel_attempt() -> void   # undoes the open attempt; a no-op when none is open
# LevelSession._begin: when the build returns null, call _save.cancel_attempt() instead of end_attempt("quit")
```

- `cancel_attempt` leaves the save as it was before `start_attempt` for: lives (and no `lives_ran_out`), the level is NOT tried (the next start is `first_try` again), streak, `attempt_log()` (no entry), `life_log()`, `next_level()`; the open-attempt mark is cleared (a later `end_attempt` does nothing, the next launch runs no IR-38 recovery). Works whether `start_attempt` got a tracker or `null`.
- NOT tested (OQ-97 open): giving back a pre-level booster or chest, hero unlocks, the screen after.
- LevelSession: a failed build leaves `state == NOT_STARTED` (never RETRY or OFFER), `last_error != ""`, `attempt == null`, and the save as above. Fixture `tests/greybox/fixtures/level_fixture_bad_012.json` has id 12 and `moves: 0`: `LevelLoader.validate` rejects it, but `LevelLoader.load_file` does not validate today. So for this to count as "the build returns null", the build path must reject it: either `LevelLoader.load_file`/`load_level` validates and returns null, or `LevelSession._begin` calls `LevelLoader.validate` and treats errors as a failed build (then `last_error` carries them). The good fixture must still build.

### 15.2 Level validator (tests: `tests/validate_level/test_level_file_check.gd`)

```gdscript
# tools/validate_level/level_file_check.gd
class_name LevelFileCheck
static func check(path: String) -> Array[String]   # [] = pass; one String per failed check
```

- Fails (one string each): file missing, not JSON, JSON not an object, file name not `level_NNN.json`, NNN != the level id (message names both numbers), and every string `LevelLoader.validate(level, NNN)` returns (the real validator; it may prefix text, tests only look for the original text inside). A level that fails two ways returns more strings than one that fails one way.
- Paths may be `res://`, `user://` or absolute.
- CLI `tools/validate_level/validate_level.gd` (`extends SceneTree`): `-- <level path>`; prints one line per failed check; `quit(0)` on pass, `quit(1)` on fail or a missing file. The test runs it with `OS.execute($GODOT_BIN, ["--headless","--path",<root>,"-s",CLI,"--",<abs path>])` and is pending when `GODOT_BIN` is not set.

### 15.3 Level bot (tests: `tests/level_bot/test_bot_runner.gd`)

```gdscript
# tools/level_bot/bot_runner.gd
class_name LevelBot
static func play_once(path: String, seed: int) -> Dictionary   # {"won", "moves_used", "moves_left", "goal_progress"}
static func run(path: String, runs: int, seed: int) -> Dictionary
static func choose_move(attempt: LevelAttempt, rng: RandomNumberGenerator) -> Dictionary
```

- `play_once`: `LevelLoader.load_file(path, {"seed": seed})` (exactly one build, `LevelLoader.build_count` +1), then moves with `MatchResolver` (swap or tap) until a win or the first run-out; it never accepts a continue (moves_used never above the level's moves), never calls SaveService or boosters, writes no file. `moves_used + moves_left == level.moves`. `goal_progress` in 0..1 (sum of goal units done / sum of goal units total, via `GoalTracker.goal_units_done/total`); `== 1.0` exactly on a win and `< 1.0` on a loss. Same path + seed = the same dictionary.
- `run`: `{"level": int, "tier": String, "runs": int, "seed": int, "wins": int, "win_rate": float (wins/runs), "avg_moves_left_on_win": float (0.0 with no wins), "avg_goal_progress_on_fail": float (0.0 with no fails), "results": Array}`; `results[i] == play_once(path, seed + i)`. Same args = identical dictionary.
- `choose_move`: returns `{"action": "swap", "from": Vector2i, "to": Vector2i}` or `{"action": "tap", "cell": Vector2i}`. It never changes the board. The move is always accepted by `MatchResolver` (no `invalid_swap`, one move used). Greedy order: a move that finishes a goal, then one that creates a special, then a plain match; ties by `rng`. Not tested: the exact weights between goal progress and specials, and when a tap is chosen.
- CLI `tools/level_bot/level_bot.gd` (`extends SceneTree`): `-- <level path> --runs N --seed S [--out path]`; writes the `run()` dictionary as JSON to `--out` (default `reports/balance/level_NNN_bot.json`); exit 0. The test runs it with `--out` under `user://` and is pending when `GODOT_BIN` is not set.

Note for 15.1 / 15.2: the shared fixture `level_fixture_012.json` is NOT a validator-clean level (OB06 debuts at level 13, IR-67), and existing session tests build it. So `LevelSession`/`LevelLoader` must not reject a level for every `validate` error; the cancel test only needs the build to fail for `moves: 0` (IR-68) while the old fixture still builds. LevelFileCheck tests use `LevelFixtures.valid(12)`, which the real validator accepts.

## 16. Full IR-88 restore, bot golden / speed, several levels at once - NEW API

### 16.1 Cancelled attempt restores the whole save (tests: `tests/save_service/test_cancel_restore_ir88.gd`)

`SaveService.cancel_attempt()` (15.1) now also gives back everything the start did (OQ-97 A): every chosen pre-level item: each owned count spent and all the coins paid (the next attempt charges again; OQ-135 e); a streak chest used by the start is waiting again (and goes onto the next board that builds, IR-77); hero boosters (11, 23, 29, 36) and pre-level boosters (16) unlocked by that start are locked again (they unlock on the next real start). The save file on disk is rewritten too (closing the app after a cancel changes nothing). The current full-snapshot restore may already pass these.

### 16.2 LevelSession after a failed build (tests: `tests/greybox/test_level_session_cancel_restore_ir88.gd`)

```gdscript
# LevelSession
var notice: String = ""   # the player-facing message; "" normally
```

- After a failed build in `_begin`, `notice == "This level couldn't be loaded"` exactly (capital T, straight apostrophe, no full stop). `last_error` keeps the technical text and is never equal to the notice.
- `notice` is cleared (`""`) at the start of every `start` / `retry` and stays `""` after a successful one. A refusal by the save (0 lives, IR-81) does not set this message.
- State after a failed build follows "the screen they started from": `NOT_STARTED` from a fresh `start()`; `RETRY` when started through `retry()` from the retry screen (a failed retry leaves `state == RETRY`, lives and `attempt_log()` unchanged, and `retry()` works again once the file is fixed). Today `_begin` forces `NOT_STARTED`, so the retry case needs the old state remembered before the start.
- `retry()` after the file was overwritten with a broken level must hit the build failure path (LevelLoader.retry re-reads `source_path`).

### 16.3 Bot results unchanged by the speed-up (tests: `tests/level_bot/test_bot_golden_speed.gd`)

- Golden file `tests/level_bot/fixtures/golden_fixture_012_runs5_seed1.json` was recorded from the bot BEFORE any speed-up (`level_bot.gd -- level_fixture_012.json --runs 5 --seed 1`). `LevelBot.run(fixture, 5, 1)` must equal it exactly (full dict, per-run results; compared after a JSON round trip) and so must `play_once(fixture, 1 + i)` for each run. So the same RNG draws in the same order: the speed-up may not change how many `rng.randi()` / `randf()` calls `choose_move` makes or the board's refill seeds.
- Speed: average seconds per bot move (time of `play_once` over seeds 1-6 on the fixture divided by the sum of `moves_used`) must be under 0.10 s (target 0.05 s; the test prints the figure). No new API: `moves_used` is used.

### 16.4 Several levels (tests: `tests/level_bot/test_bot_many.gd`)

```gdscript
# LevelBot (tools/level_bot/bot_runner.gd)
static func level_paths(range_text: String, dir: String = "res://levels") -> Array[String]
static func run_many(paths: Array[String], runs: int, seed: int, jobs: int) -> Array[Dictionary]
```

- `level_paths("1-5")` = `dir/level_001.json` .. `level_005.json` in order; `"7"` = one path; text that is empty or not `N` or `N-M` (`"abc"`, `"1-x"`, `"1-2-3"`, `"-"`) = `[]`. It does not check that the files exist.
- `run_many`: one `run()` dictionary per path, in path order, every level with the SAME seed (not offset by level). The result is identical whatever `jobs` is (1, 2, 8): compared as JSON text. A path that cannot be played gives a dictionary with a non-empty `"error"` String (in its place, the other levels still run). `[]` paths gives `[]`.
- CLI `level_bot.gd -- --levels 1-5 --jobs 5 [--dir path] [--runs N] [--seed S] [--out dir]`: writes `level_NNN_bot.json` per level (into `reports/balance/`, or into the `--out` directory), prints one summary line per level starting `level N ` (the existing single-level line format). Exit code: 1 when any level in the range cannot be played (the other levels still run and still write their reports); 0 only when every level ran. The single-level form `-- <path> ...` keeps working.
- Fixtures: `tests/level_bot/fixtures/level_001.json` .. `level_003.json` are copies of `level_fixture_012.json` with their own ids.

## 17. Hoof Tap in a level (IR-90, OQ-102..OQ-106 Option A, provisional) - NEW API

Tests: `tests/greybox/test_level_session_hoof_tap_ir90.gd`. Everything is on `LevelSession` (src/game/level_session.gd); the scene only calls these and plays the returned events. Pure logic, no awaits.

```gdscript
# LevelSession
func hero_booster_state(booster: String) -> Dictionary   # {"unlocked": bool, "price": int, "armed": bool, "usable": bool, "free": bool}   # exactly these 5 keys; NO count (OQ-146 revised)
func arm_hero_booster(booster: String) -> bool           # the button tap; true = now armed
func cancel_hero_booster() -> void                       # second tap on the button, or a tap on a non-cell area; always safe
func armed_hero_booster() -> String                      # "" when nothing is armed, else "hoof_tap"
func use_hero_booster(cell: Vector2i) -> Dictionary      # {"ok": bool, "reason": String, "events": Array[BoardEvent]}
func set_busy(value: bool) -> void                       # the scene sets true while a move's events play, false when settled
```

- `hero_booster_state("hoof_tap")` works with or without an attempt (reads the SaveService). `unlocked` comes from `SaveService.hero_unlocked`; `price` is 100 always (what a paid use costs; it stays 100 while `free` is true); `free` = `SaveService.hero_free_available(booster)` (the button shows "free" while true, otherwise the price; with no attempt open it is false); `armed` is true while armed; `usable` = unlocked AND state PLAYING AND not busy (it does NOT depend on coins: arming with 90 coins works).
- `arm_hero_booster`: free, no events. False (nothing armed) when locked, state is not PLAYING (not_started, offer, won, retry) or busy. Only "hoof_tap" is specified.
- `cancel_hero_booster`: disarms; nothing spent; no-op when not armed.
- `use_hero_booster(cell)` (the cell tap):
  - Not armed -> `{"ok": false, "reason": "not_armed", "events": []}`; nothing changes (a locked booster can never be armed, so this is also the locked refusal).
  - State not PLAYING -> reason `"not_playing"`; busy -> reason `"busy"`; nothing changes. (Arming is already refused in those states, so these only arise when the state changed after arming; any armed button is disarmed.)
  - Cell not a playable cell of the board (a hole, or outside the grid) -> reason `"non_playable_cell"`, nothing spent, board unchanged, and the button is DISARMED (OQ-104 A).
  - Then `SaveService.use_hero_booster("hoof_tap")` (the one free use in level 11 while available: no coins and not refused at 0 coins, else 100 coins; taken from `tracker.coins`; sets `tracker.coins` back, 12.2 / 12.6). Refused -> reason `"not_enough_coins"`, events `[]`, board and moves untouched, button stays ARMED (OQ-103 A).
  - Accepted -> disarm, `BoosterService.hoof_tap(board, cell)`, return `{"ok": true, "reason": "", "events": <its events>}`. Then, like `swap`/`tap`: if the last event is `win`, append `MatchResolver.fire_finale`, set `finale_rockets`, `win_coins`, call `end_attempt("win", ...)`, state WON (coins afterwards: coins before the use - cost + 20 + 5 x moves, cost 0 for the free use, else 100). A booster never produces a `fail` (IR-62), so no OFFER/RETRY transition.
  - `ok` false always comes with `events == []`.
- `set_busy(true)` disarms an armed button (OQ-105 A). While armed, `swap` and `tap` return `[]` and use no move (OQ-105 A, ignored input).
- A cancelled start (IR-88) leaves Hoof Tap locked again and a free use it had spent available again (12.6); the state reads it (`unlocked` false, `free` false while locked).
- The free use is spent only when a tap on a playable cell goes through: arming, cancelling, a hole tap, a busy/not-playing refusal and a refused paid tap spend nothing (tests/greybox/test_level_session_hoof_tap_ir90.gd).
- A Hoof Tap on a special (28 Nov 2026, IR-36, OQ-106 B, OQ-107 B, OQ-108..110 A, OQ-111 A, OQ-112 B, OQ-113 A provisional) is tested in `tests/boosters/test_hoof_tap_special_ir36.gd` and, through the session, in this file (T8/T13 "OQ106_B", "OQ108_A"): see 10.10. `use_hero_booster` returns those events unchanged; a Rocket on the cell is a normal use (100 coins, or free if it is level 11's free use; no move; can win).
- NOT tested here: Tail Slam (section 20) / Peach Toss (section 24) flow in the level; Feather Fan flow, Option B variants, the scene's button visuals are not tested.

### 10.10 Booster on a special (IR-36, OQ-106 B; OQ-107 B; OQ-108..111 A; OQ-112 B; OQ-113 A) - NEW behaviour of `BoosterService.hoof_tap / tail_slam / peach_toss`

No new methods. Event order for `hoof_tap` on a special at C (no obstacle), nothing else changing:
1. `booster` (data.name, cell = C).
2. `clear` with `source == "booster"`, `cells == [C]` (the booster's own clear: the special is lifted off the board; any obstacle hit on C happens here, one hit to the top layer, OQ-109 A).
3. `fall`, `refill` (cascade matches do NOT resolve yet, IR-41).
4. The special fires from C as a set-off special (IR-41): Rocket `rocket_fire` (cell C, kind, cells), then its `clear`, `fall`, `refill`; Firecracker `blast`(index 1) with its `clear`, `fall`, `refill`, cascades, `blast`(index 2)...; Crane `crane_target`, `crane_takeoff` (cell C), `crane_landing`; Jade Orb (OQ-107 B, OQ-112 B, OQ-113 A provisional): NOT set off, but timed like a set-off special: step 2's booster `clear` removes the Orb's cell only (its one top-layer hit, never two), then `fall`, `refill` (cascades not yet), THEN `orb_fire` (`cell` = the Orb's cell; `color` = most common colour among the UNCOVERED PLAIN pieces of the REFILLED board, ties R,Y,B,G, IR-47; `cells` = those pieces; the piece now in the Orb's own cell is excluded from both the count and the clear, and takes no second hit) with its `clear` (`source` `orb`), then that clear's `fall`, `refill`, cascades and `goal_done`/`win` as in step 5. Full order: booster, clear(booster), fall, refill, orb_fire, clear(orb), fall, refill, cascades. The count is on the board AFTER the first fall/refill, so a piece that falls or is refilled in can change the colour (tested with the new piece fixed as Y or R). No uncovered plain piece on the refilled board (OQ-111 A): `orb_fire` is STILL sent, with `color == ""` and `cells == []`, no orb `clear`; the Orb is gone, Rockets/other specials are not fired, the use goes through. A board with no plain piece before the fall but one after is counted normally. An Orb set off by another special (not a booster) is still removed with no `orb_fire` (IR-41). Moves never change.
5. Further set-off specials, lowest then left-most (IR-41); then cascades, `goal_done` as usual (right after the event that reached a count), and `win` last if the goals are done.
- Covered special (moss etc.): same, OQ-108 A. The cell takes the booster's hit AND the special's own hit (OQ-109 A): Rocket under moss hp 2 ends at 0. The Crane/Rocket etc. still fire.
- `tail_slam` and `peach_toss` set off every special they cover the same way (OQ-110 A); several lifted specials go on the shared waiting list.
- Moves never change; no `fail` event.


## 18. Level-start choice (IR-95, IR-83, IR-80; REWRITTEN for OQ-135, 4 Dec 2026; OQ-133 Option A, OQ-134 and OQ-136 are owner decisions, 5 Dec 2026; OQ-134 has no test) - NEW API

Tests: `tests/game/test_pre_level_choice_ir95.gd` (the module), `tests/greybox/test_level_session_pre_level_ir95.gd` (through LevelSession; uses SaveService 12.2 / 12.7 and 16.2). The grey-box start screen is a thin view over the module. Tests marked OQ133 / OQ136 wait on the owner; if another option is chosen those change, the rest stay.

The choice is three independent on/off items: `rocket`, `crane`, `firecracker`, in that order. There is no "none" option and no bundle: "nothing" is an empty selection. The selection is an Array of item names that the caller (the view) keeps and passes back in; the module keeps no state.

`src/game/pre_level_choice.gd`, `class_name PreLevelChoice`, `extends RefCounted`, ALL FUNCTIONS STATIC, no scenes, no writes to the save:

```
const ITEMS: Array[String] = ["rocket", "crane", "firecracker"]   # (not asserted by name; the tests use the literal list)
static func is_offered(level: int) -> bool                                                   # level >= 16
static func options(save: SaveService, level: int, selected: Array = []) -> Array[Dictionary]   # [] below 16, else 3 entries in ITEMS order
static func toggle(save: SaveService, level: int, selected: Array, name: String) -> Dictionary
static func preselected(save: SaveService, level: int) -> Array                              # OQ133 A: always []
```

- `options` entry: `{"name": String, "owned": int, "price": int, "price_label": String, "selected": bool, "refused": bool, "tappable": bool, "total": int}`.
  - `owned` = `save.pre_owned(name)` (0 in the MVP). `price` = 0 when `owned >= 1`, else 150 (`MetaRules.PRE_BOOSTER_PRICE`). There is no free first use at level 16, before or after the save has unlocked anything.
  - `selected` = `selected.has(name)`. `total` = the running total of `selected`: 150 x the selected items not owned (same number in all three entries). `selected` may be in any order; unknown names in it are not tested.
  - `refused` = the item is off and switching it on would take the total above `save.coins()` (`total + price > coins`). An item that is on is never refused.
  - OQ133 A: `tappable` is always true (never greyed out); `price_label` is `"Free"` when `owned >= 1`, else `"150 coins"` (price from MetaRules, not typed twice). In the MVP every label reads "150 coins".
- `toggle(save, level, selected, name)` flips one item and returns `{"ok": bool, "selected": Array, "pre_boosters": Array, "total": int, "message": String}`. It only checks; it changes nothing in the save (the attempt start charges, IR-83).
  - Item on -> off: ok true, the item removed, message "".
  - Item off -> on and `total + price <= coins`: ok true, the item added, message "".
  - Item off -> on and `total + price > coins`: ok false, `selected` unchanged, message `"you have less than N coins"` (exact text, no full stop) where N is the total the pick would reach (OQ-136 d, Option A: 150, 300 or 450 with nothing owned).
  - Level < 16 or a name that is not one of the three items (`"none"`, `"rocket_crane"`, `"banana"`, `""`): ok false, `selected` unchanged, message "".
  - `selected` in the result is always in the order `rocket`, `crane`, `firecracker`. `pre_boosters` equals `selected` (pass it as `LevelSession.start({"pre_boosters": ...})` / `retry(...)`; `SaveService.start_attempt` accepts exactly what `toggle` accepted). `total` is the running total of the result's `selected`.
- `preselected` returns `[]` every time the screen opens, retries included (OQ133 A).
- A retry offers the choice again: `options` reads the save each time, so a spent owned item reads "150 coins" (owned 0).
- Through LevelSession no new API: `start` / `retry` with `"pre_boosters"` as in 12.2 / 14 (an Array of item names; `[]` or no key for nothing).
- NOT tested: the scene, the pop-up limit (OQ-134), greyed-out visuals, unknown names inside `selected`.

## 19. Paper-screen lantern OB08 (IR-74, and its lines in IR-35, IR-36, IR-49, IR-61, IR-91, IR-93) - NEW API

Tests: `tests/obstacles/test_ob08_paper_screen_lantern_ir74.gd`, `test_IR91_paper_screen_lantern_*` in `tests/match_resolver/test_crane_firecracker_ir91.gd`. Helper `BB.add_lantern(board, x, y, hp, color)` = `add_content("OB08", x, y, hp)` + `set_content_color(x, y, color)`.

- **Behaviour script** `src/obstacles/ob08_paper_screen_lantern.gd`, registered in `ObstacleRegistry`.
- **Open lantern = `add_content("OB08", x, y, 0)`.** An OB08 content with hp 0 is valid and stays on the board: `content_id` `"OB08"`, `content_hp` 0, `content_color` kept, its cell holds no piece and blocks falling, until it is lit. A screen reaching hp 0 never removes the lantern by itself (no `obstacle_cleared`).
- **New event `lantern_lit`:** `cell` = the lantern's cell, `color` = its colour. Emitted once per lantern in the resolve that lights it; at that moment the lantern is removed (`content_id` `""`) and its cell fills by normal falling. For a match that lights it: `clear`, `lantern_lit`, (`goal_done`), `fall`, `refill`. For a Crane combo landing: before the first `blast` / `rocket_fire`.
- **GoalTracker:** `lantern_lit` = +1 to every non-fragment `"OB08"` goal; `obstacle_cleared` must NOT also be emitted for OB08 (no double count). `goal_done` follows at index `i + 1` (10.9).
- **Hits:** a match with a piece orthogonally next to a closed lantern = one screen hit (any colour; lights it too if it took the last hit and is the lantern's colour). A special / combo / booster covering a closed lantern = one screen hit, never lights in that same special (Firecracker's two blasts = one special). On an open lantern: a match of its colour touching it, any special, combo, Orb + Orb or booster hit lights it; other-colour matches and the Feather Fan do nothing.
- **Crane:** landing on a closed lantern = one screen hit; on an open one = lit. Hits left of an OB08 goal = sum of screen hp + 1 per unlit lantern; an open lantern (hp 0) is still an unfinished goal target; a removed lantern is never a target.

## 20. Tail Slam in a level (IR-97, OQ-147 A) - NEW API

Tests: `tests/greybox/test_level_session_tail_slam_ir97.gd`. No new method names: `LevelSession.arm_hero_booster`, `cancel_hero_booster`, `armed_hero_booster`, `use_hero_booster(cell)`, `hero_booster_state` must accept `"tail_slam"` as they accept `"hoof_tap"` (IR-90, section 17).
- `arm_hero_booster("tail_slam")` true when unlocked, PLAYING and not busy. Arming one hero booster disarms the other (default (a)); nothing spent.
- `use_hero_booster(cell)` runs the ARMED booster: `BoosterService.tail_slam(board, cell)` (already correct) for `"tail_slam"`. Same refusal reasons as Hoof Tap (`not_playing`, `busy`, `not_armed`, `non_playable_cell` disarms, `not_enough_coins` stays armed). The first event is `booster` with `data.name == "tail_slam"` and `cells` = the covered playable cells.
- `hero_booster_state("tail_slam")`: `price` 200 (`MetaRules.HERO_BOOSTERS`), `free` true only in level 23 until spent (`SaveService.hero_free_available` / `use_hero_booster` already do this); same 5 keys.
- Use the booster's own price in `HERO_PRICE` (today `LevelSession.HERO_PRICE` is 100 and the state's `price` is hard-coded): read it from `MetaRules.HERO_BOOSTERS[booster].price`.

## 21. Story beats (IR-98, IR-87 changed 5 Dec 2026) - NEW API

Tests: `tests/story/test_story_player_ir98.gd`, `tests/greybox/test_level_session_story_beats_ir87.gd`.
- **Data file** `res://data/story/beat_NNN.json` (NNN 3 digits), files for 1, 15, 17, 20, 25 now:
  `{"level": 15, "delivered_as": "comic"|"card"|"dialogue"|"poster", "panels": [{"text": "..."}, ...]}`. Beat 1: comic, 4 panels (GDD lines; panel 1 contains "Our forest is fading!", panel 4 contains "The Jade Temple is upriver. We go now!"). 25: poster, 1 panel starting "Jade Temple. Proboscis Monkey". 15 and 20: card. 17: dialogue. No `beat_016.json`.
- **`src/story/story_player.gd`**, `class_name StoryPlayer extends RefCounted`:
  `func _init(level: int, save: SaveService)` (loads the file), `is_loaded() -> bool` (false for a level with no file), `level() -> int`, `delivered_as() -> String`, `panel_count() -> int`, `current_index() -> int`, `current_text() -> String`, `is_open() -> bool` (true after a successful load until closed), `tap()` (next panel; after the last one closes and calls `save.mark_story_beat_seen(level)`), `skip()` (closes at once and marks seen). A missing file: `is_loaded()` false, `is_open()` false, nothing marked.
- **`MetaRules.story_moment(level: int) -> String`**: `"before_board"` for 1 and 15; `"after_play"` for 17, 20, 30, 35, 40, 45; `"after_win"` for 25 and 50; `""` otherwise.
- **`LevelSession.story_beat_due(moment: String) -> int`**: the beat level to play now, else 0. Pure query, marks nothing. Uses the level id from the file (works before `start`), `MetaRules.story_moment`, and `save.should_play_story_beat`. `"before_board"`: due before the board is built (any state but it must be asked before start; after start it returns 0). `"after_play"`: only while the board exists and state is PLAYING. `"after_win"`: only when state is WON (finale fired, saved; i.e. before the result screen); never after a fail, quit, kill or failed build.
- **`LevelSession.play_story_beat(moment: String) -> int`**: if `story_beat_due(moment)` is non-zero, marks it seen (`save.mark_story_beat_seen`) and returns the level, else returns 0 and changes nothing. Adds no coins, uses no move.

## 22. Specials have no colour (OQ-131, OQ-151 A, OQ-152 A; 5 Dec 2026) - CHANGED behaviour

Tests: IR-03, IR-50, IR-21, IR-17, IR-41, IR-48, IR-54, IR-55, IR-92 in `tests/match_resolver/`; IR-69, IR-76, IR-77 in `tests/level_loader/`; `tests/levels/test_fixed_tile_colours_ir76.gd`.
- **Specials have colour `""`.** `get_color(x, y)` is `""` for a Rocket, Firecracker, Crane and Orb wherever it came from (made by a match, `fixed_tiles`, pre-level or chest placement, converted by the Orb). The `special_created` event reports `color == ""`. `BoardModel.set_piece(kind, "R")` for a special is still allowed (tests label specials with a colour letter on purpose): the code must ignore that colour.
- **Match finding skips every special** (`MatchFinder.match_color` returns `""` for `rocket_row`, `rocket_col`, `firecracker`, `crane`, `orb`, `drop`): a special breaks a line of 3 and a 2x2; no special is lifted or fired by a match; the "lifted special counts for a shrine" rule is gone. `would_match` (refills) follows the same rule.
- **Still true:** a swapped special that is next to a match the swap's plain piece makes is lifted (IR-39) and fires after the fall and refill.
- **Covered specials** are set off only by a special or booster (IR-54); an adjacent match only hits the moss.
- **LevelLoader:** no seeded colour draw for a pinned special; `fixed_tiles` and `pre_specials` specials carry no colour; the "3 matching swaps" check runs before pre-special placement and is not repeated (the loader never re-draws after placing).
- **Validator (OQ-151 A):** a `"color"` key on a `line_h`, `line_v`, `firecracker`, `crane` or `orb` tile is an `IR-76` error, any value.
- Not covered by an IR, left alone: `tests/greybox/test_theme_art_slots.gd` still tests "colour layer + badge" art for specials (one asset per special is a presentation change for godot-engineer; no rule text).

## 23. Crane bump (IR-96, OQ-137..OQ-144 Option A; 5 Dec 2026) - NEW API

Tests: `tests/match_resolver/test_crane_bump_ir96.gd`. Entry point stays `MatchResolver.swap(board, from, to)`; no new function, no new parameter.
- **One new event type `crane_bump`**, one per bumped Crane: `cells = [from_cell, own_cell]` (`from_cell` = the cell of the Crane that touched it, `own_cell` = the bumped Crane's cell), `cell = own_cell`, `data.step` = int (1 = touches the swapped Crane, 2 = the next...). Events come in step order, within a step lowest then left-most. The bump clears nothing and hits nothing (no `clear` event of its own).
- **Order:** `swap`, the swap's `match`/`clear` events (if any), all `crane_bump` events, then fall/refill only if the swapped Crane was lifted by a match, then the swapped Crane's `crane_target`, `crane_takeoff`, `crane_landing`, `fall`, `refill`, then each bumped Crane in waiting-list order (lowest, then left-most; NOT bump order) with its own target / take-off / landing and a `fall`, `refill` between flights, `win` or `fail` last. For Crane + Jade Orb: `crane_bump` comes before `orb_fire`, the bumped Crane flies after the last converted Crane. For Crane + Firecracker / Rocket: the combo finishes (all blasts / fire) before the bumped Crane flies.
- Only the two swapped cells are checked: a swapped Crane (read in the cell it sits in after the swap) bumps every uncovered Crane orthogonally next to it, repeating from each bumped Crane through the whole connected group; no wrap-around, no crossing holes, covered (moss) Cranes neither bumped nor carrying. Not a tap, fall, booster, or a Crane made by a match. In Crane + Crane the swapped pair never bump each other; only third Cranes do. A bumped Crane takes off from its own cell (`crane_takeoff.cell`), is lifted at the bump (no longer a Crane in the cell, so a piece that falls in is cleared at its take-off, IR-48), and a lifted Crane is never bumped twice.
- The bot needs no code for the bump (the test checks its source has no word "bump").

## 24. Peach Toss in a level (IR-99, OQ-153; IR-90 pointer; rules-keeper defaults (a) to (e)) - NEW / CHANGED API

Tests: `tests/boosters/test_peach_toss_ir99.gd` (BoosterService), `tests/greybox/test_level_session_peach_toss_ir99.gd` (LevelSession), the IR-53 diagonal dew cases in `tests/boosters/test_dew_boosters_ir53_ir36.gd` (no longer pending). Test helper: `dash(board, cell, line)` in `tests/helpers/goal_test_base.gd` (checks the signature, then calls).

### 24.1 BoosterService (CHANGED signature)

```gdscript
static func peach_toss(board: BoardModel, cell: Vector2i, line: String) -> Array[BoardEvent]
```
- `line` is one of 4 values: `"row"` (cells (x, cell.y)), `"col"` (cells (cell.x, y)), `"diag_down_right"` (the "\" diagonal: cells (cell.x+k, cell.y+k) for every k, negative too), `"diag_down_left"` (the "/" diagonal: cells (cell.x-k, cell.y+k)). Covered = every PLAYABLE cell of that line across the whole board (both ways to the edges); holes are skipped (not covered, no hit, no event) and cells beyond a hole are still covered. A corner's 1-cell diagonal is a normal use (default (d)).
- Each covered cell is hit as `_hit_cells` already does (drop items / fragments collected, one hit per cell, a multi-cell obstacle at most one hit per use, specials set off and fired lowest then left-most, settle, no move, no `fail`, can `win`). Dew: like a Rocket, the diagonal too (IR-53).
- First event `booster` (default (e)): `cell` = the TAPPED cell (not the line's first cell any more), `cells` = the covered cells, `data = {"name": "peach_toss", "line": <line>}`. Then `clear` (`source` `"booster"`) with the same cells, `fall`, `refill`, set-off specials, cascades.
- Unknown `line` -> returns `[]`, board unchanged.
- **Breaking change, old form removed:** `peach_toss(board, "row"/"col", index)` is gone. Callers updated in tests: `tests/boosters/test_hoof_tap_special_ir36.gd` (row 4 -> cell (0,4) "row"), `tests/goal_tracker/test_moves_counting.gd` (row 3 -> (6,3) "row"; row 4 -> (4,4) "row"), `tests/boosters/test_dew_boosters_ir53_ir36.gd` (row 2 -> (5,2) "row"). No game code or tool calls it (the level bot uses no boosters).

### 24.2 LevelSession (pop-up)

```gdscript
const HERO_BOOSTERS_IN_LEVEL = ["hoof_tap", "tail_slam", "peach_toss"]
func line_choice_cell() -> Vector2i        # the cell the pop-up is open over; Vector2i(-1, -1) when closed
func line_choices() -> Array               # ["row", "col", "diag_down_right", "diag_down_left"] (this order) while open, [] when closed
func pick_line(line: String) -> Dictionary # the use: {"ok": bool, "reason": String, "events": Array[BoardEvent]}
```
- `arm_hero_booster("peach_toss")`, `cancel_hero_booster`, `armed_hero_booster`, `hero_booster_state` as sections 17 / 20: price 150 (`MetaRules`), `free` only in level 29 until spent, same 5 keys. Arming any hero booster closes an open pop-up and disarms the others (default (a)); nothing spent.
- `use_hero_booster(cell)` with `"peach_toss"` armed and NO pop-up open:
  - same refusals as Hoof Tap first (`not_playing`, `busy`, `not_armed`; a hole or off-grid cell -> `non_playable_cell`, disarmed, no pop-up, OQ-104 A);
  - a playable cell -> opens the pop-up over it and returns `{"ok": false, "reason": "line_choice", "events": []}`. Nothing is spent, the save is not called, the free use stays, the board and moves are untouched, the booster stays armed.
- `use_hero_booster(any cell)` while the pop-up is OPEN (another cell, a hole, off the board) -> closes the pop-up, disarms, returns `{"ok": false, "reason": "line_choice_cancelled", "events": []}`; nothing else happens (no new pop-up; default (b)). `cancel_hero_booster()` (the button again) also closes it. While armed (pop-up open or not) `swap` / `tap` return `[]` and use no move (section 17).
- `pick_line(line)`:
  - no pop-up open -> `no_line_choice`, nothing changes;
  - state not PLAYING -> `not_playing`; busy -> `busy`; both close the pop-up and disarm, nothing spent;
  - `line` not one of the 4 values -> `bad_line`, nothing changes, pop-up stays open;
  - then `SaveService.use_hero_booster("peach_toss")` (free use on level 29 while available, else 150 from `tracker.coins`); refused -> `not_enough_coins`, events `[]`, pop-up STAYS open over the same cell and the booster stays armed (default (c));
  - accepted -> close the pop-up, disarm, `BoosterService.peach_toss(board, line_choice_cell, line)`, then the same win handling as `use_hero_booster` (`_after_move`: finale, `win_coins`, `end_attempt("win")`, state WON). `{"ok": true, "reason": "", "events": ...}`.
- `set_busy(true)` closes the pop-up and disarms (OQ-105 A).
- A cancelled start (IR-88) relocks Peach Toss and gives a spent free use back (SaveService already does this generically).


## 25. Drop items that enter during play (IR-75 second half, IR-102; 12 Dec 2026; provisional readings OQ-173) - NEW API

Tests: `tests/match_resolver/test_drop_items_entering_ir75.gd`, `tests/match_resolver/test_fragment_drop_item_enters_ir102.gd`; shared helpers `tests/helpers/drop_entry_base.gd`. Pure logic (BoardModel, MatchResolver, BoosterService, LevelLoader), no scenes.

```gdscript
# BoardModel
var stub_drop_columns: Array = []   # TEST SEAM. The column draws, consumed front to back. When a refill must bring in
                                    # items, for each owed item take the first entry that names a column that is
                                    # eligible in THIS refill (IR-75 "Where") and not already taken by an item of this
                                    # refill; entries that are not eligible are skipped. When the list is empty, draw
                                    # from board.rng among the eligible columns. BoardModel.copy() copies it.
# BoardEvent (new type)
"drop_enter"   # cell = the cell the item entered (the column's top playable cell), cells = [cell],
               # data = {"item": "OB11" | "fragment", "number": n}   (n = drop_spawned after it entered, IR-75 numbering).
               # Emitted right AFTER the `refill` event whose `cells` contain that cell. The cell holds
               # board.get_drop_item(x, y) == data.item, get_kind == "drop"; it replaces the new plain piece.
```
- Rules the tests assume (all IR-75 / IR-102): `drop_spawned` goes up by 1 per entry (the starting items count), never down, never above `drop_total`. Owed at a refill = min(`drop_max_on_board` - items on the board, `drop_total` - `drop_spawned`). An item enters only at the top playable cell of a column that gets a new piece in that refill (not under a bramble/moss/other stopper). The item entering is number `drop_spawned` + 1; it is `"fragment"` when that equals `drop_fragment_item`, else `"OB11"`. Two items in one refill: numbered left to right by column (OQ-173 (b)); fewer eligible columns than owed: as many enter as there are columns, the rest stay owed (OQ-173 (a)). It happens inside `MatchResolver.swap / tap / settle` and `BoosterService.*` settling, in the same call's events as the collection (the first refill after the collection), never in a later move.
- Event order for one settle step: `fall`, `collected`, `refill`, then `drop_enter` (after the refill that holds its cell). Checked by `_enter_follows_a_refill` in the helper.
- Collection by any route (bottom exit cell, Crane landing, Orb + Orb, hero boosters) is the same call to the same code, so the replacement logic belongs next to `BoardGravity.collect_drop`/the refill, not to each route.
- `LevelLoader.retry(attempt, options)` and `load_level` start with `drop_spawned` = the starting items placed (already so today); a continue accepted changes nothing.
- Tests use `board.goals`/`GoalTracker` as in the other resolver tests (`goal_units_done`, `is_goal_done`, `win` event).

## 26. Feather Fan in a level (IR-101; flow provisional OQ-170, OQ-171, OQ-172; 12 Dec 2026) - NEW API

Tests: `tests/greybox/test_level_session_feather_fan_ir101.gd`.

```gdscript
# LevelSession
func use_feather_fan() -> Dictionary   # the button tap IS the use: {"ok": bool, "reason": String, "events": Array[BoardEvent]}
```
- `hero_booster_state("feather_fan")`: the same 5 keys as the other boosters; `price` 100 (MetaRules), `free` true only in level 36 until the free use is spent, `unlocked` from level 36 started (IR-82; a cancelled start relocks it, IR-88 - SaveService already does it generically).
- `arm_hero_booster("feather_fan")` returns false and arms nothing (OQ-170 A: no arming).
- `use_feather_fan()` refusals, `events == []` and nothing changes: `"locked"` (not unlocked), `"not_playing"` (state not PLAYING), `"busy"` (set_busy(true)), `"not_enough_coins"` (no free use and tracker coins < 100), `"no_arrangement"` (OQ-171 A: no arrangement of the movable pieces gives a possible move, e.g. fewer than 2 movable pieces; the free use is NOT spent). Accepted: first disarm any armed hero booster / close the Peach Toss pop-up (default (a)), then `SaveService.use_hero_booster("feather_fan")` (free use first, else 100 from `tracker.coins`), then `BoosterService.feather_fan(board)`, then the same win handling as the other boosters (`_after_move`). `{"ok": true, "reason": "", "events": ...}`; the first event is `booster` with `data.name == "feather_fan"`, followed by one `shuffle` event (`cells` = the shuffled cells) and the settling events.
- `BoosterService.feather_fan(board)` must not send a `shuffle` event or change the board when no arrangement works (OQ-171 A); today it keeps the last try. The session checks first (or the service returns `[]` and the session maps it to `"no_arrangement"`). The shuffle uses `board.rng` (the attempt's seeded generator, IR-72), moves nothing under an overlay and no obstacle, fragment or drop item (IR-33, IR-35), hits nothing and gives no dew (IR-36), uses no move (IR-62).
- NOT tested here: the button visuals and the scene.

## 30. Specials review, 13 Dec 2026 (OQ-158..OQ-163; IR-12 retired, IR-17, IR-24, IR-27, IR-45, IR-53, IR-55, IR-91)

No new classes or functions. Behaviour the tests now expect:

- **One blast.** A Firecracker (tapped, swapped, set off, converted by Jade Orb, carried by a Crane) and Firecracker + Firecracker emit exactly ONE `blast` event, then `fall`, `refill`. `blast.data.index` is not tested (`EV.blast_centres(events)` returns every blast; index 2 returns nothing). Nothing resolves between the blast and the fall.
- **Crane + Crane is a combo** (`tests/match_resolver/test_crane_crane_ir27.gd`): one move, never refused, 3 Cranes fly one after another from L = the swap's target cell (`crane_takeoff.cell` is L three times, never the other Crane's cell). Event order per flight: `crane_target`, `crane_takeoff`, `crane_landing` (`goal_done` right after the landing that finishes a goal), `fall`, `refill`; the next Crane picks its target on the settled board and leaves out cells earlier Cranes of this combo targeted (OQ-176). Whether a `combo` event is emitted is not tested. Owner decisions 17 Dec 2026, GDD row 160 (tests carry the OQ number): OQ-174 (the other cell is emptied, no hit), OQ-175 (set-off specials wait for the 3rd Crane), OQ-176.
- **Each converted special is its own special** (IR-45): every Rocket/Firecracker converted by Jade Orb + Rocket/Firecracker and every Crane of Crane + Crane / Crane + Jade Orb has its own hit list. A swapped combo of two specials is still one special.
- **Dew (IR-53, trial):** a special, combo or booster that clears a piece on a cell that had dew before it started gives dew to EVERY playable cell it covers (Rocket line, 3x3, 5x5, Orb-cleared cells, booster cells, Crane take-off cell and landing cell; for Crane + Firecracker / + Rocket also the blast area / line). Goo takes its hit first and blocks dew while it survives. "Before" is per special (set-off, converted and each Crane of Crane + Crane have their own; a swapped combo has one). Matches are unchanged.
- **Shrine (IR-55):** a special covering a shrine lowers `content_hp` by 1 AND fills 1 needed colour (the colour needed most, ties by `board.rng`), once per special; a Crane landing is unchanged (fills 1, no hp loss). Owner decision 17 Dec 2026 (OQ-177 answer A, GDD row 161): Crane + Firecracker / Crane + Rocket fill 2 in total (landing 1 + the blast or line 1); tests carry OQ177 in the name.
- Helper change: `EV.blast_centres(events, index = 1)`.


## 31. Water gourd and whole-board dew (IR-103, IR-104, IR-105; IR-53, IR-56, IR-61, IR-65, IR-66, IR-67, IR-71 changed; 17 Dec 2026) - NEW / CHANGED API

Tests: `tests/obstacles/test_ir103_water_gourd.gd`, `tests/obstacles/test_ir105_gourd_opening.gd`, `tests/level_loader/test_validator_ir104_dew_levels.gd`, `tests/level_loader/test_gourd_level_files.gd`, and the rewritten dew tests in `tests/goal_tracker/`, `tests/match_resolver/`, `tests/boosters/`, `tests/level_loader/`. Helpers: `tests/helpers/gourd_ids.gd` (reads the id constant), `tests/helpers/gourd_test_base.gd`, `LF.dew_level(id, overrides)` in `tests/level_loader/level_fixtures.gd`. This section SUPERSEDES the "seed" lines in 10.2 (rule (a), the 90% limit), 10.8 ("seed cells counted from the start") and 11.3 (`s` = `set_underlay(x, y, "OB04", 1)`).

### 31.1 The gourd's id and file

```gdscript
# src/obstacles/ob17_water_gourd.gd   (extends ObstacleBehaviour; registered in ObstacleRegistry)
const WATER_GOURD_ID: String = "OB17"    # the ONLY place the literal "OB17" may appear in src/ (OQ-191: working ID, one constant so it can be renamed)
```

Tests read it with `load("res://src/obstacles/ob17_water_gourd.gd").get_script_constant_map()["WATER_GOURD_ID"]`, so it must stay a top-level `const`. `LevelValidator.DEBUT` (existing const Dictionary) gets one new key, `WATER_GOURD_ID: 4`, so it holds exactly 11 entries (IR-67).

### 31.2 On the board (BoardModel / MatchResolver / BoosterService)

- A gourd is **content** (layer 2) with 1 hit: `board.add_content(WATER_GOURD_ID, x, y, 1)`. Closed: `content_id(x, y) == WATER_GOURD_ID`, `content_hp(x, y) == 1`, `get_kind(x, y) == ""` (no piece), `is_playable` true. It blocks falling like any content obstacle (IR-51).
- **Matches never touch it** (not even a match next to it, IR-14 does not apply). It opens on a special hit on its cell (IR-103 list: Rocket line, Firecracker 3x3, 5x5, combo lines and blasts, Crane take-off and landing cell, converted/Crane + Crane specials, set-off specials, Orb + Orb's top-layer hit, and hero boosters that hit cells: Hoof Tap, Tail Slam, Peach Toss `peach_toss`). A plain Orb (tap or Orb + plain piece) and the Feather Fan do NOT open it. Provisional readings (OQ-186, OQ-187, OQ-193) are tested at the spec defaults.
- **Open** = the content is removed (`content_id == ""`); the cell becomes a normal playable cell, empty until the move's falls and refills fill it (it is NOT filled between the special and the end of that special: IR-105 timing).
- **Events** (new): `gourd_opened` (`cell` = the gourd's cell), emitted once per gourd, at the moment it opens. Then one `dew_given` event per cell that NEWLY gets dew from that opening (`cell` = the cell, `data.source` = `"gourd"`; none for a cell that already had dew or kept its goo), in any order within the diamond. With several gourds opened by one special: `gourd_opened(first), its dew_given events, gourd_opened(second), its dew_given events`, reading order = top-most gourd first, then left-most (IR-105, OQ-195). The `goal_done` for a dew goal that the opening finishes comes right after the `dew_given` that finished it (IR-56) and before the first `fall`.
- **The diamond** (IR-105, OQ-194 option A): every PLAYABLE cell with `|dx| + |dy| <= 2` from the gourd, whatever lies between (holes do not cut it), the gourd's own cell included. Every such cell gets dew (`underlay` id `"OB04"`, hp 1), including cells holding a bramble, pillar, shrine, lantern, another closed gourd, a fragment, a drop item or a piece. Exceptions: a creep-goo cell takes ONE hit first (goo `OB10` hp - 1) and gets dew only if that removed it; moss in the diamond is untouched and dew goes under it (OQ-197); a spread is not a hit (an obstacle's hp/layers are unchanged, a drop item is not collected).
- The dew from an opening is NOT "dew before the special started" (IR-53): the special that opened the gourd spreads no further because of it. Later specials, matches and cascades use it as any dew.
- `BoosterService.hoof_tap / tail_slam / peach_toss` hit the gourd cell exactly like a special hit. `BoosterService.feather_fan` never does.

### 31.3 GoalTracker (CHANGED, IR-61)

- `goal_count_errors(goals, board, spawn)`: an `OB04` goal's `count` must EQUAL the number of playable cells of `board` (`is_playable`, obstacle and closed-gourd cells included). Count 0, 72, 80 or 82 on 81 cells is an error, as is 63 on 70 cells. The "90% limit", "more than the seed cells" and "dew count 1 valid" rules are gone.
- `goal_errors(level, tier, goals)`: a goal whose `obstacle` is `WATER_GOURD_ID` is an error (IR-103 test 9, OQ-196). The validator's `"goals: "` prefix applies as before.
- `attach(board)` is unchanged. Progress = playable cells that have dew right now (never above `count`); a fresh dew level is 0/N because a level has no dew at the start. Tests give starting dew with `BB.set_dew` / `BB.dew_level(board, bare)` BEFORE `track_dew`, standing in for an opened gourd.

### 31.4 LevelLoader and validator (CHANGED)

- **`underlay` (IR-65):** only `.`, `1`, `2`, `3`. `s` is an error on ANY cell (playable or `.`) and on any level: message starts `"IR-65"`. The loader places no dew from the file; `board.has_dew` is false everywhere after `load_level`.
- **`objects` (IR-66):** `{"type": WATER_GOURD_ID, "x": x, "y": y}`; `hp` may be absent or exactly 1 (anything else: `"IR-66"` error); `w` and `h` may be absent or 1 (else `"IR-66"`); the cell must be a `#` cell and no other object may share it (`"IR-66"`). The loader calls `add_content(WATER_GOURD_ID, x, y, 1)`. Several gourds are allowed.
- **Dew goal in the loader:** every playable cell is a target (`set_dew_target`), then `tracker.attach(board)`; `goal_units_done(i)` is 0 on a fresh load. `retry` rebuilds from the file, so every gourd is closed again (1 hit, no piece) and no cell has dew.
- **Debuts (IR-67):** a gourd object on a level below 4 is an `"IR-67"` error; so is an `OB04` goal below 4 (unchanged).
- **IR-104 (new):** when the level has an `OB04` goal, `LevelLoader.validate` adds one error per missing condition, each String starting `"IR-104"` and naming its letter in brackets:
  - `"IR-104 (a): ..."` an `s` in `underlay` (also reported as IR-65; tests accept either prefix),
  - `"IR-104 (b): ..."` no object of type `WATER_GOURD_ID`,
  - `"IR-104 (c): ..."` the `OB04` goal's count is not the number of playable cells (the `"goals: "` count error may be reported too),
  - `"IR-104 (d): ..."` no `fixed_tiles` entry with `tile` in `line_h`, `line_v`, `firecracker`, `crane` that is NOT on a cell with an `OB03` moss object (a special under moss is locked, IR-54; OQ-198 provisional). `orb` and plain colour tiles never count.
  A level with no `OB04` goal gets no `"IR-104"` error whatever it holds (OQ-196 covers a gourd without a dew goal and is not tested).
- Real level files 4, 5, 6, 12, 30, 38 and 40 still carry `s` seeds and old counts, so they fail validation until level-designer rewrites them (tests that validate the real files, e.g. `tests/levels/test_fixed_tile_colours_ir76.gd` for level 12, will fail until then; that is correct, not a test bug).

### 31.5 Test harness notes

- `BB.dew_level(board, bare)` still marks every playable cell a target and gives dew to all cells except `bare`; with `bare = all cells` it builds a fresh dew-level board (0 dew).
- Tests use `board.goals = ["OB04"]` so the Crane targets uncovered dew cells (IR-49), as before.

## 32. Jade Orb + Rocket directions (IR-25, IR-16, IR-45 T4, IR-53 T16, IR-92, IR-103 T5; OQ-202 option a, OQ-203, OQ-204 provisional; 17 Dec 2026) - NEW API

Rule: converted Rockets no longer copy the swapped Rocket's direction. Each gets its own 50/50 row-or-column draw from `board.rng`, the same draw as the win-finale Rockets (`"rocket_row" if board.rng.randi_range(0, 1) == 0 else "rocket_col"`, see `MatchResolver.fire_finale`). One draw per converted Rocket, in reading order (largest y first, then smallest x, which is also the firing order), ALL drawn at the swap before the first fall or refill. The swapped Rocket takes no draw and its own direction is ignored. Orb + Firecracker, Orb + Orb, Crane combos and plain Rocket taps and swaps take no draw.

Where it lives today: `src/match/combo_firing.gd`, `ComboFiring._orb_special(board, target, kind, own, waiting, events)`. It picks `kind` (`"rocket_row"` / `"rocket_col"` copied from the swapped Rocket) and fires every converted piece with that one kind in its second loop (`FireOrder.new(kind, ...)`, `line = row_cells if kind == "rocket_row" else col_cells`). The change: when the swapped special is a Rocket, build `directions: Array[String]` for `converted` (already sorted lowest first) BEFORE the first `BoardGravity.apply`, then use `directions[i]` for converted cell `i`.

The test hook (same style as the existing `stub_drop_columns` seam; the stubs are read and written by the tests through `board.set()` / `board.get()`, so the names below must match exactly):

```gdscript
# src/board/board_model.gd, next to stub_drop_columns
var stub_rocket_directions: Array = []   # TEST SEAM: "rocket_row" / "rocket_col" values for the next Orb + Rocket draws, used front to back
var rocket_direction_draws: Array = []   # every Orb + Rocket direction drawn so far (stubbed or random), in draw order; never cleared by the resolver
# in BoardModel.copy(): copy both (the log and the stub queue), so a bot's board copy keeps repeating exactly
```

Draw function (one place, in ComboFiring or SpecialFiring):

```gdscript
static func draw_rocket_direction(board: BoardModel) -> String:
	var kind: String = ""
	if not board.stub_rocket_directions.is_empty():
		kind = String(board.stub_rocket_directions.pop_front())     # stub wins, no rng call
	else:
		kind = "rocket_row" if board.rng.randi_range(0, 1) == 0 else "rocket_col"
	board.rocket_direction_draws.append(kind)
	return kind
```

A stubbed draw must NOT consume `board.rng` (tests compare refilled colours between a stubbed and a seeded run only within the same mode).

Event: the swap's `combo` event (`name` `"orb_rocket"`, emitted before the first fall) gets `data.directions: Array` = the drawn kinds in draw order. A swap with no Rocket (Orb + Firecracker) leaves `data.directions` absent. This is how tests see that every draw happened before the first fall or refill.

The `rocket_fire` events keep their shape: `cell` = the converted cell, `kind` = `"rocket_row"` / `"rocket_col"`, `cells` = the 9 cells of that line.

Test files: `tests/match_resolver/test_orb_rocket_directions_ir25.gd` (new, all the IR-25 direction tests), helper `tests/helpers/orb_rocket.gd`. Updated in place with a stub: `test_combos.gd` (IR-25 row 8 / row 7 test), `test_combo_one_special_ir45.gd` (T4), `test_dew_whole_area_ir53.gd` (T16), `test_combo_no_match_ir92.gd` (Orb + Rocket), `tests/obstacles/test_ir103_water_gourd.gd` (T5), `test_special_effects.gd` (IR-16: the two "only column / only row" tests are RETIRED, replaced by one alternating-draw test).

## 33. Rocket icon facing (IR-106; OQ-206 provisional; 17 Dec 2026) - NEW API

Rule: presentation only. The facing of a Rocket icon is a pure function of (kind, cell, board size). Never stored, never saved, never changes an event, fire cell, random draw or goal count.

```gdscript
# src/presentation/rocket_facing.gd
class_name RocketFacing
extends RefCounted

## kind "rocket_col" -> "down" or "up"; kind "rocket_row" -> "right" or "left"; any other kind -> "".
## width / height are the level's declared grid size (holes ignored).
## rocket_col: 2*y < height-1 -> "down"; 2*y > height-1 -> "up"; equal (middle row) -> "down".
## rocket_row: 2*x < width-1  -> "right"; 2*x > width-1 -> "left"; equal (middle column) -> "right".
static func facing(kind: String, cell: Vector2i, width: int, height: int) -> String
```

Pure: no randomness (must not touch any `RandomNumberGenerator`), no state. Tests: `tests/presentation/test_rocket_facing_ir106.gd` (loads the script by path `res://src/presentation/rocket_facing.gd`, so a missing file fails the tests). The "not stored" test assumes `BoardModel` has no property whose name contains "facing" and that `BoardSnapshot.look_at()` and `SaveFile.new_save()` carry no "facing" key.

### 33b. Facing changes only at rest (IR-106 tests 4, 4b, 4c; CHANGED 17 Dec 2026) - NEW API

```gdscript
# src/presentation/rocket_facing.gd (added to RocketFacing)
## resting_cell is a Vector2i when the tile is at rest, null while it moves (falling, mid-swap, mid-carry, tweening).
## null -> return current_shown unchanged. Vector2i -> return facing(kind, resting_cell, width, height).
## A new tile starts with facing "" and is first set from its creation cell (resting). Pure, no randomness.
static func shown_facing(kind: String, current_shown: String, resting_cell: Variant, width: int, height: int) -> String

# scenes/greybox/piece_tile.gd (GreyboxPieceTile)
var moving: bool = false          # the board view sets it true for the whole of a fall, swap, carry or tween
func set_moving(value: bool) -> void
func is_moving() -> bool

# scenes/greybox/greybox_board_view.gd (GreyboxBoardView)
## Public (no underscore; replaces _face_rocket). If tile.is_moving(): leave facing alone. Else:
## cell = floor(tile.position / cell_size); tile.set_facing(RocketFacing.shown_facing(kind, tile.facing, cell, board.width, board.height)).
## Non-Rocket tiles are ignored. _process may call it every frame; it must no longer turn a moving tile.
func face_rocket(tile: GreyboxPieceTile) -> void
```

The scene-level test builds a bare `GreyboxBoardView` (script `.new()`, no scene file) with `board` set, adds a bare `GreyboxPieceTile` child, then checks: new tile at rest on (2,3) -> `face_rocket` -> "down"; `set_moving(true)` and positions drawn at y 4.2, 5.5, 6.9 cells -> still "down"; position on (2,5) and `set_moving(false)` -> "up". Tests: `tests/presentation/test_rocket_facing_ir106.gd`. The board view must mark a tile moving for every tween that moves it (fall, swap, carry, slide, drop-in) and clear it when the tween ends.

## 34. Report event `dew_given` (IR-53 report event, IR-105 test 10; OQ-207; 17 Dec 2026) - NEW event (presentation only)

Tests: `tests/obstacles/test_dew_given_event_ir53.gd` (one test per source, no event when nothing is new, order, no-dew level, same seed), `tests/obstacles/test_dew_given_invariant_ir53.gd` (events == new dewy cells over whole resolves), helper `tests/helpers/dew_event_base.gd`. No rule, count, draw or goal progress changes.

```
BoardEvent type "dew_given"    cell = the cell that newly got dew    data.source = "match" | "special" | "gourd"
```

- **One event per cell** that had no dew just before the step and has dew just after it. Never for a cell that already had dew, a goo cell whose goo survived, or a non-playable cell. A cell gets at most one per resolve (tap, swap or booster call).
- **Sources.** `"match"`: the match clause (`HealingDew.spread_by_match`). `"special"`: every special, combo, converted or set-off special, Orb tap and Orb swap, Crane take-off cell and Crane landing on an uncovered dew target, AND every hero booster (Hoof Tap, Tail Slam, Peach Toss; the Feather Fan gives no dew) (OQ-207, answered). `"gourd"`: a water gourd's diamond (`WaterGourd.spread_dew`, already emitted today).
- **Order.** Match: after that match's `match` and `clear` events, before any `special_created`, `goal_done` and the next `fall`. Special, combo, booster, Crane: after the effect event (`rocket_fire`, `blast`, `orb_fire`, `combo`, `crane_landing`, `booster`) and its `clear`, before the `fall` that follows the whole special. Gourd: after its `gourd_opened`, before the next `gourd_opened` and the first `fall`. When one special opens a gourd and also spreads by IR-53, all `"gourd"` events come first, then the `"special"` events for the cells the diamond did not already dew. `goal_done` comes after the last `dew_given` that finished the goal. Order inside one spread is NOT tested (compared as a set).
- **Invariant** (tested over gourd, cascade, combo, Crane, goo, moss): `count(dew_given) == dewy cells after - dewy cells before`; no cell twice; each cell had no dew before and has dew after; `goal_units_done` of the OB04 goal == dewy cells afterwards.
- **No dew, no event.** A level with no dew and no gourd: 0 `dew_given` over any number of resolves. A `dew_given` is never emitted for dew a test harness or the level start placed.
- **Determinism.** Same seed, same resolve, same `dew_given` list in the same order.
- **Where the code must emit** (for godot-engineer): `HealingDew.spread_by_match` -> `"match"`; `HealingDew.spread_to_covered` (from `SpecialFiring.cover` / `BoardDamage.note_cleared`) -> `"special"`; the Crane landing's direct `board.give_dew` -> `"special"`; boosters (`BoosterService` hits go through the same `cover`) -> `"special"`. Existing tests that filter by event type are unaffected; hand-checked: `test_ir105_gourd_opening.gd` T7, `test_combo_no_match_ir92.gd`, `test_crane_orb_ir94.gd` (`_type_after_swap`) have no dew on their boards, so they stay as they are.

## 35. Dew animation steps (IR-53, IR-56, IR-105 presentation only; handoffs/crew-note-animation-playtest-17dec2026.md sections 2, 3, A; 17 Dec 2026) - NEW API

No rule, event, count or draw changes. Tests: `tests/presentation/test_dew_steps_ir53.gd`, `test_dew_queue_ir53.gd`, `test_dew_view_ir53.gd`, `test_dew_simulation_ir53.gd` (helper `tests/helpers/anim_api.gd`, which loads functions by path so a missing one fails one test).

```gdscript
# AnimationSteps.build: two new cases (events dew_given and gourd_opened, section 34 and IR-105)
{"type": "dew_given",    "cell": Vector2i, "source": "match"|"special"|"gourd", "duration": DEW,        ["with": int]}
{"type": "gourd_opened", "cell": Vector2i,                                       "duration": GOURD_OPEN, ["with": int]}
# New constants DEW and GOURD_OPEN (seconds, provisional; any value >= 0, tests do not pin them).

# "Together": an optional key "with" = index (in the same steps list) of an EARLIER step. A step with "with"
# starts at that step's start time. A step without "with" starts when everything before it in the list has ended.
#   start[i] = start[with] if step i has "with", else max(start[j] + duration[j] for j < i), and 0 for i = 0.
static func start_times(steps: Array[Dictionary]) -> Array[float]      # one start per step
static func play_order(steps: Array[Dictionary]) -> Array[int]         # step indexes sorted by (start, index)
static func total_duration(steps: Array[Dictionary]) -> float          # CHANGED: the latest end (start + duration), = the plain sum when no step has "with"
```

Which step a dew or gourd step goes "with" (build sets it; `with` is the index of the nearest earlier step of that type with no `fall` or `spawn` step between):
- `dew_given` source `"match"`: the match's `clear` step.
- `dew_given` source `"special"` or `"gourd"`, and `gourd_opened`: the special's `fire` step; if there is none (a booster has no fire step), the `clear` step; if there is none, no `with` (plays in sequence).
- `goal_done`, `outcome` and `sync` never have `with`, so `goal_done` starts after every earlier dew step has finished drawing (requirement c). The steps list always ends with exactly one `sync` (duration 0), with or without `goal_done`, `win`, `fail`, finale steps.

```gdscript
# AnimationQueue.play_steps: hands each step to the stage at its start time (play_order), waits to the next start time
# (all durations times slow_motion). goal_reached is emitted when the goal_done step is reached, so after the dew step.
# `finished` is emitted after the last step (the sync) was handed over.

# BoardSnapshot (pure): applies one step to the view's obstacle copy, in place.
static func apply_step(obstacles: Dictionary, step: Dictionary, board: BoardModel = null) -> void
#   "hit" -> apply_hit; "obstacle_cleared" -> apply_cleared;
#   "dew_given" -> obstacles.underlay[cell] = {"id": "OB04", "hp": 1} (twice is harmless);
#   "sync" -> obstacles.underlay/overlay/content replaced by obstacle_grid(board) (needs board);
#   every other type, including "gourd_opened" -> no change.

# GreyboxBoardView.play_step: the "hit", "obstacle_cleared", "dew_given", "sync" cases call BoardSnapshot.apply_step on
# _obstacles (then redraw, guarded so a bare view built with .new() does not crash); "gourd_opened" may draw an effect only.
```

Simulation test: levels 30 and 38, seeds 11, 12, 13, the bot's `LevelBot.choose_move`, real `MatchResolver`; each move's steps are applied in `play_order` to a snapshot. At every `goal_done` step with id `OB04` every playable cell in the snapshot has dew; after the last step the snapshot's dew cells equal the model's; every steps list ends with `sync`.

## 36. Goal HUD helper (IR-56; handoffs/crew-note-animation-playtest-17dec2026.md; 17 Dec 2026) - NEW API (pure extraction of GreyboxScene._show_goals)

```
# src/presentation/goal_hud.gd   class_name GoalHud (extends RefCounted, all static, pure, no scene)

## The number shown for one goal ("done / total"). Inputs mirror what _show_goals reads for one goal:
##   done, total          the model's goal_units_done / goal_units_total
##   goal_done_in_model   done >= total (the model has finished the goal)
##   playing              the animation queue is playing
##   was_done             the goal already showed DONE before this move started (_was_done.has(i))
##   done_now             the queue already reached this goal's goal_done step in this move (_done_now.has(i))
## Rules (pins the current behaviour):
##   1. done_now                                  -> total (shown as DONE), even if the model count is lower
##   2. else playing and goal_done_in_model and not was_done -> max(total - 1, 0)   (DONE held back until goal_done)
##   3. else                                      -> done  (the model count, unchanged; includes total-2 and lower)
## A zero-total goal while held back shows max(-1, 0) = 0.
static func shown_progress(done: int, total: int, goal_done_in_model: bool, playing: bool, was_done: bool, done_now: bool) -> int

## True when the DONE mark is shown: shown_progress(...) >= total. (A zero-total goal therefore always shows DONE.)
static func is_done_shown(done: int, total: int, goal_done_in_model: bool, playing: bool, was_done: bool, done_now: bool) -> bool

## The goal's new _was_done flag after a _show_goals call. While playing it is unchanged (was_done).
## When not playing it is goal_done_in_model (set when done, erased when not).
static func next_was_done(was_done: bool, goal_done_in_model: bool, playing: bool) -> bool
```

Integration test: levels 30 and 38, seeds 11, 12, 13, `LevelBot.choose_move`, `AnimationSteps.build`, steps walked in `play_order`; for the OB04 goal the HUD is not DONE before its `goal_done` step (unless it was DONE before the move), is DONE from that step on, and DONE after the queue finishes.


## 37. IR-108 to IR-115 (owner playtest, 21 Dec 2026): presentation, hints, background, debug aids - NEW API (all assumed; tests written first)

Tests: tests/presentation/test_special_fire_steps_ir108.gd, test_finale_plan_ir109.gd, test_shrine_pips_ir112.gd;
tests/game/test_idle_hint_ir110.gd, test_hint_finder_ir111.gd; tests/save_service/test_debug_refill_lives_ir113.gd;
tests/theme/test_background_choice_ir114.gd; tests/match_resolver/test_crane_trace_ir115.gd; helper tests/helpers/new_api.gd.
Changed test: tests/game/test_home_progress_ir107.gd (thumbnail is decayed until the area is complete, IR-114).

### 37.1 AnimationSteps.build, extra data on existing "fire" steps and one new step type (IR-108)
```
# fire step, name "rocket_fire":    + "direction": "row" | "column"        (cell, cells = the whole line already there); duration 0.15..0.40
# fire step, name "blast":          + "size": 3 | 5                        (cell = centre, cells = footprint cut at the edge); duration >= 0.20
# fire step, name "crane_takeoff":  + "from": Vector2i, "to": Vector2i (landing cell, never == from), "carried": "none"|"rocket"|"firecracker",
#                                   "path": Array[Vector2i] with >= 3 positions, path[0] == from, path[-1] == to; duration >= 0.40
#   (the carried kind has to come from the events: e.g. data.carried on crane_takeoff)
# NEW step type "convert" (Jade Orb + special, IR-25/IR-94): {"type": "convert", "cells": Array[Vector2i], "kinds": Array[String] (parallel:
#   "rocket_row"|"rocket_col"|"firecracker"|"crane"), "duration": <= 0.30}. ONE step per Orb combo; the old one-by-one "special" steps are
#   not made for the converted pieces. No {"type": "wait"} of LIFT_HOLD (0.25) inside an Orb combo. Start of fire k+1 <= start of fire k + 0.15
#   (rocket_fire / blast steps). Orb + Crane: each crane_takeoff starts <= 0.15 s after the end of the previous crane_takeoff/crane_landing step, never before it.
```
### 37.2 FinalePlan (IR-109) - src/presentation/finale_plan.gd, class_name FinalePlan, all static, pure
```
const INTRO: float = 2.0; GAP: float = 0.08; EFFECT_MAX: float = 0.25; CAP: float = 6.0
static func build(rockets: int) -> Dictionary
#   {"has_finale": bool (rockets > 0), "has_skip": bool (same), "skip_visible_from": 0.0, "flight_starts": Array[float] (n entries, each <= 0.5),
#    "intro_end": 2.0, "fire_starts": Array[float] (n entries: intro_end + k * gap), "gap": float (0.08, or (4.0 - 0.25) / (n - 1) when n > 47),
#    "fire_duration": <= 0.25, "end": float (last fire start + fire_duration; 0.0 when n == 0; <= 6.0), "coins": 20 + 5 * n (== GoalTracker.win_coins(n))}
static func skip_at(plan: Dictionary, t: float) -> Dictionary    # {"result_at": t, "coins": plan.coins, "fires_applied": n}
```
### 37.3 IdleHint (IR-110) - src/game/idle_hint.gd, class_name IdleHint extends RefCounted, driven by a fake clock
```
const IDLE_SECONDS: float = 5.0
func set_playing(v: bool) -> void       # false = move resolving / finale / result; going false -> true restarts the clock at 0 and hides the hand. A NEW instance is not playing.
func set_blocked(v: bool) -> void       # pop-up, story scene, armed booster; true hides the hand; true -> false restarts the clock at 0
func set_hint_available(v: bool) -> void  # false when the finder has no legal swap (default true); the hand shows only when available
func tick(delta: float) -> void         # advances the clock only while playing and not blocked; the hand shows when idle >= 5.0 and available
func touch() -> void                    # hides the hand, clock back to 0
func move_made() -> void                # same as touch()
func is_showing() -> bool
func shown_count() -> int               # how many times the hand appeared (idle -> showing transitions)
```
### 37.4 HintFinder (IR-111) - src/game/hint_finder.gd, class_name HintFinder, static, pure (works on board.copy(); never touches the board or board.rng)
```
static func find(board: BoardModel, level: Dictionary = {}) -> Array[Vector2i]
#   [] when no legal swap. Else the two cells. level.tutorial {teach, hint_cells} is used when the cells are a legal swap NOW (both playable,
#   unlocked (moss), adjacent, accepted by the resolver); otherwise the finder: candidates = every swap MatchResolver would accept;
#   score = (taught-kind flag if the level has a tutorial block, goal obstacles hit by the swap's first resolve (each obstacle once, from the
#   tracker's unfinished goals), then top-most, left-most, first cell left/top). Taught kinds: rocket (level with a gourd goal: its line must pass a
#   gourd), crane, firecracker, orb, rocket_rocket, rocket_firecracker, and NEW "match" (a match that hits a bramble).
```
`LevelTutorialChecks.TEACH` also needs "match" if level 1's file keeps `"teach": "match"` (the file already has it; owner yes pending, OQ-213 b).
### 37.5 ShrinePips (IR-112) - src/presentation/shrine_pips.gd, class_name ShrinePips, static
```
static func pips(content: BoardContent) -> Array[Dictionary]   # {"color": "R", "filled": bool}; grouped by colour in needs_total order; filled first in a group; lit -> all filled
static func layout(pip_count: int, area: Rect2) -> Array[Rect2] # each width >= 12, inside `area`, no overlap
# BoardContent.needs_total: Dictionary - copy of the needs at the start; BoardModel.set_shrine_needs sets it (needs stays "still needed").
```
### 37.6 Debug Refill lives (IR-113)
```
SaveService.debug_refill_lives() -> void     # lives = 5, refill clock cleared, coins / streak / next level / unlimited_until unchanged, saved, no purchase logged, no guard
LevelSession.debug_refill_lives() -> bool    # false and nothing changed when debug_enabled is false; else calls the save and returns true
```
### 37.7 BackgroundChoice (IR-114) - src/theme/background_choice.gd, class_name BackgroundChoice, static
```
const STRENGTH: float = 0.3
static func world_of(level: int) -> int                              # ceil(level / 10), 1..5
static func world_restored(world: int, next_level: int) -> bool      # next_level > 10 * world
static func for_level(level: int, next_level: int) -> Dictionary     # {"key": "BG_11_20_decayed", "strength": 0.3}  (restored key only when the world is restored)
static func thumbnail_key(area: int, next_level: int) -> String      # "" not visited; decayed while the area is not complete; restored when next_level > 10 * area
# HomeScreen.areas()[k-1].thumbnail_key must equal thumbnail_key(k, save.next_level()). Existing key style kept (BG_01_10_decayed).
```
### 37.8 Crane trace (IR-115)
```
BoardModel.debug_trace: bool = false (copied by copy());  BoardModel.crane_trace: Array[Dictionary] = []
# one record per Crane flight carrying a Rocket or Firecracker, only while debug_trace; written before the landing, no rng draw:
# {"from": Vector2i, "carried": "rocket_row"|"rocket_col"|"firecracker", "goal": "OB02", "reason": "unfreed fragment first"|"fewest hits left",
#  "candidates": [{"cell": Vector2i, "value": int, "distance": int}], "winner": Vector2i, "tie_break": "most targets"|"closest"|"top-most"|"left-most"}
```

## 38. Hero booster stored uses (IR-116 to IR-120, IR-78, IR-82, IR-90; 21 Dec 2026) - assumed API
Replaces the one free use (12.6 "free", `hero_free_available`, `hero_booster_state.free`). Tests: tests/save_service/test_booster_uses_ir116_120.gd, test_hero_boosters_ir82.gd, tests/greybox/test_level_session_booster_tutorial_ir119.gd and the rewritten hoof_tap_ir90 / tail_slam_ir97 / peach_toss_ir99 / feather_fan_ir101 / cancel_restore_ir88 / debug_reset tests. Helpers: tests/helpers/booster_api.gd (calls everything through call(), so a missing method fails one test).
### 38.1 MetaRules (src/game/meta_rules.gd), static
```
static func booster_unlock_level(id: String) -> int   # IR-116: hoof_tap 11, tail_slam 23, peach_toss 29, feather_fan 36 (today); ONE table; unknown id -> error / refusal (push_error and a return <= 0), no default
static func debug_set_booster_unlock_level(id: String, level: int) -> void   # TEST SEAM: overrides one value (every reader must use booster_unlock_level, no copy of the numbers)
static func debug_reset_booster_unlock_levels() -> void                      # TEST SEAM: back to the table (tests call it in after_each)
# HERO_BOOSTERS[id].price stays (100 / 200 / 150 / 100). SaveService, LevelSession, the migration and the buttons all read the level through booster_unlock_level.
```
### 38.2 SaveService
```
func booster_uses(id: String) -> int                  # stored count 0..3; locked or never granted -> 0 (no file entry for a locked booster)
func grant_booster(id: String) -> void                # sets 3 if not yet granted (no entry yet); a second call changes nothing; written at once
func spend_booster_use(id: String) -> bool            # count > 0 -> count - 1, saved, true; 0 or unknown/locked -> false, nothing changes; never touches coins
func is_booster_tutorial_done(id: String) -> bool
func mark_booster_tutorial_done(id: String) -> void   # saved at once
func use_hero_booster(booster: String) -> bool        # CHANGED: a stored use first (no coins, not refused at 0 coins), else the price from tracker.coins as 12.6; false and nothing changed when locked or coins short
# REMOVED: hero_free_available. The in-memory free-use memory is gone.
```
- `start_attempt(level)`: when `level == MetaRules.booster_unlock_level(b)` and `b` is not unlocked: unlock AND grant 3 in the same step, written at once. A retry / later start / restart never grants again. `cancel_attempt()` (IR-88) undoes the unlock and removes the count (and nothing else of the earlier real attempts).
- `end_attempt("fail"|"quit"|"win")` never changes a count (no give-back, OQ-220 provisional).
- File: `"boosters": [ids]` (kept), `"booster_uses": {id: int}` (no key for a locked booster), `"booster_tutorial_done": [ids]`, `schema_version` = old + 1. Loading an older file migrates once (IR-120 steps 1 to 5, reading the unlock levels at load time); a file already at the new version is not changed; corrupt -> new player.
- `debug_set` new keys: `"booster_uses": {id: n}`, `"booster_tutorial_done": [ids]`. The existing `"hero_unlocked": [ids]` key unlocks those boosters, sets their stored count to 0 and marks their tutorial done (a "debug-unlocked" booster is past its tutorial), unless `booster_uses` / `booster_tutorial_done` are also given in the same call. `debug_reset()` clears counts and marks.
### 38.3 LevelSession
```
func booster_tutorial_pending() -> String   # booster id while the step is pending in the running attempt on its unlock level and the tutorial is not done; "" otherwise (no attempt, other level, done, just taken)
func hero_booster_state(id) -> Dictionary   # CHANGED: exactly 5 keys: unlocked, price, armed, usable, stored (int). "free" is gone.
# use_hero_booster(cell), pick_line(line), use_feather_fan(): the result Dictionary gets "paid_with": "stored" | "coins" when ok (absent when refused).
```
- While `booster_tutorial_pending() != ""`: `swap` and `tap` return `[]` with board, moves and coins untouched; `arm_hero_booster(other)` returns false; the pending booster can be armed, cancelled and re-armed. A refused use (hole, busy, no coins can't happen, Fan with no arrangement) leaves it pending (OQ-221 A).
- The use that goes through (Hoof Tap / Tail Slam: the cell tap; Peach Toss: the pick, not the cell tap; Fan: the one button tap) spends a stored use via the save, calls `mark_booster_tutorial_done`, costs no move, and the session returns to normal at once.
- `tutorial` data (IR-89 / IR-111) for a level with a pending booster step is not shown until the step is done (OQ-221 A, not tested here).

## 39. IR-109 to IR-127 second round (owner decisions 21 Dec 2026): light-up, ally bubble, prompts file, triggers, tutorial_seen, idle lines, welcome page, tap hint, Skip - assumed API
Tests: tests/presentation/test_light_up_ir121.gd, test_ally_free_ir122.gd, test_shrine_pips_ir112.gd (rewritten), test_finale_plan_ir109.gd (+2);
tests/tutorial/test_prompts_file_ir123.gd, test_prompt_triggers_ir124.gd; tests/save_service/test_tutorial_seen_ir125.gd;
tests/game/test_idle_hint_lines_ir126.gd, test_welcome_ir127.gd, test_hint_finder_ir111.gd (changed); tests/greybox/test_level_session_booster_tutorial_ir119.gd (+5, Skip);
tests/level_loader/test_tutorial_tap_special_ir111.gd. Helpers: tests/helpers/tutorial_api.gd (moment table, valid data builder, temp prompt files).
Changed existing tests: test_animation_steps (shrine_lit -> light_up), test_level_session_story_beats_ir87 (level 1 is now "launch"), test_home_screen_ir107,
test_debug_reset_progress (level 1 comic at launch), save_test_base.write_old_save (writes schema_version 1 and no tutorial_seen).

### 39.1 AnimationSteps light-up (IR-121)
```
shrine_lit / lantern_lit events now carry `cells` = the whole footprint (cell stays the top-left cell).
AnimationSteps.build turns each into ONE step (it REPLACES the old "obstacle_cleared" step for these two events):
 {"type": "light_up", "id": "OB05"|"OB08", "cell": Vector2i, "cells": Array[Vector2i], "duration": 0.55..0.65,
  "glow": f, "sparkles": f, "fade": f (sum == duration, each > 0), "sparkle_count": 3..8, "blocks": false}
"blocks": false = the next step (the fall) starts at the same time as it would have after the old obstacle_cleared step (start_times must ignore this step for the next start).
```
### 39.2 Ally freed (IR-122)
```
AnimationSteps.build(events, before, after, allies_freed_before: int = 0)   # 4th parameter is new
 per OB07 creature freed (event obstacle_cleared, data.id "OB07"; a fragment cocoon = `collected` with carrier "OB07" gets NO step):
 {"type": "ally_free", "cell": Vector2i, "line": String (TutorialPrompts.ally_lines()[(allies_freed_before + k) % 2]), "bubble": 0.7..0.9,
  "roll_to": "left"|"right" (column 0..3 and the middle column of an odd width -> left, nearer-right columns -> right), "roll_seconds": <= 1.0, "blocks": false}
GoalHud.progress_text(obstacle: String, done: int, total: int) -> String   # static; "OB07" -> "3 / 24 freed", "OB11" -> "2 / 5 saved"
```
### 39.3 TutorialPrompts (IR-123) - src/game/tutorial_prompts.gd, class_name TutorialPrompts, all static; data/tutorial/prompts.json already exists
```
const PATH = "res://data/tutorial/prompts.json"     ("" as a path argument = PATH)
check(data: Dictionary, hoof_tap_level: int) -> Array[String]      problems ([] = fine): version 1; exactly the 18 level keys with exactly the IR-124 moments
   (the Hoof Tap block key == str(hoof_tap_level)); speaker in Kancil/Binturong/Red Panda/Peafowl/Monkey, Monkey only on "26" and "38"; every text 1..140 chars;
   ally_lines exactly ["Thank you!", "Yay!"] order; idle_hints exactly 3 {"text"}; home exactly first_visit / welcome_back / no_lives
check_file(path: String, hoof_tap_level: int = -1) -> Array[String]   missing file or bad JSON = a problem; -1 = MetaRules.booster_unlock_level("hoof_tap")
prompt(level: int, moment: String, path: String = "") -> Dictionary    {"speaker", "text"} or {}
moments(level: int, path = "") -> Array[String]  (file order);  ally_lines(path = "") -> Array[String];  idle_hints(path = "") -> Array[String]
home_line(kind: String, path = "") -> Dictionary
```
The release build should run check_file(PATH) (the same kind of check as the story beats, IR-98); no shipped line may be written in src/.
### 39.4 ShrinePips (IR-112, CHANGED) - src/presentation/shrine_pips.gd
```
entries(content: BoardContent) -> Array[Dictionary]   one per needed colour, in needs_total order:
   {"color": "R", "count": still needed, "total": needed at the start, "done": count == 0 or content.lit, "look": {"kind": "plain", "color": "R", "item": ""}}   (lit -> every entry done)
layout_entries(entry_count: int, shrine: Rect2, cell: float) -> Dictionary
   {"strip": bool (true for a 1-cell shrine), "area": Rect2 (the strip starts at shrine.end.y, inside the board width), "entries": [{"picture": Rect2 (>= 24x24 when cell = 40), "count": Rect2 (to the right of the picture, same height)}]}
   entries never overlap; for a larger shrine everything lies inside `shrine`.
The old pips() and layout() (12 px dots) are removed.
```
### 39.5 SaveService tutorial_seen (IR-125)
```
is_tutorial_seen(id: String) -> bool;  mark_tutorial_seen(id: String) -> void (saved at once, never twice);  tutorial_seen_ids() -> Array (copy)
file key "tutorial_seen": Array of String; schema_version = IR-120's + 1 (3 today); migration of a save below it: IR-120 as before, then tutorial_seen = every IR-124 id of a level below next_level,
plus "home.first_visit" when next_level > 1; a save already at the new version is not changed; ids outside the IR-124 table + "home.first_visit" are ignored on load.
debug_set key "tutorial_seen": Array;  debug_reset() empties it;  cancel_attempt() restores it (the whole save snapshot is restored, like the beats).
```
### 39.6 IdleHint lines (IR-126) - RETIRED 21 Dec 2026 by IR-135 (see section 41.1); tests/game/test_idle_hint_lines_ir126.gd was deleted
```
set_level(level: int), set_prompts_path(path: String), set_prompt_showing(v: bool), current_line() -> Dictionary {"speaker", "text"} | {}
showing n (from 0, per instance) -> idle_hints[n mod 3]; speaker = distinct speakers of that level's prompts in file order, [n mod count]; none -> "Kancil"; no line while set_prompt_showing(true).
```
### 39.7 HomeScreen (IR-127) - src/game/home_screen.gd (additions, static)
```
launch_plan(save) -> {"comic": bool, "beat": 1}      comic = beat 1 not seen; marks beat 1 seen when it returns true
welcome(save, prompts_path: String = "", mark: bool = true) -> {"kind": "first_visit"|"welcome_back"|"no_lives", "speaker", "text", "hand_on_play": bool, "next_level": int, "next_level_text": String}
   priority no_lives (lives 0, no unlimited running) > first_visit ("home.first_visit" unseen) > welcome_back; only first_visit marks (when mark)
MetaRules.story_moment(1) == "launch" (was "before_board"); HomeScreen.play_target(save).flow for level 1 is "board"; LevelSession.story_beat_due(any moment) == 0 on level 1.
```
### 39.8 LevelSession prompts (IR-124) - see the header of tests/tutorial/test_prompt_triggers_ir124.gd
```
set_story_scene_open(v), set_popup_open(v), tutorial_prompt_due() -> Dictionary, show_tutorial_prompt() -> Dictionary, tutorial_prompt_showing() -> Dictionary,
dismiss_tutorial_prompt(), notify_hint_shown()
due = {"id": "<level>.<moment>", "level", "moment", "speaker", "text", "target": {"kind": "cell"|"swap"|"tap"|"button"|"needs_row"|"none", "cells": Array[Vector2i], "button": String}}
```
### 39.9 Skip, tap hint, finale origin
```
LevelSession.booster_tutorial_skippable() -> bool   true when the pending step cannot be done (the Fan could change nothing) or its use was refused for a reason other than a cancel
LevelSession.skip_booster_tutorial() -> bool        when skippable: marks the tutorial done, spends no use, true; else false and nothing changes
HintFinder.find(board, level) -> Dictionary         CHANGED: {"kind": "swap"|"tap"|"none", "cells": Array[Vector2i]}; "tap" only for a tutorial {"teach": "tap_special", "hint_cells": [one cell]} while that cell holds a special
LevelTutorialChecks / validator: "teach": "tap_special" needs ONE hint cell, playable, a pinned special in fixed_tiles (line_h, line_v, firecracker, crane), not under OB03 moss; swap names still need two cells
FinalePlan.build(n) gains "from": "moves_counter" (n > 0) and "counter_after_each": Array[int] ([3, 2, 1, 0] for n = 4; [] for 0)
```

## 40. Juice pass (IR-128 to IR-134; 21 Dec 2026) - presentation only, assumed API
Tests: tests/presentation/test_combo_cap_ir128.gd, test_orb_orb_wave_ir129.gd, test_move_feel_ir130.gd, test_fall_overlap_ir131.gd,
test_crane_flights_ir132.gd, test_beams_debris_ir133.gd, test_coin_tally_ir134.gd. Helper: tests/helpers/juice_moves.gd (the timing tool's boards, event fingerprint, idle finder).
RULE FOR ALL: MatchResolver events and the final board must not change. Every test compares the event list with a logic-only run of the same seeded board, and checks that AnimationSteps.build does not change the events. Only AnimationSteps (and new presentation classes) may change.
Time model: steps keep using start_times (an "at" or "with" start, "blocks": false, "lead"). Overlap = steps that start before the one before ends (use "with" / "at"). Tests read start_times, durations and total_duration only.

### 40.1 Combos (IR-128)
```
AnimationSteps.is_combo(steps: Array[Dictionary]) -> bool    true when the plan holds a combo (a "combo" fire or an Orb convert): the Skip button shows
AnimationSteps.skip_at(steps: Array[Dictionary], t: float) -> Dictionary    {"result_at": t, "applied": steps.size(), ...}  jump to the finished board
```
- Orb combos: "convert" step <= 0.30 s; each rocket_fire / blast / crane_takeoff starts <= 0.10 s after the previous one (start gap); all of them kept; total_duration <= 3.0 s even for 12+ Cranes (gaps shrink).
- Cranes of one combo (Orb + Crane, Crane + Crane) overlap: flight k+1 starts before flight k lands. Falls between flights in the events do not block the next take-off.
- Crane + Crane worst of seeds 1..15 <= 3.0 s. Rocket + Rocket, Firecracker + Firecracker, Crane + Rocket/Firecracker also <= 3.0 s.
### 40.2 Orb + Orb wave (IR-129)
```
{"type": "wave", "origin": Vector2i (the Orb cell), "cells": Array[Vector2i] (exactly the cells the clear events list),
 "delays": Array[float] (parallel; seconds after the step starts; non-decreasing with ring), "ring_of": Array[int] (parallel;
 Chebyshev distance from origin), "pop": float <= 0.12, "duration": float}
```
Total plan 0.8 to 3.0 s; last pop start (step start + max delay) <= 2.8 s; Orbs in the corner (0,0),(0,1): (8,8) pops last. Falls follow the wave, never before their column is clear on screen.
### 40.3 Move feel (IR-130)
```
swap step <= 0.15; clear (pop) step <= 0.12; first fall start - end of the clear <= 0.05 and >= the clear's start
fall step: "duration" 0.25..0.35 (moves of 1 to 3 cells), "ease": "in", optional "column_delays": {x: seconds <= 0.05}
AnimationSteps.fall_ease(t: float) -> float   0 at 0, 1 at 1, never decreasing, fall_ease(0.5) < 0.5
{"type": "squash", "cells": Array[Vector2i] (landed cells), "scale": 0.8..0.95, "duration": 0.04..0.12}   starts within 0.05 s of the fall's end
```
Plain 3-match <= 1.0 s; one cascade step adds 0.30..0.45 s (total <= 1.5 s); the next clear starts 0.25..0.40 s after the previous one; invalid_swap stays 0.2 s; no idle stretch > 0.05 s (nothing moving; "wait" steps do not count as moving); tools/timing/measure_moves.gd const IDLE_LIMIT <= 0.05.
### 40.4 Crane flights (IR-132)
```
"crane_takeoff" fire step gains: "curve": Array[Vector2] (>= 3 positions in cell units, first = from, last = to; some position >= 0.25 cell off the straight line when the flight is longer than 1 cell),
  "trail": float seconds >= 0.15; "duration" 0.40..0.80.   (the old "path": Array[Vector2i] stays)
AnimationSteps.flight_curve(from: Vector2i, to: Vector2i) -> Array[Vector2]   same rules, also for a 1-cell flight (>= 3 positions)
```
Flight starts <= 0.10 s apart; flight k+1 starts before flight k ends; 4 Cranes are in the air together at some moment; landing times (start + duration) in logic order; two flights to the same cell are both planned; "crane_target" previews of a combo start together and last <= 0.3 s each.
### 40.5 Beams and debris (IR-133)
```
rocket_fire step gains "beam": {"from": Vector2, "to": Vector2}   cell centres at integers: column x=4 -> (4,-0.5) to (4,8.5); row y=5 -> (-0.5,5) to (8.5,5); "cells" stays the whole line (9), empty cells included
{"type": "debris", "particles": Array[Dictionary], "duration": <= 0.8 + largest particle delay, "blocks": false, "lead": 0.0}
  particle: {"origin": Vector2, "velocity": Vector2, "gravity": float, "life": 0.4..0.8, "delay": float, "source": String (obstacle id for obstacle chunks, e.g. "OB02", else "")}
AnimationSteps.debris_position(p: Dictionary, t: float) -> Vector2    origin + velocity * t + 0.5 * (0, gravity) * t^2 (y grows down)
AnimationSteps.still_time(steps: Array[Dictionary]) -> float          end of the last NON-debris step; the queue accepts the next swap then; total_duration <= still_time + 0.8
```
A Firecracker blast at (7,4) throws some particle past x = 8.5; a bramble (OB02) cleared by a Rocket throws chunks tagged "OB02". Debris steps are never in the events and start times of all other steps do not change when they are removed.
### 40.6 Coin tally (IR-134) - src/presentation/coin_tally.gd, class_name CoinTally, all static
```
duration(coins: int) -> float          <= 1.2 (a small amount may be quicker; > 0 for coins > 0)
value_at(coins: int, t: float) -> int  0 at t = 0, never decreasing, never above coins, == coins from duration(coins) on
tap(coins: int, t: float) -> Dictionary   {"value": coins, "screen_open": true, "button_pressed": false, "coins_change": 0}
visible_for(outcome: String) -> bool   "win" true, "fail" false
```
Saving is untouched: SaveService.end_attempt("win", n) already adds GoalTracker.win_coins(n) at once; the tally never writes to the save.

## 41. Playtest fixes, round 2 (IR-135 to IR-138; 21 Dec 2026)
Tests: tests/game/test_idle_hint_ir135.gd, tests/presentation/test_crane_wings_ir136.gd, tests/presentation/test_crane_carried_ir137.gd,
tests/game/test_new_game_reset_ir138.gd, tests/greybox/test_new_game_reset_scene_ir138.gd (the SaveService reset tests stay in tests/greybox/test_debug_reset_progress.gd; its F2-panel button tests were removed).
IR-135 to IR-137 are presentation only: events, board and seeded draws unchanged.

### 41.1 Hints show only the pointer (IR-135; retires IR-126 and section 39.6)
```
IdleHint (src/game/idle_hint.gd): no longer picks a line. current_line() is REMOVED, or kept and always returns {}. set_level / set_prompts_path may be removed.
   set_prompt_showing(v) may stay (the hand follows IR-110 either way). The file must not contain "idle_hints" or "TutorialPrompts".
greybox.gd (_update_prompt): the idle hint never calls prompt_bubble.show_line. The source must not contain "idle.current_line" or the key "idle:%d".
   While only the hint hand shows: prompt_bubble.visible == false and prompt_bubble.speaker() == "". Tutorial prompts (3.start etc.) still show their bubble.
data/tutorial/prompts.json: idle_hints stays unchanged (TutorialPrompts.idle_hints() unchanged, check_file still passes).
HintFinder.find result: only the keys "kind" and "cells" (as now).
```
### 41.2 Crane wings (IR-136) - src/presentation/animation_steps.gd
```
every fire step named "crane_takeoff" gains "flap_hz": float >= 6.0     (full open-closed-open cycles per second)
AnimationSteps.wing_open(step: Dictionary, t: float) -> bool            t = seconds after THIS step's take-off, clamped 0..duration
     open for t in [0, 0.5/hz), closed [0.5/hz, 1/hz), open again, ...   (open at t = 0; still changing in the last 1/hz of the flight)
AnimationSteps.without_flaps(steps: Array[Dictionary]) -> Array[Dictionary]   same plan, "flap_hz" removed, nothing else differs
No other step type has "flap_hz". Start times, total_duration (<= 3.0 s), from, to, carried and the events do not change.
```
### 41.3 Carried special (IR-137) - src/presentation/animation_steps.gd
```
AnimationSteps.carried_at(step: Dictionary, t: float) -> Dictionary    for a "crane_takeoff" step, t = seconds after its take-off (0..duration)
     {"kind": "none"|"rocket"|"firecracker" (= step.carried), "visible": bool (true for the whole flight when carried is not none, false when none),
      "pos": Vector2 (cell units, on the step's "curve"; == from at t = 0, == to at t = duration)}
Plan order for Crane + Firecracker / Crane + Rocket: take-off, then the landing steps (crane_landing, hit, obstacle_cleared), then the "blast" / "rocket_fire" fire step
     with fire.start >= landing_end and fire.start - landing_end <= 0.10 s (landing_end = end of the last landing/hit/obstacle_cleared step before it);
     the fire step's cell is the landing cell; total_duration <= 3.0 s. Crane + Jade Orb and Crane + Crane: carried "none", nothing drawn, no blast/rocket_fire step.
The scene draws carried_at's picture for the whole flight (view work, not tested).
```
### 41.4 New game (reset) (IR-138, debug builds only)
```
HomeScreen (src/game/home_screen.gd), static:
   reset_button_visible(is_debug: bool) -> bool                                  is_debug
   request_reset(save: SaveService, confirmed: bool, is_debug: bool = DebugGate.enabled()) -> Dictionary
        {"ok": bool, "reason": "" | "not_confirmed" | "refused"}   not confirmed -> nothing changes; release -> refused, nothing changes (file identical);
        confirmed + debug -> save.debug_reset() (already clears tutorial_seen and beats). Then launch_plan(save).comic is true and welcome() is "first_visit".
GreyboxHomeView (scenes/greybox/greybox_home_view.gd), descendants found by find_child:
   NewGameResetButton (Button, text contains "New game (reset)", visible with the F2 panel closed, rect does not overlap PlayButton),
   NewGameConfirmButton, NewGameCancelButton (hidden until NewGameResetButton is pressed; cancel hides them; neither changes the save)
   welcome_kind() -> String ("first_visit"|"welcome_back"|"no_lives");  welcome_hand_visible() -> bool
greybox.gd show_home(): when session.debug_enabled the button exists; otherwise the NewGame* nodes do not exist (freed, not hidden).
   Confirm -> HomeScreen.request_reset, show the home page, play the level 1 comic over it (scene._story, StoryPlayer.level() == 1);
   after the comic (_on_story_skip) the home page shows with the hand on Play and NO attempt open; Play opens level 1 and "1.start" shows.
   (The old _on_reset_progress that jumped straight into a level 1 attempt is replaced; an F2 copy of the button is allowed and must do the same.)
```

## 42. Playtest rounds 3 and 4 (IR-139 to IR-154; 22 Dec 2026) - presentation only, assumed API (names are the tests' reading of the rules; numbers are the owner's round 4 numbers or the rules' PROVISIONAL defaults)
Tests (tests/presentation unless noted): test_orb_projectiles_ir139, test_converted_visible_ir140, test_rocket_firecracker_spin_ir141, test_special_hop_ir142,
test_crane_wing_textures_ir143, test_crane_knock_ir144, test_swap_ease_ir145, test_pop_scale_ir146, test_land_bounce_ir147, test_bounce_layer_ir148,
test_crane_react_ir151, test_crane_thud_ir152, test_spawn_scale_ir153, test_skip_any_long_plan_ir154; tests/game/test_swap_hint_loop_ir149; tests/greybox/test_portrait_clearance_ir150.
Helper: tests/helpers/round3.gd. Also touched: test_move_feel_ir130 (a fall's "ease" may be "in" or "quad_in").
Every file also checks that MatchResolver events, the finished board and the plan's sync grid equal a logic-only run (`R3.check_events`). Each file header lists its fields in full; summary:
```
42.1  IR-139  step "projectiles": [{from, to, start (s after that step starts), duration 0.25, ease "in", path: Array[Vector2] (3+, middle position off the straight line by >0 and <=0.5 cell)}]
              held by "orb_fire" (Orb+plain, set-off Orb, Hoof Tap), "convert" (Orb+Rocket/Firecracker/Crane) and "wave" (Orb+Orb; start == wave delay of the cell)
              "clear" and "convert" steps gain "delays": Array[float] parallel to "cells"; a piece pops at its ball's landing (never before, within 0.02 s)
              limits: plain Orb/tap/Hoof Tap launches 0.03 s apart or closer, spread <= 0.20 s, last landing <= 0.45 s after the first launch; Orb+Rocket/Firecracker/Crane spread <= 0.05 s (last landing <= 0.30 s; OWNER ROUND 5: the conversion window = swap to the last converted special fully drawn = last landing + 0.3 s pop-in <= 0.60 s, so the "convert" step duration cap is 0.60 s, was 0.30 s: IR-108, IR-128, IR-139);
              Orb+Orb last landing <= 2.8 s. (The rule names the arc field "arc"; the tests read "path", the list of positions.)
42.2  IR-140  (owner round 5: the pop_in below is the same for converted Rockets, Firecrackers AND Cranes; the conversion, swap to the last pop-in's end, is <= 0.60 s)
              fire steps of converted specials: from_slot, pop_in {duration 0.3, keys [0.0, 1.2, 1.0]}, fire_gap (<= 0.08, smaller when the 3.0 s cap needs it), visible_from (= landing), visible_until (= the fire step's own start);
              NO wind_up any more; fires start fire_gap apart (0.08 s) in logic order, the first at or after the last pop-in's end; Rocket: travel 0.15..0.40; blast: swell 0.10, swell_scale 1.25, blast_at
              AnimationSteps.special_visible_at(steps, cell, t) -> bool (true until the special leaves: Rocket/Crane its start, Firecracker blast_at); pop_in_scale(t) -> float (0 at 0, peak 1.2, 1.0 from 0.3 s)
              mark_positions(step, t) -> Array[Vector2] (t after the step starts); cell_free_at(steps, cell) -> float; "spawn" step gains cell_delays {Vector2i: float}
42.3  IR-141  step {"type":"spin", cell, duration 0.4, turns 1, beams:[{direction "row"|"column", index, start (== spin duration for ALL), duration 0.35, origin, ends:[Vector2,Vector2]}]}
              the combo's "clear" step has "delays" (0.35 s x distance / distance to the edge after the beams start; centre at once)
              AnimationSteps.beam_count(spin_step) -> int; spin_angle(share) -> degrees (0 -> 360, ease-in); without_spin(steps)
42.4  IR-142  step {"type":"special_hop", cell, kind ("rocket_row"|"rocket_col"|"firecracker"|"orb"; NEVER "crane"), start (absolute), duration <= 0.12, rise ~0.3, scale ~1.15, ease "back"}
42.5  IR-143  (unchanged) crane_takeoff gains wing_textures ["crane_closed","crane_open"]; AnimationSteps.wing_texture(step, t) -> String; without_flaps also strips it; PieceArt.wing_texture(name) -> Texture2D
42.6  IR-144  (unchanged numbers) step {"type":"crane_knock", cell, from_cell, step, start, duration, rise, shift} replaces the 0.15 s "wait" per bump. This is the BUMP; the thud of IR-152 is another effect
42.7  IR-145  swap and invalid_swap steps: ease "back", overshoot 0.08..0.12; swap "duration" 0.12 (invalid_swap stays 0.2); AnimationSteps.swap_ease(t, overshoot = 0.10) -> float
42.8  IR-146  (unchanged) clear steps: scale_keys [[0,1],[0.25,0.92],[0.6,1.2],[1,0]]; AnimationSteps.pop_scale(share), pop_scale_from(start_scale, share)
42.9  IR-147  fall and spawn steps: ease "quad_in", stagger 0.02, land {squash [1.12, 0.88], squash_time 0.06, return_time 0.10, return_ease "back", overshoot 0.06, settle_time 0.12} (no "bounces");
              column_delays = 0.02 x place, at most 0.05 (OQ-243 (c) option A); AnimationSteps.land_offset(t) -> {scale: Vector2, drop: float}  (scale (1.12,0.88) at 0.06 s, (1,1) from 0.16 s, back-ease return;
              drop = share of a cell below the cell: one peak of 0.06, 0 at 0 and from 0.12 s)
42.10 IR-148  AnimationSteps.without_bounce(steps) also removes "crane_react" and "crane_thud" STEPS and the spawn growth fields; a fall's/spawn's ease goes back to "in"; every other step keeps its type and start time
              AnimationSteps.tween_curve(name) -> {trans, ease}: "back", "in", "quad_in" (QUAD+IN), "bounce", "elastic" (ELASTIC+OUT); board view _slide/_drop call tween_curve, the thud uses "elastic"
42.11 IR-149  HintFinder.mover(board, a, b, level = {}) -> Vector2i
              TutorialHand statics (the rule's swap_preview(t) / fingertip_cell(board), written pure so no scene is needed): loop_length() 1.15, slide_time() 0.35, pause_time() 0.8,
              swap_preview(mover, other, cell_size, t) -> {hand, mover_piece, other_piece}: slide [0, 0.35) swap-eased, result held to 1.15, reset at 1.15 (OQ-243 (j) option A); fingertip_cell(hand, cell_size)
              TutorialHand instance: show_swap(mover, other, cell_size), copies_visible(), stop(); greybox.gd uses show_swap for the idle hint and the first_move prompt
              OWNER ROUND 5 (IR-149): level 1 at the first input has exactly one visible pointer (a TutorialHand), the peach swap; its fingertip cell is (3,5) or (2,5), never a bramble.
              IR-124 targets (owner round 5): "1.start" and "1.first_move" are {"kind": "swap", "cells": hint_cells}; "1.after_first_match" is {"kind": "cell", "cells": [top-most, left-most bramble on the board then]}.
42.12 IR-150  PromptBubble: set_viewport_size(Vector2), portrait_rect() -> Rect2, box_top() -> float (bubble-local px, border included). Required gap = 0.04 x viewport height at 390x844, 360x800, 820x1180, 768x1024.
              Story scenes: no new API (the real StoryScene.page_sprites_rects / mirrored_rect / visible_rect and UiLayout.scene_box_rect are measured; they pass already, FEET_SHARE is 5%)
42.13 IR-151  step {"type":"crane_react", cell, start (absolute), hop_px 12, hop_time 0.2, hop_ease "back", flap_scale [1.0,1.25,1.0], flap_time 0.15, take_off (absolute)}; one per set-off Crane;
              OWNER ROUND 5 (OQ-243 (b) ANSWERED): never played faster. hop_time is always 0.2 and flap_time always 0.15; take_off >= start + 0.35 s (the later of the list turn and hit + 0.35 s).
              No 0.10 s upper bound on take-off gaps of set-off Cranes (a target only). Plan <= 3.0 s (other gaps shrink first, e.g. 8 Cranes under one blast), never above 5.0 s; no flight dropped.
              AnimationSteps.react_timing(available) is no longer tested (it may stay or go).
              flight 0.5 s (0.40 minimum), curve of 3+ positions; a hit Crane gets no special_hop
42.14 IR-152  step {"type":"crane_thud", cell, neighbours [playable up/down/left/right cells], push_px 6, duration 0.18, ease "elastic", start (= its crane_landing step's start), dust {cell, source "code"|"file", life 0.4..0.8}, shake_px 3, shake_time 0.1}
              AnimationSteps.thud_offset(t, direction: Vector2) -> Vector2 (6 px outward at most, passes rest elastically, zero from 0.18 s); AnimationSteps.shake_at(steps, t) -> float (never above 3, overlaps do not add)
42.15 IR-153  spawn step: scale_from 0.6, scale_to 1.0, scale_ease "back" (the rule says "ease", but IR-147 uses "ease" for the fall: so "scale_ease"), grow_time 0.15; cell_delays follow the 0.02 s stagger
              AnimationSteps.spawn_scale(t) -> float (0.6 at 0, 1.0 from 0.15 s, at most 1.10, never under 0.6, ease-OUT-back kind)
42.16 IR-154  AnimationSteps.needs_skip(steps) -> bool (is_combo(steps) or the plan, debris excluded, is longer than 1.5 s; exactly 1.5 s is NOT); skip_visible_from(steps) -> float (0.0 when needs_skip, else -1.0); a greybox script calls needs_skip
```
Readings of the 4 earlier questions (answered from the rules as they stand 22 Dec): cells are written (x, y) everywhere (IR-147's "(0,4) top-row centre" is (x=4, y=0) in the tests); IR-147 stagger 0.02 s with the IR-130 cap of 0.05 s, so 4 or more falling columns
sit at the cap (OQ-243 (c) option A); IR-139 case (2) keeps the 0.30 s conversion window (spread <= 0.05 s); IR-149 pause comes after the slide (OQ-243 (j) A).
Provisional defaults used where the rule gives no number: Crane flap 0.15 s; pop-in peak at 0.6 of the time; Rocket + Firecracker lines reach the edge in 0.35 s on both sides; dust life 0.4..0.8 s; "ease back" on a spawn is ease-out-back;
a hit Crane waits on its cell, not lifted (OQ-243 (e) A); the thud does not move the landing cell itself (OQ-243 (f) A); Skip shows from the start of a plan longer than 1.5 s (OQ-243 (g) A).

42.17 Crane flight pictures (owner round 5, 22 Dec 2026; EXTENDS IR-143): when the files assets/board/crane_fly_a.png, crane_fly_b.png and crane_fly_c.png exist, a flying Crane shows them in the
              order a, b, c, b (looping with the wing flap); when they are missing, the code-drawn wing pictures of IR-143 are used. PieceArt.wing_texture(name) returns the Texture2D for a picture
              name ("crane_closed", "crane_open", and "crane_fly_a" / "crane_fly_b" / "crane_fly_c" when the files exist). The tests pass in BOTH cases (files present or absent):
              a name that has a file returns that file's texture; one that does not returns a code-drawn texture or null for the fly_* names only, never an error; "crane_closed" and "crane_open" always return a Texture2D.

42.18 Real Crane pictures (owner round 5, files now exist: assets/board/crane_fly_a/b/c/hit.png, all 256x256; tests/presentation/test_crane_pictures_round5.gd)
              PieceArt.fly_texture(frame) -> the files a, b, c, b (repeating), never the code-drawn fallback; PieceArt.hit_texture() -> crane_fly_hit.png
              crane_react step gains "hit_texture": "crane_fly_hit" (shown during the hop and flap); crane_takeoff fire step gains "fly_textures": ["crane_fly_a","crane_fly_b","crane_fly_c","crane_fly_b"], flap_hz 8.0
              AnimationSteps.fly_frame(step, t) -> int (0..3 = a,b,c,b; floor(t * flap_hz * 4) mod 4; 16 frame changes over the 0.5 s arc)
              PieceArt.fit_rect(tex, cell_size: float) -> Rect2 in cell-local px: size cell_size x cell_size, centred (so the 256 picture fits the cell, never larger); all four pictures have equal size (beak does not jump)

## 43. Pull to bump (IR-155 to IR-160, IR-96 RETIRED; 22 Dec 2026; OQ-244 answered, OQ-245 to OQ-247 provisional) - NEW / CHANGED API

Tests: `tests/match_resolver/test_bump_ir157.gd`, `test_bump_one_crane_ir158.gd`, `test_bump_combo_ir159.gd`, the IR-159 cases (T1 to T4) at the end of `test_crane_crane_ir27.gd`,
`tests/input/test_drag_rules_ir155.gd`, `tests/input/test_tension_ir156.gd`, `tests/level_bot/test_bot_soft_ir160.gd`, `tests/presentation/test_crane_knock_ir144.gd` (rewritten: one knock).
`test_crane_bump_ir96.gd` is deleted (its tests are retired or replaced). Helpers: `tests/helpers/bump_api.gd` (plays a swap with the flag through load(), reads `bump` events), `bump_test_base.gd`; `round3.gd` `swap_move(a, b, bump = null)`.

```gdscript
# src/match/match_resolver.gd  (CHANGED: one new parameter)
static func swap(board: BoardModel, from: Vector2i, to: Vector2i, bump: bool = false) -> Array[BoardEvent]
# src/game/level_session.gd (and any caller that plays a player swap): swap(from, to, bump: bool = false) passes the flag on.   (not tested here)

# src/presentation/drag_rules.gd   class_name DragRules   (all static, pure)
static func classify(d: float) -> StringName                  # &"snap_back" (d < 0.5), &"soft" (0.5 <= d < 1.0), &"bump" (d >= 1.0)
static func distance(delta: Vector2, cell_size: float) -> float   # |larger-axis component| / cell_size (never negative; never clamped by the board)
static func resolve(from: Vector2i, delta: Vector2, cell_size: float) -> Dictionary
#   {"action": "none"|"swap", "from": Vector2i, "to": Vector2i (the neighbour on the winning axis, may be off the board), "d": float, "class": StringName, "bump": bool}
#   delta = the finger position at lift-off minus the touch-down position (pixels). Decided from that last position only. snap_back -> action "none", bump false.

# src/presentation/tension_view.gd   class_name TensionView   (all static, pure)
static func stretch_offset(d: float) -> float                 # d for d <= 0.5, else 0.5 + 0.5 * (d - 0.5); capped at 1.1
static func armed_cells(board: BoardModel, from: Vector2i, to: Vector2i, d: float) -> Array[Vector2i]
#   the specials a lift now would bump (IR-157, IR-158 incl. the one-Crane choice); [] for d < 1.0, a plain dragged piece, a Jade Orb neighbour, a refused swap; never changes the board
```

- **Flag default false.** `MatchResolver.swap(board, from, to)` and `swap(board, from, to, false)` give the SAME event list (checked in `test_crane_knock_ir144.gd` and `test_bot_soft_ir160.gd`). A true flag on a plain dragged piece, on a refused swap (IR-52) or on a plain swap that makes no match changes nothing (snap-back as before, moves unchanged).
- **New event `bump`** (replaces `crane_bump`, which no longer exists): one per bumped special, `cells = [L, own_cell]` (L = the dragged special's cell after the swap), `cell = own_cell`, `data.kind` = `"rocket_row"`, `"rocket_col"`, `"firecracker"` or `"crane"`. Order of events: `swap`, the swap's match events, all `bump` events (lowest, then left-most), then the dragged special's own events, fall/refill, then each waiting special in list order. A bumped special is lifted at the bump (cell emptied, no hit, no clear event of its own) and fires from its own cell as a normal set-off special (`rocket_fire`, `blast`, `crane_target/takeoff/landing`).
- **Who bumps and who is bumped:** only the dragged special, from L. Bumped: uncovered Rockets, Firecrackers touching L on the other three sides, plus at most ONE Crane (straight ahead in the drag direction, else the lowest then left-most). Never: a Jade Orb, a covered special, a diagonal or two-away special, the other swapped cell A, anything across a hole or the board edge. A bumped special bumps nobody (no carry). No bump for a tap, booster, fall, refill, cascade, Crane made by a match, soft swap, or a refused swap.
- **Combos (IR-159):** a flagged special + special swap bumps on top of the combo; the combo goes first. Crane + Crane + a touching Crane = 4 flights (3 from L, 1 from the extra Crane's own cell, each with its own IR-49 target). Jade Orb + Jade Orb never bumps.
- **Plan (IR-144, one knock):** `crane_knock` steps: step 0 = the dragged special at L (lunges toward a bumped cell), step 1 = every bumped special together (start 0.10 s, duration 0.10 s, rise about 0.3, shift about 0.15). No step 2 ever. A soft swap draws none. The 3.0 s cap and Skip (`needs_skip`) hold with the 4th flight.
- **Bot (IR-160):** `LevelBot.choose_move` returns moves with no `"bump"` key (or false); no script under `tools/level_bot` or `tools/validate_level` passes a true flag. `LevelBot.run()` keeps its dictionary unchanged (the golden test compares it whole). The CLI `level_bot.gd` prints the line `bump setting: soft` and writes the key `"bump_setting": "soft"` into the JSON file given by `--out` (not into `run()`'s dictionary).
- **Not tested, left as written in the spec:** the live drag drawing (IR-156), the tap tolerance (OQ-247 (a)), the idle hint showing a pull (IR-157 T11 checks only that no level file or hint field names a bump).
- **Spec deviations in the tests (reported to rules-keeper):** IR-157 T10 puts the bramble at (6,6) (inside the Firecracker's 3x3, outside row 4) because the spec's (0,8) is not covered by that blast; IR-157 T2 puts a second Rocket at (1,4) as a "two cells away" check but asserts only the first waiting special, not the full firing order.

## 44. Tutorial prompt band (IR-161; IR-123, IR-124, IR-150 CHANGED; owner playtest round 6, 22 Dec 2026; OQ-248 defaults) - NEW API, presentation only
Tests: tests/greybox/test_prompt_band_ir161.gd (real greybox scene, throwaway save) and the round 6 additions at the end of tests/greybox/test_portrait_clearance_ir150.gd (five sizes; gap 4% to 5%; portrait 1.5 x 210 = 315 px within 10%).
Sizes: 390x844, 360x800, 540x960, 820x1180, 768x1024. All new rects are in VIEW pixels (what the player sees, any scale of the bubble included). The IR-150 `portrait_rect()` / `box_top()` stay bubble-local.
```
44.1  GreyboxScene.set_view_size(vp: Vector2) -> void   sets the scene's size to vp, runs the layout and re-places a showing prompt (test replacement for resizing the window)
      GreyboxScene.board_scale() -> float               board_grid cell size / UiLayout.CELL_SIZE (at most 1.0); the layout shrinks this first on a short phone, then the text
44.2  PromptBubble (instance, view px): box_rect(), ribbon_rect(), portrait_view_rect() (the portrait TextureRect's rect), tail_rect() (Rect2() / zero size when no tail),
      prompt_rect() = union of box, ribbon and portrait rects (tail NOT included), text_size() -> int (<= PromptBubble.TEXT_SIZE), text_fits() -> bool (every character inside the box)
44.3  PromptBubble.band_rect(viewport: Vector2, board_rect: Rect2, booster_top: float) -> Rect2   static. OQ-248 A: top = board_rect.end.y, bottom = booster_top, inside the viewport.
      Levels 1 to 10 (empty booster row): the test passes booster_top = viewport.y. The scene's real prompt_rect() must lie inside it.
Board rect read by the tests = GreyboxScene.board_frame (cells plus frame). Goal counter and top bar = hud.top_strip_rect(); booster row (level 11 and later) = hud.bottom_strip_rect(); both exist already.
Tail (OQ-248 c A): thinner side <= 0.25 cell; it is the only part of the prompt that may touch the board. Hand drag path = the two hint cells' union grown by 60 px (half the 120 px hand).
Cases: 1 no overlap with the board (box, ribbon, portrait, prompt rect) for 1.start, 1.first_move, 3, 12, 26 at all five sizes; 2 prompt + tail inside the viewport; 3 goal counter / top bar / boosters / hand path clear;
4 a 140-character line at 360x800 fits (text_fits), text_size <= normal, board_scale <= 1.0, every cell on screen and tappable; 5 gap 4% to 5% in the scene, a first-move touch on cells (4,0), (4,1), (1,0), (7,1)
is accepted (BoardInput.selected == cell) and is not under the bubble; 6 events, board and moves are identical with and without the prompt; the bubble's own touch still dismisses it (IR-124).
```

## 45. Effect pictures (assets/fx/; IR-133, IR-139, IR-140, IR-152; owner handoff 22 Dec 2026, board-art keys section 27) - NEW API, presentation only
Tests: tests/fx/test_fx_art_ir133_139_140_152.gd. Pictures: assets/fx/<name>.png (256 px) and <name>_128.png.
```
src/presentation/fx_art.gd   class_name FxArt   (all static)
FxArt.kind_name(kind: StringName) -> String      &"orb_ball"->"fx_orb_ball", &"spark"->"fx_spark", &"dust_puff"->"fx_dust_puff" (Crane landing thud, landing pieces),
                                                 &"rocket_flame"->"fx_rocket_flame", &"firecracker_burst"->"fx_firecracker_burst" (blast and Rocket + Firecracker), &"wing_swish"->"fx_wing_swish"
FxArt.texture(name: String) -> Texture2D         the 256 picture from assets/fx/<name>.png; if the file is missing a plain code-drawn shape (never null)
FxArt.is_fallback(name: String) -> bool          true only when the file is missing
FxArt.file_for_size(name: String, draw_px: float) -> String   "res://assets/fx/<name>_128.png" when draw_px < 128, else "res://assets/fx/<name>.png"
FxArt.texture_for_size(name: String, draw_px: float) -> Texture2D   the picture of that file (128x128 or 256x256), same fallback
FxArt.break_name(obstacle: String) -> String     accepts "OB-nn" ids and words. DEFAULT MAPPING (the spec only says wood shards for a bramble):
     rock/stone: OB-06 pillar, OB-12 frozen idol -> fx_break_rock;  goo/dew/moss: OB-03, OB-04, OB-10 -> fx_break_goo;
     gourd, mummy, shrine: OB-17, OB-07, OB-05 -> fx_break_dust;  wood: OB-02 bramble, OB-08 paper screen, "crate" -> fx_break_splinter;  unknown -> fx_break_dust
FxArt.flame_rotation(direction: Vector2) -> float   radians to rotate fx_rocket_flame (it points DOWN): (0,1) -> 0, (0,-1) -> +-PI, (1,0) -> -PI/2, (-1,0) -> PI/2
FxArt.burst_draw_size(cell_px: float, footprint: int) -> float   max(48.0, cell_px * footprint): the Firecracker burst is never drawn under 48 px
FxArt.swish_tint() -> Color                      no channel below 0.95 and at least one at 1.0 or more (brightened); tint * raw mean colour (clamped) is at least as bright as the raw picture
FxArt.swish_backdrop() -> Color                  darker strip colour with alpha in (0, 0.6] laid under the swish on the board
```
- **Swish contrast (documented threshold):** relative luminance (sRGB to linear, Rec.709), ratio (hi+0.05)/(lo+0.05) between the tinted swish's mean opaque colour and the beige board (236,224,200) blended with `swish_backdrop()` must be >= 1.6. The raw cream swish on plain beige is about 1.0, which is why brightening alone cannot work and a darker backdrop is part of the API.
- **Orb ball:** `kind_name(&"orb_ball")` is `fx_orb_ball`; no kind or break name is ever `fx_orb_glitter`, and no .gd under src/ or scenes/ (except fx_art.gd) may contain the text `fx_orb_glitter`.

### 44.4 RELAXED IR-161 (22 Dec 2026, "relax banner rule") - details (2), (4), (6), tests 3 and 7 to 11
From level 11 the band runs to the bottom safe edge and the banner may cover the booster row; board scale is 1.0 on level 12. Only the booster-needed state keeps the row clear
(band bottom = hud.booster_bar_top(), board may shrink): IR-119 forced step pending on 11/23/29/36, a prompt whose target kind is "button" (the "unlock" prompts), a booster armed, or the Peach Toss pop-up open.
```
GreyboxScene.booster_needed() -> bool          true exactly in the booster-needed state above (the layout reads the same value)
GreyboxScene.tap_view_point(p: Vector2) -> void a touch at view point p routed as a real touch is: a touch on the bubble dismisses it; a touch that lands on a booster button
                                                (also one under the banner) dismisses/hides the banner at once and presses that button; no move is spent by the touch itself
```
Tests (tests/greybox/test_prompt_band_ir161.gd): T3 (levels 3, 12, 26) no longer checks the booster row; T7 level 12 at five sizes: board_scale 1.0, booster_needed false, prompt end <= safe edge; T8 levels 11/23/29/36 forced step: booster_needed true,
row clear, button rect on screen and not under the prompt, pressing arms it; T9a/b/c unlock prompt / armed Hoof Tap (level 12) / open Peach Toss pop-up (level 26, all four boosters unlocked): booster_needed true, row clear;
T10 level 12: tap_view_point on the Hoof Tap button -> banner gone, armed_hero_booster()=="hoof_tap", moves and coins unchanged; T11 board_scale 1.0 before (prompts seen), during, after the prompts, and 1.0 again after cancelling an armed booster.
Save fields used to set up: hero_unlocked, booster_uses, booster_tutorial_done (as the IR-119 tests). Removed: the old "booster row clear on every level 11+" check; no test expected scale 0.75.

### 44.5 Scene sizes used by the IR-161 tests (fix, 22 Dec 2026)
Derived from project.godot (viewport 1080x1920, stretch mode canvas_items, aspect expand): a window taller than 9:16 keeps width 1080 and grows in height (390x844 -> 1080x2337, 360x800 -> 1080x2400, 540x960 -> 1080x1920); a window wider than 9:16 keeps height 1920 and width = 1920 * w / h (820x1180 -> 1334x1920, 768x1024 -> 1440x1920). The earlier "width 1080" for the tablets was wrong. All checks unchanged.

## 46. Playtest round 7 and round 5b (IR-16 CHANGED, IR-162 to IR-166; IR-147, IR-152, IR-153, IR-140 CHANGED; owner playtest 22 Dec 2026; OQ-249 to OQ-252 defaults)
Tests: tests/match_resolver/test_finale_rockets.gd (rewritten fallback block, seed sweep, kinds, draw order), tests/presentation/test_finale_pictures_ir162.gd, test_crane_carry_ir163.gd,
test_no_stale_pictures_ir164.gd, test_smooth_ir165.gd, test_calm_board_ir166.gd; changed: test_land_bounce_ir147.gd (overshoot 0.04), test_spawn_scale_ir153.gd (max 1.00),
test_crane_thud_ir152.gd (3 px, back, no shake). Helpers: tests/helpers/picture_api.gd. The 25 ms frame check of IR-165 is NOT a GUT test (engineer's measurement tool, tools/timing/).

### 46.1 IR-16: edge launch (game rule, MatchResolver)
```
static func fire_finale(board, directions: Array = [], cells: Array = [], lines: Array = []) -> Array[BoardEvent]   # NEW 4th argument: test stub for the line draw (row or column number)
```
- A finale Rocket is placed ONLY on an uncovered plain piece (never on a special, fragment, drop item, hatchling, obstacle or covered cell). The old stubbed "fallback cell" (`cells[i]` with no plain piece) is gone.
- `rocket_fire` events of the finale carry `data.launch` = `"cell"` (event.cell = the replaced cell, `data.line` = -1) or `"edge"` (event.cell = `Vector2i(-1, -1)`, `data.line` = the row number for a row Rocket / column number for a column Rocket, `cells` = the whole line).
  An edge launch makes NO `special_created` event and never writes a Rocket onto the board. Every cell of the line is hit as IR-09/IR-41/IR-28 say (piece cleared, special set off, fragment/drop item stays, top layer one hit).
- Draws, exactly, from `board.rng` per Rocket (a stub replaces its draw): (1) direction `randi_range(0, 1) == 0` -> row; (2a) with an uncovered plain piece: `options[randi_range(0, options.size() - 1)]`, options in reading order (y outer, x inner);
  (2b) with none: `line = randi_range(0, n - 1)` with n = board height for a row Rocket, board width for a column Rocket. Never both (2a) and (2b). The tests replicate this with a `RandomNumberGenerator` seeded like the board.
- Every finale special is a Bamboo Rocket (`rocket_row` / `rocket_col`): 10 leftover moves = 10 Rockets and no `blast`, `crane_takeoff` or `orb_fire` event of its own.

### 46.2 PictureTimeline (IR-162, IR-163, IR-164) - src/presentation/picture_timeline.gd, class_name PictureTimeline, all static, pure (the engineer may choose the algorithm; the tests only call these)
```
static func pictures_at(steps: Array, cell: Vector2i, t: float, before: Dictionary = {}) -> Array[Dictionary]   # standing board pictures on `cell` at absolute plan time t
static func board_at(steps: Array, t: float, before: Dictionary = {}) -> Dictionary                              # {Vector2i: Array[Dictionary]}, cells with no picture absent
static func moving_at(steps: Array, t: float, before: Dictionary = {}) -> Array[Dictionary]                      # moving copies: falling piece, swapped piece, flying Crane, carried special, travelling Rocket mark (NOT effects)
static func expected_board_at(events: Array, t: float, steps: Array = [], before: Dictionary = {}) -> Dictionary # what the LOGIC says is on each cell at t (same shape as board_at); built from events + the plan's step times
static func board_after_skip(steps: Array, before: Dictionary = {}) -> Dictionary                                # the pictures after Skip (IR-154); equals the logic board
```
- `before` = `BoardSnapshot.piece_grid(board)` taken before the move (the plan starts from it). The engineer may also store it in the plan and ignore the argument.
- A picture is `{"kind", "color", "item", "scale": float (1.0 at rest, 0 at a pop-in's first frame), "z": int (layer order)}` with kind/color/item exactly as the piece's look (`BoardSnapshot.look_at`); moving pictures also hold `"id"`.
  A standing picture is the picture a cell shows by itself (including a pop-in, a pop-out and a waiting special); a moving copy is never listed by `board_at`. `t` before the first step = the `before` grid.
- Rules the tests check frame by frame (1/60 s): a picture is gone in the same frame its piece leaves (`pictures_at` at the step's start already lacks it); a cell never lists two pictures (a fall's or swap's moving copies are `moving_at`, not standing);
  `board_at(t)` equals `expected_board_at(events, t, steps, before)` for every cell and frame; the last frame equals the logic board; `board_after_skip` equals the logic board.
- Finale step (IR-162): the "special" step with `finale: true` holds `landing_at` (= its start time T), `pop_in` `{duration <= 0.3, keys [0.0, 1.2, 1.0]}`; for an edge launch also `launch: "edge"`, `cell: Vector2i(-1, -1)`, `line`, `direction` ("row"|"column"),
  `pop_pos` (Vector2, cell units: x <= -0.5 and y = line for a row Rocket; y <= -0.5 and x = line for a column Rocket). The k-th finale Rocket's first picture frame is T, its plain piece's picture is gone at T (and still there a hair before).
  T + pop_in.duration <= 2.25 and T < its fire step. The finale_intro ends by 2.25 s, the whole finale by 6.0 s.

### 46.3 Crane carry (IR-163) - AnimationSteps
```
the "crane_takeoff" fire step: "carry_view": {"scale": 0.45, "anchor": "under", "follows_crane": true} when "carried" is "rocket" or "firecracker"; no "carry_view" key otherwise
static func crane_state_at(flight: Dictionary, t: float) -> Dictionary    # {"pos": Vector2, "rotation": float, "size": Vector2, "bottom_center": Vector2} cell units, t seconds after take-off
static func carried_state_at(steps: Array, flight: Dictionary, t: float) -> Dictionary
#   {"visible": bool, "kind": String ("none", "firecracker", "rocket_row", "rocket_col"), "pos": Vector2, "scale": float (item size / Crane base size, 0.40..0.50, 0.45 designed), "size": Vector2 (constant over the flight),
#    "rotation": float (== crane_state_at(...).rotation), "top_center": Vector2 (within 15% of size.y of the Crane's bottom_center), "crane_in_front": true}
static func without_carry_view(steps: Array[Dictionary]) -> Array[Dictionary]   # same plan, every "carry_view" removed; all start times and the total unchanged
the fire step after the landing (blast / rocket_fire of the carried special): "carry_grow": {"from": 0.45, "to": 1.0, "time": <= 0.10}
```
The flap (`flap_hz`, `wing_open`) changes the Crane's wing picture only, never `carried_state_at(...).size` or `.scale`. Crane + Orb, Crane + Crane, a tapped Crane and a blast-set-off Crane: `carried` "none", no `carry_view`, `visible` false.
Before take-off the item is a standing picture on its cell; at the take-off frame it leaves that cell and exists once as the carried copy; after landing it is the only standing picture on the landing cell (scale 0.45) until its fire step grows it to 1.0.

### 46.4 Smooth playback (IR-165)
```
plan: a deliberate hold = a step with "hold": true and "hold_rule" in ["IR-41", "IR-142", "IR-151", "IR-140", "IR-109", "IR-01"] (the LIFT_HOLD wait, the Crane's wait after its reaction, a converted special's primed wait, the finale intro, the refused swap's swap-back)
MotionRegistry (src/presentation/motion_registry.gd, class_name MotionRegistry, all static): claim(node, property: StringName, tween: Tween) -> void   # kills the tween registered for (node, property) before, registers this one
    active_count(node, property: StringName) -> int; max_active_now() -> int; peak_active() -> int; reset() -> void      # the board view claims EVERY tween it makes
FxPool (src/presentation/fx_pool.gd, class_name FxPool, all static): prepare() -> void (idempotent; every effect picture/node is made here, before the first move of a level),
    reset_counters(), begin_playback(), end_playback(); vars runtime_loads: int, created_during_playback: int, pool_misses: int
```
The tests: (1) no stretch over 0.05 s (sampled every 1 ms) where nothing moves and no hold step runs, for plain, invalid, cascade, Rocket tap, Firecracker tap, Orb + Rocket, Orb + Crane, Orb + Orb, Crane + Firecracker and a 10-move finale; plain and cascade have no hold at all, the invalid swap only an IR-01 hold;
(2) static scan of scenes/greybox/{greybox_board_view,piece_tile,fire_fx,debris_fx,light_up_fx,ally_fx}.gd: no round/roundf/roundi/snapped*/floor*/ceil*/int( on a line that assigns or tweens a `position`/`offset` (a read such as `floori(tile.position.x / cell_size)` is allowed); the two project settings
`rendering/2d/snap/snap_2d_transforms_to_pixel` and `snap_2d_vertices_to_pixel` read false; (3) jitter: `swap_ease`, `fall_ease` + `land_offset` and a Crane's `carried_at` positions sampled every 1/60 s: at most one reversal (the designed overshoot) for a swap/landing, none for a fall or flight (steps of 0.5 px = 0.5/112 cell units or more);
(4) one tween: the real `GreyboxBoardView` (a node, `setup(board)` before the move, `play_step` driven by a test clock) plays Orb + Rocket, a Crane hit by a blast, a Crane landing: `MotionRegistry.max_active_now() <= 1` at every frame and `peak_active() >= 1`;
(5) pooling: after `FxPool.prepare()` and `begin_playback()`, 20 moves (every effect type, a finale) on the real view give `runtime_loads == 0` and `created_during_playback == 0`; `pool_misses` is printed.

### 46.5 Calm board (IR-166; IR-147, IR-152, IR-153, IR-140 CHANGED)
```
JuiceCurves / AnimationSteps.land_offset(t): "drop" peaks at 0.04 (was 0.06); the fall/spawn "land" dict has "overshoot": 0.04
AnimationSteps.spawn_scale(t): 0.6 at 0, 1.0 from 0.15 s, never above 1.00 (was up to 1.10)  (the spawn step keeps its field "scale_ease": "back" as the plan's name for the curve)
AnimationSteps.thud_offset(t, direction): 3 px at its largest, crosses rest at most once, 0 from 0.18 s; the "crane_thud" step: "push_px": 3, "ease": "back", "duration": 0.18 and NO key starting with "shake" (shake_at is removed)
AnimationSteps.has_landing(plan: Array, step_index: int, cell: Vector2i) -> bool   # the piece the fall/spawn step at step_index puts on `cell` comes to rest there (no later clear, set-off or fall of that cell); a pass-through piece has "land" none
plan: "shake" steps {"type": "shake", "source": "finale" | "orb_orb", "duration", "px"}; none for Rocket, Firecracker, Crane, Rocket + Firecracker, Firecracker + Firecracker, Orb + Rocket or cascade plans; at most one running at any moment
ShakeGate (src/presentation/shake_gate.gd, class_name ShakeGate extends RefCounted): request(source: String, now: float, duration: float) -> bool; is_running(now: float) -> bool
    # true (and the shake starts) only for "finale" / "orb_orb" and only if none runs at `now`; the board view's _shake is only called from play_step ("shake" step) or _play_shake, never from the blast or the thud
GreyboxBoardView.still_sample() -> Array[Dictionary]   # {"cell", "kind", "offset": Vector2, "scale": Vector2, "rotation": float, "color": Color}; idle motion advances in _process(delta)
the converted special's fire step (from_slot): "idle_pulse": {"max_scale": 1.03, "period": >= 1.2} and no "wobble"/"wobble_cells"; lifted "clear" steps and "crane_react" steps carry no "idle_pulse"
```
Still board (level 20 and a board with every kind of picture, 180 frames of `view._process(1.0 / 60.0)`): offset 0, rotation 0, constant colour for every picture; plain, obstacle-free pieces, fragments, drop items scale exactly (1, 1); Rocket/Firecracker/Crane/Orb scale between 1.00 and 1.03, square, frame-to-frame change <= 0.01.
The old 0.03-cell wobble test: none existed in tests/ (nothing to delete); the wobble is only asserted absent.

## 47. Playtest round 8 (IR-167 to IR-171, IR-174, IR-175; IR-122, IR-128, IR-132, IR-149, IR-151, IR-162, IR-163 CHANGED; 23 Dec 2026; OQ-253 to OQ-260 defaults) - NEW / CHANGED API, presentation only
Tests: tests/presentation/test_swap_demo_ir167.gd, test_finale_landing_ir168.gd, test_instant_chains_ir169.gd, test_no_flash_ir170.gd, test_speed_caps_ir171.gd, test_pangolin_bubble_ir174.gd, test_lantern_circle_ir175.gd,
tests/save_service/test_settings_ir174.gd. Helper: tests/helpers/round8.gd. NOT written yet (the engineer is building them): IR-172 (watchdog), IR-173 (no pile-up).
Changed old tests: test_finale_pictures_ir162.gd (the same-frame / pop-in test removed, replaced by IR-168), test_crane_react_ir151.gd (the 5.0 s asserts removed, 3.0 s stays), test_ally_free_ir122.gd (only the first pangolin has a line),
test_swap_hint_loop_ir149.gd (the hand draws no copies). Every file also compares events, the finished board and coins with a logic-only run. All numbers below are the rules' PROVISIONAL defaults.

### 47.1 IR-167 swap demo (real pieces) - GreyboxBoardView (scenes/greybox/greybox_board_view.gd), TutorialHand
```
start_swap_demo(a: Vector2i, b: Vector2i) -> void   takes the two picture nodes already on the cells and slides them; loop 1.15 s = slide 0.35 s (swap ease) + hold 0.8 s; at the loop's reset both are home in the SAME frame (OQ-253 default A)
swap_demo_running() -> bool;  swap_demo_time() -> float (0..1.15 inside the loop);  swap_demo_tick(delta: float) -> void (the view's _process calls it; tests call it with 1/60)
stop_swap_demo() -> void                            both nodes at their own cell centres, scale (1,1), rotation 0, no tween, in that frame; running false; later ticks move nothing
piece_picture_count() -> int                        piece picture nodes (never changes: no copy, no extra node, before / during / after)
cell_picture(cell) -> Node2D                        the node standing on the cell (null if none)
board_pictures_at(cell) -> Array                    visible piece nodes whose centre is inside the cell's square (a sliding piece counts where it is). During the slide only the two real nodes may appear on the two cells (no ghost); in the hold each cell holds exactly the other piece.
play_step({"type": "swap", ...}) while a demo runs ends it first (same frame, both home). A touch (the screen calls stop_swap_demo) does the same.
TutorialHand.show_swap(mover, other, cell_size, looks = {}, origin = Vector2.ZERO): adds NO node to its parent; copies_visible() is always false; the hand fingertip loop (swap_preview) stays.
greybox.gd starts the demo with board_view.start_swap_demo for the idle hint AND the first_move prompt (the source holds "start_swap_demo(" at least twice).
```
Levels 1, 5, 9: the swap comes from HintFinder.find(board, level). BoardModel hash = cells, obstacles, goals, moves, coins, rng state (tests/helpers/round8.gd model_hash): equal at every frame.

### 47.2 IR-168 finale Rocket landing (CHANGES IR-162 (1) and (6))
```
finale "special" step (finale true): "flight_start" (absolute), "landing_at" (T = the step's start), "remove_at" (R = max(T - 0.1, flight_start); ABSENT or negative for an edge launch); NO "pop_in" key
AnimationSteps.finale_remove_at(flight_start: float, landing_at: float) -> float
AnimationSteps.finale_flight_at(step: Dictionary, t: float) -> Dictionary   {"visible": bool, "pos": Vector2 (cell units, centre), "scale": float}  scale always 1.0 (OQ-254 A); pos reaches the target (the cell, or "pop_pos" for an edge launch) exactly at T and never moves away from it
PictureTimeline.pictures_at reads the step's own remove_at / landing_at: plain piece for t < R, nothing for R <= t < T, the Rocket alone at scale exactly 1.0 for t >= T
```
Empty window T - R <= 0.1 s; sampled every 1/60 s the longest empty run on the cell is <= 7 frames (6 + 1 slack, OQ-254 (b)). A single Rocket lands by 2.25 s; with 10 Rockets the landing instants are not capped at 2.25 s (they follow the pieces coming to rest); the finale_intro step ends by 2.25 s and the whole by 6.0 s.

### 47.3 IR-169 instant chains - no new function
Contact c = beam: step start + d x travel / board width (d = cells from the beam's origin to the hit cell; the spec's 0.35 s example gives 0.117 s and 0.233 s; this plan's Rocket beam has "travel" 0.25 s so the tests use the plan's own travel and a tolerance of 0.015 s);
blast drawn in one go: the blast step's start; Crane landing: the landing step's start; arrival by falling: the fall's landing (>= fall step start + 0.25). Rocket / Firecracker / Orb: special_hop.start = c, its fire step starts at c + 0.12; Crane: crane_react.start = c, take_off = start + 0.35. List order of events and plan steps unchanged.
Old holds that wait for the first effect to end (the IR-41 LIFT_HOLD wait, the Crane's wait for the first step) go away for set-off specials.

### 47.4 IR-170 no flash
Exactly one step of a swapped combo's plan has "first_motion": true; no step has type "flash", "tint" or "overlay"; first_motion.start - (swap start + duration) is within [0, 0.05]. Rocket + Firecracker: it is the "spin" (0.4 s, 6 beams). Hop, react, pop-in steps stay.

### 47.5 IR-171 speed caps (floors PROVISIONAL, OQ-256)
```
step "depends_on": int   plan index of the step this one directly follows (clear -> fall, fall -> next clear, contact -> special_hop / crane_react / fire, take-off -> landing, Orb ball -> target reaction). link = start - start of that step <= 0.4 s (the "wave" step and anything depending on it is exempt)
AnimationSteps.STEP_FLOORS: Dictionary = {"default": 0.12, "crane_react": 0.35, "crane_takeoff": 0.40, "snap": 0.0}   the only place; a "fire" step uses its name as the key, any other step its type
AnimationSteps.compress_plan(steps: Array[Dictionary], cap: float = 3.0, floors: Dictionary = STEP_FLOORS) -> Array[Dictionary]
    over cap: durations and "at" offsets x cap / T, except a step at its floor (crane_react keeps hop_time 0.2 + flap_time 0.15); steps that cannot finish by the cap become {"snap": true, "duration": 0.0, "at": cap}, in plan (= event) order, none dropped or merged
```
build() applies it: every plan (JM.total) <= 3.0 s, every link <= 0.4 s; a Crane flight with a dependent landing is 0.40 s; Orb + Orb wave 0.8 to 3.0 s; Skip (skip_at) shows the logic board. The 200-seed fuzz is R8.fuzz_case(seed).

### 47.6 IR-174 pangolin bubble
```
AnimationSteps.build(events, before, after, allies_freed_before: int = 0, pangolin_bubble: bool = true)
    ally_free steps keep roll_to / roll_seconds / cell / blocks false for EVERY creature; new "show_bubble": bool (true only when pangolin_bubble and allies_freed_before == 0 and it is the first ally step of the move); "line": "Thank you!" when shown, "" otherwise; "bubble": 0.8 when shown, 0.0 otherwise
AnimationQueue.play(events, before, board, allies_freed_before: int = 0, pangolin_bubble: bool = true)     greybox.gd passes save.setting("pangolin_bubble")
GreyboxBoardView.bubble_label() -> Label   one Label made in setup, reused (text, visible); the view holds exactly one Label; playing ally steps adds no Label (only the rolling pictures)
SaveService.setting(key: String) -> Variant;  SaveService.set_setting(key: String, value: Variant)   file key "settings": {"pangolin_bubble": bool}; missing key or map reads true; SaveFile.SCHEMA_VERSION 3 -> 4; older saves get the default once; no UI toggle (home view and popups do not mention it)
```
### 47.7 IR-175 lantern circle
```
ObstacleTheme.lantern_marks(content: Dictionary, rect: Rect2) -> Array[Dictionary]   exactly one {"shape": "circle", "color": PieceArt.COLORS[content.color], "center": Vector2 (inside rect), "radius": float}; pure, no random call, independent of hp
draw_lantern_marker draws that circle only: its source holds "lantern_marks(" and none of PieceArt.draw_shape, draw_texture, draw_arc, draw_polyline, draw_colored_polygon, randi, randf, and at most one draw_circle
```

### 47.8 IR-172 watchdog and IR-173 no pile-up (REAL API, built; tests only read it)
```
AnimationQueue.watchdog_count: int           times a move was snapped (deadline = max(still_time, total_duration) x slow_motion + 1.5 s real, taken in play_steps; 3.0 s before the plan exists)
AnimationQueue.THREAD_EVENTS = 120, WATCHDOG_EXTRA = 1.5, THREAD_WAIT = 1.5
AnimationQueue.plan_ready                    sent once per move, also when the thread plan is empty or late (it is then built directly, printing "WATCHDOG: plan was not ready ...")
AnimationQueue.skip()                        pressed while the plan is being built it is honoured (play_steps(steps, gen, keep_skip))
fire: prints "WATCHDOG: move animation exceeded <x>s, snapped to final state", calls stage.cancel_effects() then stage.sync_to_board() (if the stage has them), emits finished once; the old coroutine ends quietly
GreyboxBoardView._end_move(tile, tween_id: int), face_rocket(tile): no error when board == null (after clear())
```
Static scan of awaits (test_watchdog_ir172.gd): allowed = `get_tree().process_frame` inside a loop with a time or generation exit, `create_timer(`, `wait_or_timeout(`, and the queue's own `play_steps(` / `_wait_until(`. Any other await in src/presentation, scenes, src/ui, src/board fails the test and is listed.
Counters used by test_no_pileup_ir173.gd (existing, nothing new needed): FxPool/"Effects" layer children, SceneTree.get_processed_tweens() (live ones), MotionRegistry.max_active_now(), GreyboxBoardView._timers, signal connections, Performance OBJECT_NODE_COUNT / OBJECT_ORPHAN_NODE_COUNT. Names the spec lists but the code does not have (FxPool.active_count, MotionRegistry.total_active, non_board_node_count, MoveWatchdog.fired_count) are replaced by these.

## 48. Playtest round 9 (IR-176 to IR-186; IR-16, IR-109, IR-162, IR-164, IR-168 CHANGED; 23 Dec 2026; OQ-261 to OQ-270) - NEW / CHANGED API, presentation only except IR-183 (finale order, OQ-262 Option A APPROVED)
Tests: tests/presentation/test_stuck_board_ir176.gd, test_no_leftover_pictures_ir177.gd, test_no_flicker_ir179.gd, test_empty_cells_ir180.gd, test_hit_specials_ir181.gd, test_merged_specials_ir182.gd,
test_finale_appear_ir183.gd, test_board_shape_ir184.gd, test_gourd_centred_ir185.gd, test_dew_orb_ir186.gd; tests/greybox/test_booster_nudge_ir178.gd; changed: tests/match_resolver/test_finale_rockets.gd,
tests/presentation/test_finale_plan_ir109.gd, test_no_stale_pictures_ir164.gd (finale case); REMOVED: tests/presentation/test_finale_landing_ir168.gd (replaced by IR-183). Helper: tests/helpers/round9.gd.
The tests name the engineer's functions where the spec leaves them open; a missing function fails ONE test with "missing API". Numbers are the rules' defaults (provisional unless said).

### 48.1 IR-176 stuck board
```
MotionRegistry.total_active() -> int            every valid registered tween (0 after any repair / watchdog fire / cancel_effects)
MoveWatchdog (src/presentation/move_watchdog.gd, extends Node)
   var view: GreyboxBoardView; var is_locked: Callable (() -> bool); var level_id: int; var move_no: int
   func tick(delta: float) -> void              real seconds; _process calls it, tests call it with 1/60. Stall: is_locked true AND MotionRegistry.total_active() == 0 AND no pending view timer for 0.5 s
                                                -> snap every picture to its cell, log, emit repaired("stall"), count. Audit (every 0.5 s while NOT locked): a picture > 0.5 px off its cell with no tween on it
                                                -> snap, ONE log line listing every such cell, repaired("offcell").
   func begin_lock(plan_seconds: float = -1.0) -> void   arms the deadline (plan + 1.5 s, or 3.0 s when < 0); at the deadline: snap, cancel effects, "WATCHDOG ..." line, repaired("deadline"), fired_count + 1
   func end_lock() -> void
   signal repaired(kind: String)                "stall" | "offcell" | "deadline"
   static var fired_count, stall_count, offcell_count: int;  static func reset_counters() -> void
log lines (printed): "STALL repaired: level=<id> move=<n> locked_s=<x> pieces_off=<k>"; "OFFCELL repaired: level=<id> cells=<list of (x, y)>"; "WATCHDOG ..." (the existing queue line "WATCHDOG: move animation exceeded ..." counts)
AnimationQueue: a watchdog fire also adds 1 to MoveWatchdog.fired_count; after `finished` or a fire it calls stage.audit_pictures() when the stage has it (also IR-177)
greybox.gd owns a MoveWatchdog, and every `set_busy(true)` site is paired with begin_lock( (the test counts both in the source)
```
Settled state (round9.gd settled_problems): each cell tile at its cell centre within 0.01 px, scale 1 (a special 1.00 to 1.03), rotation 0, alpha 1, no live tween on position/scale/rotation/modulate. Repairs never touch the model (hash, moves).

### 48.2 IR-177 no leftover pictures
```
every piece picture node (view tiles, waiting-special ghosts, edge Rockets) is add_to_group("piece_pictures")
GreyboxBoardView.view_piece_picture_count() -> int      group scan under the view, not counting nodes queued for deletion
GreyboxBoardView.audit_pictures() -> Dictionary         ViewAudit.run(self, level id)
ViewAudit (src/presentation/view_audit.gd): static run(view, level_id := 0) -> {"extra": int, "missing": int} (frees extras, rebuilds missing, logs "PICTURES repaired: level=<id> extra=<k> missing=<m>", repair_count += 1 only when it repaired); static var repair_count; static reset_counters()
GreyboxBoardView.clear() / setup(): free EVERY child of the piece layer (orphans included)
```
Occupied cells = BoardSnapshot.piece_grid(board).size() (the tests read it that way; no BoardModel.occupied_count needed). Level 18 holds 33 piece cells (the 65 playable cells minus its pillars); the spec's "65" is read as playable cells, see 48.10.

### 48.3 IR-178 booster nudge
```
LevelSession.last_refusal() -> Dictionary     {"reason": "booster_tutorial_pending", "booster": "<id>"} after a refused swap / tap while the step is pending; {} after an accepted move or a use
GreyboxScene.booster_nudge: Label (ONE reused node in the prompt band, never over board_frame); booster_nudge_text() -> String ("" when hidden); booster_nudge_left() -> float (2.0 at a refusal, restarts on a new one)
text "Tap the <Hoof Tap|Tail Slam|Peach Toss|Feather Fan> first!"; the hand is the scene's prompt_hand on that booster's button (within 60 px of booster_rect) from the first refusal until armed or Skip
GreyboxScene._do({"action": "swap", "from", "to"} | {"action": "tap", "cell"}) is the refusal path; arming = hud.booster_pressed, then GreyboxScene._use_hero_booster(cell)
```
### 48.4 IR-179 no flicker
```
project: rendering/2d/snap/snap_2d_transforms_to_pixel = false, snap_2d_vertices_to_pixel = false (both exist in 4.7.2, false today), rendering/textures/canvas_textures/default_texture_filter = 2 (is 1 today)
imports: mipmaps/generate=true on assets/board/{piece_r,y,b,g, special_crane,firecracker,orb,rocket_col,rocket_row, item_soul_fragment, obstacle_ob11, crane_fly_a,b,c,hit}.png.import (all false today)
effective filter of a piece tile = LINEAR_WITH_MIPMAPS (tile's own texture_filter, a parent's, or the project default 2)
FlickerProbe (tools/timing/flicker_probe.gd, class_name FlickerProbe, static): return_share(frames: Array of Image) -> float; report(per_move: Dictionary name -> share) -> {"worst", "worst_share", "ok" (all <= 0.01)}
```
Spec question for rules-keeper: IR-179 (5) says a slide's progress never decreases, yet IR-145's swap overshoot (0.10) is not in the listed `bounce` windows; the test allows ONE direction change in the swap ease (as IR-165 (3) does).
T3 (30 Dec 2026, producer decision): sampled at fixed 1/60 s steps; two live pictures on one spot fail in any frame, except (a) the swap's own two pieces for one frame and (b) two pictures that are BOTH above the visible board (cell y < -0.5, off-screen spawn staging), which are ignored. mark:N effect pictures on a piece and column crossings on the board still count.
### 48.5 IR-180 empty cells
No new function. The plan removes each cleared piece at contact + 0.12 s (row Rocket: s + j x travel / 9 + 0.12 for column j; a column Rocket one cell after another) and starts the fall / refill per cell; measured by tests/presentation/test_empty_cells_ir180.gd with PictureTimeline.board_at + moving_at (falling copy id "piece:<destination cell>").
### 48.6 IR-181 hit specials
```
"special_hop" and "crane_react" steps of a SET-OFF special: "knock": true, "contact": <absolute c> (= "start" within 1/60 s); a "clear"/"pop"/"hit_flash"/"flash" step never lists that cell unless in its "lifted" list
```
### 48.7 IR-182 merged specials
No new function. Combos fire from ONE cell (OQ-269): both specials stay on their cells from the swap's end until the combo's first fire step / first motion; Rocket + Firecracker through the spin; Orb until its first ball leaves. Mostly regression guards (they pass today).
### 48.8 IR-183 finale (OQ-262 Option A APPROVED; gap 0.15 s and hold 0.3 s provisional)
```
MatchResolver.fire_finale(board, directions, cells, lines): draws ALL N Rockets first in order 1..N (per Rocket: direction, then cell among uncovered plain pieces not yet taken, else the edge line); each finale special_created and each
   finale-origin rocket_fire carries data.finale_index (1..N); then all N fire in draw order in ONE resolve (set-off Rockets fire once); then ONE settle. board.moves ends 0. Event order: all special_created, the fires and blasts, then the first fall / refill.
finale "special" step: "appear_at" (= start), "counter_after" (N - k); no flight_start / landing_at / remove_at / pop_in; edge launch keeps launch/pop_pos/line/direction; waits between appearances: hold true, hold_rule "IR-109"
every finale-origin rocket_fire step starts in one frame T_go (0 to 0.3 s after the last appearance); last appearance <= 2.25 s; total <= 6.0 s
final "sync" step carries "moves": 0
FinalePlan.build(n): appear_starts[N], gap = min(0.15, 1.5 / N), go_at, fire_starts (all go_at), fire_duration <= 0.25, counter_after_each [N-1..0], end <= 6.0, coins; no flight_starts, no from
```
### 48.9 IR-186 dew + Orb (OQ-270 default: "clears dew" = "puts dew down")
```
"dew_given" steps: "appear_at" (absolute contact time: beam s + d x travel / 9, ring time, ball landing) and "duration" <= 0.2 (grow-in); one per dew_given event; none for a cell that already had dew or a surviving goo cell
PictureTimeline.dew_at(steps, before_dew: Array, t) -> Dictionary {Vector2i: grow share 0..1};  dew_after_skip(steps, before_dew) -> Array;  const DEW_Z: int (below every piece picture's "z")
```
### 48.10 IR-184 board shape
```
BoardFrame (src/presentation/board_frame.gd, class_name BoardFrame, static): frame_segments(cells: Array[String]) -> Array of {"cell": Vector2i, "side": "top"|"bottom"|"left"|"right"}; background_cells(cells) -> Array[Vector2i]
GreyboxScene.drawn_frame_segments() -> Array (same shape); drawn_background_count() -> int; the cell size and board position of Level 18 equal a full 9x9 level's
```
### 48.11 IR-185 gourd
```
ObstacleTheme.gourd_rect(cell_rect: Rect2, key: String) -> Rect2   key GOURD_SEALED_KEY | GOURD_OPEN_KEY; square (cell - 6 px) shifted so the opaque-pixel centre is on the cell centre (within 0.5 px); used by the sealed draw and by _gourd_pulse
```
The art today is off-centre by 8.4 px (sealed) and 7.1 px (open) at a 58 px square, so gourd_rect must correct it (or the new art must be centred).

## 49. Playtest round 10 (IR-187 to IR-195, 24 Dec 2026; OQ-271 Option A, OQ-273 only the three words, numbers provisional)

Helper: `tests/helpers/round10.gd` (R10): `scene_on(test, board)` builds a real `GreyboxBoardView` + `AnimationQueue`; `play_recorded(test, s, move)` records EVERY rendered frame (each node of group `piece_pictures`: position, scale, visible, kind, color, z, tween count); `covered`, `longest_empty` read the screen. Needs only existing classes (`view.cell_size`, `BoardInput.cell_center`, group "piece_pictures", `GreyboxPieceTile.look`). Tests: `tests/presentation/test_special_grow_ir187.gd`, `test_fall_start_ir188.gd`, `test_chain_start_ir189.gd`, `test_frame_log_ir190.gd`, `test_no_callouts_ir191.gd`, `test_lantern_outline_ir193.gd`, `tests/game/test_target_log_ir192.gd`, `tests/boosters/test_peach_toss_preview_ir194.gd`, `tests/tutorial/test_prompts_round10_ir195.gd`.

### 49.1 IR-187 new special grows
```
AnimationSteps: const GROW_FROM = 0.4, GROW_TIME = 0.35, GROW_PEAK_MAX = 1.04, GLIDE_TIME = 0.15, QUIET_TIME = 0.5
AnimationSteps.grow_scale(t) -> float                 t s after t0: 0.4 at 0, >= 0.70 at 0.175, 1.0 at 0.35 and after, max <= 1.04, one overshoot, no second rise
AnimationSteps.grow_scale_cut(t, cut_at) -> float     the same curve, but exactly 1.0 from cut_at on (a hit inside the growth ends it, IR-187 (6))
AnimationSteps.glide_pos(from: Vector2i, to: Vector2i, t) -> Vector2    cell units: from at 0, to at >= 0.15, never moves away from `to`
plan, match-made special (not finale): the "special" step starts WITH its clear step (within 1/60 s) and holds "grow": {"from": 0.4, "duration": 0.35, "peak": <= 1.04}, "quiet_until": 0.5
   the clear step of that match: "glide_to": <special cell>, "glide_cells": the cleared cells except the special's cell, NO "scale_keys", "duration" 0.15 (the removal time r is t0 + 0.15)
   one "spark" step per special: {"type": "spark", "cell", "duration" <= 0.35, "art": "fx_spark", "blocks": false, "lead": 0.0}, starts with the special step; the plan ends >= t0 + 0.35
   no "squash" / "thud" / "bounce" / "hint_wiggle" step lists the special's cell before t0 + 0.5
converted specials (Orb + Rocket / Firecracker / Crane) and Crane + Crane's extra Crane: the fire step (from_slot) / the "special" step holds "grow" (same numbers), NO "pop_in";
   "idle_pulse" gets "starts_after": 0.5 (seconds after its landing); first fire >= last landing + 0.35; the swap to the last growth end <= 0.65 s (was 0.60, question to rules-keeper); plan <= 3.0 s
PictureTimeline: a special's picture scale follows grow_scale from its t0; moving_at lists the gliders as {"id": "glide:<cell>", "scale": 1.0, "pos": Vector2 (cell units)} until t0 + 0.15
view: the tile's scale is written by ONE tween (MotionRegistry.active_count(tile, "scale") <= 1); the idle pulse starts at 1.0 at t0 + 0.5; FxPool plays fx_spark from the pool
```
Updated old tests: test_pop_scale_ir146 (clear steps with "glide_to" skipped), test_converted_visible_ir140 (grow, 0.35 s, 0.65 s), test_orb_projectiles_ir139 (0.65 s), test_no_flash_ir170 ("grow"), test_calm_board_ir166 (note).

### 49.2 IR-188 fall and refill
No new function. A cleared cell is refilled within ONE frame (1/60 s, measured on PictureTimeline at 1/480 s steps, the removal r = when the "dying:<cell>" copy ends); `AnimationSteps.FALL_GAP` (0.02 today) must be <= 1/60 or removed;
STAGGER between columns must not delay a column's fall past one frame of its clear (the test measures it); on the BUILT scene: every cell of a Rocket row empty <= 0.25 s (+3 frames of jitter), each falling picture's y grows in every frame from its first move to its landing, one position tween (`MotionRegistry.active_count(node, "position") <= 1`).
Static scan: any line of src/presentation/animation_queue.gd, animation_steps.gd, plan_timing.gd, scenes/greybox/greybox_board_view.gd, greybox.gd with `create_timer`, `await ... timeout`, `OS.delay` or `"type": "wait"` needs the comment marker `WAIT-OK IR-<id>` (same or previous line), id in IR-01, IR-109, IR-140, IR-151, IR-183.

### 49.3 IR-189 chain steps
```
every step with "depends_on" >= 0 (the Orb + Orb wave excepted) holds "cause_done" (absolute plan seconds: a fall's last landing, a beam / blast / landing contact, the end of a named hold)
   start - cause_done in [0, 1/60]; or the step holds "hold_rule" in IR-01 | IR-109 | IR-140 | IR-151 | IR-183
every "wait" step holds "hold": true and a "hold_rule" of that set (the Crane-hits-Rocket wait of 0.25 s has none today)
no step depends on a "spark" or on a special's growth (decorations are never a cause)
```

### 49.4 IR-190 frame-time log
`FrameLog` (tools/timing/frame_log.gd, class_name FrameLog, static): `MOVES` (plain_3, invalid_swap, cascade_3, rocket_tap, firecracker_tap, crane_firecracker, orb_rocket_7, orb_crane, orb_orb, finale_10), `ORDER` (l1_first, l17_first, l1_repeat, l17_repeat, l17_fresh), `summarise(frame_ms) -> {frames, median, p99, max, over_25}`, `node_counts(root) -> {pictures, effects, tweens, nodes}`, `compare(a, b) -> {median_diff (b - a), p99_diff, flags}` (flags "median_ratio" when over 1.5 x, "slow_frame:<label>:<ms>:<step>" per frame over 25 ms), `leak_flag(first, repeat) -> bool` (pictures_at_start), `report(blocks, machine, build) -> String` (read-only). Window tool `tools/timing/frame_compare.gd` (SceneTree) uses it on level_001 and level_017.

### 49.5 IR-191 no callouts
`ComboCallout.word_key(n) -> ""` for every n (cascade_count stays); `ComboCallout.show_word(...)` shows nothing, `is_showing()` false; `static var ComboCallout.shown_total: int` stays 0; `GreyboxScene._show_combo_word()` shows nothing and clears `_combo_key`; the "Level won!" panel stays. The three pictures may stay unused. test_combo_callout.gd: word_key tests changed to "".

### 49.6 IR-192 targeting log
`TargetLog` (src/game/target_log.gd, class_name TargetLog, static): `lines_for(board_after, events, level_id, move_no) -> Array[String]` (read-only), `write(...)` (print one line each, returns them), `top_reach(lines) -> int`, `report(lines) -> String` ("<k> of <n>"). Line: `TARGET level=<id> move=<n> kind=<rocket_row|rocket_col|firecracker|crane|orb_tap|finale_rocket|orb_converted> from=<x,y> area=<cells> goal_hits=<k> goal_hits_top3=<m> rule=<IR-49 goal=OB05 hits_left=2 | player | IR-16 draw | IR-24 draw> goals_left_top3=<n>`. "top" = rows 0 to 2.
Open question to rules-keeper: the shrine (3,2) is in row 2 yet IR-192 test 1 says `goal_hits_top3` 0 for a Crane on it, and test 2 says 4 for the row-2 Rocket while the shrine is in row 2 too. The tests assert only `>= 4` for test 2 and nothing for test 1's value.

### 49.7 IR-193 lantern outline
`ObstacleTheme.lantern_marks(content, rect)` returns 3 entries in draw order: `{"part": "fill", "shape": "circle", "color", "center", "radius"}` (as IR-175), `{"part": "outline", "shape": "ring", "color": one dark brown, "center", "inner": Rf, "outer": Rf + w}` (w >= 2 px, 6 to 10% of the outer diameter), `{"part": "ring", "shape": "ring", "color": cream / white with a <= 0.7, lighter than every palette fill, "center", "inner", "outer"}` (3 to 5% of the diameter, inside the fill with exact fill colour inside and outside it). `draw_lantern_marker` draws exactly these, no node, no texture, no random. IR-175 test updated (fill read on the "fill" entry, 3 entries, up to 3 circle calls).

### 49.8 IR-194 Peach Toss preview
`GreyboxBoardView.show_line_preview(cell)`, `hide_line_preview()`, `line_preview() -> Dictionary` ({} hidden; else {line: {"cells", "arrows": [first, last], "bright"}} for each of `BoosterService.PEACH_LINES` plus "tapped": cell), `set_line_pressed(line)`, `line_preview_node_count()`. Cells come from the EXISTING `BoosterService.peach_line_cells(board, cell, line)` (the spec's `peach_toss_line_cells` is that function). `GreyboxScene._show_line_popup()` shows / hides it with the pop-up; a refusal for coins keeps both.

### 49.9 IR-195 tutorial structure
`data/tutorial/prompts.json` rows `23.unlock`, `23.after_first_use`, `29.unlock`, `29.after_first_use`, `36.unlock`, `36.after_first_use` and a `target` on `26.start`, `34.start`, `38.start`; every entry `{"speaker", "target": "button" | "button+cell" | "button+cell+lines" | "none", "text" | "pending": true}`; `TutorialPrompts.MOMENTS` / `moments_table` gain "23", "29", "36"; `check()` accepts pending without text; `pending_ids(path)`, `release_check(path)`, `shown_text(id, line, release)`. The LevelSession triggers work like level 11's (IR-124); the release guard test T5b is `pending()` while ids are pending (OQ-277).

## 50. Playtest round 10, owner answers (24 Dec 2026): IR-196 Crane aim by blast value for a carried Rocket or Firecracker (GAME RULE CHANGE), IR-197 effect preload, IR-194 (8) pop-up clear of the arrows, IR-195 exact tutorial text, IR-183 / IR-109 finale step, IR-192 new log fields

Tests: `tests/match_resolver/test_crane_aim_ir196.gd` (NEW), `tests/presentation/test_fx_preload_ir197.gd` (NEW), `tests/boosters/test_peach_popup_rect_ir194.gd` (NEW), `tests/tutorial/test_prompts_round10_ir195.gd` (REWRITTEN),
`tests/game/test_target_log_ir192.gd` (T1 changed, T6 new). Old tests updated for the new rules are listed in 50.7. Defaults read (narrowed 24 Dec 2026): IR-196 applies to a Crane carrying a Rocket or Firecracker only, V = number of targets, OQ-279 (fragment first stays), OQ-280 (a) (now moot: a plain Crane stays on IR-49;
(b) no `after_first_use` prompt after the Skip link; (c) all three of bubble, nudge and standing label stay), OQ-281 (no spot: nearest least-overlap spot, the test reports the size), OQ-282 (the 50 ms limit is hard for loading).

### 50.1 IR-196 Crane aim (src/match/), NARROWED 24 Dec 2026 to a Crane CARRYING a Rocket or Firecracker
```
CraneBlastValue.value(board, landing: Vector2i, carried: String) -> int     CHANGED: V = T, the number of targets in the area (no plain pieces, no 10x, no drop-item bonus).
   carried "rocket_row" (the whole row), "rocket_col" (the whole column), "firecracker" (3x3, off-board cells skipped) are the aiming cases.
   carried "" (a plain Crane): the area is the landing cell alone, so the value is the number of targets on that one cell (0, 1 or 2). It is a PURE HELPER that nothing uses to aim: a plain Crane, Crane + Crane and Crane + Jade Orb use IR-49.
   T = IR-196 (3): each obstacle once on its top layer (multi-cell, shrine, lantern once), an uncovered dew cell once per cell, a dew cell that is also another unfinished goal's top layer counts two;
       fragments, drop items, cells of finished goals and non-goal obstacles are NOT targets.   Reads the board only; no random draw.
CraneTargeting.plan(board, start: Vector2i, exclude: Array[Vector2i], avoid: Array[Vector2i], carried: String) -> Dictionary     READ ONLY (no draw, board and rng.state unchanged)
   carried "rocket_row" / "rocket_col" / "firecracker": {"cell", "goal" (obstacle id, "fragment" or ""), "hits_left" (of the chosen goal), "value" (V of the cell), "goal_scores" (goal id -> best V),
       "tie": "none"|"hits_left"|"distance"|"position", "old_rule_pick": Vector2i (the cell the 14 Dec 2026 rule would choose; log only)}.
   carried "": the IR-49 choice (fewest hits left, fragment first, closest, top-most, left-most): "cell", "goal", "hits_left" are tested; the other keys are optional.
CraneTargeting.choose(...) keeps its signature and returns plan(...).cell.
Carried order: (i) unfreed fragment's goal first; (ii) highest S(goal) = best V over its candidate cells; (iii) tie: the goal with the MOST hits left; (iv) tie: closest best cell, then top-most, then left-most; (v) in the goal: highest V, ties closest, top-most, left-most.
```
`BoardModel.crane_trace` (IR-115) records only Cranes that carry a Rocket or Firecracker, so its `reason` for them is "highest blast value (IR-196)" ("unfreed fragment first" for a fragment) and each candidate `value` is the target count T. A plain Crane writes no record.

### 50.2 IR-197 effect preload (src/presentation/)
```
FxCatalog (src/presentation/fx_catalog.gd, class_name FxCatalog, all static)
   required_for_level(level_id: int) -> Array[String]    picture names, no folder or size ("fx_orb_ball"); level 17 holds fx_orb_ball, fx_rocket_flame, fx_firecracker_burst, fx_spark, fx_dust_puff, fx_wing_swish;
                                                          level 1 holds none of the special-only pictures (fx_orb_ball, fx_orb_glitter, fx_firecracker_burst, fx_rocket_flame, fx_wing_swish); level 1 set is a subset of level 17's
   preload_for_level(level_id: int) -> void              loads both sizes of every required picture into the FxArt cache; idempotent; called during the level load, before the board accepts input, and again on a retry
FxArt.is_cached(name: String) -> bool;  FxArt.clear_cache() -> void (test hook);  FxArt.cached_names() -> Array[String]
GreyboxScene: opening a level (R9.open_scene) leaves every required_for_level(level) name cached
Counter: the existing FxPool.runtime_loads (loads during FxPool.begin_playback() .. end_playback()) is 0 over the scripted run; FxPool.created_during_playback stays 0
```
The wall-clock half of IR-197 test 3 (first spawn within 10 ms of the second) is not asserted (headless timing is too noisy); the deterministic form is "0 loads during the first spawn".

### 50.3 IR-194 (8) Peach Toss pop-up never intersects an arrow
```
GreyboxPopups.peach_toss_popup_rect(cell: Vector2i, screen_size: Vector2) -> Rect2     static, pure, deterministic (scenes/greybox/greybox_popups.gd)
   screen_size = the VIEW size (1080x2337, 1080x2400, 1080x1920, 1334x1920, 1440x1920 for the five windows of IR-161). The rect is the pop-up's outer box. It must lie fully on screen, cover no booster button, no prompt band
   (board frame bottom to the booster row's top) and no arrow. It uses the same layout as the built level screen; the built pop-up of the scene sits at this rect (test T9b).
Arrows as the tests rebuild them from BoosterService.peach_line_cells and the real scene's cell rectangles: band = oriented rectangle one cell wide from the first covered cell's outer edge to the last's; arrowhead = triangle at each end
(base on the band's end edge, a cell wide, tip half a cell beyond); a one-cell line is a marked cell (one cell square). Exact convex-polygon test; edge touching under 0.5 px is no hit.
```
OQ-281 default: if no spot on a size avoids every arrow (the test searches the screen on a 12 px grid to prove it), the size is reported, not failed.

### 50.4 IR-195 tutorial text
`data/tutorial/prompts.json`: the twelve strings of IR-195's table, character for character, speakers as the table; no `pending` key anywhere; level 29 has `unlock`, `tap_piece`, `pick_line`, `after_first_use` (targets: `button`, `cell`, `lines`, `none`);
`23.unlock` target `button+cell`; `36.unlock` `button`; 26/34/38 `start` with a target that is not `none`; `11.after_first_tap` = "Use this whenever you are stuck!".
`TutorialPrompts.check()` rejects any entry with a `pending` key and any text over 140; `MOMENTS` and `moments_table` hold the 29 row above; `release_check("")` (if kept) returns [].
`LevelSession.tutorial_prompt_due()` gives `29.tap_piece` once the Peach Toss is armed and `29.pick_line` in the frame the line pop-up opens (the only prompt that may show while a pop-up is open); each shows once; `after_first_use` is not due after a Skip.

### 50.5 IR-183 / IR-109 finale step
The gap between finale appearances is exactly 0 (all in one frame) or min(0.05, 1.5 / N): `FinalePlan.build(n).gap`, `AnimationSteps.FINALE_GAP` (0 or 0.05), the plan's `appear_starts`. With gap 0 the counter shows 0 in the one frame (`counter_after` 0). The 0.3 s hold, caps and seeded order are unchanged.

### 50.6 IR-192 new log fields
Only a Crane CARRYING a Rocket or Firecracker holds `rule=IR-196 goal=<id> hits_left=<n>`, `value=<V>`, `goal_scores=<id:S,...>`, `tie=<none|hits_left|distance|position>` and `old_rule_pick=<x,y>`. A plain Crane (tapped, matched, Crane + Crane, Crane + Jade Orb) logs `rule=IR-49 goal=<id> hits_left=<n>` and needs none of the new fields.

### 50.7 Old tests updated by the new rules (each carries a "CHANGED 24 Dec 2026" or "RESTORED 24 Dec 2026" comment)
CARRIED-special tests recomputed for V = T: tests/match_resolver/test_crane_blast_value_ir49.gd (CS-4, CS-5, CS-6 landings; header), test_crane_firecracker_ir91.gd (dew tests 7, 7b, 7c and test 19), test_crane_rocket_ir93.gd (the two dew landing tests; the first no longer names the landing cell),
test_crane_trace_ir115.gd (reason "highest blast value (IR-196)", candidate values are target counts), tests/game/test_target_log_ir192.gd (T6).
Plain-Crane tests RESTORED to the IR-49 rule: tests/match_resolver/test_special_effects.gd (`test_ir49_fewest_hits_left_goal_wins`, hatchling, shrine), tests/goal_tracker/test_goal_units.gd (three Crane aim tests),
tests/obstacles/test_ob08_paper_screen_lantern_ir74.gd (two Crane aim tests), tests/game/test_target_log_ir192.gd (T1).
Other: tests/presentation/test_finale_appear_ir183.gd, test_finale_plan_ir109.gd, tests/greybox/test_animation_steps.gd (finale gap), tests/tutorial/test_prompts_round10_ir195.gd, test_prompts_file_ir123.gd, tests/helpers/tutorial_api.gd (MOMENTS "29").

## 51. Level order v2, step 1: art wiring (IR-200 to IR-205, 25 Dec 2026; presentation only, no game rule changes)
Tests: `tests/theme/test_pillar_stages_ir200.gd`, `tests/presentation/test_pillar_hits_ir201.gd`, `tests/theme/test_pangolin_keys_ir202.gd`, `tests/presentation/test_gourd_burst_ir203.gd`,
`tests/theme/test_lantern_keys_ir204.gd`, `tests/theme/test_lantern_no_circle_ir205.gd`; helper `tests/helpers/art_files.gd`. The new picture files need `godot --headless --import` once (the `.import` files).

### 51.1 Model: the starting hp (IR-200)
`BoardContent` has `hp` only. The engineer adds `var hp_start: int` to `BoardContent`: set in `_init` to the `content_hp` argument, never changed by a hit; `BoardModel.copy()` copies it (the copy of a damaged pillar must keep the original
starting hp, not reset it to the damaged hp); a retry rebuilds the board so hp == hp_start again. `BoardSnapshot.obstacle_grid` content entries gain `"hp_start"`; `apply_hit` changes `hp` only and keeps `hp_start`.
The `hit` event of a content obstacle (`BoardDamage.make_hit_event` or the content path of `ObstacleBehaviour.on_special_hit`) gains `data.hp_start` (int) and `data.rect` (Rect2i, the footprint); `data.hp` is unchanged (hp left).

### 51.2 ObstacleTheme (IR-200, IR-204)
```
ObstacleTheme.pillar_stage(hp: int, hp_start: int) -> String        "fresh" | "cracked" | "crumbling" (table in IR-200 test 1; hp == hp_start = fresh; else hp 1 = crumbling; else cracked)
ObstacleTheme.pillar_plan(rect: Rect2, hp: int, hp_start: int = -1) -> Array[Dictionary]     -1 = hp_start equals hp (fresh); keys OB06_{cap,mid,base} + "" | "_cracked" | "_crumbling"; one stage for the whole plan;
                                                                    any missing stage picture = empty plan (placeholder)
ObstacleTheme.TEXTURES   adds OB06_{cap,mid,base}_cracked, OB06_{cap,mid,base}_crumbling (assets/board/obstacle_ob06_<part>_<stage>.png), and OB08_{r,b,g,y}_{closed,torn,open} (assets/board/obstacle_ob08_<l>_<state>.png);
                         removes OB08_closed, OB08_torn, OB08_open
ObstacleTheme.lantern_key(screen_hp: int, color: String) -> String  color "R","B","G","Y" -> "OB08_<r|b|g|y>_<closed (hp>=2) | torn (hp 1) | open (hp<=0)>"; any other colour (incl. "red", "", "P") -> ""
ObstacleTheme.content_keys(content: Dictionary, rect: Rect2) -> Array[String]     the picture keys draw_content draws for one content entry (BoardSnapshot content entry shape: id, hp, hp_start (optional = hp), color):
                                                                    OB06 -> the pillar_plan keys; OB08 -> [lantern_key(hp, color)] (exactly ONE picture); other ids -> [art_key(id, hp)] ([] when none).
                                                                    draw_content must draw from it (single source), so tests see what the view draws.
REMOVED: ObstacleTheme.lantern_marks, ObstacleTheme.draw_lantern_marker, LANTERN_OUTLINE, LANTERN_RING (IR-205).
```
`draw_content` passes `content.get("hp_start", hp)` to the pillar plan.

### 51.3 GoalIcon (IR-204, OQ-300)
```
GoalIcon.key_for(id: String, is_fragment: bool, lantern_color: String = "") -> String      "OB08" + "B" -> "OB08_b_closed" (no old key; the OB08 entry is dropped from KEYS)
GoalIcon.first_lantern_color(level: Dictionary) -> String      board letter ("R","B","G","Y") of the first object with type OB08 in level["objects"] (words red/blue/green/yellow mapped like the loader), "" when none
```
The goal HUD passes `first_lantern_color(level)` when it builds an OB08 goal icon.

### 51.4 AnimationSteps (IR-201, IR-203), presentation only
```
"hit" step, id OB06, leaves the pillar standing:   adds "stage": "cracked" | "crumbling" (stage AFTER the hit, from data.hp and data.hp_start),
                                                   "burst": {"art": "fx_break_rock", "cell": top-left cell, "cells": Array[Vector2i] footprint}   one per hit step (a 2-cell cover is one hit event = one burst)
"obstacle_cleared" step, id OB06:                  adds "collapse": Array of >= 2 {"index": 0.., "start": f, "end": f}, index 0 = top block (left block of a sideways pillar); start and end never decrease with the index,
                                                   start(last) > start(first), end > start, all end <= 1.5 s; the step stays "blocks": false and the next fall starts at the same time as for any other obstacle's clear.
"gourd_opened" step:                               adds "burst": {"cell": the gourd's cell, "duration": 0 < d <= 0.5}; no burst step without a gourd_opened event
```
`BoardSnapshot.apply_step` keeps working on these steps (a "hit" step changes hp; the picture follows through `content_keys`; the cleared step removes the entry).

### 51.5 Old tests changed (each carries a "CHANGED 25 Dec 2026" comment)
- `tests/greybox/test_board_art_keys.gd`: the three old lantern keys in `KEYS` replaced by the twelve colour keys; the two one-argument `lantern_key` tests removed (now `tests/theme/test_lantern_keys_ir204.gd`).
- `tests/presentation/test_lantern_circle_ir175.gd` and `test_lantern_outline_ir193.gd` DELETED (IR-175 and IR-193 are RETIRED); `tests/theme/test_lantern_no_circle_ir205.gd` asserts there is no circle code, no old file, no old key.
- IR-205 test 2 scans only `*.gd` under `src/` and `tests/`; this contract file and `spec/` are not scanned (section 47.7 and 49.7 above describe the retired circle and stay as history).


## 52. Level order v2, step 2: the harvest cart (IR-206 to IR-216, IR-198 debut table; 25 Dec 2026; OQ-283 to OQ-302 defaults accepted)
Tests: LOGIC (engineer part A): `tests/obstacles/test_ob05_cart_match_ir206_208.gd`, `tests/obstacles/test_ob05_cart_specials_ir209_212.gd`, `tests/level_loader/test_cart_level_ir207.gd`,
`tests/level_loader/test_validator_debuts_ir198.gd`. DISPLAY (engineer part B): `tests/presentation/test_cart_display_ir214.gd`. Helpers: `tests/helpers/cart_test_base.gd`, `BoardBuilder.add_cart / cart_need / cart_tied / cart_slots`.
Fixtures (synthetic, no file under levels/ is read): `tests/level_loader/fixtures/cart_shape_level.json` (the old level 11 shape with a cart `needs {"red": 2}`, no hp), `tests/greybox/fixtures/level_012_no_cart.json`.
Existing names are reused: the model keeps `BoardModel.add_content("OB05", x, y, hp, 2, 2)`, `set_shrine_needs(x, y, needs)` and `shrine_needs(x, y)` (they now mean "tied pieces still held, per colour"); `BoardContent.needs` / `needs_total` stay.
The old `lit` flag, `shrine_lit` event, `hp` rules and `ShrinePips` are gone for OB05.

### 52.1 LOGIC: model and events
```
BoardModel.cart_compartments(x: int, y: int) -> Array[String]    one entry per piece tied AT THE START (1 to 4), in reading order; board letter = still tied, "" = freed.
                                                                 Order: the colours in the order the `needs` dictionary lists them, each repeated by its count ({"R": 2, "B": 1} -> ["R", "R", "B"]).
                                                                 [] when no cart stands at (x, y) (finished carts are removed from the model).
BoardModel.set_shrine_needs(x, y, needs)                         builds the compartments from `needs` (the reading-order rule above). shrine_needs(x, y) -> {letter: tied count left}; the sum is the tied pieces left.
the model stores hp (any value) on an OB05 content but NO rule reads it: tests store 1 and 99 and get the same play.
```
Which compartment a freed piece leaves: the first still-tied compartment of that colour in reading order.
Events (the spec's working names are kept; BoardEvent fields as in section 4):
```
cart_piece_freed   cell = the cart's top-left cell;  data.color (board letter), data.compartment (int, 0 to 3, reading order)      one per freed piece, in the order they are freed
cart_done          cell = top-left cell; cells = the whole 2x2 footprint                                                          right after the LAST cart_piece_freed; the cart is already removed from the model
no `hit`, `obstacle_cleared` or `shrine_lit` event is ever made for a cart. `goal_done` follows cart_done when it finishes the goal; then fall, refill (IR-211).
```
Rules in short (each has tests): a match with a piece orthogonally next to a cart cell frees one piece per piece of each held colour in the match (up to what is held; all match pieces count, IR-208);
a special covering any cart cell frees ONE piece of the colour held most, tie = `board.rng` (IR-209); a plain Orb tap frees none, Orb + Orb frees one, Hoof Tap / Tail Slam / Peach Toss that cover a cart cell free one each, the Feather Fan none (OQ-288, OQ-289);
a Crane landing frees one, Crane + Rocket / Firecracker free two, Crane + Crane three landings free three (IR-210); a finished cart is never a target (IR-211); `GoalTracker` counts an OB05 goal +1 on `cart_done` only (IR-215);
the Crane's hits left for a cart = tied pieces left, a cart is one target for `CraneBlastValue.value` (IR-212); `TargetLog` reports `hits_left=<tied pieces>` (not the stored hp); falls / swaps / shuffle / dew treat a standing cart as any content obstacle (IR-213);
a retry rebuilds the cart with every piece tied (IR-71). The freed pieces are visual only: no counter, no dew, no special, no finale count (OQ-293).

### 52.2 LOGIC: loader and validator
```
level file cart:   {"type": "OB05", "x", "y", "w": 2, "h": 2, "needs": {"red": 2, "blue": 1}}   total 1..4, counts >= 1, colours among the level's, 2x2 on playable `#` cells no other object uses; NO "hp" key.
LevelValidator.validate errors:  a cart shape / needs / hp problem starts "IR-207" (size not 2x2, missing / empty / total 0 or > 4 / count < 1 / unknown or out-of-set colour, any "hp" key, more than 1 cart in a level while OQ-290's default stands:
                                 "IR-207" or "IR-216"); a cell off the board / on a `.` / overlapping starts "IR-66" or "IR-207"; goal count != carts placed stays "IR-61"; a debut problem starts "IR-198";
                                 "never used in levels 1-50" (OB09...) stays "IR-67".
LevelLoader.load_level / load_file / retry: a cart entry with an "hp" key is REFUSED: the call returns null and LevelLoader.last_errors holds an error starting "IR-207" (the cart is not placed). A cart without hp loads: needs in board letters,
                                 BoardContent.needs_total = the starting counts, cart_compartments as in 52.1. The loader still never runs the full validate().
LevelValidator.DEBUT (the table, IR-198): OB02 1, OB03 4, OB10 7, OB08 10, OB05 13, OB07 17, OB06 19, OB04 31, OB11 34, OB12 41, the water gourd id (GourdIds.id(), OB17) 31; exactly 11 keys. The first soul fragment (26) is GoalTracker.FRAGMENT_LEVELS[0].
the debut error starts "IR-198" for objects, underlay goo, spawn drop items and goals (the old "IR-67" debut text is renamed); the OB05 needs checks of LevelObjectChecks move from "IR-73" to "IR-207".
```
Not tested here (the owner's later steps): the prompts file (IR-199) and the tutorial presentation are step 4; the real level files for the new order are step 3. `test_validator_debuts_ir198.gd` marks the per-file check of levels 4, 5, 6, 10, 11, 12, 13, 14, 15, 18 and 30 as `pending`.

### 52.3 DISPLAY: theme and snapshot (part B)
```
ObstacleTheme.TEXTURES["CART_tied"] = "res://assets/board/obstacle_cart_tied.png";  ["CART_open"] = "res://assets/board/obstacle_cart_open.png"   (both exist, 640x640, imported: has_art true)
ObstacleTheme.content_keys(content, rect)   for id "OB05": ["CART_tied"] while any entry of content.slots is not "", ["CART_open"] when none is; never the old "OB05" key; exactly one picture.
                                            content.slots is the snapshot field below. An OB05 entry without "slots" must not crash draw_content (the smoke tests pass one with and one without).
ObstacleTheme.draws_needs_row(id: String) -> bool      false for "OB05" (no needs row of piece pictures and counts for a cart, OQ-297); ShrinePips is no longer used by the board view and its tests are deleted.
BoardSnapshot.obstacle_grid   an OB05 content entry carries "slots": Array[String] (same as BoardModel.cart_compartments). apply_step: "cart_free" sets that slot to ""; "cart_roll_off" removes the entry like apply_cleared.
GoalHud.progress_text("OB05", done, total) -> "<done> / <total> freed"   (provisional, OQ-296)
```
### 52.4 DISPLAY: CartView and AnimationSteps (part B)
```
CartView (src/presentation/cart_view.gd, class_name CartView, static)
  draw_rect(footprint: Rect2) -> Rect2                 1.25 x the footprint, same centre (the middle 512 of the 640 picture is the footprint, so the margin is not clipped). A 512 px footprint gives Rect2(-64, -64, 640, 640) at origin 0.
  trapped(content: Dictionary, footprint: Rect2, piece_size: float) -> Array[Dictionary]
        one entry per still-tied slot, in slot order: {"slot": int, "color": String, "center": Vector2, "size": float, "tint": Color}.
        size = 0.78 x piece_size (within 1 px); center x = the compartment's centre x (within 1 px) and center y a little below the compartment centre (more than 0, less than 0.25 cell);
        compartment i is the cell (col i % 2, row i / 2) of the 2x2 footprint; tint darker than white (r + g + b between 1.8 and 2.9), freed slots give no entry.
  tap_step(obstacles: Dictionary, cell: Vector2i) -> Dictionary    obstacles = a BoardSnapshot.obstacle_grid copy. A tap on any cell of a cart with a tied piece gives
        {"type": "cart_shake", "id": "OB05", "cell": the cart's top-left cell, "slots": [tied slot indices], "duration": 0.05..0.6, "px": > 0, "blocks": false}; any other cell, or a gone cart: {} (empty).
        It is presentation only: no move is spent and no BoardEvent is made.
AnimationSteps.build (events -> steps):
  cart_piece_freed -> {"type": "cart_free", "id": "OB05", "cell": cart cell, "slot": int, "color": letter, "from_cell": Vector2i (the cell of that compartment inside the footprint), "sparkle": true, "duration": 0.1..1.0, "blocks": false}
  cart_done        -> {"type": "cart_roll_off", "id": "OB05", "cell": top-left, "cells": 4 cells, "key": "CART_open", "duration": > 0, "blocks": false}, placed after the last cart_free step;
                      the first fall step starts at the same planned time as in a plan built from the same events without cart_done (it never delays the fall).
  no "light_up" step is made for OB05 any more (IR-121 keeps the lantern OB08 part). "shrine_lit" is no longer an event type.
```

### 52.5 Old tests changed (each carries a "CHANGED 25 Dec 2026" note) or deleted
- DELETED: `tests/presentation/test_shrine_pips_ir112.gd` (IR-112 superseded: no needs row).
- `tests/match_resolver/test_damage_and_obstacles.gd`: the 31 IR-55 tests and `test_ir14_match_next_to_a_shrine...` deleted (cart versions in the two `tests/obstacles/test_ob05_cart_*` files); `test_ir11_two_by_two_shrine...` rewritten as a cart.
- `tests/match_resolver/test_special_effects.gd`: IR-48 landing and four IR-49 shrine tests rewritten for the cart; `test_crane_crane_ir27.gd` T7, `test_crane_firecracker_ir91.gd` and `test_crane_rocket_ir93.gd` OQ-177 tests rewritten (no hp, `cart_piece_freed` counts).
- `tests/match_resolver/test_crane_aim_ir196.gd` T2, `tests/game/test_target_log_ir192.gd` T1 and the other level-11 tests: they now load the fixture `cart_shape_level.json` (same T-shape, cart with 2 tied R) instead of `levels/level_011.json`.
- `tests/goal_tracker/test_goal_units.gd`: five shrine tests rewritten (`cart_done`, no hp).
- `tests/presentation/test_light_up_ir121.gd`: the four shrine tests deleted, the lantern tests stay; `tests/greybox/test_animation_steps.gd` uses `lantern_lit`; `test_obstacle_theme.gd`, `test_theme_art_slots.gd` draw the cart from `slots`.
- `tests/level_loader/test_validator_rules.gd` and `test_board_layout.gd` (IR-73) deleted, `test_validator_layout.gd` (OB05 hp; IR-67 tests now at the new debuts with tag "IR-198"), `test_gourd_level_files.gd` and `test_validator_ir104_dew_levels.gd` (dew levels and gourds now at level 31 / medium 33),
  `level_fixtures.gd` (goal pool follows the new debuts: moss 4, creature 17, pillar 19), `test_tutorial_ir89.gd` (pillar at 19).
- Real level files with an OB05 (10, 11, 12, 16, 20, 24, 25, 27, 32, 35): `test_calm_board_ir166.gd` (level 20 -> fixture), `test_speed_caps_ir171.gd` (level 10 -> level 9 seed 21), `test_prompt_band_ir161.gd` (level 12 -> `level_012_no_cart.json`),
  `test_fixed_tile_colours_ir76.gd` level 12 check is `pending` while the file carries an OB05.
- STEP 3 TODO: `tests/levels/test_fixed_tile_colours_ir76.gd` `test_IR76_level_012_pinned_rocket_and_firecracker_have_no_colour_field_and_load_colourless` is `pending("waits for the step 3 level 12 rework (IR-198 debut)")`; restore `_check(12)` when level 12 no longer uses a cart or gourd before their debuts.


## 53. Test hygiene and level order v2 step 3 (26 Dec 2026)

53.1 No test touches the real save. The seam already exists: `GreyboxScene.save_path` (a var, default `user://greybox_save.json`) is read in `_ready`, so a test sets it to a throwaway `user://zf_*.json` BEFORE `add_child`. Tests that used to back up and restore the real file (test_idle_hint_ir135, test_debug_reset_progress, test_home_view_ir107, test_prompt_band_ir161) now use the seam and delete their scratch files. Nothing for godot-engineer to add.

53.2 Per-file debut and cart check: `tests/level_loader/test_validator_debuts_ir198.gd` validates levels 1-40 and fails on any IR-198, IR-207 or IR-216 error. `tests/levels/test_level_order_v2_files.gd` checks levels 4, 7, 19, 24, 30, 31. `tests/levels/test_fixed_tile_colours_ir76.gd` checks level 12 again. These fail until the level designers finish levels/.

53.3 Story: `tests/story/test_story_beats_level_order_v2.gd`. godot-engineer must change `MetaRules`: remove 4 from `STORY_BEAT_LEVELS` and `STORY_AFTER_PLAY`, add 7 to both (kept sorted). `data/story/beat_004.json` may be deleted or left unused. beat_030's speaker for the Monkey panels is "Proboscis Monkey" (as in the existing file).

53.4 Tutorial prompt keys after the 26 Dec 2026 move (IR-123/IR-124 table): 1, 2, 3, 4 (moss, `start`), 5, 6, 8, 10 (lantern), 11, 12, 13 (cart shrine row), 16, 17, 19 (pillar), 23, 26, 29, 31 (gourd: `start`, `after_gourd_open`), 34, 36, 38 = 21 keys. Level 7 (goo) has no block until step 4. godot-engineer: `TutorialPrompts.check` and the hard-coded level numbers in `level_session.gd` (moss hint now level 4, lantern needs-row hint 10, cart 13, pillar 19) must follow; step 4 rewrites the texts.

## 54. IR-217: a special made during a move is never set off by that same move (NEW 26 Dec 2026, OQ-304; tests/match_resolver/test_made_special_ir217.gd)

No new public API: the tests call `MatchResolver.swap / tap`, `BoosterService.hoof_tap`, and `MatchResolver.swap(..., bump=true)` as before. Behaviour the tests need:

- A special made by a plain-piece match during a move (swap match, any cascade match, a hero booster's resulting matches) is "made this move". Until the move has settled, no effect clears, lifts, fires or counts it: Rocket line, Firecracker blast, Orb clear, Crane take-off clearing its own cell, Crane landing, booster. It is left on the board, may fall like any piece, and surrounding cells clear as normal. No `clear` event lists its cell, no `rocket_fire` / `blast` / `orb_fire` / `crane_*` event is made for it.
- It is never a Crane's target (left out of the no-goal seeded pick), never counts for goals, coins or dew, and is not bumped.
- Specials already on the board before the move still chain exactly as IR-41 says. Specials converted by a combo (Orb + Rocket and the like) are not "made by a match" (OQ-305 c).
- ANSWERED 26 Dec 2026 (owner, OQ-305 a, b; the PROVISIONAL marker is gone from the test names `test_IR217_T2_goo...` and `test_IR217_T9_a_made...`): only the piece is protected, the cell still takes its obstacle hit; and a made special on a dew target cell stays an uncovered target that the Crane lands on without clearing it.
- Event order test 1: swap, match, clear, special_created, fall, refill, crane_target, crane_takeoff, crane_landing; the Orb falls (2,6) -> (2,7) in the first `fall`.
- Helper: tests/helpers/made_special.gd (boards for IR-217 tests 1, 3, 4).

## 55. P1 specials presentation: IR-218 to IR-221 (NEW 26 Dec 2026, owner approval of plan P1; OQ-306 provisional defaults) - presentation only, assumed API

Logic events are unchanged: no logic test is touched, every test calls `R3.check_events` (events, board and final `sync` equal a logic-only run) where it plays a move. Tests: `tests/presentation/test_crane_stays_ir218.gd`, `test_orb_fire_ir219.gd`, `test_orb_combo_glow_ir220.gd`, `test_made_special_stays_ir221.gd`; helper `tests/helpers/specials_frames.gd`. No test reads a picture file: glow tests read the glow STATE name.

55.1 Glow state name. `PictureTimeline.GLOW_STATE` / the view's `state` field is the string `"orb_glow"` for an Orb that is armed (IR-219 (1), IR-220 (1)); the plain look is `"plain"`. The art `orb_glow.png` may arrive later; the state and its test hook stay. A made Orb that has settled is NOT in this state (OQ-306 (d) Option A). A special's hop (IR-142) is state `"hop"`.

55.2 Plan side, new static functions on `PictureTimeline` (src/presentation/picture_timeline.gd), reusing the existing `steps` and `before` of `pictures_at / board_at`:
- `all_pictures_at(steps, t, before) -> Array[Dictionary]`: every picture of the plan at time t (standing, lifted copies, moving, flying, fading). Each: `{"id": String or int (one stable id per object across frames, so a lifted Crane copy keeps its id through a fall), "kind": String ("crane", "orb", "rocket_col", "rocket_row", "firecracker", "plain", ...), "color": String, "cell": Vector2 (in cell units; fractional while moving), "layer": "standing" | "waiting" | "moving" | "flying" | "fading", "scale": float, "alpha": float, "state": String (55.1), "z": int (draw order, higher = on top), "hidden": bool (true while held in the hidden-under list of falling pieces), "visible": bool}`. A swapped Crane's lifted copy is layer `"waiting"` from the frame the logic empties its cell until its take-off frame; a flying Crane is layer `"flying"` (kind "crane"). A lifted set-off special (IR-41) is layer `"waiting"`. A picture being popped or dissolved is layer `"fading"`. Existing functions (`pictures_at`, `board_at`, `moving_at`) keep their meaning and results.
- `removals(steps, before) -> Array[Dictionary]`: every frame (1/60 s) in which a picture present in the previous frame is absent, as `{"t": float, "cell": Vector2i, "kind": String, "cause": String, "cause_step": int}`. `cause` is "" (uncaused) unless the plan holds, within 0.05 s before or after `t`, a cause step on that cell: `"pop"` (clear), `"glide"` (into a made special, IR-187), `"takeoff"`, `"flight"`, `"ball"` (a ball's landing: collect, convert, clear), `"beam"`, `"blast"`, `"collect"`, or `"end"` (the plan's end or Skip). A picture that changes layer or id for the same object (standing to waiting, waiting to flying) is not a removal. IR-221 test 4 asserts no removal has cause "".

55.3 Real view side, new methods on `GreyboxBoardView` (scenes/greybox/greybox_board_view.gd):
- `picture_states() -> Array[Dictionary]`: same dictionary shape as `all_pictures_at` for what is built now, including the Cranes in `_flyers` (layer `"flying"`), the lifted copies in `WaitingSpecials` (layer `"waiting"`) and pictures being popped (layer `"fading"`); `cell` is derived from the node's position and `cell_size`; `id` is the node's instance id.
- `ball_states() -> Array[Dictionary]`: every live Jade Orb ball (FireFx kind "ball"): `{"id": int, "from": Vector2i, "to": Vector2i, "visible": bool, "progress": float}`. A ball not yet launched (delay not over) is `visible = false`; a landed ball is no longer listed. The balls the plan holds under `projectiles` must be DRAWN (finding 16: planned but never drawn).

55.4 What the tests need to be true (behaviour, per rule):
- IR-218: from a Crane's swap, bump or hit until its flight, at least one Crane picture is listed in every frame (longest absence <= 0.05 s, target 0); the lifted copy is one picture with one id until take-off; a `fall` into its cell or a refill never frees, hides or fades it; at take-off the lifted copy is replaced by the flying picture in the same frame. No Crane picture disappears at scale >= 0.9 and alpha 1 except in that take-off frame.
- IR-219: for a plain Orb fire, `orb_glow` state on every Orb picture (including its lifted copy and its swap slide) from the move's first frame (tap, swap) or the contact frame (set off) to the first ball's launch; plan `projectiles` use duration 0.22, launches spread <= 0.15 s, in nearest-first order (strictly increasing launch times, ties lowest then left-most, OQ-306 (c)); each target's pop (a `clear` step `delays`) lies in [landing, landing + 0.05]; the first launch is >= 0.15 s after the `orb_fire` step starts; the Orb picture is removed no earlier than the last landing and no earlier than last launch + 0.15 s (OQ-306 (g)); first launch to last landing <= 0.4 s (OQ-306 (b)). The real view draws one ball per projectile.
- IR-220: Orb + Orb, Orb + Rocket / Firecracker, Crane + Orb: every Orb picture in state `orb_glow` from the swap's end to the first ball or ring; Orb + Orb pops are in `wave.pop_delays` within [landing, landing + 0.05] of the matching ball; other specials on an Orb + Orb board have no fire step and no flying picture; the Orb is removed at or after the last launch (the last pop's start for Orb + Orb); the swapped special stays visible until then.
- IR-221: the made special (plan step `special` with a `grow`) is listed, not hidden, alpha 1, scale >= 0.4, in every frame from the step's start to the plan's end, also while it falls into the cell a Crane's lifted copy left; if the lifted copy overlaps its centre the made special's `z` is higher. A made Orb is never in layer `fading` and never in state `orb_glow` after its 0.25 s merge (OQ-306 (d) A); a made Rocket is never layer `waiting` and never state `hop`.

## 56. P2, P3, P4 presentation: IR-222 to IR-230 and IR-219 test 8 (NEW 26 Dec 2026, owner approval of plans P2, P3, P4; OQ-308, OQ-309 provisional defaults) - presentation only, assumed API

Logic events are unchanged: every plan test calls `R3.check_events` (events, board and final `sync` equal a logic-only run). Tests: `tests/presentation/test_obstacle_hits_ir222.gd`, `test_fade_layer_ir223.gd`, `test_fall_at_pop_ir224.gd`, `test_obstacle_fade_ir225.gd`, `test_booster_ir226.gd`, `test_booster_hoof_ir227.gd`, `test_booster_tail_ir228.gd`, `test_booster_peach_ir229.gd`, `test_booster_fan_ir230.gd`; IR-219 test 8 is in `test_orb_fire_ir219.gd`; helper `tests/helpers/p2p4.gd`. Provisional tests carry `PROVISIONAL_OQ308x` / `PROVISIONAL_OQ309x` in their names.

56.1 IR-222 (plan). Every `hit` and `obstacle_cleared` step of `AnimationSteps.build` has `"blocks": false` (key present, false) and starts (`R3.starts`) at the pop start of its cell: the start of the `clear` step that lists the cell plus that cell's entry in its `delays` (0 when the step has none). A multi-cell obstacle has one `hit` step at its earliest covered cell's contact time (a beam's contact time is the linear `delays` of the row/column). No fall, no next step waits for a hit step: the fall steps keep their own times (IR-224), the plan ends at most 0.3 s after the last fall landing (OQ-308 a). Helper: `P.pop_start(steps, cell)`, `P.only_hit_effects_stretch(steps)`.

56.2 IR-223 / IR-224.
- View: `GreyboxBoardView.picture_states()` entries gain `"on_fade_layer": bool` (true for a pop, glide or collection picture) and `"draw_order": int` (the effective draw order, larger = drawn later; every fade-layer picture is lower than every live one). `GreyboxBoardView.fade_layer_count() -> int` (children of the fade layer; 0 at the move's end, after Skip, after the watchdog). Dying pictures join the group `"dying_pictures"` and leave `"piece_pictures"` (ViewAudit counts live pieces only). `tests/helpers/round10.gd` `_snapshot` now also reads the group `dying_pictures` so the screen measure of IR-180 (empty until the pop is over) keeps its meaning.
- Plan: `PictureTimeline.all_pictures_at` entries gain `"on_fade_layer": bool`; each such entry's `z` is below every other entry's `z` in the same frame. A collected fragment's picture flying to the goal is on the fade layer, scale never above 1.0.
- IR-224 plan reading: for every falling or spawning piece (`fall` moves with `move_delays` / `column_delays`; `spawn` pieces with `cell_delays` / `column_delays`), start = absolute start of the piece; its path's last cell with a pop start p <= start + 1 frame gives `start - p` in [0, 1 frame]. The empty time (IR-180 measure, removal = end of the pop) is at most 0.25 s; the test prints `WARNING empty > 0.15 s` above 0.15 s and never fails on it.

56.3 IR-225 (obstacle cross-fade).
- `ObstacleFade` (`src/presentation/obstacle_fade.gd`, static): `DURATION = 0.12`, `STAGGER = 0.03`, `PEAK = 1.08`; `alpha_old(t, s) -> float`, `alpha_new(t, s) -> float` (sum 1, clamped; old 1 before s), `scale_at(t, s) -> float` (1.0 at s, 1.08 at s + 0.06, 1.0 at s + 0.12, never above 1.08, 1.0 outside); `starts(cause_times: Dictionary) -> Dictionary` (cell -> cause time in, cell -> start out): cells whose cause times fall within one rendered frame (1/60 s) of each other are ordered by row y then x and start 0, 0.03, 0.06 ... after the first; different frames keep their own time; above 14 cells in a group the last start is at most 0.4 s after the first (OQ-308 b).
- `PictureTimeline.obstacle_pictures_at(steps, t, obstacles_before) -> Array[Dictionary]` (`obstacles_before` = `BoardSnapshot.obstacle_grid` of the board before the move): the obstacle pictures drawn at time t as `{"cell": Vector2i (the obstacle's rect position, or the cell for an overlay), "key": String (ObstacleTheme key such as "OB07_3", "OB03_2", "OB06_cap_cracked"), "alpha": float, "scale": float, "role": "old" | "new" | "only"}`. During a fade both the old (alpha_old) and the new (alpha_new) entry are listed, from the hit step's start s (old alpha 1, new alpha 0) to s + 0.12 (old gone, only the new one, alpha 1, scale 1.0). Never an `old`/`new` pair for the last hit of a pillar (its `obstacle_cleared` step has `collapse`). A pillar: the old blocks' keys are the stage before (cap, mid, base), the new blocks' keys the stage after; the block with slot index i (cap 0, mid 1, base last) starts at s + 0.03 * i; a block that disappears (mid when hp 3 -> 2) is listed `old` only. At the plan's end the list equals the snapshot's obstacle grid cell by cell (`ObstacleTheme.content_keys` / `art_key`).
- `GreyboxBoardView.obstacle_pictures() -> Array[Dictionary]`: the same shape for what the view draws now. After Skip it lists only the new key at alpha 1, scale 1.0.

56.4 IR-226 to IR-230 (hero boosters). `AnimationSteps.build` makes ONE step per `booster` event (the Tail Slam too): `{"type": "booster", "name": "hoof_tap" | "tail_slam" | "peach_toss" | "feather_fan", "cell": Vector2i, "duration": float (announcement plus frames plus fade, at most 1.0 s), "contact": float (offset in the step of the first board change), "announce": {"picture": "res://assets/ui/booster_<name>.png", "cell": Vector2i, "at_board_centre": bool (true for the Fan), "start": 0.0, "duration": 0.25..0.35, "from_scale": 0.5, "to_scale": 1.0}, "frames": [4 x {"key": "hoof_1".., "start": float offset, "duration": float, "cell": Vector2i, "scale": float, "rotation": float degrees, ...}]}`. The first frame starts 0..0.05 s after the announcement ends; frames 1 to 3 last 0.04..0.06 s; `frames[3].duration` 0.10..0.15 s (the Fan: the sweep) and `frames[3].fade` in (0, 0.1]. The steps after the booster (clear, fall, spawn, shuffle) start at the step's start plus `contact` (use `"with"` + `"offset"`). The group `"booster_fx"` holds the announcement and frame nodes under the view while they play; none after the move or after Skip. `FxArt.KINDS` gains `hoof_1..4`, `tail_1..4`, `peach_1..4`, `fan_1..4`, `shockwave` (files `fx_<key>` in `assets/fx`, each in 256 and `_128`); `FxCatalog.required_for_level(36)` lists their picture names (`fx_hoof_1`, ..., `fx_shockwave`) and `preload_for_level(36)` caches them and loads the four icons so `ResourceLoader.has_cached` is true for each; played boosters make `FxPool.runtime_loads` and `created_during_playback` 0.
- Hoof Tap: all four frames have the same `cell` (the tapped cell) and `scale`; `contact == frames[2].start`; `shockwave = {"key": "shockwave", "start": frames[2].start, "duration": 0.15, "cell": cell, "from_cells": ~1.0, "to_cells": ~3.0}`; `AnimationSteps.hoof_top_visible(step, frame_index 0..3) -> bool` is false for every frame at every cell (top above the board edge or faded).
- Tail Slam: frames have `cell` = the centre and `size_cells >= 3.0`, same in all four; `contact == frames[2].start`; the centre pops at contact, the four side cells 0.02 s later, the four corners 0.04 s later (one `clear` step with `delays`); `shockwave.to_cells >= 3.0`; a 2x2 pillar in the block gives one `hit` step with `burst.art == "fx_break_rock"` at its footprint.
- Peach Toss: `flight = {"cells": Array[Vector2i] (reading order, smaller y first, then smaller x), "times": Array[float] (offset at which the peach's centre reaches each cell, 0.039 s apart), "rotation": degrees (row 0, column 90, diag_down_right 45, diag_down_left 135, read modulo 180)}`; `frames[0].cell` = the first cell, `frames[3].cell` = the last; `frames[2].duration <= 2/60 s`; the pop of cell k is in [contact_k, contact_k + 1 frame].
- Feather Fan: frames have `width_cells == board width` (9.0); `sweep = {"start": offset, "duration": 0.3}`; `frames[3].duration == sweep.duration`; the `shuffle` step starts at the booster's start plus `sweep.start` and has `row_delays: Dictionary` (row y -> seconds from its start, strictly increasing with y, all <= 0.3); the shuffle step lists no fragment, drop item or obstacle cell; no `clear`, `fall`, `spawn` or `shake` from the Fan.
- No `shake` step for any booster.

56.5 IR-219 test 8 (orb glow picture). `FxArt.KINDS[&"orb_glow"] == "fx_orb_glow"`; `FxArt.warm_up()` caches it. `GreyboxBoardView.picture_states()` entries gain `"glow_texture": String` (the glow node's texture `resource_path`, `fx_orb_glow.png` or, under `FxArt.SMALL_PX`, `fx_orb_glow_128.png`; "" when not glowing) and `"glow_tint": Color` (alpha above 0). `scenes/greybox/piece_tile.gd` draws no `draw_circle` in its `if glow` branch.

56.6 Existing tests changed or checked for this section (see the report): `test_fall_start_ir188.gd` S1 and `test_empty_cells_ir180.gd` T1 (`assert_lt` -> `assert_lte`, the tolerance of 26 Dec 2026); `test_pillar_hits_ir201.gd` (comments and messages: read at the end of the fade); `tests/helpers/round10.gd` (counts `dying_pictures` as pictures on screen).

56.7 Owner answers of 26 Dec 2026 (OQ-305, OQ-308, OQ-309) applied to the tests.
- Cell notation in the prose of IR-222 to IR-230 is (row, column); the tests keep `Vector2i(x = column, y = row)` and say so in comments.
- Pop-start measure (OQ-308 c, IR-224 (3) and test 7; IR-180 and IR-188 rewritten to it): `P.windows(steps)` in `tests/helpers/p2p4.gd` counts a cell's empty time from the START of its pop: r = p (the pop start from `clear.delays` or `wave.pop_delays`), f = the start of the first falling or spawning piece whose path holds the cell (not before p), g = the later of p and the pop start of the cleared cell below. A dying picture never fills a cell, so the SCENE measure reads live pictures only: the group `dying_pictures` is NOT counted as covering a cell (`round10.gd` is unchanged: it reads `piece_pictures`). Tests: 0 <= fall start - P <= 1/60 s (P = the latest pop start on the piece's path and destination, `P.start_versus_pop`), every empty time <= 0.25 s (0.30 s on the screen with jitter), warning above 0.15 s. IR-188 scene limits are one number now (0.25 + 0.05).
- IR-225 (3) cap (OQ-308 b): `ObstacleFade.starts` spaces same-frame cells 0.03 s up to 7 cells and 0.2/(n - 1) s above (8 cells 0.0286 s, 20 cells 0.0105 s, last start at most 0.2 s after the first); IR-222 (2): that stagger never reaches the 0.4 s group cap. IR-222 (3) 0.3 s is the owner's number (no PROVISIONAL in the test name).
- IR-227 (OQ-309 d, BOTH): `frames[k].flat_top_row` (float, in rows, negative = above the board's top edge; frame 1 and frame 2 slide down so `frames[0].flat_top_row <= frames[1].flat_top_row`, frame 1 < 0) AND `frames[k].top_fade = {"alpha_top": 0.0, "rise_share": <= 0.25}` on all four frames, and `AnimationSteps.hoof_top_visible(step, k)` false for k 0..3 at rows 0, 4, 8 of column 4 and columns 0, 4, 8 of row 4.
- IR-228 test 3 corrected: pillar `add_content("OB06", x 3, y 2, hp 2, w 2, h 2)` (rows 2-3, columns 3-4), Tail Slam centre (row 4, column 4): 2 covered cells, one hit, hp 2 -> 1, `burst.art == "fx_break_rock"` at the pillar's top-left cell; a second test with the pillar fully inside the block (4 cells) gives the same.
- IR-229 (OQ-309 f): one peach, `flight.times[8] - flight.times[0] + 0.039` = 0.35 s (+-0.012); `flight.rotation` read modulo 360: row 0, column 90, diag_down_right 45, diag_down_left 135; starts at the first cell in reading order.
- IR-226 (OQ-309 a, c) and IR-230 (OQ-309 g): icon over the target cell, the board centre for the Fan; the sweep is top to bottom; the booster moment is outside the 0.4 s chain-step limit and the move stays within 3.0 s (tested as `plan_end <= 3.0`; no 0.4 s test on the booster step). OQ-309 (b) frame 4 hold and fade and (e) tint, scale and debris keep PROVISIONAL in the test names.
- IR-217 tests 2 and 9 (OQ-305 a, b): names are now `test_IR217_T2_goo_under_the_made_special_still_takes_the_takeoff_hit` and `test_IR217_T9_a_made_orb_on_a_dew_target_cell_is_landed_on_but_not_cleared` (no PROVISIONAL marker).

### 56.8 Changes of 26 Dec 2026 after P2 to P4 were built (IR-130 OQ-310, IR-131 NOTE, IR-171 (4a), IR-187 test 2)

- IR-130: a cascade step adds 0.25 to 0.40 s (was 0.30 to 0.45); `test_move_feel_ir130` and `test_pop_scale_ir146` read the new band.
- IR-131: `test_fall_overlap_ir131` no longer says "a fall waits until the cell is cleared on screen". It checks 0 <= fall start - pop start <= 1/60 s (`P.start_versus_pop`), never later than pop start + 0.12 s, and that `PictureTimeline.all_pictures_at` never holds two live standing pictures in one cell. A dying picture may share a cell with a falling one.
- IR-187 test 2: the gliders are read from group `dying_pictures` (`Round10.play_recorded` frames now carry `dying` next to `pics`); they sit below the special; the group holds none after t0 + 0.15 s.
- IR-171 (4a), PROVISIONAL (OQ-310 b): `tests/presentation/test_plan_compress_ir171.gd` reads `AnimationSteps.compress_plan` (= `PlanTiming.compress`) with a 12-Crane seam; step 7 (start 2.8 s, floor 0.4 s) snaps at 2.8 s.
- Helper `p2p4.gd`: `pop_starts(steps, cell)` lists every pop of a cell (a cascade clears one cell several times); a `lifted` special is not popped (IR-181); the wave step's `pop` key is the pop's LENGTH (0.1 s), the pop STARTS at `pop_delays[k]`; `clear_start` is the start of the first clear that lists a cell.

### 56.9 OQ-311 default A (26 Dec 2026): what counts as "refilled" and the leave frame of a held special

- `P.start_versus_pop` ignores a pop on a path cell once another piece has STARTED toward that cell (it is the piece's destination or lies on its path) after the pop and no later than this piece's start; landing no longer matters.
- A cell in a clear step's `lifted` list (converted or taken-off special, IR-140, IR-181) has no pop at the conversion; its pop for IR-224 is the start of its `rocket_fire`, `blast` or `crane_takeoff` fire step (`P.pop_starts`).
- `P.violators_text(sv)` lists every piece outside 0 to 1/60 s. IR-224 tests 8, 9, 10 are named OQ311.

### 56.10 OQ-312 default A (26 Dec 2026, Jade Orb + Crane only)

- A slot a converted Crane vacates (a cell in a `lifted` list of 4 or more cells whose `crane_takeoff` leaves it) is held from take-off to THAT Crane's landing (`crane_landing` on the take-off's `to`). `P.pop_starts` returns the landing as that slot's pop; `P.held_slots`-style helpers: `P._converted`, `P._crane_landing`.
- IR-224 test 11 (OQ312): the first fall into each such slot at or after the landing starts within one frame of it and at most 0.25 s after. A fall into the slot before the landing is not flagged (the spec says the cells above "may wait").
- IR-224 test 10 uses a replacement start of 0.015 s.

## 57. Animation playtest B part 8 (27 Dec 2026): IR-222 (1a), IR-231, IR-232, IR-233, IR-187 (3), (3a), IR-171 (9). OQ-313 defaults are PROVISIONAL (tests carry OQ313).

- **Helpers (tests/helpers).** `fuzz_plan.gd`: `run(level, seed, max_moves) -> Array[Dictionary]` plays the bot (real LevelSession, throwaway save) and returns per move `{level, seed, move, win, events, steps, before, m}`; `measure(steps, before, after)` is a copy of tools/timing/clip_probe.gd's measure (total, still, still2 = strict standstill, snaps, snap_kinds, empty, empty_cell, empty_n) using the IR-233 overlap (`overlap(xy, cell)`, `overlap_scaled`, `OVERLAP_LIMIT = 0.25`). `fall_stage.gd`: hand-built `fall` events: `plan(passes, pieces)`, `staircase()` (the L6 clip `6,2>7,3`, `6,1>7,2`, `6,0>6,1`), `serpentine(n)`, `stage_length(steps)`, `squashes(steps)`.
- **IR-231 (stage).** The `fall` steps of one stage (no clear between) play as one flow: a piece's `start` (from `move_delays`/`column_delays`) is within 1/60 s after its target cell's vacated time (the previous piece's overlap with it drops to 0.25); `stage_length` (first start to last landing = start + `fall_time`) is at most 0.4 s, else the steps are `snap` (IR-171 (4a)); one `squash` cell per piece at rest (none for a piece that moves again).
- **IR-187 (3).** The `clear` step that has `glide_to` also has `glide_fade` `{"start": 0.10, "duration": 0.05, "scale_to": 0.6, "alpha_to": 0.0}`; the dying gliders (group `dying_pictures`) show `alpha` and `scale` accordingly; round10 frames carry `alpha`.
- **IR-187 (3a).** Every non-finale `special` step has `grow` unless the step is `snap` or has a duration under the 0.12 s floor.
- **IR-222 (1a).** A `hit` or `obstacle_cleared` step for a neighbour-hit obstacle has `blocks: false` and starts at the pop start of the clear that caused it.
- **IR-232.** The gate is `test_acceptance_fuzz_ir232.gd`: all in plan terms, no window; takes about two minutes.

## 58. Early fall for a single plain Crane and the 27 Dec 2026 spec changes: IR-224 (10) tests 12 and 13, IR-231 (8), IR-232 (1), IR-187 (3b), IR-218 (7). OQ-312 (b) and OQ-313 are PROVISIONAL.

- **IR-224 test 12 (OQ312b).** Plan only. For a plain Crane tapped at (4,4) on the timing tool's board (`JM.board_for("crane", seed)`; the seed is searched so the Crane lands on a plain piece in column 7 and no match follows), with T = start of the `fire` step `crane_takeoff` and L = start of `crane_landing` (L - T between 0.4 and 0.8 s): every piece that falls or spawns in column 4 (`P.falling_pieces`) has `start` in [T, T + 1/60 s] and before L; the piece into (4,4) starts within 1/60 s of T, so the slot is empty at most 0.25 s from T; `P.pop_start(steps, (4,4)) == T`; `P.start_versus_pop` has no violator; no Crane gap over 1/60 s from 0 to L (`SF.longest_without`, needs `PictureTimeline.all_pictures_at`); events, final board and `sync` grid equal the logic-only run (`R3.check_events`). No new key is required: the early fall may carry `slot_early` or not.
- **IR-224 test 13 (OQ312b).** (a) Target at (4,2), the slot's own column above the slot (a cascade after the landing is allowed in the search): no column 4 piece starts before L; the slot's pop start is T. (b) Crane + Crane and Crane + Firecracker: no piece falls through a slot a Crane vacated before the FIRST Crane from that slot lands (several Cranes of one combo can leave one slot). Jade Orb + Crane stays under test 11 (its slots may wait; not asserted again). The bumped Crane is NOT tested here (no bump seam builds a Crane bump on this board).
- **IR-231 test 1 (OQ313 h).** Notation only: `6,2>7,3`, `6,1>7,2`, `6,0>6,1` are `Vector2i(x, y)` with x = column, y = row (`tests/helpers/fall_stage.gd` `staircase()`); in (row, column) form (2,6)>(3,7), (1,6)>(2,7), (0,6)>(1,6). Labels changed; no assertion changed.
- **IR-231 (8) plan keys.** `stage_f`, `slot_early`, `squash_early`, `round_with`, `glide_fade` are allowed on a step; NO test requires one when the step is snapped. (`test_special_grow_ir187` still reads `glide_fade` on the unsnapped match-made special, IR-187 test 2.)
- **IR-232 (1).** A non-win plan with no `convert` or `wave` step is at most 2.5 s; a plan that holds one (Jade Orb combos) at most 3.0 s. Test 4 (L15 seed 4 move 10, L6 seed 2 move 3) keeps 2.5 s.
- **IR-187 (3b) glide frame tolerance (OQ313 i).** On the built scene a glider (group `dying_pictures`) is freed in the first rendered frame at or after t0 + 0.15 s: the last frame that shows it is before t0 + 0.15 s with alpha at most 0.34, the next frame is at or after t0 + 0.15 s (so the fade value there is at most alpha 0.05 and scale 0.7). The old "last seen alpha at most 0.05, scale at most 0.7" is gone (it failed at 0.053 under load).
- **IR-218 (7).** For a single plain Crane the slot's refill no longer waits for the landing; the Crane stays on screen until take-off as before (test 12 checks the gap).

## 59. Rocket wait (IR-169 (7)), early Crane fall (IR-224 tests 13, 14), IR-232 test 2a (27 Dec 2026). OQ-313 (j) option C is the owner's; (k) is PROVISIONAL.

- **Helper `tests/helpers/rocket_wait.gd`.** `set_off(steps)` lists `rocket_fire` steps with a `special_hop` on the same cell that ends (0.12 s) before the fire; `analyze(steps, fire_i)` gives contact `c` (the hop's start), `base = c + 0.12`, the pieces from `P.falling_pieces` whose destination `to` lies in the fire step's `cells` (line) and are waiting (start <= base, land > base), landed, or later; `expected` = base or the latest waiting landing; `fires_on_time(a)` = fire start in [expected, expected + 1/60]. `find(kind, min_total, filter)` searches seeded boards ("wait", "landed", "other", "none").
- **IR-169 tests 8 to 12.** The set-off Rocket's fire step start (via `R3.starts`) must equal `expected` as above. No new key is required. A step `hold_rule` "IR-169" is allowed for any `wait` step that carries `hold: true` (IR-189 NAMED list). T12 (over-cap case) uses the longest seeded case (plan at least 2.0 s): no snapped `fall`/`spawn`/`clear` (`FP.measure(...).snap_kinds`), total at most 2.5 s (3.0 s with `convert`/`wave`), `still2` at most 0.4 s.
- **IR-224 test 13 (REPLACED).** A Crane aimed at (4,2) (slot (4,4)): the piece into the slot starts within [T, T + 1/60 s] of the take-off; slot empty at most 0.25 s from T; a live picture stands at (4,2) at the landing (`PA.pictures_at`). **Test 14.** Crane + Crane: for the first take-off from each slot, the first piece falling into the slot starts within 1/60 s of that take-off. Crane + Firecracker: pieces through a vacated slot start only after the first landing from it (old test, now its own function).
- **IR-232 test 2a.** L20 seed 3 move 11 and L25 seed 1 move 8: empty at most 0.25 s, plan within cap, standstill at most 0.4 s, every set-off Rocket's fire at or after its `expected` and within 1/60 s of it when it waited.

- **Rocket wait EXTENDED (27 Dec 2026, IR-169 (7), OQ-313 (j) decision 2).** A beam piece = a piece whose fall ends in a cell of the Rocket's line (not its own cell) and whose `fall` step index is below the `rocket_fire` step's index in the plan list, started or not; the Rocket waits for its landing when it is after c + 0.12 s. `P.falling_pieces` now also returns `step` (the plan index of the fall or spawn step). `RW.analyze` keys: `waiting` (beam pieces unlanded at c + 0.12 s), `unstarted` (the part of them that starts after it), `landed`, `later` (= `later_step` + `refill`), `outside`, `expected`, `start`. `RW.has_kind` kinds (all but "wait" need no unlanded beam piece): "wait", "landed", "later_step", "refill", "outside", "none"; own refill = a piece AFTER the fire in the list; a piece before it always counts as a beam piece. IR-169 tests 8, 8b, 9, 10 (three kinds), 11 (+ unstarted variant), 12, 13 and tests 1, 4, 5 use `RW.analyze(...).expected`; IR-189 test 2 allows the named hold. No new `src/` field is needed beyond the plan's existing `fall`/`rocket_fire`/`special_hop` data.

## 60. Playtest of 27 Dec 2026 (28 Dec 2026): IR-240 to IR-247. Stagger, caps and the 0.25 s finale rule are PROVISIONAL (OQ-322 to OQ-325).

60.1 Finale order (IR-240, IR-241, IR-242), `tests/presentation/test_finale_order_ir240.gd`.
- The first finale `special` step (finale true) starts at or after the end of every step of the winning move (debris, sync, outcome excluded); at that time nothing moves and no cell under a standing picture is empty (cells that held a piece before the move).
- `FinalePlan.build(n)`: `gap` = min(0.15, 1.5 / n); `appear_starts[k] = k * gap`; `fire_starts` strictly increasing (one fire after another), each at or after its own appearance; `go_at` = `fire_starts[0]`; `end` <= 6.0; `coins` 20 + 5 n. (CHANGED from gap 0 or 0.05 and "all fire in one frame".)
- In a built plan (`PA.finale_plan`): finale `special` steps start 0.15 s apart (+-1/60 s); between two finale `rocket_fire` steps (steps with `finale_index`) a `fall`/`spawn` stage exists and its last landing (`P.falling_pieces` `land`) is at or before the next fire's start. Logic events and final board stay the logic-only result (so the fall stage between fires must be built from the events by the plan, not from new logic events).
- IR-242 (CHANGED 28 Dec 2026, owner exception): tests T1 (first fire: nothing moves, no empty cell under a piece), T2 (every fall lands before the next fire), T3 (plan <= 6.0 s for 3 and 10 Rockets), T4a-c (cells cleared at or after the LAST Rocket's fire start are filled within 0.25 s + 1/60 s: `FP.measure(steps, before, after, min_start)`, new optional 4th argument, default -1 = all cells), T5 (non-win moves of levels 1-3 keep 0.25 s). Rockets 1..N-1 cells are exempt (IR-233 4a). No `src/` API needed.
- Old tests changed because IR-241 supersedes IR-109/IR-183 (gap 0 or 0.05, all fires in one frame): `test_finale_plan_ir109.gd` (four moves, ten moves, sixty moves, cap for every count) and `test_finale_appear_ir183.gd` (`_gap_ok`, T3). `test_converted_visible_ir140.gd` (0.08 s gap between Jade Orb take-offs) is NOT a finale rule and is unchanged.

60.2 Frame-time gate (IR-245, IR-246, IR-247), `tests/zz_frame_gate/test_frame_time_ir246.gd` (own folder so it runs last: IR-173 counts dead tweens), helper `tests/helpers/frame_gate.gd`.
- A wall-clock measurement on a real `GreyboxBoardView` + `AnimationQueue` (Engine.max_fps 60) in the headless run. A frame is "moving" when any live picture changed position, scale or alpha since the previous frame, or a dying picture exists. A gap counts when the frame that ends it is moving. 130 ms or more fails (`FG.LIMIT`). Judder = 3 or more beats of (changed, then unchanged) in a row, checked for the finale of level 38 and for 14@12, 15@24, 16@26.
- Finale inputs: `FG.find_win(level)` = the bot's first win with 2 or more leftover moves in seeds 1 to 6 (then with 60 extra moves), replayed logically up to the last move; the last move is played in the scene. Play inputs: `FG.prepare_play(level, moves_left, kind)`: `cascade` (the first move with most `clear` events), `debris` (most `obstacle_cleared`, then `hit`), `crane_fill` (Jade Orb swapped with a Crane on a free pair), `rocket_sideways` (a row Rocket tapped).
- Each test prints `FRAMEGATE <tag> max <ms> in step '<type>'`. The gate's list `FG.PLAY_INPUTS` must hold 22@24 and 39@5 (`FG.gate_complete`).

60.3 Cart leaves (IR-243), `tests/presentation/test_cart_leaves_ir243.gd`. NEW API: `cart_roll_off` step `beats` (settle, tip, roll, fade; start relative to the step; last ends within `duration`), `duration` <= 1.0, `blocks` false; `CartView.roll_frame(footprint, board_rect, roll_to, t) -> {rect, center_x, rotation, wheel_rotation, alpha}`; `AnimationSteps.still_time` ignores `cart_roll_off`.

60.4 Debris (IR-244), `tests/presentation/test_debris_caps_ir244.gd`. NEW constants in `AnimationSteps`: `DEBRIS_BURST_CAP` 12, `DEBRIS_SECOND_CAP` 150, `DEBRIS_LIFE_MAX` 0.5, `DEBRIS_MOVE_BUDGET` 36. Each `debris` step is one burst; particle `life` <= 0.5; a move's total <= 36; any 1.0 s window <= 150; a tile that breaks alone gets 1 to 12. `test_beams_debris_ir133.gd` life test now reads 0.05 to 0.5 s (was 0.4 to 0.8 s).

## 54. UI fixes from the 27 Dec 2026 playtest (IR-280 to IR-284; presentation only; OQ-350 Option A, OQ-351 Option B)

54.1 Test helper `tests/helpers/ui_fixes.gd`: writes a throwaway level file (`user://zf_uifix_level_*.json`: fixture 012 with one OB07 goal and chosen id / moves) and a throwaway save (`user://zf_uifix_*.json`), opens the real greybox scene through the existing seam `GreyboxScene.play_next(path)` ("a path = that file is used for the level"), freezes the board and primes the 3-match swap (3,5)<->(3,4). Never touches `user://greybox_save.json`.

54.2 IR-280 Skip button (`tests/greybox/test_skip_button_ir280.gd`). NO new API. Invariant on every frame: `GreyboxScene.skip_button.visible` implies `GreyboxScene.queue.is_playing()`, and it is false for a plan of at most 1.5 s. Today the button stays on after `AnimationQueue.abort_playback()` (the outer watchdog; no `finished` is sent) and when `show_home()` is called while a plan plays. godot-engineer: hide it on every path that ends or replaces a plan (e.g. refresh it each frame from `queue.is_playing()` and `needs_skip(queue.current_plan)`, hide in `show_home`).

54.3 IR-281 One banner (`tests/greybox/test_one_banner_ir281.gd`). NO new API. Banners = `GreyboxScene.prompt_bubble` (PromptBubble) and `GreyboxScene.booster_nudge` (Label). At most one is `visible` in any frame; `_show_booster_nudge(booster)` hides the prompt bubble in the same call (newest replaces older, OQ-350 A); two nudge calls in one frame leave the later text `"Tap the <Booster> first!"` whole; `_clear_booster_nudge()` plus `_clear_prompt_views()` leave none. Private methods `_show_booster_nudge`, `_clear_booster_nudge`, `_clear_prompt_views` keep their names (the IR-178 tests already call them).

54.4 IR-282 Offer whole (`tests/greybox/test_offer_whole_ir282.gd`). NO new API. Reads `GreyboxScene.popups` (`_panel`, `_pages`, `accept_button`, `decline_button`, `offer_price`, `offer_held`, `offer_warning`). In every frame the panel is hidden, or the offer page is up with "Out of moves!", "+5 moves", the price row, the held row, and both buttons visible with a size and text. These tests PASS today in headless mode (the owner's bar was not reproduced there); they guard against it coming back. The "bare bar" detector `_bare_bars` flags a visible thin (60 px) wide (300 px) control with no text or children near the booster bar.

54.5 IR-283 Pause switches (`tests/greybox/test_pause_audio_switches_ir283.gd`). NEW:
```
GreyboxPopups.AUDIO_SWITCHES_VISIBLE: bool = false     the ONE const (no other flag for the switches in src/ or scenes/); read only by the pause page
GreyboxPopups.audio_switches_override: int = -1         test seam, an instance var: -1 = use the const, 0 = hide, 1 = show; read each time show_page("pause") runs
GreyboxPopups.show_page("pause")                        with switches hidden: sound_button and music_button are `visible = false` (no gap: the page's combined minimum height is two switch rows shorter);
                                                        shown: their text is "Sound: on" / "Music: on" (the scene still sets it in _refresh)
```

54.6 IR-284 Win popup (`tests/greybox/test_win_popup_ir284.gd`). NO new API. After a win, once `queue.is_playing()` is false: `_current_page() == "win"`, `popups.current_page() == "win"`, `home_view.visible == false`, `_story == null`, `_celebrating == false`, the session still holds the won level. OQ-351 B: on levels 16, 25 and 50 (`MetaRules.story_moment == "after_win"`) the win popup shows FIRST; `_on_queue_finished` must no longer open the story first. WHEN the scene then plays (after Next level, or after the popup) is not tested. The Next level button loads level n+1 only when pressed. Today T4 fails on levels 16, 25 and 50 (page is "story").
## 61. Lantern v2 pictures and float-away: IR-270 to IR-277 (NEW 28 Dec 2026; OQ-360 to OQ-363 defaults A are PROVISIONAL) - presentation and text only, assumed API

Supersedes tests 1 to 3 of IR-204 (OQ-360 A) and the lantern part of IR-121 (OQ-361 a A). Tests: `tests/theme/test_lantern_v2_ir270.gd` (IR-270, IR-275), `tests/presentation/test_lantern_v2_plan_ir271.gd` (IR-271, 272, 273),
`tests/presentation/test_lantern_v2_float_ir274.gd` (IR-274, 276), `tests/presentation/test_lantern_text_ir277.gd`; helper `tests/helpers/lantern_v2.gd`. Changed old tests: `test_lantern_keys_ir204.gd` (T1, T2 removed, T5 on the new signature),
`test_board_art_keys.gd` (+4 `lit` keys), `test_board_art.gd` (key regex gets `lit`), `test_light_up_ir121.gd` (lantern test 2 reads the new light-up). Needs `--import` once for the 4 `lit` pictures.
Not tested here: IR-277 tests 3 and 4 (IR-123/IR-124 tests cover once-per-level and the 140 limit); IR-274 test 2 (a swap during the float needs the scene: view test, left to the playtest).

61.1 Theme (IR-270, IR-275). H = hits still needed = `hp + 1` while the lantern is on the board. Start hp = `content.hp_start` (already in `BoardSnapshot.obstacle_grid`; a dictionary without it means `hp_start = hp`).
- `ObstacleTheme.lantern_stage(start_hp: int, h: int) -> String`: `"closed"` for h >= 4, h == 3 with start_hp < 3; `"blend"` for h == 3 with start_hp == 3; `"torn"` h 2; `"open"` h 1; `"lit"` h 0.
- `ObstacleTheme.lantern_key(colour: String, stage: String) -> String` (NEW signature, was `(screen_hp: int, color: String)`): `"OB08_" + letter + "_" + stage` for letters r, b, g, y (lower case) and stages closed, torn, open, lit; `""` for any other colour. `TEXTURES` gains the four `OB08_<c>_lit` keys.
- `ObstacleTheme.lantern_layers(colour, start_hp, h) -> Array[Dictionary]` of `{"key": String, "alpha": float}`: one entry (alpha 1.0) normally, two entries (`closed` 0.5, `torn` 0.5) in the blend.
- `ObstacleTheme.content_keys(content, rect)` for an OB08 entry uses `hp` and `hp_start`: returns the layer keys (two keys in the blend, one otherwise).

61.2 Plan (IR-271 to IR-274, IR-276).
- The `light_up` step with `id` OB08: `{"type": "light_up", "id": "OB08", "cell": Vector2i, "duration": 0.47..0.57, "fade": 0.12, "float": {"start": 0.12, "duration": 0.35..0.45, "rise_cells": 0.9..1.1, "alpha_from": 1.0, "alpha_to": 0.0}, "blocks": false}`; it has no `glow` or `sparkles` key. The shrine's `light_up` is gone already (carts).
- `AnimationSteps.total_duration` and `still_time` ignore this step (like `debris`), so the float may outlast the plan by up to 0.52 s (OQ-361 b A). The float is not movement for the 0.4 s standstill (`FuzzPlan.measure.still2`, OQ-361 c A).
- `PictureTimeline.obstacle_pictures_at(steps, t, obstacles_before)` lists lantern pictures `{"cell", "key", "alpha", "scale", "role"}`: a hit changes picture over 0.12 s from the hit step's start plus its `fade_delay` (old 1 to 0, new 0 to 1; a blend target ends with closed 0.5 and torn 0.5; out of the blend closed goes to 0 and torn to 1); a lantern that is lit fades old to `OB08_<c>_lit` over 0.12 s (no `open` frame when a match takes the last screen hit and lights it); after the fade the obstacle list holds no OB08 picture for that cell. Scale never above 1.08 and exactly 1.0 at rest.
- `PictureTimeline.lantern_floats_at(steps, t) -> Array[Dictionary]` of `{"cell", "key": "OB08_<c>_lit", "alpha", "scale": 1.0, "rise_cells"}` between `light_up` start + 0.12 and its end; empty after that. `PictureTimeline.lantern_floats_after_skip(steps) -> Array` is always empty (Skip and the 3.0 s snap remove floats).
- Hit steps of two lanterns in one match start 0.03 s apart in reading order (IR-225 stagger); the first `fall` of a move starts at the same time with or without a lantern.

61.3 Text (IR-277). `data/tutorial/prompts.json` level `"10"` `start` text is exactly "The creep has drained the colour from these lanterns. Clear it, then light each one with its own colour." (speaker Binturong). No level text contains "tear" or "open the screen" (case-insensitive).
## 54. Tutorial presentation, idle hint wiggle and hero facing (IR-250 to IR-263, 28 Dec 2026; PRESENTATION ONLY, branch tutorial/presentation)

Written BEFORE the code, so every name below marked NEW is a placeholder the engineer may rename if the tests are updated with it (tell test-engineer). Names not marked NEW already exist and are read as they are. Test files: `tests/greybox/test_tutorial_board_rect_ir256_262.gd`, `test_tutorial_hero_ir251_252.gd`, `test_tutorial_stages_ir250_253_254.gd`, `test_tutorial_one_banner_ir263.gd`, `test_idle_hint_wiggle_ir257.gd`, `tests/game/test_hint_finder_goal_ir258.gd`, `tests/presentation/test_hero_facing_ir260_261.gd`; base class `tests/helpers/tutorial_view_base.gd`.

How the tests measure (so the engineer can match them):
- Board rectangle = `Rect2(board_grid.to_global(Vector2.ZERO), Vector2(board.width, board.height) * board_grid.cell_size * board_grid's global scale)`, plus `GreyboxScene.board_scale()`. Tolerance 0.01 px. Viewports are the 5 window sizes as viewport sizes (`GreyboxScene.set_view_size`): 540x960 = 1080x1920, 390x844 = 1080x2337, 360x800 = 1080x2400, 820x1180 = 1334x1920, 768x1024 = 1440x1920. The "normal frame" is the same level with every prompt seen and every booster tutorial done. The board must be the same in every frame of the walk (banner enter and leave sampled at 60 fps steps via `scene._process(1/60)`), so the old band logic that shrinks the board (`_sync_band_state`, the 0.75 and 0.6 floors in PromptBubble.plan) must go; `board_scale()` stays 1.0 or whatever the normal frame has.
- Touches are real `InputEventMouseButton` events sent to `GreyboxScene._unhandled_input` (press and release at a cell centre in view pixels). A touch on the board during stage 4 must be refused by that path (IR-254).
- The Peach Toss pop-up, banners, pointer and hero are driven by `session` state plus `scene._process`; tests call `scene._on_hero_button(booster)` for a button tap, `session.dismiss_tutorial_prompt()` for a touch on the banner, `session.swap`, `session.cancel_hero_booster`, `session.pick_line`.

### 54.1 GreyboxScene (scenes/greybox/greybox.gd), NEW
- `tutorial_stage() -> int`: 0 no tutorial frame; 1 hero + banner introducing (pointer already showing if the prompt points at something); 2 pointer alone (banner and hero hidden after the touch, pointer node kept); 3 player acting (a move or booster running); 4 second-action pointer (Tail Slam / Hoof Tap / Peach Toss target cell, Peach Toss line choice); 5 hero closing banner (`after_*` moment).
- `pointer_info() -> Dictionary`: `{"visible": bool, "arrow_key": String ("" for a one-cell or button target, else "UI_ARROW_ROW" | "UI_ARROW_COL" | "UI_ARROW_DIAG_DOWN" | "UI_ARROW_DIAG_UP"), "arrow_rect": Rect2, "hand_rect": Rect2, "hand_key": "UI_HAND", "cells": Array[Vector2i], "instance_id": int, "loop_time": float}`. Rects in view pixels. `instance_id` is the get_instance_id of the ONE pointer node (it must survive the hero leaving, IR-253), `loop_time` the seconds into the swap loop (`TutorialHand.loop_length()`). `cells` = the cells it points at (the two swap cells, or the one suggested cell; `[]` for a booster button).
- `tutorial_layer_texture_keys() -> Array[String]`: the UiArt key of each texture held by a visible node of the tutorial layer; only `UI_HAND` and the four `UI_ARROW_*` may appear. No `draw_polygon` arrow in `tutorial_hand.gd`, `prompt_bubble.gd`, `greybox.gd`.
- Stage rules the tests pin: level 1 first_move shows stage 1 with the pointer visible; after the touch stage 2 (bubble hidden, no PromptBubble node visible, same pointer node); stage 5 never before the first action; level 23 after the button tap stage 4 with one cell and no arrow, no banner; level 36 never stage 4; `23.after_first_use` (target none) is stage 5 with no pointer. In stage 4 a tap on another cell or a swipe changes nothing (moves, coins, board, armed booster); Cancel returns to stage 2; Peach Toss pop-up open: a tap on a board cell does not close it.

### 54.2 PromptBubble (scenes/greybox/prompt_bubble.gd), NEW methods (all view pixels)
- `hero_rect() -> Rect2`: the rectangle of the hero's OPAQUE pixels as drawn (scaled, mirrored). Height / board height must be 0.60 to 0.70 (aim 0.65), whole rect inside the viewport, at the five sizes, for Kancil (1, 11), Binturong (23), Red Panda (29), Peafowl (36), Monkey (26).
- `hero_side() -> String`: "left" or "right" of the board's centre line. Rule IR-252: target in the right half (mean x of target cells; a booster button at its own x) -> "left", left half -> "right", exactly on the centre line or no target -> "left".
- `hero_mirrored() -> bool`: must equal `HeroFacing.tutorial_mirror(speaker, hero_side())`; constant during one prompt.
- `shown_text() -> String`: the words on the banner now.
- Overlap: the hero's rect may cover at most ONE board column sideways (cell_px) of the board rect (FIRM rule). The hero rect never intersects a target cell, the booster button, `pointer_info().arrow_rect` or `.hand_rect`. `box_rect()` and `ribbon_rect()` never touch the board rect (existing methods).
- `portrait_view_rect()` (existing) must stay inside the viewport.

### 54.3 One banner (IR-263), NEW
- `GreyboxScene.show_tutorial_banner(speaker: String, text: String) -> void`: shows a banner on the tutorial layer by the same path a due prompt uses; if one is showing it is replaced in that call. Tests count `PromptBubble` nodes under the scene (visible and total): never more than 1 in any frame, including level 29 when `29.tap_piece` becomes due while the Peach Toss banner shows, and the closing banner on level 1.

### 54.4 Idle hint wiggle (IR-257, IR-259), NEW
- `GreyboxBoardView.wiggle_tick(delta: float) -> void`, `GreyboxBoardView.wiggle_cells() -> Array[Vector2i]`. The wiggle moves only the two hint tiles (position and/or rotation of `cell_picture(cell)`), each staying within half a cell of its rest position, no other tile moves, `swap_demo_running()` is false, `GreyboxScene.hand` and `prompt_hand` stay hidden, `_demo_owner` stays null. Starts when `idle.is_showing()` (5 s, IR-110); `idle.touch()` or `idle.move_made()` followed by `scene._process(0.0)` puts every tile at its exact rest transform and `wiggle_cells()` is `[]`. `_update_hand` must not call `show_swap`, `start_swap_demo` or `hand.tap`. The tests drive time with `scene._process(0.05)` and `board_grid.wiggle_tick(0.05)`.
- IR-259: `HintFinder.find` returns `{"kind": "none", "cells": []}` when no legal swap exists (already true); no wiggle then.

### 54.5 HeroFacing (src/presentation/hero_facing.gd, class_name HeroFacing), NEW, all static
`const LEFT: int = -1`, `const RIGHT: int = 1`; `native(hero) -> int` (peafowl RIGHT, kancil RIGHT, binturong RIGHT, red_panda LEFT, anything else 0); `heroes() -> Array[String]`; `hero_of_key(key) -> String` ("HERO_red_panda_concern" -> "red_panda", "" for MENTOR_/GUARDIAN_); `hero_of_speaker(name) -> String` ("Red Panda" -> "red_panda", "Monkey" -> ""); `needs_mirror(hero, needed) -> bool`; `facing(hero, mirrored) -> int`; `sprite_mirror(entry, needed) -> bool` (entry `"auto_face": false` keeps the written `mirror`); `story_mirrors(sprites: Array) -> Array[bool]` (two sprites face each other's x; a lone sprite faces the screen centre x 540; sprites flagged `auto_face: false` keep their written mirror); `tutorial_mirror(speaker, hero_side) -> bool`. The story view (`greybox_story_view.gd`, `flip_h`) must use `story_mirrors` so the shipped `data/story/beat_*.json` panels face each other (the written `mirror` flags may stay or be removed).

### 54.6 UiArt, NEW
`UiArt.arrow_key_for_cells(a: Vector2i, b: Vector2i) -> String`: "UI_ARROW_ROW" for horizontal neighbours, "UI_ARROW_COL" for vertical ones (either order). `UiArt.arrow_key("diag_down_right") == "UI_ARROW_DIAG_DOWN"` and `"diag_down_left" == "UI_ARROW_DIAG_UP"` already hold.

### 54.7 HintFinder (IR-258)
No new API. Goal-helping swaps first (a hit or clear on an obstacle whose id is an UNFINISHED goal's id), then the top-most, left-most; non-goal swaps only when none helps.

### 54.8 Old tests changed (each carries a "CHANGED 28 Dec 2026" comment)
- `tests/greybox/test_prompt_band_ir161.gd`: `_check_clear` checks the banner (box + ribbon), not the hero, against the board and the band; the hero must only be inside the viewport (IR-252 lets it overlap the board edge). `test_IR161_the_portrait_feet_are_4_to_5_percent...` is pending (IR-150 now covers story scenes only).
- `tests/game/test_swap_hint_loop_ir149.gd`: the scene-source check now requires that only the tutorial prompt calls `show_swap`; `_update_hand` (the idle hint) calls neither `show_swap` nor `start_swap_demo`.
- Left as they are because they still hold: IR-110 clock tests, IR-111 finder tests (the top-most fallback when nothing helps is IR-258's fallback), IR-135 (no bubble or text on a hint), IR-167 (the swap demo of a tutorial stage), IR-149 tutorial loop timing.

### 54.9 Test fixes after the builder's report (28 Dec 2026)
- PENDING, OQ-327: the IR-252 "overlap at most one board column" assertion (in `_check_hero` and the narrowest-phone test of `tests/greybox/test_tutorial_hero_ir251_252.gd`) is now `pending("OQ-327: hero overlap cap vs 0.65 height, owner mockup")`. It cannot hold with IR-251's 0.60 to 0.70 height (hero picture is about 0.8 wide per tall). The height, side, viewport, banner and target checks stay. Put the assertion back when the owner settles it.
- Level 1 `1.start` points at the swap cells (2,5),(3,5) in the left half, so the hero is on the RIGHT (IR-124, IR-149, IR-250). Red Panda is drawn facing LEFT natively, so on the right it is NOT mirrored. Tests updated in the hero test and `test_hero_facing_ir260_261.gd` (the level 1 side test now says both prompts have the hero on the right).
- IR-255 closing banners tap the first cell of `pointer_info().cells`, not (3,3).
- IR-257 wiggle tests: `idle.touch()` before the 4.9 s tick; `hand` and `prompt_hand` are cast to Node2D.
- IR-262 all-levels test: a level with a `hint` moment (level 5) gets `idle.tick(5.0)` first.
- IR-167 test: `start_swap_demo(` must appear at least once in `greybox.gd` (first_move only; the idle hint no longer starts a demo, IR-257).

## 54. Story flow after a win (IR-234 to IR-239; 27 Dec 2026) - NEW / CHANGED API (names are the tests' placeholders)

Tests: `tests/story/test_story_flow_order_ir234.gd`, `test_story_flow_quit_ir238_239.gd`, `test_key_scenes_ir235_237.gd` (base: `tests/story/story_flow_base.gd`). All saves are throwaway `user://zf_*.json` files, never `user://greybox_save.json`.

54.1 Data (IR-235): top-level `"key_first_view": true` in `data/story/beat_007.json`, `beat_017.json`, `beat_025.json`, `beat_030.json`; absent or false in every other file.

54.2 `StoryPlayer` (src/story/story_player.gd) gets:
- `is_key_first_view() -> bool` (the file's flag).
- `skip_available() -> bool`: false while the beat is key AND not in the save's seen list; true otherwise.
- `skip()`: does nothing while `skip_available()` is false (stays open, same page, marks nothing).
- `tap()`: unchanged; a KEY beat is marked seen (`save.mark_story_beat_seen`) only when it closes (last tap, or skip once available). Constructing a player marks nothing. A non-key beat's marking stays with whoever starts the scene (IR-87).
- `static check_data(data: Dictionary) -> Array[String]`: build-time check; a `key_first_view` that is not a boolean returns an error string containing "IR-235".

54.3 `LevelSession.play_story_beat(moment)`: marks a non-key beat seen as now; for a key beat (7, 17, 25, 30) it only returns the level and marks NOTHING (the scene's end does). `story_beat_due` stays true for an unseen key beat until it has ended.

54.4 NEW `StoryFlow` (src/game/story_flow.gd, `class_name StoryFlow extends RefCounted`): a pure-logic model of the screens after Play and after a win. `StoryFlow.new(save: SaveService)`. The greybox scene should route through it (or mirror it). Methods:
- `events() -> Array[String]`, `clear_events()`. Event names: `finale_done`, `popup_shown`, `scene_started:N`, `scene_closed:N`, `celebration_shown` (level 50, right after its scene closes), `next_level_pressed`, `booster_choice_shown:N`, `board_shown:N`, `fail_screen_shown`, `home_shown`. `N` is the beat number (scene) or the level number (choice, board).
- `press_play() -> bool`: Play for `save.next_level()` (also used by the result screen's Next, see below). First, if an after-win beat of an earlier level is won but unseen (level 25 interrupted: `next_level() > 25`, 25 not in seen_beats), its scene starts at once from page 1 (`scene_started:25`) and the booster choice waits until it closes (IR-238 test 4). Then: `before_board` scene (15) before the board; booster choice (`booster_choice_shown:N`, from level 16) waits for `confirm_booster_choice()`; the attempt opens (`save.start_attempt`) at the latest when the board is shown; `after_play` scene (7, 17, 20, 30, 35, 40, 45) plays over the board. A non-key scene is marked seen when it starts, a key one when it ends. Returns false when the save refuses.
- `booster_choice_open() -> bool`, `confirm_booster_choice() -> bool` (emits `board_shown:N`, opens the attempt).
- `win()`: ends the open attempt as a win (`save.end_attempt("win")`) and emits `finale_done`, `popup_shown`; then, if the level's moment is `after_win` (16, 25, 50) and its beat is unseen, the scene opens by itself (`scene_started:N`; OQ-316 default).
- `fail()`: `end_attempt("fail")`, emits `fail_screen_shown`, never a scene. `quit_level()`: `end_attempt("quit")`, closes any open scene WITHOUT marking a key beat. `cancel_level()`: `save.cancel_attempt()`, no scene, no marking (IR-88).
- `popup_title() -> String` ("Level won!" once `win()` ran), `scene() -> StoryPlayer` (null when none is open), `scene_skip_visible() -> bool` (== the open scene's `skip_available()`), `tap()`, `skip()` (forwarded to the scene; the flow emits `scene_closed:N` when it ends).
- `next_level_enabled() -> bool` (false while a scene is open, and after level 50), `press_next_level() -> bool` (ignored = false and no event while a scene is open; otherwise emits `next_level_pressed` then continues like `press_play()`), `next_level_available() -> bool` (false after level 50), `home_button_enabled() -> bool` (false while the level 50 scene is open), `press_home()` (emits `home_shown`).

54.5 Changed older tests (the spec contradicts them): `tests/greybox/test_level_session_story_beats_ir87.gd` and `test_level_session_story_level4_ir87.gd` (a key beat 7, 17, 25, 30 is marked when its scene ends, and the player taps through instead of Skip), `tests/greybox/test_home_view_ir107.gd` (level 25: result screen first, scene by itself after it, Next ignored during the scene, no Skip). The greybox scene must therefore show the "win" popup, then open the scene, `_on_story_skip` must do nothing for an unseen key scene, and Next must be ignored while `_story != null`.
## 61. Cart wheel (IR-248, IR-249; 28 Dec 2026; OQ-364 defaults), `tests/presentation/test_cart_wheel_ir248_249.gd`
IR-214 test 1 now expects `ObstacleTheme.TEXTURES["CART_tied"] = "res://assets/board/obstacle_cart_body_tied.png"` and `["CART_open"] = ".../obstacle_cart_body_open.png"` (the old four files stay, are not named in `src/`). Files already exist: `cart_wheel.png` 384x384, bodies 640x640.
NEW in `CartView` (all pure numbers, no nodes; the board view builds the nodes from them):
- consts `WHEEL_TEXTURE = "res://assets/board/cart_wheel.png"`, `DUST_TEXTURE = "res://assets/fx/fx_dust_puff.png"`, `BODY_DRAW_ORDER: int`.
- `wheel_layout(picture_rect: Rect2, spin: float = 0.0) -> Array[Dictionary]`: [left, right]; each `{side, center: Vector2 (63,316 / 577,316 on the 640 picture, scaled to picture_rect), parent_scale: Vector2(86/192, 1), parent_rotation: 0.0, child_scale: Vector2 (0.5 * picture_rect.size.x/640 each axis), child_rotation: spin, radius: 96 * k, draw_order: int < BODY_DRAW_ORDER, texture}`. On-screen size = 384 * child_scale, then the parent's squash (21.5 x 48 px for a 64 px cell).
- `wheel_poses(footprint, board_rect, roll_to, t) -> Array[Dictionary]`: the same layout on `roll_frame(...).rect` with `spin = roll_frame(...).wheel_rotation`. 0 until beat 3 starts; negative (counter-clockwise) when rolling left, positive when right; |d spin| = dx / (96 * k) within 5%.
- `dust_puffs(footprint, board_rect, roll_to, t) -> Array[Dictionary]`: [] outside the `roll` beat; inside, two `{texture, center, blocks: false}` at each wheel's base (centre.y + about the radius).
`cart_roll_off` step keeps `duration == ROLL_SECONDS`, `blocks` false; `still_time` unchanged by it.


## 70. Final visuals test, tests half A (28 Dec 2026): pace IR-285..288, cranes IR-289..291, stuck moments IR-292..296, cart IR-297, lanterns IR-270..277 and IR-318

Tests are written BEFORE the code. Run each file alone with `-gselect=`; the whole suite is not needed. Names below are the tests' placeholders; the engineer may rename a constant only by telling test-engineer (the tests read them by name and fall back to the spec numbers when a name is missing, so a missing name shows as a failing number test, not a crash).

70.1 Pace (IR-285 to IR-288). Files: `tests/presentation/test_pace_ir285_288.gd`, helper `tests/helpers/pace.gd`. Many older tests were changed to read the new numbers (list at the end).
- `AnimationSteps.PACE_FACTOR: float = 1.15` (const). Every listed time is the old value x PACE_FACTOR; per-piece speed in cells per second is old / 1.15. Measured baselines of the build before this change (the "old" numbers): swap 0.12, invalid swap 0.20, one-cell fall 0.25 (4 cells per second), spawn grow 0.15, Rocket beam 0.25, plain move total 0.49, cascade move total 0.78.
- `AnimationSteps.SWAP_WOBBLE_ENABLED: bool = true` (const; the wobble is the swap's overshoot, IR-286). With it false: `swap` and `invalid_swap` steps carry `overshoot == 0.0` and `swap_ease(t, 0.0)` stays at or under 1.0 and equals 1.0 at t = 1. A const cannot be flipped in a test, so the "off" tests are pending (below).
- `AnimationSteps.EMPTY_LIMIT: float = 0.29` (the longest an empty cell may stay empty, IR-287; was 0.25). `tests/helpers/fuzz_plan.gd` reads the same number.
- Caps follow the factor: `PlanTiming.LINK_CAP` 0.46, `PlanTiming.MOVE_CAP` 3.45, `PlanTiming.REACT` 0.40, `AnimationSteps.MOVE_PLAN_CAP` 2.87 to 2.90, `AnimationSteps.COMBO_CAP` above 3.0 and at most MOVE_CAP, `AnimationSteps.STEP_FLOORS` `crane_react` 0.40 and `crane_takeoff` 0.46; `compress_plan(steps, cap)` default cap is `PlanTiming.MOVE_CAP`. Unchanged: default floor 0.12, wait floor 0.05, pop 0.12, cross-fade 0.12, squash 0.12, standstill gate 0.4 s.
- Pending (cannot be written without a way to override a const): IR-285 test 4 and IR-287 test 4 (run the pace at factor 1.0). The owner's eye is also needed for "feels slower but not slow".

70.2 Cranes (IR-289 to IR-291). Files: `tests/presentation/test_cranes_ir289_291.gd`, helper `tests/helpers/crane_group.gd`.
- Every Crane flight of a group of 2 to 4 Cranes gets its OWN `crane_react` step (so the count equals the number of Cranes), all starting together (within 1/60 s), `duration` 0.40.
- Takeoffs are in logic order, each at most 0.115 s after the one before, and each at most start + 0.40 + k x 0.115. No Crane picture stays standing or waiting after its takeoff, and the Crane pictures at the end equal the model's Cranes. (Old test numbers: takeoff at contact + 0.35 become contact + 0.40.)
- IR-291: 10 repeats of the same group give the same plan signature (no random timing).

70.3 Stuck moments (IR-292 to IR-296). Files: `tests/presentation/test_stuck_moments_ir292.gd` (S01..S17, one test each at the nearest scripted position, OQ-376 default A; plus table-completeness tests, IR-293 T3, IR-294 T3, IR-295 T3), `tests/presentation/test_lantern_order_ir296.gd`, `tests/zz_frame_gate/test_frame_time_s17_ir288.gd` (scene level, passes today as a guard), helper `tests/helpers/stuck.gd`.
- Plan steps that are a named hold (the S-table "wait" moments) carry a `hold` key (String, the reason) so a deliberate hold is told apart from a stall: IR-288's dead-time check ignores steps with `hold`. Dead time above 0.05 s plus one frame without a `hold` fails.
- No grey "?" placeholder picture (`AnimationSteps.UNKNOWN_LOOK`) in any frame (IR-294): the test prints what was drawn when it finds one.
- Dust and debris (IR-294): at most 3 puffs in a frame, at most 12 per move, bursts at least 30 ms apart. Today one frame shows 36.
- IR-296 (CHANGES IR-273 test 2): the first frame of a lit lantern's float comes at or before the first piece moving into its cell (a top-row refill may not spawn before the float's first frame), and no live piece picture overlaps the floating lantern by more than 0.25 of a cell. Presentation only: the events and the model's removal of the lantern do not change. The float starts at `light_up` start + 0.12, so the fall into that cell is held to that moment. A real bug found on the way: S14 (level 31) a plain piece falls onto a plain piece (overlap), left for the engineer.
- Two scripted positions are approximations and say so in the test output: S10 (level-21 last move, built with `three_builder(1)`) and the crane rows S01, S06, S10, S16 (their levels have no Cranes).

70.4 Cart (IR-297). File: `tests/presentation/test_cart_roll_ir297.gd` (extends `cart_test_base.gd`). Plan-level tests (positions, 10 runs, two carts, survives `compress_plan`: `cart_roll_off` must not be dropped or shortened) pass or need only the numbers. Scene-level tests need:
- `CartFx.kind() -> String` ("roll" while it rolls under the wheel animation, "free" for the loose cart), `CartFx.wheel_rotation() -> float`, `CartFx.center_x() -> float` (instance methods on the CartFx node).
- The roll CartFx node is freed at the step's end, by Skip, by the 3 s snap, by `AnimationQueue.abort_playback()` and by `GreyboxBoardView.setup()` (quit or restart).

70.5 Lanterns (IR-270 to IR-277, IR-318; supersedes the lantern lines of sections 51 and 61). Three pictures per colour: `closed` (3 or more hits left), `open` (2), `lit` (1); the last hit floats it away. The retired third picture, the blend and any glow in code are gone; the word for the retired stage may appear in no `.gd` or `.tscn` under src/, scenes/, tools/, data/ or tests/ (IR-275 test 4 greps, whole word, any case). H = hits left = screen hp + 1 while the lantern stands. Files: `tests/theme/test_lantern_v2_ir270.gd` (IR-270, IR-275), `tests/theme/test_lantern_scale_ir318.gd`, `tests/theme/test_lantern_keys_ir204.gd`, `tests/presentation/test_lantern_v2_plan_ir271.gd` (IR-271, 272, 273), `tests/presentation/test_lantern_v2_float_ir274.gd` (IR-274, 276), `tests/presentation/test_lantern_order_ir296.gd`, helper `tests/helpers/lantern_v2.gd`.
- `ObstacleTheme.lantern_stage(h: int) -> String`: ONE argument (was `(start_hp, h)`): "closed" for h >= 3, "open" 2, "lit" 1, "" 0. (Level 40, screen hp 3: H = 4 and H = 3 both closed, OQ-375 (a), provisional.)
- `ObstacleTheme.lantern_key_for_hits(colour: String, h: int) -> String` = `"OB08_<c>_<stage>"`.
- `ObstacleTheme.lantern_key(colour, stage)` accepts only closed, open, lit (any other stage gives ""); `ObstacleTheme.TEXTURES` holds exactly 12 `OB08_` keys, paths `res://assets/board/obstacle_ob08_<r|b|g|y>_<closed|open|lit>.png`. `ObstacleTheme.lantern_layers` is removed; `content_keys` for an OB08 entry returns exactly ONE key chosen by H = hp + 1 (hp 3 and 2 closed, 1 open, 0 lit).
- Plan: a hit cross-fades the old and new picture over 0.12 s (closed to open, open to lit); `hp_start` is no longer needed. A match that lights the lantern fades open to lit and floats it, with no resting `lit` frame. The float keeps the 0.35 to 0.50 s and total 0.47 to 0.64 s ranges (pace factor allowed).
- IR-318: `ObstacleTheme.lantern_rect(cell: Rect2) -> Rect2` (centred on the cell, one-argument: the same for every colour and stage) and `ObstacleTheme.lantern_sprite_scale() -> float` (box side / cell side, at least 0.80 and at most 1.45, overlap with each neighbour at most 0.25 of a cell at 48, 64 and 96 px). Art files are never edited: the md5 of the 12 files and `goal_lanterns_all.png` is pinned in `test_lantern_scale_ir318.gd`.
- Retired or replaced: IR-272 test 2 (blend) becomes open to lit; IR-276 test 3 (blend nodes) becomes "one picture node outside a fade"; the IR-204 tests were moved to three stages. IR-273 test 5 says "no lit picture" but under IR-270 `lit` is the resting picture at H = 1; the test reads it as "no float and no light-up step" (rule wording to confirm with rules-keeper).
- Pending: IR-276 test 1 on the built scene (node scale between stages) needs the owner's eye.

70.6 Older tests changed to the new numbers (they fail on the old numbers until the engineer changes the code): IR-130, 132, 139, 145, 151, 153, 171 (two files), 180, 187 (two files), 188, 219, 224, 231, 232, 233, 240, 181, 243 and the lantern tests above. Their numbers are old x `PACE_FACTOR` through `tests/helpers/pace.gd`.

70.7 Cart roll no longer blocks input (29 Dec 2026, IR-243 (iv), IR-297 (6), (7), tests 2, 2a, IR-285 cart line). Files: `tests/presentation/test_cart_roll_ir297.gd`, `tests/presentation/test_cart_leaves_ir243.gd`. The old rule "the move ends when the finished cart has rolled out" (`AnimationSteps.roll_end` in `AnimationQueue.play_steps`) is replaced. The engineer provides:
- `AnimationSteps.cart_block(steps: Array[Dictionary]) -> float`: seconds the cart holds the move gate after the roll's start. Must return 0.0 (never above 0.5). `AnimationSteps.still_time(steps)` must be at most the roll's start + 0.5 and does not count the roll. `AnimationQueue` must stop waiting for `roll_end` so `finished` is sent and `is_playing()` is false while the roll still plays (a swap 0.1 s after the roll starts is accepted at once).
- `CartFx.is_cart_roll() -> bool` (true only for the finished cart's roll; the freed-piece CartFx also has kind "free", so `kind()` alone cannot tell them apart), `CartFx.kind() -> String` ("roll" while the move owns it, "free" once it plays on independently after the move ends or the next move starts), `CartFx.wheel_rotation() -> float`, `CartFx.center_x() -> float`.
- The roll goes on as an independent effect while the next move plays. Its nodes are freed when the roll ends (at most 1.15 s after its first frame), on `AnimationQueue.skip()` (also during the next move), on `AnimationQueue.abort_playback()` (even when no move is playing), and on `GreyboxBoardView.setup()`. A leftover free roll never survives into a new attempt.
- `AnimationSteps.compress_plan` keeps the `cart_roll_off` step (unchanged test).
- Test helper assumption: a second valid swap exists on the `_board(1)` board after `BB.put(board, "B", [[5, 8], [6, 8], [8, 7]])` (swap (7,8)-(7,7)); if the board builder fills row 8 differently, only that helper in the test changes.
