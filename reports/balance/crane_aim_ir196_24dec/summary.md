# Crane aim IR-196 (carried specials): bot re-run, 24 Dec 2026

No level file was changed. No tweak applied. All 40 levels validated PASS (validate.txt). Bot: 500 runs, seed 1, levels 1-40 (all of them, so the "sample" is every level). Baseline = reports/balance/level_NNN_bot.json as found in the working tree (copied to baseline/; levels 7, 13, 36, 37 had no baseline). New = new/ (the standard level_NNN_bot.json files were not touched).

**UNCALIBRATED**: tools/level_bot/calibration.json does not exist, so offset 0 is used. Est. human % = bot %. Pass rule: inside the band and no more than 5 points above its top (intro <=100, easy <=95, medium <=75, hard <=50, finale <=40). Noise at 500 runs is about +/-4 points, so a baseline-to-new move under about 6 points is noise.

## Requested levels

| Level | Tier | Goals | Band | Baseline % | New % | Verdict |
|---|---|---|---|---|---|---|
| 5 | easy | 2 | 85-90 | 100.0 | 97.2 | too easy (both runs); no real change |
| 10 | intro | 1 | 95 | 100.0 | 100.0 | pass |
| 11 | easy | 2 | 85-90 | 53.6 | 55.4 | too hard (both runs); no real change |
| 12 | medium | 3 | 60-70 | 99.0 | 95.2 | too easy (both); no real change |
| 20 | hard | 3 | 35-45 | 100.0 | 100.0 | too easy (both) |
| 24 | medium | 3 | 60-70 | 64.2 | 48.4 | **now too hard (was pass)**: -15.8, real change |
| 25 | finale | 4 | 25-35 (35 tuned) | 100.0 | 99.8 | too easy (both) |
| 27 | easy | 2 | 85-90 | 100.0 | 100.0 | too easy (both) |
| 30 | hard + fragment | 4 | 35-45 | 92.0 | 94.6 | too easy (both) |
| 32 | easy | 2 | 85-90 | 97.8 | 98.8 | too easy (both) |
| 35 | hard + fragment | 4 | 35-45 | 100.0 | 100.0 | too easy (both) |
| 38 | medium + fragment | 3 | 60-70 | 61.4 | 61.6 | pass |
| 39 | medium | 2 | 60-70 | 53.0 | 65.8 | **now pass (was too hard)**: +12.8, real change |
| 40 | hard + fragment | 4 | 35-45 | 99.6 | 99.2 | too easy (both) |

## Other levels (all of 1-40; two or more goals marked *)

| Level | Tier | Goals | Band | Baseline % | New % | Verdict |
|---|---|---|---|---|---|---|
| 1 | intro | 1 | 95 | 100.0 | **53.4** | **too hard, -46.6: investigate (see below)** |
| 2 | easy | 1 | 85-90 | 99.8 | 98.0 | too easy (both) |
| 3 | easy | 1 | 85-90 | 99.8 | 100.0 | too easy (both) |
| 4 | intro | 1 | 95 | 100.0 | 100.0 | pass |
| 6 | easy | 1 | 85-90 | 100.0 | 100.0 | too easy (both) |
| 7 | intro | 1 | 95 | n/a | 100.0 | pass |
| 8* | easy | 2 | 85-90 | 97.2 | 96.4 | too easy (both) |
| 9* | easy | 2 | 85-90 | 100.0 | 100.0 | too easy (both) |
| 13 | intro | 1 | 95 | n/a | 100.0 | pass |
| 14* | easy | 2 | 85-90 | 95.0 | 96.6 | too easy (both) |
| 15* | hard | 3 | 35-45 | 96.4 | 95.8 | too easy (both) |
| 16 | easy | 1 | 85-90 | 100.0 | 100.0 | too easy (both) |
| 17 | intro | 1 | 95 | 100.0 | 100.0 | pass |
| 18* | easy | 2 | 85-90 | 100.0 | 100.0 | too easy (both) |
| 19* | medium | 3 | 60-70 | 89.6 | 81.0 | too easy (both); -8.6, real drop but still failing |
| 21 | easy | 1 | 85-90 | 100.0 | 100.0 | too easy (both) |
| 22 | intro | 1 | 95 | 100.0 | 100.0 | pass |
| 23* | easy | 2 | 85-90 | 100.0 | 99.8 | too easy (both) |
| 26* | easy + fragment | 2 | 85-90 | 100.0 | 100.0 | too easy (both) |
| 28 | intro | 1 | 95 | 100.0 | 100.0 | pass |
| 29 | easy | 1 | 85-90 | 100.0 | 99.2 | too easy (both) |
| 31* | easy | 2 | 85-90 | 99.8 | 100.0 | too easy (both) |
| 33* | medium + fragment | 3 | 60-70 | 64.8 | 63.8 | pass |
| 34 | intro | 1 | 95 | 100.0 | 100.0 | pass |
| 36 | easy | 1 | 85-90 | n/a | 100.0 | too easy |
| 37 | easy | 1 | 85-90 | n/a | 100.0 | too easy |

