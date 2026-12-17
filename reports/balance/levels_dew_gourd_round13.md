# Balance round 13: dew levels after water-gourd / whole-board dew rewrite (17 Dec 2026)

Bot: 500 runs, seed 1, UNCALIBRATED (no offset applied; the bot rate is a ceiling and a can-it-be-won check, not a human estimate). Raw data: `reports/balance/round13_gourd_dew/level_NNN_bot.json`.
Note: `--levels` only takes one number or a range (e.g. `4-6`), not a list, so each level was run separately.

| Level | Tier | Band (plan) | Bot win % before | Bot win % after | Avg moves left (wins) | Tweaks |
|---|---|---|---|---|---|---|
| 004 | intro | 95% | n/a (failed IR-68 at 34 moves, not botted) | 100.0 (500/500) | 15.2 | moves 34 -> 32 (IR-68, plan 30 +-2) |
| 005 | easy | 85-90% | 98.6 (493/500) | same, no tweak | 8.0 | none |
| 006 | easy | 85-90% | 100.0 (500/500) | same, no tweak | 15.0 | none |
| 012 | medium | 60-70% | 97.0 (485/500) | same, no tweak | 7.6 | none |
| 030 | hard (fragment) | 35-45% | 96.2 (481/500) | same, no tweak | 8.2 | none |
| 038 | medium | 60-70% | 74.2 (371/500) | same, no tweak | 4.3 | none |
| 040 | hard (fragment) | 35-45% | 99.4 (497/500) | same, no tweak | 8.6 | none |

No re-run was needed: the only tweak (level 4 moves) was made before the first bot run, so the table shows one run each. All 7 validate (PASS; level 4 re-checked after the moves change).

## Answers to the specific checks
1. Can each level be won? Yes, all seven, with 74-100% bot win rates.
2. Levels 5 and 6 (pinned Rocket swapped the wrong way): the bot wins 98.6% and 100%, so the gourds do open in practice. A bot that never opened the gourds would score about 0%. The 7 losses on level 5 all end at about 98% goal progress (just short of the last dew cells), not stuck. Level 5 wins leave only 8 moves on average, against 15 on level 6, so level 5 is the tighter of the two. I could not measure per-run whether the Rocket was swapped the wrong way; the bot's results file doesn't record it. A human who swaps it wrong is the risk to playtest.
3. Levels 12, 30, 38, 40: other goals stay clearable (97%, 96%, 74%, 99%). Fails end at about 97-98% progress, so no goal is blocked.

## Reading the numbers
- Everything except level 38 is far above its band. That is expected from an uncalibrated bot (it plays perfectly with no hesitation) and, for dew levels, from the whole-board dew goal being easy for a bot. Hard levels 30 and 40 at 96-99% say nothing about a human 35-45%.
- Level 38 (74% bot, medium 60-70%) is the only one near its band, and it will likely be harder for humans.
- I applied no more tweaks. Tightening moves by 2 would move these rates by a few points, not 50, so it would be chasing the band. Dew counts are fixed and untouched.

## Owner playtest list
- 004 (intro, new gourd and Rocket hint)
- 030 (hard, fragment)
- 040 (hard, fragment)
- 005 and 006 (the wrong-way Rocket swap; check the gourds still open and the level feels easy-tier)
- 012 and 038 (first levels with gourd plus other goals; 38 is the tightest at 4 moves left)
- Level 4 only passed validation after the tweak (moves 34 -> 32).

## Next step
Use the human results on 30 and 40 for the second hard-level calibration. If humans find 5, 30 or 40 too easy, tighten moves by up to 2 on a later round.
