# API contract B (28 Dec 2026): what godot-engineer must provide for the final-visuals test items 5 to 8

Written by test-engineer from `spec/interaction_rules.md` IR-298 to IR-317 and `spec/open_questions.md` OQ-369 to OQ-374 (the DEFAULTS in use).
The tests are written first and fail until these exist. Do not edit `tests/`. Names are exact; a different name needs a message to test-engineer.
All new tests use throwaway saves under `user://zf_*`; none touches `user://greybox_save.json`.

Run only one file: `"$GODOT_BIN" --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gselect=<file name without .gd> -gexit`

## A. Item 5: tutorials

### A1. IR-298 (no swap arrow) - `tests/greybox/test_tutorial_no_swap_arrow_ir298.gd`
- `GreyboxScene.pointer_info()` of a swap pointer (levels 1 to 6, 8, 12): `arrow_key` is `""`, `arrow_rect` has zero area, `hand_key` is `"UI_HAND"`, `cells` has the 2 swap cells.
- `GreyboxScene.tutorial_layer_texture_keys()` holds only `UI_HAND` for those pointers (no `UI_ARROW_*`). The `prompt_arrow` sprite is not visible for a swap pointer.
- Unchanged: the swap loop of the real pieces (`swap_demo_running()` true), the Peach Toss line arrows (level 29 `pick_line`), a one-cell hand.
- `UiArt.arrow_key_for_cells` may be deleted (its tests are marked pending).

### A2. IR-299 (new-item tutorials point at a helping swap) - `tests/tutorial/test_new_item_pointer_ir299.gd`
- `LevelSession.tutorial_prompt_due()` / `tutorial_prompt_showing()` for `4.start`, `10.start`, `17.start`, `26.start`, `34.start` returns `target = {"kind": "swap", "cells": [a, b], "button": ""}` where `[a, b]` is exactly `HintFinder.find(board, attempt.level).cells` (order does not matter). It must never be a cell of moss (OB03 overlay), lantern (OB08), OB07 (levels 17 and 26) or the hatchling (level 34).
- `HintFinder.find` must score a swap as helping when: the first resolve (events before the first `fall`) holds a `hit` or `obstacle_cleared` on an unfinished goal's obstacle id (as now); AND for level 34 (goal OB11, the hatchling is a drop item) a swap helps when, after the whole swap resolves on a copy, a drop item is lower than before or was collected. (The test re-checks this independently.)
- The scene pointer (`pointer_info().cells`) and the idle wiggle (`GreyboxBoardView.wiggle_cells()` after 5 s idle) use the same two cells.
- The owner's example cells are examples only (OQ-369 (a), (b) default A). Level 4's example is not a legal swap.

### A3. IR-300 (booster banners) - `tests/greybox/test_booster_banner_ir300.gd`
- NEW `PromptBubble.text_px() -> float`: the font height of the words as drawn, in view pixels (font size times bubble scale).
- Needed: `text_px() / view_width >= 18 / 390`; `box_rect().size.x / view_width >= 0.80`; `box_rect()` and `ribbon_rect()` do not intersect `board_rect`; `hero_rect()` overlaps the board by at most ONE cell width (`HERO_CAP_ONE_COLUMN` must become true or be removed); `text_fits()` true. For levels 11, 23, 29, 36 at 390x844, 540x960 and 820x1180 and for every moment of level 29 including `pick_line`.
- Level 29 `pick_line`: `GreyboxPopups.line_popup` and every `line_buttons[...]` rectangle is not covered by the hero, box or ribbon.
- WARNING (see report): IR-251 (hero height 0.60 to 0.70 of the board height) and IR-300/IR-252 (overlap at most one column) may not both be satisfiable with the shipped hero pictures. If so the rules-keeper must decide which wins; the IR-300 test is written for the new rule.

### A4. IR-301 (level 26 two steps) - `tests/tutorial/test_level26_two_steps_ir301.gd`
- `data/tutorial/prompts.json` level `"26"` holds exactly `start` and `after_first_collect` (speaker Monkey, texts exactly as in IR-301). `TutorialPrompts.MOMENTS["26"] = ["start", "after_first_collect"]`.
- `LevelSession._moment_ready("after_first_collect")` is true when the level's fragment goal (`goal_rows()` entry with `fragment: true`) is done; the id shows once and is marked seen; a new attempt shows neither step.
- Old tests updated: `test_prompts_round10_ir195.gd`, `test_prompts_file_ir123.gd`, `tests/helpers/tutorial_api.gd` (MOMENTS).

