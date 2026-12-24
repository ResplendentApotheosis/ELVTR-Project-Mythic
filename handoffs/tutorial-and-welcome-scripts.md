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

| Level | When | Speaker | Text |
|---|---|---|---|
| 1 | At the start | Red Panda | The path is covered in withered brambles! Match three pieces next to them to clear the way. |
| 1 | First move, pointing at the two cells | Kancil | Swap these two pieces to line up three of the same kind! |
| 1 | After the first match | Kancil | Well done! Keep matching next to the brambles until the path is clear. |
| 2 | At the start | Kancil | Match four in a row to make a Bamboo Rocket. Swap it to clear a whole line! |
| 3 | At the start | Red Panda | Match five in an L or T shape to make a Firecracker. It blasts a 3 by 3 square! |
| 4 | At the start | Binturong | Look, a water gourd! Only a special can break it. Tap the Rocket to break it. |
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
| 38 | At the start | Monkey | This soul fragment is riding on a piece. Bring it to the bottom row to collect it. |

(The "2 more free tries" lines count the first use as one of the 3 free tries. Levels 26, 34 and 38 are prompts only, with no forced action (owner, 24 Dec 2026). Hoof Tap unlocks on level 11. Which special each level teaches follows the level files: Rocket 2 and 4, Firecracker 3, Paper Crane 5, Jade Orb 6, Rocket + Rocket 8, Rocket + Firecracker 12.)

## 3. Idle hint (no move for 5 seconds, as built)

The hint wiggles a valid swap, plus a short line from a hero that changes each time, in this order:

1. "Stuck? Try this swap!"
2. "Look at the glow. That move works."
3. "Need a hand? This one clears something."

## 4. Where hints must point (owner, 21 Dec)

- Levels 1, 4 and 5: the hint must show the move that teaches the level, not the middle of the board. Level 1: a swap beside the brambles. Level 4: the Rocket on the gourd. Level 5: making the Paper Crane (the 2×2 square).
- Level 11: the first move must be a Hoof Tap, forced by the tutorial. Prompts show whenever a level needs them; the one-pop-up limit no longer applies (owner, 21 Dec).

## 5. Notes for the crew (owner, 21 Dec)

- Level 4: tapping the Rocket costs one move (GDD row 131), so level 4 needs enough moves for that.
- Level 7: check the prompt against the number of moss layers the level really uses, and tell the owner the number so the words can be exact.
- Level 10: the Lantern shrine must light up before it goes (a glow, a few sparkles, then a fade). Today it just disappears.
