# Story poses and facing audit, 28 Dec 2026

Owner rule (28 Dec): **in every conversation the characters face each other. No creative gaze.** This replaces the 21 Dec rule ("left looks right, right looks left"), which is the same idea but was only applied by position. This file lists the new art and the exact beat changes. **Art does not edit the beat files**, because the crew's `story/poses-fragments` branch also changes them; the crew applies these edits there to avoid conflicts.

## New and replaced art (in `assets/heroes/`)

| File | What | Sprite key |
|---|---|---|
| `kancil_ready1.png` | NEW. Determined, one foreleg raised, faces right | `HERO_kancil_ready1` |
| `peafowl_fan.png` | NEW. Tail opened wide, wings out, eyes closed, calm smile. Faces front. The tail fills the width, so she looks a little smaller than in other poses; scale her up about 10% in the story if she looks small | `HERO_peafowl_fan` |
| `kancil_idle.png` | REPLACED (smaller head). Faces right | unchanged |
| `red_panda_idle.png` | REPLACED (smaller head). Head turned slightly to its right | unchanged |
| `binturong_idle.png` | REPLACED (smaller head). Head turned slightly to its right, fan in its right hand | unchanged |

The three replaced idles are kept as backups in `art/backup-idles-2026-12-28/` (not used by the game, ignored by Godot). The Peafowl idle is unchanged. All are 512 x 512 transparent. Godot makes the `.import` files when the project opens. Both new files need registering in whatever table maps `HERO_<hero>_<pose>` to a file.

## How the audit was done

Left slot is x 300 and the character must face right. Right slot is x 780 and must face left. Which way each sprite looks:
- Face **right** (mirror when in the right slot): all Kancil poses (cheer is nearly front), all Peafowl poses except cheer (looks slightly left), Binturong ready, surprised, idle (head slightly right), Red Panda ready, Red Panda idle (new), Monkey poses (slightly right).
- Face **left**: Binturong worried.
- Front-on (either side is fine): Binturong concern, solemn, cheer, gourd (head slightly right, treat as faces right), Red Panda surprised, worried, concern, solemn, cheer.
- Single-character panels (x 540): no partner, no change.

## Edits for the crew

| Beat | Panel | Now | Change | Why |
|---|---|---|---|---|
| `beat_007` | 4 (Kancil: "That is the Nian's Creep Wraith...") | `HERO_kancil_ready` | `HERO_kancil_ready1` | Owner: Kancil's line between levels 6 and 7 |
| `beat_007` | 5 (Peafowl: "Then let's scrub it clean!") | `HERO_peafowl_cheer` | `HERO_peafowl_fan` | Owner: the big tail fan pose |
| `beat_015` | 3 (Binturong, left slot, Peafowl on the right) | `HERO_binturong_worried` at x 300, no mirror | add `mirror: true` | Worried Binturong looks left, so he is looking away from Peafowl |
| `beat_025` | 6 (Kancil left, Red Panda right) | `HERO_red_panda_idle` at x 780, no mirror | add `mirror: true` | The new Red Panda idle looks to its right, away from Kancil |
| `beat_030` | 6 ("We will use every drop well.") | `HERO_kancil_ready` | `HERO_kancil_ready1` | Owner |
| `beat_030` | 6 (same panel, right slot) | `HERO_binturong_gourd` at x 780, no mirror | add `mirror: true` | Gourd Binturong looks slightly right, away from Kancil |
| `beat_050` | 1 (Monkey left, Rat statue right) | `MENTOR_MONKEY_surprised`, `mirror: true` | remove `mirror` | Mirrored, the Monkey looks away from the statue |

Everything else already faces correctly. Checked and fine: beat 004 (all 3), 007 panels 1 to 3, 015 panel 1, 016 all, 017 panel 3, 020 all, 025 panels 1, 2, 5, 7 and 14, 030 panels 1 to 3 and 7, 035, 040, 045, 050 panel 4.

If the crew's poses branch already changed some of these panels (for example swapped worried for solemn), apply the same facing change to whatever pose is there now.

## Two small things I noticed

- `beat_025` panel 1 has the speaker label "Red Panda" but draws Kancil on the left and the Red Panda on the right. The line reads as the Red Panda's. Nothing changes for facing; the crew may want to check the label.
- `beat_016` panel 4 shows Kancil speaking with the Red Panda on the right: fine.
