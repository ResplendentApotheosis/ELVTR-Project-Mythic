# Colourless specials rerun, 2026-12-05 (levels 1-25)

Why: OQ-131 (5 Dec 2026): Rockets, Firecrackers and Cranes have no colour and are never part of a match; they fire only when swapped, tapped or hit.
Method: validator (all 25 PASS), then bot 500 runs, seed 1. UNCALIBRATED (offset 0), so est. human = bot %. Bot is a ceiling and can-it-be-won check. No levels were tweaked. Raw data: reports/balance/round13_colourless/.
Before = most recent report per level (levels_001-010_round5, post_orb_rerun_2026-12-03, dew_rule_rerun_2026-12-04, levels_016-020, levels_021-025).

| Level | Tier | Before % | After % | Change | Moves left (before > after) | Verdict |
|---|---|---|---|---|---|---|
| 001 | intro | 100 | 34.0 | -66.0 | 23.07 > 18.5 | FLAG: near-unwinnable for the bot |
| 002 | easy | 99.8 | 93.2 | -6.6 | 13.08 > 8.68 | harder, now within cap |
| 003 | easy | 99.8 | 98.8 | -1.0 | 14.76 > 11.96 | noise |
| 004 | intro | 100 | 100 | 0 | 24.66 > 23.47 | same |
| 005 | easy | 100 | 100 | 0 | 12.61 > 10.89 | same |
| 006 | easy | 100 | 100 | 0 | 16.89 > 15.31 | same |
| 007 | intro | 100 | 100 | 0 | 26.09 > 25.84 | same |
| 008 | easy | 97.2 | 94.2 | -3.0 | 11.96 > 11.46 | watch: tutorial still winnable |
| 009 | easy | 100 | 100 | 0 | 16.36 > 15.56 | same |
| 010 | intro | 100 | 100 | 0 | 28.52 > 28.52 | same |
| 011 | easy | 76.2 | 62.0 | -14.2 | 4.19 > 3.18 | just under flag line; was already too hard for the bot |
| 012 | medium | 99.8 | 99.8 | 0 | 11.64 > 10.33 | watch: no effect on rate |
| 013 | intro | 100 | 100 | 0 | 28.08 > 28.06 | same |
| 014 | easy | 97.8 | 93.6 | -4.2 | 9.13 > 8.31 | noise-level |
| 015 | hard | 97.6 | 94.4 | -3.2 | 9.09 > 7.57 | noise-level |
| 016-018 | easy/intro/easy | 100 | 100 | 0 | 21.16/22.52/18.56 > 20.74/22.11/17.83 | same |
| 019 | medium | 89.6 | 81.0 | -8.6 | 6.13 > 4.72 | harder, still winnable |
| 020 | hard | 100 | 99.8 | -0.2 | 13.58 > 12.24 | same |
| 021-023 | easy/intro/easy | 100 | 100 | 0 | 20.73/23.43/12.19 > 19.86/22.80/10.57 | same |
| 024 | medium | 64.2 | 42.0 | -22.2 | 4.20 > 3.42 | FLAG: drop over 15 |
| 025 | finale | 100 | 99.6 | -0.4 | 13.35 > 11.78 | same |

## Flagged (back to level-designer / owner, no edits made)
- 001: 100 > 34. Intro with 30 moves, 17 brambles in the bottom two rows. Biggest drop; likely the bot's 4-match specials no longer join matches, or the tutorial relies on matching through specials. Needs a look by godot-engineer (is this expected?) and a human playtest.
- 024: 64.2 > 42.0 (-22). Medium, now under its 60-70 band.
- 011: -14.2, borderline (62%, bot has no Hoof Tap).
- 008: 94.2%, still winnable; the pinned Rocket pair works.
- 012: 99.8%, unchanged. The dew seed under the pinned Rocket does not make it harder.
- Moves left fell on almost every level (1 to 4 fewer), so specials are slightly less useful for the bot.
