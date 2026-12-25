# Decides the "done / total" number and the DONE mark the goal list shows for one goal (IR-56).
# Pure and static: no scene. Check: run the GUT tests in res://tests/presentation/test_goal_hud_ir56.gd.
class_name GoalHud
extends RefCounted


## The number shown for one goal. DONE is held back (total - 1) while the queue plays, until the goal_done step.
static func shown_progress(done: int, total: int, goal_done_in_model: bool, playing: bool, was_done: bool, done_now: bool) -> int:
	if done_now:
		return total
	if playing and goal_done_in_model and not was_done:
		return maxi(total - 1, 0)
	return done


## True when the DONE mark is shown.
static func is_done_shown(done: int, total: int, goal_done_in_model: bool, playing: bool, was_done: bool, done_now: bool) -> bool:
	return shown_progress(done, total, goal_done_in_model, playing, was_done, done_now) >= total


## The goal's new "was done" flag: unchanged while playing, otherwise what the model says.
static func next_was_done(was_done: bool, goal_done_in_model: bool, playing: bool) -> bool:
	if playing:
		return was_done
	return goal_done_in_model


## IR-122: the goal's number as words. Pangolins (OB07) and carts (OB05, IR-214) are "freed", hatchlings (OB11) are "saved"; any other goal is "done / total".
static func progress_text(obstacle: String, done: int, total: int) -> String:
	match obstacle:
		"OB07", "OB05":   # pangolins and harvest cart pieces are both "freed" (IR-214)
			return "%d / %d freed" % [done, total]
		"OB11":
			return "%d / %d saved" % [done, total]
	return "%d / %d" % [done, total]
