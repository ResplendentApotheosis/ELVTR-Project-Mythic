# Crane landing rule: bot before / after (14 Dec 2026)

UNCALIBRATED: `tools/level_bot/calibration.json` does not exist, so offset = 0 and every "win %" is the bot rate. 500 runs, seed 1.
BEFORE = origin/main (539057d, temporary worktree, now removed). AFTER = build/crane-landing (main + new Crane landing rule). No level file was changed. Raw bot output: `reports/balance/crane_landing_14dec2026/{before,after}/level_NNN_bot.json`, console logs `console_before.txt`, `console_after.txt`.

## Headline

**All 34 levels give byte-identical bot results before and after** (all 68 raw JSON files match, run by run). The bot cannot show the effect of this rule. `tools/level_bot/bot_runner.gd` line 10 says Crane + special is never taught, so the bot never swaps a Crane with a Rocket or Firecracker on purpose. The new landing code is therefore never reached in these runs. This is not evidence that the rule is harmless for human players. It means the bot is blind to it.

## How levels were chosen

Scanned every `levels/level_NNN.json` (excluding `designer_notes` and `story_beat`) for obstacle IDs in goals, objects, fixed tiles and cells, plus underlay (`s` = dew OB04 seed; `1`-`3` = OB10). Kept every level containing OB02 (brambles), OB04 (dew), OB05 (lantern shrine), OB07 (cocoon) or OB08 (paper-screen lantern), plus 36-40. The scan (no Python on this machine, so grep) matched the underlay `s` cells too (dew levels 4, 5, 6, 12, 30, 38, 40).
- OB02: 1,2,3,5,8,9,11,15,16,21,23. OB04: 4,5,6,12,30,38,40. OB05: 10,11,12,16,20,24,25,27,32,35. OB07: 17-20,25,26,30,31,32,33,35,40. OB08: 22,23,24,25,39,40. Plus 36-40.
- **34 levels bot-run:** 1-6, 8-12, 15-27, 30-33, 35-40.
- **Skipped (no such obstacle, not in 36-40):** 7, 13, 14, 28, 29, 34 (only OB03 / OB06 / OB10 / OB11).

## Validator

All 34 levels PASS in both BEFORE and AFTER. No failures.

## Results

Band test: estimated human % (= bot %) inside the tier band and at most 5 points above its top. Intro band is 95 (so 95-100 passes). Level 25 is tuned to 35.

