# Level order v2 (25 Dec 2026)

Owner decision, 25 Dec 2026 (GDD rows 175 and 176): the player meets the problems first and the cure after the Monkey. Obstacles debut in a new order, the water gourd moves from level 4 to level 31, and the Lantern shrine is replaced by the Harvest cart. Everything below follows from that. The level files, the bot and the tutorial code are the crew's; this note says what has to change.

## 1. The new debut order

| Level | New element | Story link | Tutorial hero | Was |
|---|---|---|---|---|
| 1 | Withered bramble | Unchanged | Red Panda, Kancil | 1 |
| 4 | Creep moss | None | Peafowl | 7 |
| 7 | Creep goo | New story scene: the Creep Wraith's goo trail | Kancil | 28 |
| 10 | Paper-screen lantern | Red lanterns burn creep (GDD folklore) | Peafowl | 22 |
| 13 | Harvest cart (replaces the shrine) | None | Binturong | shrine at 10 |
| 17 | Mummified creature (pangolin) | Story at 16 and 17, unchanged | Red Panda | 17 |
| 19 | Fallen pillar | None; the Wraith boss at 20 stays | Red Panda | 13 |
| 26 | First soul fragment (cocoon) | Monkey met at 25, unchanged | Monkey | 26 |
| 31 | Water gourd and Healing dew | The Monkey gives the gourds at the level 30 story scene | Binturong | 4 |
| 34 | Lost hatchling | Unchanged | Red Panda | 34 |
| 38 | Fragment riding a hatchling | Unchanged | Monkey | 38 |
| 41 | Frozen idol | Unchanged | (script needed; levels 41 to 50 do not exist yet) | 41 |

Specials and boosters stay on their levels: Rocket 2 and 4, Firecracker 3, Crane 5, Orb 6, Rocket + Rocket 8, Rocket + Firecracker 12; Hoof Tap 11, any two specials 16, Tail Slam 23, Peach Toss 29, Feather Fan 36. None of them shares a level with an obstacle debut.

Rule for the level files: **a level may only use an obstacle that has debuted by its number.** Gourd 31 is on purpose the level after the hard level 30, so a new thing does not arrive on a hard level.

## 2. What has to change in the level files

Checked against the 40 files in `levels/` on 25 Dec 2026. Eleven levels use something before its new debut:

| Level | Tier | Uses now | Problem |
|---|---|---|---|
| 4 | intro | gourd, dew goal | Must become the creep moss intro (the old level 7 layout is a good start) |
| 5 | easy | gourd, dew goal, bramble | Dew and gourd not allowed before 31; keep the Paper Crane tutorial |
| 6 | easy | gourd, dew goal | Same; keep the Jade Orb tutorial |
| 10 | intro | shrine | Becomes the paper-screen lantern intro (old level 22 layout) |
| 11 | easy | shrine, bramble | No cart before 13; keep the Hoof Tap tutorial |
| 12 | medium | shrine, moss, gourd, dew goal | No cart, gourd or dew; keep the Rocket + Firecracker tutorial |
| 13 | intro | pillar | Becomes the cart intro (old level 10 shrine layout, redone as a 2×2 cart) |
| 14 | easy | pillar, moss | No pillar before 19 |
| 15 | hard | pillar, moss, bramble | No pillar before 19; the Wraith story scene stays |
| 18 | easy | pillar, pangolin | No pillar before 19 |
| 30 | hard | gourd, dew goal, fragment, goo, pangolin | No gourd or dew before 31; the Monkey gives the gourds in the story scene only |

New intro levels still to build: 7 (goo; the old level 28 is an open 9×9 with a goo band and no other obstacle, a good start), 19 (pillar; old level 13), 31 (gourd and dew; old level 4).

Other levels that need attention:

- Every level with a shrine (16, 20, 24, 25, 27, 32, 35, and the ones above) now holds a cart instead. A cart is 2×2 and holds 1 to 4 tied pieces, so those layouts need new room for it.
- Levels 22 and 23 (lanterns) are no longer the lantern debut; level 22 is an ordinary lantern level.
- Level 28 (goo intro) is an ordinary goo level.
- Moves and difficulty tiers shift with the new order. Please re-run the bot on every level you touch, and send the owner the win rates.
- Levels 41 to 50 are still missing.

## 3. Harvest cart (GDD row 176, trial)

Art is in `assets/board/obstacle_cart_open.png` and `obstacle_cart_tied.png` (see section 28 of `handoffs/crew-task-board-art-keys.md`). Rules in short: an obstacle, 2×2 cells, 1 to 4 tied pieces (one per cell, any mix of colours), listed with the shrine's `needs` field and the code OB05. A match with any piece touching the cart frees one tied piece of a colour for each piece of that colour in the match. A special covering the cart frees one tied piece. A Crane landing counts as one piece. No hp. When the last piece is freed it rolls off and its four cells fill by falling. A level may hold several carts later on. Please flag any shrine row that conflicts.

## 4. Story drafts for the owner to approve

The scene format is the same as the other story scenes. These are first drafts of the words only.

**Level 7, after Play: the Wraith's trail**

1. Peafowl: "Look! Something purple is oozing across the ground."
2. Red Panda: "There, over the trees! A sulky little ghost. Wherever it floats, it drips goo."
3. Binturong: "Why would it do that?"
4. Kancil: "That is the Nian's Creep Wraith. Its trail spoils the ground. But goo can't stand a good match on top of it!"
5. Peafowl: "Then let's scrub it clean!"

**Level 30, the Monkey gives the gourds** (added to the existing scene, after Kancil's answer that the four will wake the guardians)

1. Monkey: "Then take these. They are filled with water from the temple's spring."
2. Binturong: "Water gourds! Will it really wash the goo away?"
3. Monkey: "Purifying Water heals what the creep has spoiled. Break one open with a special and see."
4. Kancil: "We will use every drop well."

The old level 4 story scene (the Binturong shows the gourds he found on the road) is no longer played at level 4. Its pictures, including the Binturong holding the gourd, can be reused for the level 30 scene.

## 5. Tutorials

Every debut has a guided tutorial; the scripts for the new levels are in section 6 of `handoffs/tutorial-and-welcome-scripts.md`. The tutorial levels are now 1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13, 16, 17, 19, 23, 26, 29, 31, 34, 36 and 38.