## B. Items 6 and 7: story

### B1. IR-234, 236 to 239, 302 - `tests/story/test_story_flow_order_ir234.gd`, `test_story_slot_ir302.gd`, `test_story_flow_quit_ir238_239.gd`
- NEW `MetaRules.STORY_AFTER_WIN_OF: Dictionary = {7: 6, 15: 14, 16: 16, 17: 16, 20: 19, 25: 25, 30: 29, 35: 34, 40: 39, 45: 44, 50: 50}` (beat -> level whose win plays it) and `static func story_beats_after_win(level: int) -> Array[int]` (ascending: level 16 gives `[16, 17]`, level 6 gives `[7]`, a level with none gives `[]`).
- `MetaRules.story_moment(level)`: `"launch"` for 1, `"after_win"` for every other beat level, `""` otherwise. `STORY_BEFORE_BOARD` and `STORY_AFTER_PLAY` may be removed or emptied. `STORY_BEAT_LEVELS` stays the twelve.
- `StoryFlow.win()` opens the first due beat of `story_beats_after_win(level)`; closing it opens the next one (level 16: `scene_started:16`, `scene_closed:16`, `scene_started:17`, `scene_closed:17`); `next_level_enabled()` is false while any scene is open; `press_play()` never opens a scene after Play except the unseen-earlier-beat catch-up below; `_show_board` no longer starts an after-play scene; no before-board scene.
- Catch-up (OQ-367 (c) default A, provisional): at `press_play()` for level L, an unseen beat whose after-win level is below L plays first (from page 1, no Skip if key, lowest beat first), before the booster choice and the board. (Generalises the existing level 25 rule.)
- `LevelSession.story_beat_due("before_board")` and `("after_play")` always return 0; `("after_win")` follows the win of the level with the lowest unseen beat of `story_beats_after_win(level)`.
- A key beat is still marked seen only when it ends; a non-key beat when it starts (IR-237, unchanged).

### B2. IR-303, 304, 305, 260, 261
- Data: the seven edits of IR-303 in `data/story/beat_007.json`, `beat_015.json`, `beat_025.json`, `beat_030.json`, `beat_050.json`. Row 7 removes the `mirror` key (absent, not `false`). Nothing else changes (a fixture `tests/story/fixtures/beat_sprites_before_28dec.json` guards that).
- `CharacterArt.TEXTURES["HERO_kancil_ready1"] = "res://assets/heroes/kancil_ready1.png"` and `["HERO_peafowl_fan"] = "res://assets/heroes/peafowl_fan.png"` (512 x 512, alpha).
- `HeroFacing` (src/presentation/hero_facing.gd), static, new:
  - `pose_facing(key: String) -> String`: `"RIGHT"`, `"LEFT"`, `"FRONT"` by the IR-305 table; `""` for keys that are not characters (GUARDIAN_, VILLAIN_, PANGOLIN_, FRAGMENT, STORY_). Every `HERO_*` key used in the story files and `MENTOR_MONKEY_*` must have a row. Unlisted poses of the same hero (`booster`, `try_again`) follow the hero's row: Peafowl RIGHT; Kancil and Monkey RIGHT; Binturong `booster` and `try_again` and Red Panda `booster` and `try_again`: engineer's reading, add rows (the test only checks the keys the story files use).
  - `shown_facing(key: String, mirrored: bool) -> String`: native reversed when mirrored (FRONT stays FRONT).
  - `panel_faces_inward(sprites: Array) -> bool`: true when no character in a two-sprite panel shows a facing away from its partner: left slot (smaller x) must show RIGHT or FRONT, right slot LEFT or FRONT. A non-character partner (statue) is a target. The override flag `auto_face` no longer exempts a sprite; the sprite's WRITTEN `mirror` is what is checked and what the story view draws.
  - `HeroFacing.NATIVE["red_panda"] = RIGHT`. `sprite_mirror(entry, needed)` and `story_mirrors(sprites)` return the written `mirror` (no auto-mirror by position; their old by-position tests are marked pending).
  - Tutorial facing (IR-260) is by the per-hero `NATIVE` table with red_panda RIGHT: a Red Panda on the left of the board is not mirrored, on the right it is.
- The story view and `StoryScene` must draw each sprite with its written `mirror`.

## C. Item 8: screens

Scene class `GreyboxScene` (scenes/greybox/greybox.gd), `home_view` (GreyboxHomeView), all found by node name with `find_child(name, true, false)`:

