# Experiment: dew from the special's starting cell (option B) vs today's rule (option A)

> **EXPERIMENT, not a level change. The bot is UNCALIBRATED (no calibration offset applied). No level file, rule or code was edited.**
> Branch `experiment/dew-start-cell` (throwaway). 500 runs per level, seed 1, `--dew-stats`.
> Raw results (one `level_NNN_bot.json` per level and option) and the experiment code are only on the branch `experiment/dew-start-cell` (not merged). Only this report is in `main`.

## Summary for the owner (plain English)

- **A** = today's rule: if a special (rocket, firecracker, crane, orb), a combo or a booster clears a piece sitting on a dew cell, it gives dew to every cell it touches.
- **B** = the proposed rule: it gives dew only if the cell where it *starts* already has dew.
- On six of the seven levels the bot wins about as often under B as under A. The differences (up to 1 point) are inside the noise of 500 games.
- **Level 38 is the exception**: the bot drops from 67.2% to 60.4% (-6.8 points). Level 38 is a medium level (band 60-70%), so B puts the bot at the bottom edge of the band. Every extra loss on level 38 was a game where the dew goal was left unfinished.
- The bot never plans to put a special on a dew cell, so B probably looks worse here than it would for a human who does (details below). My rough guess is that a human would lose only about 1-4 points on level 38 and under 1 point elsewhere. That is a guess, not a measurement.
- Odd but important: the bot is uncalibrated and wins far too often on the hard levels (30: 92.6%, 40: 99.6% against bands of 35-45%). So these numbers show the *direction and size of the change*, not real win rates for people. Level 38 is the only level where the rule change was big enough to see.
- The engineer's 20-run sanity check (B 184 vs A 164 dew-giving firings) was **noise**. With 500 runs B is slightly *lower* (9.14 vs 9.20 per game on level 4).

## Setup notes

- Env var check: `ZF_DEW_START_ONLY` is set on the bot's command and the parent starts each level as a child Godot process (`--jobs 5` with a single level is still one child process, so 500 runs ran in one process). The children inherit the variable: B results differ from A on every level, which could not happen otherwise. I kept `--jobs 5` as instructed.
- One level per call, as asked. Level 4 under A ran alone first; the other 13 runs were started in parallel to save time. The bot is deterministic for a seed, so order does not change results.
- Each 500-run level took roughly 5-20 minutes on this PC.
- "Noise" below: with 500 games, a win rate near 65% moves by about +/-2 points (one standard error) for each setting, so a difference of about 3 points between A and B is only 1 sigma. A game is not a matched pair between A and B (once the rule changes, the game goes down a different path), so I treat A and B as two independent samples.

## Tier band for each level (from `levels_1_100_plan.csv`, read only)

| Level | Tier | Goals | Moves | Band |
|---|---|---|---|---|
| 4 | intro | OB04 x all | 30 | 95% |
| 5 | easy | OB04 x all | 28 | 85-90% |
| 6 | easy | OB04 x all | 28 | 85-90% |
| 12 | medium | OB05 x1; OB04 x all | 26 | 60-70% |
| 30 | hard | OB10 x33; OB07 x28; OB04 x all | 25 | 35-45% (plan CSV says "hard"; fragment level) |
| 38 | medium | OB10 x36; OB05 x1; OB04 x all | 22 | 60-70% |
| 40 | hard | OB07 x30; OB08 x25; OB06 x2; OB04 x all | 25 | 35-45% |

## Summary table (bot %, uncalibrated)

| Level | Tier / band | A win % | B win % | B minus A | A vs band | B vs band |
|---|---|---|---|---|---|---|
| 4 | intro 95 | 100.0 | 100.0 | 0.0 | above (+5) | above (+5) |
| 5 | easy 85-90 | 98.4 | 97.4 | -1.0 | above (+8.4) | above (+7.4) |
| 6 | easy 85-90 | 100.0 | 100.0 | 0.0 | above (+10) | above (+10) |
| 12 | medium 60-70 | 95.6 | 95.6 | 0.0 | above (+25.6) | above (+25.6) |
| 30 | hard 35-45 | 92.6 | 93.2 | +0.6 | above (+47.6) | above (+48.2) |
| 38 | medium 60-70 | 67.2 | 60.4 | **-6.8** | inside | inside, at the bottom edge |
| 40 | hard 35-45 | 99.6 | 99.4 | -0.2 | above (+54.6) | above (+54.4) |

Only level 38 is inside its band under either rule, so it is the only level where "does B keep the level in its band" can be read off the bot at all. For the others the bot is far too strong (uncalibrated) and B's change is invisible.

## Per-level tables

"Lost games" = games the bot did not win. A lost game can be in both columns (dew goal AND another goal unfinished), so the two counts can add up to more than the lost games. "Firing" = one special, combo or booster going off. "Gave dew" = it created dew on at least one cell; "gave none" = it gave no new dew (it started and covered cells with no dew, or the cells it touched already had dew).

