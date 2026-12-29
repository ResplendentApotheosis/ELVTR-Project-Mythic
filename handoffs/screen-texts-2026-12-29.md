# Screen texts, 29 Dec 2026

These replace the placeholder texts for How to play, the result pop-ups, the hero lines, the credits and the AI-use line. Use the words as written. Facts come from the GDD (specials and combos tables, boosters, economy). If a number here and the game disagree, the GDD wins; tell art.

## 1. How to play (three tabs)

Keep each entry to one or two short lines, as in the Design mock-ups.

### Specials tab
Intro line: "Match shapes to make special pieces. Swap a special, or tap it (a tap costs a move), to set it off. Specials have no colour."

| Name | How to make it | What it does |
|---|---|---|
| Bamboo Rocket | Match 4 in a line | Clears its whole row or column |
| Firecracker | Match 5 in an L or T shape | A 3×3 blast |
| Paper Crane | Match a 2×2 square | Flies to a goal tile. A dotted path shows where it will land |
| Jade Orb | Match 5 in a line | Swap it with a colour to clear every piece of that colour |

Footer: "Cranes next to each other set each other off."

### Combos tab
Intro line: "Swap two specials together for a bigger effect."

| Swap | Result |
|---|---|
| Rocket + Rocket | A row and a column cross |
| Rocket + Firecracker | A 3-wide row and a 3-wide column |
| Firecracker + Firecracker | One 5×5 blast |
| Crane + Rocket or Firecracker | The Crane carries it to its goal and sets it off there |
| Crane + Crane | Three Cranes fly |
| Jade Orb + any special | The most common colour turns into that special, and they all go off |
| Crane + Jade Orb | The most common colour turns into Cranes that fly to goals |
| Jade Orb + Jade Orb | Clears the whole board |

### Boosters tab
Two short blocks.

Before a level (from level 16): "Choose any mix of Rocket, Crane and Firecracker. Each costs 150 coins and starts the level on the board as a special piece."

Hero boosters, each unlocked on its level:

| Hero | Booster | Unlocks | What it does |
|---|---|---|---|
| Kancil | Hoof Tap | Level 11 | Tap a piece to remove it |
| Binturong | Tail Slam | Level 23 | Smashes a 3×3 block |
| Red Panda | Peach Toss | Level 29 | Clears one full line, any direction |
| Peafowl | Feather Fan | Level 36 | Shuffles the board |

Footer: "Each booster is free three times on the level that unlocks it. After that it costs coins each time."

## 2. Result pop-ups

Kancil speaks on all of them. Lines are from the hero lines table in the GDD, so no new voice work is needed.

| Pop-up | Title | Kancil says | Buttons |
|---|---|---|---|
| Level won | "Level won!" | "Told you there was a way." | Next level. Shows "+20 coins" (plus 5 per finale rocket) |
| Out of moves | "Out of moves" | "So close. Want a few more moves?" | "+5 moves" with the price (300 coins; 500 from the 2nd), "Give up" |
| Level failed | "Level failed" | "Every good trick needs a second try." | "Try again", "Home" |
| No lives | "No lives left" | "Rest a little. A life comes back every 20 minutes." | "Refill all lives, 150 coins", "Home" |

The refill price is 150 coins for all 5 lives (GDD, economy section). It is no longer a placeholder.

On fail screens nobody blames the player (GDD voice rules).

## 3. Hero lines in levels

Use the table "Moment / Kancil / Binturong / Red Panda / Peafowl" in the GDD, in the section on hero voice, word for word. In-level lines stay under 12 words.

## 4. Credits

```
Zodiac Forest

Story, characters and art direction by the owner.

Pictures were generated with Google Gemini from the owner's designs,
then cut out and prepared with Claude.
Code and written text were made with Claude by Anthropic,
directed by the owner.

Made with Godot.

Thank you for playing.
```

## 5. AI-use line (Settings, About, and the credits)

Short version for Settings and the credits: "Made with AI tools: pictures with Google Gemini, code and text with Claude. Directed by the owner."

The store listing carries the full version (see `ASSET_LOG.md`): story direction, character and image design and every decision are the owner's; images generated in Google Gemini; image preparation, code, story and tutorial text and design documents made with Claude. Music and sound are not made yet; this changes when they are.