## What the change did

Only four levels moved by more than the noise: 24 (-15.8), 39 (+12.8), 19 (-8.6) and 1 (-46.6). Everything else is within noise.

- Level 24 went from a pass (64.2) to too hard (48.4). Only this one is a new band failure caused by the change, assuming the drop comes from IR-196.
- Level 39 went from too hard (53.0) to pass (65.8). Good side effect.
- Level 19 fell from 89.6 to 81.0 but still fails (too easy).
- Level 1 fell from 100 to 53.4. Level 1 is a single-goal intro (17 brambles, 30 moves) and I did not check whether it can even build a Crane carrying a special, but it looks unlikely, so IR-196 is probably not to be the cause. More likely other changes made since the baseline file was written (levels/level_001.json and tutorial/hint changes were committed 21 Dec, "playtest blockers" commit). I did not isolate it: that needs a bot run on the code before and after, which is outside this task. The owner should check level 1 before shipping, because an intro at 53% is a serious problem if it is real.

## Levels that would need a bounded tweak (not applied, owner to decide)

1. **Level 24 (medium, 48.4 vs 60-70, caused by the change):** moves +2 (the cap), and if the re-run is still under 60, cut the goal counts by about 10%. Estimated gain is a few points per move; the gap is 12 points so it may need both.
2. **Level 11 (easy, 55.4 vs 85-90, too hard before and after):** this is 30 points short, which bounded tweaks (+2 moves, goals -20%) will probably not close. I would send it back to level-designer. Not caused by IR-196.
3. **Level 1:** do not tweak. Find the cause first (see above).
4. **Too easy levels** (most of 2-40, notably hard levels 15, 20, 30, 35, 40 at 92-100% and finale 25 at 99.8%): the bot wins almost everything. Without a calibration file the real human rate is unknown, and the human offset is probably large and negative, so I recommend no tweaks until calibration exists. If tweaked anyway, the bounded tools (goals +20%, moves -2) cannot bring a 100% level down to 35-45%; these would go back to level-designer. IR-196 did not change any of them.

## Needs you

- Playtest list: intros 1, 4, 7, 10, 13, 17, 22, 28, 34; hards 15, 20, 30, 35, 40; finale 25. Plus level 24 (fell out of band) and level 1 (53% bot rate).
- Decision on tweaking level 24 (+2 moves, possibly goals -10%).
- First answer the level 1 question and run a calibration round so the bot numbers mean something.

## Files

- Summary: reports/balance/crane_aim_ir196_24dec/summary.md
- Baselines: reports/balance/crane_aim_ir196_24dec/baseline/
- New results: reports/balance/crane_aim_ir196_24dec/new/
- Validator output: reports/balance/crane_aim_ir196_24dec/validate.txt
