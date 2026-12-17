# Crew design note: the pangolin roller (PROPOSED, not built)

Status: proposed by the owner on 15 Dec 2026, chat with Claude. Not yet in the GDD or `spec/open_questions.md`. The rules-keeper should record it as open questions with these answers as the owner's proposed decisions before anything is built. Tests first.

## What it is

The mummified creature (OB07) is now a pangolin. It starts wrapped and is freed by adjacent matches as before. After it is freed it becomes a dropping piece and is also a weapon.

## Rules (owner's words, tidied)

1. **Leaving the board.** Once freed, the pangolin falls like a lost hatchling (OB11) and leaves the board when it reaches the bottom row. It stays on the board until then.
2. **Rolling.** Every 3 moves it rolls along its own row. Default 3, but make it a per-level setting so a level can use 2 or 4. No countdown is shown to the player.
3. **Direction.** It rolls toward the side with more room: if it is more on the right it rolls left, if more on the left it rolls right. If it is in the middle, the first direction is random (seeded).
4. **Hits.** It hits each cell it crosses once, like Bamboo Dash. It counts as a normal hit on moss (one layer). It sets off specials it touches.
5. **Pillars.** It hits the first pillar once and stops there. It cannot pass a pillar. Moss does not stop it.
6. **Protected items.** It never knocks out hatchlings or soul fragments.
7. **Pangolin only.** No other creature does this. A hedgehog or porcupine may come back later as a plain creature.

## Open questions for the rules-keeper (proposed answers)

- Does the move counter tick once per player move, not per chain reaction? Proposed: once per player move.
- Does the pangolin move to the end of its roll, or stay in its cell and sweep? Proposed: stays in its cell and sweeps (simplest, like Bamboo Dash).
- Holes in the row: skipped, as for Bamboo Dash.
- Does a roll that finishes the last goal follow the normal "whole move applies, then win" rule (OQ-72)? Proposed: yes.
- Does the roll count as a special for the Crane's goal-picking and the 'never destroyed by specials' rule? Proposed: it never destroys hatchlings or fragments, like any special.
- Level validator: levels with a pangolin need an exit column it can reach (IR-100 drop paths already do this for drop items).
- The 3-move interval needs a bot and balance check: a free row sweep every 3 moves is strong in early levels and may disturb plans in later ones (the owner can't steer it).

## Art that exists

- `assets/board/obstacle_ob07_3.png`, `obstacle_ob07_2.png`: wrapped stages (keys in `crew-task-board-art-keys.md` section 5).
- `assets/board/pangolin_ball.png`: the curled, awake pangolin. This is the piece while it drops, and the image to rotate for the roll animation.
- `assets/board/pangolin_freed.png`: standing, happy. The release moment. Not wired in.
- `assets/board/obstacle_ob07_1.png`: almost free (1 layer). All three wrap stages now exist.

## Animation (presentation only)

Roll by turning `pangolin_ball.png` and sliding it along the row with a tween, with a small dust or motion effect drawn in code (the motion lines on the original sheet vanish at 48 px). The release can play `pangolin_freed.png` briefly, then switch to the ball.
