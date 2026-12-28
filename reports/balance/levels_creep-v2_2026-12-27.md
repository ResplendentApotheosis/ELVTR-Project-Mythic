# Creep v2 balance pass, 27 Dec 2026 (levels 11, 16, 20, 21, 22, 23, 24)

**UNCALIBRATED**: tools/level_bot/calibration.json does not exist (offset 0), so est. human % = bot %. Bot: 500 runs, seed 1. Raw files: creep_v2_27dec/bot (as designed) and creep_v2_27dec/round1 (moves -2).

Validator: all 7 PASS. Levels 21 and 22 first failed ("not valid JSON"): a stray double quote inside designer_notes. I removed that one quote in each file (text only, no game data) and they then passed.

| Level | Tier | Before % (26 Dec) | After % | Band (max pass) | Result | Change |
|---|---|---|---|---|---|---|
| 011 | easy | 98.8 | 100.0 | 85-90 (95) | too easy | none kept |
| 016 | easy | 100.0 | 100.0 | 85-90 (95) | too easy | none kept |
| 020 | hard | 100.0 | 100.0 | 35-45 (50) | too easy | none kept |
| 021 | easy | 100.0 | 100.0 | 85-90 (95) | too easy | none kept |
| 022 | easy | 100.0 | 100.0 | 85-90 (95) | too easy | none kept |
| 023 | easy | 99.8 | 100.0 | 85-90 (95) | too easy | none kept |
| 024 | medium (kept easy per owner) | 72.6 | 99.6 | 60-70 (75) | too easy by the band; owner accepts | none |

## Tweak round 1 (tried, reverted)
Moves -2 on 11, 16, 20, 21, 22, 23 (the most the rules allow). Result: 11 99.8, 16 100, 20 100, 21 100, 22 100, 23 100. No movement; the bot still finishes with 11-22 moves spare. Goal counts cannot go up 20%: each goal already equals the number of cells on the board (and level 20 mummies were just cut on purpose). I put the moves back to the designer's values, so no file carries a balance tweak. Round 2 would have nothing left to change.

## Designer flags
- Level 20 mummies 22 to 16: bot 100% either way, no evidence the cut hurt. Hard load now 4 goals (6 pillars, 16 mummies, 1 cart, 10 goo).
- Level 22 intro to easy: ok on tier rule, bot 100% with 24 of 30 moves spare.
- Level 24: 99.6%, avg 11.8 moves left. Stays easy as the owner accepts.
- Level 11 lantern goal removed, 23 bramble goal dropped: both validate; no bot problem.

## Out of band, back to level-designer if the owner wants them harder
All seven are above the top of their band. Fixing needs layout, extra obstacles or fewer moves than 16-based limits permit, which is beyond bounded tweaks. As in the 26 Dec report, the bot clears nearly every level, so it is not a trustworthy difficulty gauge until calibrated; human playtests decide.

## Needs you (playtest)
Hard: 20. Intro: none in this set (22 is now easy). Also test 24 (changed most), 11 (Hoof Tap tutorial).
