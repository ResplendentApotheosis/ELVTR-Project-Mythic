# Dew option B (real implementation) vs the experiment

> **UNCALIBRATED bot. No calibration offset applied. No level, rule or code was edited and no tweaks were made.**
> Branch `build/dew-option-b`. 500 runs per level, seed 1, one level per call. Raw results: `reports/balance/dew_option_b_real/level_NNN_bot.json`.
> A and experiment-B numbers come from `reports/balance/experiment_dew_start_cell.md` (the raw A/B JSON is only on branch `experiment/dew-start-cell`, so I used the report's tables).

## Summary for the owner (plain English)

- "A" = old dew rule. "Experiment B" = the throwaway test of the new rule. "Real B" = the new rule as now built in the game code.
- Real B matches experiment B almost exactly. Win rates are identical on 6 of 7 levels. Level 38 differs by 0.2 points (60.4 to 60.6), which is 1 game in 500, so it is noise.
- Compared with A, only level 38 moved in a way you can see (-6.6 points). The others moved by 1 point or less, which is noise.
- Level 38 is still the only level near its band: 60.6% against 60-70%. It is inside the band but only 0.6 points above the bottom edge, and 500 games give about +/-4 points of noise.
- Every other level is above its band. That is expected, because the bot is uncalibrated and plays far better than people.
- No level is at 0%. Nothing looks unwinnable.

## Table (bot %, uncalibrated)

| Level | Tier | Band | A win % | Exp. B win % | Real B win % | Real B minus exp. B | Real B minus A | Real B vs band |
|---|---|---|---|---|---|---|---|---|
| 4 | intro | 95 | 100.0 | 100.0 | 100.0 | 0.0 | 0.0 | above (+5) |
| 5 | easy | 85-90 | 98.4 | 97.4 | 97.4 | 0.0 | -1.0 | above (+7.4) |
| 6 | easy | 85-90 | 100.0 | 100.0 | 100.0 | 0.0 | 0.0 | above (+10) |
| 12 | medium | 60-70 | 95.6 | 95.6 | 95.6 | 0.0 | 0.0 | above (+25.6) |
| 30 | hard | 35-45 | 92.6 | 93.2 | 93.2 | 0.0 | +0.6 | above (+48.2) |
| 38 | medium | 60-70 | 67.2 | 60.4 | 60.6 | +0.2 | **-6.6** | inside, bottom edge |
| 40 | hard | 35-45 | 99.6 | 99.4 | 99.4 | 0.0 | -0.2 | above (+54.4) |

Bands are from `levels_1_100_plan.csv` (read only), as quoted in the experiment report.

## Per level: wins, average moves left on wins

| Level | Real B wins / runs | Avg moves left on wins: A | Exp. B | Real B | Real B minus exp. B | Avg goal progress on fails (real B) |
|---|---|---|---|---|---|---|
| 4 | 500 / 500 | 14.99 | 15.07 | 15.07 | 0.00 | no fails |
| 5 | 487 / 500 | 7.57 | 7.47 | 7.47 | 0.00 | 0.98 |
| 6 | 500 / 500 | 14.96 | 14.66 | 14.66 | 0.00 | no fails |
| 12 | 478 / 500 | 7.45 | 7.19 | 7.17 | -0.02 | 0.97 |
| 30 | 466 / 500 | 7.76 | 7.61 | 7.64 | +0.03 | 0.98 |
| 38 | 303 / 500 | 4.69 | 4.20 | 4.25 | +0.05 | 0.97 |
| 40 | 497 / 500 | 8.33 | 8.43 | 8.47 | +0.04 | 0.99 |

"Goal progress on fails" is the share of goals done in lost games (1.0 = all). The experiment report did not give this number, so there is no comparison. Lost games are nearly finished (97-99%).

## Which levels moved

- Versus experiment B: none beyond noise. The "either swapped cell now counts" change for combos and the chain-timing differences did not show in win rates at 500 games. Level 5 has the same 487 wins as experiment B, and levels 4, 6, 12, 30 and 40 match to the decimal on win rate. Average moves left shifted by at most 0.05, so games are not quite identical (level 12 and 30 show a tiny change), but nothing a player would notice.
- Versus A: only level 38 (-6.6 points, 33 more lost games). Level 5 is -1.0 (6 more lost games) and is noise.
- Moved out of band: none. Level 38 was inside its band under A, and is still inside (just) under real B. All other levels were above band under A and still are.

## Level 38 (the one near its band)

- A 67.2%, experiment B 60.4%, real B 60.6%. Band 60-70%.
- Real B is 0.6 points above the bottom of the band. With about +/-4 points of noise, a true rate under 60% cannot be ruled out. The bot is uncalibrated, so this does not say what people will do.
- Average moves left on wins is 4.25 of 24, which is tight. This is the same as in the experiment.

## Odd things

- Level 38 has 24 moves in `levels/level_038.json`. The experiment report's table says 22 for 38, and says 26 for level 12, which matches the file. Level 30 has 27 in the file and the report says 25. The experiment's move column appears to come from the plan CSV, not from the level files. I did not check the CSV. I changed nothing.
- The standard output only prints win percent, average moves left on wins and average goal progress on fails. It gives no failure causes per goal, and the JSON has only per-run `won`, `goal_progress`, `moves_left` and `moves_used`. So I can't say whether dew is still the unfinished goal in lost games. Experiment B found it was in every lost game.
- Nothing is at 0%, and no level looks unwinnable.

## Not done

No calibration offset, no pass or fail verdict, no tweaks, no rule recommendation.
