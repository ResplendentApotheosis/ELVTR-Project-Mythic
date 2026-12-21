# Plays levels 1..50 in order like a player, headless, through the REAL LevelSession, SaveService, StoryPlayer and
# the level bot's move chooser. Uses a throwaway save under user://. Writes a markdown report; never fixes anything.
# Check: "$GODOT_BIN" --headless -s res://tools/playthrough/playthrough.gd -- --seed 1 --out reports/playthrough/playthrough_2026-12-20.md
extends SceneTree

const MAX_ATTEMPTS: int = 8
const MAX_STEPS: int = 400          # safety stop for one attempt
const HERO_LEVELS: Dictionary = {11: "hoof_tap", 23: "tail_slam", 29: "peach_toss", 36: "feather_fan"}
const FRAGMENT_LEVELS: Array[int] = [26, 30, 33, 35, 38, 40, 45, 50]


class Clock:
	extends RefCounted
	var now: int = 1700000000

	func read() -> int:
		return now


# Catches every push_error / push_warning / script error printed while the run goes on.
class LogCatcher:
	extends Logger
	var lines: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		var kind: String = ["ERROR", "WARNING", "SCRIPT", "SHADER"][clampi(error_type, 0, 3)]
		lines.append("%s %s:%d %s %s" % [kind, file.get_file(), line, code, rationale])

	func _log_message(message: String, error: bool) -> void:
		if error:
			lines.append("STDERR " + message.strip_edges())


