# Main pages: UI changes, 30 Dec 2026 (owner notes)

Applies to the Journal, Guardians and How to play screens, plus a landing-page option. Test at 412 × 915. New art: `assets/ui/kit/ui_plus.png` (the "+" sign; gold and red, same style as the kit). Everything else already exists in the repo.

## Journal
1. The word is "Journal" with a capital J everywhere (landing button, title).
2. Row text must sit inside its banner. Give each row an inner padding of about 14 px on the left and 10 px between the text block and the Replay button; title and sub-line are vertically centred as one block, and a long title shrinks or wraps rather than touching the edge.
3. Replay button: keep an even gap of about 12 px between the button and the banner's right edge, and the same gap above and below the button inside the row.
4. Locked row: "Level 45" (no "Reach"), same position and colour as now.

## Guardians
1. The Rat card stays at the top with its picture, "6 of 8 soul fragments", "2 more to wake the Rat" and the dots.
2. Below it, the other 11 guardians in zodiac order: Ox, Tiger, Rabbit, Dragon, Snake, Horse, Goat, Monkey, Rooster, Dog, Pig. Three cards per row (last row two), each with the statue picture (`assets/guardians/guardian_<name>_statue.png`), the name under it, and "0 of 12". Remove the name chips with lock icons. The "Waiting to be woken" line stays above the grid.
3. **Fragments: only the Rat needs 8; every other guardian needs 12 (GDD, Meta and economy). So the other cards say "0 of 12", not "0 of 8".** Say if you want it changed.
4. 11 cards need a scrolling page; the Back button stays fixed at the bottom.

## How to play
General: in every row, icons sit in a fixed-width slot on the left and the text starts at the same x in all rows; text sits inside the banner with the same padding as the Journal rows (item 2 above).

**Specials tab:** unchanged apart from the alignment. Fix the "Paper Crane" and "Jade Orb" rows, where the second line touches the banner edge: add height or wrap.

**Combos tab:** each row shows the two pictures with the "+" between them, then the title and the line below.
- Rocket + Rocket: row Rocket (`special_rocket_row`) + column Rocket (`special_rocket_col`).
- Rocket + Firecracker: Rocket + Firecracker.
- Firecracker + Firecracker: two Firecrackers.
- Crane + Rocket or Firecracker: Crane + Rocket, with "or Firecracker" in the text.
- Crane + Crane: two Cranes.
- Jade Orb + any special: Orb + the three specials (Rocket, Firecracker, Crane) shown small and side by side as one picture.
- Crane + Jade Orb: Crane + Orb.
- Jade Orb + Jade Orb: two Orbs.
Every picture goes in the same fixed square (about 52 × 52 px) and is scaled from its 256 px canvas, **never fitted to its own height**, so a row Rocket and a column Rocket are exactly the same size (the current build scales them by height and the row Rocket comes out far bigger). "+" about 22 px. See `combos_mock.png`.

**Boosters tab:** two sections, each with a small red heading.
1. **Before a level starts (from level 16).** One line: "Pick any mix. Each costs 150 coins and is placed on the board as a special piece." Three rows: Bamboo Rocket, Paper Crane, Firecracker, each with its picture and the coin picture with "150".
2. **During a level.** One line: "Tap the button, then tap the board. Each costs coins every time you use it, except three free uses on the level that unlocks it." Four rows, each with its icon (`assets/ui/booster_*.png`) and its price with the coin picture:
   - Hoof Tap (Kancil, level 11): taps a piece to remove it, **100 coins**
   - Tail Slam (Binturong, level 23): smashes a 3×3 block, **200 coins**
   - Peach Toss (Red Panda, level 29): clears one full line in any direction, **150 coins**
   - Feather Fan (Peafowl, level 36): shuffles the board, **100 coins**
Prices come from the GDD (Meta and economy table), where they are marked as starting values for the economy sheet; the Open questions table says "confirm for now". The owner said "150 each time"; the real prices differ, so the screen shows each one. **Take-stock item:** are four different hero booster prices right, or one flat price? If it changes, the economy table, GDD rows 146 to 153 and this screen change together.

## Landing page: all four heroes (owner decision, 30 Dec 2026)
The hero picture on the landing page becomes the four friends in one row, standing on one ground line at about the same height, using the **revised idle pictures** (`assets/heroes/*_idle.png` in the crew build). From left to right: **Red Panda, Kancil, Binturong, Peafowl.** Everyone faces inward: Red Panda and Kancil look right; Binturong and Peafowl are mirrored to look left (the revised Red Panda idle already looks right, so it is not flipped).
Draw order, back to front: Binturong, Red Panda, Peafowl, Kancil. Kancil stands in front of Binturong so the blue fan never covers Kancil's face, and Peafowl stands in front of Binturong's tail. Keep a gap of about one Binturong step (about 30 px at a 540 px wide screen) between Kancil's face and Binturong's face. See `handoffs/ui-mocks-2026-12-30/landing_four_heroes_F.png`. It is a mock-up made from a screenshot; the crew fixes the exact look.
The crew needs a clean landing background with no Kancil painted in (the smudge behind the heroes in the mock-up is my editing, not part of the design). The welcome box ribbon still says Kancil.
