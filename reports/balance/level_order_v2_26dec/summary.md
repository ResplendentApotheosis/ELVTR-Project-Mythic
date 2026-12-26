# Level order v2 balance pass, 26 Dec 2026

**UNCALIBRATED**: tools/level_bot/calibration.json does not exist (offset 0). Est. human % = bot %. Per the owner, nothing was tuned to the bot; win rates are reported only. The only edits are the three IR-68 move fixes below.

Run: validator on levels 1-40 (before and after the tweaks), then bot 500 runs, seed 1, on all of 1-40 (one process per level, 5 at a time; raw files in bot/, summary lines in bot_stdout.txt). Band = tier band; the number in brackets is the highest pass value (top + 5 points). Noise at 500 runs is about +/-4 points.

## Tweaks applied (validator fixes only)

| Level | Field | Before | After | Reason |
|---|---|---|---|---|
| 7 | moves | 26 | 28 | IR-68: plan 30, allowed 28-32 |
| 19 | moves | 30 | 28 | IR-68: plan 26, allowed 24-28 |
| 31 | moves | 32 | 26 | IR-68: plan 24, allowed 22-26 (the designer's 32 was 6 over the top of the range; 26 is the nearest allowed value) |

Each level's designer_notes got a "[balance 2026-12-26]" line. All three re-validate PASS. The bot was not used to choose these values.

## Table (all levels 1-40; "Reworked" = in the step 3 list)

Moves before = the file in git HEAD (the old level at that number); after = the file now. Win rate = this run. "24dec" = the same bot, 500 runs, seed 1, from crane_aim_ir196_24dec/new, for reference only (the level files differ for reworked levels, so those two columns are not comparable).

| Level | Tier | Band (max pass) | Win % | 24dec % | Validator | Moves before -> after | Reworked | vs band |
|---|---|---|---|---|---|---|---|---|
| 1 | intro | 95 (<=100) | 100.0 | 53.4 | PASS | 30 -> 30 | no | in band |
| 2 | easy | 85-90 (<=95) | 100.0 | 98.0 | PASS | 26 -> 26 | no | too easy |
| 3 | easy | 85-90 (<=95) | 100.0 | 100.0 | PASS | 26 -> 26 | no | too easy |
| 4 | intro | 95 (<=100) | 100.0 | 100.0 | PASS | 32 -> 28 | yes | in band |
| 5 | easy | 85-90 (<=95) | 100.0 | 97.2 | PASS | 26 -> 26 | yes | too easy |
| 6 | easy | 85-90 (<=95) | 100.0 | 100.0 | PASS | 28 -> 26 | yes | too easy |
| 7 | intro | 95 (<=100) | 100.0 | 100.0 | PASS | 30 -> 28 | yes | in band |
| 8 | easy | 85-90 (<=95) | 96.4 | 96.4 | PASS | 26 -> 26 | no | too easy |
| 9 | easy | 85-90 (<=95) | 100.0 | 100.0 | PASS | 26 -> 26 | no | too easy |
| 10 | intro | 95 (<=100) | 100.0 | 100.0 | PASS | 30 -> 30 | yes | in band |
| 11 | easy | 85-90 (<=95) | 98.8 | 55.4 | PASS | 30 -> 28 | yes | too easy |
| 12 | medium | 60-70 (<=75) | 100.0 | 95.2 | PASS | 26 -> 26 | yes | too easy |
| 13 | intro | 95 (<=100) | 100.0 | 100.0 | PASS | 30 -> 30 | yes | in band |
| 14 | easy | 85-90 (<=95) | 99.4 | 96.6 | PASS | 26 -> 26 | yes | too easy |
| 15 | hard | 35-45 (<=50) | 92.8 | 95.8 | PASS | 28 -> 28 | yes | too easy |
| 16 | easy | 85-90 (<=95) | 100.0 | 100.0 | PASS | 28 -> 28 | yes | too easy |
| 17 | intro | 95 (<=100) | 100.0 | 100.0 | PASS | 30 -> 30 | no | in band |
| 18 | easy | 85-90 (<=95) | 100.0 | 100.0 | PASS | 28 -> 28 | yes | too easy |
| 19 | intro | 95 (<=100) | 100.0 | 81.0 | PASS | 26 -> 28 | yes | in band |
| 20 | hard | 35-45 (<=50) | 100.0 | 100.0 | PASS | 30 -> 30 | yes | too easy |
| 21 | easy | 85-90 (<=95) | 100.0 | 100.0 | PASS | 28 -> 28 | no | too easy |
| 22 | intro | 95 (<=100) | 100.0 | 100.0 | PASS | 30 -> 30 | no | in band |
| 23 | easy | 85-90 (<=95) | 99.8 | 99.8 | PASS | 28 -> 28 | no | too easy |
| 24 | medium | 60-70 (<=75) | 72.6 | 48.4 | PASS | 26 -> 26 | yes | in band |
| 25 | finale | 25-35 (<=40) | 100.0 | 99.8 | PASS | 32 -> 32 | yes | too easy |
| 26 | easy | 85-90 (<=95) | 100.0 | 100.0 | PASS | 24 -> 24 | no | too easy |
| 27 | easy | 85-90 (<=95) | 100.0 | 100.0 | PASS | 24 -> 24 | yes | too easy |
| 28 | intro | 95 (<=100) | 100.0 | 100.0 | PASS | 26 -> 26 | no | in band |
| 29 | easy | 85-90 (<=95) | 99.2 | 99.2 | PASS | 24 -> 24 | no | too easy |
| 30 | hard | 35-45 (<=50) | 99.2 | 94.6 | PASS | 27 -> 27 | yes | too easy |
| 31 | easy | 85-90 (<=95) | 100.0 | 100.0 | PASS | 24 -> 26 | yes | too easy |
| 32 | easy | 85-90 (<=95) | 99.2 | 98.8 | PASS | 24 -> 24 | yes | too easy |
| 33 | medium | 60-70 (<=75) | 63.8 | 63.8 | PASS | 24 -> 24 | no | in band |
| 34 | intro | 95 (<=100) | 100.0 | 100.0 | PASS | 26 -> 26 | no | in band |
| 35 | hard | 35-45 (<=50) | 100.0 | 100.0 | PASS | 24 -> 24 | yes | too easy |
| 36 | easy | 85-90 (<=95) | 100.0 | 100.0 | PASS | 24 -> 24 | no | too easy |
| 37 | easy | 85-90 (<=95) | 100.0 | 100.0 | PASS | 24 -> 24 | no | too easy |
| 38 | medium | 60-70 (<=75) | 61.6 | 61.6 | PASS | 24 -> 24 | no | in band |
| 39 | medium | 60-70 (<=75) | 65.8 | 65.8 | PASS | 22 -> 22 | no | in band |
| 40 | hard | 35-45 (<=50) | 99.2 | 99.2 | PASS | 26 -> 26 | no | too easy |

Validator: after the three tweaks, all 40 levels PASS (validate_after.txt; validate_before.txt has the three IR-68 failures: 7, 19, 31, and nothing else).

## Requested specifics

- **Level 24 (medium, 60-70, no tweak of any kind):** 72.6% (363/500, seed 1). Previous 48.4% (24dec new, old file), earlier baseline 64.2%. The layout changed in the rework, so this is a different level from the 48.4% one. 72.6% is 2.6 above the top of the band, inside the +5 pass limit. Moves stay 26.
- **Level 11 (easy, 85-90):** 98.8% (494/500). Earlier about 55% (53.6 baseline, 55.4 on 24 Dec). The rework changed it a lot (moves 30 -> 28 and new content). Now 8.8 above the top of the band, so it fails as too easy rather than too hard. Not tuned, per the owner.

## Outside the band (bot, uncalibrated)

Too easy (above top + 5):
- Reworked: 5 (100), 6 (100), 11 (98.8), 12 (100, medium), 14 (99.4), 15 (92.8, hard), 16 (100), 18 (100), 20 (100, hard), 25 (100, finale), 27 (100), 30 (99.2, hard + fragment), 31 (100), 32 (99.2), 35 (100, hard + fragment).
- Not reworked (same as in the 24 Dec report): 2, 3, 8, 9, 21, 23, 26, 29, 36, 37 (easy, 96-100) and 40 (hard, 99.2).
In band or within +5: intro levels 1, 4, 7, 10, 13, 17, 19, 22, 28, 34 (intro top is 100 so all pass), and medium 24 (72.6), 33 (63.8), 38 (61.6), 39 (65.8).
Too hard: none.

The bot clears almost every easy, hard and finale level, so it is very likely not a trustworthy measure of difficulty for hard and finale levels. This is the same pattern as the earlier reports (it was never calibrated against humans). Playtests decide.

## Other notes

- Level 1 (not reworked) is 100% now. The 24 Dec run showed 53.4% for the same level file, so something other than the level changed (the bot or its settings) between those runs. I did not investigate.
- Level 15 is the only hard level with a win rate under 95 (92.8%).
- Debut table: no validator failure on 22, 23, 28, 29 or any other unreworked level (1-3, 8, 9, 17, 21-23, 26-29, 33, 34, 36-40 all PASS).
- A first attempt with the bot's `--levels 1-40 --jobs 5` mode wrote no files, so I ran one process per level instead. It finished, but is worth a look by godot-engineer (output stayed empty; the processes ended without writing).

## Needs the owner to playtest

Every intro, hard and finale level in the reworked set: intros 4, 7, 10, 13, 19; hards 15, 20, 30, 35; finale 25. Also levels that were changed by the balance pass: 7, 19, 31. Level 24 (medium, owner-specified no-tweak) and 11 (easy, big shift) are worth a look too.