var _catcher: LogCatcher = LogCatcher.new()
var _problems: Array[Dictionary] = []   # {sev, level, what, cause}
var _seed: int = 1
var _stress: bool = false   # --stress: some attempts are quit early so the retry, lives and buy-lives paths run


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_seed = int(_opt(args, "--seed", "1"))
	_stress = args.has("--stress")
	var out: String = _opt(args, "--out", "reports/playthrough/playthrough_2026-12-20.md")
	OS.add_logger(_catcher)
	var rows: Array[Dictionary] = _play_all()
	OS.remove_logger(_catcher)
	var text: String = _report(rows)
	var abs_path: String = ProjectSettings.globalize_path("res://").path_join(out)
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var f: FileAccess = FileAccess.open(abs_path, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()
	var won: int = 0
	for r in rows:
		if r.result == "WON":
			won += 1
	print("playthrough seed %d: %d levels won, %d problems, report %s" % [_seed, won, _problems.size(), out])
	quit(0)


func _opt(args: PackedStringArray, name: String, fallback: String) -> String:
	var i: int = args.find(name)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else fallback


func _problem(sev: int, level: int, what: String, cause: String) -> void:
	_problems.append({"sev": sev, "level": level, "what": what, "cause": cause})


# ---------------------------------------------------------------- the whole run

func _play_all() -> Array[Dictionary]:
	var clock: Clock = Clock.new()
	var save_file: String = "user://playthrough_save_%d.json" % Time.get_ticks_usec()
	var save: SaveService = SaveService.new(save_file, Callable(clock, "read"))
	var rows: Array[Dictionary] = []
	var stopped: bool = false
	for n in range(1, 51):
		var path: String = "res://levels/level_%03d.json" % n
		if not FileAccess.file_exists(path):
			rows.append({"level": n, "tier": "", "beat": MetaRules.story_moment(n), "attempts": 0,
				"result": "NO FILE", "moves": "-", "notes": ["level file does not exist yet"], "ms": 0})
			continue
		if stopped:
			rows.append({"level": n, "tier": "", "beat": MetaRules.story_moment(n), "attempts": 0,
				"result": "NOT PLAYED", "moves": "-", "notes": ["an earlier level was never won, so this one is locked"], "ms": 0})
			continue
		var row: Dictionary = _play_level(n, path, save, clock)
		rows.append(row)
		if row.result != "WON":
			stopped = true
	for f in [save_file, save_file + ".tmp", save_file + ".bak"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	return rows


func _play_level(n: int, path: String, save: SaveService, clock: Clock) -> Dictionary:
	var t0: int = Time.get_ticks_msec()
	var level: Variant = LevelLoader.read_level_file(path)
	var info: Dictionary = level if level is Dictionary else {}
	var row: Dictionary = {"level": n, "tier": String(info.get("tier", "")), "beat": MetaRules.story_moment(n),
		"attempts": 0, "result": "NOT WON", "moves": "-", "notes": [], "ms": 0}
	var notes: Array = row.notes
	var log_start: int = _catcher.lines.size()
	var moment: String = MetaRules.story_moment(n)
	var session: LevelSession = LevelSession.new(path, save)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = _seed * 1000 + n
	var coins_before: int = save.coins()
	var streak_before: int = save.streak()
	var frag_before: int = save.fragments("rat")
	# hero boosters: locked before their level, unlocked from it (checked after start)
	for b in HERO_LEVELS.values():
		if MetaRules.booster_unlock_level(b) > n and save.hero_unlocked(b):
			_problem(2, n, "hero booster %s unlocked before its level" % b, "SaveService._unlock_boosters")

	# IR-127: the level 1 comic plays at launch, before the home page
	if moment == "launch":
		HomeScreen.launch_plan(save)

	# before_board story beat
	if moment == "before_board":
		_walk_beat(session, n, "before_board", notes)

	var won: bool = false
	var attempt_no: int = 0
	var best_left: String = ""
	var hero_done: bool = false
	var offer_used: bool = false
	while attempt_no < MAX_ATTEMPTS and not won:
		attempt_no += 1
		var opts: Dictionary = {"seed": _seed * 100000 + n * 100 + attempt_no}
		var started: bool = false
		if attempt_no == 1:
			started = session.start(opts)
		else:
			started = _retry(session, save, n, opts, notes)
		if not started:
			_problem(1, n, "level could not start (attempt %d): %s" % [attempt_no, session.last_error], "SaveService.start_attempt or LevelLoader")
			notes.append("could not start: " + session.last_error)
			break
		row.attempts = attempt_no
		if session.state != LevelSession.PLAYING:
			_problem(1, n, "state is '%s' right after start, not playing" % session.state, "LevelSession._begin")
			break
		var start_moves: int = session.moves_left()
		if start_moves <= 0:
			_problem(1, n, "level started with %d moves" % start_moves, "level file or LevelLoader")
		if attempt_no == 1:
			_check_unlocks(save, n)
			if moment == "after_play":
				_walk_beat(session, n, "after_play", notes)
		offer_used = false
		var extra_moves: int = 0
		var steps: int = 0
		var coins_before_move: int = session.coins()
		while steps < MAX_STEPS:
			steps += 1
			if session.state == LevelSession.OFFER:
				if not offer_used and session.can_accept_offer():
					offer_used = true
					var price: int = session.offer_price()
					var c0: int = session.coins()
					if session.accept_offer():
						extra_moves += 5
						if session.coins() != c0 - price:
							_problem(2, n, "continue cost %d but coins went %d -> %d" % [price, c0, session.coins()], "GoalTracker.accept_offer / SaveService.sync_attempt")
						if session.state != LevelSession.PLAYING:
							_problem(2, n, "state '%s' after accepting the offer" % session.state, "LevelSession.accept_offer")
						continue
					_problem(2, n, "accept_offer refused although can_accept_offer was true", "LevelSession.accept_offer")
				session.decline_offer()
				break
			if session.state != LevelSession.PLAYING:
				break
			if session.board().moves < 0:
				_problem(1, n, "moves went below 0: %d" % session.board().moves, "MatchResolver")
				break
			if _stress and steps == 1 and attempt_no <= _quits_for(n):
				var lives0: int = save.lives()
				if not session.quit():
					_problem(2, n, "quit() refused while playing", "LevelSession.quit")
				elif (GoalTracker.FINALE_LEVELS.has(n) or save.unlimited_lives_active()) and save.lives() != lives0:
					_problem(2, n, "quitting a finale cost a life", "SaveService._finish_attempt")
				elif not GoalTracker.FINALE_LEVELS.has(n) and not save.unlimited_lives_active() and save.lives() != lives0 - 1:
					_problem(2, n, "quit did not cost exactly one life (%d -> %d)" % [lives0, save.lives()], "SaveService._finish_attempt")
				streak_before = 0   # a quit resets the streak
				notes.append("stress: quit attempt %d (lives %d -> %d)" % [attempt_no, lives0, save.lives()])
				break
			# IR-119: a forced booster tutorial step comes before any swap
			var pending: String = session.booster_tutorial_pending()
			if pending != "":
				hero_done = true
				_use_hero(session, save, n, pending, rng, notes)
				if session.booster_tutorial_pending() == pending:
					_problem(1, n, "tutorial for %s still pending after using it" % pending, "LevelSession._finish_tutorial_if_pending")
					session.quit()
					break
				if session.state == LevelSession.WON:
					won = true
					break
				if session.state != LevelSession.PLAYING:
					continue
			var move: Dictionary = LevelBot.choose_move(session.attempt, rng)
			if move.is_empty():
				_problem(1, n, "stuck: PLAYING with %d moves left but the bot found no legal move" % session.board().moves, "MatchResolver shuffle / no-move rescue")
				notes.append("stuck, no legal move")
				session.quit()
				break
			coins_before_move = session.coins()
			var events: Array[BoardEvent]
			if move.action == "tap":
				events = session.tap(move.cell)
			else:
				events = session.swap(move.from, move.to)
			if events.is_empty():
				_problem(2, n, "a move the bot checked as legal gave no events (%s)" % str(move), "bot/session disagree: LevelSession.swap vs MatchResolver on a copy")
				session.quit()
				break
			if session.state == LevelSession.WON:
				won = true
				break
		if steps >= MAX_STEPS and session.state == LevelSession.PLAYING:
			_problem(1, n, "attempt did not end in %d steps" % MAX_STEPS, "moves not being used up")
			session.quit()
		var total: int = start_moves + extra_moves
		if won:
			var left: int = session.moves_left()
			row.moves = "%d/%d" % [total - left, total]
			_check_win(session, save, n, coins_before_move, streak_before, frag_before, notes)
		else:
			best_left = "%d/%d" % [total - maxi(session.board().moves, 0) if session.attempt != null else 0, total]
			row.moves = best_left
			if session.state == LevelSession.WON:
				pass
	row.result = "WON" if won else "NOT WON"
	if won:
		if moment == "after_win":
			_walk_beat(session, n, "after_win", notes)
		if save.next_level() != n + 1:
			_problem(1, n, "after the win next level is %d, expected %d" % [save.next_level(), n + 1], "SaveService._apply_win")
	else:
		notes.append("not won in %d attempts" % row.attempts)
	row.ms = Time.get_ticks_msec() - t0
	# errors printed during this level
	for i in range(log_start, _catcher.lines.size()):
		_problem(1, n, "engine message: " + _catcher.lines[i], "see the message")
		notes.append("log: " + _catcher.lines[i].left(80))
	if session.attempt != null and coins_before >= 0:
		notes.append("coins %d -> %d" % [coins_before, save.coins()])
	return row


## --stress only: how many first attempts to quit on this level (level 7 drains all 5 lives).
func _quits_for(n: int) -> int:
	if n == 7:
		return 5
	if n == 25:
		return 2
	return 1 if n % 5 == 0 else 0


# ---------------------------------------------------------------- one retry like a player

func _retry(session: LevelSession, save: SaveService, n: int, opts: Dictionary, notes: Array) -> bool:
	if session.state == LevelSession.RETRY and session.retry_choices().has("buy_lives"):
		# out of lives: a player would buy all 5 back for 150 coins, or wait
		notes.append("out of lives")
		var res: Dictionary = session.buy_lives()
		if bool(res.get("ok", false)):
			notes.append("bought lives (150 coins) via session.buy_lives")
		else:
			notes.append("could not buy lives (%s); lives set to 5 with save.debug_set" % str(res.get("reason", "")))
			save.debug_set({"lives": 5})
	return session.retry(opts)


# ---------------------------------------------------------------- story beats

func _walk_beat(session: LevelSession, n: int, moment: String, notes: Array) -> void:
	var due: int = session.story_beat_due(moment)
	if due != n:
		_problem(2, n, "story beat not due at '%s' (story_beat_due gave %d)" % [moment, due], "LevelSession.story_beat_due / MetaRules")
		return
	var player: StoryPlayer = StoryPlayer.new(n, session_save(session))
	if not player.is_loaded():
		_problem(1, n, "story beat file did not load (%s)" % StoryPlayer.path_for(n), "data/story or StoryPlayer._load")
		return
	var panels: int = player.panel_count()
	var taps: int = 0
	while player.is_open() and taps < 200:
		player.tap()
		taps += 1
	notes.append("story %s: %d panels, %s" % [moment, panels, player.delivered_as()])
	if player.is_open():
		_problem(2, n, "story beat never closed after %d taps" % taps, "StoryPlayer.tap")
	if session.story_beat_due(moment) != 0:
		_problem(2, n, "story beat still due after walking it to the end", "SaveService.mark_story_beat_seen")
	if session.play_story_beat(moment) != 0:
		_problem(2, n, "story beat plays twice", "LevelSession.play_story_beat")


## The save the session uses, read back through the private field the tests also use.
func session_save(session: LevelSession) -> SaveService:
	return session.get("_save")


# ---------------------------------------------------------------- checks

func _check_unlocks(save: SaveService, n: int) -> void:
	for b in HERO_LEVELS.values():
		var level_needed: int = MetaRules.booster_unlock_level(b)
		if n >= level_needed and not save.hero_unlocked(b):
			_problem(2, n, "hero booster %s should be unlocked at level %d" % [b, level_needed], "SaveService._unlock_boosters")
		if n < level_needed and save.hero_unlocked(b):
			_problem(2, n, "hero booster %s unlocked too early" % b, "SaveService._unlock_boosters")


func _check_win(session: LevelSession, save: SaveService, n: int, coins_before_move: int, streak_before: int,
		frag_before: int, notes: Array) -> void:
	var tracker: GoalTracker = session.attempt.tracker
	for i in range(tracker.goal_count()):
		if not tracker.is_goal_done(i):
			_problem(1, n, "win event but goal %d is not done" % i, "GoalTracker / MatchResolver win check")
	if session.board().moves < 0:
		_problem(1, n, "moves below 0 at the win", "MatchResolver")
	var expected_coins: int = coins_before_move + session.win_coins
	if save.coins() != expected_coins:
		_problem(2, n, "coins after win %d, expected %d (before last move %d + win coins %d)" % [save.coins(), expected_coins, coins_before_move, session.win_coins], "SaveService._apply_win")
	if save.next_level() != n + 1:
		_problem(1, n, "next level %d after win, expected %d" % [save.next_level(), n + 1], "SaveService._apply_win")
	# streak chest rules: +1 per win; at 6 it resets and a chest waits (not after level 50)
	var want_streak: int = streak_before + 1
	var want_chest: bool = false
	if want_streak >= MetaRules.STREAK_FOR_CHEST:
		want_streak = 0
		want_chest = n < MetaRules.LAST_LEVEL
	if save.streak() != want_streak:
		_problem(2, n, "streak %d after win, expected %d" % [save.streak(), want_streak], "SaveService._apply_win")
	if want_chest and not save.chest_waiting():
		_problem(2, n, "streak chest not waiting after 6 wins in a row", "SaveService._apply_win")
	if want_chest:
		notes.append("streak chest earned")
	# fragments
	var level_has_fragment: bool = (session.attempt.level.get("fragment", null) is Dictionary)
	if FRAGMENT_LEVELS.has(n):
		if not level_has_fragment:
			_problem(2, n, "scripted fragment level but the file has no fragment field", "level file")
		if save.fragments("rat") != frag_before + 1:
			_problem(1, n, "fragment not recorded: rat fragments %d -> %d" % [frag_before, save.fragments("rat")], "SaveService._apply_win")
		else:
			notes.append("fragment recorded (%d/8)" % save.fragments("rat"))
	elif save.fragments("rat") != frag_before:
		_problem(2, n, "fragments changed on a non-fragment level", "SaveService._apply_win")
	if not (save.seen_story_beats() as Array).has(n) and MetaRules.STORY_BEAT_LEVELS.has(n) and MetaRules.story_moment(n) != "after_win":
		_problem(2, n, "story beat not marked seen", "LevelSession / SaveService")
	if save.chest_waiting():
		notes.append("chest waiting")


## Each hero booster once, in its tutorial level, through the session (free use).
func _use_hero(session: LevelSession, save: SaveService, n: int, booster: String, rng: RandomNumberGenerator, notes: Array) -> void:
	if not save.hero_unlocked(booster):
		_problem(2, n, "%s not unlocked in its own level" % booster, "SaveService._unlock_boosters")
		return
	var uses0: int = save.booster_uses(booster)
	if uses0 <= 0:
		_problem(2, n, "%s has no stored use in its tutorial level" % booster, "SaveService.grant_booster (IR-117)")
	var coins0: int = session.coins()
	var moves0: int = session.board().moves
	var ok: bool = false
	var reason: String = ""
	if booster == "feather_fan":
		var r: Dictionary = session.use_feather_fan()
		ok = bool(r.ok)
		reason = String(r.reason)
	else:
		if not session.arm_hero_booster(booster):
			_problem(2, n, "arm_hero_booster(%s) refused" % booster, "LevelSession.arm_hero_booster")
			return
		var cell: Vector2i = _middle_cell(session.board())
		var r: Dictionary = session.use_hero_booster(cell)
		if booster == "peach_toss" and String(r.reason) == "line_choice":
			r = session.pick_line(String(session.line_choices()[0]))
		ok = bool(r.ok)
		reason = String(r.reason)
	if not ok:
		_problem(2, n, "free %s use failed: %s" % [booster, reason], "LevelSession / SaveService.use_hero_booster")
		session.cancel_hero_booster()
		return
	if session.coins() != coins0 and session.state == LevelSession.PLAYING:
		_problem(2, n, "free %s use cost coins (%d -> %d)" % [booster, coins0, session.coins()], "SaveService.use_hero_booster")
	if uses0 > 0 and save.booster_uses(booster) != uses0 - 1:
		_problem(2, n, "stored uses of %s went %d -> %d, expected one less" % [booster, uses0, save.booster_uses(booster)], "SaveService.use_hero_booster")
	notes.append("%s used from store (moves %d -> %d)" % [booster, moves0, session.board().moves])


func _middle_cell(board: BoardModel) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_d: int = 1 << 20
	var mid: Vector2i = Vector2i(board.width / 2, board.height / 2)
	for y in range(board.height):
		for x in range(board.width):
			if board.is_playable(x, y) and board.has_item(x, y):
				var d: int = absi(x - mid.x) + absi(y - mid.y)
				if d < best_d:
					best_d = d
					best = Vector2i(x, y)
	return best


# ---------------------------------------------------------------- the markdown report

func _report(rows: Array[Dictionary]) -> String:
	var s: String = "# Playthrough report, seed %d\n\n" % _seed
	s += "Played with the real LevelSession, SaveService, StoryPlayer and the level bot's move chooser. Throwaway save, fixed clock (no life refill by time). Up to %d attempts per level; a continue offer is accepted once per attempt if affordable.\n\n" % MAX_ATTEMPTS
	var won: int = 0
	var never: Array[String] = []
	for r in rows:
		if r.result == "WON":
			won += 1
		elif r.result == "NOT WON":
			never.append(str(r.level))
	s += "Levels won: %d. Levels never won in %d attempts: %s. Problems: %d.\n\n" % [won, MAX_ATTEMPTS, ", ".join(never) if not never.is_empty() else "none", _problems.size()]
	s += "| Level | Tier | Story beat | Attempts | Result | Moves used/total | ms | Notes |\n|---|---|---|---|---|---|---|---|\n"
	for r in rows:
		s += "| %d | %s | %s | %d | %s | %s | %d | %s |\n" % [r.level, r.tier, r.beat, r.attempts, r.result, r.moves, r.ms, "; ".join(r.notes).replace("|", "/")]
	s += "\n## Problems found (most serious first)\n\n"
	if _problems.is_empty():
		s += "None.\n"
	var sorted: Array[Dictionary] = _problems.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.sev < b.sev or (a.sev == b.sev and a.level < b.level))
	for p in sorted:
		s += "- [sev %d] Level %d: %s. Guess: %s. Repro: `\"$GODOT_BIN\" --headless -s res://tools/playthrough/playthrough.gd -- --seed %d`\n" % [p.sev, p.level, p.what, p.cause, _seed]
	return s
