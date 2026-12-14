# Specials review rerun, 13 Dec 2026 (balance-analyst, report only)

Why: owner rule changes of 13 Dec 2026 (OQ-158 to OQ-167): Firecracker = one blast, Crane + Crane is a combo, dew spreads to every cell a special covers, specials on a lantern shrine fill a colour.
Method: validator, then bot 500 runs, seed 1, on every qualifying level. No level file was changed. UNCALIBRATED: `tools/level_bot/calibration.json` does not exist, so offset 0 and est. human = bot %.
BEFORE = fresh run from a temporary worktree of `main` (02b9991, removed afterwards). AFTER = worktree `build/specials-review` (same base commit plus the uncommitted specials changes). Same bot, seed and run count both sides. I did not reuse the older reports because they predate later bot changes (for example 011 was 62.0 in the 5 Dec report, 64.4 in today's BEFORE run). Raw data: `reports/balance/specials_review_13dec2026/{before,after}/`.
Levels 36-40 are NOT in this worktree (they live on branch `build/levels-36-40`), so they were not run. They need the same rerun there.

## How levels were chosen
Scanned every `levels/level_NNN.json` (35 files) for: OB04 dew (goal `OB04` or underlay seeds), OB05 lantern shrine objects, `fixed_tiles` with `firecracker` or `crane`, and `tutorial.teach` of firecracker / crane / rocket_firecracker.
- Dew (OB04): 4, 5, 6, 12, 30.
- Lantern shrine (OB05): 10, 11, 12, 16, 20, 24, 25, 27, 32, 35.
- Firecracker pinned or taught: 12 (pinned Firecracker + Rocket), 3 (teaches Firecracker).
- Included only because the rules can show up by normal play: 2 (Rocket tutorial, no Firecracker or dew pinned) and 5 (teaches Crane, so Crane + Crane is relevant; it is also a dew level). No level pins a Crane. No level spawns specials by a `spawn` rule.
- Not run: every other level (1, 7-9, 13-15, 17-19, 21-23, 26, 28, 29, 31, 33, 34). They have no dew or shrine and no pinned Firecracker or Crane; a Firecracker or Crane can still appear there from any L/T or 2x2 match, but that is true of every level, so I treated it as out of scope. Say so if you want all 35 run.

## Validator
All 16 PASS. No failures.

## Results (bot % = est. human %, offset 0)
Bands: intro 95 (cap 100), easy 85-90 (cap 95), medium 60-70 (cap 75), hard 35-45 (cap 50), finale 25-35 (cap 40). "Cap" = top + 5.

| Level | Tier | Band | Before % | After % | Moves left on win (before > after) | In band before | In band after |
|---|---|---|---|---|---|---|---|
| 002 | easy | 85-90 | 93.2 | 93.4 | 8.68 > 8.65 | yes | yes |
| 003 | easy | 85-90 | 98.8 | 98.8 | 11.96 > 11.35 | no (too easy) | no (too easy) |
| 004 | intro | 95 | 100 | 100 | 23.47 > 23.89 | yes | yes |
| 005 | easy | 85-90 | 100 | 100 | 10.99 > 12.20 | no (too easy) | no (too easy) |
| 006 | easy | 85-90 | 100 | 100 | 15.39 > 16.82 | no (too easy) | no (too easy) |
| 010 | intro | 95 | 100 | 100 | 28.52 > 28.53 | yes | yes |
| 011 | easy | 85-90 | 64.4 | 62.8 | 3.06 > 3.16 | no (too hard) | no (too hard) |
| 012 | medium | 60-70 | 99.8 | 100 | 10.34 > 18.60 | no (too easy) | no (too easy) |
| 016 | easy | 85-90 | 100 | 100 | 20.80 > 20.85 | no (too easy) | no (too easy) |
| 020 | hard | 35-45 | 99.8 | 100 | 12.29 > 12.11 | no (too easy) | no (too easy) |
| 024 | medium | 60-70 | 42.8 | 43.4 | 3.41 > 3.02 | no (too hard) | no (too hard) |
| 025 | finale | 25-35 | 99.8 | 99.8 | 11.76 > 11.31 | no (too easy) | no (too easy) |
| 027 | easy | 85-90 | 100 | 100 | 16.56 > 16.59 | no (too easy) | no (too easy) |
| 030 | hard | 35-45 | 92.0 | 92.2 | 7.07 > 6.89 | no (too easy) | no (too easy) |
| 032 | easy | 85-90 | 97.8 | 96.8 | 12.87 > 12.86 | no (over cap by 2.8) | no (over cap by 1.8) |
| 035 | hard | 35-45 | 100 | 100 | 14.36 > 14.01 | no (too easy) | no (too easy) |

Win-rate noise is about +-4 points, so none of the win-rate changes (all within 2 points) is real.

## Moved OUT of band
None.
## Moved INTO band
None.
Only 002, 004 and 010 are in band, before and after. The other 13 were already out of band before the rule change (too easy for the bot on 3, 5, 6, 12, 16, 20, 25, 27, 30, 32, 35; too hard on 11 and 24). These are old findings, not caused by this change. Level 5 and 6 and 12 were already known (see `dew_rule_rerun_2026-12-04.md`). Bot is a ceiling for skilled play, so "too easy" is partly expected on hard and finale tiers until the calibration offset exists.

## Where the new rules did show up (moves left, not win rate)
- 012 (Rocket + Firecracker tutorial, dew + shrine): moves left 10.3 > 18.6, the one big effect. With a single Firecracker blast and dew spreading to every special-covered cell, the pinned pair clears the dew goal much faster. Already 99.8% before, so it is now even further from the 60-70 medium band.
- 005 and 006 (dew): +1.2 and +1.4 moves left. Slightly easier, still 100%.
- 003 (Firecracker tutorial): -0.6 moves left; 024: -0.4 (already very tight at 3 moves); 025: -0.45. Small, within run-to-run noise.

## Needs you (playtest priority)
1. **012** (medium, taught combo): biggest behaviour change (+8 moves left) and furthest above its band (about 25 points over the cap). Playtest the Rocket + Firecracker swap and see whether the dew goal feels trivial now.
2. **003** (Firecracker tutorial): the rule it teaches changed (one blast). Check the tutorial text and hint still match what happens, and that it still reads as the right difficulty (98.8%).
3. **024** (medium, shrines) and **011** (easy, shrine): both too hard for the bot (42.8 / 62.8%) with only 3 moves left on wins; the shrine-colour rule did not rescue them. A human will likely fail both. These need level-designer attention regardless.
4. **030 and 035 (hard), 020 (hard), 025 (finale)**: shrine or dew levels the bot wins 92-100% against a 35-45% / 25-35% band. Rule change is not the cause, but they are the tier levels the owner must play anyway.
5. **005** (Crane tutorial, dew) for Crane + Crane and dew spread in practice.
6. Intros 004 and 010 (in band, effectively unchanged): normal intro playtest only.
7. Levels 36-40: not run here. Rerun on `build/levels-36-40`, especially any with OB04, OB05 or Firecrackers.

No file in `levels/` was touched; existing reports were not overwritten (the bot wrote to a scratch folder, then copied into the new raw-data folder).
