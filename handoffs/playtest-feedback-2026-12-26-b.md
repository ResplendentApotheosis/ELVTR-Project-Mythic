# Playtest feedback, 26 Dec 2026 (full build video): crew brief

Written by Claude (art, story, docs) for the crew. The owner played the latest build and recorded a video. The owner has decided everything below (see the DECISION_LOG row of 26 Dec 2026, "Playtest feedback"). Only the owner can watch the video, so timestamps below come with level and moves left so you can reproduce them.

Order of work: part 8 (animation) is already in progress and comes first. Parts 1 to 7 follow, each as its own branch and PR. Parts 4 and 6 are data and art that Claude has already prepared (see "Already in this PR").

## Already in this PR (do not redo)
- Eight new hero poses in `assets/heroes/`: `<hero>_concern.png` (thinking, hand at the chin) and `<hero>_solemn.png` (plain serious face) for peafowl, kancil, binturong and red_panda. Story keys are `HERO_<hero>_concern` and `HERO_<hero>_solemn`. Register them wherever the other hero poses are registered, and add a test that every sprite key used in `data/story/*.json` resolves.
- `beat_007`, `beat_016`, `beat_025`: worried poses swapped for concern or solemn, and four new Monkey panels added to the end of `beat_025` (the Rat and the soul fragments, see part 7).
- Worried poses stay in the game for other uses (try again, losing). Only the story panels changed.

## 1. Tutorial and hint presentation (all tutorial levels, e.g. 1, 3, 11, 19, 23, 26, 38)
Owner's format, in five steps:
1. The hero appears **big** beside the board with the banner (name ribbon plus text). Target size: hero height about **0.65 of the board's height** (today it is about 0.33). The hero sits on the side away from the thing being pointed at, may overlap the board edge in step 1, and faces the board.
2. The hero leaves. The game's own pointer stays: the existing double swap arrow (`assets/ui/kit/ui_arrow_row.png`, `ui_arrow_col.png`, `ui_arrow_diag_*.png`) and the hand (`ui_hand.png`) on the piece or pieces. Do not use any new arrow style.
3. The player taps or swaps.
4. For a second action, the arrow and hand show the target and the player must do it.
5. The character closes the step ("Well done").
Mockup: `mockup_tutorial_v2.png` (the owner has seen it; medium size approved).

**The board must never change size or position.** In the video (10:17, level 11 Hoof Tap introduction, and level 23 Tail Slam) the board is visibly smaller during the introduction. The game may pause for narration, but the board rectangle stays identical. Add a test that compares the board rect in every tutorial frame with the rect in a normal frame.

**Hints (the idle hint):**
- Show a **wiggle or shake of the tile**, not the swap movement. Swap demonstrations are only for tutorial steps.
- Only moves that help a level goal. Video 23:38 (level 24, 12 moves left) showed a hand dragging a swap that did nothing for any goal.
- Only when no goal-helping move exists (the last moves before a reshuffle) may the hint use a move that does not help a goal.
- If no move exists, show nothing.

**Hero facing:** the sprite always faces the board and the other speaker, and mirrors when the hero's side changes. The video showed heroes looking out of the screen. Native facing of the current sprites, as read by eye (verify): peafowl right, kancil right, binturong front to right, red_panda front to left. Keep this as a table in code, with a per-panel override flag, and a test that no speaker looks away from the board or from the person they are talking to.

## 2. Story order and skipping (every level)
- Order for **every** level, same format: win finale, then the "Level won!" popup, then the story scene, then "Next level", then the booster choice, then the level. Today the scene plays **before** the popup (video 26:08 to 26:14, end of level 25).
- Key first-time scenes cannot be skipped the first time they are seen: the Monkey introduction (`beat_025`), the first scene for each new obstacle and each new hero or booster. Skip comes back from the second viewing on. Remember "seen" in the save file.
- Video note: at 26:10 the `beat_025` scene was on screen for only about 4 s with a Skip button, so the Monkey introduction was probably skipped.

## 3. Lantern visuals (presentation only, no rule change)
- Lanterns are too small to read. Scale the lantern to fill its cell, drop the tassel, and make the candle bigger.
- The last stage is hard to read because the rib lines are too small. Claude will supply a new "torn" picture with one or two coloured strips left on bigger ribs (art follows in a separate PR). Until then, only the scale and tassel change.
- When a lantern is lit it **floats away upward** instead of vanishing (about 0.4 s, outside the normal chain-step limit like the booster icon pop, whole move still at most 3 s). The lantern rule itself does not change. A short narration line at the first lantern level (level 10) says lanterns scare monsters. Claude writes the line later.
- The pangolin art is fine; no change.

## 4. Poses and facing in story data
Done in this PR for beats 7, 16, 25. Open: review every other `HERO_*_worried` use in `data/story/`, and report the list to Claude. Rule: concern or solemn when the hero is sad or serious, worried only for real fear. In `beat_007` the Red Panda is the "scared" panel the owner pointed at (video 6:05, scene after level 6).