- NEW `show_screen(name: String)`: names `"journal"`, `"guardians"`, `"how_to_play"`, `"settings"`, `"credits"`, `"ai_use"`. NEW `current_screen() -> String`: `"home"` (landing visible), a screen name above, or `"level"` while a level is on screen. Each screen root is named `JournalView`, `GuardiansView`, `HowToPlayView`, `SettingsView`, `CreditsView`, `AiUseView` and holds a `BackButton`; Back from `credits` and `ai_use` returns to `settings`, from the other four to `home`. The landing page and its state are unchanged afterwards (no save write).
- `GreyboxScene.save_path` stays the throwaway-save seam; `show_home()` shows the landing page.

### C1. Landing page (IR-306) - `tests/screens/test_landing_ir306.gd`
- NEW `LandingModel` (src/game/landing_model.gd), static: `pill_text(save) -> String` (`"4 / 5 13:03"` while lives < 5 and no unlimited lives; `"5 / 5"` otherwise; mm:ss from `save.seconds_to_next_life()`); `play_text(save) -> String` (`"Play Level N"`, or `"All levels won"` when `next_level() > 50`); `play_enabled(save) -> bool`; `chapter_text(save) -> String` (`"Chapter 1"` for levels 1 to 25, `"Chapter 2"` for 26 to 50); `bottom_buttons() -> Array` = `["Journal", "Guardians", "How to play", "Settings"]`.
- Nodes in `home_view`: `PlayButton` (text = `play_text`), `LivesLabel` (text = `pill_text`; the separate `CountdownLabel` is gone or hidden), `CoinsLabel` (contains the coin count), `TitleLabel` (text `"Zodiac\nForest"`: two lines), `ChapterLabel`, `BottomRow` (HBoxContainer with exactly four Buttons: `JournalButton`, `GuardiansButton`, `HowToPlayButton`, `SettingsButton`, in that order).
- Removed from the landing page: any text matching `/ 50` or `levels won`; nodes named like `*Area*`, `*Music*`, `*Sound*`, `*Vibration*`, `*Reset*`, `LevelsLabel`, `FragmentsLabel`, `GuardiansLabel`; any CheckButton/CheckBox/HSlider. Every visible control inside the viewport at 390x844, 360x800, 820x1180.

### C2. Settings, audio, New game (IR-307, 308, 309) - `tests/screens/test_settings_audio_ir307_308.gd`, `test_new_game_ir309.gd`
- NEW `AudioSwitches` (src/game/audio_switches.gd), static: `apply(save)` creates the buses `Music` and `SFX` if missing (default volume) and mutes each from the save's settings; `set_switch(save, which: String, on: bool)` with `which` in `"music"`, `"sfx"`, `"vibration"` saves the setting (`save.set_setting`) and applies it; `haptic(save, ms: int = 40) -> bool` returns false and does nothing when vibration is off, else calls `Input.vibrate_handheld(ms)` and returns true.
- `SaveFile.DEFAULT_SETTINGS` gains `"music": true, "sfx": true, "vibration": true`. `greybox._ready` calls `AudioSwitches.apply(save)` before anything can play. The old pause `Sound`/`Music` buttons and `AUDIO_SWITCHES_VISIBLE` are removed from src/ and scenes/ (no file may contain that name).
- `project.godot` gets `config/version` (for example `"0.1.0"`); the Settings footer shows it.
- `SettingsView` nodes: `MusicSwitch`, `SfxSwitch`, `VibrationSwitch` (BaseButton, `toggle_mode`, `button_pressed` = on; toggling saves and applies), `ReplayOpeningButton` (text `"Replay the opening story"`; plays the level 1 comic via the normal story path, marks nothing, returns to Settings), `CreditsButton` (`"Credits"`), `AiUseButton` (`"How the art and story were made (AI use)"`), `NewGameButton` (`"New game (erases progress)"`), `VersionLabel`, and a `NewGameDialog` (hidden until the button is pressed) with `DialogText` (Label, exactly `Start again from Level 1? Your levels, fragments and guardians will be lost.`), `KeepButton` (`"Keep playing"`) and `EraseButton` (`"Erase and restart"`). `CreditsView` and `AiUseView` (with an `AiUseText` Label showing the `text` of `data/ui/ai_use.json`, a one-line placeholder until the owner writes it).
- "Erase and restart": new-player save (level 1, lives 5, coins 500, no fragments, restored, seen beats or tutorial marks; the three audio settings kept) then the level 1 comic opens (`_story` set).
- `HomeScreen.request_reset(save, confirmed: bool, is_debug: bool = true) -> Dictionary` works in EVERY build (the third argument no longer matters), unconfirmed changes nothing, confirmed keeps the three audio settings. `HomeScreen.reset_button_visible` is retired.

