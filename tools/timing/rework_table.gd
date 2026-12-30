# Measures the five IR-362 levels the way the board draws them (picture based, tests/helpers/picture_bare.gd) and prints/writes tab-separated rows: build, level, moves, longest bare cell, bare cells >= 0.50 s, longest no-motion gap, gaps >= 0.4 s.
# Usage: godot --headless --path . -s res://tools/timing/rework_table.gd -- build=after out=res://tools/timing/rework_rows_after.txt [levels=17,18,25,30,35] [seeds=1,2,3,4,5,6,7,8] [moves=30]
# Check: one row per level; the same tool is copied to the "before" build so both are measured with the same code. Winning moves are skipped (the finale is not measured).
extends SceneTree

const PB := preload("res://tests/helpers/picture_bare.gd")
const FP := preload("res://tests/helpers/fuzz_plan.gd")


func _initialize() -> void:
	var build: String = "after"
	var out_path: String = "res://tools/timing/rework_rows.txt"
	var levels: Array[int] = [17, 18, 25, 30, 35]
	var seeds: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
	var moves: int = 30
	for a in OS.get_cmdline_user_args():
		if a.begins_with("build="):
			build = a.substr(6)
		elif a.begins_with("out="):
			out_path = a.substr(4)
		elif a.begins_with("levels="):
			levels = []
			for x in a.substr(7).split(","):
				levels.append(int(x))
		elif a.begins_with("seeds="):
			seeds = []
			for x in a.substr(6).split(","):
				seeds.append(int(x))
		elif a.begins_with("moves="):
			moves = int(a.substr(6))
	var rows: PackedStringArray = []
	for level in levels:
		var measured: int = 0
		var longest_bare: float = 0.0
		var bare_n: int = 0
		var longest_gap: float = 0.0
		var gaps: int = 0
		for sd in seeds:
			for m in FP.run(level, sd, moves):
				if bool(m.win):
					continue
				measured += 1
				var pb: Dictionary = PB.of_move(m)
				longest_bare = maxf(longest_bare, float(pb.worst))
				for run in pb.runs:
					if float(run.len) >= 0.4995:
						bare_n += 1
				var gap: float = float(m.m.still2)
				longest_gap = maxf(longest_gap, gap)
				if gap >= 0.3995:
					gaps += 1
		rows.append("%s\t%d\t%d\t%.2f\t%d\t%.2f\t%d" % [build, level, measured, longest_bare, bare_n, longest_gap, gaps])
		print(rows[rows.size() - 1])
	var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string("\n".join(rows) + "\n")
	f.close()
	quit()
