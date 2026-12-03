# Balance re-run, levels 6-15, after the Jade Orb change (2026-12-03)

Why: a set-off Orb now fires (clears the most common colour), and specials matched between a Firecracker's two blasts fire after both blasts (src/match). No level file was changed.
Bot: 500 runs per level, seed 1, run one level at a time. `tools/level_bot/calibration.json` is missing: offset 0, all results **UNCALIBRATED**. Est. human % = bot %. Raw data: `reports/balance/round8_post_orb/`.

"Before" = latest earlier bot result: levels 6-10 from `levels_001-010_round5.md` (28 Nov), levels 11, 12, 14, 15 from `levels_011-015.md` round 7 (11 = 75.0, 12 = 90.6, 14 = 97.4, 15 = 96.8), level 13 from round 6 (100).

| Level | Tier | Band (cap = top + 5) | Before | Now | Avg moves left (win) | In band? |
|---|---|---|---|---|---|---|
| 006 | easy (Orb tutorial) | 85-90 (95) | 100 | 100 | 18.63 (was 18.11) | No, too easy (as before) |
| 007 | intro | 95 (100) | 100 | 100 | 26.09 | Yes (at cap, as before) |
| 008 | easy | 85-90 (95) | 91.8 | 91.8 | 9.44 | Yes |
| 009 | easy | 85-90 (95) | 100 | 100 | 16.36 | No, too easy (as before) |
| 010 | intro | 95 (100) | 100 | 100 | 28.52 | Yes (at cap, as before) |
| 011 | easy (Hoof Tap debut) | 85-90 (95) | 75.0 | 76.2 | 4.19 | No, too hard for the bot (accepted: bot has no Hoof Tap) |
| 012 | medium | 60-70 (75) | 90.6 | 90.6 | 7.62 | No, too easy (to be redesigned) |
| 013 | intro | 95 (100) | 100 | 100 | 28.08 | Yes (at cap, as before) |
| 014 | easy | 85-90 (95) | 97.4 | 97.8 | 9.13 | No, +2.8 over cap (accepted, within noise) |
| 015 | hard | 35-45 (50) | 96.8 (3 goals) | 97.6 | 9.09 | No, far too easy |

## Levels that drop out of their band because of the Orb change
**None.** Every level is inside or outside its band exactly as before; the largest move is +1.2 points (level 11, 75.0 -> 76.2, still 9 points under the band) and the largest moves-left change is +0.5 (level 6). All differences are inside the roughly +-4 point noise of 500 runs. The Orb change did not make any level easier or harder in a way that matters to the bot.

## Notes on the earlier decisions
- 11: 76.2% vs 85-90, still under the band; accepted by the owner (the bot does not use Hoof Tap). Unchanged.
- 12: 90.6% vs 60-70, identical to before; redesign is still pending.
- 14: 97.8% vs 95 cap; accepted by the owner, still within noise of the cap.
- 15: level 15 now has a 4th goal (provisional bot target 75-85). The bot wins 97.6%, 12-22 points above that target and about 47 above the hard band (35-45). I have no earlier bot run for the 4-goal version to compare with (the last recorded one, 96.8%, was the 3-goal layout), so I cannot say whether the 4th goal changed anything. Needs a designer or owner decision. Not touched.

## Bot problems
- No overflow, no errors, no timeouts in any of the 10 runs.
- Run time per level (500 runs, one at a time; the machine was busy): L6 250 s, L7 70 s, L8 188 s, L9 142 s, L10 22 s, L11 280 s, L12 153 s, L13 28 s, L14 102 s, L15 287 s. Longest: level 15 (287 s), then level 11 (280 s). Total about 25 min.
- Small housekeeping: the bot writes `reports/balance/level_0NN_bot.json` into the main folder; I moved the 10 files into `reports/balance/round8_post_orb/`.

## Playtest list (owner)
Unchanged from earlier reports: intro 7, 10, 13; Orb tutorial 6; Hoof Tap debut 11; hard 15 (bot 97.6%, confirm whether humans find it hard at all). No finale levels in this range. No level was tweaked, so nothing is on the list for passing after tweaks.