### C3. Journal (IR-310) - `tests/screens/test_journal_ir310.gd`
- NEW `JournalModel` (src/game/journal_model.gd), static: `entries(save) -> Array` of dictionaries `{"beat": int, "kind": "opening"|"scene", "chapter": int (1 for beats up to 25, else 2), "seen": bool, "title": String ("???" when unseen; a non-empty name when seen), "level": int (the beat number), "button": String ("Replay" when seen, "Reach Level N" when unseen; the opening has "" until seen)}`. Order: the opening (beat 1) first, then `MetaRules.STORY_BEAT_LEVELS` except 1 in ascending order (so no level 4 row, OQ-372 (b)). The names come from one data file of the engineer's choice.
- `JournalModel.replay_player(beat: int, save) -> StoryPlayer`: plays the same panels in order, marks nothing seen, changes no save field; `skip_available()` is true.
- `JournalView` rows named `JournalRow_<beat>` holding the texts above, and a Replay `Button` on seen rows.

### C4. Guardians (IR-311) - `tests/screens/test_guardians_ir311.gd`
- NEW `GuardiansModel` (src/game/guardians_model.gd), static: `card(save) -> {"count_line": "3 of 8 soul fragments", "more_line": "5 more to wake the Rat" (at 8: "The Rat is awake"), "pips": Array of 8 bool (first F true), "awake": bool}`; `locked_names() -> Array` of the 11 other guardians' names (non-empty, distinct, no "Rat").
- `GuardiansView`: `CountLabel`, `MoreLabel`, `PipRow` (8 children, each with meta `filled` bool), `ChipRow` (11 children, none a BaseButton).

### C5. How to play (IR-312) - `tests/screens/test_how_to_play_ir312.gd`
- NEW data file `data/ui/how_to_play.json` with arrays `specials` (`name`, `shape`, `text`, `picture`), `combos` (`name`, `text`; 9 entries, one per row of the GDD combo table), `boosters` (`name`, `level`, `text`). NEW `HowToPlayModel` (src/game/how_to_play_model.gd), static: `tabs()` = `["Specials", "Combos", "Boosters"]`, `specials()` (4: Bamboo Rocket, Firecracker, Paper Crane, Jade Orb), `combos()`, `boosters()` (Hoof Tap 11, Tail Slam 23, Peach Toss 29, Feather Fan 36). No `.gd` file holds any text of the file as a literal.
- `HowToPlayView`: tab buttons `SpecialsTab`, `CombosTab`, `BoostersTab`; pages `SpecialsPage`, `CombosPage`, `BoostersPage` (the opened one visible).

### C6. Pause menu (IR-313) - `tests/screens/test_pause_ir313.gd`
- Pause page of `GreyboxPopups` (page `"pause"`): nodes `ResumeButton` ("Resume"), `RestartButton` ("Restart level"), `QuitButton` ("Quit level"), `LifeLine` (Label "Quitting or restarting uses up a life."; hidden on levels 25 and 50 and while unlimited lives run). No sound, music or vibration control, no CheckButton. `GreyboxScene._on_restart()` wired to RestartButton.
- NEW `LevelSession.restart(options: Dictionary = {}) -> bool`: `quit()` (one life lost, logged as a quit) then `retry(options)` with a new seed; false at 0 lives after the loss (state stays RETRY).

### C7. Result popups (IR-314, 315, 316) - `tests/screens/test_result_popups_ir314_316.gd`
- NEW `ResultTexts` (src/game/result_texts.gd), static, pure; all numbers from `GoalTracker.win_coins`, `GoalTracker.FIRST_OFFER_PRICE`, `LATER_OFFER_PRICE`, `MAX_OFFERS`, `MetaRules.STREAK_FOR_CHEST`, `MetaRules.BUY_LIVES_PRICE`:
  - `win(finale_rockets: int, streak_before: int) -> {"level_line": "Level won +20", "bonus_line": String (contains "bonus rockets +5 each" and the rocket count; "" when 0 rockets), "rockets", "coins_earned" (20 + 5 per rocket), "streak_filled" (streak_before + 1), "streak_total": 6, "chest": bool, "button": "Next level", "hero_key": "HERO_..." (a loadable key), "quip": String}`; `quip_pool(kind: String) -> Array` (kind "win", "fail") holds the quip.
  - `offer(index: int, coins: int) -> {"buy_text": "+5 moves for 300 coins", "count_line": "Offer 1 of 5", "decline_text": "No thanks", "buy_enabled": bool, "short_line": "" or "You have less than 300 coins", "price": int}`; index 6 gives `{}`.
  - `fail(save) -> {"lives_line": "4 / 5", "try_again_text": "Try again", "home_text": "Back to home", "no_lives": bool, "title_line": "No lives left" (at 0), "countdown_text": "20:00" (mm:ss to the next life), "refill_price": 150, "refill_text": contains "150", "hero_key": "HERO_..." (try-again pose), "quip": String}`.
