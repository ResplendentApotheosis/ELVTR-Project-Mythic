# Dew rule rerun, 2026-12-04 (levels 4, 5, 6, 8, 12)

Why: specials, combos and boosters now spread dew one step only from cells that had dew before they fired (GDD rows 31, 46, 118, 120). Level 8 got a Rocket + Rocket tutorial, level 12 a Rocket + Firecracker tutorial.
Method: validator, then bot 500 runs, seed 1. UNCALIBRATED (no tools/level_bot/calibration.json, offset 0), so est. human = bot %. Raw data: reports/balance/round10_dew/.

| Level | Tier | Before bot % (moves left) | After bot % (moves left) | Band | Result | Change |
|---|---|---|---|---|---|---|
| 004 | intro | 100 | 100 (24.66) | 95 (cap 100) | PASS at cap | none |
| 005 | easy | 100 | 100 (12.61) | 85-90 (cap 95) | FAIL too easy | none possible (moves 26 = plan-2, goal 70 = validator cap) |
| 006 | easy | 100 (18.63) | 100 (16.89) | 85-90 (cap 95) | FAIL too easy | none possible (moves at floor, goal 62 = 90% cap) |
| 008 | easy | 91.8 (9.44) | 97.2 (11.96) | 85-90 (cap 95) | FAIL, +2 over cap (within noise) | none possible (see below) |
| 012 | medium | 99.2 as redesigned (11.18), earlier file 90.6 | 99.8 (11.64) | 60-70 (cap 75), owner aim 65-75 | FAIL too easy (+25 over cap) | trial moves 26->24, dew 55->58: 99.0 (8.14); reverted |

Before-figures: levels_001-005.md, levels_006-015_post_orb_rerun_2026-12-03.md, levels_011-015.md. Level 4 and 5 had no moves-left figure in the old reports; 005 was 13.5 on the older 74-cell version.

## Findings
- Validator passes on all five.
- The one-step rule did not make dew levels harder in practice. 4, 5, 6 stay at 100%, so the bot still wins them with matches alone. Moves left fell on 6 (18.63 to 16.89), which is the only visible effect.
- Level 8: the pinned Rocket pair raised the rate (91.8 to 97.2, about 2 points over cap, inside the +-4 noise). No tweak: moves are already plan-2 (the floor), and raising the goals fails the validator ("goal OB03 count 31 but 26 placed", same for OB02). Goals can only go up if the layout gets more brambles and moss, which is the designer's job.
- Level 12: even the maximum tweak (24 moves, dew 58 = validator cap, 90% of 65 cells) gives 99.0%. Bounded tweaks cannot close a 25-point gap, so I reverted the file to the designer's version (26 moves, dew 55, seed at (5,5)); validator passes on it. Notes in the file are unchanged.

## Back to level-designer
- 012: bot ~99-100% against a 65-75% aim. Try removing the (5,5) seed first, as the designer suggested (layout change, not mine to make). If still above 75, more dew-blocking or tighter geometry is needed, since the left half is not gating the bot enough.
- 008: add brambles and moss (layout) if you want the goals nearer plan (OB02 x31); that lets balance raise goals. Or accept 97% as noise-level over the cap.
- 005 and 006: still 100%, unchanged from earlier rounds; they need layout changes (more cells or tougher geometry), not tweaks. 006 goal 62 is already above plan+20% (53) from the earlier redesign.
- 004: fine.

## Needs you (playtest)
- 004 (intro), 008 (new Rocket + Rocket tutorial, bot 97%), 012 (new Rocket + Firecracker tutorial, medium, likely far too easy). Also 005 and 006 if you want a human check on the 100% bot result.
- No level was changed by this round (012 trial reverted); all five files are as the designer left them.

## Note
The bot takes about 5 to 10 minutes per level for 500 runs on this machine, and the runs overwrite reports/balance/level_NNN_bot.json.
