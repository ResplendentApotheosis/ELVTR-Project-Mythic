# Holding-step hand-check (IR-363 (1a), OQ-389 (b)): ten sampled rows of tools/timing/slow_moves_report.txt

Source of the ten rows: the "logic" rows of `tools/timing/slow_moves_report.txt` (the 30 Dec 2026 scan, 1677 moves), with the holding step the producer's tool (`tools/timing/logic_rows.gd`) names for each cell.
The sample is a spread of eight classes: plain clear, sideways slide after a special, slide after a clear, lantern light-up, Crane landing, obstacle hit, obstacle cleared, Rocket fire, collect, and "no arrival record".
"Plan steps" = the steps of the replayed plan (`PB.move_of(level, seed, move).steps`, start-end in seconds) that overlap the cell's bare window. A starred step is the one the plan shows as holding the cell's refill.

HOW TO FILL IT: for each row, compare "tool named" with "plan shows". Write `agree` or `disagree` in the verdict column. Any `disagree` means the tool is not trusted until it is fixed and a fresh ten rows are checked (IR-363 (1a)).
The verdict column is deliberately empty: a test checks that the file exists with ten rows, never what the verdict says.

| id | row | cell (x,y) | bare | tool named (holding step) | plan steps in the bare window (index start-end type) | verdict |
|---|---|---|---|---|---|---|
| H01 | L3 seed 7 move 5 | (6,2) | 0.63 s until 2.43 | clear, ends 2.42 (straight fall from (6,1), arrival 2.30) | 30 1.83-2.07 fall; 33 2.07-2.19 clear [(3,5),(4,5),(5,5)]; 37 2.30-2.42 clear [(4,5),(5,5),(6,5)]; 38 2.30-2.40 hit (7,5); 41 2.30-2.54 fall | |
| H02 | L4 seed 5 move 2 | (2,6) | 0.94 s until 1.22 | special, ends 1.42 (slide from (3,5), arrival 1.01) | 1 0.14-0.26 clear [(1,8),(2,8),(3,8)]; 2 0.14-0.26 clear [(0,6),(0,7),(0,8)]; 3 0.14-0.24 hit (0,6); 5 0.14-0.54 debris; 9 0.14-0.24 hit (1,6) | |
| H03 | L4 seed 6 move 2 | (1,6) | 0.68 s until 1.95 | clear, ends 1.86 (slide from (2,5), arrival 1.74) | 5 1.16-1.28 clear [(1,6)]; 6 1.16-1.26 hit (1,6); 8 1.16-1.66 debris; 9 1.16-1.45 fall (0 moves); 12 1.45-1.57 clear [(1,3),(2,3),(3,3)] | |
| H04 | L10 seed 3 move 2 | (6,4) | 0.71 s until 1.07 | light_up, ends 1.21 (slide from (5,1), arrival 0.81) | 4 0.14-0.53 fall; 5 0.53-0.61 squash [(6,6)]; 15 0.53-0.65 clear [(3,2),(4,2),(5,2)]; 16 0.53-0.63 hit (5,3) | |
| H05 | L7 seed 6 move 3 | (3,7) | 0.88 s until 1.12 | fire crane_landing, ends 1.13 (straight fall from (3,6), arrival 0.98) | 1 0.14-0.26 clear [(3,7)]; 2 0.26-0.46 fire crane_target [(6,5)]; 3 0.46-0.98 fire crane_takeoff [(4,7)]; 6 0.98-1.13 fire crane_landing [(6,5)]; 8 0.98-1.08 hit (6,5) | |
| H06 | L8 seed 5 move 18 | (0,7) | 0.99 s until 1.32 | hit, ends 1.36 (straight fall from (0,6), arrival 1.21) | 2 0.33-0.79 fire crane_takeoff [(0,6)]; 3 0.33-0.45 clear [(0,7)]; 5 0.79-0.91 fire crane_landing [(8,2)]; 7 0.91-1.01 hit (8,2); 9 0.91-1.41 debris | |
| H07 | L8 seed 7 move 12 | (7,3) | 0.66 s until 1.37 | obstacle_cleared, ends 1.16 (slide from (8,2), arrival 1.16) | 2 0.44-1.01 fire crane_takeoff [(7,7)]; 4 1.01-1.16 fire crane_landing [(5,3)]; 5 1.01-1.11 hit (5,3); 6 1.06-1.16 obstacle_cleared (5,3); 9 1.16-1.45 fall | |
| H08 | L15 seed 5 move 17 | (2,7) | 0.67 s until 0.95 | fire rocket_fire, ends 1.00 (straight fall from (2,6), arrival 0.87) | 2 0.27-0.73 fire crane_takeoff [(2,6)]; 3 0.27-0.39 clear [(2,7)]; 5 0.73-0.85 fire crane_landing [(1,1)]; 9 0.85-1.00 fire rocket_fire (9 cells) | |
| H09 | L35 seed 1 move 3 | (6,3) | 0.91 s until 1.62 | collect, ends 1.41 (slide from (7,2), arrival 1.41) | 2 0.44-1.01 fire crane_takeoff [(6,6)]; 4 1.01-1.16 fire crane_landing [(2,1)]; 5 1.16-1.41 collect (2,1); 7 1.41-1.70 fall; 10 1.41-1.70 spawn | |
| H10 | L10 seed 1 move 4 | (0,3) | 0.43 s (no arrival record) | none named ("no arrival record") | 1 0.14-0.26 clear [(0,3),(1,3),(2,3)]; 3 0.14-0.43 fall (18 moves); 6 0.43-0.55 clear [(0,2),(0,3),(0,4)]; 8 0.43-0.80 light_up [(0,5)] | |
