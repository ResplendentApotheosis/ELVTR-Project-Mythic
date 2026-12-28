# Tutorial, hint and welcome-page scripts (21 Dec 2026)

Drafted by Claude from the 21 Dec playtest and the GDD; the owner approves them before they are built. Every line is 140 characters or less. A **prompt** is a small speech bubble from a hero that points at what to touch. The game design of each tutorial (what the level starts with, which cells glow) belongs to the crew and `docs/gdd/zodiac-forest-gdd-final.md` rows 98 to 121. These scripts are only the words.

Obstacle names are the GDD names. In playtest the owner called the Lantern shrine a "pagoda" and the Petrified pillar a "fallen stone".

## 1. Welcome page and first launch

1. First launch only: the level 1 intro comic (`beat_001.json`) plays before anything else, then the home page opens.
2. The home page shows the title "Zodiac Forest", the forest picture, and one big **Play** button. On the first visit a hand points at Play and Kancil says: "Tap Play and let's save the forest!"
3. Later visits: Play goes straight to the map. A small line under the title shows the level to play next.

| Where | Speaker | Text |
|---|---|---|
| Home page, first visit | Kancil | Tap Play and let's save the forest! |
| Home page, later visits | Kancil | Welcome back! The forest is waiting. |
| Out of lives | Peafowl | We need a rest. A life comes back every 20 minutes. |

## 2. Tutorial prompts

**Superseded in part (25 Dec 2026):** the one-line prompts below for levels 4, 7, 10, 13, 22, 26, 34 and 38 are replaced by the guided tutorials in section 6, which follow the new level order (`handoffs/level-order-v2-brief.md`). All other rows stay as they are.

| Level | When | Speaker | Text |
|---|---|---|---|
| 1 | At the start | Red Panda | The path is covered in withered brambles! Match three pieces next to them to clear the way. |
| 1 | First move, pointing at the two cells | Kancil | Swap these two pieces to line up three of the same kind! |
| 1 | After the first match | Kancil | Well done! Keep matching next to the brambles until the path is clear. |
| 2 | At the start | Kancil | Match four in a row to make a Bamboo Rocket. Swap it to clear a whole line! |
| 3 | At the start | Red Panda | Match five in an L or T shape to make a Firecracker. It blasts a 3 by 3 square! |
| 4 | At the start | Binturong | Look, water gourds! Only a special can break it. Tap the rocket to break it. |
| 4 | After it opens | Binturong | Purifying Water! It heals the ground it touches. Match on the glowing ground to spread it. |
| 5 | Hint points at the 2×2 square | Kancil | Match a 2×2 square to make a Paper Crane. Swap it to send it flying; the dotted line shows where it lands. |
| 6 | At the start | Peafowl | Match five in a line to make a Jade Orb. Swap it with any piece to clear every piece of that colour! |
| 7 | At the start | Peafowl | Creep moss locks the pieces under it. Match next to it to peel a layer. Thin moss takes one match, thick moss takes more. |
| 8 | At the start | Kancil | Swap two Rockets side by side: they fire a row and a column together! |
| 10 | At the start | Peafowl | The Lantern shrine needs these colours. Match them next to it and it will light up! |
| 11 | When Hoof Tap unlocks (you have 3 free taps; the first move must be one) | Kancil | This is my Hoof Tap! Tap the button, then tap a piece to clear it. Try one now! |
| 11 | After the first tap | Kancil | Use this whenever you are stuck! |
| 12 | At the start | Red Panda | A Rocket and a Firecracker together make a huge blast. Try these two! |
| 13 | At the start | Red Panda | A fallen pillar! Match next to it to grind it down, one layer at a time. |
| 16 | At the start | Peafowl | Swap two specials together for a much bigger effect. Try these two! |
| 17 | At the start | Red Panda | The pangolins are wrapped in bandages. Match next to them to unwrap and free them. |
| 17 | Each time one is freed (it rolls off the board) | The freed pangolin | Thank you! (or) Yay! |
| 22 | At the start | Binturong | Paper-screen lanterns: first open the screen with any match beside it, then match its colour to light it. |
| 23 | When Tail Slam unlocks (button lit; the first move must be one) | Binturong | This is my Tail Slam! Tap the button, then tap a spot to smash a 3x3 block. Try it! |
| 23 | After the first use | Binturong | Boom! You have 2 more free tries. Use it when you are stuck. |
| 26 | At the start | Monkey | The Rat's soul fragment is sealed in a cocoon. Match next to it to break the cocoon, then bring it to the bottom row. |
| 29 | When Peach Toss unlocks (step 1, pointing at the button; the first move must be one) | Red Panda | This is my Peach Toss! It clears a whole line. Tap the button first. |
| 29 | Step 2, pointing at a piece | Red Panda | Now tap any piece. |
| 29 | Step 3, pointing at the four arrows | Red Panda | Pick a line: across, up and down, or a diagonal. The arrows show where it goes. |
| 29 | After the first use | Red Panda | Whoosh! You have 2 more free tries. |
| 34 | At the start | Red Panda | A lost hatchling! Clear the pieces under it. Bring it to the bottom row to save it. |
| 36 | When Feather Fan unlocks (pointing at the button; the first move must be one) | Peafowl | This is my Feather Fan! Tap it to shuffle the whole board when you are stuck. |
| 36 | After the first use | Peafowl | A fresh board! You have 2 more free tries. |
| 38 | At the start | Monkey | This soul fragment is clinging to a piece. Bring that piece to the bottom row to collect it. |