| Level | Tier | Band | Win % before | Win % after | In band before / after | Avg moves left on win before / after |
|---|---|---|---|---|---|---|
| 001 | intro | 95 | 34.0 | 34.0 | NO / NO | 18.50 / 18.50 |
| 002 | easy | 85-90 | 93.4 | 93.4 | yes / yes | 8.65 / 8.65 |
| 003 | easy | 85-90 | 98.8 | 98.8 | NO / NO | 11.36 / 11.36 |
| 004 | intro | 95 | 100.0 | 100.0 | yes / yes | 23.89 / 23.89 |
| 005 | easy | 85-90 | 100.0 | 100.0 | NO / NO | 12.20 / 12.20 |
| 006 | easy | 85-90 | 100.0 | 100.0 | NO / NO | 16.82 / 16.82 |
| 008 | easy | 85-90 | 95.6 | 95.6 | NO / NO | 11.63 / 11.63 |
| 009 | easy | 85-90 | 100.0 | 100.0 | NO / NO | 15.34 / 15.34 |
| 010 | intro | 95 | 100.0 | 100.0 | yes / yes | 28.53 / 28.53 |
| 011 | easy | 85-90 | 62.8 | 62.8 | NO / NO | 3.16 / 3.16 |
| 012 | medium | 60-70 | 100.0 | 100.0 | NO / NO | 18.60 / 18.60 |
| 015 | hard | 35-45 | 94.6 | 94.6 | NO / NO | 7.24 / 7.24 |
| 016 | easy | 85-90 | 100.0 | 100.0 | NO / NO | 20.85 / 20.85 |
| 017 | intro | 95 | 100.0 | 100.0 | yes / yes | 22.07 / 22.07 |
| 018 | easy | 85-90 | 100.0 | 100.0 | NO / NO | 17.65 / 17.65 |
| 019 | medium | 60-70 | 79.4 | 79.4 | NO / NO | 4.81 / 4.81 |
| 020 | hard | 35-45 | 100.0 | 100.0 | NO / NO | 12.11 / 12.11 |
| 021 | easy | 85-90 | 100.0 | 100.0 | NO / NO | 19.86 / 19.86 |
| 022 | intro | 95 | 100.0 | 100.0 | yes / yes | 22.68 / 22.68 |
| 023 | easy | 85-90 | 100.0 | 100.0 | NO / NO | 10.53 / 10.53 |
| 024 | medium | 60-70 | 43.4 | 43.4 | NO / NO | 3.02 / 3.02 |
| 025 | finale | 25-35 | 99.8 | 99.8 | NO / NO | 11.32 / 11.32 |
| 026 | easy | 85-90 | 100.0 | 100.0 | NO / NO | 14.73 / 14.73 |
| 027 | easy | 85-90 | 100.0 | 100.0 | NO / NO | 16.60 / 16.60 |
| 030 | hard | 35-45 | 92.2 | 92.2 | NO / NO | 6.89 / 6.89 |
| 031 | easy | 85-90 | 99.8 | 99.8 | NO / NO | 14.60 / 14.60 |
| 032 | easy | 85-90 | 96.8 | 96.8 | NO / NO | 12.86 / 12.86 |
| 033 | medium | 60-70 | 61.4 | 61.4 | yes / yes | 3.64 / 3.64 |
| 035 | hard | 35-45 | 100.0 | 100.0 | NO / NO | 14.02 / 14.02 |
| 036 | easy | 85-90 | 100.0 | 100.0 | NO / NO | 17.94 / 17.94 |
| 037 | easy | 85-90 | 100.0 | 100.0 | NO / NO | 16.13 / 16.13 |
| 038 | medium | 60-70 | 86.0 | 86.0 | NO / NO | 6.73 / 6.73 |
| 039 | medium | 60-70 | 59.4 | 59.4 | NO / NO | 3.59 / 3.59 |
| 040 | hard | 35-45 | 100.0 | 100.0 | NO / NO | 13.38 / 13.38 |

## Moved out of / into band

None. Every win rate and every moves-left figure is identical. 6 levels are in band both before and after (002, 004, 010, 017, 022, 033); 28 are out of band both before and after.

## Out-of-band levels (existing, not caused by the rule)

With no calibration the bot is far from the bands, mostly too easy: 100% on hard levels 20, 35 and 40, 99.8% on finale 25, and 92-95% on hard 15 and 30. These need the first calibration offset before the bot can judge anything. Too hard: level 1 (intro, 34%), level 11 (easy, 62.8%), level 24 (medium, 43.4%) and level 39 (medium, 59.4%, inside noise). Level 1's 34% intro rate and 11 and 24 look like bot weakness on early or ob-heavy boards, not a Crane effect (the bot is identical before and after).

## Levels that moved most

None moved. By the "would the rule matter" test, the ranking below comes from the level files, not from the bot.

## Playtest ranking (rule effect, owner playing by hand)

A human can swap Crane + Rocket or Crane + Firecracker; the bot cannot. Highest risk is where the carried special can hit many unfinished-goal targets spread across the board, so the Crane now lands on a cluster instead of the nearest cell:
1. **040 (hard, dew + cocoon + paper lantern)** and **030 (hard, dew + cocoons, fragment)**: three goal obstacle types or a fragment. The landing choice most changes the outcome here, and they are hard-tier.
2. **035 (hard, lantern shrines + cocoons + drop items)** and **020 (hard, shrines + cocoons)**: hard tier with hp targets that a Rocket line or Firecracker blast can hit in bulk.
3. **025 (finale, shrines + stone + cocoons + paper lanterns)**: finale, 4 obstacle types; owner playtests it anyway.
4. **024, 039, 038 (medium; lanterns / dew)** and **012 (medium, dew + shrine)**.
5. Intro and easy levels (004, 010, 017, 022) matter least; they have a single new obstacle, but the owner playtests intros regardless.

## Cannot be judged

- **The rule itself, on every level.** The bot never forms Crane + Rocket or Crane + Firecracker, so it cannot see any change. To measure it, the bot needs a rule that does these swaps (a godot-engineer change to `tools/level_bot/bot_runner.gd`, which is not my file to change), or the owner playtests.
- **Whether levels are in band**, all of them, until `calibration.json` exists.

No tracked report was overwritten (git status shows only the new folder).
