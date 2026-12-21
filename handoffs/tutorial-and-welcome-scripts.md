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
| 4 | At the start | Binturong | Look, a water gourd! Only a special can break it. Tap the Rocket to break it. |
| 4 | After it opens | Binturong | Purifying Water! It heals the ground it touches. Match on the glowing ground to spread it. |
| 5 | Hint points at the special and the gourd | Kancil | Swap the Rocket along the gourd's row or column to break it open. |
| 7 | At the start | Peafowl | Creep moss locks the pieces under it. Match next to it to peel a layer. Thin moss takes one match, thick moss takes more. |
| 10 | At the start | Peafowl | The Lantern shrine needs these colours. Match them next to it and it will light up! |
| 11 | When Hoof Tap unlocks (you have 3 free taps; the first move must be one) | Kancil | This is my Hoof Tap! Tap the button, then tap a piece to clear it. Try one now! |
| 11 | After the first tap | Kancil | Great! Use this whenever you are stuck! |
| 13 | At the start | Red Panda | A petrified pillar! Match next to it to grind it down, one layer at a time. |
| 16 | At the start | Peafowl | Swap two specials together for a much bigger effect. Try these two! |
| 17 | At the start | Red Panda | The pangolins are wrapped in bandages. Match next to them to unwrap and free them. |
| 22 | At the start | Binturong | Paper-screen lanterns: first open the screen with any match beside it, then match its colour to light it. |

(Level 11 or 12: the Hoof Tap unlock level is the crew's to confirm.)

## 3. Idle hint (no move for 10 seconds)

The hint wiggles a valid swap, plus a short line from a hero that changes each time, in this order:

1. "Stuck? Try this swap!"
2. "Look at the glow. That move works."
3. "Need a hand? This one clears something."

## 4. Where hints must point (owner, 21 Dec)

- Levels 1, 4 and 5: the hint must show the move that teaches the level (clear a bramble, make or use the Rocket on the gourd), not the middle of the board.
- Level 11 or 12: the first move must be a Hoof Tap, forced by the tutorial.

## 5. Notes for the crew (owner, 21 Dec)

- Level 4: tapping the Rocket costs one move (GDD row 131), so level 4 needs enough moves for that.
- Level 7: check the prompt against the number of moss layers the level really uses, and tell the owner the number so the words can be exact.
- Level 10: the Lantern shrine must light up before it goes (a glow, a few sparkles, then a fade). Today it just disappears.