(The "2 more free tries" lines count the first use as one of the 3 free tries. Levels 26, 34 and 38 are prompts only, with no forced action (owner, 24 Dec 2026). Hoof Tap unlocks on level 11. Which special each level teaches follows the level files: Rocket 2 and 4, Firecracker 3, Paper Crane 5, Jade Orb 6, Rocket + Rocket 8, Rocket + Firecracker 12.)

## 3. Idle hint (no move for 5 seconds, as built)

The hint wiggles a valid swap, plus a short line from a hero that changes each time, in this order:

1. "Stuck? Try this swap!"
2. "Look at the glow. That move works."
3. "Need a hand? This one clears something."

## 4. Where hints must point (owner, 21 Dec)

*25 Dec 2026: level 4 now teaches creep moss, so its hint points at a swap beside the moss, not at a Rocket on a gourd. The gourd lesson (Rocket on the gourd) moves to level 31.*

- Levels 1, 4 and 5: the hint must show the move that teaches the level, not the middle of the board. Level 1: a swap beside the brambles. Level 4: the Rocket on the gourd. Level 5: making the Paper Crane (the 2×2 square).
- Level 11: the first move must be a Hoof Tap, forced by the tutorial. Prompts show whenever a level needs them; the one-pop-up limit no longer applies (owner, 21 Dec).

## 5. Notes for the crew (owner, 21 Dec)

- Level 4: tapping the Rocket costs one move (GDD row 131), so level 4 needs enough moves for that.
- Level 7: check the prompt against the number of moss layers the level really uses, and tell the owner the number so the words can be exact.
- Level 10: the Lantern shrine must light up before it goes (a glow, a few sparkles, then a fade). Today it just disappears.

## 6. Guided tutorials (25 Dec 2026)

Owner decision, 25 Dec 2026: every new element gets a guided tutorial. A hero introduces it, the player is walked through the moves, and the element is cleared fully before the level carries on. The elements debut in the order in `handoffs/level-order-v2-brief.md`: bramble 1, moss 4, goo 7, paper-screen lantern 10, harvest cart 13, mummified creature 17, fallen pillar 19, soul fragment 26, water gourd 31, hatchling 34, riding fragment 38. Every line is 140 characters or fewer.

**How it looks**

- The board stays full size. It never shrinks.
- The hero comes in at full size from the side and may cover part of the board. No small icon at the bottom.
- The hero points at the board. The rest of the board dims a little and the target cells stay bright, with a hand or arrow on the move. (The four heroes have no pointing picture yet; the Monkey has one. Until then the game draws the hand.)
- The bubble is large and readable on a phone. The player taps to continue.

**How it runs, in five steps:** intro (name the element, one line on what it does), show (target cells lit), do (the guided move; other moves are blocked or gently ignored until it is done), clear (carry on until the element is fully gone, each move step has its own line), wrap-up (one short line).

**Rules:** one new element per tutorial level. If the player does nothing for 5 seconds a hand points at the move. The level is built so the guided clear takes about 3 moves with spare moves left, so a tutorial never causes a fail. A tutorial plays once per element, the first time the level is started. Crane + Crane, Crane + Jade Orb and Orb + Orb are not taught; players find them later.

**Level 4: Creep moss (Peafowl)**