| Level 4 (intro) | A | B | B minus A |
|---|---|---|---|
| Win % | 100.0 | 100.0 | 0.0 |
| Avg moves left on wins | 14.99 | 15.07 | +0.08 |
| Lost games | 0 | 0 | 0 |
| Lost, dew goal unfinished | 0 (-) | 0 (-) | 0 |
| Lost, other goal unfinished | 0 (-) | 0 (-) | 0 |
| Firings that gave dew (total / per game) | 4598 / 9.20 | 4569 / 9.14 | -29 / -0.06 |
| Firings that gave none (total / per game) | 2415 / 4.83 | 2492 / 4.98 | +77 / +0.15 |

| Level 5 (easy) | A | B | B minus A |
|---|---|---|---|
| Win % | 98.4 | 97.4 | -1.0 |
| Avg moves left on wins | 7.57 | 7.47 | -0.10 |
| Lost games | 8 | 13 | +5 |
| Lost, dew goal unfinished | 8 (100% of lost) | 13 (100%) | +5 |
| Lost, other goal unfinished | 0 (0%) | 0 (0%) | 0 |
| Firings that gave dew (total / per game) | 5100 / 10.20 | 5078 / 10.16 | -22 / -0.04 |
| Firings that gave none (total / per game) | 1719 / 3.44 | 1761 / 3.52 | +42 / +0.08 |

| Level 6 (easy) | A | B | B minus A |
|---|---|---|---|
| Win % | 100.0 | 100.0 | 0.0 |
| Avg moves left on wins | 14.96 | 14.66 | -0.30 |
| Lost games | 0 | 0 | 0 |
| Lost, dew goal unfinished | 0 (-) | 0 (-) | 0 |
| Lost, other goal unfinished | 0 (-) | 0 (-) | 0 |
| Firings that gave dew (total / per game) | 3957 / 7.91 | 3977 / 7.95 | +20 / +0.04 |
| Firings that gave none (total / per game) | 1904 / 3.81 | 2046 / 4.09 | +142 / +0.28 |

| Level 12 (medium) | A | B | B minus A |
|---|---|---|---|
| Win % | 95.6 | 95.6 | 0.0 |
| Avg moves left on wins | 7.45 | 7.19 | -0.26 |
| Lost games | 22 | 22 | 0 |
| Lost, dew goal unfinished | 22 (100%) | 22 (100%) | 0 |
| Lost, other goal unfinished | 0 (0%) | 0 (0%) | 0 |
| Firings that gave dew (total / per game) | 4252 / 8.50 | 4226 / 8.45 | -26 / -0.05 |
| Firings that gave none (total / per game) | 1451 / 2.90 | 1536 / 3.07 | +85 / +0.17 |

| Level 30 (hard, fragment) | A | B | B minus A |
|---|---|---|---|
| Win % | 92.6 | 93.2 | +0.6 |
| Avg moves left on wins | 7.76 | 7.61 | -0.15 |
| Lost games | 37 | 34 | -3 |
| Lost, dew goal unfinished | 37 (100%) | 34 (100%) | -3 |
| Lost, other goal unfinished | 34 (92%) | 32 (94%) | -2 |
| Firings that gave dew (total / per game) | 5356 / 10.71 | 5295 / 10.59 | -61 / -0.12 |
| Firings that gave none (total / per game) | 3449 / 6.90 | 3657 / 7.31 | +208 / +0.41 |

| Level 38 (medium) | A | B | B minus A |
|---|---|---|---|
| Win % | 67.2 | 60.4 | **-6.8** |
| Avg moves left on wins | 4.69 | 4.20 | -0.49 |
| Lost games | 164 | 198 | +34 |
| Lost, dew goal unfinished | 164 (100%) | 198 (100%) | +34 |
| Lost, other goal unfinished | 53 (32%) | 67 (34%) | +14 |
| Firings that gave dew (total / per game) | 4059 / 8.12 | 4011 / 8.02 | -48 / -0.10 |
| Firings that gave none (total / per game) | 1767 / 3.53 | 2016 / 4.03 | +249 / +0.50 |

| Level 40 (hard) | A | B | B minus A |
|---|---|---|---|
| Win % | 99.6 | 99.4 | -0.2 |
| Avg moves left on wins | 8.33 | 8.43 | +0.10 |
| Lost games | 2 | 3 | +1 |
| Lost, dew goal unfinished | 2 (100%) | 3 (100%) | +1 |
| Lost, other goal unfinished | 0 (0%) | 0 (0%) | 0 |
| Firings that gave dew (total / per game) | 4360 / 8.72 | 4250 / 8.50 | -110 / -0.22 |
| Firings that gave none (total / per game) | 3085 / 6.17 | 3183 / 6.37 | +98 / +0.20 |

Levels 4, 6: no lost games, so shares are not defined. The dew goal is the unfinished goal in every lost game on every level, under both rules; in levels 30 and 38 other goals are also unfinished in a third to nine tenths of lost games, so dew is the last thing to finish, not the only thing.

## Check: the engineer's 20-run result (B 184 vs A 164 dew-giving firings on level 4)

