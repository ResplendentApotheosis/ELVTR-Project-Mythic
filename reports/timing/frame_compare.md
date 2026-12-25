# Frame times, Level 1 against Level 17

Machine: Windows, NVIDIA GeForce RTX 5070 Laptop GPU. Build: debug, Godot 4.7.2-stable (official).

## Level 1 (l1_first)
Moves played: plain_3, invalid_swap, cascade_3, rocket_tap, firecracker_tap, crane_firecracker, orb_rocket_7, orb_crane, orb_orb, finale_10
Frames 444, median 16.66 ms, p99 18.18 ms, max 34.20 ms, frames over 25 ms: 1
Counts at the first move start: pictures 53, effects 0, tweens 0, nodes 60. At the last move end: pictures 60, effects 57, tweens 0, nodes 124.

## Level 17 (l17_first)
Moves played: plain_3, invalid_swap, cascade_3, rocket_tap, firecracker_tap, crane_firecracker, orb_rocket_7, orb_crane, orb_orb, finale_10
Frames 1321, median 16.67 ms, p99 18.78 ms, max 36.02 ms, frames over 25 ms: 2
Counts at the first move start: pictures 57, effects 0, tweens 0, nodes 64. At the last move end: pictures 81, effects 9, tweens 0, nodes 97.

## Level 1 (l1_repeat)
Moves played: plain_3, invalid_swap, cascade_3, rocket_tap, firecracker_tap, crane_firecracker, orb_rocket_7, orb_crane, orb_orb, finale_10
Frames 439, median 16.67 ms, p99 18.18 ms, max 21.49 ms, frames over 25 ms: 0
Counts at the first move start: pictures 53, effects 0, tweens 0, nodes 60. At the last move end: pictures 67, effects 16, tweens 0, nodes 90.

## Level 17 (l17_repeat)
Moves played: plain_3, invalid_swap, cascade_3, rocket_tap, firecracker_tap, crane_firecracker, orb_rocket_7, orb_crane, orb_orb, finale_10
Frames 1281, median 16.66 ms, p99 18.29 ms, max 142.70 ms, frames over 25 ms: 1
Counts at the first move start: pictures 57, effects 0, tweens 0, nodes 64. At the last move end: pictures 81, effects 71, tweens 0, nodes 159.

## Level 17 (l17_fresh)
Moves played: plain_3, invalid_swap, cascade_3, rocket_tap, firecracker_tap, crane_firecracker, orb_rocket_7, orb_crane, orb_orb, finale_10
Frames 1340, median 16.67 ms, p99 18.36 ms, max 138.98 ms, frames over 25 ms: 1
Counts at the first move start: pictures 57, effects 0, tweens 0, nodes 64. At the last move end: pictures 81, effects 4, tweens 0, nodes 92.

## Difference (Level 17 minus Level 1)
l17_first vs l1_first: median difference 0.01 ms, p99 difference 0.60 ms.
  FLAG slow_frame:Level 1:34.20:invalid_swap:invalid_swap
  FLAG slow_frame:Level 17:26.19:orb_rocket_7:spawn
  FLAG slow_frame:Level 17:36.02:orb_rocket_7:spawn
l17_repeat vs l1_repeat: median difference -0.00 ms, p99 difference 0.11 ms.
  FLAG slow_frame:Level 17:142.70:orb_rocket_7:spawn
Leak check (Level 17 repeat starts with more pictures than its first run): no leak
