# The Journal's content (IR-310): the opening story, then every story scene in level order, grouped by chapter. Seen scenes show their name and Replay;
# unseen ones show "???" and "Reach Level N". Names come from data/ui/journal.json (placeholders). A replay changes nothing in the save.
# Check: run tests/screens/test_journal_ir310.gd with -gselect=test_journal_ir310.
class_name JournalModel
extends RefCounted

const FILE: String = "res://data/ui/journal.json"


## One dictionary per row: {"beat", "kind", "chapter", "seen", "title", "level", "button"}.
static func entries(save: SaveService) -> Array:
	var titles: Dictionary = _titles()
	var seen_list: Array = save.seen_story_beats()
	var out: Array = []
	for beat in MetaRules.STORY_BEAT_LEVELS:
		var seen: bool = seen_list.has(beat)
		var title: String = String(titles.get(str(beat), "Scene %d" % beat)) if seen else "???"
		var button: String = "Replay" if seen else "Reach Level %d" % beat
		if beat == 1 and not seen:
			button = ""
		out.append({
			"beat": beat, "kind": "opening" if beat == 1 else "scene", "chapter": 1 if beat <= 25 else 2,
			"seen": seen, "title": title, "level": beat, "button": button,
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.beat) < int(b.beat))
	return out


## A player for the same panels that marks nothing seen and always allows Skip.
static func replay_player(beat: int, save: SaveService) -> StoryPlayer:
	return ReplayStoryPlayer.new(beat, save)


static func _titles() -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if data is Dictionary and (data as Dictionary).get("titles") is Dictionary:
		return (data as Dictionary).get("titles")
	return {}