- Using the first 20 games in the 500-run files I get exactly 164 (A) and 184 (B), so the engineer's numbers are reproduced.
- Over all 500 games it reverses: A 9.20 per game, B 9.14 per game (4598 vs 4569 firings). The spread per game is about 2.15 firings, so the average has an error of about 0.10, and the difference of 0.06 is nothing. In 20 games the sums have an error of about 14 firings each way, so a 20-firing gap is about 1.4 sigma, which is ordinary luck.
- So the 184-vs-164 gap is **not real**. It is not caused by longer games either: B's games on level 4 were slightly shorter (16.93 moves vs 17.01).
- What B does change, consistently on all seven levels: firings that give **no** dew go up (+0.08 to +0.50 per game, +3% to +14%), and firings that give dew go down by a much smaller amount (-1% to -2.5%, with a +0.5% exception on level 6). Rough reading: most of a special's dew in A was already coming from the cell it starts on, or from dew that is already there, so B takes away less than the rule sounds like. Also, "gave dew" only counts *new* dew, so a firing over cells that already have dew counts as "none" under both rules. That is why the "none" counts are large even under A.
- Total firings per game rise a bit in B on the harder levels (level 38: 11.65 to 12.05 per game; moves used 20.85 to 21.46). Losing games use all the moves, so more losses means more moves used and slightly more firings. That is a result of the extra losses, not a cause.

## The bot's blind spot

What I read in `tools/level_bot/bot_runner.gd` (`choose_move`, `_candidates`, `_try`, `_score`):

- Each turn the bot lists every legal move: every swap of two neighbouring pieces that makes a match, every swap that involves a special, and every tap on a special. It plays each one on a *copy* of the board with the real rules (so it does feel B's rule), and gives it a score: a finished goal 100000, a goal unit 1000, one hit on a goal (including a dew cell given) 200, creating a special the level has taught 100, a taught combo 100, each piece cleared 1, plus a little random noise (0 to 6). It plays the highest score.
- So it **does** see "this tap on a special gives dew to N cells" for the move in front of it, and picks among specials and swaps accordingly.
- It **does not** do any planning beyond the next move. It does not look at where a special will end up when it creates it (the 100 points for creating a special are the same on a dew cell or off it). It never moves a special on purpose to a dew cell, never saves a special for later, and never weighs "make this match so that the Rocket appears on dew". It does not know B exists except through the score of the move it is testing.
- Therefore under B, specials that land on non-dew cells become wasted for the dew goal, and a human would work around this. The B numbers are pessimistic.

**Rough estimate of how much of the drop is the blind spot (not a measurement):**

1. The drop that matters is level 38 (-6.8 points, +34 lost games, all with dew unfinished). The other levels moved by 1 point or less, which is within noise, so there is nothing to explain there.
2. B cut the specials' dew a little (level 38: -0.10 dew-giving firings per game) and added 0.50 "no dew" firings per game. So under B the bot lost roughly half a firing per game that used to be at least neutral and now gave nothing. That is 4% of its roughly 12 firings per game. A loss of 6.8 points from that is plausible because level 38 has 22 moves and the bot wins with only 4.7 moves to spare.
3. I could not measure how often a firing starts on dew (the bot does not record the starting cell). As a stand-in: because nearly all firings in A were counted as "gave dew" at the same rate as in B, most firings do start on or touch dew while dew exists. The extra "none" firings are likely late-game ones, when few dew cells remain and a starting cell is more likely to be bare.
4. A human who plays specials on purpose (puts the Rocket or Firecracker on a dew cell, saves a special until it sits on dew) can recover those firings. I guess a human gets back **about half to most** of the lost firings, so level 38 would lose about **1 to 4 points** instead of 6.8 and the other levels would stay within about 1 point. Some of the bot's loss may also be that one-move greed never sets up a good start cell, and some may be real (B really does make specials less useful when dew is nearly done).
5. Caveat: even a "half to most" recovery is a guess. The true figure could be lower (a human might not plan it either: most players will not) or higher. The way to measure it is to give the bot a rule: "prefer making specials on dew cells under B", or to have the owner play level 38 under B.

## Odd things worth knowing

- The uncalibrated bot is far above the band on every hard level (30: 92.6%, 40: 99.6%). Both are hard levels with bands of 35-45%. Past calibration offsets (see `tools/level_bot/calibration.json`, if present) would have to be roughly 50 points. These rounds show the *rule change effect* only; do not read them as level difficulty.
- On every level with any loss, every lost game left the dew goal unfinished. In this set the dew goal is always the last or the hardest goal for the bot (dew cells that are hard to reach or only reachable with a good special).
- Level 30 B is not worse than A (+0.6 points, inside the noise).
- Level 5: -1.0 point is 5 more lost games out of 500; inside the noise.
- A single parallel-run mishap: I accidentally started the first script twice (the earlier launch kept running after its tool call returned). I killed both before level 5 finished and re-ran every other level cleanly. Level 4 A is from the first, complete run (a deterministic bot, same seed, so identical to a re-run).

## Not done

- No calibration offset applied; no pass/fail verdict per level and no recommendation on the rule (the producer and owner decide). No tweaks were made to any level.
