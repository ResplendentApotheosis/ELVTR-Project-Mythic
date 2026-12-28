# Final visuals test, 28 Dec 2026

After this test the only work left is music and sound. Everything below must be in the build before the owner plays. If something cannot be done, say so in writing before the test, not after.

The owner cannot see your screen and you cannot watch videos, so every finding, either way, is written as text: level, moves left, what happened.

## 1. Lanterns (new art, new rule for the stages)

Files in `assets/board/`: `obstacle_ob08_{r,b,g,y}_{closed,open,lit}.png`, 256 x 256. There is no `torn` any more; the old files are in `art/backup-lanterns-v1-2026-12-28/` (the game does not load that folder). Delete every code reference to `torn`.

The lantern is about 24% bigger on screen than before (the art now fills about 94% of the cell). Check it does not overlap the pieces next to it; if it does, scale the sprite, do not edit the art.

**No rule changes.** Hit counts, level data and goals stay exactly as they are; only the picture shown for each count changes, because there are now three pictures instead of four.

What the player sees, by hits left (hits needed = screen hp + 1, as before; only level 40 has hp 3, so only level 40 starts at 3):

| Hits left | Picture |
|---|---|
| 3 | `closed` (patchy, some panels dark) |
| 2 | `open` (full colour, unlit) |
| 1 | `lit` (bright warm centre) |
| the last hit lands | the lantern floats up and fades, as before |

So a normal 2-hit lantern starts in full colour, turns bright after the first hit, and floats away on the second. Only level 40 shows the patchy picture.

The glow is already painted into the `lit` picture, so there is no glow to add in code. If you want a tiny pulse on `lit` as polish, keep it under 10% brightness; it is optional and must not delay the test.

The goal icon `assets/board/goal_lanterns_all.png` is rebuilt from the new lit lanterns (same size, same file name, so no code change).

This replaces `handoffs/lantern-v2.md` (four stages, smaller, glow in art), which is out of date.

## 2. Everything else that must be in the build

Each line points to the part of `handoffs/playtest-2026-12-28.md` that has the detail. Tick them off in your reply.

1. Animation pace about 15% slower, judged by how far each piece moves per second, with the wobble-off switch; the IR-217 clause raised to about 0.29 s and the "nothing stalls" rule.
2. Cranes: the bump and the reaction when a line of fire passes.
3. The 17-row stuck-moment table, each row answered (fixed, or why not).
4. The cart roll-away.
5. Tutorials: red arrow removed (nothing else changes); new-item tutorials point at a helping swap; the Peach Toss banner; the level 26 script.
6. Story order: all scenes in the in-between slot.
7. The seven story panel edits in `handoffs/story-poses-and-facing-2026-12-28.md`, with the new pose keys `HERO_kancil_ready1` and `HERO_peafowl_fan` registered.
8. Landing page, Settings, Journal, Guardians, How to play, pause menu and result pop-ups, as in section 9 of the brief and the Design mock-ups. Sound, music and vibration switches only in Settings.
9. The lanterns in section 1 above.

## 3. What the owner will look at

- Lantern at each stage on a level with hp 1 and on level 40, all four colours.
- The glow pulse at 64 px cell size on a phone-size screen.
- Every screen in item 8 opened from the landing page and from inside a level.
- Pace: a long cascade feels calm, with nothing stalling.
- Story scenes in order, characters facing each other.

## 4. Not in this test

Sound and music. Nothing else is planned to be outstanding.