- `scenes/greybox/greybox_popups.gd` holds no price literal (no string literal with 150, 300 or 500): the popups read `ResultTexts`.
- Pixel look of the three popups is not tested (pending, see report).

## D. Existing tests edited by test-engineer (so the suite matches the new rules)

Updated for the new rules: `tests/greybox/test_tutorial_stages_ir250_253_254.gd` (level 1 swap pointer has no arrow; two arrow-mapping tests pending), `tests/tutorial/test_prompts_round10_ir195.gd`, `tests/tutorial/test_prompts_file_ir123.gd`, `tests/helpers/tutorial_api.gd` (level 26 has two steps), `tests/presentation/test_hero_facing_ir260_261.gd` (Red Panda RIGHT; five by-position story tests pending), `tests/story/test_story_flow_order_ir234.gd` (rewritten), `tests/story/test_story_flow_quit_ir238_239.gd` (cases 1 and 3 rewritten).

Marked `pending(...)` with a reason (the rule they tested changed on 28 Dec 2026): the by-moment story tests in `tests/greybox/test_level_session_story_*_ir87.gd`, `tests/story/test_story_beats_20dec.gd`, `test_story_beats_level_order_v2.gd`, `tests/game/test_home_screen_ir107.gd` (levels 15 and 20 before-board and after-play flows), `tests/greybox/test_home_view_ir107.gd` (progress labels, countdown label, story flows), `tests/greybox/test_new_game_reset_scene_ir138.gd`, `tests/game/test_new_game_reset_ir138.gd` (debug-only button, release refusal), `tests/greybox/test_first_launch_after_reset_ir138.gd` (home reset row), `tests/greybox/test_pause_audio_switches_ir283.gd` (all five tests).

### E. IR-300 versus IR-251 / IR-161 (28 Dec 2026, OQ-327 owner decision pending)

`tests/greybox/test_booster_banner_ir300.gd`: the "hero covers at most one board column" assert is `pending("OQ-327 owner decision pending ...")` at every size (IR-251 sets the hero to 0.65 of the board height, so it must cover more than one column). The "text at least 18/390 of the width" assert is pending at 540 x 960 and 820 x 1180 (IR-161 keeps the banner in the ~127 px band above the booster row, too small for 18 px text at 80% width); it stays live at 390 x 844. All other IR-300 asserts (banner 80% width, no board cell covered, text whole) stay live. Re-enable when the owner decides OQ-327 (mockup).

### C6b. Restart opens the booster choice from level 16 (IR-313 tests 5 to 8, IR-95, OQ-371 a2, OQ-378 default A) - `tests/screens/test_restart_choice_ir313.gd`
- `GreyboxScene._on_restart()`: below level 16 as before (quit, then a new attempt at once, new seed, `_choosing` false). From level 16 on (`PreLevelChoice.is_offered`, finales 25 and 50 included): `session.quit()` (life lost except on finales and unlimited lives, logged as a quit), then NO attempt starts: `session.state` stays RETRY, `_choosing` = true, `_choosing_retry` = true, `_current_page() == "pre"`, `_pre_selected == []`, every `popups.pre_tiles[item].button` unpressed, nothing paid. `_refresh()` must not send the player home while this choice is open (today it does for RETRY after a quit). The choice has no Back / Cancel / Home button (OQ-378 A); the new attempt starts only on `_on_pre_start()`, through `session.retry({"pre_boosters": picks})` (picks may be empty, charge only the picks, no refund of the old attempt).
- At 0 lives after the loss (not a finale, no unlimited lives): no choice opens, no attempt, the player lands on the home page (`home_view.visible`).
- `LevelSession.restart()` stays (quit + retry at once); the scene uses it only below 16. No new session API needed.