1. Peafowl: "Creep moss locks the pieces under it. Match next to it to peel a layer." Player makes one match next to the moss.
2. Peafowl: "Thin moss takes one match, thick moss takes more. Keep going until it is clear." Player clears the highlighted moss.
3. Peafowl: "The pieces are free!"

**Level 7: Creep goo (Kancil)**, after the level 7 story scene (the Creep Wraith's trail)

1. Kancil: "Creep goo, the Wraith's trail! Match on top of it to scrub it clean." Player makes one match on the goo.
2. Kancil: "Thick goo needs two matches. Keep going until the ground is clean." Player clears the highlighted goo.
3. Kancil: "Clean ground at last!"

**Level 10: Paper-screen lantern (Peafowl)**

1. Peafowl: "A paper-screen lantern! First open its screen with any match beside it." Player makes one match beside it.
2. Peafowl: "Now match the colour shown on it to light it." Player makes that colour match beside it.
3. Peafowl: "It glows! Red lanterns burn the creep away."

**Level 13: Harvest cart (Binturong)** (rules: GDD row 176, trial)

1. Binturong: "A harvest cart! Pieces are tied up inside it. Free them all to roll it away." The four compartments are lit.
2. Binturong: "Match next to the cart in a colour that is tied inside, and that piece is set free." Player makes the highlighted match beside the cart.
3. Binturong: "One free! Keep matching beside the cart in the colours tied inside." Player carries on until the cart is empty.
4. Binturong: "The cart rolls away! Well done."

**Level 17: Wrapped pangolins (Red Panda)**

1. Red Panda: "The pangolins are wrapped in bandages. Match next to them to unwrap and free them." Player makes one match next to the highlighted pangolin.
2. The freed pangolin rolls off the board and says "Thank you!" or "Yay!" (first one each level only).
3. Red Panda: "One safe! Free the rest."

**Level 19: Fallen pillar (Red Panda)**

1. Red Panda: "A fallen pillar! Match next to it to grind it down, one layer at a time." Player makes one match next to it.
2. Red Panda: "See the cracks? Keep matching beside it. The last hit shatters it!" Player keeps matching until the pillar crumbles.
3. Red Panda: "It crumbled! The path is open."

**Level 26: Soul fragment (Monkey)**: the Monkey explains it when the level starts, then guides the first clear.

1. Monkey: "This glowing fragment is a piece of the Rat's soul. Gather them all and a guardian can wake."
2. Monkey: "It is sealed in a cocoon. Match next to the cocoon to break it." Player makes one match next to it.
3. Monkey: "Now bring the fragment down to the bottom row to save it." Player brings it down.
4. Monkey: "One piece of the soul is safe!"

**Level 31: Water gourd and Healing dew (Binturong)**: the first use of the gourds the Monkey gave at level 30.

1. Binturong: "The Monkey's temple water! Only a special can break a gourd. Tap the glowing special to break it." Player uses the pinned special on the gourd.
2. Binturong: "Purifying Water! It heals the ground it touches. Match on the glowing ground to spread it." Player makes one match on the glowing ground.
3. Binturong: "The ground is healing!"

**Level 34: Lost hatchling (Red Panda)**

1. Red Panda: "A lost hatchling! Clear the pieces under it so it can drop." Player makes a match under it.
2. Red Panda: "Bring it to the bottom row to save it." Player brings it down.
3. Red Panda: "Safe and sound!"

**Level 38: Clinging fragment (Monkey)**

1. Monkey: "This soul fragment is clinging to a piece. Bring that piece down to the bottom row to collect it." Player brings it down.
2. Monkey: "Another piece of the Rat's soul is safe!"

**Specials, combos and hero boosters** keep their own levels and the prompts in section 2: Rocket 2, Firecracker 3, Paper Crane 5, Jade Orb 6, Rocket + Rocket 8, Hoof Tap 11, Rocket + Firecracker 12, any two specials 16, Tail Slam 23, Peach Toss 29, Feather Fan 36. None of these shares a level with an obstacle debut.

**For the crew**

- Build the presentation above (full-size hero, board dims with the target lit, tap to continue). A wrong move during a guided step is blocked or ignored.
- Levels 4, 7, 10, 13, 19 and 31 must be built so the guided clear fits; the level files need spare moves.
- The goo tutorial (level 7) and the cart tutorial (level 13) are new. The gourd tutorial (31) moves from level 4.
- The first soul fragment is on level 26, not 30. If the owner did not see the Monkey prompt at 26 in a playtest, the full-size presentation should fix it; if it still does not show, it is a bug.
