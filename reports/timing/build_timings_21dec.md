# Build timings, 21 Dec 2026

Made by `tools/timing/measure_moves.gd` (real BoardModel, MatchResolver and AnimationSteps; no scene, no waiting). Each row is the animation time of one move, median and worst of up to 15 seeds. Targets come from `handoffs/juice-targets-s1-video.md` and `handoffs/juice-measurements-s2-video.md`.
Idle = the longest stretch inside the move where nothing moves (a wait step or a gap). The target is none; more than 0.3 s counts as slow.

| Move | Owner's target | Median (s) | Worst (s) | Idle (s) | Verdict |
|---|---|---|---|---|---|
| Plain 3-match (swap to still) | 1.0 s or less | 0.57 | 0.57 | 0.00 | ok |
| One cascade step (the extra time a cascade adds) | about 0.4 s | 0.42 | 0.42 | 0.00 | ok |
| Single Rocket (tap) | 1.2 to 2.0 s | 0.67 | 0.67 | 0.00 | ok |
| Single Firecracker (tap) | 1.2 to 2.0 s | 0.62 | 0.62 | 0.00 | ok |
| Single Crane (tap) | 1.2 to 2.0 s | 1.39 | 1.81 | 0.00 | ok |
| Jade Orb + Rocket | 3 s or less, with Skip | 4.12 | 4.12 | 0.00 | slower (time) |
| Jade Orb + Firecracker | 3 s or less, with Skip | 4.12 | 4.12 | 0.00 | slower (time) |
| Jade Orb + Crane | 3 s or less, with Skip | 19.01 | 19.01 | 0.00 | slower (time) |
| Jade Orb + Jade Orb | 3 s or less, with Skip | 0.57 | 0.57 | 0.00 | ok |
| Crane + Crane | 3 s or less, with Skip | 4.44 | 7.04 | 0.00 | slower (time) |
| Win finale, 5 leftover moves (the finale alone) | no target given; the cap is 6 s (FinalePlan.CAP) | 2.60 | 2.61 | 0.01 | ok |

Finale plan for 5 leftover moves: intro 2.0 s, last Rocket fires at 2.32 s, ends at 2.57 s. Skip is visible from time 0 and jumps to the result with the same coins (45).

A win on top of this: the winning move's own animation plays first (see the plain and special rows), then the finale above.