### F. Screen texts, 29 Dec 2026 (handoffs/screen-texts-2026-12-29.md; supersedes the text details in C2, C5 and C7 above)
Tests: `tests/screens/test_how_to_play_ir312.gd`, `test_result_popups_ir314_316.gd`, `test_settings_audio_ir307_308.gd` (IR307_6 to _8), `tests/greybox/test_offer_whole_ir282.gd` (needle "Out of moves" without "!"). Pinned word for word; the tests hold the strings, `src/` and `scenes/` must not.

**F1. How to play** (`data/ui/how_to_play.json`, read by `HowToPlayModel`)
- File keys: `specials_intro`, `specials_footer`, `combos_intro`, `boosters_pre_level`, `boosters_footer` (strings); `specials` (4: `name`, `make` = "how to make it" column, `text` = "what it does" column, `picture`); `combos` (EXACTLY 8: `name` = the Swap column, `text` = the Result column); `boosters` (4: `name`, `hero`, `level` int, `text`). Order as in the handoff tables. The old `shape` key is gone (use `make`). The old 9-row combos list is replaced by 8.
- `HowToPlayModel` static: `specials_intro()`, `specials_footer()`, `combos_intro()`, `boosters_pre_level()`, `boosters_footer()` -> String. `tabs()`, `specials()`, `combos()`, `boosters()` as before.
- `HowToPlayView` Labels: `SpecialsIntro`, `SpecialsFooter`, `CombosIntro`, `BoostersPreLevel`, `BoostersFooter`.
- Characters: "×" is U+00D7 (3×3, 5×5, 2×2). The pre-level paragraph says "150 coins" and must equal `MetaRules.PRE_BOOSTER_PRICE` (the heading "from level 16" = `MetaRules.PRE_BOOSTER_LEVEL`); the tests check the constants.

**F2. Result pop-ups** (`ResultTexts`; Kancil on all four; texts may come from a data file, never from the popups script)
- `win(rockets, streak_before)`: drop `level_line`; add `title` = "Level won!", `quip` = "Told you there was a way." (exactly; `quip_pool("win")` contains it), `hero` = "Kancil", `hero_key` begins `HERO_kancil`, `coins_line` = "+N coins" with N = `coins_earned` (20, or 20 + 5 per rocket: "+35 coins"). `bonus_line` stays: "" at 0 rockets, non-empty otherwise (wording free, contains the rocket count). `button` = "Next level".
- `offer(index, coins)`: `title` = "Out of moves", `quip` = "So close. Want a few more moves?", `hero` = "Kancil", `buy_text` = "+5 moves" (no price in it), NEW `price_text` = "300 coins" for offer 1 and "500 coins" for offers 2 to 5 (from `GoalTracker.FIRST_OFFER_PRICE` / `LATER_OFFER_PRICE`), `decline_text` = "Give up" (was "No thanks"). `count_line`, `short_line`, `buy_enabled`, `price` unchanged. The scene's buy button shows buy_text and price_text.
- `fail(save)`: `title` = "Level failed" (or "No lives left" at 0 lives; replaces `title_line`), `quip` = "Every good trick needs a second try." (or, at 0 lives, "Rest a little. A life comes back every 20 minutes."), `hero` = "Kancil", `hero_key` begins `HERO_kancil`, `try_again_text` = "Try again", `home_text` = "Home" (was "Back to home"; same at 0 lives), `refill_text` = "Refill all lives, 150 coins" built as "Refill all lives, %d coins" % `MetaRules.BUY_LIVES_PRICE`. No blame on any fail screen.
- The `greybox_popups.gd` no-price-literal test stays live (no string literal with 150, 300 or 500).

**F3. Credits and AI use** (`data/ui/credits.json`, `data/ui/ai_use.json`)
- `credits.json` `text` = the handoff section 4 block word for word, lines joined with "\n", blank lines kept, no trailing newline needed (the test strips edges). `CreditsText` Label in `CreditsView` shows it.
- `ai_use.json` `text` = "Made with AI tools: pictures with Google Gemini, code and text with Claude. Directed by the owner." `AiUseText` shows it (existing test). NEW: `SettingsView` has a Label `AiUseShortLine` with the same line. (Open point: the credits block in section 4 does not contain this line; see the report.)


## G-J. Owner decisions of 29 Dec 2026 (test-engineer; tests written first and fail until these exist)

Section E above (IR-300 against IR-251, the pending hero cap, the 80 percent banner) is SUPERSEDED by the owner's decision of 29 Dec 2026: the hero is 0.52 of the board height, covers at most one board column, the banner is about 90 percent of the screen width and may overlap the bottom board rows. Tests no longer use `pending`.

