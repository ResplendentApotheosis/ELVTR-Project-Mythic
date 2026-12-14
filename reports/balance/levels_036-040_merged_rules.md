# Balance report, levels 36-40, merged specials rules (UNCALIBRATED)

`tools/level_bot/calibration.json` does not exist, so offset = 0 and every number is UNCALIBRATED. The bot is a ceiling (a perfect-ish player), not a human estimate. Bot: 500 runs, seed 1 (same seed as the old-rules round in `levels_036-040.md`). Raw output: `reports/balance/levels_36_40_merged_rules/`. No level file was changed. Validator not re-run (producer ran it, all pass).

Merged rules in force: one Firecracker blast, Crane + Crane combo, whole-area dew, shrine colour fill.

Pass rule: bot rate (+0 offset) inside band, at most 5 points above its top.

| Level | Tier | Band | Old rules % | Now % | In band before / after | Avg moves left (win) old -> now | Notes |
|---|---|---|---|---|---|---|---|
| 036 | easy | 85-90 | 100.0 | 100.0 | no (+10) / no (+10) | 18.23 -> 17.94 | Feather Fan tutorial. Ring board (3x3 hole). Goal: 3 drop items (max 2 on board). No dew, no shrine. 24 moves |
| 037 | easy | 85-90 | 100.0 | 100.0 | no (+10) / no (+10) | 16.33 -> 16.13 | L-shape. Goal: 13 creepmoss (OB03). No dew, no shrine. 24 moves |
| 038 | medium | 60-70 | 82.8 | 86.0 | no (+12.8) / no (+16.0) | 5.05 -> 6.73 | Rat fragment on a drop item. Goals: fragment, 29 dew-layer (OB10), 60 healing dew (OB04). 4 shrine seeds + pre-laid dew. Pillar holes. 22 moves. Dew-heavy, so whole-area dew helps it most |
| 039 | medium | 60-70 | 61.6 | 59.4 | yes / yes (0.6 under, inside noise) | 3.94 -> 3.59 | Lanterns (OB08, 25) + 4 drop items. No dew, no shrine. 22 moves. Slightly harder now |
| 040 | hard | 35-45 | 100.0 | 100.0 | no (+55) / no (+55) | 13.28 -> 13.38 | Hard + Rat fragment (cocoon) + mini beat. Cocoons (OB07), lanterns (OB08), 60 dew, 4 shrine seeds. 25 moves. No drop items |

Numbers barely moved except 038 (+3.2 points, +1.7 moves left). 036, 037, 040 are 100% either way, and 039 moved about 2 points, within the +-4 noise.

## Levels outside their band (bot, uncalibrated)
- 036: +10 over the easy top (90); 5 over the allowed limit. 100% bot.
- 037: +10 over the easy top; same.
- 038: +16.0 over the medium top (70); was +12.8. Worsened.
- 040: +55 over the hard top (45). 100% bot, 13 of 25 moves left.
- 039: in band (59.4, 0.6 below the bottom, inside noise).

Caveat: a 100% bot on an easy level is expected, since the bot is a ceiling and there is no calibration file. The 036/037 flags are the least worrying. 040 and 038 are the real concern. I made no tweaks, since the task was measurement only. Tightening 040 by moves alone (-2) would not close a 55-point gap, so it needs level-designer (more cocoon hp or lantern layers). 038 could take moves 22 -> 20 (within my remit) but that is unlikely to move 86% to 75%, so it may also need layout or goal changes.

## Playtest first: level 040
It is the biggest gap from its band (+55), it is a hard level that carries a Rat fragment and a mini story beat, and the bot never lost in 500 runs with about half the moves unused. Only a human can tell whether it feels easy. If it does, send it back to level-designer. Next: 038 (bot rose to 86% and it is the first fragment-on-a-drop-item level, so check readability and difficulty), then 039 (borderline low, most likely too hard for humans; moves 22 -> 24 is the fix in my remit), then 036 as the Feather Fan tutorial (check that the fan button reads). 037 is lowest priority.