## 5. Level data (level-designer, then bot rerun)
Creep (goo and moss) is too rare before level 25 and pangolins and lanterns are too many.
- Goo appears only in level 7 until level 28. Levels 10, 11, 13, 16, 17 and 19 to 24 have no creep at all.
- Add moss or goo to the non-debut levels **11, 16, 20, 21, 22, 23, 24**. Level 20 follows the wraith story, so it must have goo (and moss is fine too). Do not add creep to a level that introduces something new (debut levels such as 7, 8 and 16 keep their own focus).
- Trim the pangolin and lantern goal counts in those levels.
- Level 24 stays easy; the owner accepts it.
- Re-run the bot and the difficulty report after the changes, and send the owner the new rows.

## 6. Soul fragments (level 26 and 38, tutorial text and GDD wording)
- First fragment (level 26) is **loose**: it lies in the cocoon area on its own and must be brought to the bottom row. Today's level 26 prompt says it is "sealed in a cocoon"; keep it standalone, not hosted.
- Hosted fragments (riding on a pangolin or another piece) come later. At level 38 the Monkey introduces them. The owner asked why it is called "riding on a piece" when it looks standalone: the level 38 prompt now reads "This soul fragment is clinging to a piece. Bring that piece to the bottom row to collect it." (merged wording, 27 Dec 2026). Do not change the rules.
- The new `beat_025` panel already says souls are loose or cling to something.

## 7. `beat_025` and `beat_030`
- `beat_025` already had the Monkey introduction (12 panels) but it never named the Rat or soul fragments, and level 26's prompt then names the Rat. Three panels were added at the end (revised 27 Dec 2026): one Monkey panel (the guardians' souls lie scattered, some loose, some clinging to whatever is near), Kancil's reply, and no lead-in panel, so the scene ends on Kancil's line. The scene has 14 panels. Check that all 14 advance and the text fits the banner. The Rat is deliberately not named in this scene; the first mention stays at level 26's prompt.
- `beat_030` panel 7 now reads "The Rat must have been nearby!" (was "He must have been nearby!").
- **Rat wording rule (owner, 27 Dec 2026):** always write "the Rat" and never a pronoun (he, she, her, him) for the Rat, in story, tutorial and GDD text. Add a test that scans `data/story/*.json` and `data/tutorial/prompts.json` for a pronoun in the same line as "Rat".

## 8. Animation: freezes, flicker and jerk (video clips)
The owner says cascades are slower than before and still hang at random, and tiles are replaced abruptly. The video was recorded on the latest build (the one the owner was asked to test), so **assume P2 and P3 may be only partly in**; please say which animation phases are merged.

In-between pictures are not the main cause. Falling pieces move in position and need no extra frames. The jerk comes from timing and layering: dead time, overlapping effects and hard picture swaps. Extra Gemini frames help for obstacle states (pangolin roll, lantern tearing) and the owner can supply them, so ask Claude for prompts only where a cross-fade looks wrong.

Reproduce each clip headless (fixed seed, scripted moves) and log the timeline of events with timestamps. Clip index (video time, level, moves left, owner's note):
| Video | Level | Moves left | Owner's note |
|---|---|---|---|
| 2:17 | 2 | 21 | cascades slow |
| 3:19 | 3 | 19 | peach match in the 5th column and top 4-row match, fans flicker while cascading |
| 3:59 | 3 | 7 | large combination; the orb animation is good |
| 5:28 | 6 | 24 | several blasts, board empty for a long time |
| 10:04 | 10 | 17 | blue fan overlaps the lander after Orb plus Orb |
| 13:50 | 15 | 19 | flicker; screen hangs at 13:53; abrupt new tiles at 13:54 |
| 16:40 to 16:42, 16:52 to 16:54 | 18 | 24 | badly hung, flicker from pangolin position changes |
| 19:08 to 19:11 | 20 | 10 | jerky cascade and replacement |
| 19:33, 19:35, 19:38 | 21 | 25 | 3-peach match wobble; fans and bramble wobble; jerky bells and fan match, peaches, jerky new tiles |
| 20:00 | 21 | 18 | pillar falling: the owner loves it, do more like this |
| 25:19, 25:35 | 25 | 25 and 22 | hangs, then abrupt replaced tiles |

My own measurement at 13:50 (level 15): the board is almost still for about 1.8 s, then 7 to 10 % of the screen changes within a fraction of a second. A frame difference cannot tell a hang from the player thinking, so confirm by reproducing.

Acceptance: no gap of more than 0.25 s in which a cell is empty (counted from the start of the pop, IR-222 to 230); no board standstill longer than 0.4 s between chain steps; falling and refilling tiles overlap in time rather than waiting for each other; obstacle pictures cross-fade (0.12 s) rather than swap.

## Questions for the owner (Claude will relay)
None open. Skip comes back after the first viewing (owner confirmed 26 Dec).