### G. Tutorial hero and banner (IR-251, 252, 255, 256, 262, 300, 161, 124, 195) - `tests/greybox/test_tutorial_hero_ir251_252.gd`, `test_booster_banner_ir300.gd`, `test_prompt_band_ir161.gd`, `test_tutorial_board_rect_ir256_262.gd`
- Sizes are WINDOW sizes converted to the game's viewport (base 1080x1920, aspect expand): primary 412x915 and 538x802, then 390x844, 540x960, 820x1180 (`tests/helpers/tutorial_view_base.gd` `SIZES5`; the IR-161 file lists 7 sizes, 360x800 and 768x1024 stay).
- `PromptBubble.HERO_RATIO` 0.52 (tolerance 0.48 to 0.56 on `hero_rect().size.y / board height`) for EVERY tutorial hero (the four heroes and the Monkey, every level of `data/tutorial/prompts.json`).
- The hero's opaque rect covers at most ONE column of the board sideways at all five sizes: `hero_rect().intersection(board).size.x <= cell_px + 0.5`. `HERO_CAP_ONE_COLUMN`/the shrink flags are no longer a switch.
- Banner = `box_rect()` merged with `ribbon_rect()`: width 0.87 to 0.93 of the viewport width, identical for every tutorial level at one size (equal within 0.5 percentage points; never shrunk); `text_px()` times (window width / viewport width) at least 18; `text_fits()` true; ribbon present; the whole banner inside the viewport.
- The banner may overlap the bottom board rows (NOT a failure) but never intersects: any booster button rect (all four, at EVERY level, locked ones included: the old "booster row may be covered" rule is withdrawn), a cell of the prompt's `target.cells`, the pointer's `arrow_rect`/`hand_rect`, the hero's rect, the Peach Toss pop-up and its four line buttons, the top strip. It must end above `hud.booster_bar_top()` and the bottom safe edge. The board rect, the cell size and the booster button rects equal those of the same level with no banner (`open_quiet`).
- Touch rules (IR-300 7, 8; IR-161 (7); IR-124): `PromptBubble` and every Control inside it have `mouse_filter` IGNORE or PASS (never STOP). A touch (`_unhandled_input` press and release) on a cell under the banner reaches the cell (`BoardInput.selected`, a drag is a normal move, IR-119 refuses on level 11). A touch on banner pixels that lie over no cell and are not on the Skip button does NOTHING: the banner stays, no move, no dismiss (so `GreyboxScene._unhandled_input` must not call `session.dismiss_tutorial_prompt()` for such a point, and `tap_view_point(p)` does nothing for it either). A touch on a booster button still works at once (`tap_view_point` on a button rect arms it and dismisses the banner, no move, no coins).
- NEW `GreyboxScene.banner_skip_button() -> Button`: the visible Skip button of the banner that shows now (the IR-119 `skip_link` on a forced booster step, or the banner's own Skip on other levels), or `null` when the banner has none. Pressing it (`pressed`) dismisses the banner and changes nothing else (moves, coins, board, save). OPEN: IR-124 says every banner has a Skip button ("level 7: touches the Skip button of the banner") while IR-300 says "where one exists"; `test_IR300_8_the_skip_button_dismisses_the_banner_and_does_nothing_else` expects a non-null Skip on level 4 (level 7 has no block in the file since IR-199). Tell test-engineer if the answer is "only on forced booster steps".
- Report lines printed by the tests: `banner_width_pct level=N size=WxH value=NN.N%` (IR-300 test 2), `hero_ratio ... value=`, `banner_rows_overlapped ... rows=[...]`.
- Today (before the engineer's work): level 1 banner is 90.7 percent wide at 412x915 but 76.1 percent at 538x802 and 73.5 percent at 820x1180; level 11/23/29/36 banners are 95.6 to 98.6 percent; the hero is 0.650 of the board height and covers 260 to 423 px of the board (one column is 112 px); the level 1 banner lies over the booster buttons at 538x802 and 540x960.

### H. Restart opens the choice WITH a Back button (IR-313 tests 3, 5 to 12, OQ-378, OQ-380 (a)) - `tests/screens/test_restart_choice_ir313.gd`, `test_pause_ir313.gd`
- The choice opened by `GreyboxScene._on_restart()` from level 16 on (finales included) holds a Button named `PreBackButton` (visible, with a label) inside the `pre` page of `GreyboxPopups`; pressing it calls `GreyboxScene._on_pre_back()`: `_choosing` false, the home screen shows, no attempt runs (`session.state != PLAYING`).
- Life rule at Restart: a move made = `moves_left()` below the starting value. NO move: `_on_restart` uses no life (so it must not call `session.quit()` in a way that charges one; the attempt is CANCELLED as in GDD row 97, IR-88) and Back restores the save exactly (lives, coins, streak, chest, owned items `pre_owned`, hero uses, seen story beats, tutorial seen marks, attempt log length equal the snapshot taken before Play). AT LEAST one move: the life is spent at Restart (as Quit, IR-38; finales 25, 50 and unlimited lives lose none); Back goes home with no second life; Start begins the new attempt (new seed, full moves) and charges no further life; coins for the items on are paid at Start only. A later Quit from the new attempt uses a life as IR-38 says.
- `LevelSession.restart()` and Restart below level 16 stay: the tests now make one move first (a no-move restart below 16 is OQ-380 (a), untested). 0 lives after the loss: no choice, home screen.

### I. Empty-cell gate (IR-287 tests 5 and 7, IR-232 tests 2 and 2a) - `tests/presentation/test_acceptance_fuzz_ir232.gd`
- NEW constant `AnimationSteps.EMPTY_CELL_MAX: float = 0.50` next to `EMPTY_LIMIT`. The gate fails when the longest single empty cell of any non-win move is `>= 0.50` s (0.49 passes); the lantern's own float wait is excluded by `tests/helpers/fuzz_plan.gd` (the clock of a lantern cell starts at the float's end, and the cell directly above waits for it); the 0.29 s count is printed only; the 0.4 s whole-board standstill stays.
- Today the run (levels 2, 3, 6, 10, 15, 18, 20, 21, 25 x seeds 1 to 8) has 117 of 822 non-win moves with a cell empty for 0.50 s or more; the worst is 2.536 s at L20 seed 1 move 9, col 3, row 7 (cell popped at 0.32 s by the Rocket fire, "filled NEVER" inside the 2.86 s plan; no lantern float in that plan, so it is not exempt). L25 seed 4 move 17: standstill 0.396 s at 1.93 s, longest empty 0.22 s; its plan holds no lantern float either (an `ally_free` step 1.52 to 2.42 s and the `crane_thud` at 2.32 s run while fall and spawn end at 1.93 s), so the stall is NOT the lantern wait. The test prints the plan steps and empty-cell lines for both (`IR-287 T7 ...`); the engineer must still state the cause in the report (IR-287 test 7).
- IR-287 test 6 (the lantern cell exempt, the same wait on a non-lantern cell not exempt) is NOT written: it needs a hand-built plan; ask test-engineer if it is wanted.

### J. Result pop-ups and story (IR-314, 315, 319)
- `ResultTexts.win(rockets, streak_before)` gains `breakdown_line`: `"20 for the win"` (0 rockets), `"20 for the win, 5 for 1 finale rocket"` (1), `"20 for the win, 15 for 3 finale rockets"` (3); numbers add up to `coins_earned` and come from `GoalTracker.win_coins`. `coins_line` stays `"+N coins"` with N the TOTAL (20 + 5 per rocket) and is the number the Level won button shows; the old `bonus_line` is no longer tested. `ResultTexts.offer(...)["count_line"]` is `"Continue k of 5"` (was `"Offer k of 5"`; the scene's line too). `decline_text` stays `"Give up"`.
- `data/story/beat_025.json` panel 13 text and 14 panels (IR-319), `tests/story/test_story_beat25_ir319.gd`; this also makes `test_story_lines_fit` pass (the old line was 151 characters).

### G2. Follow-up of 29 Dec 2026 (coordinator)
- Skip (owner answer): only where a banner has one (the IR-119 link on a forced booster step). `banner_skip_button()` is null on tile-level banners (tested on level 4) and non-null exactly when `session.booster_tutorial_skippable()`; pressing it dismisses and changes nothing else.
- Spec text to correct (rules-keeper): IR-300 test 7 and IR-161 test 11 name level 1 `first_move` and a row-7 tap, but level 1's row 7 is bramble in every cell. The tests now touch the lowest plain cell in a board row the banner covers (levels 1, 2, 3, 6 at 412x915 and 538x802; the banner reaches rows only at some sizes) and a swap that makes a match from the covered rows. A drag in the tests is a SOFT pull (0.7 cell); a full-cell pull is a bump (IR-155).
- Waits for `11.after_first_tap`, `23.after_first_use`, `36.after_first_use` and `1.after_first_match` now allow 1200 frames.
