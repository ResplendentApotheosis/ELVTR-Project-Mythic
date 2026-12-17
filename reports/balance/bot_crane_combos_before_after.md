# Bot Crane-combo teaching: before / after (levels 1-40)

Change measured: `tools/level_bot/bot_runner.gd` (uncommitted) adds `crane+rocket`, `crane+firecracker`, `crane+crane` to `COMBO_TAUGHT_AT` at level 5.
Setup: 500 runs per level, seed 1, same seeds before and after (run i uses seed 1+i, so the comparison is paired). BEFORE = file as in HEAD; AFTER = working-tree file.
**UNCALIBRATED**: `tools/level_bot/calibration.json` does not exist, so these are raw bot rates, not estimated human rates. Band check below compares the raw bot rate to the tier band (fail = below the band's bottom, or more than 5 points above its top; intro band is 95, so below 95 fails). Levels 41-50 do not exist yet. No levels were changed.

## Summary

- 11 of 40 levels moved: 8, 11, 14, 19, 24, 29, 30, 32, 33, 38, 39. The other 29 are identical (most are at 100% either way, or have no Crane + Rocket/Firecracker chance).
- Every move is upward (more wins). Biggest: 024 +4.8, 011 +4.4, 008 +2.0, 038 +1.8, 039 +1.8, 019 +1.6, 030 +1.4. The rest are +0.2 to +0.6.
- Newly out of band: **none**. One level came back in: 039 (59.4 -> 61.2, medium 60-70).
- Out of band both before and after (not caused by this change): 28 levels, listed in the table. Nearly all are "above top +5" (the bot wins 90-100%); only 001 (34.0, intro) and 011 (67.2, "easy") and 024 (48.2, medium) are too hard for the bot. Without calibration this says more about the bot than the levels; the owner should read it after the first calibration.
- Note: 011 and 024 are the only too-hard flags, and they are the two levels the change helped most.

## Per level

| Level | Tier | Band | Before % | After % | Delta | After status | Flag |
|---|---|---|---|---|---|---|---|
| 001 | intro | 95 | 34.0 | 34.0 | +0.0 | BELOW (too hard) | out before and after |
| 002 | easy | 85-90 | 93.4 | 93.4 | +0.0 | ok |  |
| 003 | easy | 85-90 | 98.8 | 98.8 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 004 | intro | 95 | 100.0 | 100.0 | +0.0 | ok |  |
| 005 | easy | 85-90 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 006 | easy | 85-90 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 007 | intro | 95 | 100.0 | 100.0 | +0.0 | ok |  |
| 008 | easy | 85-90 | 95.6 | 97.6 | +2.0 | ABOVE +5 (too easy) | out before and after |
| 009 | easy | 85-90 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 010 | intro | 95 | 100.0 | 100.0 | +0.0 | ok |  |
| 011 | easy | 85-90 | 62.8 | 67.2 | +4.4 | BELOW (too hard) | out before and after |
| 012 | medium | 60-70 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 013 | intro | 95 | 100.0 | 100.0 | +0.0 | ok |  |
| 014 | easy | 85-90 | 94.8 | 95.0 | +0.2 | ok |  |
| 015 | hard | 35-45 | 94.6 | 94.6 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 016 | easy | 85-90 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 017 | intro | 95 | 100.0 | 100.0 | +0.0 | ok |  |
| 018 | easy | 85-90 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 019 | medium | 60-70 | 79.4 | 81.0 | +1.6 | ABOVE +5 (too easy) | out before and after |
| 020 | hard | 35-45 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 021 | easy | 85-90 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 022 | intro | 95 | 100.0 | 100.0 | +0.0 | ok |  |
| 023 | easy | 85-90 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 024 | medium | 60-70 | 43.4 | 48.2 | +4.8 | BELOW (too hard) | out before and after |
| 025 | finale | 25-35 | 99.8 | 99.8 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 026 | easy | 85-90 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 027 | easy | 85-90 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 028 | intro | 95 | 100.0 | 100.0 | +0.0 | ok |  |
| 029 | easy | 85-90 | 99.6 | 99.8 | +0.2 | ABOVE +5 (too easy) | out before and after |
| 030 | hard | 35-45 | 92.2 | 93.6 | +1.4 | ABOVE +5 (too easy) | out before and after |
| 031 | easy | 85-90 | 99.8 | 99.8 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 032 | easy | 85-90 | 96.8 | 97.4 | +0.6 | ABOVE +5 (too easy) | out before and after |
| 033 | medium | 60-70 | 61.4 | 62.4 | +1.0 | ok |  |
| 034 | intro | 95 | 100.0 | 100.0 | +0.0 | ok |  |
| 035 | hard | 35-45 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 036 | easy | 85-90 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 037 | easy | 85-90 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |
| 038 | medium | 60-70 | 86.0 | 87.8 | +1.8 | ABOVE +5 (too easy) | out before and after |
| 039 | medium | 60-70 | 59.4 | 61.2 | +1.8 | ok | back IN |
| 040 | hard | 35-45 | 100.0 | 100.0 | +0.0 | ABOVE +5 (too easy) | out before and after |

"out before and after" = already out of band with the old table; the change did not cause it.

## Evidence: the swaps happen and the Crane lands carrying the special

Throwaway script (not in the repo): `C:\Users\aquam\AppData\Local\Temp\claude\s\951390219871\scratchpad\evidence.gd`. It plays `LevelBot.choose_move` exactly like `play_once` (real BoardModel/MatchResolver) and, whenever the chosen move swaps two specials with a Crane, logs the swap and the `crane_landing` event of that move. Run per level: `"$GODOT_BIN" --headless --path . -s <script> -- <level> 1,2,...,20 v`.

Sample lines (level, seed, bot move number, swap, landing cell, pieces cleared by that one move):

```
level 11 seed 1 move 10: crane+rocket      [rocket_row/crane at (3,1) <-> (3,2)]  -> crane_landing at (1,2); pieces cleared 6
level 24 seed 4 move 26: crane+rocket      [rocket_row/crane at (4,3) <-> (4,4)]  -> crane_landing at (0,7); pieces cleared 25
level 11 seed 9 move 10: crane+firecracker [crane/firecracker at (3,8) <-> (4,8)] -> crane_landing at (7,2); pieces cleared 25
level 11 seed 5 move 9:  crane+firecracker [crane/firecracker at (3,8) <-> (4,8)] -> crane_landing at (1,1); pieces cleared 6
level 30 seed 2 move 9:  crane+crane       [crane/crane at (2,5) <-> (3,5)]       -> crane_landing at (2,0); pieces cleared 13
```

The Crane lands at a cell far from the swap (blast value choice), and the carried special fires there.

How often the swaps occur (20 seeds, 1-20, per level; counts of swaps, and runs with at least one):

| Level | crane+rocket | crane+firecracker | crane+crane | runs with >=1 (of 20) |
|---|---|---|---|---|
| 008 | 6 | 0 | 1 | 6 |
| 011 | 7 | 3 | 4 | 11 |
| 014 | 3 | 1 | 0 | 4 |
| 019 | 6 | 1 | 2 | 7 |
| 024 | 6 | 1 | 2 | 8 |
| 030 | 8 | 1 | 6 | 11 |
| 032 | 5 | 1 | 1 | 7 |
| 033 | 5 | 0 | 2 | 7 |
| 038 | 1 | 0 | 2 | 3 |
| 039 | 10 | 2 | 2 | 10 |

Only the 10 levels with a change in win rate were checked,.

## Restore check

`bot_runner.gd` was restored byte for byte (cmp against a copy of the working-tree file taken before the BEFORE run). `git diff --stat`: 1 file, 8 insertions, 3 deletions: the three new keys and the comment only.
