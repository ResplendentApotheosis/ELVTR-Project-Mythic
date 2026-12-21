# Build timings after the juice pass (IR-128 to IR-134), 21 Dec 2026

Made by `tools/timing/measure_moves.gd` (15 seeds per row; idle limit now 0.05 s). Before = `build_timings_21dec.md`.

| Move | Owner's target | Before median | After median | After worst | Idle after | Verdict |
|---|---|---|---|---|---|---|
| Plain 3-match | 1.0 s or less | 0.57 | 0.62 | 0.62 | 0.00 | ok |
| One cascade step (extra time) | about 0.4 s | 0.42 | 0.39 | 0.39 | 0.00 | ok |
| Single Rocket | 1.2 to 2.0 s | 0.67 | 0.75 | 0.75 | 0.00 | ok (under the 1.2 s low end, as before) |
| Single Firecracker | 1.2 to 2.0 s | 0.62 | 0.72 | 0.72 | 0.00 | ok (under the 1.2 s low end, as before) |
| Single Crane | 1.2 to 2.0 s | 1.39 | 1.31 | 1.75 | 0.00 | ok |
| Jade Orb + Rocket | 3 s or less | 4.12 | 2.78 | 2.95 | 0.00 | ok |
| Jade Orb + Firecracker | 3 s or less | 4.12 | 2.96 | 3.27 | 0.00 | median ok; worst seed 0.27 s over 3.0 (hard max 5.0 holds) |
| Jade Orb + Crane | 3 s or less | 19.01 | 2.74 | 2.83 | 0.00 | ok |
| Jade Orb + Jade Orb (wave) | 3 s or less | 0.57 | 2.01 | 2.01 | 0.00 | ok (now a real wave) |
| Crane + Crane | 3 s or less | 4.44 (worst 7.04) | 1.56 | 2.10 | 0.00 | ok |
| Win finale, 5 moves | cap 6 s | 2.60 | 2.83 | 2.83 | 0.01 | ok |

Notes: the plain move is a little longer than before because falls are now 0.25 to 0.35 s (they were 0.15 s) and the
landing squash adds 0.08 s; it is still well under 1.0 s. Debris never counts in these numbers.
