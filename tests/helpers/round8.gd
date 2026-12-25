# Test helper for playtest round 8 (IR-167 to IR-175; API_CONTRACT.md section 47): a model hash for "nothing was committed", chain-link
# measuring, the seeded 200-move fuzz boards and a few board builders. Pure logic, no scene. A missing function fails ONE test.
# Check: used by tests/presentation/test_*_ir167 to _ir175 and tests/save_service/test_settings_ir174.gd.
extends RefCounted

const R3 := preload("res://tests/helpers/round3.gd")
const JM := preload("res://tests/helpers/juice_moves.gd")
const BB := preload("res://tests/helpers/board_builder.gd")
const NA := preload("res://tests/helpers/new_api.gd")
const AS_PATH: String = "res://src/presentation/animation_steps.gd"
const EPS: float = 0.0005
const SPECIAL_TOKENS: Array[String] = ["R-", "Y|", "RF", "YF", "RC", "YC", "O"]


## One number for "everything the game knows": cells, obstacles, goals, moves, coins and the random state (IR-167 (4)).
static func model_hash(b: BoardModel) -> int:
	var parts: Array = [var_to_str(BoardSnapshot.piece_grid(b)), var_to_str(BoardSnapshot.obstacle_grid(b)), str(b.moves),
		var_to_str(b.goals), str(b.rng.state), str(b.rng.seed)]
	if b.goal_tracker != null:
		parts.append(str(b.goal_tracker.coins))
	return "|".join(PackedStringArray(parts)).hash()


## Start of every step, absolute.
static func starts(steps: Array) -> Array[float]:
	return AnimationSteps.start_times(JM._typed(steps))


## Every direct link of the plan (IR-171 (1)): [{"i", "from", "link"}] for each step with "depends_on" >= 0; link = start to start.
## The Jade Orb + Jade Orb wave is the exemption of IR-171 (6) and is left out.
static func links(steps: Array) -> Array[Dictionary]:
	var st: Array[float] = starts(steps)
	var out: Array[Dictionary] = []
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var j: int = int(s.get("depends_on", -1))
		if j < 0 or j >= steps.size() or String(s.type) == "wave" or String(steps[j].type) == "wave":
			continue
		out.append({"i": i, "from": j, "link": st[i] - st[j], "type": s.type, "name": s.get("name", "")})
	return out


## The worst link in the plan (0 when the plan holds none).
static func worst_link(steps: Array) -> float:
	var worst: float = 0.0
	for l in links(steps):
		worst = maxf(worst, float(l.link))
	return worst


## A seeded random move of any kind: 3 to 6 random specials on a 9x9 board; a tap of one, or a swap of one with a neighbour.
## Returns {"build": Callable (fresh equal board), "move": Callable}.
static func fuzz_case(seed_value: int) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value * 7919
	var cells: Array[Vector2i] = []
	var tokens: Dictionary = {}
	var n: int = rng.randi_range(3, 6)
	while cells.size() < n:
		var c: Vector2i = Vector2i(rng.randi_range(0, 8), rng.randi_range(0, 8))
		if not cells.has(c):
			cells.append(c)
			var tok: String = SPECIAL_TOKENS[rng.randi_range(0, SPECIAL_TOKENS.size() - 1)]
			if not tokens.has(tok):
				tokens[tok] = []
			(tokens[tok] as Array).append([c.x, c.y])
	var first: Vector2i = cells[0]
	var move: Callable
	if rng.randf() < 0.5:
		move = R3.tap_move(first)
	else:
		var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		var other: Vector2i = first + dirs[rng.randi_range(0, 3)]
		if other.x < 0 or other.y < 0 or other.x > 8 or other.y > 8:
			other = first + Vector2i(1 if first.x < 8 else -1, 0)
		move = R3.swap_move(first, other)
	return {"build": func() -> BoardModel:
		var b: BoardModel = BB.blank(9, 9, seed_value)
		b.palette = BB.spread_palette()
		for tok in tokens:
			BB.put(b, String(tok), tokens[tok])
		return b, "move": move}


## Index of the first step of this type (and fire name) whose cell is `cell`, or -1.
static func step_at(steps: Array, type: String, name: String, cell: Vector2i) -> int:
	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		if s.type == type and (name == "" or s.get("name", "") == name) and s.get("cell", Vector2i(-9, -9)) == cell:
			return i
	return -1
