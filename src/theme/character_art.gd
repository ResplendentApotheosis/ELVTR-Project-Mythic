# Character and place pictures that are not board pieces: zodiac guardians, hero poses, the Proboscis Monkey guide,
# level backgrounds, the story pangolin and the villains. Same pattern as ObstacleTheme: a key -> image table with
# load-once lookups, and background_key(level, restored) to pick a level's background.
# Check: run the GUT suite; tests/greybox/test_character_art_keys.gd checks every key loads at the right size.
class_name CharacterArt
extends RefCounted

## Key -> "res://..." image path (handoffs/crew-task-board-art-keys.md sections 10-16).
##   "GUARDIAN_<animal>_<state>": state statue / cracked / restored (512 x 512, feet on one baseline).
##   "HERO_<hero>_<pose>": hero kancil / binturong / red_panda / peafowl; pose idle / ready / cheer / worried /
##   try_again / surprised / booster (512 x 512, feet on one baseline).
##   "MENTOR_MONKEY_<pose>": the Jade Temple guide (not the zodiac Monkey guardian).
##   "BG_<range>_<state>": level backgrounds, 1080 x 1920; range 01_10 ... 41_50, state restored / decayed.
##   Single pictures: STORY_SLEEPING_PANGOLIN, VILLAIN_CREEP_WRAITH, VILLAIN_STONE_GOLEM, PANGOLIN_BALL, PANGOLIN_freed.
const TEXTURES: Dictionary = {
	# zodiac guardians
	"GUARDIAN_rat_statue": "res://assets/guardians/guardian_rat_statue.png",
	"GUARDIAN_rat_cracked": "res://assets/guardians/guardian_rat_cracked.png",
	"GUARDIAN_rat_restored": "res://assets/guardians/guardian_rat_restored.png",
	"GUARDIAN_ox_statue": "res://assets/guardians/guardian_ox_statue.png",
	"GUARDIAN_ox_cracked": "res://assets/guardians/guardian_ox_cracked.png",
	"GUARDIAN_ox_restored": "res://assets/guardians/guardian_ox_restored.png",
	"GUARDIAN_tiger_statue": "res://assets/guardians/guardian_tiger_statue.png",
	"GUARDIAN_tiger_cracked": "res://assets/guardians/guardian_tiger_cracked.png",
	"GUARDIAN_tiger_restored": "res://assets/guardians/guardian_tiger_restored.png",
	"GUARDIAN_rabbit_statue": "res://assets/guardians/guardian_rabbit_statue.png",
	"GUARDIAN_rabbit_cracked": "res://assets/guardians/guardian_rabbit_cracked.png",
	"GUARDIAN_rabbit_restored": "res://assets/guardians/guardian_rabbit_restored.png",
	"GUARDIAN_dragon_statue": "res://assets/guardians/guardian_dragon_statue.png",
	"GUARDIAN_dragon_cracked": "res://assets/guardians/guardian_dragon_cracked.png",
	"GUARDIAN_dragon_restored": "res://assets/guardians/guardian_dragon_restored.png",
	"GUARDIAN_snake_statue": "res://assets/guardians/guardian_snake_statue.png",
	"GUARDIAN_snake_cracked": "res://assets/guardians/guardian_snake_cracked.png",
	"GUARDIAN_snake_restored": "res://assets/guardians/guardian_snake_restored.png",
	"GUARDIAN_horse_statue": "res://assets/guardians/guardian_horse_statue.png",
	"GUARDIAN_horse_cracked": "res://assets/guardians/guardian_horse_cracked.png",
	"GUARDIAN_horse_restored": "res://assets/guardians/guardian_horse_restored.png",
	"GUARDIAN_goat_statue": "res://assets/guardians/guardian_goat_statue.png",
	"GUARDIAN_goat_cracked": "res://assets/guardians/guardian_goat_cracked.png",
	"GUARDIAN_goat_restored": "res://assets/guardians/guardian_goat_restored.png",
	"GUARDIAN_monkey_statue": "res://assets/guardians/guardian_monkey_statue.png",
	"GUARDIAN_monkey_cracked": "res://assets/guardians/guardian_monkey_cracked.png",
	"GUARDIAN_monkey_restored": "res://assets/guardians/guardian_monkey_restored.png",
	"GUARDIAN_rooster_statue": "res://assets/guardians/guardian_rooster_statue.png",
	"GUARDIAN_rooster_cracked": "res://assets/guardians/guardian_rooster_cracked.png",
	"GUARDIAN_rooster_restored": "res://assets/guardians/guardian_rooster_restored.png",
	"GUARDIAN_dog_statue": "res://assets/guardians/guardian_dog_statue.png",
	"GUARDIAN_dog_cracked": "res://assets/guardians/guardian_dog_cracked.png",
	"GUARDIAN_dog_restored": "res://assets/guardians/guardian_dog_restored.png",
	"GUARDIAN_pig_statue": "res://assets/guardians/guardian_pig_statue.png",
	"GUARDIAN_pig_cracked": "res://assets/guardians/guardian_pig_cracked.png",
	"GUARDIAN_pig_restored": "res://assets/guardians/guardian_pig_restored.png",
	# heroes
	"HERO_kancil_idle": "res://assets/heroes/kancil_idle.png",
	"HERO_kancil_ready": "res://assets/heroes/kancil_ready.png",
	"HERO_kancil_ready1": "res://assets/heroes/kancil_ready1.png",   # IR-304: story pose, Kancil facing the Wraith
	"HERO_kancil_cheer": "res://assets/heroes/kancil_cheer.png",
	"HERO_kancil_worried": "res://assets/heroes/kancil_worried.png",
	"HERO_kancil_concern": "res://assets/heroes/kancil_concern.png",
	"HERO_kancil_solemn": "res://assets/heroes/kancil_solemn.png",
	"HERO_kancil_try_again": "res://assets/heroes/kancil_try_again.png",
	"HERO_kancil_surprised": "res://assets/heroes/kancil_surprised.png",
	"HERO_kancil_booster": "res://assets/heroes/kancil_booster.png",
	"HERO_binturong_idle": "res://assets/heroes/binturong_idle.png",
	"HERO_binturong_ready": "res://assets/heroes/binturong_ready.png",
	"HERO_binturong_cheer": "res://assets/heroes/binturong_cheer.png",
	"HERO_binturong_worried": "res://assets/heroes/binturong_worried.png",
	"HERO_binturong_concern": "res://assets/heroes/binturong_concern.png",
	"HERO_binturong_solemn": "res://assets/heroes/binturong_solemn.png",
	"HERO_binturong_try_again": "res://assets/heroes/binturong_try_again.png",
	"HERO_binturong_surprised": "res://assets/heroes/binturong_surprised.png",
	"HERO_binturong_booster": "res://assets/heroes/binturong_booster.png",
	"HERO_binturong_gourd": "res://assets/heroes/binturong_gourd.png",   # holding the water gourd (levels 4, 30)
	"HERO_red_panda_idle": "res://assets/heroes/red_panda_idle.png",
	"HERO_red_panda_ready": "res://assets/heroes/red_panda_ready.png",
	"HERO_red_panda_cheer": "res://assets/heroes/red_panda_cheer.png",
	"HERO_red_panda_worried": "res://assets/heroes/red_panda_worried.png",
	"HERO_red_panda_concern": "res://assets/heroes/red_panda_concern.png",
	"HERO_red_panda_solemn": "res://assets/heroes/red_panda_solemn.png",
	"HERO_red_panda_try_again": "res://assets/heroes/red_panda_try_again.png",
	"HERO_red_panda_surprised": "res://assets/heroes/red_panda_surprised.png",
	"HERO_red_panda_booster": "res://assets/heroes/red_panda_booster.png",
	"HERO_peafowl_idle": "res://assets/heroes/peafowl_idle.png",
	"HERO_peafowl_ready": "res://assets/heroes/peafowl_ready.png",
	"HERO_peafowl_fan": "res://assets/heroes/peafowl_fan.png",   # IR-304: story pose, front-facing, fan open
	"HERO_peafowl_cheer": "res://assets/heroes/peafowl_cheer.png",
	"HERO_peafowl_worried": "res://assets/heroes/peafowl_worried.png",
	"HERO_peafowl_concern": "res://assets/heroes/peafowl_concern.png",
	"HERO_peafowl_solemn": "res://assets/heroes/peafowl_solemn.png",
	"HERO_peafowl_try_again": "res://assets/heroes/peafowl_try_again.png",
	"HERO_peafowl_surprised": "res://assets/heroes/peafowl_surprised.png",
	"HERO_peafowl_booster": "res://assets/heroes/peafowl_booster.png",
	# the Proboscis Monkey guide
	"MENTOR_MONKEY_idle": "res://assets/npcs/mentor_monkey_idle.png",
	"MENTOR_MONKEY_lecturing": "res://assets/npcs/mentor_monkey_lecturing.png",
	"MENTOR_MONKEY_reveal": "res://assets/npcs/mentor_monkey_reveal.png",
	"MENTOR_MONKEY_pointing": "res://assets/npcs/mentor_monkey_pointing.png",
	"MENTOR_MONKEY_surprised": "res://assets/npcs/mentor_monkey_surprised.png",
	"MENTOR_MONKEY_approving": "res://assets/npcs/mentor_monkey_approving.png",
	# level backgrounds
	"BG_01_10_restored": "res://assets/backgrounds/bg_01_10_restored.jpg",
	"BG_01_10_decayed": "res://assets/backgrounds/bg_01_10_decayed.jpg",
	"BG_11_20_restored": "res://assets/backgrounds/bg_11_20_restored.jpg",
	"BG_11_20_decayed": "res://assets/backgrounds/bg_11_20_decayed.jpg",
	"BG_21_30_restored": "res://assets/backgrounds/bg_21_30_restored.jpg",
	"BG_21_30_decayed": "res://assets/backgrounds/bg_21_30_decayed.jpg",
	"BG_31_40_restored": "res://assets/backgrounds/bg_31_40_restored.jpg",
	"BG_31_40_decayed": "res://assets/backgrounds/bg_31_40_decayed.jpg",
	"BG_41_50_restored": "res://assets/backgrounds/bg_41_50_restored.jpg",
	"BG_41_50_decayed": "res://assets/backgrounds/bg_41_50_decayed.jpg",
	# story, villains and the pangolin's later looks
	"STORY_SLEEPING_PANGOLIN": "res://assets/story/sleeping_pangolin.png",
	"VILLAIN_CREEP_WRAITH": "res://assets/villains/creep_wraith.png",
	"VILLAIN_STONE_GOLEM": "res://assets/villains/stone_golem.png",
	"PANGOLIN_BALL": "res://assets/board/pangolin_ball.png",
	"PANGOLIN_freed": "res://assets/board/pangolin_freed.png",
}

## The ten-level background ranges (a proposal in the handoff; it may move). Each range covers 10 levels.
const BACKGROUND_RANGES: Array[String] = ["01_10", "11_20", "21_30", "31_40", "41_50"]

static var _loaded: Dictionary = {}   # path -> Texture2D, so each image file is loaded once


## True when `key` has an image that loads.
static func has_art(key: String) -> bool:
	return texture(key) != null


## The image for `key`, loaded once; null when the key is unknown or its file is missing.
static func texture(key: String) -> Texture2D:
	if key == "" or not TEXTURES.has(key):
		return null
	var path: String = String(TEXTURES[key])
	if _loaded.has(path):
		return _loaded[path] as Texture2D
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex != null:
		_loaded[path] = tex
	return tex


## The picture drawn faintly over the beige level screen (owner decision 20 Dec 2026, second round): the
## world's RESTORED background, on every level. "" outside levels 1-50.
static func level_background_key(level: int) -> String:
	return background_key(level, true)


## The background key for a level:"BG_01_10_restored" for level 1-10 restored, ... "BG_41_50_decayed".
## "" outside levels 1-50 (no background yet).
static func background_key(level: int, restored: bool) -> String:
	if level < 1 or level > BACKGROUND_RANGES.size() * 10:
		return ""
	var range_name: String = BACKGROUND_RANGES[floori((level - 1) / 10.0)]
	return "BG_%s_%s" % [range_name, "restored" if restored else "decayed"]
