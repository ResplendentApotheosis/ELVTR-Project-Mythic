# Zodiac Forest: open rules questions

Questions the GDD (`docs/gdd/zodiac-forest-gdd-final.md`) doesn't answer, or where two parts disagree. Each lists 2 options; **the owner decides**. When answered, the owner writes the answer under "Decision" (or updates the GDD), and the Rules Keeper turns it into an IR rule.

Status: `OPEN` / `ANSWERED`. "Blocks" names the rules whose tests can't be written until it is answered.

**Update (13 Dec 2026, specials review rewrite):** the rules IR-12 (RETIRED), IR-17, IR-24, IR-27, IR-45, IR-53, IR-55 and IR-91 were rewritten to the owner's decisions OQ-158 to OQ-167 (see "Owner's specials review" at the end). The old history below is kept; the entries it changed carry a "Superseded 13 Dec 2026" line (OQ-11, OQ-12, OQ-32, OQ-46, OQ-50, OQ-115, OQ-116, OQ-118, OQ-120). New questions with a provisional default written into the rules (17 Dec 2026: OQ-174 to OQ-177 ANSWERED, option A each, GDD rows 160 and 161; OQ-178 ON HOLD with the Crane bump, GDD row 166): OQ-174 to OQ-178 (numbered from 174 so they don't clash with the Feather Fan questions a parallel branch renumbers to OQ-170 to OQ-173).

**Summary (27 Nov 2026, after GDD commit a94a7e4):** OQ-01 to OQ-38 ANSWERED, all now in GDD › Rules clarifications (OQ-23 to OQ-38 were first given in chat; the owner has since written them into the GDD, so quotes below marked "Owner decision (chat …)" now read "GDD › Rules clarifications › OQ-xx" with the same meaning).

**Update (27 Nov 2026, later):** OQ-39 to OQ-50 ANSWERED by the owner in chat (not yet in the GDD; cited as "Owner decision, chat 27 Nov 2026 › OQ-xx"). OQ-46, OQ-47, OQ-48 and OQ-50 are trial decisions: revisit after playtest. OPEN: OQ-51 (continue offer after a quit) and OQ-52 to OQ-55 (parts the new answers don't settle). GDD lines to add for OQ-39 to OQ-50: see "GDD text to update (round 2)" at the end.

**Update (27 Nov 2026, round 3):** Owner in chat: "Q39 and Q40 is correct. Q51: A, Q52: A, Q53: A, Q54: A, Q55: A, Q56:A, Q57:A, Q58:A". OQ-39's "2nd–5th cost 500" reading is confirmed; OQ-40 confirmed; OQ-51 to OQ-58 ANSWERED (Option A each), cited as "Owner decision, chat 27 Nov 2026 › OQ-xx". OPEN: OQ-59 (lantern shrine parts OQ-55 A doesn't settle) and OQ-60 (finale Rocket parts OQ-58 A doesn't settle). GDD lines to add: see "GDD text to update (round 3)" at the end.

**Update (27 Nov 2026, round 4):** Owner in chat: "59:A, 60:A, 61: A". OQ-59, OQ-60 and OQ-61 ANSWERED (Option A each, every sub-part settled), cited as "Owner decision, chat 27 Nov 2026 › OQ-xx". No question is open. GDD lines to add: see "GDD text to update (round 4)" at the end.

**Update (27 Nov 2026, round 5, GoalTracker build):** OQ-62 to OQ-70 OPEN: goal units (62), the last move (63), when win/fail is checked (64), fragment goal entry (65), dew targets and seeds (66), boosters and moves (67), colour goals (68), goal counts on easy/medium levels (69), lives after a continue (70). They block parts of IR-56, IR-57, IR-59, IR-60 (new) and IR-49.

**Update (28 Nov 2026, round 6, GoalTracker answers):** Owner in chat: OQ-62 A (trial, "for now"), 63 A, 64 B (trial, "for now"), 65 B ("Basically fragment is part of the goal and must be completed to pass"), 67 A, 68 A, 69 A, 70 A; cited as "Owner decision, chat 28 Nov 2026 › OQ-xx". OQ-62 and OQ-64 are trial decisions: revisit after playtest. OPEN: OQ-66 (the owner asked what seed cells are; see the note under OQ-66), OQ-71 (which cocoon or drop item holds the fragment in the level file) and OQ-72 (how much of the winning step still happens). Also recorded: Nian's Eye (OB09) is not in levels 1–50 (owner decision, matches the GDD's level 61). GDD and brief lines to add: see "GDD and brief text to update (round 5, owner only)" at the end.

**Update (28 Nov 2026, LevelLoader check):** OQ-62 to OQ-74 are all ANSWERED (see each entry). New and OPEN: OQ-75 (OB07/OB03 debut levels: GDD vs plan), OQ-76 (same pieces on a retry?), OQ-77 (shrine colours in the file), OQ-78 (OB08 in the file and its layers), OQ-79 (when and where drop items appear), OQ-80 (`fixed_tiles` names and colours), OQ-81 (smaller schema gaps), OQ-82 (pre-level booster and streak-chest placement). None blocks building LevelLoader's core; OQ-77, OQ-78 and OQ-79 block loading OB05, OB08 and OB11.

**Update (28 Nov 2026, SaveService check):** OQ-75 to OQ-88 are all ANSWERED. New and OPEN: OQ-89 (lives refill clock and a new player's lives), OQ-90 (starting with 0 lives; finales), OQ-91 (unlimited lives after a finale), OQ-92 (app closed or killed mid-level), OQ-93 (booster unlock moment and paid uses), OQ-94 (win streak after the chest), OQ-95 (what the 20/50 milestones give), OQ-96 (story beats on a retry). None blocks SaveService's core (save/load, coins, lives lost, fragments, progress, attempt log); they block parts of IR-81 to IR-84.

**Update (28 Nov 2026, round 9, SaveService answers):** Owner in chat: "Yes, all of them" (89 A, 90 B, 91 A, 92 A, 93 A all parts, 94 A all parts, 95 A, 96 A), plus two confirmed readings now owner decisions: levels are played in order with no skipping (IR-79); no purchase of any kind without enough coins, coins never below 0 (IR-80). Cited as "Owner decision, chat 28 Nov 2026 › OQ-xx". No question is open. Minor edge cases left are marked "Not yet specified" in IR-38, IR-81, IR-83, IR-84 and IR-87; none blocks SaveService. GDD lines to add: see "GDD text to update (round 9, owner only)" at the end.

**Update (28 Nov 2026, board build failure):** OQ-97 opened, then ANSWERED by the owner in chat (Option A), cited as "Owner decision, chat 28 Nov 2026 › OQ-97". Now in IR-88. No question is open.

**Update (4 Dec 2026, dew one step and combo tutorials):** OQ-46 CHANGED by owner decision 4 Dec 2026 (GDD rows 31 and 46, trial): a special spreads dew one step. Combo tutorials added (GDD row 98). New and OPEN: OQ-118 (which "before" for a Firecracker's second blast and combos that fire in parts), OQ-119 (does the validator check a combo tutorial's pinned specials), OQ-120 (hero boosters on dew). They block a few IR-53 and IR-89 tests only.

**Update (4 Dec 2026, later):** OQ-118 (A, trial), OQ-119 (yes) and OQ-120 (A, trial) ANSWERED by the owner in chat; GDD › Rules clarifications rows 118–120 added (intro now covers OQ-01 to OQ-120). Now in IR-53, IR-36 and IR-89. New and OPEN: OQ-121 (a tutorial hint cell under moss); it blocks one IR-89 validator test only.

**Update (4 Dec 2026, Crane + Firecracker combo):** Owner decision, chat 4 Dec 2026, now in the GDD (Combos row, the paragraph after it, Interaction rules row "Crane swapped with another special"): Crane + Firecracker is a combo. Now in IR-91 (IR-27 narrowed). New and OPEN: OQ-122 (is the Firecracker's cell hit at take-off), OQ-123 (does the landing keep its collect / shrine / dew effects before the blast), OQ-124 (a combo swap that also lines up a colour match, all combos). The minimal reading of OQ-122 and OQ-123 is applied provisionally in IR-91; OQ-124 has no test.

**Update (4 Dec 2026, later):** OQ-121 to OQ-124 ANSWERED by the owner in chat (Option A each; OQ-121 for every tutorial, OQ-124 for every combo); GDD › Rules clarifications rows 121–124 added (intro now covers OQ-01 to OQ-124). Now in IR-89, IR-76 (pointer), IR-91 (no longer provisional) and IR-92 (new; pointers in IR-22 to IR-27, IR-50). No question is open.

**Update (4 Dec 2026, Crane + Rocket and Crane + Jade Orb combos):** Owner decision, chat 4 Dec 2026 ("whatever the Crane combines with, the Crane takes precedence"), now in the GDD (Combos rows, the paragraph after the table, Interaction rules row "Crane swapped with another special", row 15). Now in IR-93 and IR-94 (new); IR-27 narrowed to Crane + Crane; IR-92's exception narrowed to Crane + Crane. New and OPEN: OQ-125 (do rows 122/123 apply to Crane + Rocket and Crane + Orb), OQ-126 (the carried special's own effect covering its pick-up cell), OQ-127 (when Crane + Orb counts the colour; no plain piece left), OQ-128 (converted Cranes' turns and targets), OQ-129 (one-hit rule across converted Cranes). Minimal reading (Option A each) applied provisionally in IR-93 / IR-94.

**Update (4 Dec 2026, Crane combo answers):** OQ-125 to OQ-129 ANSWERED by the owner in chat (125 A, 126 A, 127 A, 128 A, **129 B**); GDD › Rules clarifications rows 125–129 added (intro now covers OQ-01 to OQ-129); the GDD cut list now says the Crane combos are never cut. Now in IR-93, IR-94 (no longer provisional), IR-91 (row 126), IR-45 (exception for converted Cranes), IR-25, IR-48, IR-53 (pointers). New and OPEN: OQ-130 (when specials set off by a converted Crane fire); minimal reading applied provisionally in IR-94; no test depends on it.

**Update (4 Dec 2026, Crane + Jade Orb corrected):** Owner correction in chat, now in the GDD (Combos row "Paper Crane + Jade Orb", the paragraph after the table, Interaction rules row "Crane swapped with another special", rows 15, 125, 127; row 130 added, trial): Crane + Jade Orb carries nothing; it works like Jade Orb + special with Cranes, colour counted at the swap; the Orb and the swapped Crane are used up. OQ-125 and OQ-127 decisions marked CORRECTED for the Orb (history kept); OQ-129's "carried Crane" wording no longer applies; OQ-130 answered (A, trial, row 130). IR-94 rewritten. New and OPEN: OQ-132 (do the used-up swapped cells in Jade Orb + special and Crane + Jade Orb take a hit); minimal reading A applied provisionally to one IR-94 test.

**Update (5 Dec 2026, Crane bump):** OQ-137 ANSWERED (OWNER DECISION, adds to the GDD): a swap that leaves a Crane touching another Crane bumps it, and the bump carries on down the line; Cranes only; no swipe-strength dependence. Now in IR-96 (new; pointers in IR-21, IR-27, IR-41). New and OPEN, each with a provisional default applied in IR-96: OQ-138 (when a bump can happen), OQ-139 (which Cranes the carry reaches), OQ-140 (match and bump in one swap), OQ-141 (flight order), OQ-142 (Crane combos), OQ-143 (taught, hint, bot, level design), OQ-144 (Cranes under moss). The "GDD text to update (owner only)" for OQ-137 is under OQ-137.

**Update (5 Dec 2026, owner answers, later):** OQ-133 (A), OQ-134 (the booster choice is the one pop-up; story cards play right after Play, on the board), OQ-136 (all four defaults), OQ-138 to OQ-144 (A each) ANSWERED, cited as "Owner decision, chat 5 Dec 2026 › OQ-xx". Now in IR-83, IR-87, IR-95 and IR-96 (no provisional text left). The Crane bump joins the never-cut list (GDD cut list item 5 and CLAUDE.md wording: owner to edit, text under OQ-137 item 6). GDD lines to update: under OQ-134 and OQ-137 (items 3, 6, 10 to 12). OPEN: OQ-145 (story beats of levels 1 and 15).

**Update (5 Dec 2026, later):** OQ-145 ANSWERED (OWNER DECISION, chat 5 Dec 2026, Option B): the story beats of levels 1 and 15 may play before Play, as the one pop-up on those levels (no booster pop-up exists before level 16); levels 16 to 50 stay as OQ-134 (booster pop-up before Play, story cards right after Play, on the board). Now in IR-87. No question is open.

**Update (5 Dec 2026, Tail Slam, finale beats, story text):** OQ-147 (Tail Slam used like Hoof Tap, the tapped playable cell is the centre, the block cut off by the board's edge and holes), OQ-148 (the finale posters of 25 and 50 play after the win, before the result screen) and OQ-149 (grey-box story cards show the GDD beat text from `data/story/beat_NNN.json`, with Skip) ANSWERED, Option A each, cited as "Owner decision, chat 5 Dec 2026 › OQ-xx". Now in IR-97 (new), IR-98 (new), IR-87, and pointers in IR-90, IR-63, IR-95. Rules-keeper defaults are flagged under each. GDD lines to update: under each of OQ-147 to OQ-149 (and OQ-134's block, item 2, updated). OPEN: OQ-150 (level 1 comic: GDD line 133 says after a first swap; IR-87 says before the board).

**Update (5 Dec 2026, later):** OQ-150 ANSWERED (OWNER DECISION, chat 5 Dec 2026, Option A): level 1's intro comic plays before the board, as IR-63 and IR-87 say. IR-87's "Blocked by OQ-150" line removed; no rule text changed. GDD line to update: under OQ-150 (delete "the player makes a first swap before it plays", line 133). No question is open.

**Update (5 Dec 2026, GDD synced):** Every "GDD text to update (owner only)" block for OQ-134, OQ-135, OQ-137, OQ-146, OQ-147, OQ-148, OQ-149 and OQ-150 is DONE: applied to `docs/gdd/zodiac-forest-gdd-final.md` on 5 Dec 2026 by the producer at the owner's request (chat "yes please do"); Rules clarifications rows 133 to 150 added (intro now "OQ-01 to OQ-150"); CLAUDE.md's cut list now says "never the Crane combos or the Crane bump". Optional items skipped: OQ-137 items 7 and 8, OQ-146 items 8 and 9. The rules-keeper checked IR-83, IR-87, IR-90, IR-95, IR-96, IR-97 and IR-98 against the new GDD text: no mismatch. The pending-GDD notes in the updates above (OQ-137 cut-list wording, OQ-134/137/147/148/149/150 lines to update) are kept as history. No question is open.

**Update (5 Dec 2026, colourless specials):** OQ-131 ANSWERED (OWNER DECISION, chat 5 Dec 2026, closed early without waiting for user testing; overrides GDD row 18): Rockets, Firecrackers and Cranes have no colour (one asset each) and are never part of a match, like the Jade Orb; they fire when swapped, tapped or hit by another special. Now in IR-50 (retitled) and the rules listed in CHANGELOG 5 Dec 2026. GDD and brief lines to update: under OQ-131. New and OPEN, each with a rules-keeper default applied and flagged: OQ-151 (a `"color"` on a pinned special in `fixed_tiles`; default A, rejected), OQ-152 (the "at least 3 matching swaps" start rule once pre-level and chest specials replace pieces; default A, checked before they are placed).

**Update (5 Dec 2026, later):** OQ-151 and OQ-152 ANSWERED (OWNER DECISION, chat 5 Dec 2026, Option A each): a `"color"` on a pinned special is rejected; no re-check of the 3 matching swaps after pre-level/chest specials are placed. IR-69, IR-76, IR-77, IR-89 now cite the owner decision (no rule text or test result changed). The OQ-131/151/152 GDD and brief edits (list under OQ-131) are being applied by the producer at the owner's request (5 Dec 2026), repo GDD and live doc. No question is open.

---

### OQ-01 · Bamboo Rocket: row or column? — ANSWERED
Decision: GDD › Rules clarifications › OQ-01: a horizontal 4 makes a row Rocket, a vertical 4 a column Rocket; the icon shows the direction. Now in IR-05, IR-16. (Rockets not made from a line: OQ-24.)

GDD says: Special pieces › "4 in a line | Bamboo Rocket | Clears its full row or column". Nothing says which one a given Rocket clears.
- Option A: The direction comes from the match: a horizontal 4 makes a Rocket that clears its column, a vertical 4 one that clears its row (or the reverse; owner picks).
- Option B: The direction comes from the player's swap (horizontal swap → row Rocket, vertical swap → column Rocket); cascade-made Rockets follow the match direction.
Blocks: IR-05, IR-16, IR-25.

### OQ-02 · Which cell does a new special appear on? — ANSWERED
Decision: GDD › Rules clarifications › OQ-02: the swap's target cell; in cascades the lowest then left-most cell (the crossing cell for an L or T). Now in IR-40. (CHANGED for the Rocket and Orb by the owner, chat 28 Nov 2026: a swap's Rocket or Orb appears on the swapped cell in its match, the target cell first; cascades unchanged. Firecracker and Crane followed in the GDD, rows 02, 25, 100: OQ-100 ANSWERED.) (Player match not containing the target cell: OQ-25.)

GDD says: Special pieces table gives the shape that makes each special, but not where the special is placed.
- Option A: On the cell the player moved into with the swap; for matches made by cascades, on a fixed cell of the shape (e.g. the lowest, then leftmost).
- Option B: Always on a fixed cell of the shape, whoever made it.
Blocks: IR-04 to IR-07.

### OQ-03 · Special swapped with a plain piece that makes no match — ANSWERED
Decision: GDD › Rules clarifications › OQ-03: the special fires and the swap costs a move; snap-back only for two plain pieces; Orb + plain piece clears that colour. Now in IR-01, IR-18, IR-39. (Where the special fires from: OQ-26.)

Two parts of the GDD could be read against each other: "a swap that makes no match snaps back" vs "Specials fire when matched, swapped or tapped".
- Option A: Any swap of a Rocket, Firecracker or Crane with an adjacent plain piece is valid, uses a move, and the special fires.
- Option B: Such a swap snaps back unless it also makes a match.
Blocks: IR-01, IR-21.

### OQ-04 · Is a special hit by another special set off (chain)? — ANSWERED
Decision: GDD › Rules clarifications › OQ-04: it fires too, after the first special finishes. Now in IR-41, IR-21. (Details: OQ-27.)

- Option A: A special inside another special's area fires too (a chain), after the first one finishes.
- Option B: A special inside another special's area is simply removed without firing.
Blocks: IR-21, IR-25.

### OQ-05 · Do cascade matches make specials? — ANSWERED
Decision: GDD › Rules clarifications › OQ-05: yes, by the same rules as player matches. Now in IR-42, IR-32.

- Option A: Yes: any match, player-made or cascade, makes a special by the same shape rules.
- Option B: No: only the player's swap can make a special.
Blocks: IR-32.

### OQ-06 · Shapes the table doesn't name (6+ in a line, plus/cross) — ANSWERED
Decision: GDD › Rules clarifications › OQ-06: 6+ in a line makes a Jade Orb; mixed shapes follow shape priority. Now in IR-07, IR-08, IR-06. (The "+" shape is still not named: OQ-28.)

- Option A: Use the strongest shape the match contains: any line of 5+ is a Jade Orb; a "+" or bigger L/T counts as an L/T.
- Option B: Only the exact named shapes make a special.
Blocks: IR-06, IR-07 edge cases.

### OQ-07 · One swap makes two separate matches — ANSWERED
Decision: GDD › Rules clarifications › OQ-07: both resolve and each can make its own special. Now in IR-43. (Placement of the second special: OQ-25.)

- Option A: Each match is judged on its own; each can make its own special.
- Option B: Only one special per swap.
Blocks: two-match swap tests.

### OQ-08 · How many hits does one adjacent match give? — ANSWERED
Decision: GDD › Rules clarifications › OQ-08: one hit to that obstacle; only up, down, left and right count as "next to". Now in IR-14, IR-13.

- Option A: One hit per match per obstacle, however many pieces or cells touch; orthogonal only.
- Option B: One hit per touching piece (multi-cell capped at one); orthogonal only.
Blocks: IR-13, IR-14.

### OQ-09 · A special over a piece that sits on an underlay, or under an overlay — ANSWERED
Decision: GDD › Rules clarifications › OQ-09: pieces are not obstacle layers; a special clears the piece and hits the top obstacle layer (underlay if no overlay or blocker); a Jade Orb covers every cell whose piece it clears. Now in IR-09, IR-15, IR-18. (Follow-ons: OQ-29 covered pieces, OQ-31 dew, OQ-36 boosters.)

- Option A: Literal: the special hits the top layer only.
- Option B: A piece cleared by a special also gives the underlay one hit.
Blocks: IR-09, IR-15, IR-18.

### OQ-10 · Do pieces cleared by a special hit obstacles next to them? — ANSWERED
Decision: GDD › Rules clarifications › OQ-10: no; only matches hit neighbours. Now in IR-44, IR-14.

- Option A: No: a special only hits the cells it covers.
- Option B: Yes: each obstacle next to a cleared cell takes one hit.
Blocks: IR-14 with specials.

### OQ-11 · Firecracker: when and where is the second blast? — ANSWERED
Superseded 13 Dec 2026 (owner decision, OQ-158, GDD row 158): there is no second blast any more; the Firecracker blasts once. The text below is history. Now in IR-17; IR-12 is RETIRED.
Decision: GDD › Rules clarifications › OQ-11: same centre cell, after pieces have fallen; an obstacle hit by the first blast takes no hit from the second. Now in IR-17, IR-12. (What happens between the blasts: OQ-32.)

- Option A: Both blasts straight away, before pieces fall.
- Option B: The second blast after pieces fall, on the same 3×3.
Blocks: IR-17, IR-24.

### OQ-12 · Is a combo one "special" for the one-hit rules? — ANSWERED
Superseded in part 13 Dec 2026 (owner decision, OQ-163, GDD row 163): a combo of two swapped specials is still one special, but every special a combo converts or flies (Jade Orb + Rocket / Firecracker, Crane + Crane, Crane + Jade Orb) is its own special. Now in IR-45.
Decision: GDD › Rules clarifications › OQ-12: a combo counts as one special. Now in IR-45, IR-10, IR-22 to IR-25.

- Option A: A combo counts as one special.
- Option B: Each special in the combo counts on its own.
Blocks: IR-10, IR-22, IR-23, IR-24.

### OQ-13 · Where is a combo centred? — ANSWERED
Decision: GDD › Rules clarifications › OQ-13: on the cell the player moved the special into. Now in IR-46, IR-22 to IR-24.

- Option A: The swap's target cell.
- Option B: The swap's start cell.
Blocks: IR-22, IR-23, IR-24.

### OQ-14 · "Most common colour" tie — ANSWERED
Decision: GDD › Rules clarifications › OQ-14: fixed order red, yellow, blue, green. Now in IR-47, IR-19, IR-25, IR-27. (Which pieces are counted: OQ-33.)

- Option A: Fixed order (red, yellow, blue, green); only plain pieces counted.
- Option B: Seeded random; only plain pieces counted.
Blocks: IR-19, IR-25 tie cases.

### OQ-15 · Jade Orb swapped with a Crane: which colour does the Orb clear? — ANSWERED
Decision: GDD › Rules clarifications › OQ-15: the most common colour (as for a tap), then the Crane flies. Now in IR-27.

- Option A: As if tapped: most common colour.
- Option B: The Crane's colour.
Blocks: IR-27 Orb case.

### OQ-16 · What does the Paper Crane do when it lands? — ANSWERED
Decision: GDD › Rules clarifications › OQ-16: one hit to the target cell, or collects the fragment or drop item there; it also clears its own starting cell on take-off. Now in IR-48, IR-30. (Take-off and underlays: OQ-34.)

- Option A: One hit on the target cell only (collect drop items / fragments).
- Option B: Target cell plus its 4 neighbours.
Blocks: IR-20, IR-27, IR-30.

### OQ-17 · Crane target: goal type or single obstacle, and ties — ANSWERED
Decision: GDD › Rules clarifications › OQ-17: one obstacle cell of the goal with the fewest hits left (fragment first); ties closest, then top-most, then left-most; no goal → nearest obstacle; none → seeded random piece. Now in IR-49, IR-20. (Distance measure and non-hit goals: OQ-34.)

- Option A: Single obstacle with fewest hits; reading-order ties; random fallback.
- Option B: Goal line with fewest total hits, nearest instance; Crane clears its own cell if no goal.
Blocks: IR-20.

### OQ-18 · Do specials have a colour and match like pieces? — ANSWERED
Decision: GDD › Rules clarifications › OQ-18: Rockets, Firecrackers and Cranes keep their colour and match like normal pieces; the Jade Orb has no colour. Now in IR-50, IR-21.

- Option A: Rocket, Firecracker, Crane keep their colour; the Orb has none.
- Option B: No special has a colour.
Blocks: IR-21.

### OQ-19 · Gravity around blockers and gaps — ANSWERED
Decision: GDD › Rules clarifications › OQ-19: straight down; diagonal slides where a blocker stops filling from above; refill at the top of each column or at spawner cells. Now in IR-51, IR-32. (Details: OQ-35.)

- Option A: Straight down only.
- Option B: Straight down, then diagonal slides.
Blocks: IR-32 with blockers or gaps.

### OQ-20 · Drop items: "bottom row" or "exit columns"? — ANSWERED
Decision: GDD › Rules clarifications › OQ-20: on reaching the bottom playable cell of their column; if the level lists `exit_columns`, only those columns collect. Now in IR-30.

- Option A: Any column's lowest playable cell.
- Option B: Only listed exit columns.
Blocks: IR-30.

### OQ-21 · What can be swapped? — ANSWERED
Decision: GDD › Rules clarifications › OQ-21: any two orthogonally adjacent pieces, including specials and drop items; not obstacles, cocooned fragments or empty cells. Now in IR-52. (Covered pieces: OQ-29; drop item no-match swaps: OQ-30.)

- Option A: Orthogonal; plain pieces and uncovered specials only.
- Option B: Orthogonal; drop items swappable too.
Blocks: IR-01 negative swap tests.

### OQ-22 · What does the free auto-shuffle move? — ANSWERED
Decision: GDD › Rules clarifications › OQ-22: only plain pieces and specials; must leave at least one valid move and no ready-made matches. Now in IR-33.

- Option A: Only plain pieces.
- Option B: Plain pieces and specials.
Blocks: IR-33 details.

### OQ-23 · Continue offer: what is "can no longer be reached"? — ANSWERED
Decision: GDD › Rules clarifications › OQ-23 (first given in chat 27 Nov 2026): "Always after a fail, whether or not the goals can still be reached, at least twice per attempt". Neither option: the offer is never hidden. Interaction rules, Fail flow, Meta › Continue and the competitor table now say the same. Now in IR-37. (Unsettled parts: OQ-39, OQ-51.)

GDD says: Interaction rules › "Continue offer: Not shown when the remaining goals can no longer be reached". Meta › "+5 moves for 300 coins".
- Option A: Hidden only when a goal is impossible at any number of moves (e.g. not enough goal items left on the board or still to spawn).
- Option B: Hidden when the remaining goals clearly can't be done in 5 more moves (e.g. remaining hits needed > a set number per move, tuned with the bot).
Blocks: IR-37 hidden-offer test (GoalTracker, not MatchResolver).

---

## New questions found while applying OQ-01 to OQ-22 (27 Nov 2026)

### OQ-24 · Direction of Rockets that aren't made from a line — ANSWERED
Decision: GDD › Rules clarifications › OQ-24 (Option A; first given in chat 27 Nov 2026): Rockets made by Jade Orb + Rocket copy the direction of the Rocket that was swapped with the Orb. Now in IR-16, IR-25, IR-05. The option left the win-finale Rockets' direction for the owner to pick: still open as OQ-40.

GDD says: Rules clarifications › OQ-01 "Fires along the line it was made from: a horizontal 4 clears its row, a vertical 4 clears its column". Combos › "Jade Orb + special | Every piece of the most common colour becomes that special and fires". Core gameplay › "Leftover moves become Bamboo Rockets". Rockets made by Jade Orb + Rocket, or in the win finale, are not made from a line.
- Option A: They copy the direction of the Rocket that was swapped with the Orb (finale Rockets: the owner picks one fixed direction).
- Option B: Each one's direction is picked by the level's seeded random number generator (row or column, 50/50), so bot runs stay repeatable.
Blocks: IR-16, IR-25 (which cells the converted Rockets clear).

### OQ-25 · Where does a special appear if the player's match doesn't include the target cell? — ANSWERED (Rocket and Orb part CHANGED by the owner, 28 Nov 2026)
Change (28 Nov 2026): for a Rocket or Jade Orb the special now appears on the swapped cell in its match (the start cell when the match doesn't contain the target cell); the GDD (rows 02, 25, 100) now says the same for the Firecracker and Crane (OQ-100 ANSWERED); the text below still holds for cascades. Now in IR-40, IR-43.
Decision: GDD › Rules clarifications › OQ-25 (Option B; first given in chat 27 Nov 2026): that special uses the cascade placement: the lowest, then left-most cell of its match (the crossing cell for an L, T or "+"). Now in IR-40, IR-43.

GDD says: Rules clarifications › OQ-02 "On the cell the player moved into"; OQ-07 "Both resolve, and each can make its own special". In a two-match swap (IR-43) the second match runs through the swap's start cell, not the cell the player moved into.
- Option A: On the swap's start cell (the other swapped cell, which that match always contains).
- Option B: Use the cascade placement: the lowest, then left-most cell of that match (crossing cell for an L or T).
Blocks: IR-40, IR-43 (position of the second special only).

### OQ-26 · Swapped specials that don't combo: firing cell and order with matches — ANSWERED
Decision: GDD › Rules clarifications › OQ-26 (Option A; first given in chat 27 Nov 2026): the swap completes and each special fires from the cell it sits in after the swap; any match the swap makes resolves first (clears, neighbour hits, new specials), then the special fires, and it may set off a special that match has just made. Now in IR-39, IR-21, IR-27, IR-50. (Whether pieces fall between the match and the special firing: OQ-44.) **SUPERSEDED IN PART 26 Dec 2026 by OQ-304 (owner decision, chat 26 Dec 2026; now in the GDD, rows 177 and 178 and the exceptions on rows 04, 17, 34, 131; the GDD never held the clause):** the clause "and it may set off a special that match has just made" no longer holds; a special made during a move is never set off by that move (IR-217). The rest of this decision stands.

GDD says: Rules clarifications › OQ-03 "The special fires and the swap costs a move"; OQ-13 gives a centre only for combos ("The cell the player moved the special into"); OQ-18 specials "match like normal pieces". Not covered: (a) after a special + plain swap (or Crane + special swap), does the special fire from the cell it now sits in, or from the swap's target cell? It matters for which row/column a Rocket clears and where a Firecracker blasts. (b) When a swap fires a special and also makes a match, or a match includes a coloured special, which happens first, and can the special hit a special that same match has just created?
- Option A: The swap completes and each special fires from the cell it sits in after the swap; matches made by the swap resolve first (clears, neighbour hits, new specials), then the special fires, and it may set off (IR-41) a special just made.
- Option B: The special fires from the swap's target cell (as for combos); it fires first, then matches resolve, and a special made by that match is placed afterwards and is never hit by it.
Blocks: IR-39, IR-27 (firing cell), IR-21, IR-50 (order).

### OQ-27 · Chain details — ANSWERED
Decision: GDD › Rules clarifications › OQ-27 and the amended OQ-04 row (Option B; first given in chat 27 Nov 2026): (a) set-off specials fire lowest first, then left-most; (b) a set-off special is lifted off the board when hit and fires from that cell after the fall; (c) a set-off Jade Orb is removed without doing anything [SUPERSEDED 3 Dec 2026: GDD rows 04 and 27 now say a set-off Orb fires like a tapped Orb when its turn comes; see IR-41]; (d) Jade Orb + Jade Orb clears other specials without firing them. Now in IR-41, IR-25 (firing order of converted specials), IR-26, IR-19, IR-21. (Whether cascades resolve before set-off specials fire: OQ-44.)

GDD says: Rules clarifications › OQ-04 "It fires too (a chain), after the first special finishes"; OQ-11 the Firecracker's second blast comes "after pieces have fallen"; Interaction rules › Jade Orb + Jade Orb "Clears the whole board … and hits every obstacle once". Not covered: (a) the order when one special sets off several; (b) a special hit by a Firecracker's first blast waits until after the second blast; is it removed and refilled over, or does it stay put through the fall, and which cell does it fire from; (c) what a set-off Jade Orb clears; (d) whether specials cleared by Jade Orb + Jade Orb fire (which would add hits beyond "hits every obstacle once").
- Option A: Set-off specials fire in the order they were hit (same moment: top-most, then left-most); a set-off special stays in its cell and doesn't fall until it fires; a set-off Orb acts as if tapped (IR-19); specials cleared by Orb + Orb fire too.
- Option B: Set-off specials fire lowest, then left-most first; a set-off special is lifted off the board when hit and fires from that cell after the fall; a set-off Orb is removed without effect; Orb + Orb clears other specials without firing them.
Blocks: IR-41 (multi-chain and Firecracker-chain tests), IR-25 (firing order), IR-26 (specials on the board).

### OQ-28 · The "+" shape — ANSWERED
Decision: GDD › Rules clarifications › OQ-28 (Option A; first given in chat 27 Nov 2026): a "+" counts as an L/T and makes a Firecracker (on the crossing cell in cascades). Now in IR-06, IR-40.

GDD says: Special pieces › "L or T shape (5) | Firecracker"; Rules clarifications › OQ-06 "Mixed shapes follow the shape-priority rule". A "+" (a line of 3 and a line of 3 crossing in the middle of both) is neither an L nor a T and contains no 4-line or 2×2.
- Option A: A "+" counts as an L/T and makes a Firecracker (crossing cell in cascades).
- Option B: A "+" makes no special; its 5 pieces just clear.
Blocks: IR-06 ("+" test only).

### OQ-29 · Pieces under an overlay (creep moss, shutters) — ANSWERED
Decision: GDD › Rules clarifications › OQ-29, with OQ-19 and OQ-21 amended (Option A; first given in chat 27 Nov 2026): a covered piece is locked: it can't be swapped and doesn't fall, but it can be part of a match; a cell emptied under a surviving overlay refills by normal falling. Now in IR-54 (new), IR-52, IR-51, IR-09. (Not settled by the option: what a match through a covered piece does to the piece and layers, the shuffle, and filling the cell below a locked piece: OQ-41.)

GDD says: Rules clarifications › OQ-09 "A special clears the piece and gives one hit to the top obstacle layer in that cell"; OQ-21 lists what can be swapped but not covered pieces; Cell layer model › "3 · Overlay … Cleared by Adjacent matches". Read literally, a special clears a piece under moss hp 2 and leaves the moss (hp 1) over an empty cell. Not covered: can a covered piece be swapped, fall, or be part of a match; and does an empty cell under a surviving overlay refill?
- Option A: A covered piece is locked: it can't be swapped and doesn't fall, but it can be part of a match; an emptied cell under a surviving overlay refills by normal falling.
- Option B: A covered cell is inert until its overlay is gone: its piece can't be swapped, matched or fall; an emptied cell under a surviving overlay stays empty and pieces slide past it like a blocker.
Blocks: IR-09 (overlay hp ≥ 2), IR-52 (covered pieces), IR-51 (gravity with overlays).

### OQ-30 · Drop item swaps that make no match, or with a special — ANSWERED
Decision: GDD › Rules clarifications › OQ-30, with OQ-03 amended (Option A; first given in chat 27 Nov 2026): a drop item swap that makes no match snaps back (no move used), like two plain pieces; a Rocket, Firecracker or Crane swapped with a drop item fires as with a plain piece; a Jade Orb swapped with a drop item acts as an Orb tap. Now in IR-01, IR-39, IR-18, IR-52.

GDD says: Rules clarifications › OQ-21 drop items can be swapped; OQ-03 "Snap-back applies only to two plain pieces"; "A Jade Orb swapped with a plain piece clears that piece's colour". Read literally, a drop item + plain piece swap with no match would not snap back and would cost a move. A drop item has no colour, so Orb + drop item is undefined, and Rocket/Firecracker/Crane + drop item isn't covered by "special swapped with a plain piece".
- Option A: A drop item swap with no match snaps back (like two plain pieces); a special swapped with a drop item fires as with a plain piece (IR-39); Orb + drop item acts as an Orb tap.
- Option B: Any accepted drop item swap uses a move (literal reading); swaps between a special and a drop item are refused.
Blocks: IR-52 (drop item swap tests), IR-01, IR-18.

### OQ-31 · Healing dew: what does a hit or a match on dew do? — ANSWERED
Decision: GDD › Rules clarifications › OQ-31 (Option A; first given in chat 27 Nov 2026): when a match or special clears a piece on a dew cell, every cell cleared by that same match or special gets dew; a Crane landing on an uncovered target cell gives it dew. Now in IR-53 (new), IR-15, IR-48. (Cells in a special's area that held no piece: OQ-46.)

GDD says: Obstacle set › OB04 "Matches made on dew spread it; cover the target cells"; Rules clarifications › OQ-09 "the underlay (goo or dew) takes the hit"; Interaction rules › Crane "Dew goal: an uncovered target cell". Where dew spreads to, and what "a hit" on dew means, aren't given.
- Option A: When a match or special clears a piece on a dew cell, every cell cleared by that same match or special gets dew; a Crane landing on an uncovered target cell gives it dew.
- Option B: When a dew cell takes a hit (match on top or special), dew spreads to its 4 orthogonal neighbours; a Crane landing on an uncovered target cell gives it dew.
Blocks: IR-09, IR-15, IR-48 (dew cases), and the OB04 obstacle module.

### OQ-32 · What happens between the Firecracker's two blasts? — ANSWERED
Superseded 13 Dec 2026 (owner decision, OQ-158, GDD row 158: "Rows 11 and 32 no longer apply"): there are no two blasts, so nothing happens between them. History below. Now IR-17, IR-24.
Decision: GDD › Rules clarifications › OQ-32 (Option B; first given in chat 27 Nov 2026): after the first blast, pieces fall, new pieces refill and all cascade matches resolve fully; then the second blast; Firecracker + Firecracker uses the same timing. Now in IR-17, IR-24. (Amended 3 Dec 2026 by OQ-115, GDD rows 04, 32, 44, 115 and 116, 4 Dec 2026: cascade matches still resolve between the blasts, but specials in them wait in the shared list instead of firing there.)

GDD says: Rules clarifications › OQ-11 "Hits the same centre cell after pieces have fallen"; Combos › "Firecracker + Firecracker | 5×5 double blast". Not covered: do new pieces drop in from the top before the second blast, do matches formed by that fall resolve before the second blast, and does the 5×5 combo follow the same timing?
- Option A: Fall and refill, then the second blast; matches formed by the fall wait until after the second blast; Firecracker + Firecracker uses the same timing.
- Option B: Fall, refill and all cascades resolve fully, then the second blast; Firecracker + Firecracker uses the same timing.
Blocks: IR-17 (tests near the top rows or where a match forms between blasts), IR-24 (piece-count tests).

### OQ-33 · Which pieces count as "of a colour" for the Jade Orb? — ANSWERED
Decision: GDD › Rules clarifications › OQ-33, with the Jade Orb row of Special pieces amended (Option A; first given in chat 27 Nov 2026): only plain pieces count toward "most common colour" and only plain pieces are cleared; coloured specials (Rockets, Firecrackers, Cranes) are left alone. Now in IR-18, IR-19, IR-25, IR-47. (Option A doesn't say whether plain pieces under an overlay count: OQ-42.)

GDD says: Special pieces › Orb "Clears every piece of the colour it's swapped with"; Interaction rules › "most common colour on the board"; Rules clarifications › OQ-18 "Rockets, Firecrackers and Cranes keep the colour they were made from and match like normal pieces". Not covered: whether coloured specials (and pieces under an overlay) count toward the most common colour, and whether the Orb clears (and so sets off) coloured specials of that colour.
- Option A: Only plain pieces count and are cleared; coloured specials are left alone.
- Option B: Every piece with that colour counts and is cleared, including coloured specials, which then fire as a chain (IR-41); covered pieces count too.
Blocks: IR-18, IR-19, IR-25, IR-47 (boards that hold coloured specials or covered pieces).

### OQ-34 · Paper Crane details — ANSWERED
Decision: GDD › Rules clarifications › OQ-34 (Option B; first given in chat 27 Nov 2026): (a) "closest" = straight-line distance; (b) hits left: dew = uncovered target cells left, lantern shrine = pieces still needed, drop items = items still to collect; (c) a shrine landing counts as the colour the shrine needs most of; (d) take-off counts as a special covering the Crane's own cell (the top obstacle layer there, e.g. goo underneath, takes one hit); (e) in Crane + Crane, the Crane the player dragged flies first. Now in IR-49, IR-48, IR-27. (A shrine needing two colours equally: OQ-43.)

GDD says: Rules clarifications › OQ-16 "It also clears its own starting cell when it takes off"; OQ-17 "the goal with the fewest hits left … Ties: closest to the Crane"; Interaction rules › "Dew goal: an uncovered target cell. Lantern shrine: counts as one piece of a colour it still needs"; "Crane swapped with another special … the other special fires first". Not covered: (a) how "closest" is measured; (b) how "hits left" is counted for dew, lantern-shrine and drop-item goals; (c) which colour a shrine landing counts as if the shrine still needs several; (d) whether take-off gives an underlay under the Crane a hit; (e) in Crane + Crane, which Crane is "the other special".
- Option A: (a) Steps along rows and columns (|dx| + |dy|); (b) dew = uncovered target cells left, shrine = pieces still needed, drop items = items still to collect; (c) the first needed colour in the order red, yellow, blue, green; (d) take-off clears the Crane only, no hit; (e) the Crane the player did not drag fires first.
- Option B: (a) Straight-line distance; (b) same as A; (c) the colour the shrine needs most of; (d) take-off counts as a special covering that cell (IR-09: underlay hit); (e) the dragged Crane fires first.
Blocks: IR-49 (distance, non-hit goals, shrine), IR-48 (take-off), IR-27 (Crane + Crane).

### OQ-35 · Gravity details — ANSWERED
Decision: GDD › Rules clarifications › OQ-35 (Option A; first given in chat 27 Nov 2026): (a) straight falls first, then diagonal slides, trying the upper-left before the upper-right; (b) every column refills at its top playable cell, and spawners add extra entry points; (c) a column whose top cell is not playable gets new pieces at its top playable cell. Now in IR-51. (Columns with a non-playable cell in the middle: OQ-45.)

GDD says: Rules clarifications › OQ-19 "a piece may slide in diagonally. New pieces drop in at the top of each column, or at spawner cells where the level has them". Not covered: (a) which diagonal is tried first (from the upper-left or the upper-right) and whether slides happen only after all straight falls; (b) on a level with spawners, do columns without a spawner still refill from the top; (c) where new pieces enter a column whose top cell is not playable.
- Option A: (a) Straight falls first, then slides, upper-left before upper-right; (b) yes, every column refills at its top playable cell and spawners add extra entry points; (c) at the column's top playable cell.
- Option B: (a) Straight falls first, then slides, alternating left and right column by column; (b) no, on spawner levels only spawner cells create pieces; (c) a column whose top cell is not playable gets no new pieces except by sliding.
Blocks: IR-51 (slide direction, spawner and gap tests).

### OQ-36 · Hoof Tap and other boosters on a cell with a piece and an obstacle layer — ANSWERED
Decision: GDD › Rules clarifications › OQ-36, with Meta & economy › Hoof Tap rewritten (Option A; first given in chat 27 Nov 2026): every booster (Hoof Tap included) follows IR-09 exactly: it clears the piece and gives the top obstacle layer one hit. Now in IR-36, IR-09.

Two parts of the GDD now read against each other:
- Meta & economy › Hoof Tap "Removes one single tile of the player's choice (a piece, or the top layer of one cell)"; Interaction rules › boosters "Like a special: one hit per cell, top layer only".
- Rules clarifications › OQ-09 "Pieces are not obstacle layers. A special clears the piece and gives one hit to the top obstacle layer in that cell".
For a piece on goo or under moss: does Hoof Tap (or Tail Slam / Bamboo Dash) clear only one thing, or the piece and one obstacle hit, as a special does?
- Option A: All boosters follow IR-09 exactly: clear the piece and give the top obstacle layer one hit.
- Option B: Tail Slam and Bamboo Dash follow IR-09; Hoof Tap removes only one thing: the top obstacle layer if there is one, otherwise the piece.
Blocks: IR-36 (cells holding both a piece and an obstacle layer).

---

## New questions from the MatchResolver build (27 Nov 2026)

### OQ-37 · Jade Orb + Jade Orb on a cell with two obstacle layers — ANSWERED
Decision: GDD › Rules clarifications › OQ-37, with both Orb + Orb rows amended (Option B; first given in chat 27 Nov 2026): top layer only, as for any special: moss over goo → the moss loses 1 and the goo is untouched. Now in IR-26. (The provisional code used Option A and must change.)

Two parts of the GDD read against each other:
- Interaction rules › "Jade Orb + Jade Orb | Clears the whole board, collects every collectible goal item (fragments included) and hits every obstacle once". Read literally, goo (OB10) under moss (OB03) is a second obstacle in that cell and also takes a hit.
- Interaction rules › "What a special hits | Each cell it covers takes one hit, on the top layer only (overlay, then content, then underlay)" with Rules clarifications › OQ-12 "A combo counts as one special". Read this way, only the moss is hit and the goo is untouched.
- Option A: Every obstacle on the board takes one hit, on every layer (moss over goo: both lose 1). A multi-cell obstacle still takes one hit in total.
- Option B: Top layer only, as for any special (moss over goo: moss loses 1, goo untouched).
Blocks: IR-26 (stacked-layer cells only). godot-engineer currently uses Option A provisionally.

### OQ-38 · Crane with no goal left: does healing dew count as a "remaining obstacle"? — ANSWERED
Decision: GDD › Rules clarifications › OQ-38 (Option B; first given in chat 27 Nov 2026): uncovered dew target cells count as remaining obstacles for a Crane with no goal left; the Crane landing there gives the cell dew. Now in IR-49, IR-53.

GDD says: Rules clarifications › OQ-17 "No goal left: the nearest remaining obstacle"; Obstacle set › OB04 "Healing dew … Matches made on dew spread it; cover the target cells" (listed as an obstacle, but it is something the player spreads, not removes); Interaction rules › "Dew goal: an uncovered target cell". Creep moss and creep goo clearly count (both are in the Obstacle set and are removed by hits); dew is not removed by hits, so "remaining" dew has no clear meaning, and what a hit on dew does is still OQ-31.
- Option A: Dew never counts as a remaining obstacle; a Crane with no goal left ignores dew cells (it may still land on one if another obstacle shares the cell).
- Option B: Uncovered dew target cells count as remaining obstacles; the Crane landing there gives the cell dew, as for a dew goal.
Blocks: IR-49 (no-goal case on boards with dew).

---

## New questions from applying the owner's answers to OQ-23 to OQ-38 (27 Nov 2026)

### OQ-39 · Continue offer: how many, what price, and what if declined? — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-39 (own wording, neither option): "39a: max 5, 39: 2nd-55h 500coins, 39c: attempt ends, goes back to retry screen, 39d: yes, shown but pop up says "you have less than 300 coins" and hence cannot be accepted, eventually have decline and go back to retry screen". In plain words: (a) at most 5 offers per attempt; (b) the 1st costs 300 coins, the 2nd to 5th cost 500 each ("2nd-55h" = "2nd–5th", confirmed by the owner in chat 27 Nov 2026: "Q39 and Q40 is correct"); (c) declining ends the attempt and goes to the retry screen; (d) a player with under 300 coins still sees the offer with "you have less than 300 coins", can't accept, can only decline → retry screen. Now in IR-37. (A player with 300–499 coins at a 500-coin offer: OQ-52.)

GDD › Interaction rules › "Continue offer | Always shown after a fail, whether or not the goals can still be reached, and offered at least twice per attempt (count, price and decline flow: open question OQ-39)"; Core gameplay › Fail flow "an optional '+5 moves' for coins, offered at least twice per attempt whatever the board state, then the retry screen"; Meta & economy › Continue "Optional '+5 moves' for 300 coins, offered at least twice per attempt (exact count and later prices: OQ-39)". The GDD (a94a7e4) still lists this as open. IR-37 now uses the literal reading: offered every time moves run out, at least the first and second time in an attempt, each "+5 moves for 300 coins". Not settled:
- (a) Is there a maximum? "At least twice" sets a minimum only.
- (b) Does the second offer cost 300 coins like the first?
- (c) If the player declines an offer, does the attempt end (GDD › Fail flow "then the retry screen"), or is the offer shown a second time for the same fail ("twice after failure")?
- (d) Is the offer shown to a player with fewer than 300 coins ("regardless of situation")?
- Option A: (a) exactly two offers per attempt; (b) 300 coins each; (c) declining goes straight to the retry screen; (d) shown, but it can't be accepted without 300 coins.
- Option B: (a) no limit: an offer every time moves run out; (b) 300 coins each; (c) a declined offer is shown once more before the retry screen; (d) not shown; straight to the retry screen.
Blocks: IR-37 (third-fail, decline and low-coin tests).

### OQ-40 · Direction of the win-finale Rockets — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-40 (neither option): "can it be random rockets: some row, some column". In plain words: each finale Rocket gets its own random direction, row or column, picked by the level's seeded random number generator (so tests and bot runs repeat exactly). Confirmed by the owner in chat 27 Nov 2026 ("Q39 and Q40 is correct"). Now in IR-16, IR-05. (Odds and mix: answered in OQ-53.)

GDD says: Core gameplay › "Leftover moves become Bamboo Rockets that fire for bonus coins"; Audio › "Leftover moves fire as rockets 0.15 s apart". OQ-24's chosen Option A said "finale Rockets: the owner picks one fixed direction", but no direction was picked.
- Option A: All finale Rockets are row Rockets.
- Option B: All finale Rockets are column Rockets.
Blocks: IR-16 (finale Rockets only), the win-finale code.

### OQ-41 · Locked covered pieces: matches, shuffle and the cell below — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-41: Option A. In plain words: (a) a covered piece in a match is cleared and its overlay takes one hit; the underlay below is not hit by that match; (b) the free shuffle leaves covered pieces where they are; (c) a locked piece acts as a blocker, so the cell below it is filled by a diagonal slide. Now in IR-54, IR-14, IR-15, IR-33, IR-51.

Owner decision (chat 27 Nov 2026 › OQ-29, Option A): a covered piece "can't be swapped and doesn't fall, but it can be part of a match". Not settled:
- (a) When a covered piece is part of a match, is the piece cleared, does the overlay take a hit, and does an underlay beneath it (e.g. goo) take the "match on top" hit (IR-15)?
- (b) Does the free shuffle (IR-33) move covered pieces? (OQ-22 says the shuffle moves "plain pieces and specials".)
- (c) A cell below a locked piece is emptied: the locked piece blocks the straight fall from above. Is that cell filled by a diagonal slide as if the locked piece were a blocker (IR-51), or does it stay empty?
- Option A: (a) the piece is cleared and the overlay takes one hit; the underlay below is not hit while the overlay was there; (b) the shuffle leaves covered pieces where they are; (c) the locked piece counts as a blocker, so the cell below fills by a diagonal slide.
- Option B: (a) the piece is cleared, the overlay takes one hit and the underlay below also takes one hit; (b) the shuffle may move covered pieces (the overlay stays in its cell); (c) the cell below stays empty until the overlay is gone.
Blocks: IR-54, IR-14 (matches through covered pieces), IR-33, IR-51.

### OQ-42 · Jade Orb and plain pieces under an overlay — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-42: Option B. In plain words: the Jade Orb ignores plain pieces under an overlay: they don't count toward "most common colour", aren't cleared or converted, and their cells (overlay included) are untouched. Jade Orb + Jade Orb still clears the whole board (IR-26). Now in IR-18, IR-19, IR-25, IR-47.

Owner decision (chat 27 Nov 2026 › OQ-33, Option A): "Only plain pieces count and are cleared". The question also asked about pieces under an overlay, which Option A doesn't mention (Option B said "covered pieces count too"). Rules clarifications › OQ-09: "A Jade Orb covers every cell whose piece it clears".
- Option A: Covered plain pieces count toward "most common colour" and are cleared; the Orb then covers that cell, so the overlay takes one hit (IR-09).
- Option B: Covered plain pieces neither count nor are cleared; their cells are untouched.
Blocks: IR-18, IR-19, IR-25, IR-47 (boards with covered pieces).

### OQ-43 · Crane landing on a shrine that needs two colours equally — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-43: Option B. In plain words: if a shrine needs two or more colours equally, the level's seeded random number generator picks which one the Crane landing counts as. (The Jade Orb's colour ties keep the fixed red, yellow, blue, green order, IR-47.) Now in IR-49.

Owner decision (chat 27 Nov 2026 › OQ-34, Option B (c)): a shrine landing counts as "the colour the shrine needs most of". Not settled: a shrine that still needs, say, 2 R and 2 B.
- Option A: Ties broken in the fixed order red, yellow, blue, green (as for the Jade Orb, IR-47).
- Option B: Ties broken by the level's seeded random number generator.
Blocks: IR-49 (shrine tie test only).

### OQ-44 · Do pieces fall, and cascades resolve, before a waiting special fires? — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-44: Option A. In plain words: before any waiting special fires (the swapped special, a matched special, a set-off special or a converted Orb special), pieces fall and new ones drop in, but new matches from that fall wait; they resolve only after every waiting special has fired. The Firecracker keeps its own rule: full cascades between its two blasts (IR-17). [Amended 3 Dec 2026, OQ-115: specials matched in those cascades now wait in the shared list.] Now in IR-39, IR-41, IR-21, IR-50, IR-25. (Whether the swapped or matched special itself falls in that fall: OQ-54.)

Owner decisions (chat 27 Nov 2026): OQ-26 Option A "matches made by the swap resolve first (clears, neighbour hits, new specials), then the special fires"; OQ-27 Option B "a set-off special … fires from that cell after the fall"; OQ-32 Option B (for the Firecracker) "Fall, refill and all cascades resolve fully, then the second blast". Not settled: (a) after a swap's match clears, do pieces fall before the swapped special fires; (b) after the first special in a chain, do cascade matches resolve before the set-off specials fire, or only the fall and refill?
- Option A: Only the fall and refill happen before a waiting special fires; cascade matches resolve after it has fired (swap: match clears, fall, refill, special fires, then cascades; chain: first special, fall, refill, set-off specials fire, then cascades).
- Option B: Fall, refill and all cascades resolve fully before a waiting special fires, as between the Firecracker's blasts.
Blocks: IR-39, IR-41, IR-21 (tests where a piece below the special is cleared, or where a match forms before a set-off special fires).

### OQ-45 · Columns with a non-playable cell in the middle — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-45: Option A. In plain words: falling pieces pass straight through a non-playable cell (a hole in the board) to the playable cells below it. Now in IR-51.

GDD says: Rules clarifications › OQ-19 "Pieces fall straight down; where a cell can't be filled from above because of a blocker, a piece may slide in diagonally". Owner decision (chat 27 Nov 2026 › OQ-35, Option A) covers a column whose **top** cell isn't playable, not a gap lower down (e.g. (3,4) not playable, (3,5) emptied).
- Option A: Pieces pass straight through non-playable cells to the playable cells below them.
- Option B: A non-playable cell stops straight falls like a blocker; the cells below it fill by diagonal slides.
Blocks: IR-51 (gap tests). Note: godot-engineer's provisional code lets pieces fall through holes (Option A).

### OQ-46 · Dew spreading onto cells that held no piece — CHANGED by owner decision 4 Dec 2026 (trial, revisit after playtest)
Superseded 13 Dec 2026 (owner decision, OQ-162, GDD row 162, trial): a special, combo or booster that clears a piece on a cell that had dew before it started gives dew to every playable cell it covers (was: one step from existing dew). Now IR-53.
Decision (changed 4 Dec 2026): GDD › Rules clarifications › rows 31 and 46 (owner decision, chat 4 Dec 2026, trial). In plain words: a special that clears a piece on a dew cell now spreads dew one step only: a playable cell it covers (cells where it only hit an obstacle or held a fragment or drop item included) gets dew only if it touches (up, down, left or right) a cell that had dew before the special fired. Reason given: one special flooded a whole dew goal, so dew levels were won with many moves to spare. Matches (row 31: every cell the match clears), goo (row 56) and Crane landings (row 49) are unchanged. Now in IR-53. Left open: which "before" applies to a Firecracker's second blast and to combos that fire in parts (OQ-118); hero boosters on dew (OQ-120).
Earlier decision (27 Nov 2026, replaced; kept for history): Owner decision, chat 27 Nov 2026 › OQ-46: "lets try B first". In plain words: when dew spreads from a special, every playable cell the special covers gets dew, including cells where it only hit an obstacle (e.g. a bramble) or held a fragment or drop item.

Owner decision (chat 27 Nov 2026 › OQ-31, Option A): "every cell cleared by that same match or special gets dew". A special's area can include cells with no piece (a bramble, a pillar, a cocoon, an empty cell), where the special only hits an obstacle.
- Option A: Only cells whose piece was cleared get dew.
- Option B: Every playable cell the special covers gets dew, including cells where it only hit an obstacle.
Blocks: IR-53 (specials whose area includes obstacle cells).

---

## New questions from godot-engineer's provisional choices (27 Nov 2026)

The code already does one option of each question below (marked "provisional"). Tests for the blocked part aren't written until the owner picks; if the owner picks another option, the code changes.

### OQ-47 · A chain inside a chain: which waiting special fires next? — ANSWERED (trial decision, revisit after playtest)
Decision: Owner decision, chat 27 Nov 2026 › OQ-47: "lets go with A first". In plain words: all set-off specials share one waiting list, and the lowest, then left-most one always fires next, even if it was set off earlier than another. In the example, C fires before B. Now in IR-41. Same as the provisional code.

GDD says: Rules clarifications › OQ-04 "It fires too (a chain), after the first special finishes". Owner decision (chat 27 Nov 2026 › OQ-27, Option B): "Set-off specials fire lowest, then left-most first". Not settled: when a set-off special, while firing, sets off a further special, does that new one wait its turn with the specials already waiting, or does it fire before them?
Example: tap a row Rocket at (0,4); it sets off column Rocket A at (2,4) and column Rocket C at (6,4). A fires first (same row, left-most) and its column sets off row Rocket B at (2,1). Who fires next, C or B?
- Option A (provisional, what the code does now): one shared waiting list; the lowest, then left-most waiting special always fires next. In the example C (row 4) fires before B (row 1).
- Option B: each set-off special finishes its own chain first (the specials it set off fire, lowest then left-most, before any special that was already waiting). In the example B fires before C.
Blocks: IR-41 (chains of 3 or more specials), IR-21.

### OQ-48 · Jade Orb + Rocket/Firecracker: where are the converted specials while they wait? — ANSWERED (trial decision, revisit after playtest)
Decision: Owner decision, chat 27 Nov 2026 › OQ-48: "A first". In plain words: the converted pieces leave the board straight away and their cells refill; each converted special then fires from the cell it was converted in, lowest then left-most, one finishing (with its fall and refill) before the next; with OQ-44 A, cascade matches wait until the last one has fired. Now in IR-25. Same as the provisional code.

GDD says: Combos › "Jade Orb + special | Every piece of the most common colour becomes that special and fires". Owner decisions (chat 27 Nov 2026): OQ-27 Option B "lowest, then left-most first"; OQ-32 Option B (pieces fall, refill and cascades resolve between a Firecracker's two blasts). So pieces can fall while converted specials are still waiting their turn. Not settled: can a waiting converted special be moved by those falls?
- Option A (provisional, what the code does now): every converted piece leaves the board at once (like a lifted set-off special, IR-41) and its cell refills by normal falling; each then fires from the cell it was converted in, lowest then left-most, each finishing (falls included) before the next.
- Option B: converted specials stay on the board as specials and fall like other pieces; each fires from the cell it is in when its turn comes (turn order fixed at conversion: lowest, then left-most); a blast that covers a waiting converted special doesn't set it off (it is already part of the combo).
Note: whether cascade matches resolve between converted specials follows the answer to OQ-44.
Blocks: IR-25 (any test where pieces below a converted special are cleared before it fires), IR-45 with IR-25.

### OQ-49 · Crane landing on an uncovered dew target: is the piece there cleared? — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-49: Option B. In plain words: a Crane landing on an uncovered dew target acts like a special on that cell (the piece there is cleared) and also gives the cell dew. Same for the no-goal dew landing (OQ-38). Now in IR-48, IR-53, IR-49.

GDD says: Rules clarifications › OQ-16 "Gives one hit to its target cell, or collects the fragment or drop item there"; OQ-09 "A special clears the piece and gives one hit to the top obstacle layer". Owner decision (chat 27 Nov 2026 › OQ-31, Option A): "a Crane landing on an uncovered target cell gives it dew". Not settled: is the dew given instead of the normal hit (the piece there stays), or as well as it (the piece is cleared, as a special covering the cell would do)?
- Option A (provisional, what the code does now, and how IR-48's "or otherwise" currently reads): the landing gives the cell dew only; the piece there stays.
- Option B: the landing counts as a special covering the cell (the piece there is cleared, IR-09) and the cell gets dew.
Blocks: IR-48, IR-53, IR-49 (the piece in the landing cell on dew-goal and no-goal dew landings).

### OQ-50 · Lantern shrine (OB05): what do specials and matches do to it? — ANSWERED in part (trial decision, revisit after playtest)
Superseded in part 13 Dec 2026 (owner decision, OQ-161, GDD row 161): a special on the shrine now lowers its hp by 1 AND fills 1 needed colour (the colour it needs most, ties as for a Crane landing). Now IR-55; the Crane landing is unchanged (one piece, no hp loss).
Decision: Owner decision, chat 27 Nov 2026 › OQ-50: "A first". In plain words: (a) a special covering a shrine lowers its `hp` by 1 (once per special) and doesn't change the colours it still needs. Option A left (b), how matches fill a shrine, undecided; that part (and what lights the shrine) was then answered in OQ-55. Now in IR-55.

GDD says: Obstacle set › OB05 "Lantern shrine … Collect the colours it shows to light it"; Interaction rules › Crane "Lantern shrine: counts as one piece of a colour it still needs"; "What a special hits | Each cell it covers takes one hit"; "Which obstacles are multi-cell | … any obstacle drawn across 2 or more cells". The brief gives shrines an `hp` field. Nothing says (a) what a special's hit does to a shrine, or (b) how pieces are "collected" into it. OB05 debuts at level 10, so this blocks levels 10–12, 16, 20, 24, 25 and later.
- Option A (provisional, what the code does now for (a)): (a) a special's hit lowers the shrine's `hp` by 1 (one hit per special, IR-10) but doesn't change the colours it still needs; (b) not decided (the code doesn't fill shrines from matches yet).
- Option B: (a) a special's hit counts as one piece of the colour the shrine needs most, as for a Crane landing (IR-49); (b) each piece of a needed colour in a match next to the shrine fills it by one.
- Option C: (a) specials don't affect a shrine at all (only collected colours and the Crane landing light it); (b) every matched piece of a needed colour anywhere on the board fills it by one.
(For (b) the owner may also mix: e.g. Option A's (a) with Option B's (b).)
Blocks: the OB05 obstacle module; no IR for OB05 exists yet beyond IR-11 (multi-cell) and IR-49 (Crane landing).

---

## New question from checking the GDD update a94a7e4 (27 Nov 2026)

### OQ-51 · Is the continue offer shown after quitting mid-level? — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-51: Option A. In plain words: the "+5 moves" offer appears only when moves run out; quitting goes straight to the fail result (life lost except on finales, first try used), with no offer. Now in IR-37, IR-38.

Two parts of the GDD, read together, give an odd result:
- Interaction rules › "Continue offer | Always shown after a fail, whether or not the goals can still be reached, and offered at least twice per attempt"; Rules clarifications › OQ-23 "Always after a fail, whether or not the goals can still be reached".
- Interaction rules › "Quitting mid-level | Counts as a fail: costs a life (except on finales) and counts as that level's first try".
Read literally, a player who quits would be offered "+5 moves" (they may still have moves left). Core gameplay › Fail flow describes the offer only for running out of moves ("an optional '+5 moves' for coins … then the retry screen").
- Option A: The offer appears only when moves run out; quitting goes straight to the fail result (life lost, first try used), with no offer.
- Option B: Quitting also shows the offer (e.g. "Keep playing with +5 moves?") before the quit is confirmed; declining it completes the quit as a fail.
Blocks: IR-37 (which fails trigger the offer), IR-38 (quit flow).

---

## New questions from applying the owner's answers to OQ-39 to OQ-50 (27 Nov 2026)

### OQ-52 · Continue offers 2–5: a player with 300–499 coins — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-52: Option A. In plain words: a player who can't pay an offer still sees it; the message names that offer's price ("you have less than 300 coins" for the 1st, "you have less than 500 coins" for the 2nd to 5th); only Decline works, which goes to the retry screen. Now in IR-37.

Owner decision, chat 27 Nov 2026 › OQ-39: "2nd-55h 500coins" (read as 2nd–5th cost 500) and "39d: yes, shown but pop up says "you have less than 300 coins" and hence cannot be accepted, eventually have decline and go back to retry screen". The low-coin answer names 300, the price of the 1st offer. A player with, say, 400 coins at the 2nd offer can't pay 500, but "you have less than 300 coins" would be untrue. (A player under 300 at a later offer is covered: shown, can't accept, decline only; the message text is the same question.)
- Option A: The offer is shown; the message names that offer's price ("you have less than 500 coins"); only Decline works → retry screen.
- Option B: The offer is not shown when the player can't afford a 500-coin offer; the attempt goes straight to the retry screen (the low-coin pop-up is only for the 300-coin 1st offer).
Blocks: IR-37 (later-offer low-coin test only).

### OQ-53 · Win-finale Rockets: odds and mix of row and column — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-53: Option A. In plain words: each finale Rocket's direction is its own 50/50 pick from the level's seeded random number generator; a finale can by chance be all rows or all columns. Now in IR-16.

Owner decision, chat 27 Nov 2026 › OQ-40: "can it be random rockets: some row, some column". Not settled: whether each Rocket's direction is an independent 50/50 pick (so a finale could, by chance, be all rows), or whether a finale with 2 or more Rockets must contain at least one row and one column ("some row, some column").
- Option A: Each finale Rocket independently: row or column, 50/50, from the level's seeded random number generator; all-row or all-column finales can happen.
- Option B: Same seeded random picks, but a finale with 2 or more Rockets always contains at least one row and at least one column Rocket (e.g. if all picks match, the last Rocket is flipped).
Blocks: IR-16 (finale odds/mix tests only).

### OQ-54 · During the fall before a waiting special fires: do the swapped and matched specials fall? — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-54: Option A. In plain words: when a swap makes a match, the swapped special, and any coloured special that is part of a match, is lifted off the board as the match resolves (like a set-off special); its cell refills in the fall, and it fires from the cell it was in right after the swap (or where it was matched). In the example the Rocket fires from (4,4). Now in IR-39, IR-50, IR-48 (a lifted Crane's take-off cell).

Owner decision, chat 27 Nov 2026 › OQ-44, Option A: "swap: match clears, fall, refill, special fires, then cascades". GDD › Rules clarifications › OQ-26 "each special fires from the cell it sits in"; OQ-04 lifts only specials *set off by another special*. Not settled:
- (a) A swapped special that is not in the swap's match, when that match clears the cell below it. Example: column Rocket at (4,5), R at (4,4), R at (2,5),(3,5). Swap (4,5)→(4,4): the Rocket is now at (4,4) and R at (2,5),(3,5),(4,5) clear. In the fall, does the Rocket drop to (4,5) (and fire along column 4 from there), or stay put? (For a column Rocket the column is the same; for a row Rocket or a Firecracker the area changes.)
- (b) A coloured special that is part of a match (IR-50): does it leave its cell when the match clears (so pieces fall into that cell before it fires), or stay on the board as a piece during the fall?
- Option A: Both are lifted off the board as the match resolves, like a set-off special (IR-41): their cells refill in the fall, and each fires from the cell it was in right after the swap.
- Option B: Both stay on the board as pieces until they fire: they fall like any piece and fire from the cell they are in when their turn comes.
Blocks: IR-39 (tests that clear a cell below the swapped special), IR-50 (piece counts for matched specials).

### OQ-55 · Lantern shrine (OB05): how matches fill it, and what lights it — ANSWERED (rest settled by OQ-59, OQ-61)
Decision: Owner decision, chat 27 Nov 2026 › OQ-55: Option A. In plain words: (a) each piece of a colour the shrine still needs, in a match next to it, fills it by one; (b) the shrine is lit when it needs no more colours or its `hp` reaches 0, whichever comes first; (c) a Crane landing counts as one piece of a needed colour and doesn't lower `hp`. Now in IR-55, IR-48, IR-49, IR-14. Parts Option A doesn't settle (which pieces of the match count, whether a match also lowers `hp`, what a lit shrine leaves on the board): OQ-59.

Owner decision, chat 27 Nov 2026 › OQ-50: Option A, whose part (b) said "not decided (the code doesn't fill shrines from matches yet)". GDD › Obstacle set › OB05 "Collect the colours it shows to light it"; Interaction rules › Crane "Lantern shrine: counts as one piece of a colour it still needs"; the shrine also has an `hp` that specials lower (IR-55). Not settled:
- (a) How a matched piece is "collected" into the shrine.
- (b) What lights (completes) the shrine: every colour collected, `hp` reaching 0, or either.
- (c) Does a Crane landing on a shrine also lower its `hp`, as a special hit (IR-48), or only count as one piece of a colour (IR-49)?
- Option A: (a) each piece of a needed colour in a match next to the shrine fills it by one; (b) the shrine is lit when every colour is collected or its `hp` reaches 0, whichever comes first; (c) the landing counts as one piece only, no `hp` loss.
- Option B: (a) every matched piece of a needed colour anywhere on the board fills it by one; (b) the shrine is lit only when every colour is collected (`hp` 0 just stops special hits from doing anything more); (c) the landing counts as one piece and also lowers `hp` by 1.
(The owner may also mix parts.)
Blocks: IR-55, IR-48 (shrine landing), the OB05 obstacle module (levels 10–12, 16, 20, 24, 25 and later).

---

## New questions from the rules-keeper's gap check (27 Nov 2026)

### OQ-56 · Healing dew spreading onto a creep goo cell — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-56: Option A. In plain words: goo blocks dew. The goo takes its hit from that match or special first; if the goo survives, the cell gets no dew this time; if the hit removed it, the cell gets dew. Now in IR-53, IR-15.

Parts that, read together, leave this open:
- GDD › Board layers & obstacles › Cell layer model › "1 · Underlay | Creep goo, healing dew | Matching on top of it" (one underlay layer per cell).
- `research/match-villains/level_agent_brief.md` › schema › "`underlay`: `.` = none; `1`–`3` = OB10 with that many hp; `s` = OB04 already covering that cell (a seed)" (one character per cell, so a cell can't start with both).
- Owner decision, chat 27 Nov 2026 › OQ-46 (Option B): "Every playable cell the special covers gets dew, including cells where it only hit an obstacle"; GDD › Rules clarifications › OQ-31 "every cell cleared by that match or special gets dew".
So a match or special that spreads dew can cover a cell that still holds goo. Not settled: does that cell get dew, and what happens to the goo? (The same match or special also hits that goo by IR-15 / IR-09, which may or may not clear it.)
- Option A: Goo blocks dew. The goo takes its hit first; if the goo survives, the cell gets no dew this time; if that hit cleared it, the cell gets dew.
- Option B: Dew replaces goo. The cell gets dew and any goo left there is removed; the removed goo counts as cleared for a goo goal.
- Option C: Both can sit in one cell during play (the one-underlay limit applies to level files only). The goo keeps its hp and stays the layer that takes hits; the cell also counts as covered for a dew goal.
Blocks: IR-53 (dew spreading onto goo cells), IR-15 (goo hit vs dew on the same cell), the OB04/OB10 obstacle modules and any level mixing dew and goo. No current test case puts dew next to goo, so no "Blocked by" line was added.

### OQ-57 · A cascade special made on a covered cell whose overlay survived — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-57: Option A. In plain words: the special appears in that cell under the overlay and is locked like any covered piece: it can't be swapped, doesn't fall and can't be tapped; another special can still set it off, and a coloured one can still be matched by colour. Now in IR-54, IR-40, IR-42, IR-43, IR-02, IR-33, IR-50.

Parts that, read together, leave this open:
- GDD › Rules clarifications › OQ-02 "in cascades, on the lowest then leftmost cell of the match (the crossing cell for an L or T)"; OQ-25 "A special whose match doesn't include the player's cell | Uses the cascade placement".
- GDD › Rules clarifications › OQ-29 "Pieces under an overlay (moss, shutter) | Locked: can't be swapped and don't fall, but can be part of a match. A cell emptied under a surviving overlay refills by normal falling".
- GDD › Core gameplay › "Specials fire when matched, swapped or tapped (tap costs a move)".
A cascade match (or a start-cell match, IR-43) can include a covered piece, and the placement cell can be that covered cell. If its overlay survives the match's hit (e.g. moss hp 2), OQ-29 says the cell refills by falling, while OQ-02 says the special appears there. Not settled: (a) does the special appear in that cell, (b) if so, is it locked like a covered piece, and (c) can the player tap it?
- Option A: The special appears there, under the overlay, locked like any covered piece: it can't be swapped, doesn't fall and can't be tapped; it can still be set off by another special (IR-41) or matched by colour (IR-50).
- Option B: The special appears there and can't be swapped or fall, but can be tapped (a tap is not a swap); tapping it costs a move as usual.
- Option C: A special never appears in a covered cell: it goes on the next cell of the match in placement order (lowest, then left-most) that has no overlay; the covered cell refills by falling as OQ-29 says. (If every cell of the match is covered, the owner would need to say what happens.)
Blocks: IR-40 (placement), IR-42 and IR-43 (cascade and start-cell specials), IR-54 (locked pieces), IR-33 (whether a covered special counts as "a special to tap" when checking for no possible move). No current test case makes a special on a covered cell, so no "Blocked by" line was added.

### OQ-58 · Win finale: where does each finale Rocket appear? — ANSWERED (rest settled by OQ-60)
Decision: Owner decision, chat 27 Nov 2026 › OQ-58: Option A. In plain words: each finale Rocket replaces an uncovered plain piece picked by the level's seeded random number generator (drawn after its direction); if none is left, it still earns its 5 coins and appears on a random playable cell (seeded). Now in IR-16, IR-05. Parts Option A doesn't settle (what the fallback Rocket does to what is in its cell; whether the board settles between finale Rockets): OQ-60.

GDD says (and nothing more about placement):
- Core gameplay › Rules › "Win: all goals done before moves run out. Leftover moves become Bamboo Rockets that fire for bonus coins ("Forest Festival" finale)."
- Feel, juice & sound › "Win finale | Leftover moves fire as rockets 0.15 s apart".
- Meta & economy › Coins › "Win = 20 + 5 per finale rocket".
- Owner decision, chat 27 Nov 2026 › OQ-40: each Rocket's direction is random (seeded). Placement was not asked.
Not settled: (a) which cell each finale Rocket appears in (and so which row or column it clears); (b) what happens if there are more leftover moves than cells that can hold one.
godot-engineer's provisional choice (in the code now) is Option A.
- Option A: Each Rocket replaces a random uncovered plain piece, picked by the level's seeded random number generator (a second draw after the direction). If no uncovered plain piece is left, the Rocket still counts for coins but appears on any random playable cell (owner to confirm).
- Option B: Each Rocket appears on a random playable cell (seeded), whatever is there: a plain piece, special, covered piece, fragment or drop item. (A special there would be set off; a fragment or drop item must never be destroyed, so these would need excluding: owner to confirm.)
- Option C: No board placement: each Rocket flies in from off the board (e.g. from the moves counter) along a random row or column (seeded), and that whole line is hit; nothing on the board is replaced.
Blocks: IR-16 (finale Rockets' firing cell and line), IR-05 (finale Rockets only), the win-finale code and its tests (`tests/match_resolver/test_finale_rockets.gd`). Coins (5 per Rocket) are the same under every option.

---

## New questions from applying the owner's answers to OQ-51 to OQ-58 (27 Nov 2026)

### OQ-59 · Lantern shrine: which match pieces count, do matches lower hp, and what a lit shrine leaves — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-59: Option A. In plain words: (a) if any piece of a match touches the shrine, every piece of a needed colour in that match fills it; (b) matches never lower the shrine's `hp`, only specials do; (c) a lit shrine is removed and its cells become open cells that fill by falling. Now in IR-55, IR-14, IR-49.

Owner decision, chat 27 Nov 2026 › OQ-55 (Option A): "(a) each piece of a needed colour in a match next to the shrine fills it by one; (b) the shrine is lit when every colour is collected or its `hp` reaches 0, whichever comes first". GDD › Board layers & obstacles › Cell layer model › "2 · Content | A piece, a blocker, a container or a drop item | Matching / adjacent matches / specials"; Obstacle set › OB05 "Collect the colours it shows to light it". Not settled:
- (a) A match where only some pieces touch the shrine (e.g. R at (2,5),(3,5),(4,5) under a 2×2 shrine at (3,3)–(4,4): (3,5) and (4,5) touch it, (2,5) doesn't). Do all 3 R count, or only the 2 that touch?
- (b) Does a match next to the shrine also lower its `hp` by 1, like any adjacent-match obstacle (IR-14)? Option A only says matches fill it; if not, `hp` falls only from specials.
- (c) Once lit, what is left on the board: is the shrine removed, so its cells become open cells that fill by normal falling, or does it stay as a lit, inert blocker?
- Option A: (a) every piece of a needed colour in the match counts, as long as at least one piece of the match touches the shrine; (b) no, matches only fill colours; `hp` falls only from specials; (c) the shrine is removed and its cells become open cells that fill by normal falling.
- Option B: (a) only pieces of a needed colour that themselves touch the shrine count; (b) yes, the match also gives the shrine one hit (`hp` −1, once per match, IR-14); (c) the shrine stays on the board as a lit blocker that nothing can hit any more.
(The owner may also mix parts.)
Blocks: IR-55 (partly-touching matches, `hp` after a match, the board after lighting), IR-14 (shrine), IR-49 (whether a lit shrine's cells can be Crane targets), the OB05 module.

### OQ-60 · Win finale: the fallback Rocket's cell, and settling between finale Rockets — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-60: Option A. In plain words: (a) the fallback Rocket replaces nothing; it fires from its cell and whatever is there is treated like any cell a special hits (IR-09: piece cleared, special set off, fragment or drop item stays, top layer hit); (b) finale Rockets go one at a time, and the board settles fully before the next Rocket is drawn. Now in IR-16.

Owner decision, chat 27 Nov 2026 › OQ-58 (Option A): "If no uncovered plain piece is left, the Rocket still counts for coins but appears on any random playable cell"; GDD › Interaction rules › "Soul fragments and drop items | Never destroyed by any special, combo or board clear"; Feel, juice & sound › "Win finale | Leftover moves fire as rockets 0.15 s apart". Not settled:
- (a) The fallback cell may hold a special, a covered piece, a fragment, a drop item or an obstacle, or be empty. What happens to it? (A fragment or drop item must never be destroyed, IR-28.)
- (b) With 2 or more leftover moves: is each Rocket placed and fired, and the board settled (fall, refill, cascades, set-off specials) before the next Rocket's draws, or are all Rockets placed first and then fired 0.15 s apart?
- Option A: (a) the Rocket doesn't replace anything: it fires from that cell, and whatever is there is treated as IR-09 says (piece cleared, special set off, fragment or drop item stays, top layer hit); (b) one at a time: each Rocket is drawn, placed and fired, and the board settles fully, before the next Rocket's draws.
- Option B: (a) the fallback draw skips cells holding a fragment, drop item or obstacle; a special or covered piece there is replaced without firing (the overlay stays); (b) all Rockets are drawn and placed first (in order), then fire one after another; the board settles only after the last one.
Blocks: IR-16 (fallback cell; finale tests with 2+ leftover moves that check cells or pieces), the win-finale code.

### OQ-61 · Lantern shrine: does a coloured special in a match next to it fill the shrine? — ANSWERED
Decision: Owner decision, chat 27 Nov 2026 › OQ-61: Option A. In plain words: a coloured special in a match next to the shrine counts like a plain piece of its colour (in the example the shrine fills by 3), even though it is lifted rather than cleared. Now in IR-55, IR-50. IR-50's piece count (11) is unchanged.

GDD › Rules clarifications › OQ-18 "Rockets, Firecrackers and Cranes keep the colour they were made from and match like normal pieces"; OQ-33 (Jade Orb only) "Only plain pieces count towards the most common colour, and only plain pieces are cleared". Owner decision, chat 27 Nov 2026 › OQ-54 (Option A): matched specials are "lifted off the board as the match resolves, like a set-off special"; OQ-55 (Option A): "each piece of a needed colour in a match next to the shrine fills it by one". Settled: a lifted special is not a cleared piece (IR-50, IR-41, IR-09). Not settled: e.g. R at (2,5), red row Rocket at (3,5), R at (4,5), next to a shrine that needs 3 R: does the shrine fill by 3 or by 2?
- Option A: The lifted special counts: every piece of a needed colour in the match, specials included, fills the shrine by one (shrine fills by 3).
- Option B: Only the plain pieces that are cleared count; a lifted special fills nothing (shrine fills by 2).
Blocks: IR-55 (matches containing a coloured special next to a shrine), the OB05 module. Doesn't block the IR-50 piece count (11).

---

## New questions from the GoalTracker build (27 Nov 2026)

### OQ-62 · What is one unit of a goal's count? — ANSWERED (trial decision, revisit after playtest)
Decision: Owner decision, chat 28 Nov 2026 › OQ-62: Option A, "for now". In plain words: one unit of a goal = one obstacle fully gone (a bramble with no layers left, a moss cell removed, a goo cell cleared, a pillar ground down completely, a creature freed, an idol cleared, a shrine lit, a drop item collected, a cell given dew); a goal's count must equal the number placed. Now in IR-61 (new), IR-56, IR-49. (Dew goals still wait for OQ-66.)

Parts that read against each other:
- GDD › Core gameplay › "Goals are always obstacles to clear, free or collect (see the obstacle table)".
- `level_agent_brief.md` §4 Goals › "Goal count must equal what is placed on the board (or what generators can produce)."
- `level_agent_brief.md` §6 › "Each goal count is achievable: placed hp/items ≥ the goal".
- `level_agent_brief.md` §5 example: two OB06 pillars with `"hp": 4` each, and the goal `{"obstacle": "OB06", "count": 4}` (2 pillars, 8 hp: matches neither reading). Plan: level 13 "OB06 x2", level 10 "OB05 x1", level 1 "OB02 x17".
"Must equal what is placed" reads as counting obstacles; "placed hp ≥ the goal" reads as counting hits. GoalTracker can't count progress until this is fixed.
- Option A: One unit = one obstacle fully gone: a bramble cell with no layers left, a moss cell removed, a goo cell cleared, a pillar ground down completely, a creature freed, an idol cleared, a shrine lit, a drop item collected, a cell given dew. The count must equal the number placed.
- Option B: One unit = one hit removed: each bramble layer, moss hp, goo hp, pillar hp, creature wrap and idol hit counts 1; a shrine lit, a drop item collected and a cell given dew count 1 each. The count may be lower than the total hp placed; the goal is done when the count is reached.
Blocks: IR-56, IR-57 (tests with obstacles of hp ≥ 2), IR-49 ("hits left" for obstacle goals), GoalTracker, the validator and every level file.

### OQ-63 · Goals finished by the last move — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-63: Option A. In plain words: everything a move does (its matches, cascades and specials) counts for that move; finishing the goals on the last move is a win with 0 finale Rockets (win coins 20). Now in IR-56, IR-57, IR-16.

GDD › Core gameplay › Rules › "Win: all goals done before moves run out." A move is used when the swap or tap is accepted (IR-01, IR-02), so while the last move's matches and cascades resolve, moves left is already 0. If that last move finishes the last goal, have the goals been done "before moves run out"?
- Option A: Yes: everything a move does (its matches, cascades and specials) counts for that move; finishing the goals on the last move is a win with 0 finale Rockets (win coins 20).
- Option B: No (literal reading): the goals must be done while at least one move is left; finishing them on the last move is a fail and the continue offer is shown.
Blocks: IR-56, IR-57.

### OQ-64 · When are win and fail checked during a resolve? — ANSWERED (CHANGED by the owner, 28 Nov 2026)
Decision (current): Owner decision, chat 28 Nov 2026 › OQ-72, changing OQ-64: "I would like the whole match to apply and the rest continued because that is the satisfaction level." In effect Option A for the win: when the last goal is done, the whole winning match or special applies, and the rest of that move's resolve continues (falls, refills, waiting specials, second blasts, cascades, free shuffle); the win is declared only once the move has fully settled, and then the finale starts on that settled board. The fail is still checked only after the move has fully settled. No longer a trial decision. Now in IR-56, IR-57, IR-16, IR-49.
Addition (owner, chat 28 Nov 2026, after playtesting levels 6–10): the win itself is unchanged (declared after the settle), but each goal now gets a "goal done" event the moment its count is reached, before the rest of the move's events (IR-56; two goals in one hit: OQ-101 ANSWERED, goal-bar order).
History: earlier the same day the owner chose Option B "for now" (trial): the win declared the moment the last goal is done, the rest of the resolve dropped, the finale starting on the board as it was. That answer is replaced; the IR changes are in the CHANGELOG (28 Nov 2026).

GDD › Core gameplay › Rules › "Win: all goals done before moves run out"; Feel, juice & sound › "Rule: game logic resolves instantly; a separate animation and sound queue plays the results". One move's resolve can have many steps (cascades, set-off specials, a Firecracker's second blast, a free shuffle: IR-17, IR-32, IR-33, IR-41). Not settled:
- (a) If the last goal is done part-way through a resolve, does the rest of that resolve (waiting specials, second blasts, cascades) still happen before the win and the finale?
- (b) Is the fail (moves 0, a goal not done) checked only after the last move's resolve has fully settled, including any free shuffle?
- Option A: Both are checked only once the move's resolve has fully settled; the rest of the resolve always plays out (e.g. a waiting Crane still flies, aiming as IR-49's no-goal case says), then the win or fail follows.
- Option B: The win is declared the moment the last goal is done: the rest of that resolve is dropped and the finale starts on the board as it is; the fail is checked once the resolve has fully settled.
Blocks: IR-56, IR-57 (event order), the finale start (IR-16).

### OQ-65 · How the fragment is written in `goals`, and does it also count for another goal? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-65: Option B ("Basically fragment is part of the goal and must be completed to pass"). In plain words: (a) the fragment is an obstacle goal entry with a flag, e.g. `{"obstacle": "OB07", "count": 1, "fragment": true}`; (b) freeing the fragment's cocoon (or collecting its drop item) also counts toward a plain OB07 (or OB11) goal on the same level. The brief's schema is owner-only, so the schema line is in the round-5 update list. Now in IR-31, IR-56, IR-61. (Which cocoon or drop item holds the fragment in the level file: OQ-71.)

- GDD › Technical design › Level format › "plus one Mythic field: `"fragment": {"guardian": "rat", "scripted": true}` on fragment levels. A fragment level also lists the fragment in goals, inside the tier's goal count."
- `level_agent_brief.md` §5 › goals are only `{"obstacle": "OB06", "count": 4}`.
- GDD › Soul fragments › "sealed in a creep cocoon (OB07 behaviour) … it can also be an OB11 drop item". Plan: level 26 (fragment level) "OB07 x25"; level 45 "OB11 x1".
Not settled: (a) what the fragment's goal entry looks like and how it says where the fragment is; (b) whether freeing the fragment's cocoon also counts toward an OB07 creature goal on the same level (and a fragment drop item toward an OB11 hatchling goal).
- Option A: (a) its own entry, e.g. `{"fragment": "rat", "count": 1}`, with the cocoon or drop item placed through `objects` / `spawn` marked as the fragment; (b) no: the fragment counts only for the fragment goal.
- Option B: (a) an obstacle entry with a flag, e.g. `{"obstacle": "OB07", "count": 1, "fragment": true}`; (b) yes: it also counts toward a plain OB07 or OB11 goal on the same level.
(The owner may mix parts. The brief is owner-only, so any schema change is the owner's edit.)
Blocks: IR-31, IR-56 (fragment goals), IR-58, LevelLoader, the validator, levels 26, 30, 33, 35, 38, 40, 45, 50.

### OQ-66 · Dew goal: which cells are targets, and do seed cells count? — ANSWERED (trial decision, revisit after playtest)
Decision: Owner decision, chat 28 Nov 2026 › OQ-66: Option A, "let's try A for now". In plain words: every playable cell is a dew target; a dew goal's progress is the number of playable cells that have dew, and seed cells (`s`) count from the start. For the Crane, a dew goal's "hits left" is the number of playable cells without dew. Now in IR-61, IR-53, IR-49. (New gaps from it: OQ-73, OQ-74.)

Earlier note (28 Nov 2026): the owner asked what seed cells are. In plain words: a **seed cell** is a cell that already has healing dew under it when the level starts. The level file marks it with `s` in the `underlay` rows (brief §5: "`s` = OB04 already covering that cell (a seed)"). Dew spreads outward from these cells when matches or specials clear pieces on them (IR-53). The question is whether those starting cells already count toward a dew goal like "cover 51 cells" (Option A) or only cells that get dew during play count (Option B). Dew-goal tests stay blocked.

- GDD › Obstacle set › OB04 "Matches made on dew spread it; cover the target cells"; Interaction rules › Crane "Dew goal: an uncovered target cell".
- `level_agent_brief.md` §5 › "`s` = OB04 already covering that cell (a seed)"; §4 › "OB04 spread goals must not exceed 90% of playable cells". Plan: "OB04 x51".
The schema has no field marking target cells. Not settled: is every playable cell a target, and do seed cells count toward the goal from the start?
- Option A: Every playable cell is a target; progress = playable cells that have dew, seed cells included from the start.
- Option B: Every playable cell is a target, but only cells that get dew during play count; seed cells don't.
Blocks: GoalTracker (dew goals), IR-49 (dew "uncovered target cells left"), the validator's 90% check, levels 4–6, 12, 30, 38, 40, 44, 45.

### OQ-67 · Does using a hero booster use a move? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-67: Option A. In plain words: using Hoof Tap, Tail Slam, Bamboo Dash or Feather Fan uses no move. Now in IR-62 (new), IR-34, IR-35, IR-36, IR-56, IR-57.

GDD › Meta & economy › Booster unlocks gives each booster's effect and price but says nothing about moves; Core gameplay › Rules › "Specials fire when matched, swapped or tapped (tap costs a move)" covers specials only.
- Option A: Using Hoof Tap, Tail Slam, Bamboo Dash or Feather Fan uses no move.
- Option B: Each booster use costs one move, like a tap.
Blocks: IR-34, IR-35, IR-36 (moves after a booster), IR-57 (can a booster at 1 move cause a fail), GoalTracker.

### OQ-68 · Colour goals ("collect N red") in the MVP — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-68: Option A. In plain words: no colour goals in levels 1–50; GoalTracker supports obstacle goals only (one of which may carry the fragment flag, OQ-65). Now in IR-61.

GDD › Core gameplay › "'collect N red' style goals are only used in tutorials". The brief's schema has only obstacle goals, and the plan lists only obstacle goals for levels 1–50, including the special tutorials (levels 2, 3, 5, 6).
- Option A: No colour goals in levels 1–50; GoalTracker supports obstacle goals (and the fragment goal) only.
- Option B: GoalTracker supports colour goals (e.g. `{"color": "red", "count": 20}`, one per matched piece of that colour); the owner names the levels that use them.
Blocks: GoalTracker goal types, LevelLoader.

### OQ-69 · How many goals on easy and medium levels? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-69: Option A. In plain words: use the tier table: easy levels have 1–2 goals, medium levels 2–3. Now in IR-59.

- GDD › Core gameplay › "Goals per level: 1 on intro levels, 1–3 on regular levels, 3–4 on hard levels, 4 on finales".
- GDD › Level progression › Level tiers › Easy "1–2", Medium "2–3".
An easy level with 3 goals is allowed by the first and refused by the second; so is a medium level with 1 goal.
- Option A: Use the tier table: easy 1–2, medium 2–3.
- Option B: Any regular level (easy or medium) may have 1–3.
Blocks: IR-59 (easy with 3, medium with 1), the validator.

### OQ-70 · Moves run out and a continue is accepted: is a life lost? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-70: Option A. In plain words: a life is lost only when the attempt ends in a fail (a declined offer, moves out a 6th time, or a quit); at most one life per attempt; an attempt won after continues costs no life. Now in IR-60.

- GDD › Meta & economy › Lives "lose one on fail, except on chapter finales".
- GDD › Interaction rules › "Continue offer | Always shown after a fail" (so running out of moves is called a fail even before the offer); Core gameplay › Fail flow "an optional '+5 moves' for coins … then the retry screen".
Not settled: does the life go when moves first run out (even if the player buys +5 moves and then wins), or only when the attempt ends on the retry screen?
- Option A: Only when the attempt ends in a fail (declined offer, moves out a 6th time, or a quit): at most one life per attempt; an attempt won after continues costs no life.
- Option B: One life the first time moves run out in an attempt, even if a continue is accepted and the level is then won; later run-outs in the same attempt cost nothing more.
Blocks: IR-60 (accept-then-win and accept-then-fail tests), SaveService.

---

## New questions from applying the owner's answers to OQ-62 to OQ-70 (28 Nov 2026)

### OQ-71 · Which cocoon or drop item holds the fragment in the level file? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-71: Option A. In plain words: the fragment's cocoon is one of the OB07 entries in `objects`, with `"fragment": true`; for a fragment drop item, `spawn.drop_items` gets `"fragment_item": n` (the n-th item spawned carries it). The brief's schema is owner-only, so the schema lines are in the round-6 update list below. Now in IR-31, IR-61, IR-58.

Parts that, read together, leave this open:
- GDD › Technical design › Level format › "plus one Mythic field: `"fragment": {"guardian": "rat", "scripted": true}` on fragment levels".
- `level_agent_brief.md` §5 › "`objects`: one entry per blocker"; "`spawn.drop_items`: e.g. `{"type":"OB11","total":3,"max_on_board":1,"exit_columns":[2,6]}`".
- Owner decision, chat 28 Nov 2026 › OQ-65 (Option B): the goal entry is `{"obstacle": "OB07", "count": 1, "fragment": true}`, and the fragment's cocoon or drop item also counts toward a plain OB07 / OB11 goal.
The goal entry says what kind of obstacle holds the fragment, not which one. Level 26 is planned with "OB07 x25", so LevelLoader can't tell which cocoon holds the fragment; from level 38, which spawned drop item carries it is also not said. (The schema is in the owner-only brief.)
- Option A: Mark the object itself: the fragment's cocoon is one of the OB07 entries in `objects`, with `"fragment": true`; for a fragment drop item, `spawn.drop_items` gets e.g. `"fragment_item": n` (the n-th item spawned carries it).
- Option B: Put the position in the level's `fragment` field, e.g. `"fragment": {"guardian": "rat", "scripted": true, "x": 4, "y": 4}` (the OB07 entry in `objects` at that cell holds it); for a drop item, e.g. `"fragment": {…, "drop_item": n}`.
Blocks: LevelLoader, the validator (a plain OB07 / OB11 goal's count with the fragment's cocoon or item included, IR-31, IR-61), levels 26, 30, 33, 35, 38, 40, 45, 50. GoalTracker tests are not blocked (they set the fragment up directly).

### OQ-72 · The win "moment": does the rest of the winning step still happen? — ANSWERED (beyond Option A; changes OQ-64)
Decision: Owner decision, chat 28 Nov 2026 › OQ-72: "I would like the whole match to apply and the rest continued because that is the satisfaction level." In plain words: more than Option A: the whole match or special that finishes the last goal applies, and everything after it in that move (falls, refills, waiting specials, second blasts, cascades, free shuffle) still happens; the win comes once the move has fully settled. This replaces the trial answer to OQ-64. Now in IR-56, IR-16, IR-57, IR-49.

Question as asked: Owner decision, chat 28 Nov 2026 › OQ-64 (Option B, trial): "The win is declared the moment the last goal is done: the rest of that resolve is dropped and the finale starts on the board as it is". A single step of a resolve can do several things at once: one match clears 3+ pieces, gives neighbour hits to several obstacles and may make a special (IR-14, IR-40); one special (or one Firecracker blast) covers many cells (IR-09). Not settled: if the last goal is done by one part of such a step (e.g. a row Rocket's cell (2,4) frees the last creature, and the Rocket also covers (3,4)–(8,4)), does the rest of that same step still happen before the win?
- Option A: The step finishes: the whole match (its clears, neighbour hits and any special it makes) or the whole special or blast is applied, then the win is declared; everything after that step (falls, refills, waiting specials, second blasts, cascades) is dropped.
- Option B: The win is declared at the exact hit or collection that finishes the last goal; the rest of that match or special is not applied (its other cells keep their pieces and layers).
Blocks: IR-56 and IR-16 tests where the step that finishes the last goal also covers other cells or obstacles (board state at the finale start). No current test case depends on it.

---

## New questions from applying OQ-66, OQ-71 and OQ-72 (28 Nov 2026)

### OQ-73 · Can a goal's progress go past its count, and what does the goal counter show? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-73: Option A. In plain words: progress stops at the count: GoalTracker reports e.g. 72/72 and the counter shows the goal as done; extra dew is not counted. Now in IR-61, IR-53, IR-56.

Parts that, read together, leave this open:
- Owner decision, chat 28 Nov 2026 › OQ-66 (Option A, trial): dew progress = "playable cells that have dew, seed cells included from the start"; `level_agent_brief.md` §4 › "OB04 spread goals must not exceed 90% of playable cells". So a dew goal's count is below the number of cells that can get dew.
- Owner decision, chat 28 Nov 2026 › OQ-72: after the last goal is done "the rest continued", so more dew can spread in the same move after the goal is met (and one dew-spreading match or special can pass the count by itself).
- GDD › Feel, juice & sound › "Collect ring … as pieces fly to the goal counter" says there is a counter, not what it shows once a goal is done.
Example: goal OB04 count 72; 70 cells have dew; a row Rocket on dew gives 5 more cells dew. For other goals the count equals the number placed (IR-61), so they can't pass it. Whether the level is won is the same either way (the owner: "it shouldn't matter for a win").
- Option A: Progress stops at the count: GoalTracker reports 72/72 and the counter shows the goal as done; extra dew is not counted.
- Option B: Progress keeps counting: GoalTracker reports 75/72 (done = progress ≥ count); the counter shows the goal as done (e.g. a tick) rather than the number.
Blocks: GoalTracker's progress value for dew goals past the count, the goal counter UI. Not the win (IR-56).

### OQ-74 · A dew goal already met by its seed cells at the start — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-74: Option A. In plain words: the validator rejects a dew goal whose count is not more than the number of seed cells, so the count must need at least one new dew cell. Now in IR-61, IR-53, IR-56. The brief's §4/§6 needs a matching line (round-7 list below).

Parts that, read together, leave this open:
- Owner decision, chat 28 Nov 2026 › OQ-66 (Option A, trial): seed cells count toward the dew goal from the start.
- `level_agent_brief.md` §4 › "OB04 spread goals must not exceed 90% of playable cells" (a top limit only); §6 › "OB04 count ≤ 90% of playable cells". Nothing sets a bottom limit.
- GDD › Core gameplay › Rules › "Win: all goals done before moves run out" (a win comes after a move, IR-56).
Example: 5 seed cells and a goal OB04 count 4: the goal is done before the first move. Nothing says whether the validator allows this.
- Option A: Validator rejects a dew goal whose count is not more than the number of seed cells (the count must need at least one new dew cell).
- Option B: Allowed: the dew goal simply starts done; the level is won once the other goals are done (or, if it is the only goal, after the first move settles).
Blocks: the validator's dew check (bottom limit), GoalTracker on a goal that is done at the start. Not the current dew tests (all start below the count).

---

## New questions from the LevelLoader check (28 Nov 2026)

Found while checking `level_agent_brief.md` §5 (the level JSON schema) against the spec for the LevelLoader build. IR-63 to IR-71 hold what the GDD and brief do settle.

### OQ-75 · Which obstacle debuts at level 7 and which at 17: creature (OB07) or moss (OB03)? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-75: Option B (2026-11-28). In plain words: the plan stands: moss (OB03) debuts at 7, creature (OB07) at 17; the owner will change the GDD's Debut column to match (round-8 list below). Now in IR-67. New question from this: OQ-83 (the level 10 story beat).

Parts that disagree:
- GDD › Board layers & obstacles › Obstacle set › "7 | OB07 · container release | Mummified creature" and "17 | OB03 · cover cluster | Creep moss".
- `levels_1_100_plan.csv` › row 7 "7,1,intro,…,OB03 x36,OB03" and row 17 "17,1,intro,…,OB07 x24,OB07"; rows 8, 9 and 15 use OB03 and rows 18–20 use OB07.
- GDD › Board layers & obstacles › "10 debut in the MVP … following `levels_1_100_plan.csv`", while `level_agent_brief.md` intro says "debut levels are in the GDD's obstacle table, which wins over this file and the plan".
Under the GDD table, plan levels 8, 9 and 15 use moss before it debuts, and level 7 teaches the wrong obstacle.
- Option A: The GDD table stands (creature at 7, moss at 17); the owner re-plans rows 7–20 of the plan CSV.
- Option B: The plan stands (moss at 7, creature at 17); the owner changes the GDD's Debut column for OB07 and OB03.
Blocks: IR-67 tests for OB03 and OB07; level-designer for levels 7–20. Not LevelLoader.

### OQ-76 · Does a retry start with the same pieces as the last attempt? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-76: Option A (2026-11-28). In plain words: each attempt gets a new seed, so a retry shows a new random starting board and new refills; tests and the bot pass a seed in to repeat a run exactly. Now in IR-72, IR-71, IR-69.

GDD says: Core gameplay › "Every level starts with at least 3 valid moves, no pre-made matches"; several rules use "the level's seeded random number generator" (finale Rockets, Crane shrine ties, IR-16, IR-49). Nothing says where the seed comes from or whether it changes between attempts. The file lists no piece colours (only optional `fixed_tiles`), so the starting pieces are random.
- Option A: Each attempt gets a new seed: a retry shows a new random starting board (and new refills). Tests and the bot pass a seed in to repeat a run exactly.
- Option B: The seed is fixed per level (e.g. from its id): every attempt starts with the same board, and the same moves give the same refills.
Blocks: an IR-71 test on the starting pieces after a retry. Not the rest of LevelLoader.

### OQ-77 · How the level file lists the colours a lantern shrine (OB05) needs — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-77: Option A (2026-11-28). In plain words: a count per colour on the object, `"needs": {"red": 2, "blue": 1}`; the colours must be among the level's colours. Now in IR-73, IR-66, IR-55. Missing/empty `needs` or a count of 0: OQ-88 (c).

GDD says: Obstacle set › OB05 "Collect the colours it shows to light it"; IR-55 tests use shrines that "still need 2 R and 1 B". `level_agent_brief.md` §5 gives OB05 only `type`, `x`, `y`, `w`, `h`, `hp`; no field says which colours, or how many of each, it needs.
- Option A: A count per colour on the object, e.g. `{"type": "OB05", "x": 3, "y": 3, "w": 2, "h": 2, "hp": 3, "needs": {"red": 2, "blue": 1}}`.
- Option B: A list with one entry per piece needed, e.g. `"needs": ["red", "red", "blue"]`.
Either way, the colours must be among the level's `colors` (IR-68). Blocks: loading OB05 (levels 10, 11, 12, 16, 20, 24, 25, 27, 32, 33, 35, 38, 49). The rest of LevelLoader can be built.

### OQ-78 · Paper-screen lantern (OB08): how it is written in the file, and which layers it fills — ANSWERED (trial)
Decision: Owner decision, chat 28 Nov 2026 › OQ-78: Option B, "for now" (2026-11-28; trial, revisit after playtest). In plain words: the lantern is a content obstacle (no piece in its cell) with `"color"` and `hp`; adjacent matches or specials take the screen off (its hp), then an adjacent match of its colour lights it (goal +1). Now in IR-74 (new OB08 behaviour rule), IR-66, IR-14, IR-54, IR-61, IR-49. Parts this doesn't settle: OQ-84.

GDD says: Obstacle set › "22 | OB08 · shutter + colour | Paper-screen lantern | Open the screen, then match its colour to light it"; Cell layer model › "3 · Overlay | Cover clusters, shutters"; Rules clarifications › OQ-29 "Pieces under an overlay (moss, shutter)". The brief's schema has no colour field, and nothing says what is under the screen (a piece, or the lantern itself), what opens it (hits, `hp`) or what "match its colour" means once open. The spec has no OB08 behaviour rule yet (this also affects MatchResolver).
- Option A: The screen is an overlay with `hp`, over a plain piece (locked like moss, IR-54); the entry has a `"color"`; once the screen is gone, a match of that colour that includes the cell lights it (goal +1).
- Option B: The lantern is a content obstacle (no piece in its cell) with `"color"` and `hp`: adjacent matches or specials take the screen off (its `hp`), then an adjacent match of its colour lights it (goal +1).
Blocks: loading OB08 (levels 22–25, 39, 40, 43, 45–47, 49, 50) and every OB08 rule. The rest of LevelLoader can be built.

### OQ-79 · When and where drop items (OB11) appear — ANSWERED (trial)
Decision: Owner decision, chat 28 Nov 2026 › OQ-79: Option B, trial (2026-11-28): "Let's try B; if it is too easy during test, we move to A." In plain words: the first `max_on_board` items are placed in the top row at the start (seeded columns); after that each collected item is replaced at the next refill at the top of a random column (seeded), until `total` have appeared. Now in IR-75, IR-31, IR-69. Parts this doesn't settle: OQ-85.

GDD says: Obstacle set › OB11 "Bring it to the bottom row to collect it"; `level_agent_brief.md` §5 › "`spawn.drop_items`: e.g. `{"type":"OB11","total":3,"max_on_board":1,"exit_columns":[2,6]}`". Nothing says whether any are on the board at the start, in which column a new one enters, or when (only that at most `max_on_board` are on the board and `total` appear in all).
- Option A: None at the start. Whenever fewer than `max_on_board` are on the board and fewer than `total` have appeared, the next refill brings one in at the top playable cell of a random column (seeded) in place of a new piece.
- Option B: The first `max_on_board` items are placed in the top row at the start (seeded columns); after that, each collected item is replaced at the next refill at the top of a random column (seeded), until `total` have appeared.
Blocks: loading and spawning drop items (levels 34–36, 38, 39, 45, 48, 50), IR-31's `fragment_item` spawn order in play. Not the rest of LevelLoader.

### OQ-80 · `fixed_tiles`: which tile names exist, and what colour a fixed special has — ANSWERED (trial)
Decision: Owner decision, chat 28 Nov 2026 › OQ-80: Option A, trial (2026-11-28): "move to B during test if too easy". In plain words: names `red`, `yellow`, `blue`, `green`, `line_h`, `line_v`, `firecracker`, `crane`, `orb`; a coloured special takes an optional `"color"`, random (seeded) if absent; only on cells that would hold a piece (under moss allowed). Now in IR-76, IR-69. `"color"` on an `orb`: OQ-88 (b).

`level_agent_brief.md` §5 says only: "`fixed_tiles`: optional pre-placed colours or power-ups, e.g. `{"x":4,"y":8,"tile":"line_h"}`". Rules clarifications › OQ-18: "Rockets, Firecrackers and Cranes keep the colour they were made from". So a fixed Rocket needs a colour, and the names for colours, column Rockets, Firecrackers, Cranes and Jade Orbs aren't given; nor whether a fixed tile may sit in a cell under moss or on an obstacle.
- Option A: Names `red`, `yellow`, `blue`, `green`, `line_h`, `line_v`, `firecracker`, `crane`, `orb`; a coloured special takes an extra `"color"` field, and gets a random colour (seeded) if it has none; only on cells that would hold a piece (under moss allowed).
- Option B: The same names, but `"color"` is required on every Rocket, Firecracker and Crane (the validator rejects one without it); fixed tiles never go under moss.
Blocks: loading any `fixed_tiles` entry other than the `line_h` example (and that entry's colour). The plan lists no fixed tiles in levels 1–50, so not LevelLoader's core.

### OQ-81 · Smaller schema gaps — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-81: Option A for all parts (2026-11-28). In plain words: (a) a 3-colour level names its colours, e.g. `"color_set": ["red","yellow","blue"]`; (b) underlay on a `.` cell is rejected; (c) no spawners in levels 1–50, no field yet; (d) `hp` 1–3 for OB03, OB05, OB06 and OB07. Now in IR-68, IR-65, IR-64, IR-66. Parts this doesn't settle: OQ-87 (the brief's own OB06 example has `hp` 4), OQ-88 (a) (`color_set` on a 4-colour level).

(a) Which 3 colours a 3-colour intro level uses. GDD › Core gameplay "4 colours on every level (3 only on a very cramped intro level)". (b) May `underlay` mark goo or dew on a `.` cell? Brief §6 only forbids objects on `.` cells. (c) Spawner cells: IR-51 and GDD › Rules clarifications › OQ-19 refer to "spawner cells where the level has them" and Cell layer model › "0 · Floor | … spawner, exit", but `cells` has only `#` and `.`. (d) The allowed `hp` for OB03, OB05, OB06 and OB07 (the GDD gives only OB02 "up to 3 layers", OB10 `1`–`3` and OB12 "2").
- Option A: (a) the level file says which, e.g. `"color_set": ["red", "yellow", "blue"]`; (b) no, rejected; (c) no spawners in levels 1–50, so no field is needed yet; (d) 1–3 for all four.
- Option B: (a) always red, yellow and blue (green dropped); (b) allowed but ignored; (c) add a cell character, e.g. `S` = playable spawner cell; (d) no limit beyond `hp` ≥ 1.
Blocks: (a) 3-colour levels (none in the plan for 1–50); (b), (d) validator checks; (c) any spawner level. None blocks LevelLoader's core.

### OQ-82 · Where pre-level booster and streak-chest specials appear on the starting board — ANSWERED (owner changed Option A)
Decision: Owner decision, chat 28 Nov 2026 › OQ-82: Option A, modified by the owner (2026-11-28): "Rocket's direction would be towards direction with highest number of targets". In plain words: each special replaces a random plain piece of the finished starting board (seeded), not under moss, taking that piece's colour; the board still has no match; the Rocket is a row or column Rocket, whichever of its row and its column holds more goal obstacles. A tie was not settled by the owner: the producer proposed a seeded 50/50, recorded as provisional (AI) pending owner confirmation in OQ-86. Now in IR-77. Later the same day the owner confirmed the seeded 50/50 and the target counting (OQ-86 (a) A, (b) A).

GDD says: Meta & economy › Booster unlocks › "16 | Pre-level boosters | Start with a Rocket + Crane, or a Firecracker"; Currencies › "Win streak | 6 wins in a row: a chest drops a free Rocket and Crane onto the next board". Nothing says which cells they take, their colour, or the Rocket's direction.
- Option A: Each replaces a random plain piece of the finished starting board (seeded), not under moss, taking that piece's colour; the Rocket's direction is 50/50 (seeded); the board still has no match.
- Option B: They are placed before the random fill, on random free cells (seeded) with a random colour, and the fill avoids making a match with them.
Blocks: pre-level boosters and the streak chest at load. Both are on CLAUDE.md's cut list if a milestone slips. Not LevelLoader's core.

---

## New questions from applying the owner's answers to OQ-75 to OQ-82 (28 Nov 2026)

### OQ-83 · The level 10 story beat needs a freed creature, but creatures now debut at 17 — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-83: Option A (2026-11-28). In plain words: the "First freed creature tells of a dark beast at the river" beat moves to level 17, the creature intro (owner-only GDD edit, round-8 list item 18). Noted in IR-67; no rule depends on it.

Parts that disagree:
- GDD › Story › Story beats › "10 | First freed creature tells of a dark beast at the river | Short dialogue".
- Owner decision, chat 28 Nov 2026 › OQ-75 (Option B): creature (OB07) debuts at 17; `levels_1_100_plan.csv` has no OB07 before row 17 (row 10 is "OB05 x1").
No creature can be freed in levels 1–16, so the level 10 beat can't happen as written.
- Option A: Move the beat to the first level where a creature is freed (level 17, the creature intro), with the owner's wording.
- Option B: Keep the beat at level 10 and reword it so it doesn't need a freed creature (e.g. it follows the first lantern shrine lit, which debuts at 10).
Blocks: the level 10 / 17 dialogue only. No IR and no LevelLoader test depends on it.

### OQ-84 · Paper-screen lantern (OB08): parts OQ-78's answer doesn't settle — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-84: (a) A, (b) B, (c) B, (d) B, (e) A (2026-11-28). In plain words: a lit lantern is removed and its cell fills by falling; a match of the lantern's colour that takes the screen's last hit also lights it; a special, combo, booster or Orb + Orb covering an open lantern lights it; a Crane landing is one screen hit on a closed lantern and lights an open one; `hp` 1–3 and `"color"` one of the level's colours. Now in IR-74, IR-49, IR-66. The lantern itself stays a trial (OQ-78).

Parts that, read together, leave this open:
- Owner decision, chat 28 Nov 2026 › OQ-78 (Option B, trial): "adjacent matches or specials take the screen off (its `hp`), then an adjacent match of its colour lights it (goal +1)".
- GDD › Obstacle set › OB08 "Open the screen, then match its colour to light it"; OB05 (the other lantern) "a lit shrine is removed and its cells fill by normal falling".
- GDD › Interaction rules › "Where the Paper Crane flies" and Rules clarifications › OQ-17, OQ-34 (hits left per goal type; OB08 is not named).
- `level_agent_brief.md` §5 gives `hp` ranges only for OB02, OB10 and OB12; OQ-81 (d) set 1–3 for OB03, OB05, OB06, OB07, not OB08.
(a) What a lit lantern leaves.
- Option A: It is removed and its cell fills by normal falling (like a lit shrine).
- Option B: It stays on the board, lit, as a blocker with no piece; it is no longer an obstacle (not hit, not a Crane target).
(b) The match that takes the screen's last hit is of the lantern's colour.
- Option A: It only opens the screen; a later match of its colour lights it.
- Option B: It opens the screen and lights the lantern in the same match.
(c) A special (or combo, booster, Orb + Orb) covering an open lantern.
- Option A: Nothing happens; only a match of its colour lights it.
- Option B: It lights the lantern.
(d) The Paper Crane and an OB08 goal.
- Option A: Hits left = remaining screen `hp` + 1 for each unlit lantern; a landing acts like a special covering the cell (one screen hit; on an open lantern, as (c) says).
- Option B: Like a shrine landing: on a closed lantern it is one screen hit; on an open lantern it counts as a match of its colour and lights it.
(e) Allowed values.
- Option A: `hp` 1–3; `"color"` one of the level's colours (as OB05 `needs`, IR-73).
- Option B: `hp` ≥ 1 with no top limit; `"color"` one of the level's colours.
Blocks: IR-74 tests for these parts, IR-49 for OB08 goals, the validator's OB08 checks; levels 22–25, 39, 40, 43, 45–47, 49, 50. The rest of IR-74 can be built.

### OQ-85 · Drop items (OB11): parts OQ-79's answer doesn't settle — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-85: Option A for (a), (b), (c) and (d) (2026-11-28). In plain words: starting items go in the top playable cell of different columns whose top cell holds an uncovered plain piece; a replacement enters in the same refill, in a column that gets a new piece then; items collected in the same move are all replaced in that refill, in different columns; starting items are numbered left to right. Now in IR-75, IR-76, IR-69. Left as "Not yet specified" in IR-75 (minor, level-designer avoids them): more items to replace than columns refilling; numbering of two items entering in the same refill. Fewer eligible starting columns than `max_on_board`: SETTLED, owner decision, chat 28 Nov 2026: the validator rejects the level (now in IR-75).

Parts that, read together, leave this open:
- Owner decision, chat 28 Nov 2026 › OQ-79 (Option B, trial): "The first `max_on_board` items are placed in the top row at the start (seeded columns); after that, each collected item is replaced at the next refill at the top of a random column (seeded), until `total` have appeared".
- GDD › Rules clarifications › OQ-35 "Every column refills at its top playable cell" (IR-51); `cells` may make row 0 of a column a `.` cell (IR-64); row 0 may hold an obstacle, moss or a fixed tile (IR-66, IR-76).
(a) Where the starting items go when row 0 of a column is not a plain uncovered piece.
- Option A: In each column's top playable cell; only columns whose top playable cell holds an uncovered plain piece (no obstacle, no moss, no fixed tile) can be picked.
- Option B: Only row 0 cells that are playable and hold an uncovered plain piece can be picked; the validator rejects a level with fewer such cells than `max_on_board`.
(b) Which column a replacement item may enter.
- Option A: Picked (seeded) among the columns that get a new piece in that refill, so it always enters in that refill.
- Option B: Picked (seeded) among all columns; if that column gets no new piece in that refill, the item enters at the next refill that brings a new piece into it.
(c) Two or more items collected in the same move.
- Option A: All are replaced in the same refill, each in a different column.
- Option B: One item enters per refill until the board is back to `max_on_board`.
(d) How the items placed together at the start are numbered (for `fragment_item`, IR-31).
- Option A: Left to right.
- Option B: In the order the seed draws their columns.
Blocks: IR-75 tests on these parts; `fragment_item` on levels with `max_on_board` ≥ 2. Levels with `max_on_board` 1 on a full top row are not blocked.

### OQ-86 · Pre-level / streak-chest Rocket: a tie between row and column, and what counts as a "target" — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-86: (a) A, (b) A (2026-11-28). In plain words: a tie (0 and 0 included) is a seeded 50/50, now an owner decision, no longer provisional; each goal obstacle with a cell in the line counts once, dew counts the line's playable cells without dew, each drop item counts 1. Now in IR-77.

Parts that, read together, leave this open:
- Owner decision, chat 28 Nov 2026 › OQ-82 (Option A, changed): "Rocket's direction would be towards direction with highest number of targets" (read by the producer as: row or column, whichever line holds more goal obstacles).
- GDD › Meta & economy › Booster unlocks › "Start with a Rocket + Crane, or a Firecracker"; Currencies › Win streak "a chest drops a free Rocket and Crane onto the next board". Neither says a direction.
(a) Row and column hold the same number (including 0 and 0). The producer proposed a seeded 50/50; that is a provisional AI choice, not an owner decision.
- Option A: Seeded 50/50 (the producer's proposal).
- Option B: A fixed side on a tie, e.g. always a row Rocket.
(b) What counts as a target in a line. Both options count only obstacles of the level's goals; say so if non-goal obstacles should count too.
- Option A: Each goal obstacle with at least one cell in the line counts once (a 2×2 pillar crossing the row = 1); dew goal: playable cells in the line without dew; drop items on the board: 1 each.
- Option B: Count cells: each cell in the line holding a goal obstacle counts (a 2×2 pillar with 2 cells in the row = 2); dew and drop items as in A.
Blocks: IR-77 tests on ties and on multi-cell, dew and drop-item lines. IR-77's single-cell bramble tests are not blocked.

### OQ-87 · Petrified pillar `hp`: 1–3 (OQ-81) or 4 (the brief's example)? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-87: Option B (2026-11-28). In plain words: OB06 allows `hp` 1–4; OB03, OB05 and OB07 stay 1–3; the brief's example stands. Now in IR-66.

Parts that disagree:
- Owner decision, chat 28 Nov 2026 › OQ-81 (Option A (d)): `hp` "1–3 for all four" (OB03, OB05, OB06, OB07).
- `level_agent_brief.md` §5 example › `{"type": "OB06", "x": 1, "y": 0, "w": 1, "h": 4, "hp": 4}` (both pillars in the example have `hp` 4).
OQ-81 did not quote this example (the rules-keeper missed it), so the answer may not have meant to rule it out.
- Option A: 1–3 stands for OB06; the owner changes the brief's example to `hp` 3 or less.
- Option B: OB06 allows 1–4 (OB03, OB05, OB07 stay 1–3); the example stands.
Blocks: the validator's check for OB06 `hp` 4 only. Spec tests that used the example's `hp` 4 now use 3 (valid either way).

### OQ-88 · Smaller gaps from OQ-77, OQ-80 and OQ-81 — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-88: Option A for all parts (2026-11-28). In plain words: the validator rejects a `color_set` on a 4-colour level, a `"color"` on an `orb` tile, and an OB05 entry with a missing or empty `needs` or a count of 0. Now in IR-68, IR-76, IR-73.

- OQ-81 (Option A (a)): a 3-colour level names its colours in `color_set`. (a) May a 4-colour level carry a `color_set`?
- OQ-80 (Option A): "a coloured special takes an extra `"color"` field"; IR-50: the Jade Orb has no colour. (b) What about a `"color"` on an `orb` tile?
- OQ-77 (Option A): `"needs": {"red": 2, "blue": 1}`; GDD › OB05 "Collect the colours it shows to light it". (c) An OB05 entry with no `needs`, an empty `needs`, or a colour with count 0?
- Option A: (a) rejected; (b) rejected; (c) rejected (every shrine needs at least 1 piece of each colour it names).
- Option B: (a) allowed but ignored; (b) allowed but ignored; (c) allowed: no colours means it is lit only when its `hp` reaches 0; a 0 count is ignored.
Blocks: validator checks only. Not LevelLoader for valid files.

---

## New questions from the SaveService check (28 Nov 2026)

### OQ-89 · Lives refill clock: closed game, when it starts, clock changes, a new player's lives — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-89: Option A (2026-11-28). In plain words: lives refill on real time while the game is closed; the countdown starts when lives drop below 5, each life back starts the next 20 minutes, another loss doesn't restart it, it stops at 5 or when all 5 are bought; a clock moved back gives nothing until it catches up (and never takes a life); a new player starts with 5. Now in IR-81, IR-78. Left as "Not yet specified" in IR-81 (minor): whether the countdown pauses during unlimited lives; buying all 5 at 5 lives. Both settled by the owner, chat 28 Nov 2026: the countdown does not run during unlimited lives and a fresh one starts when they end; buying at 5 lives is refused with "You already have 5 lives" (IR-81, IR-80).

GDD says: Meta & economy › Lives › "5 max; … refill 1 per 20 min, or buy all 5 back for 150 coins". CLAUDE.md › Owner decisions › "Lives: 5 max, 1 back every 20 min". Nothing says whether the 20 minutes pass while the game is closed, when a countdown starts, what a changed device clock does, or how many lives a new player starts with.
(a) Does the refill run while the game is closed? (b) When does a 20-minute countdown start? (c) The device clock is moved back or forward. (d) A new player's lives.
- Option A: (a) Yes, by real time: on opening, every full 20 minutes since the saved time gives a life (up to 5). (b) It starts when lives first drop below 5; each life that comes back starts the next 20 minutes; losing another life doesn't restart it; it stops at 5 lives (and when all 5 are bought). (c) Clock moved back: no lives come back until the clock passes the saved time again, and no life is ever taken away; clock moved forward: lives come back as the clock says. (d) 5.
- Option B: (a) No, only time with the game open counts. (b) Each life lost starts a new 20 minutes for that life. (c) Not an issue (only open-game time counts). (d) 5.
Blocks: IR-81's refill tests beyond "one life, game open"; SaveService's refill code. Not SaveService's core (saving, loading, coins, lives lost, fragments, progress).

### OQ-90 · Starting a level with 0 lives, and chapter finales — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-90: Option B (2026-11-28). In plain words: no level can be started or retried at 0 lives unless unlimited lives are running, except the finales 25 and 50, which can be played at 0 lives; at 0 lives the retry screen offers only waiting or buying all 5. Now in IR-81, IR-79.

GDD says: Meta & economy › Lives › "lose one when an attempt ends in a fail … chapter finales cost no life on a fail"; Research basis › "Top complaints: … lives lock-out"; Retention test › "Track how many players quit within 2 sessions after running out of lives on levels 15 or 20". The GDD never says that a level needs a life to start, nor whether a finale (where a fail costs nothing) does.
- Option A: No level can be started (or retried) with 0 lives unless unlimited lives are running (IR-81); finales too. At 0 lives the retry screen offers only waiting or buying all 5 for 150 coins.
- Option B: As A, except the chapter finales (25 and 50) can be started and retried with 0 lives, since a fail there costs no life.
Blocks: SaveService's "can this level start?" check and the retry screen at 0 lives. Not SaveService's core.

### OQ-91 · Unlimited lives after a chapter finale: on a win only? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-91: Option A (2026-11-28). In plain words: only winning a chapter finale gives the 10 minutes of unlimited lives, counted in real time from the win (game open or closed); a failed finale gives none. Now in IR-81, IR-60. Left as "Not yet specified" in IR-81 (minor): an attempt started during the 10 minutes that fails after they run out.

GDD says: Meta & economy › Lives › "10 min of unlimited lives after each chapter finale"; Fairness rules › "the unlimited-lives grant shows as a badge on the map". "After each chapter finale" could mean after winning it, or after any attempt at it. In the MVP only level 25 matters (after 50 there is no level to play, IR-79).
(a) What gives the 10 minutes? (b) Do they pass while the game is closed?
- Option A: (a) Only winning the finale (once, since it can't be replayed). (b) Yes, real time from the win (as OQ-89 (a) A).
- Option B: (a) Every finale attempt that ends, won or failed. (b) Only time with the game open counts.
Blocks: IR-81's unlimited-lives tests beyond "won at T, game open". Not SaveService's core.

### OQ-92 · The app is closed or killed mid-level — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-92: Option A (2026-11-28). In plain words: closing or killing the app mid-level counts as a quit: a fail, a life lost where a fail would cost one, the first try used and logged, the streak reset; on the next launch the player is on the map. Now in IR-38, IR-86, IR-84, IR-78. Left as "Not yet specified" in IR-38 (minor): a killed attempt from inside the unlimited-lives window whose next launch comes after it ended.

GDD says: Interaction rules › "Quitting mid-level | Counts as a fail: costs a life (except on finales) and counts as that level's first try"; Retention test › "Log per player: … mid-level quits". It doesn't say whether closing the app, a crash, or the phone killing it in the background is a quit. Coins spent on continues and boosters used in that attempt stay spent under both options.
- Option A: It counts as a quit (IR-38): a fail, a life lost (not on finales), the streak back to 0, the first try used and logged; on the next launch the player is on the map (the level is not resumed).
- Option B: It doesn't count: no life lost, no attempt logged, streak unchanged; on the next launch the level starts fresh as if never begun (the attempt is not resumed).
Blocks: SaveService's start-of-attempt record and what it does on launch. Not the rest of SaveService's core.

### OQ-93 · Booster unlocks and paid uses — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-93: Option A for (a), (b), (c) and (d) (2026-11-28). In plain words: a booster unlocks when level N is first started (usable on N); a paid use is paid at the moment of use (nothing bought ahead; the save counts free uses left); one pre-level booster per attempt; it is spent per attempt (a retry needs another). Now in IR-82, IR-83, IR-80. Left as "Not yet specified" in IR-83 / IR-84 (minor): a pre-level booster on the streak-chest board. Settled by the owner, chat 28 Nov 2026: allowed; the chest's Rocket and Crane are placed after the booster's specials (IR-83, IR-84, IR-77).

GDD says: Meta & economy › Booster unlocks › "11 | Kancil's Hoof Tap | … | 3 free, then 100 coins each"; "16 | Pre-level boosters | Pre-level | Start with a Rocket + Crane, or a Firecracker … | 1 each free, then 150 coins each" (similar rows for 23, 29, 36); Research basis › "Boosters unlock one at a time with free uses"; Save file › `"boosters": {"hoof_tap": 3, …}` (a count per booster).
(a) When a booster "unlocks at level N". (b) Paid hero booster uses. (c) Pre-level boosters: can one attempt have both the Rocket + Crane and the Firecracker? (d) Is a pre-level booster spent per attempt or per level?
- Option A: (a) When level N is first started, so it can be used (and taught) on level N. (b) Paid at the moment of use: with no free uses left, using it costs its price then; the save's count is the free uses left. (c) One of the two per attempt. (d) Per attempt: each attempt started with one spends one (a retry needs another, free or 150 coins).
- Option B: (a) When level N is won, so it can first be used on level N + 1. (b) Bought ahead into stock, any number, and each use spends one from stock. (c) Both may be used on the same attempt. (d) Per level: one bought for a level covers its retries until it is won.
Blocks: IR-82 and IR-83 tests on the unlock level, buying and spending; BoosterService's purchase API. Not SaveService's core (it can store a count per booster under either option).

### OQ-94 · Win streak: after the chest, and a failed chest board — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-94: Option A for (a), (b) and (c) (2026-11-28). In plain words: the streak goes back to 0 when the chest drops; the chest board's attempt uses the chest up, so a failed chest board loses it; a 6th win on level 50 gives no chest. Now in IR-84, IR-78.

GDD says: Meta & economy › Currencies › "Win streak | 6 wins in a row: a chest drops a free Rocket and Crane onto the next board, placed as for pre-level boosters". It doesn't say what the streak does after a chest, or what happens to the chest if that board is failed.
(a) After the chest. (b) The next board is failed. (c) The 6th win is level 50 (no next board).
- Option A: (a) The streak goes back to 0; the next chest needs 6 more wins (12 in a row in total). (b) The chest is used up by that attempt; the retry starts without it (and the fail sets the streak to 0). (c) No chest.
- Option B: (a) The streak keeps counting; every win from the 6th on drops a chest onto the next board until a fail. (b) The chest stays for the retries until that level is won. (c) No chest.
Blocks: IR-84 tests beyond the first chest. On the cut list (item 1); not SaveService's core.

### OQ-95 · Upgrade milestones at levels 20 and 50: what they give — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-95: Option A (2026-11-28). In plain words: nothing is saved for the 20/50 milestones yet; winning 20 or 50 shows the milestone and gives nothing saved; the owner adds rewards when the upgrade flow is designed. Noted in IR-78 (no rule of its own until rewards exist).

GDD says: Level progression › "Your 20/50-level upgrade milestones can sit on top of this"; Open questions › "keep at 20/50 for now"; Meta & economy › "Owner: you. Forest restoration meta, collections and the heroes' upgrade flow". CLAUDE.md › "Upgrade milestones stay at levels 20 and 50". Nothing says what a milestone gives or what the save must keep for it.
- Option A: Not built in the MVP code yet: winning 20 and 50 shows the milestone (story card / badge) and gives nothing saved; the owner adds rewards when the upgrade flow is designed.
- Option B: The owner names the reward now (e.g. coins, free booster uses, or a hero upgrade level), and SaveService stores it.
Blocks: nothing in SaveService's core; only a milestone reward, if any.

### OQ-96 · Story beats on a retry: shown again? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-96: Option A (2026-11-28). In plain words: each story beat plays once, the first time its level is reached; retries skip it; the save remembers which were seen. Now in IR-87 (new), IR-78. Left as "Not yet specified" in IR-87 (minor): whether a beat plays before or after its level.

GDD says: Story beats (levels 15, 20, 25, 30, 35, 40, 45, 50; level 17 after OQ-83), "Intro comic (4 panels, skippable…)"; Level progression › "each hard level carries a mini story beat"; Fairness rules › "At most one pop-up between the lobby and Play". It doesn't say whether a level's story beat plays again on each retry of that level, so whether the save must remember beats already seen.
- Option A: Each beat plays once, the first time it is reached; retries skip it (the save remembers which were seen).
- Option B: It plays on every attempt of its level (skippable); nothing to save.
Blocks: StoryPlayer and one saved list. Not SaveService's core.

---

## New question from the board-build-failure decision (28 Nov 2026)

### OQ-97 · A cancelled attempt (board failed to build): boosters, chest, unlocks and the screen after — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-97: Option A (2026-11-28). In plain words: a cancelled attempt puts the save back exactly as it was before the attempt started: the pre-level booster use or its 150 coins come back, a used streak chest is waiting again, a hero booster unlocked by that start is locked again, and the player goes back to the screen they started from with the message "This level couldn't be loaded". Now in IR-88 (Blocked-by line removed).

Owner decision, chat 28 Nov 2026 › board build failure: "If a board fails to build after an attempt has started, cancel the attempt with no penalty (no life lost, no first try used, streak kept) instead of counting it as a quit." Now in IR-88 for the three named items. It doesn't say what happens to the other things starting an attempt already did: IR-83 (OQ-93 (d) A) says a pre-level booster "is spent per attempt" and "stays spent" in an attempt that fails, is quit or is killed; IR-84 (OQ-94 (b) A) says the chest "is used up by that attempt whatever its result"; IR-82 (OQ-93 (a) A) says a hero booster unlocks "when level N is first started". A cancelled attempt is none of fail, quit or kill, so these rules don't settle it. The producer reads "no penalty" as including (a) and (b) below (provisional, not an owner decision).
(a) A pre-level booster chosen for the cancelled attempt (its free use, or the 150 coins paid). (b) A streak chest that was waiting for that board. (c) A hero booster unlocked by first starting level 11, 23, 29 or 36 in the cancelled attempt. (d) Which screen the player sees after the cancel.
- Option A: The save goes back to exactly how it was before the attempt started: (a) the free use or the 150 coins come back; (b) the chest is waiting again; (c) the booster is locked again (it unlocks, with its free uses, when the level is next started); (d) the player is back on the screen the attempt was started from (map or level-start screen), with a short "this level couldn't be loaded" message.
- Option B: Only life, first try, streak, log and open attempt are undone (IR-88): (a) the booster use or coins stay spent; (b) the chest stays used up; (c) the booster stays unlocked; (d) the player goes to the map with the same message.
Blocks: IR-88 tests for a cancelled attempt that used a pre-level booster or a chest, or first started a booster level; LevelSession's after-cancel screen. Not IR-88's core (life, first try, streak, log, open attempt).

---

## New questions from the `tutorial` and `story_beat` "intro" decisions (28 Nov 2026)

### OQ-98 · `tutorial` hint: does the validator check the swap really makes the taught special? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-98: Option A (2026-11-28). In plain words: the validator checks only the shape of the `tutorial` field; the level designer pins the tiles with `fixed_tiles` so the swap makes the special, and a playtest catches a wrong hint. Now in IR-89 (provisional wording removed).

Original question: the field and its shape checks were decided (IR-89), but nothing said whether the validator proves the hint is correct.
- Option A: No. The validator checks only the shape of the field (IR-89). The level designer pins the tiles with `fixed_tiles` so the swap makes the special; a wrong hint is found by a playtest.
- Option B: Yes. The validator plays the swap of the two hint cells on the starting board with the real MatchFinder / MatchResolver and rejects the level unless it creates the special named by `teach` (Rocket, Firecracker, Crane or Jade Orb).
Blocks: only an extra validator test for IR-89; nothing else.

### OQ-99 · Level 17's story beat has no `story_beat` value — ANSWERED
Decision: Owner decision, chat 28 Nov 2026 › OQ-99: Option A with value `"mini"` (2026-11-28). In plain words: level 17 has `"story_beat": "mini"`; `"mini"` is required on levels 15, 20, 30, 35, 40, 45 and 17 and rejected anywhere else; level 17 with `null` is rejected. Now in IR-63, IR-87, `spec/brief_additions.md`.

Original question: IR-87 lists a story beat at level 17 (the first freed creature, OQ-83), and the GDD's Story table has it. `story_beat` (IR-63, the brief §5) is `"intro"` on level 1, `"mini"` on hard levels, `"chapter"` on finales and `null` on every other level, and level 17 is not a hard level (hard = 15, 20, 30, 35, 40, 45). So a level 17 file would say `null` although IR-87 says a beat plays there.
- Option A: Level 17 uses a new `story_beat` value (e.g. `"mini"`), and IR-63 lists level 17 as the one non-hard level allowed `"mini"`.
- Option B: The level 17 beat is not driven by `story_beat`; StoryPlayer plays it from a fixed list, and the file stays `null`.
Blocks: IR-63's test for level 17; StoryPlayer's source for the beat list. Not other levels.

## New questions from the playtest changes to special placement and goal done (28 Nov 2026)

### OQ-100 · Do the Firecracker and Paper Crane also move to a swapped cell? — ANSWERED (Option B)
Decision: GDD › Rules clarifications › rows 02, 25 and 100 (owner, 28 Nov 2026): Option B. All four specials made by a swap (Rocket, Firecracker, Paper Crane, Jade Orb) appear on a swapped cell in their match: the target cell if the match contains it, otherwise the start cell. Now in IR-40, IR-04 to IR-07, IR-43.
After the owner's 28 Nov 2026 change (Rocket and Orb appear on the swapped cell in their match, IR-40), the owner named only the Rocket and the Orb. Today:
- GDD › Rules clarifications › OQ-02: "On the cell the player moved into; in cascades, on the lowest then leftmost cell of the match (the crossing cell for an L or T)".
- GDD › Rules clarifications › OQ-25: "A special whose match doesn't include the player's cell | Uses the cascade placement: lowest, then left-most cell (the crossing cell for an L, T or '+')".
So a swap's Firecracker or Crane whose match doesn't contain the target cell is placed by the cascade placement (crossing cell for a Firecracker; lowest, then left-most for a Crane).
- Option A: leave the Firecracker and the Crane as they are. A swap's Firecracker or Crane goes on the target cell if its match contains it, otherwise on the crossing cell (Firecracker) or the lowest, then left-most cell (Crane).
- Option B (chosen): the Crane and the Firecracker also appear on a swapped cell in their match: the target cell if in the match, otherwise the start cell. (A Firecracker's crossing cell is then used only in cascades.)

### OQ-101 · Goal done: two goals reached by one hit, and what the event carries — ANSWERED (Option A)
Decision: GDD › Rules clarifications › row 101 and Core gameplay › Win (owner, 28 Nov 2026): Option A. Two goals finished by one hit show as done in goal-bar order (the order listed in the level file); the event carries the goal's index and obstacle ID. Now in IR-56.
Owner decision, chat 28 Nov 2026 (IR-56): the game emits a "goal done" event the moment a goal's count is reached. Not settled:
- (a) If one clear or hit finishes two goals at once (e.g. one match frees the last creature and removes the last bramble), in what order do the two goal done events come?
- (b) What the event carries.
- Option A: the order the goals are listed in the level file; the event carries the goal's index in that list and its obstacle ID.
- Option B: any order; tests check only that both events come before the next fall event, and the event carries the obstacle ID only.

## New questions from making Hoof Tap playable in the grey box (28 Nov 2026)

The first five are about the level-flow side of Hoof Tap (IR-90); all five are now ANSWERED by the owner (chat 28 Nov 2026). OQ-107 to OQ-110 followed from the OQ-106 answer and are now ANSWERED too (OQ-107 B, OQ-108 A, OQ-109 A, OQ-110 A); OQ-111 and OQ-112 are new and OPEN. Already answered, so not asked again: free uses are given once and kept between levels and retries (IR-82, OQ-93); a fragment or drop item hit by Hoof Tap is collected and the tap is a use (IR-34, GDD › Interaction rules › "Hero boosters on fragments and drop items").

### OQ-102 · How the player uses Hoof Tap: button, arm, tap a cell, cancel — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option A (arm-then-tap). Now in IR-90.
GDD says: Meta & economy › Booster unlocks › Hoof Tap "Clears the piece in one cell of the player's choice"; Feel › "Using a booster shows that hero acting on the board with one line". Nothing about a button, arming, cancelling or what the button shows.
- Option A (provisional, the owner's grey-box proposal): a button that shows locked before Hoof Tap unlocks, then its free uses left, then the price (100); tap it to arm (free), tap a playable cell to use, tap the button again or a non-cell area to cancel with nothing spent; one arm = one use.
- Option B: no arming step: the player drags the Kancil icon straight onto a cell (the drop is the use; dropping anywhere else cancels).
Blocks: the grey-box Hoof Tap button; IR-90 (a) and (b) tests. Not the effect (IR-34, IR-36) or the accounting (IR-82).

### OQ-103 · A refused use (not enough coins): does the button stay armed? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option A (the button stays armed after a not-enough-coins refusal). Now in IR-90.
GDD says: Meta & economy › Coins "No purchase (continue, life refill, booster) can be made with fewer coins than its price"; Booster unlocks › "each use costs its price at the moment of use". Not stated: what the UI does after the refusal.
- Option A (provisional): the use is refused with a message, the button stays armed so the player can cancel or tap another cell; nothing is spent either way.
- Option B: the refusal also disarms the button; the player must tap the button again.
Blocks: IR-90 test (c) only (refused use leaves everything else unchanged under both).

### OQ-104 · Armed Hoof Tap and a tap on a non-playable cell — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option A (a tap on a hole of the board shape counts as a non-cell area: it cancels the armed button, nothing spent). Now in IR-90.
Owner's request: "a tap on a non-playable cell is not a use and spends nothing" and "any non-cell area cancels". Not stated: whether a non-playable cell (a hole in the board shape, IR-64) counts as a cell (stay armed) or as a non-cell area (cancel).
- Option A (provisional): it counts as a non-cell area: the button disarms; nothing spent.
- Option B: it counts as a cell: nothing is used and the button stays armed.
Blocks: IR-90 (d) test on non-playable cells.

### OQ-105 · When exactly Hoof Tap can't be used, and what happens to an armed button then — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option A (not usable while a move or booster resolves, in the finale, on the result screens, or during the continue offer). Now in IR-90.
GDD says: Rules clarifications › row 67 "Using a hero booster uses no move"; Core gameplay › Win (finale Rockets after the win); Interaction rules › Continue offer (shown when moves run out). The GDD never says whether a booster can be used while a move is resolving, during the finale, or while the continue offer is shown.
- Option A (provisional): no use while a move or an earlier booster is still resolving, during the win finale, on the win/fail/retry screens or while the continue offer is shown; the button can't be armed then, and a button armed before a move started is disarmed when it starts (a swap or special tap while armed is ignored, so this only arises through input timing).
- Option B: the button may be armed during the continue offer (moves 0), and a use there can still finish the goals and win without paying the offer; resolving and result screens as in A.
Blocks: IR-90 (e) tests; LevelSession input handling. B changes IR-37's flow, so the owner should decide it.

### OQ-106 · Hoof Tap on a cell holding a special: does the special fire? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option B (a Hoof Tap on a cell holding a special fires that special as in Rules clarifications row 04, a chain, instead of just clearing the piece). Now in IR-36, IR-41, IR-90. Follow-up details: OQ-107 to OQ-110.
GDD says: Meta & economy › Hoof Tap "Clears the piece in one cell"; Interaction rules › "Hero boosters on everything else | Like a special: one hit per cell, top layer only"; Rules clarifications › row 04 "Special hit by another special | It fires too (a chain)". A booster is "like a special" for hits only, and row 04 speaks of a special hitting a special.
- Option A (provisional): the piece is just cleared (a Rocket, Firecracker or Crane there is removed without firing); the Orb likewise; no chain.
- Option B: a booster hitting a special sets it off as row 04 says.
Blocks: a Hoof Tap test on a special cell (none written yet); IR-90 (d) lists only plain pieces, obstacles and collectibles.

### OQ-107 · Hoof Tap on a Jade Orb: which colour? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option B (a Hoof Tap on a Jade Orb acts as an Orb tap: the Orb is removed and the most common colour is cleared as IR-19 says, ties by IR-47; the booster's own top-layer hit on the cell still happens; no move used; can win). Now in IR-36, IR-19, IR-41, IR-02, IR-90. Details the GDD does not settle: OQ-111, OQ-112.
GDD says: Rules clarifications › row 04 and 27 "A set-off Jade Orb is removed without effect"; Interaction rules › "Tapping a Jade Orb | Clears every piece of the most common colour". A Hoof Tap is not a player tap on the Orb, and the GDD gives the Orb no colour of its own.
- Option A (provisional, in IR-36): treated as a set-off Orb: removed without effect, no colour cleared.
- Option B: it acts as an Orb tap and clears the most common colour (IR-19), without using a move.
Blocks: the Hoof Tap on a Jade Orb test in IR-36.

### OQ-108 · Hoof Tap on a special locked under moss: is it fired? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option A (the Hoof Tap works on it). Now in IR-36, IR-90.
GDD says: Rules clarifications › row 29 and 57 "(can't be swapped, fall or be tapped); another special can set it off"; the owner's OQ-106 B says a Hoof Tap fires a special "as in row 04". The GDD doesn't say whether a booster counts as "another special" here.
- Option A (provisional): the Hoof Tap works on it: the piece is cleared, the moss takes the booster's hit, and the special fires as a set-off special (IR-41).
- Option B: the Hoof Tap fires it only if the moss is gone; on a covered special it just hits the moss and clears nothing (or is refused like a tap, IR-02).
Blocks: the covered-special tests in IR-36 and IR-90 (d).

### OQ-109 · Hoof Tap on a special: does the tapped cell take the booster's hit and the special's own hit? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option A (both count). Now in IR-36.
GDD says: Rules clarifications › OQ-36 "every booster clears the piece and gives the top obstacle layer one hit"; row 04 "each set-off special is a separate special for the one-hit rules" (IR-41); Crane row 16 "It also clears its own starting cell when it takes off". Nothing about one cell getting a hit from both a booster and the special it set off.
- Option A (provisional): both count: a cell with moss hp 2 under a tapped Rocket ends at hp 0 (booster hit, then the Rocket's blast covers its own cell). The booster and the set-off special are separate for the one-hit rules.
- Option B: the tapped cell takes the booster's hit only; the special's hits on that one cell are skipped.
Blocks: the covered-cell test in IR-36 (Rocket under moss hp 2); any Firecracker or Crane tap on an obstacle cell.

### OQ-110 · Tail Slam and Bamboo Dash on specials — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option A (all boosters set off a special they hit). Now in IR-36.
GDD says: Interaction rules › "Hero boosters on everything else | Like a special: one hit per cell"; Rules clarifications › row 04. The owner's answer to OQ-106 spoke of Hoof Tap; the OQ-106 option text said "a booster hitting a special sets it off". Tail Slam (23) and Bamboo Dash (29) are not yet built.
- Option A (provisional, in IR-36): all boosters set off a special they hit, as row 04.
- Option B: only Hoof Tap fires a special; Tail Slam and Bamboo Dash clear it without firing.
Blocks: Tail Slam / Bamboo Dash tests (levels 23 and 29); not Hoof Tap.

### OQ-111 · Hoof Tap on a Jade Orb when no uncovered plain piece is on the board — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option A (the use goes through, the Orb is removed, the use is spent), judged after the fall (OQ-112 B), i.e. on the refilled board. Now in IR-36, IR-90.
GDD says: Interaction rules › "Tapping a Jade Orb | Clears every piece of the most common colour on the board"; OQ-33 "Only plain pieces count". Nothing about a board with no uncovered plain piece (so no "most common colour"), for a tap or a Hoof Tap.
- Option A (applied provisionally): the use goes through: the Orb is removed, the booster's hit on its cell happens, no colour is cleared, no colour-clear event; the use is spent.
- Option B: the use is refused like a tap on nothing (IR-02): nothing spent, nothing changes, the button stays armed.
Blocks: an edge-case test in IR-36 / IR-90 (not written yet).

### OQ-112 · Hoof Tap on a Jade Orb: when is the colour counted and cleared, relative to the fall? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option B (like a set-off special: the Orb's cell clears with the booster's own hit, pieces fall and refill, then the most common colour of the new board, uncovered plain pieces with the IR-47 tie-break, is cleared, followed by its fall, refill and cascades; the Orb's own cell is not part of that clear). Now in IR-36, IR-19, IR-41, IR-02, IR-90. Detail left open: OQ-113.
GDD says: Rules clarifications › row 04 (a special set off by another special is lifted, then falls and refills, then fires); Interaction rules › "Tapping a Jade Orb" (a tapped Orb acts at once). The owner's OQ-107 B says a Hoof Tap on an Orb acts as an Orb tap; the GDD doesn't say whether it is counted at once or after a fall like a set-off special.
- Option A (applied provisionally): at once: the Orb's cell is cleared and the colour is counted on the board as it stands (the Orb isn't a plain piece, so it doesn't affect the count), both clears happen together, then one fall and refill.
- Option B: like a set-off special: the Orb's cell is cleared, pieces fall and refill, and then the most common colour of the new board is counted and cleared.
Blocks: the exact event order and colour in the Hoof Tap on an Orb tests (IR-36); the colour result differs only if the refill changes which colour is most common.

### OQ-113 · Hoof Tap on a Jade Orb: is the piece in the Orb's own cell, after the refill, counted and cleared? — ANSWERED
Decision: Owner decision, chat 28 Nov 2026: Option A (the piece that falls into the Orb's own cell is excluded from both the colour count and the clear, and takes no second hit). Now in IR-36 and IR-90. Same as the code and tests already built.
GDD says: Rules clarifications › row 09 "A Jade Orb covers every cell whose piece it clears"; OQ-33 "only plain pieces count towards the most common colour, and only plain pieces are cleared". The owner's OQ-112 B says "the Orb's own cell is not part of that clear" but after the refill the Orb's cell holds a new plain piece (or one that fell in); the GDD doesn't say whether it counts or is cleared.
- Option A (chosen): the Orb's own cell is excluded from both the count and the clear: a piece there is neither counted nor cleared, and the cell takes no second hit.
- Option B: only the clear excludes it: the piece there is counted like any uncovered plain piece, but is not cleared and takes no second hit.
Blocks: IR-36 test for a refill piece in the Orb's cell that decides the colour; the no-piece test.

### OQ-114 · A set-off Jade Orb when no uncovered plain piece is on the board — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: "the set-off Orb counts again and clears the most common colour at its turn (none left at all = clears nothing)". This is Option A. Now in IR-41 and IR-19. GDD row 114, 4 Dec 2026: "It counts again on the board as it is when its turn comes and clears whichever colour is most common then. Only when no uncovered plain piece is left at all is it removed with nothing cleared, and the chain carries on" (also row 04).
GDD says: Rules clarifications › row 04 "A set-off Jade Orb fires when its turn comes: like a tapped Orb, it clears the most common colour, counted after pieces fall, with its own cell left out"; row 111 "Hoof Tap on an Orb with no plain piece left | The use goes through, the Orb is removed, the use is spent (judged after the fall)". Row 111 covers only the Hoof Tap; row 04 gives a set-off Orb no "no plain piece" case, and the colour is counted on a board that may hold only specials, covered pieces, fragments or drop items.
- Option A: same as row 111: the Orb is removed, nothing is cleared, no colour is named, and the chain carries on with the next waiting special.
- Option B: the Orb is kept on the board (or the chain is refused) until a plain piece exists, or it fires on whatever colour the owner defines.
Blocks: a set-off Orb edge-case test in IR-41 (none written; IR-41 notes it as unsettled). Note: a set-off Orb under moss needed no question: IR-54 and row 04 already say another special can set it off, and the Orb's own cell is left out of the clear.

### OQ-115 · Specials matched in a Firecracker's between-blast cascades wait instead of firing — ANSWERED
Superseded 13 Dec 2026 (OQ-158): no between-blast cascade exists any more, so there is nothing to defer. The shared waiting list itself (IR-41) is unchanged. History below.
Decision: Owner decision, chat 3 Dec 2026 (the owner picked this option out of three): "Cascade matches between a Firecracker's two blasts don't fire their specials until the chain finishes." Reason: with a set-off Jade Orb firing (IR-41), chains on a 3-colour board never end and the game crashes with a stack overflow (found by godot-engineer: double_blast -> cascade -> _fire_waiting -> fire -> firecracker -> double_blast, depth 308 after about 1,600 fires). Now in IR-17, IR-41 (also pointers in IR-24, IR-25, IR-39).
Plain words: the cascade between the blasts still clears, hits neighbours and makes specials. But a special that is part of such a match is lifted and put on the shared waiting list (lowest, then left-most). It fires from the top level after the current Firecracker has finished both blasts.
GDD row 115, 4 Dec 2026: "They wait on the shared list and fire after both blasts, so a chain always finishes (no crash)". Rows 04, 32 and 44 were amended to match (a special matched between the blasts joins the waiting list and fires after both blasts).
Why it ends in finite depth: each fire runs from one top-level loop and only adds entries to the list, so the call stack stays the same however long the chain is. (Whether the number of fires is bounded: OQ-117.)
Minimal reading used in the spec (not a new decision): (a) any special that is part of a cascade match between the blasts waits, including one made earlier in the same chain; (b) the deferred special fires from the cell where it was matched; (c) when it is queued the list is never empty, so it fires after the current special's fall and refill, as IR-41 says.
Blocks: nothing; IR-17 and IR-41 tests can be written.

### OQ-116 · Does the deferral (OQ-115) also apply to Firecracker + Firecracker and a converted Firecracker? — ANSWERED
Superseded 13 Dec 2026 (OQ-158, OQ-159): every Firecracker blast is a single blast, so no deferral applies. History below.
Decision: Owner decision, chat 4 Dec 2026: Option A (every double blast, 3×3, 5×5 and converted, defers specials matched in its between-blast cascades). Now in IR-17, IR-24, IR-25, IR-41. GDD row 116, 4 Dec 2026: "Yes: Firecracker + Firecracker (5×5) and Firecrackers made by Jade Orb + Firecracker defer in the same way. Every special still fires" (also row 32).
Owner said: "Cascade matches between a Firecracker's two blasts don't fire their specials until the chain finishes." GDD says: Combos › "Firecracker + Firecracker | 5×5 double blast"; OQ-32 "Firecracker + Firecracker uses the same timing"; IR-25 converted Firecrackers keep the two-blast timing. The decision names "a Firecracker's two blasts" only. Not settled whether the 5×5 combo and the Jade Orb + Firecracker converted pieces are covered.
- Option A: yes, every double blast (3×3, 5×5, converted) defers specials matched in its between-blast cascades.
- Option B: only a single Firecracker's blasts defer; the combo and converted ones keep nested firing (the crash risk stays for them).
Best minimal reading (not a decision): Option A, as OQ-32 says the combo "uses the same timing". The code should apply it to all three.
Blocks: tests for IR-24 and IR-25 cascade cases.

### OQ-117 · Is a chain guaranteed to end, and what about specials matched in cascades after the waiting list is empty? — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: Option A (no cap on fires; specials matched in the final cascades, once the waiting list is empty, fire at the top level straight after their match). Now in IR-17, IR-41 (IR-50 gives the firing order after a match). GDD row 117, 4 Dec 2026: "No limit: the chain runs until the waiting list is empty." GDD row 117 now also says: "Once the list is empty, the normal cascades run; a special matched in one of those fires straight after that match" (added 4 Dec 2026 at the owner's request).
GDD says: nothing on a limit. Owner decision (OQ-115) fixes the call-stack depth, not the number of fires: each fire can still queue new ones (a Firecracker's cascade can match another Firecracker, and a set-off Orb clears a colour that can refill into new matches). On a 3-colour board the chain could in theory still run a very long time. Also not settled: specials matched in the normal cascades that run once the waiting list is empty (IR-41).
- Option A: no cap; the chain ends when the list is empty; specials matched in the final cascades fire at the top level straight after that match (IR-50), one at a time, as now. If a bot or test shows a runaway, the owner decides then.
- Option B: add a limit (the owner names a number of fires per move, after which queued specials are removed without firing) and specials in the final cascades also join the waiting list.
Best minimal reading (not a decision): Option A.
Blocks: a "chain must end" test; a count-based test needs the owner's number if Option B.

---

## New questions from the dew one-step and combo tutorial decisions (4 Dec 2026)

### OQ-118 · Dew one step: which "before" for a Firecracker's second blast and for combos that fire in parts? — ANSWERED
Superseded 13 Dec 2026 (OQ-162, OQ-163): there is no second blast and no "one step". A swapped combo of two specials uses one "before" (the dew just before the combo); each converted special and each Crane of Crane + Crane / Crane + Jade Orb uses its own "before" at its turn. Now IR-53. History below.
Decision: Owner decision, chat 4 Dec 2026: Option A (*trial*). GDD › Rules clarifications › row 118 "The dew from just before the special or combo starts, once for the whole thing: a Firecracker's second blast, Firecracker + Firecracker and the specials made by Jade Orb + Rocket/Firecracker all spread one step from that same dew". Now in IR-53 (rule, Applies to, 5 tests: Firecracker on dew, cascade between blasts, 5×5, Orb + Rocket, combo setting off a Rocket).
GDD says: Rules clarifications › row 31 "When a special clears a piece on a dew cell, dew spreads one step: a cell the special covers (obstacle cells included) gets dew only if it touches, up, down, left or right, a cell that had dew before the special fired (row 46)"; row 46 (same, "before the special fired"); row 32 "Between the Firecracker's blasts | Pieces fall, refill and cascades clear, then the second blast … Firecracker + Firecracker and Firecrackers made by Jade Orb + Firecracker use the same timing"; row 12 "Combos and the one-hit rule | A combo counts as one special"; row 48 (converted pieces fire one at a time, each finishing before the next).
For a special that fires in one go (Rocket, Jade Orb, Rocket + Rocket, Rocket + Firecracker, Orb + Orb) "before the special fired" is clear (IR-53). For specials that fire in parts, with falls (and for the Firecracker, cascades) in between, it is not:
(a) a Firecracker: is blast 2's ring measured from the dew before blast 1, or from the dew just before blast 2 (which then includes blast 1's ring and dew from matches in the between-blast cascades)?
(b) Firecracker + Firecracker (5×5, two blasts): same question.
(c) Jade Orb + Rocket / Firecracker: is each converted special's ring measured from the dew before the combo, or from the dew just before that converted special fires (which includes rings from the converted specials before it)?
Example for (a): dew under (4,4) only; tap a Firecracker at (4,4) (area x 3–5, y 3–5); no matches form. Option A: (3,4), (5,4), (4,3), (4,5) get dew (5 cells with dew). Option B: blast 1 gives those 4; blast 2 also gives the 4 corners, which each touch one of them (the whole 3×3, 9 cells).
- Option A: one "before" for the whole special or combo: the dew on the board just before its first blast or first fire. Dew given since (by its own first blast, by matches in its between-blast cascades, or by earlier converted specials) neither starts nor extends its ring. One Firecracker, one 5×5 combo or one Orb + special combo adds one ring.
- Option B: each blast and each converted special is measured from the dew just before it fires, as a set-off special is (IR-41). A Firecracker can add two rings, and each converted Rocket can build on the dew left by the ones before it.
Minimal reading (not a decision): Option A. It fits "one special adds one ring", the owner's reason for the change (one special flooded a dew goal), and row 12 "a combo counts as one special" (the double blast already counts as one hit, row 11 / IR-12).
Blocks: IR-53 tests for a Firecracker whose area holds dew, Firecracker + Firecracker, and Jade Orb + Rocket / Firecracker on a dew level. Dew debuts at level 4 and the Firecracker is taught at 3, so this comes up early.

### OQ-119 · Combo tutorial: does the validator check that the two hint cells hold the two specials? — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: YES (Option B; not the minimal reading). GDD › Rules clarifications › row 119 "The level checker makes sure a combo tutorial's two hint cells hold the two specials, pinned in `fixed_tiles`". In plain words: `rocket_rocket` needs a Rocket (`line_h` or `line_v`) pinned in each hint cell; `rocket_firecracker` needs one Rocket and one Firecracker, in either order; anything else is rejected. Checked from the file only (no swap played); OQ-98 A still holds for the single-special names. Now in IR-89 (4 validator tests). Follow-up: OQ-121.
GDD says: Rules clarifications › row 98 "… and the combo tutorials on levels 8 (Rocket + Rocket) and 12 (Rocket + Firecracker), where the two hint cells hold the two specials; it changes no rule". Brief §5 › `tutorial`: "For a combo, the two hint cells hold the two specials, pinned with `fixed_tiles` … Pin the tiles with `fixed_tiles` so that swapping the two cells really makes the taught special; the validator does not check this." Owner decision, chat 28 Nov 2026 › OQ-98 A: the validator does not play the hint swap. Not settled: whether "the validator does not check this" also covers the combo's pinned specials, which (unlike a match) can be checked from the file alone, without playing the swap.
- Option A: No. As OQ-98 A: the validator checks only the shape of the field (IR-89); the level designer pins the two specials; a wrong hint is found by a playtest.
- Option B: Yes. For `"rocket_rocket"` each hint cell must have a `fixed_tiles` entry `line_h` or `line_v`; for `"rocket_firecracker"` one hint cell `line_h` or `line_v` and the other `firecracker`; otherwise the level is rejected (a check of the file, no swap played).
Minimal reading (not a decision): Option A (matches OQ-98 A and the brief's "the validator does not check this").
Blocks: one IR-89 validator test (a combo `teach` whose hint cells hold plain pieces). Nothing else.

### OQ-120 · Hero boosters on dew: do they spread it? — ANSWERED
Superseded 13 Dec 2026 (OQ-162, GDD row 162, which replaces row 120): a booster that clears a piece on a cell that had dew before it was used gives dew to every playable cell it covers (Tail Slam its 3×3, Bamboo Dash its line). Now IR-53. History below.
Decision: Owner decision, chat 4 Dec 2026: YES, Option A (*trial*). GDD › Rules clarifications › row 120 "A booster spreads dew like a special: one step, from cells that had dew before it was used". Now in IR-36 and IR-53 (Tail Slam, Bamboo Dash row and diagonal, Hoof Tap, Hoof Tap on a Rocket, goo, Feather Fan and dew-goal tests). Hoof Tap never gives new dew (one cell); the Feather Fan clears nothing, so it gives none.
GDD says: Rules clarifications › rows 31 and 46 name "a match" and "a special" only; Interaction rules › "Hero boosters on everything else | Like a special: one hit per cell, top layer only"; row 36 "Every booster clears the piece and gives the top obstacle layer one hit". Dew is not removed by hits, so "like a special" for hits doesn't say whether a booster spreads dew. (This gap was already there before 4 Dec; the one-step rule makes the answer matter more.) Hoof Tap gives the same result either way: it covers one cell, and that cell either already has dew or isn't a dew cell (no spread). Only Tail Slam (3×3, level 23) and Bamboo Dash (line, level 29) differ.
- Option A: Like a special: a booster that clears a piece on a dew cell spreads dew one step to the cells it covers (IR-53, goo blocks).
- Option B: Boosters never spread dew; they only clear pieces and hit the top layer.
Minimal reading: none needed yet (Hoof Tap is the same under both; Tail Slam and Bamboo Dash are not built).
Blocks: Tail Slam and Bamboo Dash tests on dew levels.

### OQ-121 · Tutorial hint cell under creep moss: valid or rejected? — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: Option A, for EVERY tutorial (single-special names too, not just the combo names). GDD › Rules clarifications › row 121 "Not allowed: the level checker refuses a tutorial whose hint cell is under moss, for every tutorial, because the shown swap couldn't be made". Now in IR-89 (4 validator tests) and IR-76 (pointer). Checked 4 Dec 2026: the hint cells of levels 2, 3, 5, 6, 8 and 12 are all uncovered.
GDD says: Rules clarifications › row 80 "`fixed_tiles` … only on cells that would hold a piece, under moss allowed"; row 119 "The level checker makes sure a combo tutorial's two hint cells hold the two specials, pinned in `fixed_tiles`"; row 21 "What can be swapped | … Not … pieces locked under an overlay (moss)"; row 29 / 57 (a special under moss is locked: can't be swapped or tapped). Moss debuts at level 7, so the combo tutorials on levels 8 and 12 can have moss on the board. A hint cell under moss passes row 119's check (it holds a pinned special) and IR-89's "holds a piece" check, but the shown swap would be refused (IR-52), so the hint would teach a swap that can't be made.
- Option A: The validator rejects a `tutorial` whose hint cell is under an overlay (moss), for every `teach` name.
- Option B: Allowed; the level designer avoids it and a playtest catches it (as OQ-98 A for the single-special swap).
Blocks: one IR-89 validator test (a hint cell under moss). Nothing else.

---

## New questions from the Crane + Firecracker combo (4 Dec 2026)

### OQ-122 · Crane + Firecracker: is the Firecracker's cell hit when the Crane picks it up? — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: Option A. GDD › Rules clarifications › row 122 "Not hit: the Crane picks the Firecracker up and that cell just refills. Only the Crane's own take-off cell takes a hit". Now in IR-91 ("Provisional" removed; test extended with goo under the Crane's take-off cell).
GDD says: Combos › "Paper Crane + Firecracker | The Crane picks up the Firecracker, flies to its usual target …"; Interaction rules › "Crane + Firecracker is a combo: the Crane carries the Firecracker to its target"; Rules clarifications › row 16 "It also clears its own starting cell when it takes off"; row 34 "Take-off counts as a special on its own cell"; row 04 (a set-off special is lifted off the board and fires from its cell later, with no hit on the cell where it was lifted). After the swap the two specials sit in two cells. Rows 16 and 34 make the Crane's own cell a take-off cell. Nothing says whether the cell the Firecracker sat in takes a hit when it is picked up (it is not the Crane's "own cell", and the Firecracker doesn't fire there).
Example: Firecracker on creep goo hp 1, Crane next to it, target far away. Option A: the goo stays hp 1. Option B: the goo is removed.
- Option A: Only the Crane's cell after the swap is a take-off cell (Crane cleared, top layer one hit). The Firecracker is lifted off its cell with no hit there; the cell refills in the first fall.
- Option B: Both swapped cells count as take-off: each is cleared and its top layer takes one hit, as part of the one combo (row 12).
Minimal reading (applied provisionally in IR-91, not a decision): Option A. Rows 16 and 34 name only the Crane's own cell, and a lifted special leaves no hit (row 04).
Blocks: one IR-91 test (goo under the Firecracker's cell), marked provisional.

### OQ-123 · Crane + Firecracker: does the landing still do what a Crane landing does before the blast? — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: Option A. GDD › Rules clarifications › row 123 "The Crane does its normal landing first (collects a drop item or fragment, fills a shrine, gives dew, hits or lights a lantern), then the double blast goes off there". Now in IR-91 ("Provisional" removed; drop item, fragment, shrine and paper-screen lantern tests).
GDD says: Combos › "flies to its usual target (shown with the dotted path) and the Firecracker's 3×3 double blast goes off where it lands"; Interaction rules › "Where the Paper Crane flies | … Dew goal: an uncovered target cell. Lantern shrine: counts as one piece of a colour it still needs. Paper-screen lantern: a landing is one screen hit on a closed lantern and lights an open one"; "Soul fragments and drop items | … a drop item still has to reach the bottom row unless a Crane or Orb + Orb collects it"; Rules clarifications › row 16 "Crane landing | Gives one hit to its target cell, or collects the fragment or drop item there"; rows 31 and 49 (a landing on an uncovered dew target clears the piece and gives the cell dew); row 50 (a special covering a shrine lowers its hp by 1). The GDD says where the blast goes off. It doesn't say whether the Crane's own landing effect also happens. For an ordinary obstacle target the result is the same either way (one hit for the whole combo, row 12). The answer matters for three kinds of target: a drop item (including a fragment riding one, from level 38; the Crane always aims at an unfreed fragment first), a lantern shrine, and an uncovered dew target.
Example: only goal one hatchling at (6,2). Option A: it is collected and the goal is done. Option B: it stays on the board (the blast never collects it, IR-28), so the combo is spent on a cell it can't help.
- Option A: The landing does everything a Crane landing does (IR-48: it collects a fragment or drop item, counts as one needed piece on a shrine, gives an uncovered dew target dew, hits or lights a paper-screen lantern). Then the double blast goes off there, and the whole combo is still one hit per obstacle. A shrine target gets both the needed piece and the blast's hp −1.
- Option B: The landing only marks where the blast goes off: nothing is collected, there is no shrine piece and no landing dew. The blast does the rest: a drop item stays, a shrine loses 1 hp, and dew comes only from the one-step ring.
Minimal reading (applied provisionally in IR-91, not a decision): Option A. "Flies to its usual target" keeps the usual landing. Under B, a combo aimed at a fragment drop item on levels 38–50 would leave it where it is, although the Crane always aims at the fragment first.
Blocks: two IR-91 tests (drop item, lantern shrine), marked provisional. The dew-target test gives the same result under both options.

### OQ-124 · A combo swap that also lines up a colour match: which happens? — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: Option A, for EVERY combo. GDD › Rules clarifications › row 124 "The combo wins: no match is made, for every combo". Now in IR-92 (new, 7 tests) with pointers in IR-22 to IR-27, IR-50 and IR-91. Swaps that are not combos (IR-27: Crane + Rocket, Crane + Jade Orb, Crane + Crane) keep row 26: their match resolves first.
GDD says: Combos › "(swap two specials)"; Rules clarifications › row 18 "Rockets, Firecrackers and Cranes keep the colour they were made from, match like normal pieces"; row 26 "Swapped specials that don't combo | The swap completes; any match it makes resolves first, then each special fires from the cell it sits in". Row 26 covers only specials that don't combo. A coloured special swapped into a combo can also land next to two pieces of its colour, e.g. a red Crane moved between two red pieces when it is swapped with a Firecracker. Nothing says whether that match resolves and whether the combo still fires. This was already open for Rocket + Rocket, Rocket + Firecracker and Firecracker + Firecracker. Crane + Firecracker adds one more such swap, and both of its specials are coloured.
Example: R at (1,4) and (3,4); a red Crane at (2,5); a Firecracker at (2,4). Swap (2,5)→(2,4): the Crane lands between the two R.
- Option A: The combo wins. The two swapped specials fire as the combo and are not part of any match. Pieces lined up with them don't clear as a match (they can still be cleared by the combo, or match later in cascades).
- Option B: As row 26: the match resolves first (its special is lifted, row 54), then the combo fires from the two specials' cells after the swap.
Minimal reading (not applied; no test depends on it): Option A. Combos are defined only by swapping two specials, and the GDD gives combos no match step.
Blocks: tests for any combo swap that also lines up a match (IR-22, IR-23, IR-24, IR-91). The current tests make sure no match forms.

---

## New questions from the Crane + Rocket and Crane + Jade Orb combos (4 Dec 2026)

Context: the owner decided on 4 Dec 2026 that "whatever the Crane combines with, the Crane takes precedence" (now GDD › Combos rows "Paper Crane + Rocket" and "Paper Crane + Jade Orb", the paragraph after the table, Interaction rules › "Crane swapped with another special", row 15). Spec: IR-93, IR-94; IR-27 now covers Crane + Crane only. The questions below are the parts the GDD doesn't settle. Each minimal reading is applied provisionally in the spec and marked there.

### OQ-125 · Crane + Rocket and Crane + Jade Orb: do rows 122 and 123 (written for Crane + Firecracker) apply too? — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: Option A. GDD › Rules clarifications › row 125 "Same as Crane + Firecracker (rows 122, 123): the carried special's cell is not hit and just refills, and the Crane does its normal landing first, then the special goes off". Now in IR-93 and IR-94 ("Provisional" removed).
CORRECTED for the Orb (owner, chat 4 Dec 2026, later the same day): Crane + Jade Orb carries nothing, so this answer now covers Crane + Rocket only. GDD row 125 now reads "the carried Rocket's cell is not hit and just refills, and the Crane does its normal landing first, then the Rocket fires. (Crane + Jade Orb carries nothing since the 4 Dec correction: see row 15)". IR-94 no longer has a pick-up cell or a carried landing; IR-93 unchanged.
GDD says: Combos › "Paper Crane + Rocket | The Crane carries the Rocket to its usual target; the Rocket fires its own line (row or column, as it was) through the landing cell"; "Paper Crane + Jade Orb | The Crane carries the Orb to its usual target; there the Orb turns every uncovered plain piece of the most common colour into Paper Cranes"; Rules clarifications › row 122 "Crane + Firecracker: the Firecracker's cell | Not hit: the Crane picks the Firecracker up and that cell just refills. Only the Crane's own take-off cell takes a hit"; row 123 "Crane + Firecracker landing | The Crane does its normal landing first (collects a drop item or fragment, fills a shrine, gives dew, hits or lights a lantern), then the double blast goes off there". Rows 122 and 123 name only the Firecracker. The two new Combos rows don't say whether the carried Rocket's or Orb's cell takes a hit, or whether the landing keeps its own effects before the Rocket or Orb goes off. (The producer's task brief for this build describes both as "like row 122" and "like row 123"; this question asks the owner to confirm that for the GDD.)
Example: only goal one hatchling at (6,2); a Crane + row Rocket swap targets it. Option A: the landing collects it, then row 2 fires. Option B: the landing only marks where row 2 fires; the line passes the hatchling and doesn't collect it (IR-30), so it stays.
- Option A: Yes, the same as Crane + Firecracker: the carried special's cell is not hit and just refills; the Crane does its full normal landing (collect, shrine piece, dew, lantern hit or light, or a hit), and the Rocket fires, or the Orb converts, straight after it (no fall in between, as IR-91's blast 1).
- Option B: The landing only marks where the carried special goes off (no collect, no shrine piece, no landing dew, no landing hit); the carried special's cell is a second take-off cell (cleared, one hit).
Minimal reading (applied provisionally in IR-93 and IR-94, not a decision): Option A. It keeps all three Crane combos the same, and "carries … to its usual target" keeps the usual landing (under B a combo aimed at a fragment drop item would leave it in place, although the Crane always aims at the fragment first).
Blocks: the provisional IR-93 and IR-94 tests (pick-up cell, drop item, fragment, shrine, landing dew).

### OQ-126 · The carried special's own effect covering the cell it was picked up from: hit or not? — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: Option A (the owner's default). GDD › Rules clarifications › row 126 "That cell takes the normal one hit, like any other cell the special covers". Now in IR-93 (rule and test) and IR-91 (note; no IR-91 test depends on it).
GDD says: row 122 "Not hit: the Crane picks the Firecracker up and that cell just refills"; Interaction rules › "What a special hits | Each cell it covers takes one hit, on the top layer only"; row 12 "A combo counts as one special". Row 122 is about the pick-up. It doesn't say what happens when the carried special's own effect later covers that same cell: a Crane + column Rocket whose landing is in the same column as the Rocket's cell, a Crane + Firecracker whose target is next to the Firecracker's cell, or (under OQ-128) a converted Crane landing there in Crane + Jade Orb.
Example: column Rocket at (6,5) and Crane at (6,6) after the swap; goo hp 1 under (6,5); the Crane lands on (6,2); the Rocket fires column 6. Option A: the goo at (6,5) is removed by the line. Option B: it stays hp 1.
- Option A: The pick-up gives no hit, but the cell is covered by the line, blast or landing like any other cell: one hit to its top layer (still at most one for the whole combo).
- Option B: That cell takes no hit from this combo at all ("just refills"); the line, blast or landing passes it without a hit.
Minimal reading (applied provisionally in one IR-93 test; noted in IR-91, no IR-91 test depends on it): Option A. Row 122 talks about the pick-up, and "each cell it covers takes one hit" covers the rest.
Blocks: one IR-93 test (take-off cell and pick-up cell on the line).

### OQ-127 · Crane + Jade Orb: when is the most common colour counted, and what if no plain piece is left? — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: Option A. GDD › Rules clarifications › row 127 "Right after the landing, on the board the player sees; if no uncovered plain piece is left, nothing is converted and the combo ends". Now in IR-94.
CORRECTED for the Orb (owner, chat 4 Dec 2026, later the same day): there is no landing before the conversion any more. GDD row 127 now reads "At the swap, as for Jade Orb + special, on the board the player sees; if no uncovered plain piece is left, nothing is converted and the combo ends (corrected 4 Dec 2026: was 'right after the landing')". The "no plain piece left → combo ends" half is unchanged. IR-94 rewritten (colour counted at the swap; the old "counted as the landing leaves the board" test RETIRED).
GDD says: Combos › "Paper Crane + Jade Orb | … there the Orb turns every uncovered plain piece of the most common colour into Paper Cranes"; row 15 (same); "Jade Orb + special | Every uncovered plain piece of the most common colour becomes that special" (counted at the swap, no fall first); row 04 / row 112 / row 113 (a set-off or Hoof-Tapped Orb counts after the fall and refill, its own cell left out); row 114 / row 111 (no uncovered plain piece left: removed with nothing cleared). The landing clears the piece on the target cell (row 16 / IR-48) before the Orb goes off, so the count can differ depending on whether it is taken right after the landing or after a fall and refill. Also not said: what the Orb does if no uncovered plain piece is left.
Example: 20 R and 20 Y on the board, one R on the target cell; the landing clears it. Option A: 19 R, 20 Y → Y converted. Option B: after the fall and refill (say the refill brings R) → R converted.
- Option A: Counted at once on the board as the landing leaves it, with no fall in between (like Jade Orb + special, counted at the swap). If no uncovered plain piece is left, nothing is converted and the combo ends after the landing.
- Option B: Like a set-off Orb (rows 04, 112, 113): fall and refill after the landing, then count on the new board, the landing cell left out; if no uncovered plain piece is left, nothing is converted (row 114).
Minimal reading (applied provisionally in IR-94, not a decision): Option A. "There the Orb turns …" reads as straight after the landing, as IR-91's blast 1 follows its landing with no fall, and the Jade Orb + special row counts with no fall.
Blocks: two IR-94 tests (colour counted after the landing; no plain piece left).

### OQ-128 · Crane + Jade Orb: how do the converted Cranes take turns and pick targets? — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: Option A. GDD › Rules clarifications › row 128 "Each new Crane picks its target when its turn comes (lowest, then left-most, one finishing before the next), so they spread over the goals". Now in IR-94 and IR-25 (pointer). Follow-up: OQ-130.
GDD says: Combos › "Paper Crane + Jade Orb | … each of them flies to a goal"; "Jade Orb + special | … The converted pieces leave the board at once and their cells refill; each fires from the cell it was converted in, lowest then left-most, one at a time"; row 48 "Converted pieces leave at once and their cells refill; each fires from its converted cell, lowest then left-most, one finishing before the next"; row 34 "Take-off counts as a special on its own cell"; row 17 (targeting). The Crane + Jade Orb row is its own row and doesn't say whether the "Jade Orb + special" timing applies, where each converted Crane takes off, or whether each Crane picks its target when its turn comes (after the ones before it have landed) or all targets are picked at the conversion.
Example: only goal two brambles with 1 layer; the carried Crane removes one; 21 R are converted. Option A: the 1st converted Crane removes the other bramble; the other 20 fly by the no-goal case. Option B: all 21 aim at the remaining bramble (picked at the conversion); the 1st removes it and the other 20 land on an empty cell.
- Option A: The "Jade Orb + special" timing: converted pieces leave at once and their cells refill; then the Cranes fly one at a time, lowest then left-most by converted cell, each taking off from that cell (clearing what fell in and hitting its top layer, as a lifted Crane, IR-48), each picking its target when its turn comes, and each finishing (landing, fall, refill) before the next; cascades after the last.
- Option B: Same order and take-off cells, but every converted Crane's target is picked at the conversion, on the board as the landing left it (several may share a target).
Minimal reading (applied provisionally in IR-94, not a decision): Option A. It is the existing conversion timing, and every Crane picks its target when it fires (IR-20, IR-49).
Blocks: two IR-94 tests (basic combo, order of converted Cranes).

### OQ-129 · Crane + Jade Orb: does the one-hit rule cover every converted Crane? — ANSWERED
Decision: Owner decision, chat 4 Dec 2026: **Option B** (not the minimal reading). GDD › Rules clarifications › row 129 "Each new Crane is its own special: every landing does its full job, even on an obstacle the combo already hit". In plain words: the carried Crane, its take-off and its landing stay the combo's one-hit list; each converted Crane gets its own fresh hit list (take-off and landing) and fires as its own special. Dew follows row 118's "before" logic: like a set-off special, each converted Crane takes its own "before" at its turn. Now in IR-94 (test rewritten: the bramble with 3 layers is removed by the 2nd converted Crane), IR-45 (exception), IR-53 and IR-48 (pointers). Follow-up: OQ-130.
Note (4 Dec 2026, after the owner's correction of Crane + Jade Orb): there is no carried Crane any more, so "the carried Crane, its take-off and its landing stay the combo's one-hit list" no longer applies; the rest stands (each converted Crane is its own special). IR-94's test now has the bramble removed by the 3rd converted Crane (22 landings).
GDD says: row 12 "Combos and the one-hit rule | A combo counts as one special"; Interaction rules › "Obstacles bigger than one cell | Take at most one hit per special"; Combos › "Paper Crane + Jade Orb | … each of them flies to a goal". Applied as written (as IR-45 already does for the specials converted by Jade Orb + Rocket / Firecracker), the whole combo can hit each obstacle once, however many Cranes land on it: with one bramble of 3 layers as the only goal, the carried Crane takes 1 layer and every converted Crane then aims at it (IR-49) and does nothing. That seems to work against "each of them flies to a goal".
Example: only goal a bramble with 3 layers; 10 R converted. Option A: bramble 2 layers after the combo. Option B: removed after 3 landings; the other 8 Cranes fly by the no-goal case.
- Option A: Row 12 as written: the carried Crane and every converted Crane are one special; each obstacle and each cell's top layer takes at most one hit from the whole combo (collecting, shrine pieces and dew are not hits and still happen).
- Option B: Each converted Crane is its own special for the one-hit rules (like a set-off special, IR-41), so each landing and take-off can hit; only the carried Crane's take-off and landing are "the combo".
Minimal reading (applied provisionally in IR-94, not a decision): Option A, because it is what row 12 says. Flagged because it may not be what the owner wants for a combo sold as the Crane's big moment.
Blocks: one IR-94 test (one hit for the whole combo).

### OQ-130 · Crane + Jade Orb: when do specials set off by a converted Crane fire? — ANSWERED (Option A, trial)
Decision: Owner decision, chat 4 Dec 2026: "keep that for now" = Option A, a trial to revisit after playtesting. GDD Rules clarifications row 130. Now in IR-94 (rule text and a new test: a Rocket set off by the 1st converted Crane fires after the last one). Since the correction there is no carried Crane, so Option A's "the carried Crane or" no longer applies.
GDD says: Rules clarifications › row 04 "Special hit by another special | It fires too (a chain). Set-off specials are lifted off the board and share one waiting list: the lowest, then left-most, fires next"; OQ-04 "after the first special finishes"; row 128 "Each new Crane picks its target when its turn comes (lowest, then left-most, one finishing before the next)"; row 129 "Each new Crane is its own special: every landing does its full job". Since row 129, each converted Crane is its own special. A converted Crane's take-off can set off a special: its converted cell refills before its turn, and a special can fall into it (IR-48: "a special there is set off"). Row 04 says set-off specials fire "after the first special finishes"; row 128 says the converted Cranes go "one finishing before the next". Neither says whether a converted Crane's set-off specials fire before the next converted Crane, or wait until the last converted Crane has flown (as the specials set off by any other combo do, IR-41, IR-91).
Example: 3 R converted, at (2,7), (2,1), (6,1); a row Rocket has fallen into (2,7) by the time the 1st converted Crane takes off from (2,7). Option A: Cranes from (2,7), (2,1), (6,1), then the Rocket fires. Option B: Crane from (2,7), then the Rocket fires, then Cranes from (2,1), (6,1).
- Option A: Unchanged from the provisional text: the converted Cranes are the combo's sequence (row 128); any special set off by the carried Crane or a converted Crane joins the shared waiting list and fires after the last converted Crane.
- Option B: Each converted Crane is a first special (row 129): its set-off specials fire (and the waiting list empties, lowest then left-most) before the next converted Crane takes its turn.
Minimal reading (applied provisionally in IR-94, not a decision): Option A. Row 129 is about hits; row 128 sets the order of turns; the other combos hold set-off specials until the combo ends.
Blocks: no written test (IR-94's tests never set off a special). A test for it waits on the answer.

Not opened (checked against the GDD): the direction of a Crane-carried Rocket made by a cascade. GDD row 01 / row 05 and the Combos row "(row or column, as it was)" settle it: a Rocket's direction is set when it is made (a vertical 4 makes a column Rocket in a cascade too, IR-42), and carrying it doesn't change it (IR-93 test).

---

### OQ-131 · Should Rockets, Firecrackers and Cranes keep a colour, or match with any piece? — ANSWERED (OWNER DECISION, chat 5 Dec 2026; closed early, without waiting for user testing; overrides the GDD)
Decision: Owner decision, chat 5 Dec 2026 (owner: Angeline), after a playtest where a green-drawn Jade Orb between green pieces read as "4 greens that didn't match" (she noted it as a trend). Her words: "they should have no colour and be the same across the board. so we only have 1 single asset for each." Shown three options, she chose: **"Like the Orb: no matching. Never part of a colour match. They fire when swapped, tapped (costs a move) or hit by another special. Balance stays close to today; a special next to its old colour no longer goes off by a match."**
Options shown:
- Chosen (new, not one of the two options written below): **colourless, no matching, like the Orb.** Rockets, Firecrackers and Cranes have no colour, one asset each, and are never part of a match; they fire only when swapped, tapped (a move) or hit by another special (and a Crane by the Crane bump, IR-96, unchanged).
- Not chosen: "B: join any match next to them" (Option B as written below: colourless specials that match with any piece).
- Not chosen: "C: keep colours, fix the art" (Option A as written below, with clearer art).
What changes (the rules are IR-50, retitled, and the rules listed in CHANGELOG 5 Dec 2026): (a) no special has a colour; the level's colours are for plain pieces only. (b) A special is never part of a match: three or more same-colour plain pieces with a special between them are not one line, and a 2×2 with a special in it is no square (the special breaks the line or square, like the Jade Orb today, IR-50 test "no match through (3,4)"). (c) A special fires only when swapped (rows 03, 26), tapped (a move), set off by another special or a booster (rows 04, 106, 110), or, for a Crane, bumped (row 137); "matched" is no longer a trigger. (d) What became impossible, so the rules that handled it are now vacuous but kept: a special lifted by a match it is part of (rows 26, 54 "matched" half), a coloured special filling a lantern shrine (row 61, row 59/OB05 "coloured specials included"), a covered special matched by colour (rows 29, 57), a special matched between a Firecracker's blasts (rows 32, 44, 115 to 117 "matched" half), a combo or Crane + Crane swap lining up a colour match (rows 124, 26 for Crane + Crane), a Crane in the match of a bumping swap (row 140 second half). (e) Pre-level and streak-chest specials still replace a seeded plain piece, never under moss, but take no colour (row 82). (f) Settled by existing rules, not asked: a special swapped with a plain piece that makes no match still fires (row 03, and the owner's "fire when swapped"); the swap's plain piece can still make a match in the special's old cell, and then the swapped special is lifted and fires from its new cell (rows 26, 54); the shuffle's "possible move" already counts special swaps and taps (IR-33); the idle hint's "a valid swap wiggles" already includes a special + plain swap (row 03); the Jade Orb, shrine landing, paper-screen lantern, finale Rockets, drop-item placement and "uncovered plain piece" counts never used a special's colour.
Edge cases the decision leaves open: OQ-151 (a `"color"` field on a pinned special in `fixed_tiles`), OQ-152 (the "at least 3 matching swaps" start rule after pre-level and chest specials replace pieces). Both ANSWERED (owner decision, chat 5 Dec 2026, Option A each); IR-69, IR-76, IR-77 cite them.
**CHECKED 26 Dec 2026 against `docs/gdd/zodiac-forest-gdd-final.md`: now in the GDD: items 1 to 4 and 6 to 11 (rows 18, 131, 26, 29, 54, 57, 61, 80, 82 and Core gameplay › Rules). Still differs: item 13 (optional; rows 04, 32, 44, 115 and 117 still say a special is "matched"; IR-50 makes that case impossible). Not re-checked: items 5, 12, 14 to 17.**
**GDD and brief text to update (owner only), for OQ-131: BEING APPLIED by the producer at the owner's request (5 Dec 2026), repo GDD and live doc, together with the OQ-151 and OQ-152 answers (items 1, 10, 12, 16 now use Option A as decided, no longer "default").** (line numbers as of 5 Dec 2026):
1. Rules clarifications intro (line 212): "These answer the Rules Keeper's open questions OQ-01 to OQ-150 (OQ-131, coloured or colourless specials, waits for user testing)" becomes "… OQ-01 to OQ-150 …" with the bracket removed (and later "OQ-01 to OQ-152" when OQ-151/152 are answered); add row 131.
2. Rules clarifications row 18 (line 233) "Do specials keep a colour? | Rockets, Firecrackers and Cranes keep the colour they were made from, match like normal pieces and fill a lantern shrine like a piece of that colour. The Jade Orb has no colour" becomes "Do specials keep a colour? | No (changed 5 Dec 2026, row 131): no special has a colour (one asset each) and none is ever part of a match; a special between pieces breaks the line. Specials fire when swapped, tapped or hit by another special (a Crane also by the Crane bump)".
3. New row 131: "Coloured or colourless specials (owner decision, 5 Dec 2026) | Like the Orb: Rockets, Firecrackers and Cranes have no colour, one asset each, and are never part of a colour match; they fire when swapped, tapped (costs a move) or hit by another special. A special next to its old colour no longer goes off by a match".
4. Core gameplay › Rules (line 151) "Specials fire when matched, swapped or tapped (tap costs a move)" becomes "Specials fire when swapped, tapped (tap costs a move) or hit by another special; they have no colour and are never part of a match".
5. Core gameplay › Special pieces: add under the table "Specials have no colour (one asset each) and are never part of a match (row 131)." Optional: in the paragraph after Combos, "(up, down, left or right, any colour)" drop "any colour".
6. Row 26 (line 241): "the swapped special, and any coloured special in a match, is lifted" becomes "the swapped special is lifted"; "(or where it was matched)" deleted.
7. Row 29 (line 244) and row 57 (line 272): delete "and a coloured one can still be matched" / "; a coloured one can still be matched".
8. Row 54 (line 269): "Swapped and matched specials during the fall" becomes "Swapped specials during the fall"; delete ", or where it was matched".
9. Row 61 (line 276) "Coloured special in a match next to a shrine | Counts like a plain piece of its colour": delete, or mark "Void since row 131: no special is ever in a match". OB05 Rule cell (line 388): delete "coloured specials included".
10. Row 80 (line 295): "a coloured special takes an optional `"color"` (seeded random if absent)" becomes the answer to OQ-151 (default: "no special tile takes a `"color"`; one is rejected, as on an `orb`").
11. Row 82 (line 297) and Booster unlocks row 16 (line 520): delete "taking its colour" / "and takes its colour".
12. Row 88 (line 303): "`"color"` on an `orb` tile" becomes "`"color"` on any special tile" (if OQ-151 A).
13. Rows 32, 44, 115, 116, 117 (and row 04's "a special matched in those cascades joins the waiting list"): no longer reachable (no special is matched); optional: add "(none since row 131)" or leave as written.
14. Row 124 (line 339) and row 140 (line 354): optional, add "(can't happen since row 131: swapped specials never line up a match)" / delete "a Crane in that match is not bumped twice but passes the carry on".
15. Feel, juice & sound (for the art chat, not rules): line 438 "particle burst in the piece's colour" (a special's own clear has no colour) and line 441 "a quip from the hero whose colour made the combo" (a special combo has no colour; say which hero quips). Line 555 "4 specials" already fits one asset each.
16. `level_agent_brief.md` §5 `fixed_tiles` (line 110): "A Rocket, Firecracker or Crane takes an optional `"color"` (seeded random if absent); an `orb` tile has no `"color"`" becomes "No special tile (`line_h`, `line_v`, `firecracker`, `crane`, `orb`) has a `"color"`: specials have no colour (OQ-131)". §6 checklist line 129 "and fixed-tile colours" becomes "and plain fixed-tile colours"; line 130 "no `"color"` on an `orb` tile" becomes "no `"color"` on any special tile". (Both per the OQ-151 default.)
17. The week-9 tester sheet question 6 (where it lives is not known to the rules-keeper): drop it or reword it to "did players understand that specials don't match?".
Old question, kept:
Raised by the owner, chat 4 Dec 2026, to decide after user testing; added to the week-9 tester sheet as question 6. No rule changes until then.
GDD says: Rules clarifications row 18 "Rockets, Firecrackers and Cranes keep the colour they were made from, match like normal pieces and fill a lantern shrine like a piece of that colour. The Jade Orb has no colour".
- Option A (today): coloured specials. Pros: players can line a special up with its colour to fire it as part of a match; the colour tells the shrine which need it fills; matches the genre's usual rule. Cons: a special can be stuck among other colours; players may not notice it can be matched; the colour has to stay readable under the special's icon.
- Option B: colourless specials that match with any piece next to them. Pros: easier to fire, never stuck; simpler to read. Cons: much stronger (every special is one swap from firing), so levels get easier; needs new rules for which match it joins, how it fills a shrine (OB05), what an Orb counts, how pre-level boosters and the finale take a colour, and the tutorials' pinned colours.
Evidence to collect: tester sheet question 6 (did players notice the colour; did it help or confuse), plus notes on specials left stuck on the board.
Blocks: nothing now. If Option B is chosen, rules-keeper reviews IR-18, IR-19, IR-25, IR-47, IR-50, IR-55, IR-89 and the level brief's fixed_tiles colours. (5 Dec 2026: answered with the "like the Orb" choice above, not Option B; the review was done for every rule, see CHANGELOG.)

### OQ-132 · Jade Orb + special and Crane + Jade Orb: do the cells of the two used-up swapped specials take a hit? — ANSWERED (Option A)
Decision: Owner decision, chat 4 Dec 2026: "keep it" = Option A, no hit: the cells just refill. GDD Rules clarifications row 132.
GDD says: Combos › "Paper Crane + Jade Orb | … The Orb and the swapped Crane are used up"; row 15 "the Orb and the swapped Crane are used up"; Combos › "Jade Orb + special | Every uncovered plain piece of the most common colour becomes that special. The converted pieces leave the board at once and their cells refill"; Interaction rules › "What a special hits | Each cell it covers takes one hit"; row 09 "A Jade Orb covers every cell whose piece it clears"; row 122 (Crane + Firecracker) "Not hit: the Crane picks the Firecracker up and that cell just refills". "Used up" doesn't say whether the Orb's cell and the swapped Crane's (or Rocket's / Firecracker's) cell take a hit to their top layer when the two specials leave. Before the correction the swapped Crane took off, and a take-off hits its cell (row 34); now it never takes off, so that hit is gone, but nothing says what replaces it. IR-25 has never said either way.
Example: Crane + Orb swap with creep goo hp 1 under both swapped cells. Option A: both goo cells still hp 1 when the converted Cranes start. Option B: both goo cells removed by the combo.
- Option A: No hit. The two used-up specials leave the board and their cells refill in the first fall, like the carried special's cell (rows 122, 125) and the converted cells (no hit at conversion).
- Option B: Each of the two cells takes one hit to its top layer (the combo covers them), once for the whole combo (row 12).
Minimal reading (applied provisionally in one IR-94 test, not a decision): Option A. Nothing in the GDD gives these cells a hit, and the converted cells, which also "leave at once", take none.
Blocks: one IR-94 test ("The used-up cells take no hit", marked provisional); no IR-25 test.

---

## New questions from the level-start choice (4 Dec 2026)

Context: build of the "pre-level booster choice" screen (none / Rocket + Crane / Firecracker, from level 16). The rules that are settled by the GDD are in IR-95 (with IR-77, IR-80, IR-83, IR-88). The questions below are what the GDD leaves to the screen. Neither blocks the core of the build (which levels, the three options, charging, refusal); the grey box can show the minimal reading, marked provisional in the code.

### OQ-133 · What the level-start choice shows, and how a refused option looks — ANSWERED (owner decision, 5 Dec 2026)
Decision: Option A, owner decision, chat 5 Dec 2026: every booster item is tappable; one you can't afford doesn't switch on and shows "you have less than N coins"; nothing is switched on when the screen opens, retries included. Now in IR-95 (rule, 4 new tests). N: OQ-136 (d). Labels as in Option A ("150 coins"; "Free" only for an owned item). The question text below is kept as asked.
GDD says: Meta & economy › Booster unlocks › "16 | Pre-level boosters | … Start with a Rocket + Crane, or a Firecracker. … | 1 each free, then 150 coins each"; "With no free uses left, each use costs its price at the moment of use"; Currencies › Coins "No purchase … can be made with fewer coins than its price". For the Hoof Tap the owner decided the button text (free uses left, then the price; refusal keeps the button armed: IR-90, OQ-102 to OQ-104). For the level-start choice the GDD gives the prices and the refusal but says nothing about the screen: the label of each option, whether an option you can't pay for is greyed out or tappable and then refused, the message text, and what is selected when the screen opens (first time and on a retry).
Example: level 18, Rocket + Crane free uses 0, Firecracker free uses 1, coins 140.
- Option A: All three are always tappable. Each option shows "Free" while it has a free use, otherwise "150 coins". A tap you can't pay for is refused with "you have less than 150 coins" and changes nothing; the selection stays on nothing. "Nothing" is selected every time the screen opens, retries included.
- Option B: As A, but an option you can't pay for is greyed out and can't be tapped (no message); "nothing" is selected every time.
- Option C: As A, but a retry opens with the choice of the last attempt selected (if it can still be paid), so one tap restarts the same way.
Reading behind Option A (now the owner's decision): It copies the GDD's own refusal for the continue offer ("you have less than N coins") and the Hoof Tap's refused use, and a retry that starts by itself with a booster would spend coins without a fresh choice (the GDD says each retry needs another one, "free or 150 coins").
Blocks: no IR-95 test. A test for the label, the greyed state or the preselection waits on the answer.
Update 4 Dec 2026 (owner decision OQ-135, the three options and the readings above are kept as they are): the choice is now three independent items, Rocket, Crane and Firecracker, not "nothing / Rocket + Crane / Firecracker", and there are no free uses. The example now reads: level 18, owned 0 of each, coins 140 → all three items show "150 coins"; tapping Rocket is refused ("you have less than 150 coins", Option A), because 150 is above 140; nothing is chosen. With coins 340: Rocket and Crane can both be chosen (300), the Firecracker is refused (450 > 340; the message number is OQ-136 (d)). Under Option A the label "Free" can now only mean an owned item (cost 0 coins, one owned count spent); in the MVP every owned count is 0, so every label reads "150 coins". Option A's "nothing" preselected = no item on; Option C's retry preselection = the last attempt's whole set of items, each kept only if it can still be paid.

### OQ-134 · Is the level-start choice "the one pop-up before Play", and where do story cards go on levels 16 to 50? — ANSWERED (owner decision, 5 Dec 2026)
Decision: Owner decision, chat 5 Dec 2026. Her words: "Booster is a pop up or loading screen before the level starts". So the booster choice IS the one pop-up before Play (it matches Option A's reading: the choice is the pop-up). Follow-up answer: story cards play "right after Play, on the board" (at the start of the level), never before Play. This settles IR-87's "before or after its level" gap for levels 16 to 50, where the booster pop-up exists (beats 17, 20, 25, 30, 35, 40, 45, 50). Levels 1 and 15 have story beats too but no booster pop-up, and she was not asked about them at the time; answered later the same day: OQ-145 (Option B: they play before Play, as the one pop-up). Now in IR-87 and IR-95.

**GDD text to update (owner only), for OQ-134: DONE (5 Dec 2026, applied by the producer at the owner's request).** Fairness rules, Story › Story beats intro (with the OQ-145 and OQ-148 wording) and row 134 are in the GDD.
1. Meta & economy › Fairness rules › "At most one pop-up between the lobby and Play": add "(from level 16 this pop-up is the booster choice; story cards are not shown before Play; on levels 1 and 15, which have no booster choice, the story beat is the one pop-up)".
2. Story › Story beats (intro or note under the table): add the Story rule, updated 5 Dec 2026 for OQ-145 (Option B): "Levels 1 and 15: the story beat plays before Play, as the one pop-up. Levels 16 to 50: right after Play, on the board (at the start of the level), never before Play." (Updated again 5 Dec 2026 for OQ-148: use the sentence under OQ-148 item 1 instead, which moves the finale posters of 25 and 50 to after the win.) Also Story › "Each beat plays once, the first time its level is reached": keep, and add the placement sentence after it.
3. Rules clarifications: add a row 134 "Booster choice and story beats (owner decision, 5 Dec 2026) | The booster choice is the one pop-up before Play; story beats play after Play, on the board" (OQ-148: add "; the finale posters (25, 50) play after the win").

Original question, kept:
GDD says: Meta & economy › Fairness rules › "At most one pop-up between the lobby and Play. After a win, at most 2 screens; any other reward (an unlock, a gift, the unlimited-lives grant) shows as a badge on the map"; Story › "Each beat plays once, the first time its level is reached" (levels 17 short dialogue; 20, 35, 40, 45 story cards; 25 and 50 posters; 30 dialogue); IR-87 "Not yet specified … whether each plays before or after its level". The GDD doesn't say whether the choice screen counts as that one pop-up, so on level 20, for example, a story card plus the choice screen could be two screens before Play.
Example: level 20, first attempt (story card not yet seen).
- Option A: The choice screen is the one pop-up. Story beats from level 16 on don't play before Play: they play in the level (after Play) or after the result.
- Option B: The story card plays first and counts as the one pop-up; the choice is part of the level card on the map (a row of three buttons, not a pop-up), so there is still only one pop-up.
- Option C: Two screens are allowed on first tries of story levels (card, then choice); retries have the choice only. The owner edits the fairness rule to say so.
Minimal reading offered then (not what she chose; see the Decision above): Option B. It keeps the GDD's limit as written and puts the booster choice where the player already is when they press Play.
Blocks: nothing now. It blocks the level-start screen layout once StoryPlayer is built, and IR-87's "before or after" gap.

### OQ-135 · Pre-level boosters become three separate items (Rocket, Crane, Firecracker), 150 coins each, none free — ANSWERED (OWNER DECISION, overrides the GDD)
Decision: Owner decision, chat 4 Dec 2026 (owner: Angeline). Her words: "start with booster: choices should be crane, rocket or firecracker. If user selects either then it is chosen. If not, then none is chosen. None of these should be free, the player would either have earned them through side quests / gifts from developer or eventually have purchased them through packages, or it will cost them 150 coins per item." She answered the two questions the producer asked:
- (1) How many per attempt: **"Any mix, 150 each"**. Three separate items (Rocket, Crane, Firecracker), each turned on or off independently; each chosen item costs 150 coins, so up to 450 for all three; no limit of one per attempt.
- (2) Owned items: **"Count in the save, coins only for now"**. The save keeps an owned count per item (always 0 in the MVP: no side quests or packages are built, monetisation and side quests stay out of scope); an owned item is used before coins are charged for that item.
(The other options offered in that chat are not reproduced here; only the chosen ones are decisions.)
GDD said before 5 Dec 2026 (now replaced in the GDD, see the DONE block below): Meta & economy › Booster unlocks › "16 | Pre-level boosters | Pre-level | Start with a Rocket + Crane, or a Firecracker. … | 1 each free, then 150 coins each"; the paragraph "Pre-level boosters: one of the two per attempt, spent per attempt (a retry needs another, free or 150 coins)"; Rules clarifications row 93 "one pre-level booster per attempt, spent per attempt".
What changes (the rules now in IR-83, IR-95, IR-77, IR-80, IR-88, IR-84 pointer):
- (a) The bundle "Rocket + Crane" is two items, "rocket" and "crane". The Firecracker is unchanged.
- (b) The 1 free use of each is removed: free uses = 0. No coin-free pre-level pick exists except an owned item.
- (c) Any mix of the three can be chosen for one attempt, each paid when the attempt starts. A pick is **refused** if choosing it would take the attempt's total above the coins held; coins stay unchanged and the other picks stay chosen. The total is 150 × the number of chosen items the player does not own.
- (d) The save keeps an owned count per item; an owned item is spent before any coins, per attempt (a retry needs them again).
- (e) A cancelled attempt (IR-88) gives back every chosen item: each owned item spent, and all coins paid.
- (f) The win-streak chest (IR-84) is NOT changed: a developer gift (a free Rocket and Crane), not a booster choice; it costs nothing, uses no owned count, and its specials are placed after the booster specials.
- (g) Placement order for several items (IR-77): Rocket, Crane, Firecracker, each on its own plain piece, never under moss, taking that piece's colour; the board still has no match.
Blocks: nothing. Edge cases the decision leaves open are in OQ-136 (provisional defaults applied).

**GDD text to update (owner only), for OQ-135: DONE (5 Dec 2026, applied by the producer at the owner's request).** Items 1 to 8 are in the GDD (Booster unlocks paragraph and row 16, rows 93, 82, 135, Coins, Win streak, Save file note); item 9 was check-only. Original list, kept:
1. Meta & economy › Booster unlocks (the paragraph under the heading), replace "Pre-level boosters: one of the two per attempt, spent per attempt (a retry needs another, free or 150 coins)." with: "Pre-level boosters: Rocket, Crane and Firecracker are three separate items; before an attempt the player turns each on or off, in any mix. Each chosen item is spent per attempt (a retry needs them again) and costs 150 coins, or one owned item of that kind if the player has one (owned items are used before coins). A pick that would take the attempt's total above the coins the player has is refused; the other picks stay. None is free."
2. Meta & economy › Booster unlocks table, row 16 "Pre-level boosters": Effect cell, replace "Start with a Rocket + Crane, or a Firecracker." with "Start with any mix of a Rocket, a Crane and a Firecracker (three separate items, each on or off)." and add at the end of the cell "Placed in the order Rocket, Crane, Firecracker, each on its own piece."; last cell, replace "1 each free, then 150 coins each" with "150 coins each (an owned item is used first); no free uses".
3. Rules clarifications row 93 "Booster unlocks and payment": replace "one pre-level booster per attempt, spent per attempt" with "pre-level boosters are three separate items (Rocket, Crane, Firecracker) in any mix, each 150 coins unless owned, spent per attempt".
4. Rules clarifications row 82 "Where pre-level and streak-chest specials appear": add "Pre-level specials are placed in the order Rocket, Crane, Firecracker, each on its own piece; the streak chest's Rocket and Crane come after them."
5. Rules clarifications: add a row 135 "Pre-level boosters as three items (owner decision, 4 Dec 2026)": "Rocket, Crane and Firecracker are chosen separately, any mix, 150 coins each, no free uses; owned items (always 0 in the MVP) are used before coins; a pick that would take the total above the coins held is refused; a cancelled attempt gives every chosen item back; the streak chest is a gift and is unchanged".
6. Meta & economy › Currencies › Coins: "Spent on the continue, life refills and hero boosters" now misses the pre-level boosters: replace with "Spent on the continue, life refills, hero boosters and pre-level boosters".
7. Meta & economy › Currencies › Win streak: optional clarification at the end: "The chest is a gift, not a booster choice: it costs nothing and uses no owned pre-level items."
8. Technical design › Save file (the paragraph above the JSON example): add "the owned count of each pre-level item (Rocket, Crane, Firecracker; always 0 in the MVP)".
9. Checked, no change needed: MVP milestones › Cut list item 2 "Pre-level boosters (level 16)" (still true; no free use named); Level progression and Booster unlocks "Win targets assume no boosters" and "without boosters, pre-level boosters, streak-chest specials or continues"; the Fairness rules; the Research basis row "Boosters unlock one at a time with free uses (11, 16, 22, 29)" (a finding about the other game, and hero boosters still have free uses); "Unlocks at 11, 16, 23, 29 and 36, each a hero booster" (the unlock levels are unchanged). `levels_1_100_plan.csv` row 16 "Pre-level boosters unlocked": unchanged. `level_agent_brief.md` was not searched for "pre-level" (no search tool was available in this run); owner to check. CLAUDE.md › Owner decisions does not mention pre-level free uses, so nothing there disagrees; the owner may want to add this decision to it.

### OQ-136 · Edge cases the three-item pre-level decision leaves open — ANSWERED (owner decision, 5 Dec 2026)
Decision: Owner decision, chat 5 Dec 2026: accept all four defaults: (a) a whole start request over the coins held is refused; (b) the same item twice is refused; (c) old free uses are dropped, owned counts start at 0; (d) message N = the total the pick would reach (300, 450). Now in IR-83 ((a) to (c), 3 new tests) and IR-95 ((d)).
Context: OQ-135. The options below are kept as asked; the "Provisional default" in each is now the decision.
- (a) A start request that lists items whose total is above the coins held (the screen can't produce this, because it refuses such picks, but the save's start call can be given it directly). Option A: the whole start is refused, nothing changes, reason "not_enough_coins". Option B: charge the items that fit in the order rocket, crane, firecracker and drop the rest. Owner decision: A.
- (b) The same item named twice in a start request (e.g. two "rocket"). Option A: refused as a bad request, nothing changes. Option B: counted once. Owner decision: A.
- (c) A save made before this decision, which holds the old pre-level free uses (`rocket_crane` 1, `firecracker` 1). Option A: the old numbers are dropped; every owned count starts at 0 (the owner said free uses are removed and owned counts are 0 in the MVP). Option B: the old unused free uses become owned counts (rocket 1, crane 1, firecracker 1, or as the old numbers say). Owner decision: A.
- (d) The refusal message when a pick can't be afforded. OQ-133 Option A says "you have less than 150 coins". With several items the pick may be the 2nd or 3rd. Option A: N = the total the attempt would reach with the pick (300 for a 2nd paid item, 450 for a 3rd). Option B: N = 150, the item's own price. Owner decision: A (matches the rule "refused if the total would go above the coins held", and the continue offer's "N = that offer's price"). The text stays part of OQ-133.
Blocks: nothing.

---

## New questions from the Crane bump (5 Dec 2026)

Context: the owner added a "bounce" to the Paper Crane (OQ-137, below). The rule is IR-96. The questions that follow were the parts she left open; she answered all seven (OQ-138 to OQ-144) Option A on 5 Dec 2026, and the answers are in IR-96 and its tests.

### OQ-137 · Crane bump: a swap that leaves a Crane touching another Crane sets that Crane off, and the bump carries on — ANSWERED (OWNER DECISION, adds to the GDD)
Decision: Owner decision, chat 5 Dec 2026 (owner: Angeline), about the Paper Crane, "the unique selling point of this game". Her words: "I would like to also add a bounce or juice element to the crane. e.g. in level 20, I had two cranes side by side in a row, and then one neutral tile, followed by another crane (crane1, crane2, tile, crane3). If the 3rd crane is able to be swapped hard enough to mildly hit crane 2, it should set off the trigger to set off crane 1 and 2 as well." From the options the producer offered she chose:
- (1) **"Touch, then it carries along"**: a swap that ends with a Crane touching another Crane bumps it, and the bump passes down the line like Newton's cradle, so Cranes 2 and 1 both go off; each Crane then flies on its own as today; **no swipe-strength dependence** (it works the same for every player).
- (2) **"Cranes only"**: Rockets, Firecrackers and Jade Orbs do not bump; their rules stay as today.
(The other options offered in that chat are not reproduced here; only the chosen ones are decisions.)
GDD said before 5 Dec 2026 (the bump is now in the GDD, see the DONE block below): Core gameplay › Combos › "Crane + Crane is not a combo: each Crane flies on its own, the dragged one first (see Interaction rules)"; Interaction rules › "Crane swapped with another special | … With another Crane there is no combo: each flies on its own, the dragged one first"; Special pieces › "Paper Crane (signature) | … Flies to a goal tile; its target is shown with a dotted path before it flies"; Rules clarifications › row 04 (set-off specials share one waiting list), row 26 (swapped specials that don't combo), row 34 ("In Crane + Crane, the dragged Crane flies first"). The GDD has no rule that one Crane sets off another by touch.
What changes (the rule is IR-96):
- (a) A new way to set off a Crane: touch after a swap. Everything else about Cranes (targeting, take-off, landing, one hit per special) is unchanged.
- (b) Settled from existing rules, no question needed: a swap of a Crane with a plain piece or drop item is never snapped back and fires the Crane (IR-39, GDD row 03), a Crane + Crane swap is accepted (IR-27), so **a swap that makes a bump is always a valid swap, uses one move, and the swapped Crane flies as it does today**. A refused swap (IR-52) makes no bump. The bump **extends** IR-27 and IR-39; it replaces nothing.
- (c) The swipe strength in the owner's words ("swapped hard enough") is not a rule: by her choice (1) it is touch only, the same for every player.
Contradictions found with existing spec and GDD text (all small, none needs the owner except the cut-list wording):
1. IR-21 listed the ways a special fires as an exhaustive list (match, swap, tap, covered by another special); a bump is a fifth way for a Crane. IR-21 now names it.
2. IR-41 sets a special off only when "another special's effect covers its cell". A bump is touch, not covering, so it gets no hit on the bumped cell. IR-41 now notes this second way onto the waiting list.
3. IR-27 and the GDD say "Crane + Crane is not a combo: each flies on its own, the dragged one first". Still true; the bump is not a combo. The only change is that a third Crane touching either swapped Crane also goes off. IR-27 now says so.
4. GDD Technical design › level_bot "uses only taught specials and combos" and Core gameplay › "the idle hint shows a combo swap whenever one exists": the bump is neither taught nor a combo. Settled by OQ-143 A: not taught, not in the hint; the bot never plans one but does not avoid one (GDD line below, item 10).
5. GDD Cut list item 5 and CLAUDE.md › cut list say "The Crane combos are never cut: the Crane is the selling point". They don't mention the bump. Settled 5 Dec 2026: the owner put the bump on the never-cut list; the wording is item 6 below (GDD and CLAUDE.md are the owner's to edit; both now name the bump, 5 Dec 2026, so they agree with the owner's decision).
No contradiction found with IR-92 (a bump is not a match and not a combo), IR-39 (the bump is read on the board as the swap leaves it and adds to its order), IR-45, IR-50, IR-52, IR-56.
Blocks: nothing. The edge cases it left open, OQ-138 to OQ-144, were answered Option A each on 5 Dec 2026 (below).
Cut list (owner decision, 5 Dec 2026): the Crane bump joins the NEVER-CUT list with the other Crane combos. The GDD cut list item 5 and CLAUDE.md wording now say so (5 Dec 2026, item 6 below).

**GDD text to update (owner only), for OQ-137: DONE (5 Dec 2026, applied by the producer at the owner's request).** Items 1 to 6 and 10 to 12 are in the GDD (Paper Crane row, paragraph after Combos, new Interaction rules row "Crane bump" with the item 11 flight order, "Crane swapped with another special", rows 137 to 144, cut list item 5, level_bot); CLAUDE.md's cut list now reads "never the Crane combos or the Crane bump". Optional items 7 and 8 were skipped; item 9 was check-only. Original list, kept:
1. Core gameplay › Special pieces › Paper Crane row, Effect cell: replace "Flies to a goal tile; its target is shown with a dotted path before it flies" with "Flies to a goal tile; its target is shown with a dotted path before it flies. Bumps other Cranes: a swap that leaves a Crane touching another Crane sets that Crane off too (see Combos and Interaction rules)".
2. Core gameplay › paragraph after the Combos table: after "Crane + Crane is not a combo: each Crane flies on its own, the dragged one first (see Interaction rules)." add "Cranes also bump each other: if a swap leaves a Crane touching another Crane (up, down, left or right, any colour), that Crane is set off too, and the bump carries on to every Crane touching it, like a Newton's cradle, so a row of Cranes goes off together. It works the same for every player: there is no swipe strength to get right. Only Cranes bump; Rockets, Firecrackers and Jade Orbs do not. Each Crane then flies on its own to its own target."
3. Interaction rules table, a new row after "Crane swapped with another special (Jade Orb included)": "Crane bump | A swap that leaves a Crane touching another Crane (up, down, left or right, any colour) sets that Crane off, and the bump carries on to every Crane touching a bumped Crane. Each bumped Crane is lifted off the board and fires as its own special after the swapped Crane, from the shared waiting list (row 04: lowest, then left-most), picking its own target. The swapped Crane flies as usual. Only Cranes bump. Only the player's swap bumps (not a tap, booster, fall, refill, cascade or a Crane made by a match; OQ-138). The carry reaches the whole connected group of Cranes, sideways and round corners (OQ-139). Contact is read on the board as the swap leaves it; a match the swap makes resolves first, then the bump; a Crane in that match is not bumped twice but passes the carry on (OQ-140). Every accepted Crane swap bumps, combos included, Crane + Jade Orb too (OQ-142). A Crane under moss is not bumped and passes nothing on (OQ-144)."
4. Interaction rules › "Crane swapped with another special (Jade Orb included)": at the end of the last sentence ("With another Crane there is no combo: each flies on its own, the dragged one first") add " (a bump may set off a third Crane touching them, see Crane bump)".
5. Rules clarifications: add a row "137 | Crane bump (owner decision, 5 Dec 2026) | A swap that leaves a Crane touching another Crane bumps it, and the bump carries on down the line like Newton's cradle; each Crane then flies on its own as today. No swipe-strength dependence. Cranes only: Rockets, Firecrackers and Jade Orbs do not bump". Also change the table's intro sentence (currently "OQ-01 to OQ-132 …") to include OQ-137.
6. MVP milestones › Cut list item 5 (and the same sentence in `CLAUDE.md` › cut list, which only the owner edits; the rules-keeper does not edit CLAUDE.md): replace "The Crane combos are never cut: the Crane is the selling point." with "The Crane combos and the Crane bump are never cut: the Crane is the selling point." (Owner decision, 5 Dec 2026: the bump joins the never-cut list. CLAUDE.md's wording is "never the Crane combos: the Crane is the selling point"; the matching replacement there is "never the Crane combos or the Crane bump: the Crane is the selling point".)
7. Core gameplay › the sentence "The Paper Crane is the one "signature, telegraphed" twist …" (below the Special pieces table): optional, add "Its bump is just as clear: Cranes that touch after a swap visibly knock each other off."
8. Feel, juice & sound: if the owner wants the bump's look and sound written into the GDD, add them there (the art and juice chat owns the wording; the rules side only needs "a `crane bump` event per bumped Crane, with the step along the line").
9. Checked, no change needed: Core gameplay › Rules › "Specials fire when matched, swapped or tapped" (the bump is a result of a swap); Interaction rules › "What a special hits", "Obstacles bigger than one cell", "Firecracker's double blast" (a bump hits nothing); Rules clarifications rows 12, 16, 17, 34, 124 (unchanged).
10. (Added 5 Dec 2026, OQ-143 A.) Core gameplay › paragraph after the Combos table (after "the idle hint shows a combo swap whenever one exists"): add "The Crane bump is not taught and the idle hint does not show it; players find it through play." Technical design › level_bot (after "uses only taught specials and combos"): add "It never plans a Crane bump but does not avoid one: if its chosen swap bumps, the bump happens."
11. (Added 5 Dec 2026, OQ-141 A.) Interaction rules › the new "Crane bump" row (item 3): the flight order is stated there ("fires … from the shared waiting list"); optionally add "so in a row Crane 1, Crane 2, tile, Crane 3 the flights are Crane 3, Crane 1, Crane 2 (the knock animation may still show the wave 3, 2, 1)".
12. (Added 5 Dec 2026.) Rules clarifications: rows 138 to 144 for the seven answers, or fold them into row 137.

### OQ-138 · Crane bump (a): only the player's swap, or also a Crane that lands next to a Crane by a fall or a match? — ANSWERED (A, owner decision, 5 Dec 2026)
Decision: Option A (only the player's swap bumps). Now in IR-96.
GDD says: the owner's decision names "a swap that ends with a Crane touching another Crane". Core gameplay › "Specials fire when matched, swapped or tapped (tap costs a move)"; Rules clarifications › row 05 "Cascade matches | Make specials by the same rules as player matches", row 19 (falling and refill). Two Cranes can also come to touch without a swap: a Crane falls next to one, a refill brings a Crane next to one, a 2×2 match makes a new Crane next to one.
Example: a column of plain pieces falls and a Crane lands next to another Crane at the end of a cascade.
- Option A (chosen): only the player's swap. A swapped Crane, in its new cell, is the only trigger. A tap, a booster, a fall, a refill, a cascade and a Crane made by a match never bump.
- Option B: A, plus a Crane that falls or is refilled next to a Crane during the cascades after the player's move.
- Option C: any time two Cranes become orthogonally adjacent, also a Crane made by a match.
Recommendation: A. It is what the owner's words say ("swap"), it keeps the player in control (B and C would set Cranes off with no action, in the middle of a cascade, and together with "no limit on fires per move", row 117, could clear much of a board unasked), and it keeps the tests, the bot and the validator simple. If the owner wants cascades to bump later, B can be added without changing A.
Blocks: the "only a swap bumps" test in IR-96.

### OQ-139 · Crane bump (b): which neighbours count, and does the carry reach sideways? — ANSWERED (A, owner decision, 5 Dec 2026)
Decision: Option A (the whole connected group of Cranes, sideways and round corners). Now in IR-96.
GDD says: nothing; the owner's words are "touching another Crane" and "passes down the line like Newton's cradle". A line is the example; a corner or a cluster of Cranes is not mentioned.
Example: Crane C is swapped to (3,4). Crane B is above it at (3,3) and Crane A is right of B at (4,3) (diagonal to C).
- Option A (chosen): a cluster. The swapped Crane bumps every Crane touching it on any side; each bumped Crane bumps every Crane touching it; repeat until none is new. In the example B and A both go off.
- Option B: a straight line only. Only the Crane directly ahead in the direction the swapped Crane moved is bumped, and the carry continues only along that same line. In the example nothing happens (C moved left; no Crane is directly to its left). (For Crane + Crane, where both move, a direction would need to be defined.)
- Option C: all four sides for the swapped Crane, then each bumped Crane passes the bump only straight on, in the direction it was hit from. In the example B is bumped and A is not.
Recommendation: A. It follows "touching" literally, covers the owner's row example, needs no direction rule, and is easy for a player to read ("everything connected goes").
Blocks: the "side contact and the carry" test in IR-96.

### OQ-140 · Crane bump (c): a swap that lines up a colour match and also bumps — which comes first? — ANSWERED (A, owner decision, 5 Dec 2026)
Decision: Option A (match first, then bump; a Crane in the match is not bumped twice but passes the carry on). Now in IR-96.
GDD says: Rules clarifications › row 26 "The swap completes; any match it makes resolves first, then each special fires from the cell it sits in. When a swap makes a match, the swapped special, and any coloured special in a match, is lifted off the board as the match resolves"; row 18 (Cranes keep a colour and match like normal pieces); row 124 (combo wins over a match, combos only). The owner's decision says any Crane touching a Crane bumps (no colour condition, so colour is not a question). Not said: what happens when the swapped Crane is also in a colour match, and what to do with Cranes in that match.
Example: red Crane swapped between two plain R and next to a blue Crane.
- Option A (chosen): the match resolves first (row 26); the swapped Crane is lifted by it. Contact is read on the board exactly as the swap left it. A Crane inside the match is already lifted, so it is not bumped a second time, but it still passes the carry on; every other Crane reached is bumped and queued.
- Option B: a swap that makes a match makes no bump (the match wins entirely, like a combo in row 124).
- Option C: the bump first, then the match. Bumped Cranes are lifted before the match clears, so a bumped Crane that would have been in the match leaves it (the match may shrink or fail).
Recommendation: A. It keeps row 26 as written, never throws a match away, and the contact is read at one fixed moment.
Blocks: the "match first, then bump" test in IR-96.

### OQ-141 · Crane bump (e): in which order do the bumped Cranes fly? — ANSWERED (A, owner decision, 5 Dec 2026)
Decision: Option A (flights in waiting-list order: the swapped Crane first, then lowest then left-most; in her row example Crane 3, 1, 2; the knock animation may still show the wave 3, 2, 1). Now in IR-96.
GDD says: Rules clarifications › row 04 and row 47 "One shared waiting list: the lowest, then left-most, set-off special fires next"; row 128 (each new Crane picks its target when its turn comes, one finishing before the next); row 34 ("In Crane + Crane, the dragged Crane flies first"). The owner's words: "each Crane then flies on its own as today". Not said: the order of the bumped Cranes. The swapped Crane flying first and the bump being lifted at the swap are settled by IR-39 and IR-41 and are not asked.
Example (the owner's row): Crane 1 at (1,4), Crane 2 at (2,4), plain tile, Crane 3 swapped to (3,4). The bump travels 3 → 2 → 1.
- Option A (chosen): like every set-off special, from the shared waiting list: the swapped Crane first, then lowest then left-most. Flights: Crane 3, Crane 1, Crane 2 (Crane 1 is left of Crane 2).
- Option B: in the order the bump travelled (nearest the swapped Crane first; within a step, lowest then left-most). Flights: Crane 3, Crane 2, Crane 1 (the order looks like the cradle).
Recommendation: A. It is the one ordering rule players and tests already know (row 04); the bump animation can still show the wave 3 → 2 → 1 first, and each Crane picks its own target at its turn, so the order only changes which Crane gets which target. Choose B if the owner wants the flights to follow the visible wave; it costs one extra rule.
Blocks: the flight order in IR-96's first and third tests.

### OQ-142 · Crane bump (f): does it also happen in the Crane + Rocket, Crane + Firecracker and Crane + Jade Orb swaps? — ANSWERED (A, owner decision, 5 Dec 2026)
Decision: Option A (every accepted Crane swap bumps, combos included, Crane + Jade Orb too). Now in IR-96 (one new test for Crane + Jade Orb).
GDD says: Combos › "Paper Crane + Firecracker", "Paper Crane + Rocket", "Paper Crane + Jade Orb" and the paragraph after the table; Interaction rules › "Crane swapped with another special"; rows 122, 125, 132. The owner's decision: "a swap that ends with a Crane touching another Crane bumps it" and "Cranes only" (a Rocket, Firecracker or Jade Orb never bumps). It doesn't say whether a combo swap, where the swapped Crane ends next to a third Crane, bumps it. In Crane + Jade Orb the swapped Crane is used up and never takes off.
Example: Crane swapped with a Firecracker so that the Crane ends next to another Crane.
- Option A (chosen): yes, every accepted swap of a Crane bumps, read from the Crane's cell after the swap. The combo is unchanged; the bumped Crane is lifted and fires from the waiting list after the combo has finished (as a special in the blast does, IR-41).
- Option B: no bump in combos; only Crane + plain piece or drop item and Crane + Crane.
- Option C: as A, except Crane + Jade Orb (the used-up Crane bumps nothing).
Recommendation: A. The owner's sentence has no exception, a combo is the player's best move and the bump is part of "what a Crane does", and one rule for every Crane swap is simplest. C is a small step back if a used-up Crane that still bumps looks odd.
Blocks: the "combo swap still bumps" test in IR-96 (Crane + Firecracker; Rocket the same, Orb depends on the option).

### OQ-143 · Crane bump (g): is it taught, shown by the idle hint, used by the bot, and what must the level designer know? — ANSWERED (A, owner decision, 5 Dec 2026)
Decision: Option A (found through play: no tutorial, not in the idle hint; the bot never plans a bump but does not avoid one). Now in IR-96 (one new bot test). The designer note below stays as advice.
GDD says: Core gameplay › "Two combos get a tutorial: Rocket + Rocket at level 8 and Rocket + Firecracker at level 12. The others are found through play, and the idle hint shows a combo swap whenever one exists"; Technical design › level_bot "plays each level 500× with a greedy, human-like policy that uses only taught specials and combos"; Special pieces › Paper Crane tutorial at level 5. A bump is not a combo, so none of this covers it. The bot uses the real MatchResolver (CLAUDE.md), so if it makes a swap that happens to bump, the bump happens.
Example: level 20 (a hard level) with pinned Cranes in a row, like the owner's.
- Option A (chosen): not taught, no tutorial, not shown by the idle hint. The bot never chooses a swap in order to bump, but does not avoid one either: if its chosen swap bumps, the engine applies it. It is discovered through play.
- Option B: as A, but the bot (and the hint) skip any swap that would bump, so tuned win rates never include it.
- Option C: taught, from level N (the owner names it): a `tutorial` name (a new `crane_bump` in IR-89) with two Cranes pinned in `fixed_tiles`, and the bot may use it from N.
Recommendation: A. The bot can't use the bump knowingly without being taught it, avoiding it would make the bot play worse than a human could, and the bump only ever helps the player. Because it is the Crane's signature the owner may prefer C; if so she names the level and the hint cells.
Note for the level-designer (not a rule): two Cranes pinned next to each other, or in a row with one plain tile between them, or Cranes that can fall together, now form a bump line for the first Crane swapped beside them; this makes a level easier. Pin Cranes in such shapes only on purpose; the validator does not check it (no rule exists for it).
Blocks: no IR-96 test. A test for a `crane_bump` tutorial name or a hint waits on the answer.

### OQ-144 · Crane bump (h): is a Crane under moss bumped, and does it pass the carry on? — ANSWERED (A, owner decision, 5 Dec 2026)
Decision: Option A (a Crane under moss is not bumped and passes nothing on). Now in IR-96.
GDD says: Rules clarifications › row 29 and row 57 "Locked: can't be swapped and don't fall … another special can set it off"; row 21; row 108 (Hoof Tap on a special under moss sets it off). A bump is touch from a Crane, not a special covering the cell, and the GDD doesn't say whether a locked Crane can be set off that way.
Example: Crane B under creep moss hp 1 next to the swapped Crane, Crane A on the far side of B.
- Option A (chosen): a Crane under moss is not bumped and does not pass the carry on; A is not reached.
- Option B: it is bumped like any Crane (lifted, queued) and passes the carry on; when it fires, its take-off hits the moss (IR-48).
Recommendation: A. Locked pieces stay locked until the moss is cleared (row 29); Option B would let touch do what only a special can.
Blocks: the "covered Crane" test in IR-96 (now written; answered A).

---

## New question from the story-card answer (5 Dec 2026)

### OQ-145 · Where do the story beats of levels 1 and 15 play, now that levels 16 to 50 play them after Play? — ANSWERED (OWNER DECISION, chat 5 Dec 2026, Option B)
Decision: Option B. The story beats of levels 1 and 15 MAY play BEFORE Play, as the one pop-up on those levels (there is no booster pop-up before level 16, so they don't compete with it). Levels 16 to 50 stay as decided under OQ-134 (booster pop-up before Play; story cards right after Play, on the board). Now in IR-87 (level 1 comic before the board now agrees with IR-87; 3 new tests). GDD text: under OQ-134's block below (the Story rule).
GDD says: Story › Story beats, levels 1–50 (level 1 "Intro comic (4 panels, skippable…)"; level 15 a story card, a hard level's mini beat); Meta & economy › Fairness rules › "At most one pop-up between the lobby and Play"; IR-87 (level 1's beat plays before the board, owner decision 28 Nov 2026 › story_beat "intro"). The owner's answer to OQ-134 (5 Dec 2026): the booster choice is the one pop-up before Play (it exists from level 16), and story cards play "right after Play, on the board", never before Play. She was not asked about levels 1 and 15, which have a beat but no booster pop-up, so the answer doesn't clearly cover them. Level 1 is also the only beat the 28 Nov decision puts before the board.
Example: a new player opens the game for the first time (level 1), or reaches level 15 for the first time.
- Option A: One rule for every beat. Levels 1 and 15 also play their beat right after Play, on the board, at the start of the level. Level 1's comic then plays after Play and before the first move; IR-87's "before the board is shown" for level 1 is replaced.
- Option B: Levels 1 and 15 have no booster pop-up, so their beat may play before Play as the one pop-up allowed there; level 1's decision stays as it is and level 15's beat plays before Play. From level 16 the answer to OQ-134 applies.
Blocks: nothing. It blocks the story beat placement for levels 1 and 15 in IR-87 (one test) once StoryPlayer is built.

### OQ-146 · Do hero boosters have free uses? — ANSWERED (OWNER DECISION, chat 5 Dec 2026, REVISED the same day, overrides the GDD)
Decision: Each hero booster has exactly ONE free use, and only in its tutorial level, the level that unlocks it: Hoof Tap level 11, Tail Slam 23, Bamboo Dash 29, Feather Fan 36. Every other use, in any level, costs coins, the same prices as before: Hoof Tap 100, Tail Slam 200, Bamboo Dash 150, Feather Fan 100. (This replaces the owner's first answer of 5 Dec 2026, "no free uses at all"; the GDD's "3 free, then 100" and the free counts 3, 2, 2, 2 are dropped.) Unlocking at levels 11, 23, 29 and 36 is unchanged. Owner answers to the producer's two questions:
- (1) If the player doesn't use the free use in the tutorial level, it is gone when that level ends: no carry-over; nothing is kept in the save for later levels.
- (2) The free use is spent only when the player actually taps a cell (or fires the booster); retries of the tutorial level still have it until it has been used; a cancelled attempt gives it back (IR-88: an attempt cancelled before the first move restores everything as today); once actually used it stays spent even if the attempt then fails or is quit.
The save stays minimal: it keeps which hero boosters are unlocked and nothing more for them (no owned count in the MVP, no free-use mark). Owner addition, chat 5 Dec 2026: a later owned count shown on the button (packs, rewards elsewhere) is expected, post-MVP and not built now; when it exists an owned booster would be used before coins, as for pre-level items (IR-83). Nothing is added to the save, API or tests now. A save made earlier that holds hero counts drops them on load, the same as OQ-135 (c).
GDD says: Meta & economy › Booster unlocks, "3 free, then 100 coins each" (Hoof Tap), "2 free, then 200 / 150 / 100 coins each" (Tail Slam, Bamboo Dash, Feather Fan), and "With no free uses left, each use costs its price at the moment of use"; Save file example `"boosters": {"hoof_tap": 3, "tail_slam": 2, "bamboo_dash": 0, "feather_fan": 0}`. The decision replaced these; the GDD now carries it (5 Dec 2026, DONE block below).
Now in: IR-82 (the rule: one free use in the tutorial level only, then coins), IR-90 (the Hoof Tap button shows locked, then "free" while the free use is available, otherwise 100; free use spent only when a cell tap goes through), IR-78 (save contents: unlocks only, a save with old hero counts drops them), IR-80 (coins: paid except the free use), IR-88 (a cancelled attempt gives the free use back), IR-36 (example lines only: each names its level so it is a paid use).
Defaults chosen by the rules-keeper (NOT owner decisions; the owner asked for them to be flagged, not asked about):
- (a) "The level ends" = the tutorial level is won (a fail or quit leads to a retry of the same level, which still has the free use if unused). After the win the free use is gone.
- (b) The button shows "free" while the free use is available in the level being played (level 11 for Hoof Tap, before it is used), otherwise its price (100 for Hoof Tap). No count in the MVP (a later owned count is expected, not built now).
- (c) The free use is kept for the running session only, not written to the save (the owner chose a minimal save). A game closed or killed mid-level is a quit (IR-38), and nothing beyond what IR-38 and IR-88 already do for the attempt is saved, so after a restart, with the tutorial level still unwon, the free use is available again. This sits a little oddly with "once actually used it stays spent even if the attempt is quit" (which the spec applies to a quit inside the game, same session). If the owner wants a used free use to survive closing the game, the save needs a one-line mark for the unwon tutorial level: say so and it becomes a new rule.
- (d) A free use takes no coins and is not refused for lack of coins (a player with 0 coins can use it).
- (e) A save written earlier that holds hero counts still drops them on load (unlocks kept).
- (f) A tap that is not a use (a hole, the button tapped again, a locked booster, a move still resolving, IR-90) spends nothing, free or paid.
Blocks: nothing.

**GDD text to update (owner only), for OQ-146: DONE (5 Dec 2026, applied by the producer at the owner's request).** Items 1 to 7 and 10 are in the GDD (Booster unlocks paragraph, column header "Free use, then", the four price cells, Save file example `"boosters": ["hoof_tap", "tail_slam"]`, row 146). Optional items 8 (Overview MV-finding line) and 9 (a "free" label in row 102) were skipped, so the button's "free" label stays rules-keeper default (b). Original list (line numbers as of 5 Dec 2026, before the edit), kept:
1. Meta & economy › Booster unlocks, the paragraph (line 496): "With no free uses left, each use costs its price at the moment of use; uses are never bought ahead" becomes "Each hero booster has one free use, in its tutorial level only (the level that unlocks it); it is spent only when a cell is actually tapped or the booster fired, retries of that level still have it until it is used, and an unused one is gone when the level is won. Every other use costs its price at the moment of use; uses are never bought ahead". The rest of that paragraph (pre-level boosters) is OQ-135's block.
2. Booster unlocks table, column header (line 498) "Free uses, then" becomes "Free use, then" (or "Cost"); the Pre-level row (line 501) is OQ-135's block.
3. Hoof Tap cell (line 500): "3 free, then 100 coins each" becomes "1 free use in the tutorial level only, then 100 coins".
4. Tail Slam cell (line 502): "2 free, then 200 coins each" becomes "1 free use in the tutorial level only, then 200 coins".
5. Bamboo Dash cell (line 503): "2 free, then 150 coins each" becomes "1 free use in the tutorial level only, then 150 coins".
6. Feather Fan cell (line 505): "2 free, then 100 coins each" becomes "1 free use in the tutorial level only, then 100 coins".
7. Technical design › Save file example (line 579): `"boosters": {"hoof_tap": 3, "tail_slam": 2, "bamboo_dash": 0, "feather_fan": 0}` is no longer right (free-use numbers). Replace with the unlocked boosters only, e.g. `"boosters": ["hoof_tap", "tail_slam"]` (field shape is the engineer's choice; the sentence above the example at line 569 already says the save keeps "which boosters are unlocked"). The `"level": 28` example fits: Hoof Tap (11) and Tail Slam (23) unlocked, Bamboo Dash (29) and Feather Fan (36) not yet. The free use is not in the save.
8. Overview › "What the footage showed" table, line 55 (MV finding "Boosters unlock one at a time with free uses (11, 16, 22, 29)"): this describes Match Villains, not Mythic. Mythic now also has one free use per booster (in its tutorial level), so the finding still roughly fits; optional: leave it, or add "(Mythic: 1 free use in the tutorial level only, then coins)".
9. Rules clarifications rows 102 and 103 (lines 316 and 317, the Hoof Tap button and the refused tap): checked, they do not mention free uses; the button's "free" label (default (b)) could be added to row 102. Row 93 (one pre-level booster per attempt) is OQ-135's block.
10. Optional, add a Rules clarifications row 146: "Hero boosters: one free use, tutorial level only | Each hero booster has one free use in the level that unlocks it (11, 23, 29, 36), spent only when a cell is tapped or the booster fired; retries keep it until used; a cancelled attempt gives it back; unused, it is gone when the level is won; then 100 / 200 / 150 / 100 coins a use; the save keeps only which are unlocked; a save with old counts drops them".
Checked and left alone: line 481 ("four hero boosters that unlock one at a time" says nothing about free uses); line 487 (Coins, "Spent on the continue, life refills and hero boosters": still true); line 507 (post-MVP guardian boosters "1 free charge every level": Ox, Rabbit and Dog boosters are out of scope; the owner decides whether that cell follows this logic when those are designed); line 509 ("Using a booster uses no move"; "Win targets assume no boosters"): unchanged. `CLAUDE.md` Owner decisions already says "coins pay for hero boosters (100–200)" and "any free per-level powers" are cut: no change needed there.

## Owner answers on Tail Slam, finale beats and story-card text (chat 5 Dec 2026)

### OQ-147 · How is Tail Slam used in a level, and what does it cover near an edge? — ANSWERED (OWNER DECISION, chat 5 Dec 2026, Option A)
Decision: Option A. "Like Hoof Tap: arm the button, tap any playable cell = the centre of the 3×3. Near an edge the block is cut off by the board (only cells on the board/playable are covered). Same cancel/refuse rules as Hoof Tap; 200 coins, free once on level 23 (OQ-146)." Now in IR-97 (new, section I); pointer in IR-90 (its "Tail Slam … NOT yet specified" now names IR-97 for Tail Slam; Bamboo Dash and Feather Fan stay unspecified).
GDD says: Meta & economy › Booster unlocks › "23 | Binturong's Tail Slam | In-level | Smashes a 3×3 block (one hit to every cell in it)" (no word on how the block is chosen or what happens at an edge or next to a hole); the Hoof Tap row and Rules clarifications rows 102 to 105 give the arm-then-tap flow for Hoof Tap only; IR-90 "Tail Slam, Bamboo Dash and Feather Fan: the same flow is NOT yet specified".
Options shown:
- Option A (chosen): Like Hoof Tap: arm the button, tap any playable cell = the centre of the 3×3. Near an edge the block is cut off by the board (only cells on the board/playable are covered). Same cancel/refuse rules as Hoof Tap; 200 coins, free once on level 23 (OQ-146).
- Option B: The same, but the centre can't be an edge cell (a tap on an edge cell is refused or moves the centre in), so the block is always a full 3×3 on a rectangular board.
Settled by existing rules, so not asked: what the use does to each covered cell (IR-36, IR-34, OQ-110 A: specials set off), no move used (IR-62), can win (IR-56), a hole tapped as the centre cancels (OQ-104 A, "same cancel rules"), refused with too few coins and stays armed (OQ-103 A), not usable while a move or booster resolves, in the finale, on result screens or during the continue offer (OQ-105 A), the one free use in level 23 only (OQ-146), a cancelled attempt relocks it (IR-88). Code check (5 Dec 2026): `SpecialFiring.rect_cells` already returns only the playable cells of the 3×3 (off-board cells and holes skipped), so `BoosterService.tail_slam` already clips as Option A says; `LevelSession` arms only `hoof_tap` today (level_session.gd line 182), so the button flow is still to build.
Defaults chosen by the rules-keeper (NOT owner decisions; flagged, not asked):
- (a) Only one hero booster can be armed at a time: arming Tail Slam while Hoof Tap is armed disarms Hoof Tap (and the other way round); nothing is spent by either. If the owner wants otherwise, say so.
- (b) Holes inside the 3×3 are not hit and get no event; a multi-cell obstacle with cells both inside and outside the block still takes one hit (IR-36, IR-07).
Blocks: nothing.

**GDD text to update (owner only), for OQ-147: DONE (5 Dec 2026, applied by the producer at the owner's request).** Item 1 (Tail Slam Effect cell) and optional item 2 (row 147) are in the GDD. Original list, kept:
1. Meta & economy › Booster unlocks table, Tail Slam row, Effect cell (line 502): "Smashes a 3×3 block (one hit to every cell in it)" becomes "Smashes a 3×3 block (one hit to every cell in it). Tap the button to arm it, then tap a cell: the block is centred on that cell; near an edge or a hole only the board's playable cells in the block are hit. Cancelling, refusal for coins and when it can't be used are as for Hoof Tap". The last cell of that row is OQ-146's block (item 4).
2. Optional, Rules clarifications: add a row 147 "How Tail Slam is used | As Hoof Tap (rows 102 to 105): arm, then tap a playable cell = the centre of the 3×3; near an edge or a hole only playable cells are hit; a hole tapped cancels; 200 coins, free once on level 23".
Checked and left alone: line 108 (Binturong profile, "Tail Slam: smashes a 3×3 block (23)"): still true; line 204 (Interaction rules row, boosters on fragments and drop items) and row 110 (line 324, Tail Slam on specials): unchanged.

### OQ-148 · When do the chapter finale beats (posters) of levels 25 and 50 play: at the start or after the win? — ANSWERED (OWNER DECISION, chat 5 Dec 2026, Option A)
Decision: Option A. "After winning 25: story as a reward, matches 'ends with'. Plays on the board after the win, before the result screen. Same rule later for 50." Now in IR-87 (rule, Applies to, tests changed); pointers in IR-63 and IR-95. This replaces, for levels 25 and 50 only, OQ-134's "right after Play, on the board, at the start of the level"; the beats of 17, 20, 30, 35, 40 and 45 still play right after Play.
GDD says: Level progression › Chapters (line 448) "Each finale ends with a chapter story card"; plan CSV (`levels_1_100_plan.csv`) rows 25 and 50 "Chapter finale: 4 goals, open board, ends with a story card"; Story › Story beats (line 89) level 25 "Poster (big reveal); soul fragments unlock", (line 94) level 50 "Poster + celebration"; Overview › design pillar 4 (line 16) "Story as reward"; against IR-87 (from OQ-134) "levels 17 to 50 play right after Play, on the board", whose test listed "a poster on 25 and 50 after Play".
Options shown:
- Option A (chosen): After winning 25: story as a reward, matches "ends with". Plays on the board after the win, before the result screen. Same rule later for 50.
- Option B: At the start, as IR-87 says now (right after Play, on the board).
- Option C: Both: a short part at the start and the poster after the win.
Defaults chosen by the rules-keeper (NOT owner decisions; flagged, not asked):
- (a) "After the win, before the result screen" = after the win finale (the remaining moves turned into finale Rockets that fire, IR-16, and the board settles), then the poster on the board, then the win result screen. The finale Rockets' coins are already counted when the poster plays; the poster changes no coins, moves or goals.
- (b) A failed attempt of 25 or 50 never plays the poster and does not mark it seen (a fail with a continue, a declined offer, a quit or a killed app included); the next attempt that is won plays it. A cancelled attempt (IR-88) can't reach it (its board never built).
- (c) The poster is marked seen when it starts playing (skipping it still counts, IR-87). A won level can't be replayed (IR-79), so it can never play twice anyway; if the game is closed during the poster, the win already counts and the poster is not shown again.
- (d) Fairness check: "After a win, at most 2 screens" (line 513) holds: the poster and the win result screen are the 2; level 25's "soul fragments unlock" and level 50's restoration show as badges on the map (same line), not as extra screens. If the owner counts the poster as a screen and wants the milestone (OQ-95) or another screen after it, the fairness line needs her edit.
Blocks: nothing.

**GDD text to update (owner only), for OQ-148: DONE (5 Dec 2026, applied by the producer at the owner's request).** Items 1 to 4 are in the GDD (Story beats placement sentence, "after the win" in the level 25 and 50 cells, Fairness rules "on finales: the chapter poster, then the result screen", rows 134 and 148). Original list, kept:
1. Story › Story beats, line 81 (and the placement sentence added under OQ-134 item 2): the placement sentence becomes "Levels 1 and 15: the story beat plays before Play, as the one pop-up. Levels 17, 20, 30, 35, 40 and 45: right after Play, on the board (at the start of the level), never before Play. Finales 25 and 50: after the level is won, on the board, after the win finale and before the win result screen; a failed attempt never plays it."
2. Story beats table, level 25 "Delivered as" cell (line 89): "Poster (big reveal); soul fragments unlock" becomes "Poster (big reveal) after the win; soul fragments unlock". Level 50 cell (line 94): "Poster + celebration" becomes "Poster + celebration after the win".
3. Meta & economy › Fairness rules, line 513: optional, after "After a win, at most 2 screens" add "(on finales: the chapter poster, then the result screen)".
4. Rules clarifications row 134 (proposed under OQ-134 item 3, not yet in the GDD): "story beats play after Play, on the board" becomes "story beats play after Play, on the board; the finale posters (25, 50) play after the win". Optional new row 148 "Finale posters | Levels 25 and 50: after the win (after the win finale, before the result screen); never on a failed attempt".
Checked and left alone: line 448 ("Each finale ends with a chapter story card") and the plan CSV ("ends with a story card") now agree with the spec; line 16 (pillar 4) fits.

### OQ-149 · What text do story cards show in the grey box, and where does it live? — ANSWERED (OWNER DECISION, chat 5 Dec 2026, Option A)
Decision: Option A. "GDD lines as placeholders: each card shows its GDD beat text (GDD › Story › Story beats table) with a Skip button, read from data/story/*.json, so the art chat can swap in art and final words later." Now in IR-98 (new, section K).
GDD says: Technical design (line 553) "`StoryPlayer` | Dialogues and story cards from `data/story/*.json`"; Story › Story beats table (lines 85 to 94, "Beat" column); level 1 "Intro comic (4 panels, skippable…)" (line 85) and its 4 panels written out under "Level 1 intro comic" (lines 133 to 138). The GDD gives no file layout and no grey-box text rule.
Options shown:
- Option A (chosen): GDD lines as placeholders: each card shows its GDD beat text (GDD › Story › Story beats table) with a Skip button, read from data/story/*.json, so the art chat can swap in art and final words later.
- Option B: The owner writes the final lines first; StoryPlayer waits for them.
Defaults chosen by the rules-keeper (NOT owner decisions; flagged, not asked):
- (a) One file per beat, `data/story/beat_NNN.json` (NNN = the level, 3 digits), holding the level number, how it is delivered (comic, card, dialogue, poster) and a list of 1 or more text panels. Field names are the engineer's (API_CONTRACT).
- (b) Files are required now for the chapter 1 beats only: 1, 15, 17, 20, 25 (the levels built so far reach 25). The files for 30, 35, 40, 45 and 50 become required when levels 26 to 50 are built; until then, what StoryPlayer does with a missing file is not specified.
- (c) Level 1's comic has 4 panels, taken from the GDD's "Level 1 intro comic" list (lines 135 to 138), one line per panel; every other beat has 1 panel with its "Beat" text from the table.
- (d) Tap-to-continue goes to the next panel and closes the beat after the last panel; Skip closes the whole beat at once. Both mark it seen (IR-87).
Blocks: nothing.

**GDD text to update (owner only), for OQ-149: DONE (5 Dec 2026, applied by the producer at the owner's request).** Item 1 (StoryPlayer row) and optional item 2 (row 149) are in the GDD. Original list, kept:
1. Technical design, line 553: "`StoryPlayer` | Dialogues and story cards from `data/story/*.json`" becomes "`StoryPlayer` | Dialogues and story cards from `data/story/*.json`, one file per beat (`beat_NNN.json`); in the grey box each shows its Story beats text as a placeholder, with Skip and tap-to-continue".
2. Optional, Rules clarifications row 149 "Story-card text in the grey box | Placeholder = the GDD beat text (level 1: the 4 intro-comic lines), one file per beat in `data/story/`, Skip or tap-to-continue; art and final words replace it later".

### OQ-150 · Level 1's intro comic: before the board, or after the player's first swap? — ANSWERED (OWNER DECISION, chat 5 Dec 2026, Option A)
Decision: Option A. Level 1's intro comic plays before the board, as IR-63 and IR-87 already say (28 Nov 2026 decision, OQ-145 B); the player makes no swap before it. The GDD's "the player makes a first swap before it plays" (line 133) is dropped. IR-87's "Blocked by OQ-150" line removed; its three level 1 placement tests stand unchanged. No rule text changed.
Found while writing IR-98 (5 Dec 2026). Two parts disagree.
GDD says: Story › "Level 1 intro comic (4 panels, skippable; the player makes a first swap before it plays)" (line 133). Against: IR-63 / IR-87 from Owner decision, chat 28 Nov 2026 › story_beat "intro" ("the opening comic, plays once before the board") and OQ-145 Option B (level 1's beat plays before Play, as the one pop-up; IR-87 test "the board shows only after the comic ends or is skipped").
Example: a new player presses Play on level 1 for the first time.
- Option A (chosen): Before the board, as IR-87 says now; the owner removes "the player makes a first swap before it plays" from line 133.
- Option B: The board shows first, the player makes one swap, then the comic plays on the board (moves as after any swap); IR-63 and IR-87 change for level 1, and level 1 has no pop-up before Play.
Blocks: nothing (was: the level 1 placement tests of IR-87).

**GDD text to update (owner only), for OQ-150: DONE (5 Dec 2026, applied by the producer at the owner's request).** Line 133 now reads "Level 1 intro comic (4 panels, skippable; plays before the board)"; row 150 added. Original list, kept:
1. Story › "Level 1 intro comic" heading (line 133): delete "the player makes a first swap before it plays", so it reads "Level 1 intro comic (4 panels, skippable)". Optional: add "plays before the board".

## New questions from colourless specials (OQ-131, 5 Dec 2026)

Context: the owner made Rockets, Firecrackers and Cranes colourless and never matchable (OQ-131). Almost every consequence follows from her words or from existing rows (listed under OQ-131 (f)). These two don't.

### OQ-151 · A `"color"` field on a pinned Rocket, Firecracker or Crane in `fixed_tiles` — ANSWERED (OWNER DECISION, chat 5 Dec 2026, Option A)
Decision: Option A (owner, chat 5 Dec 2026): a `"color"` on a pinned special in `fixed_tiles` is rejected (`line_h`, `line_v`, `firecracker`, `crane`, `orb`). Now in IR-76 (and IR-89 note). Levels 8 and 12 must drop their two `"color"` fields each (level-designer). GDD row 80 / row 88 and brief §5/§6 text: being applied by the producer at the owner's request (5 Dec 2026), as listed under OQ-131 items 10, 12, 16.
GDD says: Rules clarifications row 80 (*trial*) "`fixed_tiles` names and colours | … a coloured special takes an optional `"color"` (seeded random if absent)"; row 88 "Rejected: … `"color"` on an `orb` tile"; against row 131 / OQ-131 (owner, 5 Dec 2026): specials have no colour, "Like the Orb". Row 80 now describes a colour no special has, and nothing says what the loader and validator do with the field. Shipped files that carry it: `levels/level_008.json` (`line_h` "red" at (2,3), `line_v` "blue" at (2,4)) and `levels/level_012.json` (`line_h` "red" at (5,5), `firecracker` "blue" at (6,5)), the two combo tutorials.
Example: `{"x": 2, "y": 3, "tile": "line_h", "color": "red"}`.
- Option A: Rejected, exactly as on an `orb` tile today (row 88): the validator rejects any `"color"` on `line_h`, `line_v`, `firecracker`, `crane` or `orb`. Levels 8 and 12 must drop their two `"color"` fields (level-designer; their notes about "different colours so the pair can't form a pre-made match" can go too).
- Option B: Allowed and ignored: the loader drops it, the validator accepts it (old files keep working), and the special still has no colour.
Rules-keeper default offered then (now the owner's decision): **Option A.** "Like the Orb" plus row 88 point there, one clear rule is easier for the level-designer and the validator, and only two files change. Under A, levels 8 and 12 fail validation until the two fields are removed.
Blocks: nothing (IR-76's tests are written to A).

### OQ-152 · "At least 3 swaps that make a match" once pre-level and streak-chest specials replace pieces — ANSWERED (OWNER DECISION, chat 5 Dec 2026, Option A)
Decision: Option A (owner, chat 5 Dec 2026): the "3 matching swaps" check is made before pre-level and chest specials are placed; no re-check after. Now in IR-69 and IR-77. GDD text (Core gameplay › Rules / row 82): being applied by the producer at the owner's request (5 Dec 2026).
GDD says: Core gameplay › Rules › "Every level starts with at least 3 valid moves, no pre-made matches"; row 82 "Each replaces a random plain piece of the finished starting board (seeded), not under moss, taking its colour; the board still has no match"; IR-69 "the finished starting board, as the player first sees it … has … at least 3 different swaps that would make a match". Before OQ-131 the special took the replaced piece's colour, so it kept that piece's part in every matching swap. Now it has no colour, so replacing up to 5 plain pieces (3 pre-level items + the chest's 2) can remove matching swaps, and in a rare seed leave fewer than 3. It can never make a match (a special is never in one).
Example: a starting board with exactly 3 matching swaps, all using the piece at (4,4); the seeded pick puts the pre-level Rocket on (4,4) → 0 matching swaps, but the Rocket itself is a move (swap or tap).
- Option A: The "3 matching swaps" check is made on the board before any pre-level or chest special is placed (as LevelLoader builds it today); the specials are then placed as row 82 says, with no re-check. Each placed special is itself a move (it can be swapped or tapped), so the player always has at least as many moves as before.
- Option B: After placing, the board must still have at least 3 swaps that make a match; if not, the special's seeded pick is drawn again (next seeded pick) until it does (or a fixed number of tries).
Rules-keeper default offered then (now the owner's decision): **Option A.** No extra draws (seeded runs stay simple), and the player is never short of moves because every special is one. Choose B if "3 valid moves" must always mean 3 matching swaps.
Blocks: nothing (one IR-77 test is written to A).

## Owner answer on Bamboo Dash (chat 5 Dec 2026)

### OQ-153 · How is Bamboo Dash used in a level, and how is its line chosen? — ANSWERED (OWNER DECISION, chat 5 Dec 2026)
Decision: "Bamboo Dash input: tap a cell, then a pop-up with 4 lines (row, column, either diagonal)." Now in IR-99 (new, section I); pointer in IR-90 (its "Bamboo Dash and Feather Fan … NOT yet specified" now names IR-99 for Bamboo Dash; Feather Fan stays unspecified).
GDD says (before the decision): Meta & economy › Booster unlocks › "29 | Red Panda's Bamboo Dash | In-level | Clears one full line in any direction: a row, a column or a diagonal" (no word on how the line is chosen); Red Panda profile "Bamboo Dash: clears one full line in any direction (29)"; the Hoof Tap row and Rules clarifications rows 102 to 105 give the arm-then-tap flow for Hoof Tap only; IR-90 "Bamboo Dash and Feather Fan: the same flow is NOT yet specified". Now: row 153 "How Bamboo Dash is used (owner decision, 5 Dec 2026) | As Hoof Tap (rows 102 to 105): arm, then tap a playable cell; a small pop-up offers the 4 lines through that cell (its row, its column, either diagonal), and picking one fires it along the whole line (every playable cell of it, as a Rocket); cancelling, refusal for coins and when it can't be used are as for Hoof Tap; 150 coins, free once on level 29".
Settled by existing rules, so not asked: the pick (not the cell tap) is the use, so the free use or the 150 coins is spent then (row 153 "picking one fires it"; Booster unlocks "spent only when … the booster fired"; IR-82); what the line does to each cell (IR-36, IR-34, OQ-110 A: specials set off, fragments and drop items collected, a multi-cell obstacle at most one hit, "Bamboo Dash's diagonal follows the same rule"); "as a Rocket" read as coverage only, so a fragment on the line is collected, not left as a Rocket leaves it (GDD Interaction rules row "Hero boosters on fragments and drop items"); holes on the line skipped and cells beyond them still covered (row 153 "every playable cell of it"); set-off specials fire in IR-41's order (lowest, then left-most), whatever the line; no move used (IR-62); can win (IR-56); a hole tapped instead of a cell cancels (OQ-104 A); not usable while a move or booster resolves, in the finale, on result screens or during the continue offer (OQ-105 A); a cancelled attempt relocks it and gives the free use back (IR-88); dew as a Rocket, diagonal included (IR-53, OQ-120 A). Code check (6 Dec 2026): `BoosterService.bamboo_dash(board, direction, index)` takes "row" or "col" and a line index only; its comment says the diagonal is not built; the button and pop-up flow are still to build.
Defaults chosen by the rules-keeper (NOT owner decisions; flagged, not asked):
- (a) Only one hero booster can be armed at a time (as OQ-147 (a)): arming Bamboo Dash disarms Hoof Tap or Tail Slam, and arming either of those disarms Bamboo Dash and closes its pop-up; nothing is spent.
- (b) While the pop-up is open, any touch other than one of its 4 choices (the button again, another cell, a hole, off the board) closes the pop-up and disarms Bamboo Dash with nothing spent, and does nothing else (no swap, no special tapped, no pop-up for the new cell); to pick another cell the player arms again.
- (c) A pick refused for coins changes nothing: the pop-up stays open over the same cell and the button stays armed. Chosen to match OQ-103 A ("the button stays armed"): the player is left one step before the refused action, as with Hoof Tap; they can cancel as (b).
- (d) All 4 choices are always offered, even a diagonal holding only the tapped cell (e.g. "\" from the corner (0,8)) or a line whose other cells are all holes; picking it is a full use (free use or 150 coins).
- (e) "\" = the down-right diagonal (cells (x+k, y+k)), "/" = the down-left diagonal (cells (x−k, y+k)), with y counted down from the top row (IR conventions). One booster event names the tapped cell, the chosen line and its covered cells; field names in API_CONTRACT.
Blocks: nothing.

**GDD text: DONE (6 Dec 2026, applied by the producer at the owner's request).** Rules clarifications row 153 and the Bamboo Dash Effect cell (Meta & economy › Booster unlocks) are in the repo GDD and the live doc. Checked and left alone: Red Panda profile ("clears one full line in any direction (29)"), Interaction rules rows "Hero boosters on fragments and drop items" and "Hero boosters on everything else" (Bamboo Dash's diagonal), row 110: still true.

## Drop item exit path check (IR-100, 12 Dec 2026)

Context: the brief asks for a validator check the GDD doesn't spell out: §4 "Drop items (OB11) need a clear fall path to a bottom exit" and §6 "Drop items have an unblocked path to an exit column". IR-100 adds it. Settled, so not asked: what an exit cell is (GDD row 20 / IR-30: the bottom playable cell of the column, only listed columns if `exit_columns` is given); that `.` cells never stop a fall (OQ-45, IR-51); that diagonal slides are real moves (rows 19, 35); where items enter (row 79 / IR-75); that every obstacle of levels 1–50 can be fully cleared (Core gameplay › Goals per level "one obstacle fully gone"). The four points below are not settled. IR-100 is written to the rules-keeper's PROVISIONAL reading of each (the least restrictive sensible one), so test-engineer can write tests now; tests that depend on one name it.

### OQ-154 · Drop item path: does a breakable obstacle in the way count as blocking? — OPEN
GDD / brief say: brief §4 "a clear fall path"; §6 "an unblocked path". Nothing says whether "clear" means clear on the starting board, or clear once the player has broken what is in the way. Every obstacle in levels 1–50 can be fully cleared (GDD Core gameplay › Goals per level), so none blocks for ever.
Example: `"exit_columns": [5]`, brambles hp 3 stacked at (5,0) to (5,7), (5,8) a plain piece; or a 1×4 pillar hp 4 at (6,5)–(6,8) with `"exit_columns": [6]`.
- Option A: Not blocking. A breakable obstacle's cell counts as open, whatever its `hp`, the exit cell included; breaking it is part of the level. Both examples are valid.
- Option B: Blocking. Every obstacle on the starting board (and every cell under moss) counts as a wall; the path must exist on the starting layout, using straight falls, diagonal slides around the walls and, if OQ-155 allows them, sideways moves. The bramble example is still valid (an item at (4,7) or (6,7) slides diagonally into (5,8)); the pillar example is rejected (the exit cell itself is a wall).
- Option C: Blocking only if it isn't a goal. A goal obstacle will be cleared anyway, but a player may never break a non-goal one; non-goal obstacles count as walls as in B, goal obstacles as open as in A.
Rules-keeper recommendation: **Option A** (PROVISIONAL reading P1 in IR-100). "Break the brambles to open the exit" is a normal design, and B would reject it. Choose C if you want the validator to catch exits buried under obstacles the player has no reason to clear.
Blocks: nothing (IR-100 tests are written to A).

### OQ-155 · Drop item path: do sideways moves by swapping count, or only falling? — OPEN
GDD / brief say: brief §4 "a clear *fall* path"; GDD row 21 "Any two orthogonally adjacent pieces, including specials and drop items" can be swapped; row 30 "Drop item swaps | No match: snaps back with no move used" (so a swap that makes a match is kept and the item moves one cell). The brief's own example `"exit_columns":[2,6]` with starting items in seeded columns (IR-75) means an item can start in, say, column 4.
Example: open 9×9 board, `"exit_columns": [2, 6]`, an item starts at (4,0). Falling alone, it ends at (4,8), not an exit, and stays there until moved.
- Option A: Falling only: straight falls (through `.` cells) and diagonal slides. An item that can only reach a non-exit bottom cell by falling has no path. On an open board with `exit_columns`, most starting columns fail this, including the brief's own example.
- Option B: Falling plus sideways swaps (left or right), never up. Any playable neighbour to the left or right counts as reachable. The example is valid.
- Option C: Falling plus swaps in any direction, upward included (in practice: the playable cells only need to be connected).
Rules-keeper recommendation: **Option B** (PROVISIONAL reading P2 in IR-100). It matches the GDD's swap rows and the brief's example. Upward moves are left out because an item swapped up normally falls straight back (the piece swapped under it is the one that matched and is cleared).
Blocks: nothing (IR-100 tests are written to B).

### OQ-156 · Drop item path: must every column an item can enter reach an exit, or at least one? — OPEN
GDD / brief say: brief §6 "Drop items have an unblocked path to an exit column" (all items? one?). Row 79 / IR-75: starting items enter in seeded columns whose top playable cell holds an uncovered plain piece; later items enter "at the top of a random column (seeded)" among the columns that get a new piece in that refill. In levels 1–50 every obstacle can be cleared, so every column with a playable cell refills sooner or later.
Example: every `cells` row is `"####.####"` (column 4 has no cell), `"exit_columns": [6]`. An item that enters in columns 0–3 can never reach (6,8), so with a seed that puts all 3 items on the left the level can't be won.
- Option A: Every column that can ever receive an item (IR-75 starting columns and every column that can refill: in 1–50 every column with a playable cell), each checked from its top playable cell. The example is rejected.
- Option B: Only IR-75's starting columns (as the board is at the start). Later items are not checked. The example is rejected, but the same board with brambles on (0,0)–(3,0) passes, though a refill item can still enter on the left once they are cleared.
- Option C: At least one column reaches an exit. The example is valid.
- Option D: As A, but from every playable cell of the column, not just the top one (a refill item can come to rest anywhere down its column). Stricter than A only on odd shapes, e.g. two halves joined only along row 0.
Rules-keeper recommendation: **Option A** (PROVISIONAL reading P3 in IR-100). Under OQ-155 B it only rejects split boards with an exit-less part, where a seeded item can be stuck for ever; B and C let such a level through. D is the safest but rarely differs from A.
Blocks: nothing (IR-100 tests are written to A).

### OQ-157 · `exit_columns`: which entries are rejected? — OPEN
GDD / brief say: brief §5 `"exit_columns":[2,6]`; GDD row 20 "If a level lists `exit_columns`, only those columns collect". Nothing says what the validator does with an entry that is off the board, a column with no playable cell, a repeat, or an empty list. Today the loader turns entries into numbers and `BoardModel` treats an empty list as "every column collects"; the validator checks none of this.
Example: on a width-9 board, `[9]`, `[-1]`, `[2.5]`; `[0, 6]` where column 0 is all `.`; `[2, 2, 6]`; `[]`.
- Option A: Strict: reject any entry that isn't a whole number 0 to `width` − 1, any column with no playable cell, any repeat, and an empty list.
- Option B: Reject only entries that aren't a whole number 0 to `width` − 1. A column with no playable cell simply has no exit cell, a repeat counts once, and `[]` means no `exit_columns`; the path check (IR-100) still runs, so `[0]` alone on that board is rejected there.
- Option C: Reject nothing here; leave it all to the path check (an off-board column just has no exit cell).
Rules-keeper recommendation: **Option A** for clarity (a listed exit that can never collect is almost certainly a typo, and `[]` is easy to misread as "no exit anywhere"). IR-100 is written to **Option B** (PROVISIONAL reading P4) because it is the least restrictive choice that still catches broken files; moving to A only adds rejections (IR-100's tests for `[2, 2, 6]`, `[0, 6]` and `[]` would flip to rejected).
Blocks: nothing (IR-100 tests are written to B).

---

## Before levels 36–40 (12 Dec 2026)

Context: producer request before levels 36–40: Feather Fan button in the grey box (IR-101), drop items entering after the start (IR-75), fragments riding such items (IR-102). Checked and settled, so not asked: the Fan's free use. GDD Booster unlocks row 36, Rules clarifications row 146, IR-82, IR-90, IR-97, IR-99 and the DECISION_LOG row of 5 Dec 2026 all say ONE free use in level 36, then 100 coins; the "no free uses" in the spec header was the owner's first OQ-146 answer, revised the same day, and the header now says so. Each rule below is written to a PROVISIONAL reading so tests can be written now.

### OQ-170 · Feather Fan in a level: how is it used? — OPEN (renumbered 13 Dec 2026, was OQ-158; the number clashed with the owner's specials review)
GDD says: Booster unlocks row 36 "Reshuffles the board (the free auto-shuffle still happens when no move exists) | 1 free use in the tutorial level only, then 100 coins"; paragraph "spent only when a cell is actually tapped or the booster fired". The arm-then-tap flow (rows 102 to 105) is written for Hoof Tap and extended to Tail Slam (row 147) and Bamboo Dash (row 153). Row 36 has no flow, and the Fan has no cell to choose.
- Option A: One tap on the button is the use (no arming). Free use or 100 coins at that tap; refused for coins like the others.
- Option B: Arm then confirm: the button arms it, a second tap on the button fires it, a tap anywhere else cancels with nothing spent (the same two steps as Hoof Tap, with no cell).
- Option C: One tap opens a small confirm ("Shuffle the board for 100 coins? / free"), Yes is the use.
Rules-keeper recommendation: **Option A**, the simplest for a booster with no target. B and C guard against a mis-tap costing 100 coins; choose C if you want that cheaply. IR-101 is written to A (PROVISIONAL (a)); B or C only add a step to its tests.
Blocks: nothing (IR-101 tests written to A). The Fan button in the grey box.

### OQ-171 · Feather Fan when no arrangement gives a possible move — OPEN (renumbered 13 Dec 2026, was OQ-159)
GDD says: Rules clarifications row 22 "Free shuffle … must leave at least one valid move and no ready-made matches". Nothing says what happens when the board can't be arranged that way (for example fewer than 2 movable pieces, or only two plain pieces left among obstacles). Today `BoardShuffle.shuffle` tries 300 arrangements, then keeps the last one and still sends a shuffle event.
- Option A: The use is refused, nothing spent (coins and free use kept), the player is told the board can't be shuffled.
- Option B: The use goes through and is paid (or the free use is spent); the board is left as the last attempt (may have no move; the free auto-shuffle can't help either).
- Option C: The use goes through and is paid, the board is left unchanged.
Rules-keeper recommendation: **Option A**: no one should pay for a shuffle that can't do its job. IR-101 is written to A (PROVISIONAL (b)); the code today behaves like B.
Blocks: nothing (one IR-101 test).

### OQ-172 · Does the Feather Fan move specials? — OPEN (renumbered 13 Dec 2026, was OQ-160)
GDD says: Interaction rules "Feather Fan moves pieces only, never fragments or drop items"; Rules clarifications row 22 (free shuffle) "Moves only plain pieces and specials". The Fan row says only "Reshuffles the board". Today the Fan calls the same shuffle as the free one, so it moves uncovered specials too.
- Option A: The Fan moves what the free shuffle moves: plain pieces and uncovered specials (not pieces under an overlay).
- Option B: The Fan moves plain pieces only; a Rocket, Firecracker, Crane or Orb on the board stays where it is.
Rules-keeper recommendation: **Option A** (one shuffle, "reshuffles the board"). IR-101 is written to A (PROVISIONAL (c)).
Blocks: nothing (one IR-101 test).

### OQ-173 · Drop items entering after the start: three gaps in IR-75 — OPEN (renumbered 13 Dec 2026, was OQ-161)
GDD says: Rules clarifications row 79 (trial) "each collected item is replaced at the next refill at the top of a random column (seeded), until `total` have appeared"; Owner decision OQ-85 (b) A "Picked (seeded) among the columns that get a new piece in that refill, so it always enters in that refill", (c) A "All are replaced in the same refill, each in a different column", (d) A numbering "Left to right" for the starting items. Not answered: (a) fewer columns get a new piece in that refill than items are owed; (b) the numbering of 2 items entering in the same refill (matters for `fragment_item`); (c) a column that gets a new piece only at a spawner cell.
- (a) Option A: as many enter as there are eligible columns; the rest stay owed for the next refill that has an eligible column. Option B: the rest are lost (fewer than `total` ever enter; a level with goal OB11 = `total` becomes unwinnable, so the validator would have to reject such a level, which it can't know). Option C: the rest enter in a column already picked, stacked below it (against "each in a different column").
- (b) Option A: left to right by column (as the starting items). Option B: in the order the seeded draws picked the columns.
- (c) Option A: such a column is not eligible (the item enters only at a column's top playable cell). Option B: it is eligible and the item enters at the spawner cell.
Rules-keeper recommendation: (a) **A**, (b) **A** (one rule for starting and entering items; the test needs no knowledge of the draw order), (c) **A** (the GDD says "at the top of"). IR-75 is written to these (PROVISIONAL (a), (b), (c)).
Blocks: nothing for levels where `max_on_board` is 1 or columns are all open; IR-75 tests marked "provisional".

---

## GDD text to update (owner only) — ALL DONE in a94a7e4

Checked line by line against the GDD on 27 Nov 2026. All 12 contradictions are now fixed:
1. Interaction rules › Continue offer: DONE ("Always shown after a fail, whether or not the goals can still be reached…").
2. Meta & economy › Continue: DONE ("offered at least twice per attempt").
3. Core gameplay › Fail flow: DONE ("offered at least twice per attempt whatever the board state").
4. Competitor table (line 57): DONE ("An optional continue that's never hidden").
5. Rules clarifications intro: DONE (now covers OQ-01 to OQ-38).
6. Rules clarifications › OQ-04: DONE (lifted specials, lowest then left-most, set-off Jade Orb removed without effect); Orb + Orb clearing specials without firing is in Interaction rules and OQ-27.
7. Meta & economy › Hoof Tap: DONE ("Clears the piece in one cell … and gives that cell's top obstacle layer one hit").
8. Interaction rules › Jade Orb + Jade Orb: DONE ("hits the top obstacle layer of every cell once (goo under moss is not hit)"); Combos table also updated.
9. Rules clarifications › OQ-21: DONE (adds "or pieces locked under an overlay").
10. Rules clarifications › OQ-19: DONE ("Pieces locked under an overlay (moss, shutter) don't fall").
11. Rules clarifications › OQ-03: DONE ("and to a drop item swapped with a plain piece (no move used)"; drop item + drop item is covered by OQ-30 "Drop item swaps | No match: snaps back").
12. Special pieces › Jade Orb: DONE ("Clears every plain piece of the colour it's swapped with; specials are left alone").

Additions OQ-24 to OQ-38: all present as rows 24–38.

Optional wording tidy-ups (not contradictions; the Rules clarifications rows already settle them, so nothing is blocked):
- The four heroes › Kancil › "Hoof Tap: removes one single tile (11)". A short summary that is looser than the rewritten Meta › Hoof Tap text.
- Interaction rules › "Tapping a Jade Orb | Clears every piece of the most common colour" and Combos › "Jade Orb + special | Every piece of the most common colour" still say "every piece"; OQ-33 narrows both to plain pieces.

---

## GDD text to update (round 2, owner only): decisions OQ-39 to OQ-50 (chat 27 Nov 2026)

Lines that now disagree with, or say less than, the owner's chat answers:
1. Interaction rules › Continue offer (currently "offered at least twice per attempt (count, price and decline flow: open question OQ-39)"): replace with "Always shown after a fail, whether or not the goals can still be reached; up to 5 offers per attempt: the 1st for 300 coins, the 2nd to 5th for 500 each. Declining ends the attempt (retry screen). Shown even without enough coins, with 'you have less than 300 coins'; only Decline works."
2. Core gameplay › Fail flow ("offered at least twice per attempt whatever the board state, then the retry screen"): "up to 5 times per attempt (300 coins, then 500), whatever the board state; declining goes to the retry screen".
3. Meta & economy › Continue ("Optional '+5 moves' for 300 coins, offered at least twice per attempt (exact count and later prices: OQ-39)"): "Optional '+5 moves': 300 coins for the 1st offer, 500 for the 2nd to 5th; at most 5 per attempt".
4. Rules clarifications › OQ-23 ("at least twice per attempt (details: OQ-39)"): point to the new OQ-39 row.
5. Core gameplay › Win ("Leftover moves become Bamboo Rockets…") and/or Audio › Win finale: add "each finale Rocket is randomly a row or column Rocket (seeded)".
6. Obstacle set › OB05 ("Collect the colours it shows to light it"): add "a special lowers its hp by 1 but doesn't change the colours it needs" (rest waits for OQ-55).
7. Rules clarifications › OQ-19 and OQ-29 rows: add "a locked piece counts as a blocker (the cell below fills by a diagonal slide); a match through a covered piece clears it and hits the overlay, not the underlay; pieces fall straight through non-playable cells".
8. Rules clarifications › OQ-22 (shuffle): add "never pieces locked under an overlay".
9. Rules clarifications › OQ-33 and Special pieces › Jade Orb: "uncovered plain pieces" (covered pieces neither count nor are cleared or converted).
10. Rules clarifications › OQ-34 (c): add "ties between colours: seeded random".
11. Rules clarifications › OQ-31: "every playable cell the special covers gets dew (obstacle cells included)"; "a Crane landing on an uncovered target cell clears the piece there and gives it dew".
12. Rules clarifications › OQ-04 / OQ-26 / OQ-27: "before each waiting special fires, pieces fall and refill; cascade matches wait until all waiting specials have fired (the Firecracker's two blasts keep their cascades in between). All set-off specials share one waiting list: lowest, then left-most, fires next".
13. Combos › Jade Orb + special: "converted pieces leave the board at once and their cells refill; each fires from the cell it was converted in".
14. Rules clarifications: add rows 39 to 50 (marking 46, 47, 48 and 50 as trial decisions to revisit after playtest).

---

## GDD text to update (round 3, owner only): decisions OQ-51 to OQ-58 (chat 27 Nov 2026)

Round 2 item 1 now reads, with OQ-39 confirmed and OQ-52: "…the 1st for 300 coins, the 2nd to 5th for 500 each. Declining ends the attempt (retry screen). Shown even without enough coins, with 'you have less than N coins' (N = that offer's price); only Decline works."
1. Interaction rules › Continue offer: add "Only when moves run out; never after quitting."
2. Interaction rules › Quitting mid-level ("Counts as a fail: costs a life (except on finales) and counts as that level's first try"): add "Goes straight to the fail result; no continue offer."
3. Core gameplay › Win / Feel › Win finale (round 2 item 5): "each finale Rocket is a row or column Rocket, 50/50, picked independently (seeded), and replaces a random uncovered plain piece (seeded); if none is left it still pays 5 coins and appears on a random playable cell".
4. Rules clarifications › OQ-26 / OQ-04: "When a swap makes a match, the swapped special, and any coloured special in a match, is lifted off the board as the match resolves; its cell refills in the fall and it fires from the cell it was in right after the swap (or where it was matched)."
5. Obstacle set › OB05 (round 2 item 6): "A match next to it fills it by one per piece of a colour it still needs; a special lowers its hp by 1 without changing the colours; a Crane landing counts as one piece of a needed colour and doesn't lower hp. Lit when it needs no more colours or its hp reaches 0, whichever comes first."
6. Rules clarifications › OQ-31 (round 2 item 11): "Goo blocks dew: on a goo cell the goo takes its hit first; the cell gets dew only if that hit removed the goo."
7. Rules clarifications › OQ-29 / OQ-02: "A special made in a covered cell appears there under the overlay, locked: it can't be swapped, doesn't fall and can't be tapped; another special can set it off and a coloured one can still be matched."
8. Rules clarifications: add rows 51 to 58.

---

## GDD text to update (round 4, owner only): decisions OQ-59 to OQ-61 (chat 27 Nov 2026)

1. Obstacle set › OB05 (replaces round 3 item 5): "If any piece of a match touches it (up, down, left or right), every piece of that match of a colour it still needs, coloured specials included, fills it by one. Matches never lower its hp; a special lowers its hp by 1 without changing the colours; a Crane landing counts as one piece of a needed colour and doesn't lower hp. Lit when it needs no more colours or its hp reaches 0, whichever comes first; a lit shrine is removed and its cells fill by normal falling."
2. Board layers & obstacles › Cell layer model › "2 · Content … Cleared by Matching / adjacent matches / specials": add "(lantern shrine: adjacent matches fill its colours but never lower its hp)".
3. Core gameplay › Win / Feel › Win finale (replaces round 3 item 3): "…if none is left it still pays 5 coins and fires from a random playable cell without replacing what is there (that cell is hit like any cell a special covers). Finale Rockets go one at a time: the board settles fully (fall, refill, cascades, set-off specials) before the next one." Note: "0.15 s apart" in Feel › Win finale then means 0.15 s after the board settles, not a fixed beat; owner to word it.
4. Rules clarifications › OQ-18 ("Rockets, Firecrackers and Cranes keep the colour they were made from and match like normal pieces"): add "and fill a lantern shrine like a piece of that colour".
5. Rules clarifications: add rows 59 to 61.

---

## GDD and brief text to update (round 5, owner only): decisions OQ-62 to OQ-70 (chat 28 Nov 2026)

GDD (`docs/gdd/zodiac-forest-gdd-final.md`):
1. Core gameplay › Rules › "Win: all goals done before moves run out": add "Everything the last move does (matches, cascades, specials) counts for it, so finishing the goals on the last move is a win with 0 finale Rockets. The win is declared the moment the last goal is done; the rest of that move is dropped and the finale starts on the board as it is (trial). The fail is checked only once the move has fully settled." (SUPERSEDED by round 6 item 1: the owner changed OQ-64 on 28 Nov 2026.)
2. Core gameplay › Goals per level ("1 on intro levels, 1–3 on regular levels, 3–4 on hard levels, 4 on finales"): replace "1–3 on regular levels" with "1–2 on easy levels, 2–3 on medium levels", to match Level progression › Level tiers.
3. Core gameplay › Goals per level ("'collect N red' style goals are only used in tutorials"): "No colour goals in levels 1–50; every goal is an obstacle goal."
4. Core gameplay › Goals per level and/or Level progression: add "One unit of a goal is one obstacle fully gone (a bramble with no layers left, a moss or goo cell cleared, a pillar ground down, a creature freed, an idol cleared, a shrine lit, a drop item collected, a cell given dew); the count equals the number placed (trial)."
5. Technical design › Level format ("A fragment level also lists the fragment in goals, inside the tier's goal count"): add "as an obstacle goal with a flag, e.g. `{"obstacle": "OB07", "count": 1, "fragment": true}`; the fragment's cocoon or drop item also counts toward a plain OB07 / OB11 goal on the same level". (Where the file says which cocoon holds it: OQ-71.)
6. Meta & economy › Booster unlocks: add "Using a booster uses no move."
7. Meta & economy › Lives ("lose one on fail, except on chapter finales"): add "A life is lost only when the attempt ends in a fail (declined offer, moves out a 6th time, or a quit): at most one per attempt; an attempt won after continues costs no life."
8. Rules clarifications: add rows 62 to 65 and 67 to 70 (marking 62 and 64 as trial decisions to revisit after playtest).

Brief and plan (`research/match-villains/`):
9. `level_agent_brief.md` §4 Goals ("Goal count must equal what is placed on the board (or what generators can produce)"): add "One unit = one obstacle fully gone (not one hit)."
10. `level_agent_brief.md` §6 ("Each goal count is achievable: placed hp/items ≥ the goal"): replace with "Each obstacle goal's count equals the number of those obstacles placed (spawned items meet the goal; OB04 count ≤ 90% of playable cells)".
11. `level_agent_brief.md` §5 example: goals `{"obstacle": "OB06", "count": 4}` with 2 pillars, and `{"obstacle": "OB03", "count": 30}` with 1 moss, no longer pass; e.g. `"count": 2` and `"count": 1` (or place more).
12. `level_agent_brief.md` §5 schema: add the goal flag `"fragment": true` (OQ-65) and, once OQ-71 is answered, how the fragment's cocoon or drop item is marked.
13. `level_agent_brief.md` §4 Hazards ("The OB09 beam must be visible") and §5: note that OB09 (Nian's Eye) is not used in levels 1–50.
14. `levels_1_100_plan.csv`: remove OB09 from levels 46–50 (owner decision, chat 28 Nov 2026: Nian's Eye comes after level 50; the GDD already puts it at level 61). Checked: OB09 is in rows 46, 47, 48 and 50 (not 49). Level 46 is OB09's intro level ("OB09 x1", new obstacle OB09), so removing it leaves level 46 with no goal and no new obstacle: the owner needs to give it a new plan (tier, goal, new obstacle or none). Levels 47, 48 and 50 then have one goal fewer (finale 50 drops to 3, below the tier's 4, IR-59; medium 48 keeps 2, OK; easy 47 keeps 1, OK).

---

## GDD and brief text to update (round 6, owner only): decisions OQ-66, OQ-71, OQ-72 and the changed OQ-64 (chat 28 Nov 2026)

GDD (`docs/gdd/zodiac-forest-gdd-final.md`):
1. Core gameplay › Rules › "Win: all goals done before moves run out" (replaces round 5 item 1): add "Everything a move does (matches, cascades, specials) counts for it, so finishing the goals on the last move is a win with 0 finale Rockets. When the last goal is done, the rest of that move still happens in full (the rest of the match or special, falls, refills, waiting specials, second blasts, cascades, any free shuffle); the win is declared once the move has fully settled, and the finale starts on that settled board. The fail is also checked only once the move has fully settled."
2. Feel, juice & sound › Win finale: add "starts once the winning move has fully settled".
3. Board layers & obstacles › Obstacle set › OB04 ("Matches made on dew spread it; cover the target cells"): add "Every playable cell is a target; progress counts the playable cells that have dew, seed cells included from the start (trial)."
4. Technical design › Level format (round 5 item 5): replace "(Where the file says which cocoon holds it: OQ-71.)" with "The fragment's cocoon is the OB07 entry in `objects` with `"fragment": true`; a fragment drop item is set by `"fragment_item": n` in `spawn.drop_items` (the n-th item spawned carries it)."
5. Rules clarifications: add rows 66 (trial), 71 and 72; row 64 shows the changed answer (no longer trial).

Brief (`research/match-villains/level_agent_brief.md`):
6. §5 schema (round 5 item 12, now complete): add `"fragment": true` on the fragment's OB07 entry in `objects`, and `"fragment_item": n` in `spawn.drop_items`, e.g. `{"type":"OB11","total":3,"max_on_board":1,"exit_columns":[2,6],"fragment_item":2}`; plus the goal flag `"fragment": true` (OQ-65).
7. §6 checklist: add "On a fragment level, exactly one OB07 entry has `"fragment": true`, or `spawn.drop_items` has a `fragment_item` between 1 and `total`; a plain OB07 / OB11 goal's count includes the fragment's cocoon or item."
8. §4 Goals / §6: add "OB04 goal: every playable cell is a target; seed cells count from the start" (bottom limit: round 7 item 3).

---

## GDD and brief text to update (round 7, owner only): decisions OQ-73, OQ-74 (chat 28 Nov 2026)

GDD (`docs/gdd/zodiac-forest-gdd-final.md`):
1. Board layers & obstacles › Obstacle set › OB04 (round 6 item 3): add "Progress stops at the count; extra dew is not counted. The count must be more than the number of seed cells."
2. Rules clarifications: add rows 73 and 74.

Brief (`research/match-villains/level_agent_brief.md`):
3. §4 Goals ("OB04 spread goals must not exceed 90% of playable cells"): add "and must be more than the number of seed cells (`s`), so at least one new dew cell is needed".
4. §6 checklist ("OB04 count ≤ 90% of playable cells", round 5 item 10): make it "number of seed cells < OB04 count ≤ 90% of playable cells".

---

## GDD/brief text to update (owner only), round 8: decisions OQ-75 to OQ-88 (chat 28 Nov 2026)

Items 1–17 cover OQ-75 to OQ-82; items 4, 5, 7 and 15 were updated and items 18–25 added for OQ-83 to OQ-88.

GDD (`docs/gdd/zodiac-forest-gdd-final.md`):
1. Board layers & obstacles › Obstacle set › Debut column (OQ-75 B): Creep moss (OB03) "17" → "7"; Mummified creature (OB07) "7" → "17" (and move the rows so the table stays in debut order). The level 10 story beat moves to 17: item 18.
2. Board layers & obstacles › Cell layer model (OQ-78 B, trial): "3 · Overlay | Cover clusters, shutters" → "Cover clusters"; "2 · Content" add "(paper-screen lantern: adjacent matches and specials take off its screen; then an adjacent match of its colour lights it)".
3. Rules clarifications › rows 19, 21 and 29 say "(moss, shutter)": the paper-screen lantern is no longer an overlay, so "(moss)".
4. Obstacle set › OB08 ("Open the screen, then match its colour to light it"): add "A one-cell content obstacle (no piece) with a colour and a screen of `hp` hits. Each adjacent match, of any colour, or each special takes one hit off the screen; once it is open, an adjacent match of its colour lights it (trial). A match of its colour that takes the screen's last hit also lights it. A special, combo, booster or Orb + Orb covering an open lantern lights it. A Paper Crane landing is one screen hit on a closed lantern and lights an open one. A lit lantern is removed and its cell fills by normal falling. `hp` 1–3." (OQ-84.)
5. Obstacle set › OB11 ("Bring it to the bottom row to collect it"): add "The first `max_on_board` items start in the top playable cells of different columns (seeded), only in columns whose top playable cell holds an uncovered plain piece, numbered left to right; every item collected in a move is replaced in the next refill, each in a different column (seeded) among the columns that get a new piece in that refill, until `total` have appeared (trial)." (OQ-79, OQ-85.)
6. Core gameplay › Rules (or Technical design): add "Each attempt gets a new random seed, so a retry shows a new starting board and new refills; every 'seeded' draw uses the attempt's seed. Tests and the bot pass a seed in to repeat a run exactly." (OQ-76 A.)
7. Meta & economy › Booster unlocks › Pre-level boosters, and Currencies › Win streak: add "Each special replaces a random plain piece of the starting board (seeded), not under moss, and takes its colour; a Rocket points along its row or its column, whichever holds more targets, 50/50 (seeded) on a tie. Targets in a line: each goal obstacle with a cell in it counts once; for a dew goal, its playable cells without dew; each drop item, 1." (OQ-82, OQ-86.)
8. Rules clarifications: add rows 75 to 82 (marking 78, 79 and 80 as trial decisions to revisit after playtest).

Brief (`research/match-villains/level_agent_brief.md`):
9. §5 `objects`: OB05 entries get `"needs": {"red": 2, "blue": 1}` (a count per colour, colours among the level's colours) (OQ-77 A).
10. §5 `objects`: OB08 entries are `{"type": "OB08", "x": 4, "y": 3, "hp": 2, "color": "red"}`; the cell holds no piece (OQ-78 B, trial).
11. §5 `fixed_tiles`: tile names `red`, `yellow`, `blue`, `green`, `line_h`, `line_v`, `firecracker`, `crane`, `orb`; optional `"color"` on a Rocket, Firecracker or Crane (seeded random if absent); only on cells that would hold a piece, under moss allowed (OQ-80 A, trial).
12. §4 Colours and §5: a 3-colour level names its colours, e.g. `"color_set": ["red", "yellow", "blue"]` (OQ-81 A (a)).
13. §5 `underlay` and §6: "No underlay (`1`–`3`, `s`) on a `.` cell" (OQ-81 A (b)).
14. §5: "No spawner cells in levels 1–50" (OQ-81 A (c)).
15. §5 / §6: "`hp` 1–3 for OB03, OB05, OB07 and OB08; 1–4 for OB06" (OQ-81 A (d), OQ-87 B, OQ-84 (e) A); the §5 example's two OB06 entries with `"hp": 4` stand.
16. §5 `spawn.drop_items`: add the spawn behaviour of item 5 (OQ-79 B, trial).
17. §6 checklist: add "OB05 `needs`, OB08 `color` and fixed-tile colours are among the level's colours; obstacles debut as in the GDD table (moss 7, creature 17)".

Added for OQ-83 to OQ-88:

GDD (`docs/gdd/zodiac-forest-gdd-final.md`):
18. Story › Story beats › "10 | First freed creature tells of a dark beast at the river | Short dialogue": move the row to level 17 (the creature intro), with the owner's wording (OQ-83 A).
19. Interaction rules › "Where the Paper Crane flies" and Rules clarifications › OQ-17 / OQ-34 (hits left per goal type): add "paper-screen lantern: a landing is one screen hit on a closed lantern and lights an open one, so hits left = remaining screen hp + 1 for each unlit lantern" (OQ-84 (d) B; the hits-left count follows from it, as in IR-49).
20. Rules clarifications: add rows 83 to 88.

Brief (`research/match-villains/level_agent_brief.md`):
21. §5 `objects` (item 10): OB08 `hp` 1–3; `"color"` required, one of the level's colours (OQ-84 (e) A).
22. §5 `objects` (item 9) and §6: "OB05 `needs` is required, names at least one colour, and every count is at least 1" (OQ-88 A (c)).
23. §4 Colours / §5 (item 12): "Only a 3-colour level has `color_set`; a 4-colour level must not" (OQ-88 A (a)).
24. §5 `fixed_tiles` (item 11): "an `orb` tile has no `"color"`" (OQ-88 A (b)).
25. §5 `spawn.drop_items` (item 16): use item 5's wording (OQ-85 A).

---

## GDD text to update (round 9, owner only): decisions OQ-89 to OQ-96 and two confirmed readings (chat 28 Nov 2026)

GDD (`docs/gdd/zodiac-forest-gdd-final.md`):
1. Meta & economy › Currencies › Lives ("… refill 1 per 20 min, or buy all 5 back for 150 coins; 10 min of unlimited lives after each chapter finale"): add "A new player starts with 5 lives. The refill runs on real time, also while the game is closed: the 20 minutes start when lives drop below 5, each life back starts the next 20, another loss doesn't restart them, and they stop at 5 lives or when all 5 are bought. If the device clock is set back, no life comes back until it passes the saved time again, and no life is taken away (OQ-89 A)." Change "after each chapter finale" to "after winning a chapter finale, counted in real time from the win; during them a fail costs no life (OQ-91 A)".
2. Meta & economy › Lives (same row or a new line): "No level can be started or retried at 0 lives unless unlimited lives are running, except the chapter finales (25, 50), which can be played at 0 lives. At 0 lives the retry screen offers only waiting or buying all 5 (OQ-90 B)."
3. Interaction rules › "Quitting mid-level | Counts as a fail: …": add "Closing the app, a crash or the phone killing it mid-level counts as a quit (life lost where a fail costs one, first try used and logged, win streak reset); the next launch opens the map, not the level (OQ-92 A)."
4. Meta & economy › Booster unlocks (intro or table note): "A booster unlocks when its level is first started, so it can be used on that level. With no free uses left, each use costs its price at the moment of use; uses are never bought ahead. Pre-level boosters: one of the two per attempt, spent per attempt (a retry needs another, free or 150 coins) (OQ-93 A)."
5. Meta & economy › Currencies › Win streak ("6 wins in a row: a chest drops …"): add "The streak goes back to 0 when the chest drops (the next chest needs 6 more wins). The chest board's attempt uses the chest up, won or failed. A 6th win on level 50 gives no chest (OQ-94 A)." Optionally also say what ends a streak: "a fail (declined offer, moves out a 6th time, or a quit) sets it to 0; a win after continues counts".
6. Level progression › "Your 20/50-level upgrade milestones can sit on top of this" (and/or Open questions › upgrade flow row): add "MVP: winning 20 and 50 shows the milestone but gives nothing saved yet; rewards come with the upgrade flow (OQ-95 A)."
7. Story › Story beats, levels 1–50 (intro or a note under the table): "Each beat plays once, the first time its level is reached; retries skip it; the save remembers which were seen (OQ-96 A)."
8. Soul fragments › Rules ("Won levels cannot be replayed in the MVP") or Level progression: add "Levels are played in order, with no skipping" (confirmed reading, IR-79).
9. Meta & economy › Currencies › Coins: add "No purchase (continue, life refill, booster) can be made with fewer coins than its price; coins never go below 0" (confirmed reading, IR-80).
10. Technical design › Save file example: optional note that the save also keeps the life refill time, the unlimited-lives end time, which boosters are unlocked, the win streak and a waiting chest, seen story beats and an "attempt in progress" mark (field names are the engineer's choice).
11. Rules clarifications: add rows 89 to 96.

Added for five owner decisions without an OQ number (chat 28 Nov 2026):

12. Meta & economy › Currencies › Lives (with item 1): add "The refill countdown doesn't run during unlimited lives: a countdown running when they begin is dropped, and when they end, if lives are below 5, a fresh 20 minutes start then (also while the game is closed)."
13. Meta & economy › Currencies › Lives: add "Buying all 5 at 5 lives is refused (no coins charged) with the message 'You already have 5 lives'."
14. Technical design › Save file (with item 10): add "A save that can't be read, with no temporary copy, starts the player as a new player."
15. Meta & economy › Currencies › Win streak (with item 5) or Booster unlocks › 16 Pre-level boosters: add "A pre-level booster can be used on the chest board; the chest's Rocket and Crane are placed after the booster's specials."
16. Optional, Technical design › Level format or SaveService row: "In the MVP the save counts a fragment by the level number (26, 30, 33, 35, 38, 40, 45, 50); revisit when another guardian gets fragments."
17. Rules clarifications: add rows for items 12 to 16 if the owner keeps them there.

Brief (`research/match-villains/level_agent_brief.md`): nothing to change (these decisions are meta, not level files).

---

## GDD text to update (round 10): DONE by the owner (GDD Rules clarifications rows 02, 07, 25, 100, 101 and the Core gameplay Win line)

Open note (not a GDD edit): brief and `levels_1_100_plan.csv`: nothing to change. Level tutorials (`tutorial` hint cells, IR-89) that teach a Rocket or Orb: the hint should show the swapped cell the special will appear on; a level whose design relied on left-most placement needs a look.

---

Owner decision with no IR (chat 28 Nov 2026): **Nian's Eye (OB09) is not in levels 1–50.** This matches GDD › Board layers & obstacles ("Nian's Eye moves to level 61"; "Hazards | None in the MVP") and CLAUDE.md's out-of-scope list. Note for level-designer: never place OB09 in levels 1–50, even though `levels_1_100_plan.csv` still lists it at levels 46–50 until the owner makes round 5 edit 14.

---

## Owner's specials review (13 Dec 2026): OQ-158 to OQ-167, all ANSWERED

Context: the owner playtested levels 35–40 and found specials weaker than expected (Firecracker blasts not seeming to hit, the Crane doing more). Goal, in the owner's words: make the specials and their explosions fun, so players learn to make combos, and later get rewarded for them. Claude (claude.ai chat) walked the owner through every specials rule; the owner decided each one. Written into GDD › Rules clarifications rows 158–167.

- **OQ-158 · Single Firecracker:** one 3×3 blast, once (was twice). → GDD row 158.
- **OQ-159 · Firecracker + Firecracker:** one 5×5 blast, once (was twice). Firecrackers set off near each other without being swapped together stay separate specials, each with its own hits. → row 159.
- **OQ-160 · Crane + Crane:** a combo (was none): 3 Cranes fly, each its own special, each a different target (1st, 2nd, 3rd by row 17; shared when targets run out), one after another. → row 160.
  - **ANSWERED by the owner, 13 Dec 2026 (the two sub-questions):** (a) ALL 3 Cranes launch from the same spot: the dragged Crane's cell after the swap (the swap's target cell); targets are measured from that cell. (b) Every take-off hits: each Crane's take-off is a special covering that cell, so that one cell takes up to 3 take-off hits (each Crane its own special, IR-48). Now in IR-27 and IR-48. Not decided by the owner and opened as questions with a provisional default: what happens to the other swapped cell (OQ-174), set-off specials during the flights (OQ-175), how "the next target" is read (OQ-176), shrines under Crane + Firecracker / Rocket (OQ-177, from row 161) and the Crane bump with the 3-Crane flight (OQ-178).
- **OQ-161 · Specials on a lantern shrine:** each special hit lowers hp by 1 and also fills 1 needed colour (the colour it needs most, ties as for a Crane landing). → row 161.
- **OQ-162 · Dew from a special (trial):** if a special, combo or booster clears a piece on a cell that had dew before it started, every playable cell it covers gets dew (was one step). The owner first picked "C" (Firecracker and Crane only), then chose B (all specials) once it was clear her example, a Rocket leaving a whole row of dew, is B. → row 162.
- **OQ-163 · Combos and the one-hit rule (IR-45), option B:** a two-special combo still counts as one special (overlap: one hit per cell; a multi-cell obstacle: one hit), but each special made by Jade Orb + Rocket / Firecracker is its own special (12 Rockets = 12 hits), like Crane + Jade Orb. → row 163.
- **OQ-164 · Special on an open paper-screen lantern:** lights it. Already the rule (IR-74, GDD row 84); confirmed.
- **OQ-165 · Kept:** IR-09 (top layer only, every covered cell), IR-10 / IR-11 (a multi-cell obstacle takes one hit per special), IR-44 (pieces cleared by a special don't hit neighbours).
- **OQ-166 · Crane bump (IR-96):** on hold; revisit with the animation work.
- **OQ-167 · Combo rewards:** no coin bonus; a future PvP side competition, outside the MVP.

**Rules rewritten 13 Dec 2026 (rules keeper):** IR-12 (RETIRED), IR-17 (one blast), IR-24 (one 5×5 blast), IR-27 (Crane + Crane combo), IR-45 (Orb + Rocket / Firecracker converted specials are separate), IR-53 (dew from specials, whole covered area), IR-55 (shrine colour from a special), IR-91 (Crane + Firecracker: one blast at the landing); every other rule and test case that mentioned a Firecracker's "second blast" or "double blast" fixed (IR-10, IR-16, IR-21, IR-25, IR-32, IR-36, IR-39, IR-41, IR-48, IR-56, IR-57, IR-74, IR-92, IR-93, IR-96 references only, IR-97, IR-99). Next: test-engineer rewrites the tests, then godot-engineer changes the code. Level balance: re-run the bot on levels with Firecrackers, shrines and dew after the code changes.

### OQ-174 · Crane + Crane: what happens to the other swapped cell? — ANSWERED (owner, 17 Dec 2026: option A; now in GDD row 160; IR-27)
GDD says: Rules clarifications › row 160 "3 Paper Cranes fly instead of 2 … They fly one after another"; owner answer 13 Dec 2026 › OQ-160 (a), (b): all 3 Cranes launch from the dragged Crane's cell after the swap, and each take-off hits that cell. Row 122 (Crane + Firecracker): the cell the Firecracker sat in after the swap is "Not hit: the Crane picks the Firecracker up and that cell just refills". Not covered: the cell where the non-dragged Crane sits after the swap (the swap's start cell). The owner did not decide it.
Example: Cranes at (4,4) and (4,5), swap (4,5)→(4,4): the launch cell is (4,4); what happens to (4,5), where the other Crane now sits, if goo hp 1 lies under it?
- Option A (rules-keeper default, written into IR-27 as PROVISIONAL): the Crane in (4,5) is simply removed (it becomes one of the 3 flying Cranes at (4,4)); the cell is emptied with no hit, no take-off and no dew, and refills in the first fall, exactly like the Firecracker's pick-up cell in IR-91.
- Option B: the cell also takes one take-off hit (as if that Crane had taken off from there before joining the others), so the swap's two cells both get hit, and (4,4) gets its 3.
Blocks: IR-27 test 6 (written to A); IR-45 and IR-53 are not affected.

### OQ-175 · Crane + Crane: when does a special set off by one of the 3 flights fire? — ANSWERED (owner, 17 Dec 2026: option A; now in GDD row 160; IR-27)
GDD says: Rules clarifications › row 04 (set-off specials share one waiting list, the lowest then left-most fires next, after the first special has completely finished); row 130 (*trial*), for Crane + Jade Orb: "a special set off by one of the new Cranes waits until the last new Crane has landed, then fires". Row 160 says only "They fly one after another". Not covered: Crane + Crane.
Example: a row Rocket falls into the launch cell between flights and is covered by Crane 2's take-off.
- Option A (default, PROVISIONAL in IR-27): as row 130: it waits until the 3rd Crane has landed, then fires from the shared waiting list.
- Option B: as row 04 for a normal special: it fires as soon as the flight that set it off has finished (before the next Crane picks its target), so it can change what the later Cranes target.
Blocks: IR-27 test 9.

### OQ-176 · Crane + Crane: how is "a different target" read? — ANSWERED (owner, 17 Dec 2026: option A, after considering C; now in GDD row 160; IR-27)
GDD says: row 160 "Each picks a different target: the 1st takes the top target by row 17, the 2nd the next, the 3rd the next; when fewer targets are left than Cranes, they share"; row 17 (one cell of the goal with the fewest hits left, ties closest, top-most, left-most). Not covered: what "the next target" is (the next cell, or the next goal), whether it is fixed at the swap or at each Crane's turn, and what "fewer targets than Cranes" counts.
Example: only goal: bramble count 2, cells (6,2) with 3 layers and (0,0) with 1 layer; 3 Cranes.
- Option A (default, PROVISIONAL in IR-27): each Crane picks at its own turn by IR-49 on the board as it then stands, first leaving out every cell an earlier Crane of this combo targeted; if no candidate is left in that stage (goal cells, else any obstacle, else any piece), it picks by IR-49 over all of them (they share). Example result: Crane 1 (6,2), Crane 2 (0,0), Crane 3 (6,2) again.
- Option B: the 3 targets are chosen at the swap from the IR-49 ranking on the board as it is then (distances from the launch cell), 1st, 2nd, 3rd distinct cells, shared when fewer than 3 exist; a Crane keeps its target even if it has become obsolete.
- Option C: "the next" means the next goal, not the next cell: Cranes 1, 2, 3 go to the best, second-best and third-best goal by hits left (then cell by IR-49 inside it); with one goal they all share its cells.
Blocks: IR-27 tests 1 to 4, 7, 8; IR-53 test 27.

### OQ-177 · Crane + Firecracker and Crane + Rocket landing on a lantern shrine: one colour fill or two? — ANSWERED (owner, 17 Dec 2026: option A, two fills, hp -1 once; now in GDD row 161; IR-55, IR-91, IR-93)
GDD says: Rules clarifications › row 161 "Each special hit lowers its hp by 1 (at most once per special, as before) and also fills 1 needed colour … the one it needs most, ties as for a Crane landing"; row 55 and OB05 "a Crane landing counts as one needed piece and doesn't lower hp"; row 123 (and row 125 for the Rocket) "The Crane does its normal landing first (… fills a shrine …), then the … goes off there"; row 163 a swapped combo is one special. Not covered: the combo's landing already fills 1 colour; the carried special then also covers the shrine and is a special hit (hp −1, fill 1). Does the combo fill 1 colour or 2? (The Crane landing on its own is unchanged: one piece, no hp loss; hp −1 once for the combo is not in doubt.)
Example: shrine 2×2, hp 3, needs 3 R; Crane + Firecracker lands on it and the blast covers it.
- Option A (default, PROVISIONAL): two fills: the landing's piece and the blast's (or line's) colour, so it needs 1 R afterwards, hp 2.
- Option B: one fill for the combo (the landing's); the blast or line only lowers hp, so it needs 2 R, hp 2.
Blocks: IR-91 test 12, IR-93 shrine test (hp part is unblocked).

### OQ-178 · Crane bump with the 3-Crane flight of Crane + Crane — ON HOLD until 22 Dec 2026; now answered by default only: IR-159, confirmation in OQ-246 (IR-96 is RETIRED)
Owner intent, 17 Dec 2026 (GDD row 166): a bump should keep its multiplying effect on the 3-Crane flight of Crane + Crane. How the two fit together is decided with the animation work. Options A and B below are not chosen.
GDD says: row 166 "Crane bump: On hold: rows 137–144 stay as they are; revisit with the animation work"; rows 137–144 (a swap that leaves a Crane touching another Crane bumps it, the bump carries on, bumped Cranes fly after the swapped Crane from the shared waiting list); row 160 (Crane + Crane is a combo of 3 flights from the dragged Crane's cell). Not covered: how they fit together. IR-96 still says "the two swapped Cranes keep IR-27's order; the bump only adds third Cranes" in spirit, but IR-27 now has 3 Cranes from one launch cell and the other swapped cell is emptied.
Example: Cranes P (4,4) and Q (4,5) swapped, third Crane E at (4,3).
- Option A (default, nothing changed in IR-96): contact is read from the dragged Crane's cell L = (4,4) after the swap (it touches E); E is bumped and flies after the 3 combo Cranes, from the shared waiting list; the bump is read on the board as the swap leaves it, before the other swapped cell is emptied.
- Option B: a Crane + Crane swap does not bump (only swaps with a plain piece, Rocket, Firecracker or Jade Orb do).
See also OQ-244 (22 Dec 2026): owner says it depends on how far the player pulls ("it may not" bump); proposal only.
Blocks: IR-96 test "Crane + Crane next to a third Crane", marked ON HOLD (nothing else).


---

## Crane carrying a special: landing cell (14 Dec 2026): OQ-179, ANSWERED; follow-ups OQ-180 to OQ-182 ANSWERED

Owner playtest: when a Crane carries a Rocket or Firecracker it often lands on the left instead of where the blast would hit the most targets. Cause: IR-49 picks the goal with the fewest hits left, then the nearest cell, ties top-most then left-most, and never counts what the blast would hit.

- **OQ-179 · Where should a Crane carrying a Rocket or Firecracker land?** → **Owner chose option B (14 Dec 2026).** Goal choice unchanged (fragment first, otherwise fewest hits left). Among that goal's cells, land where the carried special hits the most unfinished-goal targets (Rocket: its row or column; Firecracker: its 3×3); ties by the IR-49 rules (nearest, top-most, left-most). A plain Crane is unchanged. In GDD row 168. Not chosen: A (keep as is), C (free choice anywhere on the board).
  - **Provisional detail, OPEN for the owner:** what counts as a target: obstacle layers, uncovered dew cells, shrine pieces and lanterns (things the carried special can hit). Fragments and drop items are collected only by a Crane landing, so those goals still land on the item.
- **Rules rewritten 14 Dec 2026 (rules-keeper):** IR-49 (landing choice for a carried special), IR-91, IR-93, IR-20 (dotted path shows the new cell); IR-48, IR-27 and IR-96 only had references fixed. Next: tests, then code, then re-run the bot on every level with Crane combos; they get stronger. The "provisional detail" above is now spelled out in IR-49 and its follow-ups OQ-180 to OQ-182 below were answered by the owner the same day (option A in each part; the rules were already written that way).

### OQ-180 · What exactly counts as a "target" for blast value, and how many (ANSWERED by the owner, 14 Dec 2026: option A, each obstacle counts once, whatever its layers, hp or cells covered)

GDD row 168: "the Crane lands where the carried special hits the **most unfinished-goal targets** … a 'target' is a cell of an unfinished goal that the carried special can finish or hit: obstacle layers, uncovered dew cells, shrine pieces and lanterns". GDD › Interaction rules › "What a special hits": "Each cell it covers takes one hit, on the top layer only"; "Obstacles bigger than one cell | Take at most one hit per special, however many of their cells it covers". "Cell" in row 168 and "one hit per obstacle" do not say the same thing for a pillar, a shrine or a goal obstacle with several layers.
- Option A (rules-keeper default, used in IR-49): count obstacles, not cells or layers. Each obstacle counts once (a 3-layer bramble, a 2×2 pillar and a 2×2 shrine are one target each, as one special gives them one hit); a goal obstacle under a non-goal overlay is not a target (the hit goes to the overlay); targets of every unfinished goal count, not only the chosen goal.
- Option B: count cells. Every covered cell of an unfinished goal's obstacle counts, so a pillar or shrine across a row counts 2 or more; layers still count once.
- Option C: count hits it could deliver: a 3-layer bramble counts 3, a shrine counts its remaining pieces. (Rocket and Firecracker give one hit per cell, so this overstates what they do.)
- Recommendation: A, because it matches what the special actually does (one hit per obstacle, top layer only).
Applied in: IR-49 (blast value), IR-91 test 19, IR-93, IR-49 tests CS-4 to CS-6. Nothing blocked.

### OQ-181 · Do uncovered dew cells on the line or in the 3×3 count as targets even when the special will not give them dew? (ANSWERED by the owner, 14 Dec 2026: option A, every uncovered dew cell inside the line or 3×3 counts)

GDD row 168 lists "uncovered dew cells" as targets. IR-53: a special or combo gives dew to every playable cell it covers only if it clears a piece on a cell that already had dew; otherwise (landing apart) it gives none. On a dew level every playable cell is a dew target (OQ-66), so a line or 3×3 can hold many "uncovered dew cells" it will not actually give dew to.
- Option A (default, used in IR-49): count every uncovered dew target cell inside the covered area (the literal row 168 wording).
- Option B: count them only if the combo will give dew (it clears a piece on a cell that already has dew, e.g. the Crane's take-off cell, or the landing cell alone).
- Option C: dew cells never count; only obstacles do.
- Recommendation: A for now (simplest, matches the row), and revisit with the dew trial (row 162).
Applied in: IR-93 dew test; IR-49 (dew part of the definition). Nothing blocked.

### OQ-183 · Blast value: a dew cell that also holds another goal's obstacle, and a fragment cocoon (ANSWERED by the owner, 14 Dec 2026: keep both defaults, option A in (1) and (2); the code already does this. Now written in GDD row 168, 17 Dec 2026; IR-49 cites it as an owner decision)

Found by the test-engineer after the build; IR-49 (OQ-180, OQ-181) is silent on both. GDD row 168: a "target" is "a cell of an unfinished goal that the carried special can finish or hit: obstacle layers, uncovered dew cells, shrine pieces and lanterns … Fragments and drop items are collected only by the Crane's own landing".
- (1) A cell that is an uncovered dew target and also the top layer of another unfinished goal's obstacle. Option A (default, current code): two targets, the dew cell and the obstacle. Option B: one target (the cell counts once). Recommendation: A (a hit there can do both jobs, and OQ-181 counts dew cells one by one).
- (2) A fragment cocoon whose only goal is the fragment goal, seen from another goal's blast value. Option A (default, current code): not a target (fragments and the things that hold them are never targets; only the Crane's landing frees it). Option B: the cocoon obstacle counts as a target (a special can hit its hp). Option C: counts only if the fragment is already freed (then it is a drop item, never a target). Recommendation: A.
Applied in: IR-49 (sentence at the end of the "Carried special" definition). No test written from this yet.

### OQ-182 · Goal ties and drop-item goals with several items (ANSWERED by the owner, 14 Dec 2026: (a) option A, old order picks the goal, blast value works inside it only; (b) option A, blast value chooses among the items. Now in GDD row 168, 17 Dec 2026: "With several drop items still to collect, blast value chooses among them".)

GDD row 168: "The goal is chosen as before … Then, among that goal's cells …" and "a fragment or drop-item goal still lands on the item, as before". Row 17: "Ties: closest to the Crane, then top-most, then left-most" (between goals or cells).
- (a) Two goals tie on hits left. Option A (default): choose the goal by the old order (the goal holding the nearest, then top-most, then left-most cell), then apply blast value inside it. Option B: pool the cells of all tied goals and pick by blast value.
- (b) A drop-item goal with 2 or more items still to collect (levels 34+). Option A (default): apply blast value among the items' cells (items are never targets, but other targets near them count). Option B: "as before": nearest, top-most, left-most among the items, ignoring blast value.
- Recommendation: (a) A, (b) B if you want drop items to behave exactly as today, A if you want the blast to matter there too.
Applied in: IR-49 (goal choice), IR-49 test CS-8. Nothing blocked.


---

## Whole-board dew and the water gourd (15 Dec 2026): OQ-184 to OQ-190

Context: the owner played a dew level and saw about five cells still dry after the win (the goal is a count, not every cell, and the finale Rockets spread dew after the win). The owner wants the whole board restored, and wants the water to have a cause: something the player opens with a special.

- **OQ-184 · Does a dew goal cover every cell?** → **ANSWERED (owner, option B):** yes, every playable cell. GDD row 169; replaces rows 66 and 74.
- **OQ-185 · Where does dew start?** → **ANSWERED (owner):** from a new obstacle, the water gourd (GDD rows 170–171). From level 4, no seed cells. Only a special opens it (Rocket, Firecracker, Crane), 1 hit. It spreads dew to every playable cell within 2 steps (up, down, left, right; the owner chose option C, the radius-2 diamond). It counts as a new obstacle (11 in the MVP). The Monkey doesn't introduce it; he hands over more supplies later (row 173).
- **OQ-186 · Does a plain Jade Orb open a gourd?** *OPEN, PROVISIONAL default:* no. The owner listed Rocket, Firecracker and Crane. Specials that a combo makes (Jade Orb + Rocket, Jade Orb + Firecracker, Crane + Jade Orb) do open it, because they are Rockets, Firecrackers and Cranes. Orb + Orb: the rules keeper asks.
- **OQ-187 · Do hero boosters open a gourd?** *OPEN, PROVISIONAL default:* a booster that hits cells counts like a special hit, as in GDD row 162. The rules keeper asks if any booster is unclear.
- **OQ-188 · Name and ID.** *OPEN, PROVISIONAL:* "Water gourd", OB17. "Jar" is avoided because OB13 is already Nian's Jar. OB14 is the post-MVP Dew spring.
- **OQ-189 · Guaranteeing a special.** *OPEN, PROVISIONAL:* every level with a gourd starts with a pinned Rocket, Firecracker or Crane, or can make one in its first moves (GDD row 172). How many gourds per level: level designer.
- **OQ-190 · Which protagonist already carries the gourds at level 4?** → **ANSWERED (owner, 16 Dec 2026):** the Binturong. He is also the one the Monkey hands the extra supplies to at level 25–30. GDD row 173.

**Rules to rewrite (rules-keeper, next build session), then tests, then code, then levels:** the dew goal rules (GDD rows 66 and 74, replaced), IR-53 (where dew starts), a new rule for the gourd (opening, radius-2 spread, specials only, interaction with goo, pre-level Rocket IR-86 counts), the dew goal progress rule, and every rule or test that mentions seed cells. Then the level validator (dew count equals the playable cells; every gourd level has a special; no seed cells), the level designer redesigns the dew levels, and the balance analyst re-runs the bot on them.

**Status 17 Dec 2026:** the spec rewrite is done: IR-103 (gourd), IR-105 (opening), IR-104 (validator), and IR-53, IR-56, IR-61, IR-65, IR-66, IR-67, IR-71 changed. OQ-186 to OQ-189 are still OPEN with their provisional defaults, now written into those rules and listed again below with the new questions. OQ-191 to OQ-199 are new.

### New questions from the gourd rewrite (17 Dec 2026): OQ-191 to OQ-199

**ANSWERED (owner, 17 Dec 2026): all provisional defaults accepted for OQ-186 to OQ-199 ("accept all default for now").** Each entry below keeps its default as written. OQ-191: OB17 is the post-MVP generator (Wind chime, level 96) in the brief and plan CSV; the clash only matters from level 96, so the gourd keeps OB17 until then and one of the two is renumbered later.

- **OQ-191 · The ID `OB17` is already used by the brief and the plan CSV** (OPEN, PROVISIONAL: keep `OB17` as a working ID, defined once in code).
  GDD (row 170 and the OB17 table row): "working name and ID OB17", "*(provisional ID)*". `level_agent_brief.md` and `levels_1_100_plan.csv` already use OB17 for a post-MVP generator.
  - Option A (default): keep `OB17` for the gourd in levels 1–50; the code reads it from one constant in one file (for example `WATER_GOURD_ID = "OB17"`), and the validator, loader and tests use that constant. The brief's post-MVP OB17 is renamed later by the owner.
  - Option B: give the gourd another ID now (the owner picks, for example OB18 or OB19) and update the GDD, then the constant.
  Applied in: IR-103, IR-104, IR-67. Nothing blocked (the constant makes either option a one-line change). Owner-only edits: GDD OB17 row; brief and plan CSV.
- **OQ-192 · The brief's dew rules are out of date** (OPEN, no default needed).
  Brief §4 "OB04 spread goals must not exceed 90% of playable cells" and §5 "`s` = OB04 already covering that cell (a seed)" contradict GDD rows 169–170 (count = every playable cell; no seeds). The spec follows the GDD (IR-61, IR-65). The owner edits the brief and the plan CSV's dew goal counts (the plan's dew counts such as 51–75 are not the playable-cell count). Option A: the owner updates both. Option B: leave them and treat the GDD as the only authority for dew (the validator follows the GDD).
- **OQ-193 · Does Jade Orb + Jade Orb open a gourd?** (OPEN, PROVISIONAL default: yes). Extends OQ-186.
  GDD › Combos: "Jade Orb + Jade Orb | Clears the whole board and hits the top layer of every cell once". Row 170 lists Rocket, Firecracker and Crane and "the specials a combo makes". Option A (default): it hits every cell's top layer, so it opens every gourd. Option B: it does not, because only Rocket, Firecracker and Crane are listed. Applied in: IR-103 test 6.
- **OQ-194 · How are the "2 steps" counted: plain distance or through playable cells?** (OPEN, PROVISIONAL default: Option A).
  GDD row 171: "within 2 steps of it, counted up, down, left and right (a diamond of up to 13 cells …)". A diamond fits plain distance. Option A (default): |dx| + |dy| ≤ 2, holes and obstacles in between don't stop it (a hole's own cell gets no dew). Option B: count along playable cells, so a hole or the board's edge shape cuts the dew behind it (fewer than 13 cells near holes). Applied in: IR-105 test 4 (12 cells under A, 11 under B).
- **OQ-195 · Several gourds opened in one resolve** (OPEN, PROVISIONAL default).
  GDD row 172: "A level can have several gourds"; nothing on order or overlap. Default: they open in reading order (top-most, then left-most), each spreads its own diamond, a goo cell in two diamonds takes one hit per opening, progress counts a cell once. Option A (default): that. Option B: all gourds hit by one special open together and a goo cell in both diamonds takes only one hit in total. Applied in: IR-105 test 7.
- **OQ-196 · A gourd on a level with no dew goal, and a gourd as a goal** (OPEN, PROVISIONAL).
  GDD row 170: "Dew levels from level 4 have gourds"; row 66/169 define only the dew goal. Default: a level with a dew goal needs a gourd (IR-104), the gourd is never a goal (validator rejects `{"obstacle": "OB17"}` goals). Question 1: may a level with no dew goal hold gourds (for example just to give dew for matches)? Option A: no, the validator rejects it. Option B: yes, allowed from level 4. Question 2: is it ever a goal? Option A (default): never. Option B: allowed as a goal ("open N gourds") later. Applied in: IR-103, IR-104, IR-67.
- **OQ-197 · Moss over cells in the diamond; a gourd under moss** (OPEN, PROVISIONAL).
  GDD row 171 says only that goo blocks dew. (1) A diamond cell with moss: Option A (default): dew is given under the moss; the moss is untouched. Option B: moss blocks dew until it is cleared. (2) A gourd under moss: the file can't make it (no two objects share a cell, IR-66). Option A (default): keep it forbidden, and if it were ever made the overlay would take the hit first (IR-09). Option B: allow moss over a gourd on purpose, so the player must clear the moss and then hit the gourd. Applied in: IR-105 test 6, IR-103.
- **OQ-198 · Row 172: "or can make one in its first moves"** (OPEN, PROVISIONAL default: pinned only).
  GDD row 172: "the level starts with at least one Rocket, Firecracker or Crane pinned on the board, or can make one in its first moves." A validator cannot prove the second half. Option A (default): the validator requires at least one pinned `line_h`, `line_v`, `firecracker` or `crane` tile not under moss (IR-104). Option B: also accept a level without one if the bot (not the validator) shows a 4-match, L/T or 2×2 can be made in the first N moves (the owner picks N); this moves the check from `validate_level` to the bot report. Also asked: does a pinned special under moss count (default: no, it is locked, IR-54)? Applied in: IR-104.
- **OQ-199 · Peach Toss: the code identifier** (OPEN, no rule blocked).
  The GDD calls the booster Peach Toss; code, tests and some strings still use `bamboo_dash` (IR-99's test, `BoosterService`). Option A: rename the identifier everywhere when godot-engineer next touches boosters (one commit, tests renamed by test-engineer). Option B: keep `bamboo_dash` internally and show "Peach Toss" only on screen. The spec uses "Peach Toss". Older entries of this file keep "Bamboo Dash" as history.

Still OPEN from the owner's list with provisional defaults now written into the rules: OQ-186 (plain Orb does not open a gourd; IR-103), OQ-187 (boosters that hit cells count as a special hit; IR-103 test 7), OQ-188 (name "Water gourd", ID OB17; see OQ-191), OQ-189 (every gourd level has a pinned special; IR-104, OQ-198).

## Owner playtest notes, 17 Dec 2026: OQ-200 and OQ-201

Four notes came from the owner's playtest. Notes 1 and 2 may change GDD rows, so they are questions. Notes 3 and 4 are presentation only (animation timing); they are NOT questions and are written up in `handoffs/crew-note-animation-playtest-17dec2026.md`. **Both were answered on 17 Dec 2026** (OQ-201: visual only, no rule change; OQ-200: Orb in the middle, option B, rules changed in IR-07, IR-40, IR-42, IR-43). The wording below is the original question, kept as history.

- **Note 3 (converted specials appear in their own cell and act from there): presentation only.** IR-25 already says each converted Rocket or Firecracker fires "from the cell it was converted in, lowest then left-most, each finishing (fall and refill included) before the next". IR-94 says each converted Crane takes off from its own cell and flies one at a time. The rules and events already do this; only the animation has to show it.
- **Note 4 (dew splashes with the special's effect): presentation only.** IR-53 gives dew for a special at the moment that special clears its cells, in the same resolve step as its blast or line. IR-105 gives the gourd's dew in the same step as the hit that opens it (`gourd_opened`, then one `dew_given` per cell, `data.source = "gourd"`). The game logic resolves instantly and returns events, so there is no "later" in the rules; the AnimationQueue decides the timing. Two gaps are for the engineer, not the owner: (1) `src/presentation/animation_steps.gd` has no step for `gourd_opened` or `dew_given` (they fall through unused); (2) dew given by IR-53 (a match or special clearing a piece on dew) emits no event at all, so the animation cannot show those splashes in sync until an event is added. That event would carry no rule change.

### OQ-200 · Jade Orb made by a swap: appear in the middle of the 5, not on the swapped cell — ANSWERED 17 Dec 2026: option B (sub-answers 1a, 2a, 3a, 4a CONFIRMED, question 6 option 6a)
**ANSWER (owner, chat 17 Dec 2026):** on level 6 she merged a line of 5 and the Orb appeared on the LEFT-MOST cell; it should be in the middle. Option B: only the Jade Orb goes in the middle of its line; Rocket, Firecracker and Crane keep the swapped-cell rule. Written into IR-07 and IR-40 (and IR-42, IR-43). Provisional sub-answers, chosen by the rules keeper on the owner's instruction, for her to confirm or change:
- 1a: a line of 6 or more: odd length = exact middle (7: 4th cell); even length = of the two middle cells, the lower, then the left-most (horizontal 6: the left one; vertical 6: the lower one).
- 2a: a second match in the same swap (IR-43) is unchanged; only the Orb's cell changes.
- 3a: if the middle cell is covered (moss, shutters or any obstacle that survives), the Orb appears there, locked (IR-40, IR-54).
- 4a: cascade Orbs also go in the middle of their line, replacing lowest-then-left-most for Orbs only.
- Sub-question 6: ANSWERED option 6a (owner, 17 Dec 2026; now in GDD row 02; written into IR-07 on 17 Dec 2026). Original text: two lines of 5+ that cross (a "+" of two 5-lines, or a 5-line and a longer line sharing a cell). One Orb or two? Which line's middle? Option 6a: one Orb, on the middle of the longer line, then the horizontal one. Option 6b: one Orb on the crossing cell. The owner decides; until then the spec has no test for it.
**Heads-up for the owner (reasoning, not a rule):** on a settled board (no 3-in-a-line before the swap) the only way a swap alone can make a 5 is by filling the gap of a 2 + 1 + 2 line, which is already the middle. A swap cannot put the new piece in an end cell, because the other four would already have been a 4-line. So the Orb on the left-most cell in her level-6 game most likely came from a cascade (after a first match, pieces fell and made the 5), where the old rule picked the left-most cell. The new rule fixes both. The end-cell tests in IR-07 are placement tests on an injected board, not reachable by a real swap.
**GDD edits the owner must make (the rules keeper cannot edit `docs/`):** until she does, the GDD and IR-07/IR-40 disagree, and IR-07/IR-40 win for the Orb by her decision.
- Row 02 "Where a new special appears": change "A special made by a swap (Rocket, Firecracker, Paper Crane or Jade Orb) appears on a swapped cell that is in its match: ... In cascades: the lowest then leftmost cell of the match (the crossing cell for an L or T)" to "A Rocket, Firecracker or Paper Crane made by a swap appears on a swapped cell that is in its match: the cell the player moved into if the match contains it, otherwise the other swapped cell (the start cell). In cascades: the lowest then leftmost cell of the match (the crossing cell for an L or T). A Jade Orb, in a swap or a cascade, appears on the middle cell of its line (for an even line, the lower then left-most of the two middle cells)."
- Row 25 "A special whose match doesn't include the player's cell": add at the end "This does not apply to the Jade Orb, which always appears on the middle cell of its line."
- Row 100 "Which specials move to the swapped cell": change "All four: Rocket, Firecracker, Paper Crane and Jade Orb made by a swap appear on a swapped cell in their match (row 02)" to "Rocket, Firecracker and Paper Crane made by a swap appear on a swapped cell in their match (row 02). The Jade Orb does not: it appears on the middle of its line."
Original question follows (history).
Owner note, 17 Dec 2026: "the Orb should appear in the MIDDLE of the 5, not on the swapped cell ... looks better and is more intuitive."
Today: GDD Rules clarifications row 02: "A special made by a swap (Rocket, Firecracker, Paper Crane or Jade Orb) appears on a swapped cell that is in its match: the cell the player moved into if the match contains it, otherwise the other swapped cell (the start cell). In cascades: the lowest then leftmost cell of the match". Row 25: "Appears on the start cell (the other swapped cell). If a match contains both swapped cells, the cell the player moved into." Row 100: "All four: Rocket, Firecracker, Paper Crane and Jade Orb made by a swap appear on a swapped cell in their match (row 02)". These are IR-40, and IR-07 (Orb placement), IR-04 to IR-06.
**A finding the owner should know first (reasoned from IR-03 and IR-07's own note; not yet proved by a test):** a board is always settled before a swap, so no line of 3 already exists. A swap-made 5-in-a-line is therefore always 2 + 1 + 2: the swapped piece fills the gap. That gap IS the middle of the 5, and it is a swapped cell, so for a plain swap the middle and the row 02 cell are the same cell. The two rules differ only where there is no swap: cascades (today: lowest then left-most cell, IR-07 test 2) and 6 or more in a line (cascades only, since one swap cannot make 6). The rules keeper could not build a plain-swap case where the Orb would move. The owner is asked to send the board (or level and move) where she saw the Orb on a non-middle cell, because it may be an unsettled board, a special in the line, or a bug.
Options (what changes):
- **Option A (default, recommended pending the owner's example): no change.** Keep row 02/25/100 and IR-40. The Orb stays on the swapped cell, which is already the middle in every plain swap.
- **Option B (recommended if she wants it):** the Orb, and only the Orb, appears in the middle cell of its line, in swaps AND in cascades. Rocket, Firecracker and Crane keep the swapped-cell rule. Rows 02, 25, 100 get an Orb exception; IR-40 and IR-07 change; IR-04, IR-05 and IR-06 stay.
- **Option C:** all four specials use a "middle" rule (see OQ-201 reading b). This is the largest change (IR-04 to IR-07, IR-40, IR-42, IR-43 and their tests).
Sub-questions (each needs an answer only if she picks B or C; suggested answers in brackets):
1. 6 or more in a line. One swap cannot make 6, so this is cascades only and there is no swapped cell to be "nearer to". An odd line (7) has one middle cell. An even line (6) has two. Option 1a [suggested]: the lower, then left-most of the two (same tie-break as today's cascade rule). Option 1b: the one nearer to a swapped cell (only meaningful if a future rule lets a swap make 6; not possible today). Option 1c: the other middle cell (upper / right-most).
2. A swap that makes a 5-line and a second match at the same time (IR-43: each match makes its own special). Option 2a [suggested]: the Orb goes in the middle of its 5-line; the second match places its special by its own rule (Option B: swapped-cell rule). If the second match's special would land on the same cell, the 5-line keeps the cell and the other special takes the other swapped cell (the rule for two matches sharing a cell, IR-43; check the exact text before building). Option 2b: the Orb's line wins the cell and the second special is not made (not recommended: it removes a special the GDD gives).
3. The middle cell is covered by a surviving overlay (creep moss, shutters; IR-54) or otherwise cannot hold a piece. IR-40 already lets a special appear on a covered cell, locked. Option 3a [suggested]: same, the Orb appears in the middle, locked. Option 3b: fall back to the nearest uncovered cell of the line, lowest then left-most. Option 3c: fall back to the swapped cell. (A cell that is not playable cannot be in a line at all.)
4. Cascade placement of the Orb: Option 4a [suggested with B]: the middle (6 or more: sub-question 1). Option 4b: keep lowest then left-most for cascades and use the middle only for swaps. (Under the finding above, 4b makes Option B a no-op, so 4a is the only version of B that changes anything.)
5. Do the other specials keep the swapped-cell rule? Under Option B: yes, all three (Rocket for 4, Firecracker for L / T / "+", Crane for 2x2). Under Option C: no, see OQ-201.
Would change: GDD Rules clarifications rows 02, 25, 100; IR-40, IR-07 (and its test 2 expecting the Orb at (0,6)); under C also IR-04, IR-05, IR-06, IR-42, IR-43. Orb + special combos (IR-24, IR-25, IR-26, IR-94) would NOT change: they never place a new Orb. Pre-level and streak-chest placement (OQ-82, OQ-86) would NOT change.
Provisional default until answered: no change anywhere.

### OQ-201 · "Specials should appear at the box they merge into": a picture or a rule? — ANSWERED 17 Dec 2026: option (a), visual only; no rule change (the Orb's placement is handled by OQ-200)
Owner note, 17 Dec 2026: "Specials should appear at the box they merge into." It can be read two ways. The owner decides which she meant.
- **Reading (a): a visual statement. Recommended default.** The matched pieces visibly slide together into the cell where the special appears, then the special shows there. Animation only. No rule, no IR and no GDD row changes. The rule stays as in row 02 and IR-40. The note goes to the animation agent (see the handoff note).
- **Reading (b): a rule statement.** Every special appears on the cell the pieces merge into: the match's centre or crossing cell (not the swapped cell), for Rocket, Firecracker, Crane and Orb alike. Today: row 02 "(the crossing cell for an L or T)" applies to cascades only; "For a swap-made L or T the crossing cell is NOT used: the special goes on the swapped cell, even when that cell is the end of an arm" (IR-40, IR-06). Under (b) a swap-made L or T would put the Firecracker on the crossing cell; a swap-made 4 would need a centre rule (4 cells have no single middle: two middle cells, so a tie-break is needed); a 2x2 has no single centre either (four cells, so a pick is needed).
- **Reading (c) (a mix):** the Orb and the Firecracker use the middle / crossing cell, because those shapes have one; the Rocket and Crane (4 cells, 2x2) keep the swapped-cell rule because they have no single middle. Needs her to say so.
If (b) or (c): OQ-200's sub-questions apply to every special, and a tie-break for 4-in-a-line and 2x2 must be chosen by the owner (the rules keeper will not pick one).
Would change under (b): GDD rows 02, 25, 100; IR-04, IR-05, IR-06, IR-07, IR-40, IR-42, IR-43 and their tests; the bot and level tutorials that teach "the special appears where you swapped" (check `tutorial` hints, OQ-98). Under (c): the same minus IR-04 and IR-05.
Recommendation: reading (a). It delivers the look she describes at no rule cost, and OQ-200's finding shows that for the Orb the swapped cell is already the middle in plain swaps. Choose (b) or (c) only if she wants cascade specials to land on a different cell than today.
Provisional default until answered: reading (a); rules unchanged.

## Owner playtest note, 17 Dec 2026: Jade Orb + Rocket directions: OQ-202 to OQ-204

### OQ-202 · Jade Orb + Rocket: how are the converted Rockets split between rows and columns? — DECIDED in principle by the owner (17 Dec 2026), HOW OPEN (provisional option a written into IR-25)
**Owner decision (chat 17 Dec 2026, playtest):** today every converted Rocket copies the swapped Rocket's direction (GDD › Rules clarifications row 24 "Copy the direction of the Rocket swapped with the Orb"). She says that if the Rocket points one way (e.g. horizontal) the converted Rockets should NOT all copy it: they should go in BOTH directions (some rows, some columns), "to give it a bit more juice and randomness". Written into IR-25 (and IR-16, IR-45 test 4, IR-53 test 16, IR-92 test, gourd test in IR-103). She did not say how the split is made. Options:
- **Option a (PROVISIONAL default, written into IR-25):** each converted Rocket gets its own direction by the same 50/50 row-or-column draw the win-finale Rockets use (IR-16), taken independently from the level's seeded random number generator (the board's one generator; there is no separate stream). One draw per converted Rocket, in reading order of the converted cells, lowest first then left-most (the firing order). All draws are made at the swap, before the first fall or refill, so the result never depends on animation. Same level seed and same swap give the same directions, so the bot, validator and tests repeat. Downside: a swap of 6 Rockets is all one direction 3.1% of the time (2 × (1/2)^6); 3 Rockets, 25%.
- **Option b:** alternate row / column in firing order, starting with the swapped Rocket's own direction (row Rocket: row, column, row, ...). No random draw; a swap with 2 or more converted Rockets always has both directions. The swapped Rocket's direction then matters.
- **Option c:** split as evenly as possible: half rows, half columns (odd count: the extra one goes to the swapped Rocket's own direction, or to a seeded pick; the owner says which), the assignment to cells shuffled by the seed. Every swap with 2 or more converted Rockets has both directions, and the mix is fair, but how many draws the shuffle takes must be fixed by the owner.
Would change if b or c: IR-25 rule and its tests (draw count and "both directions" tests), and the test-engineer's assertion over seeds (see IR-25 tests). Nothing else.
Provisional default until answered: option a.
**GDD edit the owner must make (the rules keeper cannot edit `docs/`):** GDD › Rules clarifications row 24. Today: `| 24 | Rockets made by Jade Orb + Rocket | Copy the direction of the Rocket swapped with the Orb |`. Change the second cell to (for option a): "Each gets its own direction, row or column, 50/50, drawn independently from the level's seeded random number generator, one draw per Rocket in order lowest then left-most; the direction of the swapped Rocket is not copied (owner decision, 17 Dec 2026)". For option b: "Alternate row and column in firing order, starting with the direction of the Rocket swapped with the Orb". For option c: "Half rows and half columns as evenly as possible, assigned to the Rockets in a seeded shuffle". Until she edits it, the GDD and IR-25 disagree, and IR-25 wins by her chat decision. Row 163's hit-count text, row 132 and Combos row "Jade Orb + special" need no change.

### OQ-203 · Orb + Rocket: does the swapped Rocket count, and what else is untouched? — ANSWERED 17 Dec 2026: defaults confirmed
- (1) Does the swapped Rocket itself count as one of the Rockets that get a direction? The GDD says it is used up with the Orb and its cell is not hit (row 132). Option a (PROVISIONAL default): no. It is not converted, takes no draw, and its own direction does not matter under option a of OQ-202. Option b: yes, it counts as the first Rocket and keeps its own direction, so the converted ones follow it (only matters for OQ-202 options b and c).
- (2) Orb + Orb (IR-26), Crane + Jade Orb (IR-94) and the Crane combos: unchanged, because they make no Rocket. Orb + Firecracker (IR-25): unchanged; converted Firecrackers have no direction. The tap and swap direction of a plain Rocket (IR-05, IR-16): unchanged. These are stated as scope, per the owner's request; if she wants Orb + Orb or anything else changed she must say so.
Provisional default until answered: (1) no; (2) as stated.

### OQ-204 · Orb + Rocket: which random draw order and stream, and what a bot or validator sees — ANSWERED 17 Dec 2026: option a confirmed
The GDD says finale directions come from "the level's seeded random number generator" (rows 40, OQ-53) and gives no stream names. IR-25 uses the same single generator the board carries, drawing all directions at the swap in reading order (lowest, then left-most) before any fall or refill, so refill colours after an Orb + Rocket swap differ from the old behaviour for the same seed (old rule drew nothing). Option a (PROVISIONAL default): this. Option b: a separate generator seeded from the level seed, used only for these draws, so the refill colours after the swap stay what they were; costs one more generator in the board copy. The level bot and the validator use the real BoardModel and MatchResolver, so they pick this up with no code of their own; a validator that checks "a tutorial's pinned specials" is unaffected (no tutorial teaches Orb + Rocket, IR-89); a bot that plays the same seed twice repeats exactly under both options.
Provisional default until answered: option a.

## Owner playtest note, 17 Dec 2026: Rocket direction is turned across the line: OQ-205

### OQ-205 · A Rocket fires ACROSS the line it was made from — ANSWERED (owner, chat 17 Dec 2026)
**Owner decision:** "if the rocket is the horizontal merge, it should be a vertical rocket, if it is a vertical merge, it should be a horizontal rocket." Confirmed in chat: a horizontal 4 makes a column Rocket (clears its column, up and down); a vertical 4 makes a row Rocket. It replaces GDD Rules clarifications row 01 ("fires along the line it was made from"), which is changed. Swaps and cascades alike (IR-42). Unchanged: Orb + Rocket directions (IR-25, a 50/50 draw per Rocket), win-finale Rockets (random), pre-level and streak-chest Rockets (point along whichever of row and column holds more targets), pinned `line_h` / `line_v` tiles (fixed by the level file), the Crane carrying a Rocket, Rocket + Rocket and Rocket + Firecracker combos (IR-22, IR-23).
Would change (rules-keeper and test-engineer to confirm): IR-05 and its two tests; every test that makes a Rocket by a match and expects a direction (IR-40 placement tests, IR-42 cascade tests, IR-43 and others); level tutorials on levels 2, 3, 5 and 6 teach the Rocket (the hint cells stay; if a level's pinned swap depends on direction, the level designer re-checks it); the bot's results will move slightly and the early levels need a re-run. Icon art that already shows the direction stays; only which match makes which icon changes.
**Written into the spec (rules keeper, 17 Dec 2026):** IR-05 rewritten (title, rule, source, four tests: two swaps and two cascades); direction wording and tests fixed in IR-16, IR-40, IR-41, IR-42, IR-43, IR-93 and IR-25's note. IR-04, IR-06, IR-22, IR-23 and the pinned-tile rules needed no change. GDD row 01 now matches the spec; no conflict left. Not an owner question: tutorial levels 2, 3, 5 and 6 pin a swap that makes a Rocket on level 2; if its direction matters to the level the level designer re-checks it.
Rocket placement (owner, same note): she saw a Rocket appear in the left-most corner after a group of four, not on the cell she swapped into. She cannot say whether it was a swap or a cascade, so no change: the rule stays (target cell if in the match, otherwise the start cell; cascades: lowest, then left-most). She will watch for it. If it happens again on a plain swap, send the board and it is a bug (IR-40 tests).

## Owner playtest note, 17 Dec 2026: Rocket icon faces the way it shoots: OQ-206

### OQ-206 · Rocket icon facing: what is "the board" and what happens on the middle line? — ANSWERED (owner, 17 Dec 2026: accepted 1(a), 2(a); falling Rocket turns on landing; visual only)
**ANSWERED (owner, chat 17 Dec 2026, "Accept"):** Gap 1 option (a): the level's declared grid (up to 9×9), holes ignored. Gap 2 option (a): on the exact middle line a column Rocket faces down and a row Rocket faces right. A falling Rocket turns when it LANDS, not when it crosses the middle line (the owner accepted this recommendation; IR-106 and the code currently turn it the moment it crosses, so godot-engineer changes that to landing in the next presentation task). Gap 3 (art: four facings from two images turned 180 degrees, or four images) stays with the godot-engineer or art owner. GDD row 01 carries the sentence (docs PR for OQ-206).
**Owner decision (chat 17 Dec 2026):** "if it is at the top of the board, have it face downwards, and vice versa if at the bottom. If it is on the right, have it facing left; if it is on the left of the board, have it face right for shooting. If in the middle, either way is fine." Visual only; no gameplay change.
**GDD says:** row 01 "Its icon shows the direction." Nothing about which way the icon faces, or what "the board" is for this.
**Gap 1, the board:** (a) the level's declared grid (width W by height H, at most 9×9, holes ignored): simplest, same answer for the whole level; (b) the bounding box of the playable cells: the middle follows the real shape of an uneven level, but it needs a scan of the level and can change if the shape is not symmetric.
**Gap 2, the middle line (odd size, exact centre row or column):** (a) a fixed default: column Rocket down, row Rocket right; (b) keep whatever facing the Rocket had before (no flicker while it moves along the middle), with the default for a new Rocket. Option (a) keeps the facing a pure function of position (testable without history); (b) needs the last facing remembered.
**Gap 3, art:** the assets folder has one image per kind (`special_rocket_col.png`, `special_rocket_row.png`); which way each faces today is not stated in the spec. Four facings need either four images or the two images turned 180 degrees in the scene; the godot-engineer or art owner picks, not a rule.
**Written into IR-106 (confirmed):** 1(a) the declared grid, 2(a) column down and row right on the middle line, and the icon turns only on landing (owner, 17 Dec 2026: the middle line and declared grid "stay as they are"). IR-106 now carries the landing rule and tests 4, 4b, 4c.
**Still open:** only Gap 3 (art: four facings from two images turned 180 degrees, or four images), which is an art or godot-engineer choice and not a rule. Nothing else.

## Owner playtest note, 17 Dec 2026: the dew picture lags the goal: OQ-207

### OQ-207 · `dew_given` event: which `source` value do hero boosters take? — ANSWERED (option A, owner, chat 17 Dec 2026; written into IR-53)
**Owner request (17 Dec 2026):** the model reports each newly dewed cell with a `dew_given` event carrying `data.source` of "match", "special" or "gourd".
**GDD says:** nothing about events; IR-53 says a hero booster (Hoof Tap, Tail Slam, Peach Toss) "acts like a special" for dew (Interaction rules › "Hero boosters on everything else | Like a special"). The same applies to the Jade Orb tap, which the code files under its own label "orb".
**Gap:** the three values do not name boosters. The value is only a label for the animation (it changes no rule or count).
**Option A (default, written in IR-53):** boosters and the Orb tap use `"special"`; the animation treats them like a Rocket or Firecracker splash.
**Option B:** add a fourth value `"booster"` so the animation can give boosters their own splash or timing; costs one more case in `AnimationSteps` and the tests.
**Answer (owner, chat 17 Dec 2026):** option A. Hero boosters and the Orb tap give `dew_given` with `data.source = "special"`.

## Dew from a special must start on dew: OQ-208 (17 Dec 2026)

### OQ-208 · Dew option B: the starting cell of each special — ANSWERED (owner, 17 Dec 2026, 18 Dec 2026 follow-ups)
**Owner decision (chat 17 Dec 2026, "yes go with B"):** a special, combo or booster gives dew only if the cell where it STARTS already had dew before it started; then every playable cell it covers gets dew. Dew should be a key, challenging layer. Replaces the "any dew cell it cleared a piece on" test of GDD row 162 (IR-53). Evidence: `reports/balance/experiment_dew_start_cell.md` (bot, 500 runs: levels 4, 5, 6, 12, 30, 40 within 1 point; level 38 67.2 to 60.4, still inside its band; the bot cannot plan placement, so B is pessimistic).
Provisional starting cells (the ones the experiment used and measured; GDD row 162 carries them): Rocket or Firecracker, the cell it sits on when it fires (also when set off by another special, using the dew on the board just before its own turn); an Orb tap, the Orb's cell; Orb + Rocket / Firecracker, each converted special's own cell; Crane + Crane and Crane + Orb, each Crane's own take-off cell; Crane + Rocket / Firecracker, the take-off cell; a combo of two swapped specials, either of the two swapped cells (answer 1, 18 Dec 2026; the experiment used only the cell the player moved into, IR-46); Hoof Tap and Peach Toss, the tapped cell; Tail Slam, its centre cell. Unchanged: matches, water gourds, a Crane landing on an uncovered dew target, goo blocking dew.
**FOLLOW-UP ANSWERS (owner, chat 18 Dec 2026):** (1) a combo of two swapped specials gives dew if EITHER swapped cell had dew (more generous than the experiment, which only used the cell the player moved into; expect slightly easier dew than the measured B). (2) Crane + Rocket / Firecracker: the take-off cell only. (3) Orb tap: the Orb's own cell. (4) No dew hint or glow for now. The text below is the original list of questions, kept as history. The starting-cell list above is corrected by answer (1).
Questions for the owner (each has the default above): (1) a combo of two swapped specials: should EITHER swapped cell having dew count (more generous), instead of only the cell the player moved into? (2) Crane + Rocket / Firecracker: should the LANDING cell having dew count too, instead of only the take-off cell? (3) Orb tap: the Orb's own cell (default), or any cell the Orb clears? (4) Should the player see a hint that a special will give dew (for example a glow on the special while it sits on dew)? Presentation only; ask the art and animation team.
Would change (rules-keeper and test-engineer): IR-53 and its 25 test cases (many expect the old rule), IR-25, IR-27, IR-45, IR-91, IR-93, IR-94, IR-36 and the dew_given tests (IR-105); the bot's behaviour is unchanged (it plays the real rules). The experiment code on branch `experiment/dew-start-cell` has a working version behind one switch; reuse the idea, not the commit.
**WRITTEN INTO THE SPEC (18 Dec 2026):** IR-53 is rewritten (rule, starting-cell list, tests 3 to 24 changed, tests 33 to 49 new); IR-25, IR-27, IR-36, IR-45, IR-91, IR-93, IR-94, IR-97, IR-99, IR-105 (test 8), IR-56 and IR-61 (Rocket tests) updated. Three readings the GDD does not spell out are in OQ-209 (provisional). The "no dew hint" answer (4) is presentation only and needs no rule.

## Dew option B: three readings the GDD leaves open: OQ-209 (18 Dec 2026)

### OQ-209 · Dew option B: Orb swapped with a plain piece, the snapshot of a chain, Crane + Crane, and the Crane's blast count — ANSWERED (owner, chat 18 Dec 2026: (a), (b), (c) option 1 confirmed; (d) information only)
GDD row 162 (live text, 18 Dec 2026) says: "A special, combo or hero booster gives dew only if the cell where it STARTS already had dew before it started; then every playable cell it covers gets dew." It lists starting cells for Rocket, Firecracker, "an Orb tap", Orb + Rocket / Firecracker, Crane combos, a combo of two swapped specials, Hoof Tap, Peach Toss and Tail Slam. It does not say the following.
**(a) A Jade Orb swapped with a plain piece or drop item (IR-18).** Row 162 names "an Orb tap, the Orb's cell" but not this swap, which also clears one colour. Option 1 (written into IR-53, provisional): the starting cell is the cell the Orb sits on after the swap (like "the cell it sits on when it fires" for a Rocket after IR-39). Option 2: the cell the Orb was in before the swap (the cell the player dragged it from).
**(b) "Before it started" for a special set off by another special, a converted special, or a later Crane of the same swap.** Row 162 says "the cell where it STARTS already had dew before it started" and "(also when another special sets it off)", and row 163 makes each converted special and each Crane its own special; it does not say whether dew given earlier in the same move (by the special that set it off, or by a converted special that fired before it) counts for it. Old row 118 (replaced by row 162): "The dew from just before the special or combo starts, once for the whole thing", written for the old one-step spread. Option 1 (written into IR-53, provisional; it is what the code and the experiment did): each special measures the dew just before its own turn, so earlier dew from the same move counts; a swapped combo measures once, before it starts. Option 2: the whole move measures once, the dew on the board at the start of the move (a chain never feeds itself; each set-off special needs its cell to be dewy at the start of the move).
**(c) Crane + Crane.** Row 162 says "each Crane of Crane + Crane or Crane + Jade Orb, its own take-off cell" and also "a combo of two swapped specials, either of the two swapped cells". All 3 Cranes take off from the launch cell L (IR-27); the other swapped cell A is only emptied. Option 1 (written into IR-53, provisional): only L counts, as the Crane-specific line says. Option 2: if either swapped cell (L or A) had dew, all 3 Cranes give dew.
**(d) Not a question for now, for the owner's information.** Crane landing-cell choice (IR-49, owner answer OQ-181 option A) counts every uncovered dew cell in a carried special's line or 3×3 as a target, whether or not the combo will give dew there. Under option B a Crane + Rocket or Crane + Firecracker whose take-off cell has no dew gives no dew on its line or blast, so it may land where the count promised dew that never comes. No rule was changed; say if you want the count to look only at lines that will really give dew.
**ANSWER (owner, chat 18 Dec 2026):** the defaults are accepted: (a) option 1, (b) option 1, (c) option 1. (d) is information only. The PROVISIONAL markers in IR-53 (tests 11, 16, 17, 35, 37, 40, 43, 44, 47 and the text) are now "confirmed". No behaviour or test content changed.

---

## GDD text to update (round 11, owner only): story beats as scenes, level 4 (owner decisions, chat 20 Dec 2026)

No question is open. The owner decided in chat on 20 Dec 2026: level 4 gets a story beat (beat levels 1, 4, 15, 17, 20, 25, 30, 35, 40, 45, 50); every beat except level 1's comic is a "scene" (full-screen: background picture, one or two character sprites, a dialogue box with a speaker ribbon, several pages, Skip, tap for the next page); "card", "dialogue" and "poster" are no longer separate kinds; each page's text is at most 140 characters; the 20 and 50 milestones show in their scene plus a map badge. The spec (IR-87, IR-98, IR-63, IR-78) follows these decisions; the GDD (live text, 20 Dec 2026) still has the old words, and the spec yields to the GDD, so the owner must edit these lines (line numbers as of 20 Dec 2026):

1. Story › Story beats, line 81: the placement sentence lists "Levels 17, 20, 30, 35, 40 and 45: right after Play"; add level 4: "Levels 4, 17, 20, 30, 35, 40 and 45". "Finales 25 and 50: after the level is won …" stays.
2. Story › Story beats table: add a level 4 row (the Binturong brings the water gourd; see `data/story/beat_004.json`) with "Delivered as" = "Story scene". Change "Delivered as" to "Story scene" for level 15 (now "Story card (text over existing art)"), 17 ("Short dialogue"), 20 ("Hard level + story card"), 30 ("Dialogue"), 35, 40, 45 ("Story card (text over existing art)") and 50 ("Poster + celebration after the win": the celebration plays at the end of the scene). Level 25 ("12-page story scene …") already agrees; level 1 stays "Intro comic". The table's "Beat" text for levels 15 to 50 is no longer the page text (the final dialogue is in `data/story/`).
3. Story (line 16, "Story as reward"): "a chapter card every 25 levels" → "a chapter scene". Line 73 (Nian's forces, "shown in story cards", "hard-level story card") → "story scenes". Line 70 ("narrate levels and posters") and line 116 ("every story beat, poster and chapter card") → "story scene".
4. Level progression › Chapters, line 490: "Each finale ends with a chapter story card" → "a chapter story scene" (after the win, IR-87).
5. Fairness rules, line 555: "story cards are not shown before Play" → "story scenes are not shown before Play" (and level 4's beat plays after Play); "the chapter poster, then the result screen" → "the chapter scene, then the result screen".
6. Rules clarifications: row 134 ("story beats play after Play, on the board; the finale posters (25, 50) play after the win") and row 148 ("Finale posters") → "scenes"; row 149 ("Story-card text in the grey box … Placeholder = the GDD beat text … Skip or tap-to-continue") → the files now hold the final scene dialogue, pages of at most 140 characters that fit the dialogue box (build-time check), kinds "comic" (level 1) and "scene" (the rest). Add a row for the 20 Dec decisions: "Level 4 story beat; all beats but level 1 are scenes; milestones at 20 and 50 show in their scene plus a map badge, no separate pop-up".
7. Meta & economy, row 95 (line 311) and line 492 (milestones at 20 and 50, "shows the milestone"): add "in its story scene, plus a badge on the map".
8. Art, line 569 ("the intro comic, story cards and posters") → "the intro comic and the story scenes".
9. Technical design, `StoryPlayer` row (line 621): "Dialogues and story cards from `data/story/*.json` … in the grey box each shows its Story beats text as a placeholder" → "The level 1 comic and the story scenes from `data/story/*.json`, one file per beat (`beat_NNN.json`, 11 files: levels 1, 4, 15, 17, 20, 25, 30, 35, 40, 45, 50), each page at most 140 characters, with Skip and tap-to-continue".
10. Asset count (line 580) already says "10 story scenes (levels 4, 15, 17, 20, 25, 30, 35, 40, 45 and 50)": no change; it agrees with the decision.

Also for the owner (brief and plan, not a conflict): `research/match-villains/level_agent_brief.md` §5 and `spec/brief_additions.md` say `story_beat` is `"mini"` on hard levels and level 17, `"chapter"` on finales and `null` elsewhere. Level 4 stays `null` by the owner's decision, so nothing there changes.

## Home screen (the lobby): OQ-210 (20 Dec 2026)

### OQ-210 · Home screen: what the GDD leaves open (IR-107) — OPEN, provisional defaults in use
**Owner decision (chat 20 Dec 2026):** a proper home screen (the GDD's "lobby"); for now a title screen with a Play button, not the scrolling map (layout still undecided, handoff open question 3). The game opens on it; the player returns to it after a win, a quit or a fail. Story scenes: levels 1 and 15 after Play before the board, 4, 17, 20, 30, 35, 40, 45 right after Play on the board, 25 and 50 after the win.
**GDD says:** "At most one pop-up between the lobby and Play … After a win, at most 2 screens (on finales: the chapter poster, then the result screen); any other reward … shows as a badge on the map" (Fairness rules); quitting "Goes straight to the fail result … the next launch opens the map, not the level" (Interaction rules, row 92); declining "goes to the retry screen"; "At 0 lives the retry screen offers only waiting or buying all 5" (Lives). It says nothing about what the lobby shows, a Next button on the result screen, or a Home button.
Each part below has the default the engineer may use (written into IR-107) and one alternative. Owner picks.
**(a) What the home screen shows.** Default: title, Play, coins and lives from the save, the refill countdown while lives are below 5 and no unlimited lives run, and a "Reset progress" button in debug builds only. Alternative: title and Play only; coins, lives and the countdown wait for the map.
**(b) Win result screen buttons.** The GDD names no Next button. Default: keep Next (starts the next level through the Play path) and add Home. Alternative: Home only; the player presses Play on the home screen for the next level (one more tap per level).
**(c) Retry (fail) screen.** Default: the GDD's retry screen stays, with Retry and a new Home button; at 0 lives "waiting" = Home. Alternative: declining the last continue offer goes straight to the home screen and the retry screen is dropped (Retry would then be Play on the home screen).
**(d) Quit.** The GDD says a quit "goes straight to the fail result". Default: the fail is applied at once and the player lands on the home screen with no retry screen. Alternative: a quit shows the retry screen (with Retry and Home) like any fail; only a killed or closed app lands on the home screen at the next launch.
**(e) Badges and "at most 2 screens".** The GDD puts reward badges on the map, which does not exist yet. Default: badges show on the home screen; the home screen after the result screen is where the player lands, not a third screen after the win. Alternative: count the home screen as a screen, so on finales scene + result + home = 3 (breaks the GDD's 2), or drop the badges until the map exists.
**(f) Level 50 won.** Default: Play does nothing (IR-79). Alternative: the owner gives an end-of-MVP screen or text.
**(g) 0 lives on the home screen.** The GDD describes the refill only on the retry screen. Default: Play at 0 lives opens the same offer (buy all 5 for 150 coins, or wait). Alternative: Play is greyed out at 0 lives with the countdown shown, and the offer sits behind a lives icon.
**(h) Progress and areas on the home screen (owner decision, chat 20 Dec 2026: show progress, areas visited, coins, lives, countdown).** The GDD says "A new backdrop every 10 levels (5 in the MVP)" and "decayed and restored versions" (Level progression, Art direction › Backgrounds), "Chapters: 1 (1–25) Journey to the Jade Temple · 2 (26–50) Rat's trail", and fragments 8/8 with the Rat restored at 50. It gives no names for the five 10-level areas, does not say the lobby shows them, and does not say whether a thumbnail uses the decayed or restored background or whether hero boosters are shown. Provisional defaults written into IR-107: area names "Levels 1-10" … "Levels 41-50"; thumbnail of a visited area = its `bg_*_restored` art; a not-yet-visited area greyed with no thumbnail; hero boosters not shown; chapters not shown; "visited" = the highest startable level is in or past the area; "current" = the area of the next level. Alternatives: (1) real names from the owner (e.g. the story's places) in place of the level ranges; (2) thumbnails use the decayed backgrounds for visited-but-incomplete areas and the restored one only when the area is complete, so the forest visibly heals; or add the chapter names as a heading over areas 1-3 and 3-5 (the 25-level chapter border cuts through area 3).

> 21 Dec 2026 note on (h): the thumbnail part is now an OWNER DECISION: decayed picture while the area is incomplete, restored only when complete (IR-114, IR-107). The rest of (h) (area names, hero boosters, chapters) stays provisional.

## GDD text to update (round 12, owner only): home screen (owner decision, chat 20 Dec 2026)

The spec follows the owner's decision; the GDD (live text, 20 Dec 2026) still says "map" where the home screen now opens. The owner must edit (the spec yields to the GDD until then; the owner's decision is the reason for the difference):

1. Interaction rules › "Quitting mid-level" (line 209): "the next launch opens the map, not the level" → "the next launch opens the home screen, not the level"; and, if OQ-210 (d) default is chosen, "Goes straight to the fail result" → "applies the fail at once and returns to the home screen".
2. Rules clarifications row 92 (line 308): "the next launch opens the map" → "the next launch opens the home screen".
3. Fairness rules (line 555): "between the lobby and Play" is fine; "shows as a badge on the map" → "on the home screen (the map later)" if OQ-210 (e) default is chosen.
4. Rules clarifications or Level progression: add a row "Home screen (owner decision, 20 Dec 2026): a title screen with Play; the game opens on it and returns to it after a win, a quit or a fail; the scrolling map comes later" (and the result-screen buttons, OQ-210 (b)).
5. Meta & economy › Lives (line 530): add that at 0 lives Play on the home screen shows the refill offer (OQ-210 (g)).
6. Level progression (line 490, owner's choice, not a conflict): the GDD names no areas. If the owner wants named areas, add them there (OQ-210 (h)); the home screen's progress and area display (owner decision, chat 20 Dec 2026) could be added to the lobby description.

## Owner playtest, 21 Dec 2026: OQ-211 to OQ-218 (IR-108 to IR-115)

All provisional defaults below are written into the IR named. Owner picks or changes them.

### OQ-211 · Special animations: the numbers (IR-108) — OPEN, provisional defaults in use
GDD says: Feel and animation wants "full animations"; the Crane's target "is shown with a dotted path before it flies". It gives no durations. Default: Rocket mark 0.15 to 0.40 s across the line; Firecracker explosion at least 0.20 s over the whole footprint; Crane flight at least 0.40 s with 3+ drawn positions; Orb conversion all at once in at most 0.30 s; each following fire starts at most 0.15 s after the one before; no LIFT_HOLD in an Orb combo; Orb + Crane keeps "one at a time" (take-off at most 0.15 s after the previous landing). Alternative: slower, more dramatic numbers for Orb + Orb and Crane combos (see the juice list below). Also unanswered: how the Rocket + Firecracker combo (a 3-wide row and column) is drawn; default: a 3-wide strip along the row and the column.

### OQ-212 · Win finale: the numbers and the many-moves case (IR-109) — OPEN, provisional defaults in use
GDD row 465 says each finale Rocket "launches 0.15 s after the board settles from the last". Owner decision 21 Dec 2026 replaces that. Not given by the owner: Default: intro 2.0 s, gap 0.08 s, effect at most 0.25 s, cap 6.0 s; with many moves the gap shrinks (never dropping Rockets). Alternative: with many moves, fire several Rockets at the same moment instead of shrinking the gap, or cap the number of Rockets drawn (coins still 5 each).

### OQ-213 · Hints: idle hint edge cases, the finder, and the cells for levels 1 and 4 (IR-110, IR-111) — OPEN, provisional defaults in use
(a) Idle hint: GDD says nothing. Default: 5 s clock; an armed booster, any pop-up, a story scene, the finale and a resolving move stop the hand; no hand when no legal swap. Alternative: the hand also shows while a booster is armed (pointing at a good cell).
(b) The `teach` name for level 1. IR-89 lists rocket, firecracker, crane, orb, rocket_rocket, rocket_firecracker. Level 1 teaches "match next to brambles". Default: add `"match"` (also needs the validator and `spec/brief_additions.md` to accept it; the brief is the owner's). Alternative: level 1 has no block and the finder alone shows the swap.
(c) Exact cells (needs the level files, so the level-designer fills them): level 1 `hint_cells` = a swap that makes a 3-match touching a bramble; level 4 `hint_cells` = a swap that makes a Rocket whose fire line passes a water gourd; level 5 keeps its Crane cells. Please confirm these three, or give the cells.
(d) When no swap hits a goal obstacle. Default: the top-most, left-most legal swap. Alternative: prefer the swap that makes the biggest special, then top-most.
(e) Does a retry show the tutorial hand again? IR-89 leaves it open. Default: yes, the same rules every attempt.

### OQ-214 · Lantern shrine needs display: size and fed look (IR-112) — CHANGED 21 Dec 2026 (second owner decision), still provisional
The 12 px pips are replaced: the real piece picture (`piece_*.png`) plus a count per needed colour, picture at least 24 px, count beside it; the row may use the shrine's cell area and, for a 1-cell shrine, a strip under it; a fed need dims or ticks. Still open: (a) dim or tick? Default: either is accepted (the owner wrote "dims or ticks"). (b) A strip under a 1-cell shrine covers the cell below for display only. Alternative: scale the picture down to 20 px for a shrine that needs 3+ colours. (c) The validator limit for how many colours fit (default: at most 4 colours on a 360 px screen).

### OQ-215 · Background: where the restored picture is seen (IR-114) — OPEN, provisional default in use
Owner decision 21 Dec 2026: decayed (30% on beige) until the world's last level (10, 20, 30, 40, 50) is won, then restored. The GDD says won levels cannot be replayed (IR-79), so no level of a restored world can ever be on screen: the restored picture shows only on the home thumbnail. Questions: (a) should the result screen of level 10, 20, 30, 40 and 50 show the restored picture as the reward? Default: no, it keeps its own screen. (b) Do story scenes (levels 20, 30, 40, 50) use the world's picture, and which state? Default: scenes keep their own art (IR-98). Alternative for (a): the level 10 / 20 / 30 / 40 / 50 win screen swaps to the restored picture.

### OQ-216 · Crane trace: where it goes (IR-115) — OPEN, provisional default in use
Default: one text line per candidate to the debug log (Godot's output window), only when `session.debug_enabled`, for Crane + Rocket and Crane + Firecracker. Alternative: also write it to a file under `reports/` or on screen over the board, and include plain Crane flights. Note for the owner: GDD row 168 is not random; the only random landing is the no-goal flight (IR-49). A landing that looks wrong on level 23 is more likely the Rocket's fixed direction: a Rocket is counted only along its own row or column, so a cell next to the most obstacles can still lose to a cell whose line holds more. The trace will show this. Level 23's file was not read for this answer.

### OQ-217 · Debug "Refill lives" and unlimited lives (IR-113) — OPEN, provisional default in use
Default: leaves any running unlimited-lives time alone. Alternative: also ends it. No GDD text covers a debug action.

### OQ-218 · Pangolins: rescued, not destroyed (answered from the GDD, no rule change)
GDD row 413 (OB07, "Mummified creature"): "Match next to it to unwrap and free the creature (the core rescue goal)"; "Freeing them is the most common level goal". So the owner is right: the obstacle is the creep wrapping; the creature is rescued, and the goal counts freed creatures. The art log (16 Dec, 17 Dec) makes the creature a pangolin and says "the pangolin now does the rolling dash" (a picture note about the booster art, not a rule). The "pangolin roller" (a freed pangolin that sweeps a row every 3 moves) is only a crew design note, `handoffs/crew-task-pangolin-roller.md` (PROPOSED, not built); the GDD has no such rule. Level numbers: the plan CSV has level 16 = pagoda shrine (OB05) and level 17 = OB07 intro; the GDD debuts OB07 at 17. No IR changes. Wording advice for UI and tests: say "freed" or "rescued", never "destroyed" or "cleared", for OB07. ANSWERED 21 Dec 2026 (owner, second round): (a) the roller is NOT part of the MVP; `handoffs/crew-task-pangolin-roller.md` is OUT OF SCOPE (no rule, no code, no tests). The freed pangolin instead says "Thank you!" / "Yay!" and rolls off the board (IR-122, presentation only). Questions for the owner: (a) [answered above] is the roller a real feature (then it needs a GDD row and a spec), or dropped? Default: dropped for the MVP. (b) Should pangolins appear on level 16? Default: no, per the plan.

## After tester feedback (not specified yet)

- Levels 15 and 18 are hard for the owner's testers: check the bot's win rates and tester feedback before any change.
- Add "How many times did you replay this level?" to the tester questionnaire.

## Player journey (spec pending from owner)

Owner design items from the 21 Dec 2026 playtest. No rules written; each needs the owner's full description first.
- Onboarding order: the story first (before the game loads), then the home screen pointing to Play. WRITTEN 21 Dec 2026 as IR-127 (and IR-107, IR-87 changed).
- Tutorials for levels 1, 4, 11 or 12 (Hoof Tap), 13, 16 (special + special) and 22. WRITTEN 21 Dec 2026 as IR-123 to IR-126 (prompts, triggers, saved list, idle lines) and the tap hint in IR-111.
- Hero booster tutorials (owner decision 21 Dec 2026, final, replaces "3 hints to start, 1 to try"): each of Hoof Tap, Tail Slam, Peach Toss and Feather Fan gives 3 stored uses when it unlocks; one is spent in its tutorial and the player must spend it to go on (the booster button is the only allowed action), leaving 2; after that, coins as before. Written as IR-116 to IR-120 and IR-78 / IR-82 / IR-90 (changed). Still pending: which level is the Hoof Tap tutorial, 11 or 12 (OQ-219); kept as one data value.
- Juice: faster, bouncier piece moves; a bigger Crane bump (IR-96); Crane chains; an Orb + Orb "wow"; a coin tally animation on the result screen.

## GDD text to update (round 13, owner only): owner playtest decisions, 21 Dec 2026

Re-checked 21 Dec 2026 after the art PR merged. Struck as now covered by the GDD: names (Lantern shrine, Fallen pillar, Legendary, Purifying Water); the Allies and goals section (pangolin bubble and roll-off, "freed" / "saved" counter, roller not in the MVP); row 98's tutorial levels (1 to 38) with written prompts and the "hint must point at the teaching move" line for levels 1, 4, 5; the idle hint after 5 s (row 489); the relaxed pop-up limit for tutorials; row 146 and the booster table for Hoof Tap's 3 free uses with a forced first move. Still not in the GDD (the spec follows the owner; the owner edits `docs/`):
1. Feel and animation, row 488 "Win finale" (IR-109): replace "each launches 0.15 s after the board settles from the last" with "the leftover moves fly from the moves counter (not the top bar) to the board and become specials for about 2 s, then fire 0.08 s apart with short effects; the whole finale is at most 6 s". Change "A Skip button shows while it plays" to "shows from the start of the finale".
2. Art › change log, 20 Dec 2026 background row (IR-114): "that world's restored picture washed out at 30%, on every level" becomes "that world's decayed picture washed out at 30%; the world's restored picture replaces it once the world's last level (10, 20, 30, 40, 50) has been won". Art › Backgrounds row ("Unchanged for now"): add which picture shows when (home thumbnail restored only when the area is complete).
3. Row 98 and the tutorial text: (a) level 4's hint is a tap on the pinned Rocket (one cell), not a two-cell swap, and level 4's prompt says "Tap the Rocket" (IR-111, OQ-222); (b) the prompts' data file `data/tutorial/prompts.json`, each shown once per player, never on a retry, never over a story scene, a touch dismisses it (IR-123 to IR-125); (c) the idle hint's three lines (IR-126).
4. Lantern shrine (OB05) display (IR-112): "each needed colour is shown as its piece picture with a count, at least 24 px; a fed need dims or ticks". Plus the light-up: "a lit Lantern shrine or paper-screen lantern glows, sparkles and fades, about 0.6 s, and never blocks the next step" (IR-121).
5. Technical design: add the debug-only "Refill lives" action (IR-113) and the Crane landing trace (IR-115).
6. Feel and animation (IR-108): add that Rockets travel along their line, Firecrackers show an explosion over their area, Cranes fly along a path, and Jade Orb combos convert at once.
7. Hero boosters, all four (owner decision 21 Dec 2026, final): the GDD now gives Hoof Tap 3 free uses "in the tutorial level only" and Tail Slam, Peach Toss and Feather Fan still "1 free use in the tutorial level only" (Booster unlocks paragraph and table, "an unused one is gone when the level is won", row 146, Save file example `"boosters": [...]`, plan CSV level 11). Replace with: "3 uses when it unlocks; one is used in its tutorial and must be used (or skipped when it cannot be done) to continue; 2 stay for the rest of the game; then 100 / 200 / 150 / 100 coins", and add the save fields `booster_uses`, `booster_tutorial_done` (IR-120) and `tutorial_seen` (IR-125), keeping `boosters`.
8. Home screen (round 12, item (h)): the thumbnail line: decayed while the area is incomplete, restored when complete (IR-107, IR-114). Also (IR-127): the level 1 comic plays at launch before the home page, the home page has a first-visit hand on Play and Kancil's lines; "the game opens on the home screen" has this one exception.
9. Allies and goals, small additions to the GDD's text (the owner's chat decision, IR-122): the two lines alternate ("Thank you!" first), the bubble lasts about 0.8 s, the pangolin rolls to the nearest side (ties to the left); the soul fragment in a cocoon has no bubble or roll (the GDD says it floats to the goal bar; the spec reads it so, OQ-224).

Remaining after the re-check: items 1 to 9 above (this is the owner's to-do list for `docs/`).

## Hero booster stored uses (21 Dec 2026): OQ-219 to OQ-221

- OQ-219 (PENDING, owner chat): which level is the Hoof Tap tutorial? GDD › Booster unlocks: "11 | Kancil's Hoof Tap". Player journey note: "Tutorials for levels … 11 or 12 (Hoof Tap)". Option A: stay 11. Option B: move to 12 (change the one data value, IR-116; the level's tutorial data and the plan CSV change with it). No rule hard-codes 11; the spec's examples say 11 until decided.
- OQ-220 (PROVISIONAL, IR-118): does a failed or quit attempt give back a stored use spent in it? GDD row 146 (old): "once actually used it stays spent even if the attempt then fails or is quit". Option A (spec today): never give back; simplest and matches the old rule. Option B: give back non-tutorial uses spent in a failed attempt (needs a per-attempt record in the save).
- OQ-221 (a) ANSWERED 21 Dec 2026 (owner, second round, IR-119): a step that cannot be done shows a small Skip link; tapping it marks the tutorial done without spending a use. (b) the order against the teaching swap stays PROVISIONAL (the booster step first). Original text follows. (PROVISIONAL, IR-119): (a) the Feather Fan refusal when no shuffle is possible (IR-101 (b), OQ-171) would leave the forced step pending with no way out; (b) a level that has both a teaching swap (IR-89) and a booster step: GDD row 98 does not say the order. Option A: the booster step first, the teaching swap hint after it (spec today); the Fan refusal keeps the step pending. Option B: if the tutorial use is refused for any reason other than a player cancel, mark the tutorial done without a use.
- Plan CSV level 11 text and tutorial data for 23, 29, 36 still say "free use": level-designer to change once the owner edits `research/` (not done by an agent).
(Item 8 of this round, the home screen thumbnail line, is above the new section: see IR-107, IR-114.)

## Tutorial prompts, welcome page, shrine and pangolin effects (21 Dec 2026, second owner decisions): OQ-222 to OQ-228 (IR-111, IR-119, IR-121 to IR-127)

### OQ-222 · Level 4 tap hint: the `tap_special` name and the move count (IR-111) — OPEN, provisional default in use
Owner: level 4's prompt says "Tap the Rocket" and tapping a special costs a move (GDD row 131). GDD row 98 now lists level 4 as a `tutorial` level ("Rocket on the water gourd") in the two-cell swap form, which differs from the tap hint. IR-89 allows only two-cell swap hints; level 4's file has `"teach": "rocket"` with cells (4,4),(5,4). Option A (default in the spec): add a new `teach` name `"tap_special"` with one cell (the pinned Rocket at (4,4)); the validator accepts it; level designer edits level 4. Option B: keep level 4's block as a swap of the two cells and change the prompt words to "Swap the Rocket..." (the owner's approved words say tap). Also: the first tap spends 1 of the 32 moves (31 left); balance-analyst must re-run level 4 (the bot must also tap). Not decided by the spec; the owner says 32 moves is fine.

### OQ-223 · Prompt details the owner has not given (IR-121, IR-124, IR-126, IR-127) — OPEN, provisional defaults in use
(a) Where each bubble points (the table in IR-124): default = the top-most, left-most obstacle of the level's new kind; level 4 `after_gourd_open` points at the spilled water. (b) Level 5 `hint`: shown the first time the idle hand shows on level 5. Alternative: at the start, like level 1's first move. (c) "The level's heroes" for idle-line speakers: default = the speakers of that level's prompts in the file, in order; none → Kancil. Alternative: the four heroes in a fixed order. (d) The home first-visit mark is set when the line shows; alternative: set when Play is pressed (a player who closes the app on the home page would then see it again). (e) The light-up split: glow 0.2 s, sparkles 0.2 s, fade 0.2 s (IR-121). (f) A touch on the board dismisses a bubble and is also played as a normal touch; alternative: the first touch only dismisses it.

### OQ-224 · Pangolin bubble and roll: numbers and fragment cocoons (IR-122) — OPEN, provisional defaults in use
Bubble 0.8 s, roll at most 1.0 s, nearest side with ties to the left; a fragment-carrying cocoon: ANSWERED by the GDD (Allies and goals: it "floats up to the goal bar"), no bubble or roll (IR-122). The roller (`handoffs/crew-task-pangolin-roller.md`) is OUT OF SCOPE (owner 21 Dec 2026), closes OQ-218 (a).

### OQ-225 · Level 7 prompt says "thin moss and thick moss", but the level has only 1-layer moss — OPEN (owner)
Level 7 (`levels/level_007.json`) places creep moss (OB03) with hp 1 on every tile (30 tiles; plan CSV row 7 says "OB03 x36"); the approved prompt says "Thin moss takes one match, thick moss takes more." The text is "final" for level 7, so the two disagree. Option A: change the words, for example "Creep moss locks the pieces under it. Match next to it to clear it." (edit the file, rule unchanged). Option B: change level 7 so some moss has 2 layers (level designer; the bot must re-run). The spec does not pick; the shipped prompt file holds the approved words until the owner decides.

### OQ-226 · Level 5: the Crane swap or a Rocket on the gourd? (IR-111, IR-124) — ANSWERED 21 Dec 2026 by the GDD (row 98 and handoff §2 / §4): level 5 teaches the Paper Crane, the hint points at the 2×2 square, and the handoff prompt is now "Match a 2×2 square to make a Paper Crane. ..."; IR-124's level 5 row follows it. The old question text follows for the record.
GDD row 98, IR-89 and `levels/level_005.json` make level 5 the Crane tutorial (`teach: "crane"`, cells (4,4),(5,4)). The approved prompt and handoff §4 say the hint points at "the special and the gourd" and the text says "Swap the Rocket along the gourd's row or column" (level 5 has a pinned Rocket at (1,5) and gourds at (2,5), (6,5)). Option A: keep the Crane swap as the hint and change the words to teach the Crane. Option B: make the hint the Rocket-and-gourd swap and drop `teach: "crane"` (the GDD's "four special pieces taught on levels 2, 3, 5 and 6" then changes). Not decided here.

### OQ-227 · Levels 41 to 50: planned, not built (owner question, 21 Dec 2026) — ANSWERED, one note
Yes, they are planned: `research/match-villains/levels_1_100_plan.csv` has rows for 41 to 50 (for example 41 = OB12 intro, 50 = chapter 2 finale), and CLAUDE.md's milestone table says "Week 18: Levels 31–50; Rat restored at 50 in a full playthrough". Level files for 41 to 50 are not built yet (`levels/` ends before them). Nothing for the owner to decide; the level-designer builds them in the week 16 to 18 blocks.

### OQ-228 · The GDD file on this branch did not contain the art PR's text — ANSWERED 21 Dec 2026: the art PR is merged, the spec was re-checked against it (round 13 rewritten). Old text for the record:
The owner says the GDD was updated in the last art PR (names, row 98, Hoof Tap 3 free uses, Legendary, Fallen pillar, "Allies and goals"). In `docs/gdd/zodiac-forest-gdd-final.md` on `wire/story-beats` those are mostly missing: row 98 is the old text; row 146 says one free use; no "Allies and goals" section or "Fallen pillar" exists; only the Art change log has "Legendary!" and a 21 Dec line about 3 free Hoof Taps. A branch `art/gdd-allies-and-tutorials` exists in the git folder and is probably where the text is. The spec cites the owner's decisions, not the missing GDD text. Please merge that branch (the owner merges `docs/`), then ask me to re-check round 13 and strike what it covers.

### OQ-229 · Level 16 scene: where exactly "after the win" plays, and the intro sentence that omits it (IR-87, IR-98) — OPEN, provisional default in use
GDD › Story › Story beats, row 16: "A sleeping pangolin lies wrapped in creep goo... | Story scene (after the win)". The intro sentence above the table: "Levels 1 and 15: ... before Play... Levels 17, 20, 30, 35, 40 and 45: right after Play... Finales 25 and 50: after the level is won, on the board, after the win finale and before the win result screen". It names no slot for 16. The handoff (§ 23) says only "It plays after level 16 is won."
Spec default (PROVISIONAL): level 16 follows the finales' slot: win finale, then the scene on the board, then the result screen (2 screens after the win); a failed attempt never plays it; marked seen when it starts.
- Option A: the finales' slot as above (current default).
- Option B: after the result screen, when the player taps Next or returns to the map (3 screens after the win, which breaks the "at most 2 screens after a win" fairness rule unless that rule is relaxed).
Owner decides. If A, the GDD intro sentence should add 16 to the finales' list; I may not edit the GDD.

### OQ-230 · Juice pass: the numbers (IR-128 to IR-134) — OPEN, provisional defaults in use
GDD says: Feel and animation gives swap 0.15 s (invalid bounce 0.2 s), match clear 0.12 s and "full animations"; nothing about combo times, fall length, landing squash, stagger, trails, debris or the coin tally. The numbers come from the owner's targets and two reference videos. Defaults: combo at most 3.0 s with fire starts at most 0.10 s apart; Orb + Orb 0.8 to 3.0 s as an outward wave; fall 0.25 to 0.35 s, ease-in, small squash, step gap at most 0.05 s; Crane flight 0.40 to 0.80 s with a trail of at least 0.15 s; debris lives 0.4 to 0.8 s; coin tally at most 1.2 s.
- Option A: keep these numbers (current default).
- Option B: write only the caps (3.0 s, 1.0 s, 1.2 s) and leave the rest to the art pass.
The video's pop (0.15 s) differs from the GDD (0.12 s): the GDD is kept. Owner decides.

### OQ-231 · Does Skip also work on combos? (IR-128) — ANSWERED (owner, 22 Dec 2026, round 4; Human decision): yes, and beyond combos (IR-154)
Answer: the owner asked for "a Skip button for ANY effect longer than 1.5 s; extends IR-128 beyond combos", so Skip on combos is confirmed (option A) and extended to every plan longer than 1.5 s (IR-154). Still open (OQ-243 (g)): does a combo shorter than 1.5 s also show Skip (IR-128 says yes, kept), and what a tap on the board does while Skip shows. Original question follows.
GDD says: Feel and animation › Win finale: "A **Skip** button shows while it plays". It names no Skip for combos. The owner's target says "3 s or less, with the Skip button".
- Option A (default): a Skip button during any combo; it jumps to the finished board with the same result.
- Option B: no Skip on combos; the 3.0 s cap of IR-128 alone keeps them short.
Owner decides. Under A, what a tap on the board does while Skip shows is also open (default: only the Skip button reacts).

### OQ-232 · Cranes drawn at the same time against "Cranes fly one at a time" (IR-132, IR-128) — ANSWERED (owner, 21 Dec 2026; Human decision); CHANGED 23 Dec 2026 (owner round 8): the overlap decision stands, but its "target 3 s / hard max 5 s" numbers are REPLACED by IR-171 (3.0 s per move, 0.4 s per chain step)
GDD says: Combos (Crane + Crane, Jade Orb + Crane) describe Cranes flying "one at a time" (IR-94 reads this as the order of targets and results). The owner's juice target wanted several Cranes in the air together, each with a trail.
- Option A: "one at a time" means only the logic order and results; the pictures overlap.
- Option B: keep real one-at-a-time flights and shorten each so that a 3-Crane combo fits 3.0 s.
Decision: Owner decision, 21 Dec 2026 (relayed by the producer): neither A nor B as written. Cranes still fly one at a time in order, sped up: crane 1 takes off, then crane 2, then crane 3, each launch about 0.10 s after the previous, each to its own distinct target. Flights may be in the air together because the launches are staggered. Target 3.0 s, hard max 5.0 s. The logic order is unchanged. Now in IR-94 (presentation note), IR-108, IR-128 and IR-132. The GDD wording "one at a time" can stay: launches are sequential. Follow-up on "distinct target": OQ-234.

### OQ-234 · "Each Crane to its own distinct target" against the logic's targeting (IR-132, IR-49, IR-94) — OPEN, provisional default in use
Owner (OQ-232, 21 Dec 2026): "each to its own distinct target". GDD / spec: each Crane picks its target by IR-49 when its turn comes, on the board as it stands then. With one goal cell left (for example one bramble with 3 layers) every Crane must aim at the same cell, and IR-94 has a test where 3 converted Cranes land on the same bramble.
- Option A (default): "distinct" is about the pictures: every flight has its own take-off cell, its own path and trail; the logic targets stay as IR-49 picks them, so two Cranes may land on the same cell, as now.
- Option B: change the logic so that a Crane never aims at a cell an earlier Crane of the same move already aimed at (when other targets exist). This changes IR-49, IR-94, IR-27 and the bot, and needs a fallback when no other target exists.
Owner decides. The owner also said "keep logic order unchanged", which fits A.

### OQ-235 · Playtest round 2: three small readings (IR-136, IR-137, IR-138) — OPEN, provisional defaults in use
(a) Flap count (IR-136). Owner: "wings alternate open/closed several times per second, e.g. at least 6 flaps per second". Does one flap mean a full open-closed-open cycle, or each open-to-closed change?
- Option A (default): one flap = one full cycle, so at least 6 cycles per second.
- Option B: one flap = one change, so at least 6 changes (3 cycles) per second.
(b) Orb + Crane (IR-137). Owner said "orb" but described Crane + Firecracker. GDD › Combos: Crane + Jade Orb "carries nothing" (the Orb and the swapped Crane are used up, the most common colour turns into Cranes). So there is no carried special to draw, and IR-137 covers only Rocket and Firecracker carried by a Crane.
- Option A (default): Orb + Crane needs no carried picture; its converted Cranes fly as IR-132 says.
- Option B: the owner wants a visible Orb effect (for example a short Orb glow on each converted Crane) before it flies. That is a new presentation rule; say what it looks like.
Also provisional in IR-137: the gap between the landing's end and the carried fire's start is at most 0.10 s (no dead pause). Owner can change the number.
(c) Reset replays the comic (IR-138). GDD › Story: the level 1 comic plays "before the board"; IR-127 says it plays on a launch where it is unseen. Owner wants the reset to "restart from the welcome page and level 1 comic".
- Option A (default): after the confirmed reset the app goes straight to the comic, then the home page, without closing the app.
- Option B: the reset clears the marks and the player must close and reopen the app to see the comic.

### OQ-233 · A more likely Crane bump (owner wish, 21 Dec 2026) — ANSWERED in part 22 Dec 2026 by OQ-244 (the bump is now a pulled swap for every special, IR-155 to IR-160; wider triggers such as a fall or a match-made Crane are still NOT added)
GDD says: rows 137 to 143: a bump happens when a player's swap leaves a Crane touching another Crane, no swipe-strength dependence; row 166 (13 Dec 2026): on hold, "revisit with the animation work. Intent: a bump should keep its multiplying effect on the 3-Crane flight of Crane + Crane". The owner asked for a "more likely Crane bump". That is a game rule, so the juice pass does not touch it and no IR changes it.
- Option A: leave rows 137 to 143 as they are.
- Option B: widen the trigger in named ways (for example a Crane made by a match, or a fall landing next to a Crane, also bumps); this changes rows 138 and 143 and the bot; the owner says which cases.
Owner decides. The Crane bump is never cut (CLAUDE.md).
See also OQ-244 (22 Dec 2026): the owner now wants the bump to depend on how far the player pulls; proposal only.

## Playtest round 3 (22 Dec 2026): OQ-236 to OQ-242

### OQ-236 · Bounce numbers (IR-145 to IR-148) — ANSWERED 22 Dec 2026 (owner, round 4 and round 5; Human decision): (a) pop height stays 120% (round 5); (b), (c), (d) answered in round 4
Round 5 (22 Dec 2026): (a) answered, option A: pop height stays at the GDD's 120% (IR-146 unchanged in its numbers).
Round 4 answers: (b) one landing bounce, drawn as a 6% overshoot that settles in 0.12 s (IR-147); (c) swap = 0.12 s with a back ease-out, small overshoot, the 10% stays (IR-145); (d) column stagger 0.02 s (neither the GDD's 0.03 s nor the build's 0.01 s), capped at a 0.05 s offset by IR-130 (clash: OQ-243 (c)). Landing squash is now 12% (1.12, 0.88), not the GDD's 10%. (a) Pop height: the owner's item 5 names no pop number, so IR-146 stays at the GDD's 120% until the owner says otherwise. The GDD differences are in "GDD text to update (round 14)".
GDD says: Feel and animation › "Swap | 0.15 s, ease-out"; "Match clear | Pop to 120%, gone in 0.12 s"; "Fall | Accelerating, columns staggered 0.03 s; land with 10% squash and one small bounce". The owner's note G asks for: swap overshoot 8 to 12%, pop up to about 1.15, falls with 1 to 2 small bounces. The build today has a plain ease-out swap, a 0.01 s column stagger, a squash of 0.88 and no bounce.
(a) Pop height. Option A (default): keep the GDD's 120%. Option B: use 115%, and the owner edits the GDD row.
(b) Number of landing bounces. Option A (default): one, as the GDD says. Option B: a second tiny bounce on falls of 4 cells or more.
(c) Swap overshoot of 10% (inside 8 to 12%): Option A (default) keep; Option B pick another figure.
(d) **CLOSED 30 Dec 2026: stagger removed by owner decision (no stagger at all; GDD edit pending by owner).** Column stagger. The GDD says 0.03 s and the code uses 0.01 s. Option A (default): follow the GDD, 0.03 s, capped at 0.05 s (IR-130). Option B: keep 0.01 s and the owner edits the GDD.
Owner decides.

### OQ-237 · Orb projectiles, converted specials and the Rocket + Firecracker spin (IR-139, IR-140, IR-141) — ANSWERED 22 Dec 2026 (owner, rounds 4 and 5; Human decision): (a) conversion cap raised to 0.60 s (round 5, OQ-243 (a)); (b), (d) round 4; (c) round 5: Firecrackers and Cranes use the Rockets' pop-in
Round 5 (22 Dec 2026): (c) answered, option A: converted Firecrackers and converted Cranes use the same 0.3 s pop-in as Rockets (IR-140). (a): the conversion cap is now about 0.60 s (IR-108, IR-128, IR-139, IR-140).
Round 4 answers: (a) flights are 0.25 s (owner), so the conversion window keeps its 0.30 s cap only with launches spread over at most 0.05 s, and the converted special's 0.3 s pop-in follows it: see OQ-243 (a), which keeps the cap and lists the clash; (b) one projectile per cleared cell, each 0.25 s (option A, IR-139); (c) the owner names Rockets only for the pop-in and waiting, so Firecrackers and Cranes keep the same behaviour as PROVISIONAL: still open; (d) 3 rocket lines per direction, 6 in all, launched together, 0.35 s to the edge (option A, IR-141).
GDD says: Feel and animation: "full animations"; Combos: Jade Orb + special converts at once and fires "one at a time"; Rocket + Firecracker "3-wide row and 3-wide column". It gives no projectile look, no timing for them, and no spin. IR-108 and IR-128 cap the Orb conversion at 0.30 s, while the owner's note A says projectiles of "about 0.1 to 0.3 s, staggered".
(a) Timing in a conversion combo. Option A (default): flights 0.10 to 0.20 s, launches spread over at most 0.10 s, so all land within 0.30 s (keeps IR-108 and IR-128). Option B: flights up to 0.30 s and the conversion window grows to about 0.50 s; the combo cap of 3.0 s still holds; the owner relaxes IR-108's 0.30 s.
(b) Orb + Orb: Option A (default) one projectile per cleared cell on the ring timing (up to 80 projectiles, drawn cheaply). Option B: one projectile per ring of cells, not per cell (the owner said "each target").
(c) Orb + Crane's converted Cranes also wait visible on their slots (IR-140, flagged as an extension of the owner's notes B and C, which name Rockets and Firecrackers only). Option A (default): yes. Option B: Rockets and Firecrackers only.
(d) Rocket + Firecracker lines. The owner said "3 vertical and 3 horizontal, i.e. 3 or 6 lines"; the GDD's 3-wide row and 3-wide column is 3 rows and 3 columns = 6 beams in the middle of the board (IR-141). Option A (default): 6 beams (5 at an edge, 4 in a corner). Option B: one thick beam per direction, 2 in all.
Owner decides.

### OQ-238 · Crane wing art and the hop of a hit special (IR-142, IR-143) — OPEN, needs art, provisional defaults in use
GDD says: Feel and animation: "full animations"; Rules clarifications row 04: a special hit by another special "fires too (a chain)... lifted off the board". Nothing about a hop, and no art for an open-wing Crane exists in `assets/board/` (only `special_crane.png`, wings folded; `art/source/board/` holds the 1024 px sources of the same closed Crane). `handoffs/art-juice-handoff.md` lists an open-wing Crane (`crane_fly`) as a request on the next sheet. The IR-136 build flaps by squashing and tilting one picture, which the owner could not see.
- Option A (default): IR-143 needs the open-wing picture; until it exists, the squash fallback stays and the rule is not met. The artist makes `crane_fly` first.
- Option B: draw the open wings with code (two wing shapes added to the closed Crane), no new art.
The hop height and size (0.3 cell, 115%, 0.12 s) are provisional numbers for the owner to change.

### OQ-239 · Is the Crane bump finished, and what holds it? (IR-144, IR-96, OQ-166, OQ-178, OQ-233) — SUPERSEDED 22 Dec 2026 by OQ-244 (pull to bump: IR-155 to IR-160; IR-96 RETIRED; IR-144 is now one knock; (b) is OQ-246)
GDD says: rows 137 to 143 define the bump; row 166 (13 Dec 2026): "On hold: rows 137–144 stay as they are; revisit with the animation work. Intent: a bump should keep its multiplying effect on the 3-Crane flight of Crane + Crane."
Status read from the code and tests (22 Dec 2026): the bump LOGIC is built and live (`src/match/crane_bump.gd`, called from `match_resolver.gd`; `tests/match_resolver/test_crane_bump_ir96.gd` passes for every case except one). The bump PICTURE is not built: the plan turns each `crane_bump` event into a plain 0.15 s pause (`CRANE_BUMP`); there is no knock, hop or sideways move. The one thing truly on hold is the case "Crane + Crane next to a third Crane" (OQ-178), which is the only test marked `pending`.
Owner decides two separate things:
(a) The knock picture (IR-144). Option A (default): build it now for every swap except Crane + Crane; it needs no logic decision. Option B: wait until (b) is answered.
(b) Crane + Crane next to a third Crane (OQ-178). Option A: the bump is read from the dragged Crane's cell after the swap and the third Crane flies after the 3 combo Cranes. Option B: a Crane + Crane swap does not bump.
(c) OQ-233 (a more likely bump) is still open and is a game rule.

### OQ-240 · Level 1 hint hand: who is the mover, and the start prompt's bramble pointer (IR-149, IR-124, IR-111) — ANSWERED 22 Dec 2026 (owner, rounds 4 and 5; Human decision): (a) level 1 round 4; (b) round 5: no bramble pointer at the start, it moves to `1.after_first_match`
Round 5 (22 Dec 2026): (b) answered: at level start only the peach swap hint (IR-149) shows; the bramble pointer moves to `1.after_first_match` (IR-124), whose bubble text already exists in `data/tutorial/prompts.json` (no new key, no new text). Small reading for the owner, not blocking: the `1.start` bubble (Red Panda, text about brambles) still shows, with no pointer, and the swap hand runs from the first input without waiting for that bubble to be dismissed.
Round 4: level 1's hand is on the peach (3,5) and the loop is the peach and the fan (2,5) sliding past each other in 0.35 s, a pause of 0.8 s, repeat (IR-149); this matches `hint_cells` [[2,5],[3,5]] and the board (the swap makes red at (0,5), (1,5), (2,5)). For other levels the "piece that forms the match is the mover" default stays. (b) the `1.start` bramble pointer is not mentioned: still open.
GDD says: Rules clarifications › row 98 (tutorial hints); the level file has `hint_cells` [[2,5],[3,5]]. IR-124 says the level 1 `start` prompt points at the top-most, left-most bramble. The owner sees the hand on a bramble at the bottom-left.
(a) The mover. Option A (default): the piece that forms the match is the mover; with a tie, the right or lower piece (so the hand drags the peach left onto the fan). Option B: the first listed `hint_cells` cell is always the mover (the level designer controls it; level 1's list would be reversed to [[3,5],[2,5]]).
(b) The `1.start` bramble pointer. Option A (default): keep the hand on a bramble for `1.start` only (IR-124, a prompt, not a hint), and never use the bramble for the hint. Option B: `1.start` points at nothing; only `1.first_move` shows the hand on the swap.
Whether the bramble hand the owner saw came from `1.start` or from a wrong hint position is for the engineer to check (IR-149 test: the fingertip is inside one of the two hint cells during the drag).
Owner decides.

### OQ-241 · Kancil clearance number (IR-150) — ANSWERED 22 Dec 2026 (owner, round 4; Human decision): 4% of the viewport height, on phone and iPad sizes, replaces the 6 px
Answer: every hero sprite's feet sit at least 4% of the screen height above the dialogue box's top edge, in story scenes, the home page and prompt bubbles (IR-150). Two small things left for the owner, not blocking: (i) the exact phone and iPad sizes for the tests (spec default: 390×844, 360×800, 820×1180, 768×1024); (ii) raising a tall sprite by 4% may push its head off the top of the screen in a scene: the spec only fixes the feet gap, so the engineer reports any head that is cut off. Round 5 (22 Dec 2026, owner): a cut-off head is fine; the engineer reports it, no rule changes. Original text follows.
Owner: "a small gap, e.g. 6 px or more". Option A (default): 6 px at the base layout, measured from the portrait's lowest opaque pixel to the panel's inner top edge. Option B: another number (8 or 10 px), or measured from the panel's outer border. Owner decides.

### OQ-242 · Level 4 prompt wording and the home page's MVP rows (note J, note K) — OPEN, notes for the owner; no build
(a) Level 4 text (owner edit of 22 Dec 2026, in `data/tutorial/prompts.json`): "Look, water gourds! Only a special can break it. Tap the rocket to break it." IR-123 now quotes it. Three small things for the owner, not blocking: "gourds" is plural but "it" is singular; GDD › Allies and goals › Names writes the piece as "Bamboo Rocket" (IR-123 keeps player-visible names as the GDD writes them), and the new text has a lower-case "rocket"; `handoffs/tutorial-and-welcome-scripts.md` §2 still holds the old line (the owner edits `handoffs/`). Option A: leave as written. Option B: "Look, a water gourd! Only a special can break it. Tap the Rocket to break it." (the old text).
ANSWERED 22 Dec 2026 (owner, round 4, item 9; Human decision): the owner restated the text verbatim, "Look, water gourds! Only a special can break it. Tap the rocket to break it.", so option A: leave as written. It is already in IR-123 and `data/tutorial/prompts.json`; nothing changes.
(b) The home page's "Levels won" and area rows are MVP-only (owner, 22 Dec 2026) and need rework for the real release and the masterplan. No rule written and nothing to build: IR-107 and IR-127 still describe the MVP home page. When the owner decides the release home page, the rules-keeper updates IR-107.
TODO for the real release (owner, 22 Dec 2026, round 4, item 1): "Levels won" and the level count on the home page are MVP-only and are left as they are; rework them for the real release. No rule, nothing to build now.

### OQ-243 · Round 4: clashes with the caps and small readings (IR-139 to IR-154) — (a) and (b) ANSWERED 22 Dec 2026 (owner, round 5; Human decision); (c) to (j) still open, provisional defaults in use
Round 5 (22 Dec 2026): (a) answered, option B: the Orb conversion cap rises from 0.30 s to about 0.60 s, counted from the swap to the last converted special fully drawn; the 3.0 s combo target and the 5.0 s maximum stay (IR-108, IR-128, IR-139, IR-140). (b) answered, option B: the Crane's take-off waits for the full hop (0.20 s) and flap (0.15 s) and then the 0.5 s arc; set-off take-offs may come more than 0.10 s apart; if that pushes a combo past 3.0 s, gaps elsewhere shrink first, never over 5.0 s (IR-151 (6)). (h) and (i) are closed too: pop height stays 120% (OQ-236 (a)); converted Firecrackers and Cranes use the Rockets' pop-in (OQ-237 (c)). The options below are kept as written for the record.
GDD says: Feel and animation: swap 0.15 s, "full animations", a Skip only on the win finale. IR-108 and IR-128 (spec, from the owner's 21 Dec targets) cap the Orb conversion at 0.30 s, combos at 3.0 s (hard maximum 5.0 s), fire gaps at 0.10 s; IR-130 caps a plain 3-match at 1.0 s and the column offset at 0.05 s. The owner's round 4 numbers meet those caps like this (the owner said: keep the caps, say so when a number cannot fit):
(a) Orb conversion 0.30 s against the 0.25 s ball plus the 0.3 s pop-in (IR-139, IR-140). A ball that flies 0.25 s fits the 0.30 s window only if all launches are within 0.05 s; the pop-in of 0.3 s after each landing does not fit if "conversion" is read as "until the special is fully drawn" (0.55 to 0.60 s). Also the 0.08 s take-off gap fits the 3.0 s combo cap only up to about 25 converted pieces (0.30 + 0.30 + 25 × 0.08 + about 0.40 = 3.0 s); with more, the gaps shrink and nothing is dropped.
- Option A (spec default, the cap is kept): the 0.30 s counts from the swap to the last ball's landing; the pop-in follows and counts only in the 3.0 s total; with a very large count the 0.08 s gap shrinks.
- Option B: the owner raises the conversion cap to about 0.60 s (IR-108 and IR-128 then say so); the 3.0 s cap stays.
(b) Crane reaction (hop 0.2 s and one flap, about 0.35 s, IR-151) against take-offs at most 0.10 s apart. If the Crane's list turn comes less than 0.35 s after the blast reaches it, there is not enough time.
- Option A (default, caps kept): the hop and flap are played faster to end at the Crane's turn; in the extreme case they are hard to see.
- Option B: the take-off waits for the whole reaction; a chain of set-off Cranes can then pass the 0.10 s gap, the 3.0 s target holds by shrinking other gaps, and the 5.0 s maximum is the limit.
The flap time (0.15 s) is not in the owner's note: PROVISIONAL.
(c) **ANSWERED 30 Dec 2026 (owner, chat; Human): the column stagger is REMOVED for good; columns start together when ready, so the 0.05 s cap has nothing to cap (IR-130, IR-147, IR-153, IR-166, IR-224 updated). GDD edit pending by owner.** Original: Column stagger 0.02 s per column (IR-147) against the 0.05 s offset cap of IR-130: four or more falling columns would start more than 0.05 s apart (up to 0.16 s for nine).
- Option A (default): the offset is 0.02 s × the column's place, at most 0.05 s.
- Option B: lift the cap to 0.16 s; a plain 3-match is still about 0.9 s at worst, inside 1.0 s.
(d) Landing squash "(1.12, 0.88) for 0.06 s, then back in 0.1 s". Option A (default): it takes 0.06 s to reach the squash, then 0.10 s back (0.16 s). Option B: the squash is instant, holds 0.06 s, then 0.10 s back (also 0.16 s). Same length, different look.
(e) Where a hit Crane waits (IR-151 against IR-142). The owner says "hop up 12 px and back". Option A (default): back means back to its cell, it waits there, not lifted (IR-142's lifted hover stays for Rockets, Firecrackers and Orbs only). Option B: it returns to the lifted waiting height of IR-142.
(f) Crane landing thud (IR-152): "the target cell and its 4 neighbours push outward 6 px" but the target cell has no outward direction. Option A (default): only the 4 neighbours move. Option B: the target cell's picture also shows something small (for example a 6 px dip and back); say what. Also: the GDD has no reduce-motion or screen-shake setting, so none is written; if the owner wants one, it is a new rule.
(g) Skip (IR-154). Option A (default): the whole plan of one player action decides, and the button shows from the start of a plan longer than 1.5 s (like the finale); combos keep Skip even under 1.5 s. Option B: it shows only after 1.5 s of playing; or "effect" means one single effect (one flight or blast), which would rarely pass 1.5 s. Board taps while Skip shows: as OQ-231 (default: only the Skip button reacts).
(h) Pop height: the owner's item 5 gives no pop number (see OQ-236 (a)); IR-146 stays at 120%.
(i) Orb + Crane's converted Cranes and converted Firecrackers use the same 0.3 s pop-in as Rockets (the owner names Rockets): see OQ-237 (c).
(j) Level 1 hint loop (IR-149): "slide 0.35 s, pause 0.8 s". Option A (default): the pause is after the slide, holding the swapped result with the hand on the mover, then reset. Option B: the pause is before the slide (the hand rests on the peach, pieces at their start places), then the slide, then an instant reset.
Owner decides.

### OQ-244 · "Pull to bump": the bump depends on how far the player drags, for all specials (owner, 22 Dec 2026) — ANSWERED 22 Dec 2026 (owner, Human decision): (a) Design A plus "ONE extra Crane"; (b) to (g) by the proposal's defaults, all PROVISIONAL; rules IR-155 to IR-160, IR-96 RETIRED (IR-144, OQ-166, OQ-178, OQ-233)
**Sub-answers (22 Dec 2026).** (a) ANSWERED, Design A: drag distance in cells; below 0.5 snap back, 0.5 to under 1.0 soft swap, 1.0 or more bumps; all specials side by side; short drag = the special works alone, neighbours untouched; a bump into a neighbouring special sets it off. CHANGED by the owner's own words: "Crane + Crane is special: you get ONE extra Crane regardless how many Cranes are in the chain, just like a Crane + Crane special": the Newton's cradle carry is gone (IR-158). (b) ANSWERED (default, PROVISIONAL): only Cranes chain, and now only one extra. (c) ANSWERED (default, PROVISIONAL): a special inside a blast line still fires as today; the bump only reaches neighbours touching the moved piece. (d) ANSWERED (default, PROVISIONAL): Jade Orb is immune to bumps. (e) ANSWERED: the level bot always plays soft; balance-analyst re-runs if that ever changes (IR-160). (f) ANSWERED (default, PROVISIONAL): no tutorial or idle hint for the bump. (g) ANSWERED: the input rule is approved (IR-155, IR-156), numbers PROVISIONAL until playtests. Follow-up questions: OQ-245, OQ-246, OQ-247. GDD rows to change: "GDD text to update (round 15)" below.
Original question (kept):
Full write-up for the owner: `handoffs/crane-bump-proposal.md`.
Owner said (22 Dec 2026): the bump "depends on the extent of how far the user pulls the crane"; it applies to all specials side by side; without the pull a special works alone (a Rocket with a Firecracker below it fires and the Firecracker stays untouched); if it bumps into the Firecracker, Crane or Orb "then it accidentally sets it off".
GDD says: row 137 "No swipe-strength dependence. Cranes only: Rockets, Firecrackers and Jade Orbs do not bump"; row 138 "Only the player's swap"; row 131 and Core gameplay "Specials fire when swapped, tapped (tap costs a move) or hit by another special"; row 166 on hold. These clash with the owner's new words, so the owner must approve a change.
(a) Design. Option A (recommended in the proposal): drag distance in cells; below 0.5 snaps back, 0.5 to T soft swap, T (1.0) or more bumps; applies to all specials; Cranes keep the carry-on chain. Option B: same, but a bump sets off only the one neighbour in the drag direction (no chain). Option C: flick speed instead of distance (not recommended). The threshold T, and whether 0.5 is today's swap cut-off, are open.
(b) Does the bump reach beyond Cranes with a chain (a bumped Rocket or Firecracker bumping its own neighbours), or only Cranes chain? Option A: only Cranes chain. Option B: nothing chains, one step only.
(c) Reading of "hit by another special". Option A: a special inside a blast line still fires as today; the bump is only for neighbours outside the blast, touching the moved piece (the owner's Rocket and Firecracker example). Option B: neighbours are never set off by a blast either, unless bumped (changes row 131; large change to all combos).
(d) Jade Orb bumped by a special (an Orb has no colour to clear). Option A: the Orb is immune to bumps. Option B: a bump acts like a tap on the Orb does today.
(e) Bot (row 143, `tools/level_bot`). Option A: each move gets a bump strength; the bot bumps with a fixed chance per swap (the owner or playtests set it) and the report says which. Option B: the bot always plays soft; win rates then no longer include bumps.
(f) Teaching. Option A: still no tutorial (row 143), players find it. Option B: one hint in a late level; needs a new tutorial rule.
(g) Input check. The tension feel (piece stretches, neighbour glows when armed, cancel by dragging back) and phone and iPad drag recognition need a separate input rule; the numbers (0.5, 1.0, glow) are PROVISIONAL until playtests.
Cross-references: OQ-178 (Crane + Crane next to a third Crane) and OQ-233 (a more likely bump) are answered in part by this; they are not changed. Owner decides. The Crane bump is never cut (CLAUDE.md).

### OQ-245 · Which ONE extra Crane is set off when several Cranes touch the landing cell? (IR-158) — OPEN, provisional default in use (22 Dec 2026)
GDD says: row 139 (carry reaches the whole connected group; to be replaced) and row 141 (flights in the shared waiting list's order, row 04: lowest, then left-most). Owner (22 Dec 2026): a bump sets off exactly ONE extra Crane however many touch or chain. Not said: which one.
- Option A (default): the touching Crane straight ahead in the drag direction; if there is none, the first touching Crane in the waiting-list order (lowest, then left-most).
- Option B: always the first touching Crane in the waiting-list order (lowest, then left-most), ignoring the drag direction.
- Option C: the one the player sees armed: the player's finger direction decides, with a glow on only that one (same as A but the glow is shown on one Crane).
Not blocking. Test hook: IR-158 tests 1, 3, 4.

### OQ-246 · Does a Crane + Crane swap (3 flights) also bump a touching third Crane for one more? (IR-159, OQ-178) — OPEN, provisional default in use (22 Dec 2026)
GDD says: row 160 (Crane + Crane: 3 flights, each its own special, one after another); row 142 (every accepted Crane swap bumps, combos included); row 166 (on hold; "a bump should keep its multiplying effect on the 3-Crane flight"). OQ-178 left it open.
- Option A (default): yes, only when the pull is 1.0 cell or more; one extra Crane, 4 flights in all, read from the dragged Crane's cell after the swap; the 4th Crane is its own special and picks its own target by IR-49.
- Option B: no, a Crane + Crane swap never bumps; always exactly 3 flights.
- Option C: yes, and the extra Crane also joins the combo's "different target" leave-out (a 4th different target when one is left).
Resolves OQ-178 by default only; the owner still confirms. Test hook: IR-159 tests 1 to 4.

### OQ-247 · Small readings made while writing the pull-to-bump rules (IR-155 to IR-160) — OPEN, provisional defaults in use (22 Dec 2026)
(a) Input numbers. The proposal assumed 0.5 cell is today's swap cut-off and did not know the tap tolerance. Option A (default): 0.5 and 1.0 as written; the input layer's current numbers are read from the code by the engineer and any difference is reported back, not changed silently; a touch that lifts within the existing tap tolerance stays a tap (IR-02). Option B: the owner sets the numbers after the first playtests (needed anyway, OQ-244 (g)).
(b) Several non-Crane specials touching the landing cell. The owner said ONE extra Crane; Design A sets off every special touching the landing cell. Option A (default): every touching Rocket and Firecracker is set off, plus at most one Crane. Option B: a bump sets off exactly one special in total (a Rocket or a Firecracker or a Crane).
(c) Which pieces can bump and Orb + Orb. Option A (default): the dragged piece bumps if it is any special, including a Jade Orb pulled next to other specials; the exception is Jade Orb + Jade Orb, which never bumps (IR-26 clears every other special without firing it). Option B: Jade Orbs never bump either (only Rockets, Firecrackers, Cranes).
(d) The dragged piece is the only bumper. IR-96 let either swapped Crane bump (both drag directions gave the same result). Option A (default): only the piece the player pulls bumps, so drag direction now matters. Option B: both swapped specials bump, each from its own cell after the swap.
(e) When a bump is decided. Option A (default): from `d` at the moment of lift-off; easing back under 1.0 cancels it. Option B: the furthest `d` reached in the last stretch of the drag (the proposal's wording), which makes a bump harder to cancel by accident.
(f) A bumped Rocket or Firecracker uses the Crane's knock-and-hop picture (IR-144) with no 0.35 s reaction. Option A (default). Option B: no hop for non-Crane specials, only a glow.
(g) The proposal's example coordinates ("Rocket at (4,4), Firecracker at (5,4) below it, plain at (4,5)", then "right") do not touch after the drag; the spec's IR-157 test 1 uses a Firecracker below the landing cell instead. Owner: confirm that is the example you meant.
Not blocking.

### OQ-248 · Where the tutorial prompt band goes, and the small-phone limits (IR-161) — OPEN, provisional default in use (22 Dec 2026)
Owner said: the bubble should sit further outside the board; the GDD names no screen position (Rules clarifications row 98 gives only the prompt's trigger and text).
(a) Band position. Option A (default): the band between the board's bottom edge and the booster row (on levels 1 to 10, down to the bottom safe edge). Option B: above the board, under the goal counter.
(b) Small-phone limits. When the band is too short (for example 360x800), the layout shrinks the board, then the text. Option A (default): the engineer picks the least text size and the largest board shrink that keep all cells tappable (IR-02) and reports the numbers for the owner to approve. Option B: the owner gives the numbers now (a least text size and a most board shrink).
(c) Tail. Option A (default): the tail may reach into the board as a thin pointer (at most 0.25 cell wide, under the hint hand). Option B: the tail stops at the board's edge; only the hint hand points into the board.
Not blocking; the rule IR-161 holds for either choice of (a).
Update 22 Dec 2026 (owner, "relax banner rule"; Human decision): this settles part of (a) and (b). (a) stays A, and the band's lower limit is now the bottom safe edge on every level; it stops at the booster row's top only in the booster-needed state (unlock levels 11/23/29/36 while the IR-119 step is pending, a prompt pointing at a booster, a booster armed or its pop-up open). (b) The board is not shrunk for the booster row any more (scale 1.0 on level 12); shrink applies only in the booster-needed state or if the full band is still too short. STILL OPEN: the least text size and most board shrink numbers in (b), and (c) the tail.

## GDD text to update (round 15, owner only): the pull-to-bump decision, 22 Dec 2026 (OQ-244, OQ-245 to OQ-247)

The GDD still says the old bump rules. The owner edits `docs/`; agents do not. Rows and places to change (IR-155 to IR-160):
1. Core gameplay › Special pieces › Paper Crane (line 166): "Bumps other Cranes: a swap that leaves a Crane touching another Crane sets that Crane off too" becomes: a special pulled a full cell or more sets off the touching Rocket, Firecracker and (one) Crane.
2. Core gameplay › paragraph after the Combos table (line 185): replace "Cranes also bump each other … carries on to every …", "there is no swipe strength to get right", "Only Cranes bump" by the pull-to-bump text; keep "not taught, the idle hint does not show it".
3. Rules clarifications row 137: drop "No swipe-strength dependence" and "Cranes only"; the bump needs a pull of 1.0 cell or more (0.5 swap cut-off; PROVISIONAL numbers).
4. Row 138: unchanged in meaning (only the player's swap; add "and not a soft swap").
5. Row 139: replace by "a bump sets off exactly ONE extra Crane, however many Cranes touch or chain" (and which one, OQ-245).
6. Row 140: unchanged (match first, then bump).
7. Row 141: flight order stays the waiting-list order; the example "Crane 3, Crane 1, Crane 2" goes (only two flights now: Crane 3, then Crane 2).
8. Row 142: "every accepted Crane swap bumps, combos included" becomes "a combo swap pulled a full cell or more bumps too; Crane + Crane then gives 4 flights" (OQ-246).
9. Row 143: the bot always plays soft swaps; no tutorial and no idle hint (OQ-244 (e), (f)).
10. Row 144: unchanged (a covered special is not bumped); add "and a Jade Orb is never bumped".
11. Row 131 and row 18: "or hit by another special (a Crane also by the Crane bump)" becomes "or bumped by a pulled special".
12. Row 160: remove "bump on hold" wording; row 166 (on hold): replace by the OQ-246 answer.
13. Interaction rules › "Crane bump" row (line 226) and "Crane swapped with another special": rewrite as in items 1 to 8; note the knock is one hop, not a wave.
14. Technical design › level_bot (line 649): "it never plans a Crane bump but does not avoid one" becomes "it always plays soft swaps, so it never bumps; balance reports say so".
15. MVP milestones › Cut list item 5 (line 702): "the Crane bump" stays never-cut; add the pull-to-bump control to the Crane's selling point if wanted.
16. Feel and animation: add the tension look (stretch, glow) and the one-step knock (IR-156, IR-144).
The Newton's-cradle wording in the Combos paragraph and in `handoffs/art-juice-handoff.md` is no longer true.

## GDD text to update (round 14, owner only): owner playtest round 4, 22 Dec 2026

The owner's round 4 numbers that differ from the GDD (the GDD is not edited by an agent; the owner edits `docs/`):
1. Feel and animation › Swap: "0.15 s, ease-out; invalid swap bounces back in 0.2 s" becomes "0.12 s, ease-out-back (small overshoot); invalid swap bounces back in 0.2 s" (IR-145).
2. Feel and animation › Fall: "Accelerating, columns staggered 0.03 s; land with 10% squash and one small bounce" becomes "Quad ease-in; columns staggered 0.02 s (offset at most 0.05 s); the piece overshoots its cell by 6% of the cell height and settles in 0.12 s; landing squash to 112% wide and 88% tall in 0.06 s, back in 0.10 s with a back ease" (IR-147).
3. Feel and animation: add rows: "New piece: scale 0.6 to 1.0, back ease, 0.15 s" (IR-153); "Crane landing: the 4 neighbours push 6 px and spring back in 0.18 s (elastic), a dust puff, 3 px shake for 0.1 s" (IR-152; the GDD's Firecracker keeps its 4 px shake); "Crane hit by a blast: hop 12 px and back in 0.2 s, one wing flap, then flies along an arc in 0.5 s" (IR-151).
4. Feel and animation › Win finale "A Skip button shows while it plays": add "a Skip button also shows for any animation longer than 1.5 s" (IR-154; earlier round 13 item 1 already asks for the finale text).
5. Combos › Jade Orb rows: add "each affected piece is hit by a small glowing ball that flies from the Orb in 0.25 s" (IR-139); Combos › Rocket + Firecracker: "the two pieces spin together for 0.4 s, then 3 row lines and 3 column lines fly to the edges in 0.35 s" (IR-141).
6. Story scenes (Story, art notes): hero feet at least 4% of the screen height above the dialogue box (IR-150).

## Playtest round 7 and 5b (22 Dec 2026): OQ-249 to OQ-252

### OQ-249 · Where a finale Rocket goes when no uncovered plain piece is left (IR-16, IR-162) — ANSWERED (owner round 8, 23 Dec 2026; Human): approved as the provisional default (edge launch, Option A, (b) the seeded line; IR-168 adds no bounce at the edge either)
Owner decided (Human): a finale Rocket must not appear on a cell holding a special, fragment, drop item, hatchling or obstacle ("final specials should not override existing specials"; they must REPLACE tiles). GDD Core gameplay line 154 and row 58 say "if none is left, it still pays 5 coins and fires from a random playable cell without replacing anything"; row 60 says "It replaces nothing and fires from its cell, hitting what's there like any special". The two disagree, so the owner's decision wins (IR-16 changed) but the fallback needs your choice. Note: a cell with no special, fragment, drop item, hatchling, obstacle or cover IS an uncovered plain piece, so the "random playable cell with nothing on it" fallback you proposed is always empty when the plain-piece draw is empty.
(a) What happens then. Option A (default in IR-16): the Rocket fires from just outside the board edge along a row or column, replaces nothing, hits every cell on its line as IR-09, IR-41 and IR-28 say, and still pays 5 coins. Option B: the Rocket still pays 5 coins but does not fire and shows nothing on the board.
(b) Which line, under A. Default: a third seeded draw, uniform over the board's rows (for a row Rocket) or columns (for a column Rocket); a row Rocket enters from the left, a column Rocket from the top (view only). Option: the owner picks another rule (for example the line with the most obstacles, or the middle line).
Not blocking: the edge launch only happens on a board with no plain piece, which is rare.

### OQ-250 · May a finale flight pass over a special on its way to its cell? (IR-162) — ANSWERED (owner round 8, 23 Dec 2026; Human): approved as the provisional default (Option A, the flight may cross a special in the air)
Owner: "an existing special/Orb on the board is never covered, hidden or drawn over by a finale Rocket". The flights from the moves counter are in the air and cross cells. Option A (default): the flight is an effect drawn above the board for a moment, it may cross a special in the air and never stops or lands on one; only standing pictures count. Option B: flights are drawn under the board's special pictures, or fly along a path that avoids special cells, so a special is never drawn over, even for a moment (more art and path work).

### OQ-251 · Small readings in the Crane carry look and the smoothness rule (IR-163, IR-165) — ANSWERED (owner round 8, 23 Dec 2026; Human): approved as the provisional defaults (carried item 45%, holds list, 25 ms frame limit); a 30 to 50 ms hitch on winning Orb moves is accepted (IR-171 (8))
(a) Carry look numbers. Default: item at 45% (allowed 40 to 50%), top-centre at the Crane's bottom-centre, overlap at most 15% of the item, Crane in front, item grows to full size in the first 0.10 s of its fire step; the wing flap does not squash it. Option B: the owner tunes after seeing it, or the optional Gemini picture `crane_carry` replaces the composition.
(b) Allowed holds in IR-165 (1). Default: LIFT_HOLD, a Crane's wait after its reaction, a converted special's primed wait, the finale intro, the swap-back after a refused swap. The producer said "intended holds in the timing table"; the repo has no such table, so the list is built from the spec. Owner or producer: confirm or add.
(c) Frame limit. Default: 25 ms per frame, or twice the playback's median if the machine's median is above 16.7 ms (cannot hold 60 fps). Option B: always 25 ms (a slow machine then fails).
(d) Not blocking.

### OQ-252 · Round 5b "calm the board": four small readings (IR-166, IR-147, IR-152, IR-153, IR-140) — ANSWERED (owner round 8, 23 Dec 2026; Human): approved as the provisional defaults (Firecracker shake off, final cell Option A, spawn growth without overshoot, shake sizes as built)
(a) Firecracker shake. The GDD Feel table (line 486) gives the Firecracker a 4 px screen shake. The owner said shake is allowed only for the finale and Orb + Orb. Option A (default): the Firecracker shake is off. Option B: the Firecracker keeps its 4 px shake (then "only" in the owner's sentence would be wrong).
(b) "Final cell". Option A (default): a piece's cell is final when no later step of the same plan moves, clears or sets it off. Option B: final only means the next step does not touch it (a piece that sits still for one step and is cleared two steps later still bounces).
(c) Spawn growth (IR-153). The owner said bounce only at rest; the new piece's 0.6 to 1.0 growth used a back ease that passed 100% by up to 10%. Option A (default): ease-out that ends exactly at 100%, no overshoot while falling. Option B: keep the back ease (it is a scale, not a landing).
(d) Numbers the owner did not give: the size and length of the finale and Orb + Orb shakes (default: as the build has them), and the idle pulse period (default 1.2 s or slower). Also whether idle specials should pulse at all (default: allowed, never required). Armed glow while dragging (IR-156) and the hint wiggle keep their motion (exempt; option: calm them too).
Not blocking.

## GDD text to update (round 16, owner only): playtest rounds 7 and 5b, 22 Dec 2026

The owner edits `docs/`; agents do not. Places to change:
1. Core gameplay line 154 ("Leftover moves become Bamboo Rockets...") and Rules clarifications rows 58 and 60: "fires from a random playable cell without replacing anything" and "It replaces nothing and fires from its cell, hitting what's there" no longer apply. A finale Rocket never lands on a special, fragment, drop item, hatchling or obstacle; with no uncovered plain piece it fires from the board edge (OQ-249) and still pays 5 coins. Row 53 and the Coins line (Meta, line 552) stay as they are.
2. Feel and animation line 484, Fall: "land with a 12% squash, a 6% overshoot bounce and a 0.12 s settle" becomes "only a piece that comes to rest at its final cell lands with a 12% squash and one 4% overshoot with a 0.12 s settle; a piece passing through gets none" (IR-147, IR-166).
3. Feel and animation line 486, Firecracker: remove "4 px screen shake" (OQ-252 (a)); add a row: "Screen shake: only in the win finale and Orb + Orb, one at a time" (IR-166).
4. Feel and animation: add rows "Crane landing: the 4 neighbours push 3 px and settle with one overshoot in 0.18 s, a dust puff, no shake" (IR-152; this replaces item 3 of round 14 which said 6 px, elastic and a 3 px shake) and "A still board never moves: idle specials pulse at most 3% in scale" (IR-166). Round 14 item 3 should be corrected to match.
5. Feel and animation: add "Smooth playback: no dead time over 0.05 s apart from named holds; no frame over 25 ms at 60 fps; effects pooled" (IR-165) and "A Crane carrying a Rocket or Firecracker is drawn holding it small under its body" (IR-163) next to Combos › Paper Crane + Firecracker and + Rocket.
6. Round 14 item 2 (Fall row) already carries "6%": read it as 4% too.

Note (23 Dec 2026, owner round 8): the round 16 edits are made by the art/design chat, not by the producer or any agent. OQ-249 to OQ-252 are ANSWERED as their defaults, so the "provisional" wording in those GDD edits can be final. Round 17 (below) adds the round 8 items.

## Playtest round 8 (23 Dec 2026): OQ-253 to OQ-260 (IR-167 to IR-175)

All defaults below are in use now (provisional) and none blocks the build.

### OQ-253 · Swap demo: when "it ends", and a real swap during a demo (IR-167) — OPEN, provisional default in use
Owner: "when it ends the pieces snap back". (a) Reading. Default A: it ends at each loop's reset (slide 0.35 s, hold 0.8 s, then snap back at once, loop again; IR-149 timing unchanged). Option B: the pieces snap back right after the slide (no 0.8 s hold of the swapped result). (b) A touch or real swap during the demo. Default: the pieces snap back in the same frame, then the real swap plays from rest. Option: the real swap starts from where the demo piece is (a jump-free blend, more code).

### OQ-254 · Finale Rocket landing: flight size and frame slack (IR-168) — OPEN, provisional default in use
(a) The owner said "flies in and lands with NO bounce". Default A: the flying Rocket is drawn at its standing size (1.0) the whole flight, so nothing scales on landing. Option B: it grows during the flight to 1.0 and arrives at exactly 1.0 (no overshoot). (b) "No frame with an empty cell longer than 0.1 s". Default: the plan's gap is exactly 0.1 s at most; a frame-sampled test allows one frame (1/60 s) of slack. Option: strict 6 frames.

### OQ-255 · Instant chains: reaction times and overlapping effects (IR-169) — OPEN, provisional default in use
GDD row 04 says set-off specials are lifted and fire from a shared waiting list "after the first special has finished" in logic order; the owner now wants the reaction to start at contact. This is read as timing only (events and order unchanged). (a) Reaction time of a Rocket, Firecracker or Orb before it fires. Default: the 0.12 s hop of IR-142, so it fires at contact + 0.12 s. Option: it fires at contact (no hop wait). (b) A cell covered by two effects that overlap in time. Default: it pops at the first arrival of either; logic credits (hp, goals, coins) are unchanged. Option: it pops at the arrival of the effect the logic credits (may look later than the beam that visibly reached it). (c) HUD counters (goals, coins) update at the pop time of the cell (default), not at the plan's end.

### OQ-256 · Speed caps: what a "chain step" is, floors, exemptions (IR-171) — OPEN, provisional default in use
(a) Floors, to keep the owner's per-effect minimums readable. Default: one table `STEP_FLOORS`: 0.12 s for every step except snaps; the Crane reaction (hop 0.20 + flap 0.15 = 0.35 s, owner round 5) and a Crane flight (0.40 s, IR-132) are never compressed. Option: let the Crane reaction compress with everything else (down to 0.12 s) to fit 3.0 s more often. (b) Step meaning. Default: a chain step is measured start to start between a step and the step that depends on it directly; the Jade Orb + Jade Orb wave (0.8 s to 3.0 s, IR-129) is exempt from the 0.4 s step cap, not from the 3.0 s cap. Option: no exemption (the wave becomes 0.4 s per ring). (c) The win finale (intro 2.25 s, 6.0 s total, IR-109) keeps its own caps and is not a "move". Option: the finale also gets 3.0 s. (d) The accepted 30 to 50 ms hitch on winning Orb moves: default read as a 50 ms frame limit for those frames only (IR-165 stays 25 ms elsewhere).
Also note: the old figures "target 3 s, hard maximum 5 s" and the "gaps shrink first" text (OQ-232, IR-128, IR-132, IR-151) are CHANGED.

### OQ-257 · Watchdog deadline (IR-172) — OPEN, provisional default in use
The owner wrote "longer than 3 s (or plan duration + 1.5 s real time)". Default A: deadline = the plan's duration + 1.5 s (a plan is at most 3.0 s, so at most 4.5 s). Option B: a flat 3.0 s from the move's start (a move at the 3.0 s cap then has no margin and could trip on a slow frame). Option C: the smaller of the two.

### OQ-258 · Counters for "no pile-up" and tolerance (IR-173) — OPEN, provisional default in use
Default: zero tolerance on effect, tween, timer and connection counts after each move; node count must equal baseline plus the board-picture difference. Option: allow a small named growth (a fixed list) for engine caches.

### OQ-259 · Pangolin bubble: details (IR-174) — OPEN, provisional default in use
(a) "First pangolin in each level": default is each attempt (a retry shows it again); two freed in the same move: only the first in event order. Option: once per level for the whole session, or the first freed at all. (b) Which line: default "Thank you!" (the first line of IR-122); "Yay!" is unused. Option: random or alternate across levels. (c) Where the flag lives: default `settings.pangolin_bubble` in the save, schema_version +1, no UI now. Option: a Settings screen toggle now.

### OQ-260 · Lantern look: the screen state (IR-175) — OPEN, provisional default in use
The owner said the lantern shows a plain circle in the tile's exact colour. Default: only the symbol changes; how a closed screen and its hp are shown stays as built. Option A: the screen is also drawn as a plain ring or number only. Option B: no screen indication at all (the hp is learned by playing). Also: colour-blind marks are not added (default).

## GDD text to update (round 17, owner / art-design chat only): owner round 8, 23 Dec 2026

The GDD edits are made by the art/design chat. Places to change (all presentation, none changes a game rule):
1. Feel and animation: add "A whole move plays in 3.0 s at most, each chain step in 0.4 s at most, Skip always available; a slower plan is compressed, then snapped" (IR-171); this replaces any 3 s target / 5 s maximum in the notes of rounds 13 and 14.
2. Feel and animation › Win finale: "the replaced tile vanishes 0.1 s before the Rocket lands; the Rocket lands with no bounce" (IR-168, replaces round 16's same-frame wording of IR-162).
3. Rules clarifications row 04 (set-off specials): add "they start reacting at the moment the first special touches them; the list order and results are unchanged" (IR-169).
4. Allies and goals, wrapped creature: "the 'Thank you!' bubble shows for the first creature freed in a level only; the roll-off is for every creature; a setting switches it off" (IR-174).
5. Obstacle table, OB08: "the lantern shows a plain circle in the colour of the tile to match" (IR-175).
6. Technical design › Save file: add `settings` (`pangolin_bubble`, default true) (IR-174).
7. Technical design: add the watchdog (a move whose animation runs over its deadline is snapped to its final state) and "no pile-up" (IR-172, IR-173).

## Playtest round 9 (23 Dec 2026): OQ-261 to OQ-269 (IR-176 to IR-185)

All defaults below are in use now (provisional). OQ-262 changes a game rule (finale placement order) and OQ-265 is a real question with no rule written: the owner should answer those two first.

### OQ-261 · Stuck board and leftover pictures: stall limits (IR-176, IR-177) — OPEN, provisional default in use
The recording's cause is unknown (owner 23 Dec 2026: it happened in the recording of levels 17 to 19, level 19 "started that way" stuck; no seed is available; see the engineer note in IR-176 (7)). (a) How long a locked board may show no motion before it is repaired. Default: 0.5 s with no tween or timer running while input is locked (the 3 s watchdog stays the outer limit). Option: 1.0 s (fewer false repairs on a slow device). (b) The off-cell audit on a still board. Default: every 0.5 s, tolerance 0.5 px, repair and log. Option: only after a move (no periodic audit). (c) A path with no plan (booster, restart) gets a flat 3.0 s deadline. Option: 5.0 s. (d) Extra piece pictures found by the audit are freed and logged (`PICTURES repaired`). Option: a debug build asserts instead, a release build repairs.

### OQ-262 · Finale: placement order and one resolve (IR-183, IR-16) — ANSWERED (owner, 23 Dec 2026; Human): Option A APPROVED (draw all N Rockets up front, show at once, fire in draw order in one resolve, settle once); IR-16 and IR-183 updated as decided. Parts (b) interval and (c) hold stay provisional defaults. Original question below.
IR-16 (from OQ-60, chat 27 Nov 2026): "finale Rockets go one at a time: each is drawn, placed and fired, and the board settles fully (fall, refill, cascades, set-off specials) before the next Rocket's draws". Owner round 9 item 8: "appear on their cells at once ... counter counts down to 0 as they appear. Then all take off together. Resolve them in a fixed seeded order." These cannot both hold: showing all Rockets at once needs every cell chosen before any fires. Option A (default in use): all N Rockets are drawn up front on the settled board in order 1 to N (a placed Rocket counts as a special, so later draws avoid it; edge launch when no plain piece is left), then all fire in draw order inside one resolve with one settle after (IR-183 (1), (7)); results stay predictable, but cascades between the Rockets no longer happen. Option B: draw all up front, but resolve one Rocket at a time with a settle after each; the view shows all N on the board, then the lines fire in order, so the visuals cannot be exactly "together" (they overlap in time only). Option C: keep IR-16's logic untouched; the view shows only the current Rocket appearing at once, one after another (no "all at once"). Also (b): the interval between appearances. Default: Δ = min(0.15 s, 1.5 s ÷ N), so 10 leftover moves finish appearing by 1.35 s inside IR-109's 2.25 s. Option: spread evenly over exactly 2.0 s. (c) The hold between the last appearance and the take-off. Default: at most 0.3 s. Option: none. Coins (20 + 5 per Rocket), never-on-a-special and the seeded 50/50 direction do not change in any option.

### OQ-263 · Empty cells under 0.25 s: the clock, Orb + Orb, compression (IR-180) — OPEN, provisional default in use
The owner's target: "a cell is empty for under 0.25 s (from the moment its piece is removed to the moment a piece is back or falling into it)". (a) Reading of the start: a cell cannot be refilled until the cell under it has emptied, so the clock starts at the later of its own removal and the removal of the cell under it (if that is cleared too). Default: that. Option: the clock starts at the cell's own removal (a cell in the middle of a Firecracker's 3×3 can then never meet 0.25 s unless the whole blast is drawn in one go). (b) When the 3.0 s compression of IR-171 applies. Default: the 0.25 s is checked against the uncompressed plan. Option: the 0.25 s is checked after compression (0.25 s then wins over the 0.12 s floor for fall starts). (c) Orb + Orb (whole board cleared by a wave of 0.8 s to 3.0 s). Default: the same 0.25 s per cell counted from each cell's own gravity-ready time. Option: exempt it (a wow beat, not a refill case).

### OQ-264 · Hit specials: what "knocked away" looks like (IR-181) — OPEN, provisional default in use
Owner: "a Crane or item in a blast's path is knocked away at the moment of contact, then flies to its target. It must not sit, get hit, then fly." IR-151 (Crane: hop 12 px and back, flap 0.15 s, 0.35 s minimum before take-off, owner round 4 and 5) and IR-142 (others: hop then hover lifted) already have a reaction. (a) Default: that reaction is the knock; the new rule only forbids a still frame on the cell, any hit, pop, flash or shake on the special, and any start later than contact. Option: replace the hop-and-back with a real knock-away: the picture moves at least 0.3 cell away from the blast over the 0.35 s and flies from there. (b) The 0.35 s reaction floor stays (owner round 5). Option: shorten it to speed up chains. (c) "Item": default reading is any special (Crane, Rocket, Firecracker, Orb); fragments and drop items are never set off or moved by a blast (IR-28, GDD rules clarifications) and stay put. Option: the owner meant a drop item a Crane carries.

### OQ-265 · Dew + Jade Orb: should every converted special show its dew and its dew-clearing? — ANSWERED (owner, 23 Dec 2026; Human): YES, as presentation (Option A of (a)); written as IR-186. Original question below. The one open wording point is OQ-270.
Owner item 10: "when an Orb turns pieces into specials on a board with dew, each new special visibly sits on its dew cell, and its blast visibly clears dew where it lands. Nothing about the result should be invisible. (confirm with owner before building)". Not turned into an IR: it may be only presentation or may touch the dew rules (IR-36, IR-105, the dew goal count). Questions: (a) Is this presentation only (the dew picture stays under each converted special, and each special's blast draws a dew-clearing effect), with dew counts and spread exactly as IR-25 and IR-105 say today? Option A: yes, presentation only. Option B: also a rule change (for example dew is given or removed at a different moment). (b) If A: is the dew picture drawn under the special at the conversion (when the ball lands) or only when the special fires? Option 1: from the ball's landing. Option 2: only at the fire. Waiting for the owner's answer; no default is in use and nothing is built.

### OQ-266 · Booster nudge: text, length, hand (IR-178) — OPEN, provisional default in use
The owner will send the tutorial prompt text later. Default (provisional): "Tap the <booster name> first!" with the name from the booster data, shown 2.0 s per refusal, one reused node; the hand stays on the booster button until it is armed or the step is cleared. (b) After the button is armed: default no extra text. Option: the hand moves to the board with "Now tap a cell". (c) Taps on pieces count as refusals too (default yes). Option: only swaps. (d) Shown on a refusal only. Option: also after 5 s of idle on the step.

### OQ-267 · Flicker numbers and project keys (IR-179) — OPEN, provisional default in use
(a) The owner's measured reference: 12% of changing pixels return within 2 frames in the bad build, 0% when smooth. Default target: at most 1.0% over the move list (desktop tool, not GUT). Option: exactly 0%. (b) The project keys (`rendering/2d/snap/snap_2d_transforms_to_pixel`, `rendering/2d/snap/snap_2d_vertices_to_pixel`, `rendering/textures/canvas_textures/default_texture_filter` = Linear Mipmap) are named from the Godot 4 settings; the engineer confirms the exact names in 4.7 and the test uses them. (c) Mipmapped filtering on pieces softens art slightly when scaled up; default accepted. Option: mipmaps only on pieces that are drawn smaller than their source.

### OQ-268 · Board shape: filler tile and inner outline (IR-184) — OPEN, provisional default in use
Owner: "draw the board frame around only the playable cells ... Filler tile may come from the artist later". Default: void cells show the screen background; the frame outlines the notch edges too (inner corners included). Option A: void cells get a filler tile (art later) so the notch reads as a solid block. Option B: frame only the outer silhouette and draw no line along the notch inside edge (for boards with an interior hole).

### OQ-270 · Dew + Orb: "its blast visibly clears dew" (IR-186) — ANSWERED (owner, 24 Dec 2026, round 10; Human): YES, a blast puts dew down where it lands (the default reading); IR-186 stands as written, no logic change. Original question below.
The owner's answer to OQ-265 says each blast "visibly clears dew where it lands". In the rules a special never removes dew: it clears pieces and GIVES dew to the cells it covers when its start cell had dew (IR-53, GDD row 162), and the dew goal counts cells with dew. Default (IR-186): "clears dew" is read as "clears the pieces and puts dew down", so the view shows dew appearing where the blast lands. Option: the owner meant a game change where a blast removes existing dew (this would be a logic rule and would fight the dew goal; not built). Please confirm the default.

### OQ-269 · Merged specials: which one stays until when (IR-182) — OPEN, provisional default in use
Owner: "the specials involved stay visible and take off from where they sit". When a combo fires from one cell only (for example Orb + anything, or a Crane that carries the other special), the second special has no motion of its own. Default: it stays visible on its cell until the combo's first motion step starts, or (the Orb) until its last ball has left, and is removed in that frame. Option: it stays until the whole combo effect ends. Also: the Orb + Orb pair stays visible until the wave's first frame (default).

## Playtest round 10 (24 Dec 2026): OQ-271 to OQ-278 (IR-187 to IR-195)

UPDATE 24 Dec 2026 (owner round 10 answers): OQ-271, OQ-273 to OQ-278 are ANSWERED (see each heading); OQ-272 is still open. New follow-ups OQ-279 to OQ-282 are at the end of this file. The text below each ANSWERED heading is the original question, kept as history.

### OQ-271 · Level 11: what "aim at the remaining goal obstacles" means for each special (IR-192) — ANSWERED (owner, 24 Dec 2026, round 10; Human): option B, as written into GDD row 168: applies to a Crane CARRYING a Rocket or Firecracker (IR-196); a plain Crane is unchanged (GDD row 17). Parts (b) and (c) were not part of the answer: unchanged. Follow-up: OQ-279 (c). (The paragraph that follows lists GDD rows as "disagreeing"; the owner has since merged them, so only the plain-Crane question of OQ-279 (c) remains.) Original question below.
Owner's answer: "A Crane picks its goal by how much its blast would clear (most targets and goal obstacles), not by fewest hits left. Tie-break: the goal with the most hits remaining, then nearest. Same rule for a Crane carrying a special (score the carried special's blast). Keep the target log so the owner can compare Level 11 before and after." GDD text that now disagrees (owner edits): Interaction rules › "Where the Paper Crane flies" (line 221 of the GDD file), Rules clarifications row 17 (Crane targeting) and row 168 ("The goal is chosen as before"), and the Combos table lines for Crane + Firecracker / + Rocket that say "usual target"/"landing cell chosen by blast value since 14 Dec 2026".
Owner: "Rocket and other specials aim at the middle of the board and barely reach the outstanding brambles at the top. Aim at the remaining goal obstacles. Over 10 specials at least 2 should reach the top ones." What the sources say: GDD › Interaction rules › "Where the Paper Crane flies": "To the remaining goal with the fewest hits left; an unfreed soul fragment always comes first"; GDD row 168 (a Crane carrying a Rocket or Firecracker lands by blast value, inside the one goal chosen first). Rockets, Firecrackers and Orbs are not aimed by the game: the player taps them. Finale Rockets are "Random per Rocket, row or column (seeded)" (row 40) and Orb-made Rockets 50/50 (row 24). On Level 11 the shrine has 2 hits left and the brambles 58, so every Crane (also one carrying a Rocket) flies to the shrine in the middle until it is lit. The owner did not say which special is meant, so three readings: (a) Cranes and carried specials. Option A (default, nothing changed): keep IR-49 and GDD row 168 as they are; the log of IR-192 shows the choices. Option B: choose the goal for a Crane by the highest total blast value or by the most hits left instead of the fewest (changes GDD rows 168 and the Interaction rules table; owner edits the GDD). Option C: keep "fewest hits left" but treat a lantern shrine that still needs a colour as not yet reachable by a Crane, so brambles come first. (b) The level bot and the idle hint finder choose swaps by a policy the GDD calls "greedy, human-like" without defining it. Default: unchanged. Option: the engineer may add a preference for matches and specials near remaining goal obstacles; this moves bot win rates, so balance-analyst re-runs level 11 and any level the bot touches (like IR-160's note). (c) Finale and Orb-made Rockets are random by the GDD. Default: unchanged. Option: weight the random draw toward cells on or near goal obstacles (changes GDD rows 24, 40 and IR-16, IR-24; must stay seeded). Provisional default: A, no bias; the "2 of 10" is reported by the log and is not a pass or fail until the owner answers.

### OQ-272 · Fall start: at the clear, or when the picture is gone? (IR-188) — OPEN, provisional default in use
Owner: "the pieces above start falling in the same frame [the cell is cleared], and new pieces enter from the top without waiting for the clear animation to finish." A cleared piece's pop takes 0.12 s (IR-146), so "cleared" can mean the start of the pop or the frame its picture is gone. Default (IR-188): the fall may start as early as the pop's start if the falling picture never overlaps a still-shown picture, and must start no later than one frame after the picture is gone. Option A: always start in the frame the pop begins (may overlap the shrinking picture for a few frames, which IR-131 forbids). Option B: always start one frame after the picture is gone (0.12 s later than A, the safest look).

### OQ-273 · Combo callouts removed: the GDD still lists them, and the hero quip (IR-191) — ANSWERED (owner, 24 Dec 2026, round 10; Human): the owner edits the GDD Feel row; the callout words stay removed; (a) the quip default stands (only the three words go). IR-191 unchanged. Original question below.
The GDD Feel table says: "Combo callouts | 'Great!' / 'Amazing!' / 'Legendary!' at 3 / 5 / 8 cascades, plus a quip from the hero whose colour made the combo"; the art log of 19 and 20 Dec 2026 adds the three word pictures. The owner now says remove all combo callouts. (a) Does "callouts" include the hero quip? Default: only the three words go; the quip rule is untouched (no spec rule exists for quips; if the build has quips they stay). Option: quips go too. (b) GDD text to update (owner or art/design chat): delete or reword the "Combo callouts" row; the art log rows stay as history. The three word pictures stay unused in the UI kit (default); option: delete the files.

### OQ-274 · New special growth: small numbers the owner did not give (IR-187) — ANSWERED (owner, 24 Dec 2026, round 10; Human): defaults accepted; IR-187's numbers are now the owner's. Original question below.
(a) "single small overshoot at most": default peak 1.04 (the 4% of IR-166 (1)); option: 1.08 or none. (b) The glide of the other pieces: default one smooth ease, no overshoot, drawn under the special; option: ease-in so they speed up into the cell. (c) fx_spark length: default at most 0.35 s, once; option: matches the 0.5 s quiet window. (d) Alpha: default 1.0 from the first frame at 0.4×; option: fade 0 to 1 over the first 0.1 s. (e) When the 3.0 s compression applies (IR-171): default the growth shrinks with the plan down to the table floor; option: the growth keeps 0.35 s and later steps compress. (f) Orb and combination specials: the owner said "the same treatment"; default: the growth replaces the 0 to 1.2 to 1.0 pop-in of IR-140 for all of them (the first fire now waits 0.05 s longer); option: converted specials keep the 0.3 s pop-in and only matches change.

### OQ-275 · Peach Toss preview: look and the pressed line (IR-194) — ANSWERED (owner, 24 Dec 2026, round 10; Human): defaults accepted, plus a new rule: the pop-up never covers an arrow (IR-194 (8)). Follow-up: OQ-281. Original question below.
Default: all four lines shown at once as translucent bands with an arrowhead at each end, in the UI kit's rose red and gold, the pressed line brighter. (a) Telling the lines apart: default each line has its own number or arrow shape matching the pop-up's choice; option: four colours. (b) The pressed line brighter: default yes; option: no change on press. (c) Option: show only the line the finger is over (the owner said "each of the 4 lines", so not default).

### OQ-276 · Lantern circle: outline and ring values (IR-193) — ANSWERED (owner, 24 Dec 2026, round 10; Human): defaults accepted. Original question below.
The owner gave "dark brown outline, thin light inner ring" and no numbers. Default: outline about 8% of the diameter (at least 2 px) in the project's dark brown, inner ring about 4% in cream, alpha at most 0.7, concentric, exact tile colour kept in the fill. Option: a thicker outline for small screens, or a white ring. The colour-blind marks stay out (OQ-260).

### OQ-277 · Tutorials: text pending, forced action for fragments, wording of "hatchlings" (IR-195) — ANSWERED (owner, 24 Dec 2026, round 10; Human): the text arrived and is in IR-195 word for word; (a) prompt only, no forced action for levels 26, 34, 38; (b) hatchlings = level 34 drop item, riding fragments = level 38; (c) the placeholder texts are replaced, the `pending` state is gone. Still for the owner: (d) GDD row 98 lists 18 prompt levels and does not list 23, 29, 36 (nor the changed level 11 follow-up line "Use this whenever you are stuck!"); the owner edits the GDD. See also OQ-280. Original question below.
(a) The owner will send full prompts for Tail Slam (23), Peach Toss (29), Feather Fan (36), soul fragments, hatchlings and riding fragments. The three booster ones have a forced first use already (IR-119, IR-178). For soul fragments (26), hatchlings (34) and riding fragments (38) the GDD has no forced action. Default: prompt only, no forced step. Option: force the first Crane flight, or the first collect. (b) Reading used: hatchlings = the lost hatchling drop item of level 34 and riding fragments = the fragment on a drop item at level 38; if the owner means other moments, the table of IR-124 changes. (c) The existing placeholder prompts for 26, 34 and 38 are replaced by the owner's text when it arrives (OQ-266's nudge line "Tap the <booster> first!" is also replaced then). Until then these ids are marked `pending` and the release check fails on them.

### OQ-278 · Finale: "appear at once" against the 0.15 s steps (IR-183, item 10) — ANSWERED (owner, 24 Dec 2026, round 10; Human): the Rockets appear in the SAME frame, or at most 0.05 s apart; the 0.15 s stagger is replaced (IR-183 (2), (8), tests 1 and 3; IR-109 note). Reading used: either build passes the tests (same frame, counter 0 at once; or steps of at most 0.05 s with the counter ticking). If the owner wants only one of them, say so. Original question below.
The owner repeated round 9's wording; IR-183 already sets the Rockets to appear on their cells with the counter ticking down, one step of min(0.15 s, 1.5 s ÷ N) each, then all take off together (OQ-262 (b), (c) still provisional). If the owner means every Rocket in the same frame, the counter cannot tick one by one. Default: keep IR-183. Option A: all N Rockets in one frame, the counter running 0 in a quick count-down over 0.5 s with no steps. Option B: stagger as now, but at most 0.05 s per Rocket.

## Round 10 follow-ups (24 Dec 2026): OQ-279 to OQ-282 (from the owner's answers; IR-196, IR-197, IR-195, IR-194)

### OQ-279 · Crane blast value: fragment-first, the weights, and what counts (IR-196) — ANSWERED BY THE GDD (24 Dec 2026, row 168; Human): fragment first stays; value = number of targets only (no plain-piece weights); ties: most hits left, then closest, top-most, left-most. Nothing open except (c) below. Original question below.
The owner said "not by fewest hits left" and "goal obstacles count more than plain pieces" (an example). The first draft of IR-196 used V = 10 × targets + 1 × plain pieces and applied it to every Crane; the GDD merge says targets only and carried specials only, and the spec follows the GDD. (a) Fragment first: the GDD keeps it. (b) Weights: dropped (targets only). (c) STILL OPEN: GDD row 168 says a plain Crane, Crane + Crane and Crane + Jade Orb are unchanged. If the owner's OQ-271 B answer was meant for ALL Cranes ("A Crane picks its goal by how much its blast would clear"), the GDD row 17 and row 168 would need to say so; Default: the GDD wins, plain Cranes keep fewest hits left (so the Level 11 shrine still pulls every plain Crane). Option: extend IR-196 to plain Cranes (every target cell has value 1, so the rule becomes "the goal with the most hits left, nearest cell"). (d) The spec adds top-most, then left-most after "closest", as row 168 already does.

### OQ-280 · Tutorial text interplay (IR-195) — OPEN, provisional defaults in use
(a) (CLOSED, see OQ-279 (c): the plain Crane stays on fewest hits left; carried Rockets and Firecrackers now choose by blast value, so the Level 11 shrine can be passed over by a carried special only.) (b) "2 more free tries" (IR-195): GDD says 3 free uses in the tutorial level, the forced first leaves 2, so the text is true. If the player uses the Skip link (IR-119) nothing is used and stored stays 3; default: the `after_first_use` prompt does not show then. Option: show it anyway (text then says "2" while 3 are stored). (c) Three things show while a booster step is pending: the prompt bubble (once), the nudge "Tap the <booster> first!" on a refused swap (2.0 s), and the existing standing HUD label "Use your <booster>!" (built in `greybox.gd`, not in the data file, no spec rule). Default: all three stay, nothing changes. Option A: hide the standing label while the bubble or the nudge shows. Option B: remove the standing label now that the bubble explains it, and move the nudge text into `prompts.json` (IR-123 says every word comes from that file). (d) The nudge "Tap the <booster> first!" is still the engineer's provisional wording (OQ-266); it was not part of the owner's text list.

### OQ-281 · Peach Toss pop-up: what if no spot avoids the arrows? (IR-194 (8)) — OPEN, provisional default in use
The pop-up must never intersect an arrow of the four lines. When the tapped cell is near the middle, the lines cover the board's cross and both diagonals, leaving eight narrow wedges. Default: the pop-up moves along a fixed search to the nearest spot that does not intersect (it may sit partly outside the board, never over a booster button or the prompt band); if no spot exists on some size, the nearest spot with the least overlap is used and the test reports that size instead of failing it. Option A: the pop-up always sits in the band above or below the board (never on it). Option B: smaller pop-up (4 icon buttons) when the large one cannot fit. The owner may also name the search order.

### OQ-282 · Effect preload: time budget and set (IR-197) — OPEN, provisional default in use
The owner gave "no frame over e.g. 50 ms from first-use loading" and "all fx pictures used by the level's specials are loaded before move 1". Not given: (a) how long the preload may take at level start. Default: it runs behind the level intro or loading screen, with no visible wait added to the player; no number set. Option: at most 0.3 s on desktop and 1.0 s on Android. (b) The set. Default: the pictures of the specials, combos, boosters and obstacle hit effects available on that level, plus the finale. Option: load every `assets/fx` picture on every level (simpler; more memory on the web build). (c) Is 50 ms a hard limit or an example? Default: hard for loading; IR-165's 25 ms flag still applies to the frame-time report.

## Level order v2, art wiring and the Harvest cart (25 Dec 2026): OQ-283 to OQ-302 (IR-198 to IR-216)

Two of these are real conflicts between GDD rows (OQ-284, OQ-285). The rules-keeper has NOT decided them; the "default in use" only lets tests be written and the owner may change it.

### OQ-283 · Pillar stage when the pillar starts with 1 or 2 hp (IR-200) — ANSWERED (owner, 25 Dec 2026; Human): default kept, crumbling always means one hit left
Handoff section 28: "the fresh picture while hp is full, cracked after the first hit, crumbling when 1 hp is left (hp 1 to 4)". Read literally, a pillar with 1 hp is both "full" and "1 hp left", and a pillar with 2 hp has no moment that is "cracked" because after its first hit it has 1 hp left (crumbling). Default: full hp is always fresh; otherwise 1 hp left is crumbling; cracked only shows for starting hp 3 (at 2) and 4 (at 3 and 2). Option A: a 1-hp pillar starts crumbling (fresh never shown). Option B: show cracked after the first hit whatever hp is left, so a 2-hp pillar goes fresh, cracked (1 hp), and crumbling is only for the last hit's collapse. Also not given: the length of the collapse and the number of rock chunks per hit (the engineer sets them).

### OQ-284 · CONFLICT: "no special or booster shares a level with an obstacle debut", against level 4 — ANSWERED (owner, 25 Dec 2026; Human): level 4 teaches the moss only; the level 4 Rocket tutorial is dropped; "Rocket 2 and 4" in row 175 and the brief was a mistake for "Rocket 2" (owner edits row 175); the sentence "none shares a level with a debut" STAYS and IR-198 test 5 and IR-199 test 1b check it
GDD row 175: "Specials and boosters stay on their levels (Rocket 2 and 4, Firecracker 3, Crane 5, Orb 6, …), and none shares a level with an obstacle debut." The same row: "creep moss 4". GDD row 98 (rewritten 21 Dec 2026): tutorials on levels 2, 3, 4, 5, 6 (Rocket, Firecracker, creep moss, Paper Crane, Jade Orb) plus "the level 4 Rocket tutorial is added". So level 4 is both a Rocket level and the moss debut. The brief §1 repeats the sentence. Default: the validator and tests check the debut table only (IR-198) and ignore the "none shares" sentence. Option A: keep moss on 4 and drop the Rocket tutorial from level 4 (the Rocket stays taught on 2). Option B: keep both and drop the "none shares a level" sentence from row 175.

### OQ-285 · CONFLICT: the cart has "no hp" and 1 to 4 pieces, against rows 77, 81, 88 and the level brief — ANSWERED (owner, 25 Dec 2026; Human): a leftover `hp` on a cart entry is an ERROR in the validator and the loader (IR-207)
GDD row 176: "The cart has no hp." and "holds 1 to 4 tied pieces". GDD row 81: "`hp` 1–3 for moss, shrine and creature". Row 77: "A count per colour, e.g. `"needs": {"red": 2, "blue": 1}`" with no total limit. Brief §5: "`hp` is 1–3 for OB03, OB05, OB07 and OB08" and "OB05 (lantern shrine) needs `needs` … every count is at least 1". Row 176 says it wins where it differs, so rows 50, 55, 59, 161's hp rules are replaced (listed in the table at the top of the new section). Not decided by 176: what the validator does with a stale `hp` field. All ten level files with an OB05 (10, 11, 12, 16, 20, 24, 25, 27, 32, 35) carry `hp`. Default: an `hp` on a cart entry is a validator error (IR-207). Option A: accept and ignore it (old files keep loading while they await rework). Option B: require `hp` absent and also tell the owner to edit brief §5 (owner-only file).

### OQ-286 · Which compartment holds which tied piece? (IR-214) — ANSWERED (owner, 25 Dec 2026; Human): default accepted (reading order, `needs` colour order)
GDD row 176 says "one per cell, any mix of colours (for example 4 peaches, 2 peaches and 2 fans, or 3 tails and 1 bell)" but the level file only stores a count per colour (`needs`), so the compartment of each piece is not stored. A cart with 1 to 3 pieces also has 1 to 3 empty compartments from the start. Default: compartments in reading order (top-left, top-right, bottom-left, bottom-right); pieces in the order the colours are written in `needs`; the empty ones are the last. Display only: no rule reads it. Option: the level file lists the four slots (`"slots": ["red", "red", "blue", null]`).

### OQ-287 · Where do freed pieces go, and do they count for anything? (IR-214) — ANSWERED (owner, 25 Dec 2026; Human): visual only
GDD row 176: "Freed pieces fly out with a sparkle and are collected; the compartment stays empty." Not said: collected into what. Default: purely visual (the piece flies toward the goal bar); no counter, no coin, no goal progress until the whole cart is freed. Option: the goal bar shows tied pieces freed so far (for example "2 / 3 pieces") while the goal unit is still the whole cart.

### OQ-288 · A plain Jade Orb on a cart: does it free a piece? (IR-209) — ANSWERED (owner, 25 Dec 2026; Human): plain Orb frees none, Orb + Orb frees one
GDD row 176: "A special that covers the cart frees one tied piece". The Orb clears the most common colour's pieces; a tied piece is a piece with a colour, and the cart's cells hold no free piece. The same question for the water gourd was OQ-186. Default: a plain Orb (tap or swap) does not free; Orb + Orb (it hits the top layer of every cell, IR-26) frees one. Option: an Orb whose colour matches a tied piece frees that piece (so the Orb is a good move on a cart level).

### OQ-289 · Hero boosters on a cart (IR-209) — ANSWERED (owner, 25 Dec 2026; Human): each booster use frees one piece, Feather Fan none
GDD row 176 says "a special". IR-36 says boosters hit like a special; GDD "boosters on fragments and drop items collect, never delete". Default: Hoof Tap on a cart cell, Tail Slam's 3×3 and Peach Toss's line each free one piece per use (once per use, like a special); the Feather Fan never hits. Option: boosters free nothing; only matches, specials and Cranes do.

### OQ-290 · Several carts in one level: from which level, and how many? (IR-207, IR-216) — ANSWERED (owner, 25 Dec 2026; Human): at most 1 cart per level in the validator until the owner names a level
GDD row 176: "A level may hold several carts, from later levels on." No level or maximum is given. Default: the validator accepts at most 1 cart per level; the goal count equals the carts placed. Option A: several from level 20 on (the first upgrade milestone), up to 2. Option B: the owner names the level when a level block needs it; until then 1.

### OQ-291 · Stale "shrine" words left in the GDD (informational; the owner's rename pass) — OPEN
GDD row 176: "the words are renamed in one pass later". Rows and lines that still say shrine and are read here as "cart": rows 34, 43, 50, 55, 59, 61, 62 ("a shrine lit"), 77, 81, 88, 123, 161, 168; line 187 (Goals per level, "a shrine lit"), line 205 (glossary "Pagoda | Lantern shrine (OB05)"), line 220 (Where the Paper Crane flies), line 421 (Cell layer model "lantern shrine: adjacent matches fill its colours but never lower its hp"). Rows 50, 55, 59 and 161 also still talk about `hp`; row 176 replaces those parts. Nothing to decide except when to rename.

### OQ-292 · A Crane that finishes the cart with its landing, carrying a Rocket or Firecracker (IR-210) — ANSWERED (owner, 25 Dec 2026; Human): default accepted
GDD row 176: the landing "counts as one piece"; row 161: a Crane + Firecracker / Crane + Rocket fills 2, "1 from the landing and 1 from the blast". If the cart holds only 1 tied piece, the landing finishes it and the cart is gone before the blast. Default: the cart is removed at once (IR-211); the blast covers the cart's four cells as open cells and frees nothing more (no piece is left to free). Option: the blast still counts as covering the cart, with no effect (same result), so nothing differs unless the owner wants the blast to wait for the roll-off.

### OQ-293 · Freed pieces are not "cleared pieces" (IR-208 to IR-210) — ANSWERED (owner, 25 Dec 2026; Human): default accepted
Row 176 says freed pieces "fly out … and are collected". A cleared piece normally gives dew (rows 31, 46, 162 when a special clears a piece on a dew cell), can make a special in a match (IR-03) and shows in the finale piece count. Default: a freed piece is none of these (it never was on the board's piece layer): no dew, no special made, nothing counted. Option: a freed piece counts as cleared for the finale and dew rules.

### OQ-294 · "Shake when tapped" is only in the art handoff (IR-214) — ANSWERED (owner, 25 Dec 2026; Human): default accepted
Handoff section 28: trapped pieces "shake when tapped". The GDD says nothing about tapping a cart. Default: a tap on a tied piece or the cart only shakes the pieces; no move is spent and nothing else happens (IR-213). Option: the tap shows a hint of which colours the cart still holds.

### OQ-295 · The plan CSV is not in this repo (GDD row 75, IR-198) — OPEN
GDD row 75: "The level plan file `levels_1_100_plan.csv` is not in this repo and needs the new debuts." Default: the validator uses IR-198's table; the plan's `tier` and `moves` lookups keep reading whatever file is there. Nothing to decide, listed so nobody trusts the plan's old debut columns.

### OQ-296 · Roll-off: direction, length, and does the 0.6 s glow still play? (IR-121, IR-214) — ANSWERED (owner, 25 Dec 2026; Human): the roll-off replaces the glow
GDD row 176: "it rolls off the board". IR-121 (21 Dec 2026): a lit shrine glows, sparkles and fades for about 0.6 s. The art handoff: "When all are freed the cart rolls off." Not given: which way, how long, and whether the glow also plays. Default: the roll-off replaces the glow; it goes to the nearest side edge of the board (as the pangolin, IR-122; ties left), takes at most about 1.0 s, never blocks the falls; the goal HUD for OB05 reads "N / M freed". Option: roll-off and then glow; or the cart always rolls to the right.

### OQ-297 · The needs row of IR-112, and how a half-freed cart is drawn (IR-214) — ANSWERED (owner, 25 Dec 2026; Human): no needs row
IR-112 draws a needs row (piece pictures and counts) for the shrine. The cart shows its tied pieces inside its compartments (handoff section 28). There are only two cart pictures (`tied`, `open`), so a cart with 1 of 3 pieces freed has no ready picture. Default: no needs row; the tied picture stays until the last piece is freed and freed compartments show empty by drawing the open picture clipped to them; the engineer may composite another way if a test shows the compartments empty. Option: keep the needs row (counts) and draw the tied picture whole until the end.

### OQ-298 · Tutorial moments for the new tutorial levels (IR-199) — OPEN, provisional default in use
Row 98 lists 22 tutorial levels; IR-124's moment table covered the old 18. The new moments for 13 (cart), 19 (pillar), 23, 29, 31 (gourd and dew) and 36 live in `handoffs/tutorial-and-welcome-scripts.md` section 6, which the rules-keeper has not copied into a table here. Default: the build check counts the 22 level keys only; the test-engineer reads section 6 for the moments. Option: the rules-keeper writes IR-124's new rows once the owner approves section 6.

### OQ-299 · Gourd burst: the picture, its length, and the fade (IR-203) — ANSWERED (owner, 25 Dec 2026; Human): fine for now
Handoff section 28: "add a water burst when it opens (the cork and splash are in the picture)". The older handoff (line 350): "Show it only for the moment of opening (a fade out of about 0.3 s)"; the build uses a 0.2 s provisional `GOURD_OPEN`. No water-burst picture is named in `assets/fx`. Default: a burst drawn in code or from an existing fx picture, once per gourd, inside the `gourd_opened` step, about 0.3 s. Option: a new fx picture from the owner.

### OQ-300 · The goal icon of a lantern goal (IR-204) — ANSWERED (owner, 25 Dec 2026; Human): default accepted
`goal_icon.gd` shows `OB08_closed` for an OB08 goal; that key goes (IR-205). With four colours there is no single lantern picture. Default: the icon uses the colour of the first OB08 object in the level file, state closed. Option: a neutral grey lantern icon, or one small icon per colour present.

### OQ-360 · Lantern v2: what happens to the 12-picture rule IR-204 and its three tests (IR-270, IR-275) — OVERTAKEN 28 Dec 2026 (the three-picture design of `handoffs/final-visuals-test-2026-12-28.md` replaces the 16-picture design; Option A kept: IR-270 and IR-275 replace IR-204's table; new open points are OQ-375)
IR-204 says: "closed while its screen has 2 or 3 hits, torn when it has 1, open when the screen is gone" and "12 keys". The art handoff says: 16 pictures, a `lit` stage, and level 40 hp-3 lanterns start on `closed` and go through a 50 percent blend; so screen hp 3 and screen hp 2 no longer give the same picture. Both are the owner's, so no GDD edit is needed, but the two texts disagree.
Option A (default in use): IR-270 and IR-275 replace IR-204's table and its tests 1 to 3 (IR-204 carries a "superseded" note; IR-204 tests 4 and 5 and IR-205 stand). Option B: the rules-keeper rewrites IR-204 in place and retires IR-270's table.
Blocks: test-engineer should rewrite `lantern_key` tests (12 keys, hp to state) against IR-270 and IR-275.

### OQ-361 · The lit float against IR-121's 0.6 s effect and against the 2.5 s and 3.0 s move caps (IR-273, IR-274, IR-121, IR-232) — (a) ANSWERED 28 Dec 2026 (owner, final visuals test: the glow is painted into the `lit` picture, no code glow; Option A stands); (b), (c) still OPEN (28 Dec 2026); the caps now read 2.9 s and 3.45 s, OQ-365 (a)
(a) **Replace or add.** IR-121 says a lit paper-screen lantern plays a glow, sparkles and a fade of "about 0.6 s". The handoff gives a new lit picture with a glow halo that floats up and fades (0.12 s + about 0.4 s). Option A (default in use): the float replaces IR-121's procedural effect for lanterns. Option B: both play, glow and sparkles on the cell, the float on top (about 0.6 s, longer than the float).
(b) **Move length.** IR-232 says "no move that does not win plans over 2.5 s on levels 2 to 25" (level 10 is in its fuzz set); IR-171: a move at most 3.0 s. A lantern lit in the last 0.52 s of a plan, with the float counted, can push a plan from, say, 2.2 s to 2.7 s. The handoff says "outside the 0.4 s chain-step limit like the booster icon pop, and the whole move still stays within 3 s" but does not say how the float counts for 2.5 s. Option A (default in use): the float is not part of the plan length (the plan ends when pieces and obstacles are still), so IR-232's numbers do not change, and the float may outlast the plan by up to 0.52 s. Option B: the float counts: a plan with a float must fit 2.5 s (or 3.0 s with the float), so a lit step late in a move would be shortened or the float cut short.
(c) **Standstill.** IR-232 (3) says obstacle cross-fades and idle pulses do not count as movement but effect pictures that move do. Option A (default in use): the float does not fill a standstill (strict reading). Option B: it counts as movement.
Blocks: IR-273 (7) and IR-274 (2), (4) are provisional on these.

### OQ-362 · Where the level 10 line goes and what happens to the old teaching sentence (IR-277) — OPEN (28 Dec 2026)
Current text, `data/tutorial/prompts.json`, level 10, moment `start`, Binturong: "Paper-screen lanterns: first open the screen with any match beside it, then match its colour to light it." It is the only level 10 text; level 10 has no story scene (beat levels are 1, 7, 15, 16, 17, 20, 25, 30, 35, 40, 45, 50). The handoff gives one new line (story or hint) and says any prompt with "tear" or "open the screen" becomes "bring the colour back". One slot cannot hold both.
Option A (default in use): the `start` text becomes the owner's line "The creep has drained the colour from these lanterns. Clear it, then light each one with its own colour." The old teaching sentence is gone (the line itself says clear, then light with its colour).
Option B: `start` keeps the teaching sentence with the wording change, "Paper-screen lanterns: first bring the colour back with any match beside it, then match its colour to light it.", and the owner's line becomes a second moment (a new `10.hint` or a one-page scene), which needs a new IR-124 row and the owner's say on when it shows.
Blocks: the exact prompt text test of IR-277 (test 1).

### OQ-363 · Small readings in the lantern v2 pictures (IR-270, IR-272) — MOOT 28 Dec 2026 (no blend, no `torn`: the final visuals test design has three pictures and one node; see OQ-375)
(a) **How the blend is drawn.** The handoff says "a 50 percent cross-fade of `closed` into `torn`" and does not say whether it is held. Default in use: held, `closed` at alpha 0.5 under `torn` at alpha 0.5 while H = 3 of a screen-hp-3 lantern, reached by the 0.12 s cross-fade. Option: a third picture is drawn for it (needs art).
(b) **Node count.** IR-173 and IR-204 say one picture node per lantern. Default in use: two nodes in the blend state, one otherwise. Option: one node with a shader that mixes the two pictures.
(c) **Stage depends on starting hp.** A screen-hp-3 lantern at H = 3 shows the blend but a screen-hp-2 lantern at H = 3 shows `closed`. Default in use: as the handoff says (the table depends on the starting hp). Option: the same picture for the same H, and the level 40 lanterns skip the blend (not what the handoff says).
Blocks: nothing; tests use the defaults and are marked PROVISIONAL.

### OQ-301 · "Keep the hidden-colour rules" (IR-204, IR-205) — ANSWERED (owner, 25 Dec 2026; Human): default accepted
The owner's brief says to keep "the hidden-colour rules otherwise". The rules-keeper finds no GDD or spec rule that hides a lantern's colour: IR-74 gives the colour from the start, and row 501 says the lantern is drawn in its colour in all three states. Default: IR-74 is unchanged and the colour is always visible. Option: the colour shows only once the screen is open (then the closed and torn pictures would need a neutral version, which does not exist among the 12).

### NOTE (owner, 25 Dec 2026) · Level 24 is reworked in step 3 (no rule; recorded for the level-designer)
All 19 paper-screen lanterns of level 24 are set to hp 1 (the 7 that are hp 2 now); everything else stays as it is; no extra moves; the bot is re-run afterwards. Level 24 also holds a shrine, which becomes a cart (IR-207). Nobody edits the file in the spec step.

### OQ-302 · Hints and the cart (IR-213) — ANSWERED (owner, 25 Dec 2026; Human): no rule, default accepted
Nothing in the GDD says the idle hint (IR-110, IR-111) or the bot should favour a match that frees cart pieces. Default: no rule; the hint finder keeps its own scoring (an engineer choice, as OQ-213). Option: the hint prefers a match that touches the cart on a cart level.

### OQ-303 · Level 7 scene for saves that passed level 7, and the old `beat_004.json` (IR-87) — OPEN, provisional default in use
Owner decision 25 Dec 2026 moved the level 4 beat to level 7 (after_play) and gave level 30 four more pages. Quoted: "the level 4 story scene (Binturong finds gourds) is NO LONGER PLAYED at level 4; a NEW scene plays at level 7". It doesn't say what happens to existing saves, or to the old file.
(a) A save that already passed level 7 with 7 unseen. Won levels can't be replayed (IR-79), so the scene never plays for it. Option A (default, in use): the scene plays only at the next attempt of level 7, so a player who has already won 7 never sees it. Option B: play it once at the next level the player starts (a catch-up), which needs a new rule and moment.
(b) A save with 4 in the seen list: harmless, nothing reads it (no question).
(c) `data/story/beat_004.json`. Option A (default): kept, never played, tests skip it. Option B: the owner deletes it, and the file-count test then counts every file.

### OQ-304 · Can a special made during a move be set off by that same move? — ANSWERED (OWNER DECISION, chat 26 Dec 2026; option B, "yes to cascades counting"; supersedes part of OQ-26 option A, IR-39; Human)
Cited as "Owner decision, chat 26 Dec 2026". NOTE 26 Dec 2026: the GDD now carries this rule: rows 177 and 178 and the exceptions on rows 04, 17, 34, 131 and under "What a special hits" are written (owner); the GDD leaves out the clause that a special made this move can set off another special, because a made special never fires that move. Trigger: animation timing log findings 6 and 20 (`handoffs/animation-timing-log-2026-12-26.md`): after a swapped Crane makes a 5-match, the new Jade Orb falls into the Crane's emptied cell, the Crane's take-off clears the cell, the Orb is set off and fires, so the Orb "disappears". A swapped Rocket whose column covers the new Orb does the same.
Before (what the spec said): OQ-26 option A, IR-39: "the special fires … possibly setting off (IR-41) a special that match has just made". Note: GDD row 26 does NOT contain that clause (it says "any match it makes resolves first, then each special fires from the cell it sits in"); only OQ-26's text in this file and IR-39 did. So the GDD lines in conflict are the general ones listed below.
**THE RULE (owner's words, condensed):** A special made during a move cannot be set off by that same move. "Made during a move" = made by the swap's match OR by any cascade match after it OR by a hero booster move's resulting matches. It forms, settles and waits for the player's next move. (1) A special already on the board before the move is still set off by another special's blast, line or Crane flight (IR-41 unchanged) and still chains. (2) A special made this move: blasts, rocket lines, Firecracker 3×3, Orb effects, Crane take-off own-cell clear, Crane landing blast and combo areas pass over its cell and do nothing to it: the piece is not cleared, not lifted, does not fire; its cell does not empty and it does not fall away; surrounding cells clear as normal. It does not count as a target of any Crane (blast value / target choice) and never counts as cleared for goals, dew spread ("clears a piece on a dew cell") or coins. (3) Crane swapped with a plain piece making a match that creates a special (for example a 5-match Orb): the Orb is made, the Crane takes off, the Orb is NOT set off by that take-off or flight, even if it falls into the Crane's emptied cell. (4) Hero booster as the move: specials made by its matches are safe too (the owner asked the Rules Keeper to confirm this against the GDD: **confirmed**; see IR-217 (7): a booster's matches resolve only after every waiting special has fired, GDD row 44 and Interaction rules › "Hero boosters on everything else", so no later fire can reach them).
Written as: **IR-217** (new); changed IR-39, IR-21 (rule line, test 2), IR-41, IR-48, IR-09, IR-42, IR-45, IR-49, IR-53, IR-36, IR-157 (6), IR-91, IR-92, IR-93, IR-94, IR-27, IR-187 test 6. The owner's five edge cases are answered in IR-217 or in OQ-305: (a) a made special in the path of a combo made by the same swap: cannot happen, a combo swap makes no match (IR-92, GDD row 124); (b) a made special hit by a flying Crane's landing cell: protected (IR-217 (2)); the dew-target-cell version is OQ-305 (b); (c) a made special on a Crane target cell: OQ-305 (b); (d) specials made by cascades after a Rocket or Firecracker: made after the waiting list is empty, so nothing can fire after them (IR-217 (7), test 6); (e) a Crane bump touching a Crane made this move: the bump reads only the board as the swap leaves it (GDD rows 138, 140), so the made Crane is never bumped (IR-217 (6), test 5); obstacles under or around it: OQ-305 (a).
**GDD rows the owner must edit** (the GDD is the owner's file; until then IR-217 is an owner decision overriding these lines, as for OQ-131). Line numbers are of `docs/gdd/zodiac-forest-gdd-final.md` today:
1. Rules clarifications **row 04** (line 242), "Special hit by another special | It fires too (a chain)…": add "A special made by a match in the same move is not set off by it (row 217 / OQ-304)." This is the main conflict.
2. Core gameplay › Rules (line 153) "Specials fire when swapped, tapped, or hit by another special", and **row 131** (line 369, the same words, owner decision of 5 Dec 2026): add "(a special made this move is not hit by it)".
3. Interaction rules › **"What a special hits"** (line 217) "Each cell it covers takes one hit, on the top layer only": add "A special made by a match in the same move is not cleared or set off by it".
4. Rules clarifications **row 34** (line 272) "Take-off counts as a special on its own cell": add "a special made this move that fell into that cell is left alone".
5. Rules clarifications **row 17** (line 255) "…if none, a seeded random piece": add "never a special made this move".
6. Rules clarifications **row 26** (line 264): does not conflict. Optionally add "A special made by that match is not set off by it".
7. Rules clarifications **row 18 / lines 256** (OQ-131 text "or hit by another special"): same short note as 2.
8. Optional clarity: Interaction rules › "Hero boosters on everything else" (line 229): add "A special made by the matches after a booster use is not set off by it".
No change needed: row 44, rows 138 and 140, Interaction rules › "Crane bump" (line 225), "Jade Orb + Jade Orb" (line 222).

### OQ-305 · Small readings made while writing IR-217 (made-this-move specials) — ANSWERED 26 Dec 2026 (Owner decision, chat 26 Dec 2026: defaults (a) to (e) kept)
**ANSWERED, Owner decision, chat 26 Dec 2026:** (a) the cell's obstacle layer still takes the hit and the cell still gets dew; only the piece is spared (option A). (b) A Crane may land on a made special's cell; the cell gets its dew and the special stays (option A). (c) Combo conversions are not covered (option A). (d) A special made on the winning move is ordinary once the finale starts (option A). (e) Gravity still applies (option A). IR-217 tests 2 and 9 are no longer PROVISIONAL.
The owner's rule (OQ-304) does not say five small things. Each has a default that IR-217 uses and a test marked PROVISIONAL.
(a) **The cell around a protected special** (IR-217 (5), tests 2 and 9). The owner says effects "do nothing to it" (the piece) and "surrounding cells clear as normal". An obstacle layer in the same cell (moss over it, goo or dew under it) and dew given to covered cells: Option A (default, in use): only the piece is protected; the cell takes its hit and gets dew like any covered cell (IR-09: pieces are not obstacle layers; IR-53). Option B: the whole cell is skipped by that special: no hit, no dew (then the Crane's take-off also gives its own cell no hit when the made special sits in it).
(b) **A made special on a Crane's chosen dew target cell, or a Crane landing on its cell** (IR-217 test 9; IR-48; owner: "does not count as a target of any Crane"). Option A (default, in use): the cell stays an uncovered dew target (targets are cells and obstacles, not pieces); the landing gives it dew but does NOT clear the made special. Option B: while a special made this move sits on it, that cell is not a valid target this move; the Crane picks the next goal cell, or the no-goal case (which also leaves the made special out, IR-49).
(c) **Specials made by a combo, not by a match** (IR-25, IR-94): converted Rockets, Firecrackers and Cranes of Jade Orb + Rocket / Firecracker and Crane + Jade Orb, and the 3 Cranes of Crane + Crane. The owner's list says "made by the swap's match or a cascade match or a booster's matches". Option A (default, in use): they are not "made by a match", so this rule does not cover them: a not-yet-fired converted special that an earlier line covers is set off, as IR-25 and IR-94 say today. Option B: protect converted specials too (they would then never chain inside their own combo).
(d) **The win finale** (IR-16, IR-109): Rockets fire after the move has settled (IR-56). Option A (default, in use): a special made on the last move is an ordinary special by then, so a finale line covering it sets it off as IR-16 says. Option B: protect it through the finale, which becomes part of "the move".
(e) **Gravity** (IR-217 (3)): "does not fall away" is read as "no effect removes it"; if the cell under it empties it falls like any piece (the owner's own test 3 has it falling into the Crane's cell). Option B: it never moves until the move ends (pieces would have to pass it), which the owner's test 3 contradicts, so not recommended.
Blocks: IR-217 tests 2 and 9 (marked PROVISIONAL); the rest of IR-217 stands.

### OQ-306 · Presentation numbers and readings for the P1 specials plan (IR-218 to IR-221) — OPEN, provisional defaults in use (26 Dec 2026)
Trigger: the owner approved plan P1 in `handoffs/animation-timing-log-2026-12-26.md`. The GDD does not answer these.
(a) **When a swapped Crane takes off.** The plan starts the take-off with the merge (flight overlaps merge, fall, refill). GDD › Rules clarifications row 26 says "any match it makes resolves first, then each special fires from the cell it sits in", and the event order is match, fall, refill, then `crane_takeoff`. Option A: keep that order on screen; the Crane waits lifted and visible (IR-218) and flies after the refill. Option B (the plan): the flight starts with the merge, 0.12 s in, events unchanged. IR-218 holds for both; no test fixes the take-off time.
(b) **What the 0.4 s of an `orb_fire` step measures** (IR-219 (7)). The plan has pulse 0.15 s + spread 0.15 s + flight 0.22 s = 0.52 s. GDD › Chain speed: "each chain step at most 0.4 s". Option A (default in use): count from the first ball's launch to the last landing (0.37 s); the pulse is the end of the glow wait. Option B: count the pulse too; then spread plus flight must fit 0.25 s, so the pulse or the spread must shrink (for example pulse 0.05 s, spread 0.10 s).
(c) **"Nearest first"** (IR-219 (4)). The GDD does not say how distance is measured. Option A (default in use): straight-line distance between cell centres, ties lowest then left-most. Option B: steps on the board (Chebyshev or Manhattan), same tie rule.
(d) **Does a made Orb keep a glow after it settles** (IR-221 (1))? GDD › Special created "0.25 s merge and glow", Still board "idle specials pulse at most 3%". Option A (default in use): glow only during the 0.25 s merge, then the ordinary idle look. Option B: every idle Orb keeps a soft low glow, so it reads as "armed" at all times (then IR-219's armed glow must be clearly stronger).
(e) **Owner numbers of IR-139 changed by the plan.** IR-139 (owner round 4): flight 0.25 s, spread at most 0.20 s, pop within 0.02 s. Plan: 0.22 s, 0.15 s, 0.05 s. Option A (default in use for plain Orb fires only): accept the plan's numbers. Option B: keep IR-139's numbers and drop the 0.4 s cap for the Orb (0.25 + 0.20 = 0.45 s, over the GDD cap), so not recommended.
(f) **Empty-cell aim of 0.15 s** (owner, this chat). IR-180 and the GDD row "Fall and refill" hold only 0.25 s. Option A: the 0.15 s stays a build aim, not a rule. Option B: add a rule "at most 0.15 s for a plain 3-match, 0.25 s elsewhere" (a P2 item; not written now). **ANSWERED 26 Dec 2026 (owner, animation task, Option A):** the GDD's 0.25 s is the rule, 0.15 s is the aim; written as IR-224 (a warning above 0.15 s, a failure only above 0.25 s).
(g) **"The Orb is the last picture removed"** (IR-219 (6), IR-220). The plan's dissolve ends 0.15 s after the last launch (0.30 s), but the last target's pop ends at 0.37 + 0.12 = 0.49 s. Option A (default in use): the Orb leaves no earlier than the last landing and its dissolve is allowed to end before the last pop's tail. Option B: the Orb's dissolve ends after the last target's picture is gone; the dissolve then overlaps the next step.
(h) see OQ-307.
Blocks: nothing is blocked; the tests of IR-219 to IR-221 use the default readings (a), (b), (c), (e), (g) and are marked PROVISIONAL.

### OQ-307 · Two Orb targets in one column land 0.1 s apart: does the fall wait for both? (IR-188 against IR-219 (5)) — OPEN, provisional default A in use (26 Dec 2026)
The two rules meet. IR-188 (1): a fall starts within one frame of its cell being gone. IR-219 (5): each target pops at its own ball's landing, so two targets in one column can go 0.1 s apart, and a piece that must land below both cannot start before the later one is gone. GDD › Feel and animation › "Fall and refill": "the pieces above a cleared cell start falling in the same frame ... a piece never pauses halfway down ... a cleared cell stays empty at most 0.25 s". The GDD does not say what a column with two clears at different times does; its 0.25 s limit is the only number, and 0.1 s fits it.
Option A (default in use): the one-frame start is per falling piece, measured from the last cell of its own path (IR-188 (1b), IR-219 (10)); the earlier cell may stay empty up to 0.25 s. No change to the balls.
Option B: the balls to one column land in the same frame (launched so their landings match), so a column's cells go together; costs a longer launch spread or a later first pop, and loosens the "nearest first" order of IR-219 (4).
Blocks: the `test_fall_start_ir188` "Orb tap" check must read per piece, not per cell, under option A.

### OQ-308 · Numbers and readings for the P2 and P3 plan (IR-222 to IR-225) — ANSWERED 26 Dec 2026 (Owner decision, chat 26 Dec 2026)
**ANSWERED, Owner decision, chat 26 Dec 2026:** (a) keep the 0.3 s limit on added hit-effect time (option A). (b) CHANGED from the default: the stagger of one group is capped at 0.2 s in total, not 0.4 s (spacing 0.2/(n − 1) s when n is over 7). (c) CHANGED from the default: the 0.25 s empty time is counted from the START of the pop (option B, 0.12 s stricter than IR-180's end-of-pop measure). (d) Yes, the old picture may fade for 0.12 s (option A).
Trigger: the owner approved P2 (fall and refill) and P3 (obstacle cross-fades). The GDD gives none of these numbers; its rows "Chain steps", "Chain speed", "Smooth playback" and "Fall and refill" give only the limits quoted in the rules.
(a) **How much the hit effects may add to a move** (IR-222 (3)). The plan says "the hit steps add less than 0.3 s to the planned length". GDD › Chain speed: "each chain step at most 0.4 s, a whole move at most 3 s". Option A (default in use): 0.3 s, the plan's number. Option B: no extra limit beyond the 0.4 s group cap of IR-222 (2) and the 3.0 s move cap.
(b) **Stagger on a big group** (IR-225 (3)). 30 ms per cell, 20 cells would start the last fade 0.57 s after the first. Option A (default in use): cap the last start at 0.4 s after the first (spacing 0.4/(n − 1) s above 14 cells). Option B: keep 30 ms always and let the move wait for the last fade (a move gets up to 0.17 s longer for 20 cells; the 3.0 s cap still snaps).
(c) **Where the empty time is counted from** (IR-224 (3)). GDD › Fall and refill: "a cleared cell stays empty at most 0.25 s"; the owner's round 9 text: "from the moment its piece is removed". With the fade layer a piece's picture dies from the pop's start but is gone only at its end. Option A (default in use): keep IR-180's measure (from the end of the pop, r). Option B: count from the pop's start, which is 0.12 s stricter (a Rocket + Firecracker cell empty 0.58 s today would then need 0.12 s less work).
(d) **Reading of "the old picture is not stale"** (IR-225 (7)). IR-164 and IR-201 say no frame after a hit shows the previous picture; the owner's P3 asks for both on screen for 0.12 s. Option A (default in use): the fading old picture is allowed until s + 0.12 s (plus its stagger). Option B: the old picture must be gone from the step's start and only the new one fades in (no cross-fade; contradicts P3).
Blocks: nothing is blocked; tests use the defaults and are marked PROVISIONAL.

### OQ-364 · Cart wheels: dust puffs and what "rim speed" means (IR-249) — OPEN (28 Dec 2026)
The handoff `handoffs/cart-wheel.md` says dust "can be used" at the base of each wheel and that the rim moves "at the same speed as the cart", but gives no puff size, count or radius.
(a) **Dust puffs during the roll-off.** Default in use: yes, one `fx_dust_puff.png` puff at the base of each wheel during beat 3, picture only, never blocks input. Option B: no dust.
(b) **Wheel radius for the rim speed.** Default in use: half the drawn height, 96 px on the 640 picture. Option B: the on-screen average of the squashed width and height (about 0.72 of that), which turns the wheel faster.
Blocks: nothing; IR-249 tests 4 and 5 use the defaults.

### OQ-325 · Frame-time gate: which levels and moves, and what "moving" means (IR-246, IR-247, IR-245) — OPEN (28 Dec 2026)
Owner did not answer on 28 Dec 2026; recommendations below are AI defaults.
(a) **The level and move list** (section 1). Default in use: the handoff's exact list (finale levels 1, 2, 3, 9, 12, 14, 23, 24, 28, 29, 35, 38; play inputs 2@6, 10@29, 14@12, 15@24, 16@26, 20@8, 22@24, 34@22, 36@14, 39@5), written into IR-246. Option B: a fixed fuzz set as IR-232 (levels 2, 3, 6, 10, 15, 18, 20, 21, 25 plus 22 and 39).
(b) **"Moving"**. Default in use: any frame in which a piece, special, effect or debris picture changes position, scale or alpha. Option B: only piece pictures (debris excluded, so the gap count ignores effects).
(c) **Real device**. A headless log is not a phone. Default: headless only, 130 ms. Option B: also a web export run on the owner's device.
Blocks: nothing; IR-245 to IR-247 use the defaults.

### OQ-324 · Debris numbers (IR-244, IR-245) — OPEN (28 Dec 2026)
GDD silent on particle counts; the handoff (section 4) gives no numbers either, only "cap per burst and per second, shorter life". Owner did not answer on 28 Dec 2026; AI defaults.
(a) **Caps and life.** Default in use: per burst 12, per second 150, life 0.5 s. Option B: per burst 8, per second 100, life 0.4 s (safer on phones, thinner look).
(b) **Shared budget.** Default in use: a move's total is 3 × the per-burst cap. Option B: a move's total is 2 × the cap, later bursts get a minimum of 2 particles each.
Blocks: nothing; PROVISIONAL.

### OQ-323 · Cart roll-off numbers (IR-243) — OPEN (28 Dec 2026)
(a) **Direction for a cart on the board's centre column.** Default in use: left (the first nearer-side tie goes to the left). Option B: right. Option C: toward the side with more free room at the time.
(b) **Total duration cap.** Default in use: 1.0 s from the last freed piece to the picture gone (animation-juice tunes the motion inside it; read 1.15 s by IR-285). Option B: 0.8 s. (29 Dec 2026: this is now only the length of the roll; the owner decided the cart blocks input 0.5 s at most and the build accepts input from the roll's start, IR-243 (iv).)
Blocks: nothing.

### OQ-322 · Finale order: does the 0.25 s empty limit apply, how long is the stagger, what gives at the 6.0 s cap (IR-240 to IR-242, IR-109) — OPEN (28 Dec 2026)
GDD › Feel and animation › "Win finale": "Leftover moves fire as rockets one at a time; each launches 0.15 s after the board settles from the last." GDD › "Fall and refill": "a cleared cell stays empty at most 0.25 s." IR-109 (owner, 21 Dec 2026) says fires start 0.08 s apart and their pictures may overlap; the 27 Dec owner text says each Rocket's tiles land before the next fires. These disagree.
(a) **Does the 0.25 s empty limit apply in the finale?** CLOSED BY THE OWNER 28 Dec 2026: the finale is an exception ("let it flow nicely"). A cell may stay empty while later Rockets are still to fire; instead: no empty cell under a piece when the first Rocket fires (IR-240), every fall lands before the next Rocket fires (IR-241), the finale ends within 6.0 s, and after the last Rocket's clears every cell is filled within 0.25 s. Written into IR-242.
(b) **The stagger between Rockets appearing** (IR-241). Default in use (coordinator, 28 Dec 2026): the GDD's 0.15 s between starts. Option B: 0.1 s.
(c) **What gives when many Rockets plus fall waits exceed 6.0 s** (N large). Recommended default: the 6.0 s cap and Skip win, the wait between fires is shortened to the floor of a fall stage, then falls are snapped (IR-171 (4a)); every Rocket still fires. Option B: raise the cap to fit N Rockets (e.g. 8.0 s).
(d) **IR-109 gap.** Default in use (follows the GDD, coordinator 28 Dec 2026): IR-241 wins over IR-109; the 0.08 s fire gap is replaced by "after the previous fire's landings". Option B: keep 0.08 s when a Rocket's clear needs no fall.
Blocks: nothing; (a) is closed; (b) to (d) use the defaults and IR-241 stays PROVISIONAL for them.

### OQ-313 · Numbers for the playtest B acceptance (IR-231 to IR-233, IR-222 (1a), IR-187 (3), (3a)) — OPEN except (j) ANSWERED 27 Dec 2026; (k) NEW, provisional defaults in use (27 Dec 2026; (f) to (i) added the same day from the animation agent's report, for the owner to confirm)
The owner's acceptance (playtest feedback B part 8) gives: no gap over 0.25 s with an empty cell (from the pop start), no standstill over 0.4 s between chain steps, falling and refilling overlap in time, obstacle fade 0.12 s. The coordinator's brief adds: no non-win move on levels 2 to 25 plans over 2.5 s, and the 25 percent overlap. The GDD gives only "chain step at most 0.4 s", "move at most 3 s with Skip, then a snap" and "no dead time over 0.05 s apart from named holds". The rest is open:
(a) **When a pass's target cell counts as "vacated"** (IR-231 (2)). Default in use: the first frame no live picture overlaps it by more than 25 percent (IR-233). Option B: the frame the previous piece's centre has left the cell.
(b) **What gives when a stage cannot fit 0.4 s at the floors** (IR-231 (4), test 3). Default in use: piece durations shorten to the fall floor of `STEP_FLOORS`; if still too long, the plan compresses and snaps as IR-171 (4a). Option B: the stage may run past 0.4 s up to the 3.0 s cap with no snap of falls (the owner's option (a) in the diagnosis: "never snap a fall, spawn or clear").
(c) **Gliding pieces: fade only, or fade plus shrink to 0.6x** (IR-187 (3)). The owner-approved plan P1b (26 Dec 2026) said shrink to 0.6x and fade over the last 0.05 s; IR-187 said "no shrink". Default in use: fade and shrink to 0.6x over the last 0.05 s. Option B: fade only.
(d) **N, the number of non-win moves allowed to snap** (IR-232 (4)). Default in use: 17 of 856 (2 percent) and none with 10 or more snapped steps; the diagnosis had 245 (29 percent) and 72. Option B: zero. Option C: 5 percent (43).
(e) **The 25 percent overlap** (IR-233). Default in use: more than 25 percent of the cell's area means not empty. Option B: 50 percent (stricter for the 0.25 s limit). The strict standstill reading (obstacle fades and pulses do not count as movement, IR-232 (3)) is also the diagnosis's choice; option B counts any screen change.
(f) **The cap for Jade Orb combo moves** (IR-232 (1)). GDD › Chain speed: "a whole move at most 3 s". The coordinator's 2.5 s is not in the GDD. Default in use (animation agent's report): a plan that holds a `convert` or `wave` step (Orb + Rocket, Orb + Firecracker, Orb + Crane, Orb + Orb) keeps the old 3.0 s cap; every other non-win plan is capped at 2.5 s. Option B: 2.5 s for all non-win moves, Orb combos included (the build would have to squeeze them harder or snap more). Option C: 3.0 s for all (drops the 2.5 s gate).
(g) **The plan keys the tests may read** (IR-231 (8)). The build added keys to the step dictionaries: `stage_f`, `slot_early`, `squash_early`, `round_with`, `glide_fade`. Default in use: the allow-list of plan keys now includes these five (test seams, not game rules). Option B: tests read only pictures on the built scene, never plan keys.
(h) **Staircase notation** (IR-231 test 1). The spec's cells are (row, column), but the test helper `tests/helpers/fall_stage.gd` writes `Vector2i(x, y)` with x = column, y = row (as the timing probe prints "6,2>7,3"). Default in use: the helper's reading, written out in IR-231 test 1 with both forms. Option B: change the helper to (row, column) and keep the spec's earlier text.
(i) **Last-frame alpha of a glide fade** (IR-187 (3a)). The brief suggested "alpha at the last rendered frame before the fade ends is at most 0.1". A linear fade over 0.05 s at 60 frames a second can have its last frame up to 1/60 s before the end, where alpha is 0.33, so 0.1 would fail on a correct fade by frame timing. Default in use (the Rules Keeper's wording): the picture is freed only in a frame at or after the fade's end, with alpha at most 0.05 and scale at most 0.7; the last rendered frame before the end has alpha at most 0.34 (one frame of the linear fade); and no picture is ever freed at alpha above 0.05. Option B: the 0.1 bound exactly as the brief says, which is true only if the fade's last frame lands within 0.005 s of its end (the build would have to end the tween on a frame boundary or the test must sample the plan, not the scene). Option C: no bound on the frame before; only the freed frame is checked.
(j) **Rocket chains: fire on time, or wait for the falling piece?** (IR-169 (7), IR-232 (2a), IR-233 (5)) — **ANSWERED, Owner decision, 27 Dec 2026: option C** (a new option, not A, B or the old C below): a set-off Rocket fires at contact + 0.12 s (IR-169 (2)) UNLESS its beam would cross a cell whose piece is still falling (started, not landed) at that moment; then it fires when the last such piece has landed (the wait ends as soon as that piece lands, no longer). Everything else keeps its timing. No exemption from the 0.25 s empty limit is needed; the provisional "lost-piece cell" exemption, its 1.0 s ceiling and tests 2a to 2c are REMOVED (IR-169 (7) rewritten, IR-232 (2a) and tests 2a to 2c removed, IR-233 (5) removed). **EXTENDED, Owner decisions, 27 Dec 2026 (second answer, chat):** (1) YES, extend option C: a set-off Rocket also waits for falls that come EARLIER IN LOGIC ORDER than its fire and have not started yet, if the piece falls into a cell of its beam (e.g. a Firecracker blast sets off a Rocket and the blast's staircase of falls starts after contact + 0.12 s: L20 seed 3 move 11 cell (6,7), L25 seed 1 move 8 cell (4,7)); it fires within 1/60 s of the last landing of any piece falling into its beam that the logic resolved before the Rocket's clear. A piece that starts exactly with the fire and is the Rocket's own refill does not count. IR-169 (7), the IR-189 hold list and IR-169 tests 1, 5, 8 to 13 are updated. (2) KEEP the 0.25 s empty-cell limit: IR-232 (2) and IR-233 are unchanged. Reading used for "earlier in logic order": the piece's `fall` step stands before the Rocket's `rocket_fire` step in the plan's event-ordered list (IR-169 (4)); tell me if the owner meant something else. **KIV fallback:** if the owner still sees problems after playtest, switch to option B below (the Rocket waits for the falling piece with no exemption); note that B as written waits for any falling piece named in the case, and the owner's C already limits the wait to pieces in the beam path, so which part of B the owner wants as the fallback should be confirmed if it is ever used. The text below is the history of the question. Earlier status: OWNER RECONSIDERING (the owner first said "fires on time", then paused). Conflict: IR-169 (2) "fires at c + 0.12 s ... Nothing else delays it", against IR-224 / IR-180 "a cleared cell stays empty at most 0.25 s" when a piece in the beam path is still falling (about 40 moves in the animation agent's fuzz, e.g. L20 seed 3 move 11, L25 seed 1 move 8; I could not find the "lost piece" text in section 9 of the timing log, so the case list comes from the coordinator). Option A (written as PROVISIONAL in the spec): the Rocket fires on time; a cell emptied under a piece still in flight is a "lost-piece cell" (identified from plan data in IR-232 (2a) (i) to (iii)), may stay empty up to a hard ceiling of 1.0 s (0.4 s fall stage + 0.4 s chain link + 0.12 s hop + one frame; the diagnosis's 2.4 s still fails) and must refill within one frame of when the logic's fall allows. Pro: chain stays instant, as the owner's round 8 item 3 wanted. Con: a visible hole up to 1.0 s, four times the GDD's 0.25 s, so a GDD number is loosened for one case. Option B: the Rocket waits for the falling piece to land (fires at max(c + 0.12 s, landing)); the 0.25 s limit has no exception. Pro: no hole, no GDD loosening. Con: the chain visibly pauses, against IR-169, and plans get longer (2.5 s gate risk). Option C: the exemption is kept but with a ceiling of 0.5 s.
(k) **What the plan does when the Rocket's wait would break the 2.5 s cap (3.0 s for Orb combos) or the 0.4 s standstill** (IR-169 (7), IR-232 (1), (3)). The owner's 27 Dec decision does not say. Default in use (proposal, PROVISIONAL): shorten the OTHER steps and gaps toward their floors first (IR-171 (3)); never shorten or snap the wait itself; the Rocket never fires before the last piece in its beam has landed; if the plan is still over the cap, the IR-171 (4a) snap applies to other steps as the safety net. A standstill cannot come from the wait (the falling piece is movement). Option B: allow the move to run past 2.5 s up to the 3.0 s IR-171 cap with no snap of anything, and report it as a failure of the IR-232 gate only. Option C: when the wait would break a cap, the Rocket fires on time (the old option A) for that move only, and the hole may exceed 0.25 s.
Blocks: nothing; the fuzz gate of IR-232 and the tests of IR-231 and IR-233 use the defaults and are marked PROVISIONAL. (j) is answered; (k) is provisional.

### OQ-312 · Orb + Crane: cells a converted Crane vacates at take-off refill only after its landing (IR-224 test 11, IR-188 (6), IR-180 (4)) — PARTLY ANSWERED 27 Dec 2026 (single plain Crane, Crane + Crane and own-column target: early fall accepted); Orb + Crane stays OPEN, provisional default A in use (26 Dec 2026)
**ANSWERED, Owner decisions, 27 Dec 2026 (chat, relayed by the coordinator), two conflicts that were listed as awaiting:** (1) **Crane + Crane:** the IR-131 reading wins over IR-224 test 13's old "still wait": pieces fall within one frame of the latest pop start of their cells and do NOT wait for the first Crane's landing. Now IR-224 (10) and test 14. (2) **A Crane aimed at its own column above its slot:** the early fall applies there too; the 0.25 s limit holds. This REPLACES the old test 13 (own-column case "keeps the old behaviour") and removes the exception in IR-224 (10) and in (b) below. The exact conflicts were: IR-224 test 13 / (10) "NOT covered ... Crane + Crane" against IR-131 "a column's pieces start to fall as soon as their own cells are cleared ... even when other effects (a Crane still flying) are still playing"; and IR-224 (10) "When the Crane's target is the start cell of a piece that would fall early, that Crane keeps the old behaviour" against IR-180/IR-224 "a cleared cell stays empty at most 0.25 s".
**Still open (c), small:** Crane + Firecracker (a Crane carrying a special) and Crane + Rocket are not named by either answer. Default in use: unchanged, they fall after the landing. Option A: same early fall as a single Crane. Option B: keep as is. Also open inside (2): where the landing's hit picture is drawn when its target piece has already fallen (default in use: the picture standing at the landing; this is option B of (b) below, which the owner's answer makes the rule; the old option C "only when the target is in another column" is dropped).
**ANSWERED, Owner decision, 27 Dec 2026:** for a single plain Crane, ACCEPT the early fall: when the Crane takes off, the pieces above its take-off slot fall at take-off (IR-224 (10), test 12); they do not wait for the Crane's landing. The 0.25 s empty limit of that slot counts from the take-off frame. This replaces default A for that case only. **Orb + Crane (the converted Cranes' vacated slots) is NOT changed:** default A below still holds, because the owner's decision names "a single plain Crane" and nothing in it conflicts with the Orb + Crane reading (several Cranes fly one at a time, so the slot's final fall comes after the last landing, GDD › Combos "Paper Crane + Jade Orb"). Not named by the owner, so unchanged (no early fall, the old behaviour): Crane + Crane, Crane + Rocket, Crane + Firecracker (a Crane carrying a special) and a bumped or set-off Crane. If the owner wants the early fall there too, say so.
**Still open, a consequence of the answer (PROVISIONAL default in use):** (b) **The landing target against the early fall.** The logic picks the Crane's target on the board as it is at take-off, and does one fall after the landing (events unchanged). A piece that falls early has moved from the cell the logic named. Default in use: the early fall applies to the slot's column and the columns joined to it by sideways slides that nothing else touches before the logic's fall (as the build does), and only when the Crane's target is not the start cell of a piece that moves early; otherwise that Crane keeps the old behaviour (fall after the landing, the slot held as IR-218 says). Option B: allow it always, and the view draws the target piece where it stands at landing (the beam or landing hits the picture, the logic cell is the start cell); the test would then compare only the final pictures. Option C: the early fall only when the Crane's target is in another column.
Original question (still read for Orb + Crane):
The logic does one final fall after every Crane has landed (GDD › Combos "Paper Crane + Jade Orb": the Cranes "fly one at a time to their own targets"; row 44 "Pieces fall and refill before each waiting special fires"). A converted Crane's slot is vacated at take-off, so the cell has no picture for the whole flight (0.4 s to 0.8 s, IR-132). GDD › Fall and refill: "a cleared cell stays empty at most 0.25 s" and Smooth playback "No dead time over 0.05 s apart from named holds". The GDD does not name this wait as a hold, and the 0.05 s row is not broken (the Crane is moving); but the 0.25 s row is, read literally, broken for 0.15 s to 0.55 s in these cells.
Option A (default in use, the coordinator's recommendation): the slot counts as held from take-off to that Crane's landing, the fall into it starts within one frame of the landing, and the 0.25 s limit counts from the landing. This loosens the GDD's 0.25 s for this one case.
Option B: an early refill piece falls into the slot at take-off, drawn with the held hidden refill pieces: two live pictures in one cell, an exception to IR-164 (5) and IR-177, and the final fall's pieces would have to match it.
Option C: keep the GDD's 0.25 s from take-off; the 5 falls at +0.45 s must then be changed in the plan (fall into the slot earlier).
Blocks: `test_fall_overlap_ir131` Orb + Crane reads option A; IR-224 test 11.

### OQ-311 · A cell holding a converted special (Orb + Rocket, + Firecracker, Crane + Orb): does the refill start at the pop, or when the special leaves? (IR-140 against IR-224, IR-188, IR-131) — OPEN, provisional default A in use (26 Dec 2026)
The GDD › Combos "Jade Orb + special" says "The converted pieces leave the board at once and their cells refill; each fires from the cell it was converted in, lowest then left-most, one at a time" (row 48 the same). It does not say when the refill piece is drawn. IR-140 (owner playtest notes B and C, 22 Dec 2026) keeps the converted special visible in its cell until its own fire, and says no refill picture is drawn in that cell meanwhile. IR-180 (4) and IR-188 (6) already exempt "a converted special's primed wait". GDD › Feel and animation › "Fall and refill" and "Smooth playback" (a cleared cell empty at most 0.25 s, no dead time over 0.05 s) do not name this case.
Option A (default in use): IR-140's hold wins. The cell is occupied by the special from its pop-in, so it is not empty; the one-frame start, the 0.12 s and the 0.25 s empty limit count from the frame the special leaves (IR-224 test 9). Pieces above wait for it (IR-188 (3)); a wait before the start is allowed. Cost: a refill may start 0.3 s to 1.0 s after the conversion, up to the whole fire sequence.
Option B: the refill starts at the conversion's pop and is drawn behind the waiting special (the special on the live layer above it, the refill piece under it), so the board refills at once and the special seems to stand on it. Cost: two live pictures in one cell (a new exception to IR-164 (5), IR-177), and IR-140's test "no refill piece is drawn in that cell" changes.
Blocks: `test_fall_overlap_ir131` Orb + Rocket reads P from the special's leaving frame under option A.

### OQ-310 · Cascade step band and early snap in the 3.0 s cap (IR-130, IR-171 (4a)) — OPEN, provisional defaults in use (26 Dec 2026)
Trigger: P2 to P4 are built; two tests disagree with the new timing.
(a) **Cascade step length.** IR-130 said a cascade step adds "0.3 to 0.45 s" (from the owner's video, "about 0.4 s"); IR-171 made 0.4 s a cap; GDD › Chain speed gives only "at most 0.4 s", and "Chain steps" says the next step starts the moment the previous lands. With the fall starting at the pop start (IR-224) a step is about one fall long (measured 0.29 s). Option A (default in use): 0.25 s to 0.40 s (cap from the GDD; floor = the shortest fall of IR-130, a sanity check that the cascade is animated). Option B: no floor, only the 0.4 s cap.
(b) **Early snap.** IR-171 (4) said unfinished steps snap at 3.0 s. The build snaps a step that cannot finish (start + floor after 3.0 s) at its own start, capped at 3.0 s. GDD › Chain speed: "if a move's animation runs past 3 s, every piece snaps to its final state and play continues". Option A (default in use, IR-171 (4a)): the early snap, same end state, no half-played animation cut at 3.0 s. Option B: the documented rule, play to 3.0 s and snap everything then.
Blocks: nothing; `test_move_feel_ir130` and `test_pop_scale_ir146` use the band of (a) A, and the compress test uses (b) A.

### OQ-309 · Numbers and readings for the P4 hero booster effects (IR-226 to IR-230) — PARTLY ANSWERED 26 Dec 2026 (Owner decision, chat 26 Dec 2026); (b) and (e) stay OPEN with the defaults below
**ANSWERED, Owner decision, chat 26 Dec 2026:** (a) icon over the target cell for Hoof, Tail and Peach, board centre for the Fan. (c) The announcement plus effect sits outside the 0.4 s chain-step limit; the whole move stays within 3 s (option A). (d) The Hoof's flat top is hidden by BOTH the entry from above the board edge AND the top fade. (f) Peach Toss is one peach at 0.35 s for 9 cells (option A default). (g) The Fan sweeps top to bottom (default). **NOT decided, defaults kept:** (b) the fade after frame 4 (at most 0.1 s) and (e) the shockwave tint, Tail scale, debris, and whether special fires get a ring (no ring; none written).
Trigger: the owner approved P4 and gave the announcement-pop instruction. The GDD gives no booster animation; it only forbids shake (Feel row "Screen shake") and sets "Chain speed", "Smooth playback" and "Match clear".
(a) **Announcement pop shape and place** (IR-226 (2)). Owner: "about 0.3 s". Default in use: grow from 0.5x to 1.0x, hold, shrink; 0.25 s to 0.35 s; over the target cell (board centre for the Fan). Option B: a fixed place on the screen (above the board, next to the booster button).
(b) **Frame 4 hold and fade** (IR-226 (4)). The art note: frames 1 to 3 about 0.05 s, frame 4 held 0.10 s to 0.15 s "then fade out" with no fade length. Default in use: fade at most 0.1 s. Option B: 0.2 s.
(c) **Is the announcement plus effect a "named hold" outside the 0.4 s chain-step limit?** GDD › Chain speed: "each chain step at most 0.4 s"; Smooth playback allows "named holds". The owner's announcement (0.3 s) plus frames (0.3 s) cannot fit in 0.4 s. Option A (default in use): the booster moment is player-started, not a chain step; it counts toward the 3.0 s move cap only; the plan's "added time at most 0.25 s" is dropped. Option B: the announcement overlaps frames 1 and 2 so the whole moment is at most 0.4 s (shorter than the owner's 0.3 s + 0.3 s).
(d) **How the Hoof's flat top is hidden** (IR-227 (2)). Owner: "bring it in from above the board edge or fade the top". Default in use: either works if the flat top is never visible over a board cell; fade = alpha 0 at the top row rising to 1 within the top quarter. Option B: require the board-edge entry only.
(e) **Shockwave tint, Tail Slam picture scale and debris** (IR-227 (3), IR-228 (1), (3), (4)). The art note says `fx_shockwave` is neutral white and tinted in code; the plan scales the tail to about 3×3 cells and reuses `fx_break_rock` / `fx_break_dust`. Default in use: a warm white tint, the tail canvas covering the 3×3 block, debris as IR-201's mapping. Option B: tint by the hero's colour (Kancil yellow for the Hoof, Binturong blue for the Tail); no debris. Also open: the art note suggests the ring "when a special fires"; the plan lists that only as optional, so no rule is written for it (Option B: add a ring at each Rocket, Firecracker and Crane hit).
(f) **Peach Toss: where the peach starts and how the 4 frames map onto the flight** (IR-229 (1), (2)). Plan: "a peach flies along the chosen line (0.25 s) at the Rocket's beam times"; IR-133's beam is 9 cells in 0.35 s, so the two numbers differ (0.25 s against 0.35 s). The GDD gives neither. Default in use: one peach from the line's first cell (reading order) to its last, one cell per 0.039 s (0.35 s for 9 cells), `peach_3` for at most two rendered frames mid-flight. Option B: two peaches from the tapped cell outward in both directions, each at the same pace, 0.25 s.
(g) **Feather Fan sweep direction and frame 4** (IR-230 (1), (2)). Plan: "a feather wave sweeps the board diagonally in 0.3 s"; art note: "scale them to the board width for the row or column sweep". Default in use: top row to bottom row in 0.3 s, `fan_4` moving with the front. Option B: diagonal from the top-left corner (frames scaled to the diagonal).
Blocks: nothing is blocked; tests of IR-226 to IR-230 use the defaults and are marked PROVISIONAL.
## UI fixes from the 27 Dec playtest (28 Dec 2026): OQ-350, OQ-351 (IR-280 to IR-284)

### OQ-350 · Which banner wins when two are due at once (IR-281) — OPEN
Handoff section 5 item 3 says only that a second banner shows "behind" the Peach Toss banner. IR-195 and OQ-280 (open) say the prompt, the nudge and the standing label may coexist. These disagree with "one at a time".
Option A: the newest replaces the older one; the older is not shown again. Option B: priority order (prompt over nudge over idle line); a lower one waits and comes back when the higher one is gone.
IR-281 states only "at most one, a new one replaces the old"; which kind may replace which waits for the owner.

### OQ-351 · Order of the win popup and the finale story scene (IR-284) — OPEN
GDD line 81: "Finales 25 and 50: after the level is won, on the board, after the win finale and before the win result screen". GDD row 148: "after the win (after the win finale, before the result screen)". IR-87 says the same. The task and handoff section 7 say the popup comes before the story scene ("the new order is in progress"). These disagree.
Option A: keep the GDD (scene, then result popup) and drop the order clause from IR-284. Option B: popup first, then the scene; the owner edits GDD line 81 and row 148, and IR-87 changes. IR-284's popup-always-shows part holds under both; its order part is not tested until the owner decides.
## Tutorial presentation, idle hint and hero facing (27 Dec 2026; IR-250 to IR-261; owner brief `handoffs/playtest-feedback-2026-12-26-b.md` part 1)

### OQ-326 · What ends stage 1, and does the banner leave with the hero? (IR-250) — OPEN, provisional default in use
Brief: "2. The hero leaves. The game's own pointer stays." IR-124: "any touch dismisses it". It doesn't say what makes the hero leave or whether the banner text stays on screen during stages 2 to 4.
Option A (default): a touch on the banner (IR-124) or the player's first action ends stage 1; hero and banner leave together, only the pointer stays. Option B: the hero leaves after a fixed time; the banner text stays until the player acts.

### OQ-327 · Hero overlap limit, centre tie and a short banner band (IR-252) — (a), (c) and (d) DECIDED/OWNER (28 and 29 Dec 2026); CLOSED for this test (29 Dec 2026); (b) still open with AI default
CLOSED FOR THIS TEST, DECIDED/OWNER 29 Dec 2026 (second round): the owner parked the mockup (no mockup now). OQ-327 is closed for this test once the banner and the hero pass at 412x915 and 538x802: the hero covers at most one board column, and the hero is 80% of the previous size, i.e. 0.52 of the board height (IR-251, already recorded). (d) DECIDED/OWNER 29 Dec 2026: the banner rule applies to ALL tutorials (not only 11, 23, 29, 36): about 90% of the screen width, never shrunk, may overlap the bottom board rows but never a booster button, the highlighted target or the hero, and the banner NEVER blocks touches to cells under it (only its own Skip button takes a touch). Rules: IR-300, IR-161, IR-124 (Option B of (d) taken; Option A withdrawn). The remaining small detail, what a touch on banner pixels over no cell does, is OQ-380 (e).
DECIDED/OWNER 29 Dec 2026: (c) is closed as a new option C: the banner keeps its full size (about 90% of the screen width, IR-300); if the space above the booster row is too small it may overlap the bottom board rows; it must never cover a booster button, the highlighted target (pointer and helping-swap cells) or the hero. Options A and B above are withdrawn. The hero is reduced to 80% of its size (0.52 of board height, IR-251), and the one-column cap of (a) is checked at 412x915 and at 538x802.
Numbers the engineer must measure and report (not yet known to the spec): at 412x915 and 538x802, the board's column width and the hero's opaque width at 0.52, and the covered sideways overlap; if the overlap is over one column at either size, STOP and report, since the hero would need to stay outside the board or be smaller (owner decision). Also the existing banner width share of the other tutorials (the test prints it, IR-300 test 2); if it is not about 90%, report it.
Open sub-point (d): the owner's "never covers a booster button" is applied to the four booster tutorials (11, 23, 29, 36). Other tutorials keep IR-161 (2) (the banner may cover the booster row outside the booster-needed state). Option A (default): as written. Option B: no tutorial banner covers a booster button.
Owner answer (28 Dec 2026): the hero is capped at one board column's width of overlap; banner placement stays as written in (c) default. The owner will send a mockup. (a) is FIRM in IR-252.
Brief: the hero "may overlap the board edge in step 1" and the board must never shrink. IR-161 (2): the banner sits in the band under the board. Not said: how far the hero may overlap; which side when the target is in the middle; where the banner goes if the band is too short now that the board can't shrink.
(a) Option A (default): at most 1 board column's width of overlap; Option B: up to half the hero's width.
(b) Tie or no target: Option A (default): hero on the left; Option B: the side opposite the last hero.
(c) Short band: Option A (default): banner text shrinks to its floor, then the banner may lie over the booster row even in the booster-needed state; Option B: the banner may lie over the board's bottom row (never a target cell).

### OQ-328 · How strict is "the player must do it"? (IR-254) — OPEN, provisional default in use
Brief step 4: "the arrow and hand show the target and the player must do it". IR-119 already makes the booster button the only allowed action in the forced booster step; nothing says other touches are refused for the second action.
Option A (default): other board touches and swaps are ignored until the target is done (Cancel still works). Option B: other moves are allowed; the pointer stays, and the step ends at the first matching action.

### OQ-329 · Closing line for steps with none in the file (IR-255) — OPEN, provisional default in use
Brief step 5: "The character closes the step ('Well done')". `data/tutorial/prompts.json` has closing moments only for some levels (for example `1.after_first_match`, the `after_first_use` lines).
Option A (default): a closing hero shows only where the file has a closing moment; nothing is invented. Option B: the owner supplies a closing line for every tutorial step (or one generic "Well done!").

### OQ-330 · Arrow for a one-cell target, and the arrow's place (IR-253) — OPEN, provisional default in use
Brief: "the existing double swap arrow … and the hand on the piece or pieces". The arrows are double-headed and fit two cells; a tap or booster target is one cell.
Option A (default): one-cell targets show the hand only; the arrow is centred between two swap cells. Option B: one-cell targets also show `ui_arrow_row.png` or `ui_arrow_col.png` under the hand.

### OQ-331 · What exactly wiggles in the idle hint (IR-257) — CLOSED 28 Dec 2026 for the conflict; the detail of which pieces wiggle stays an AI default
Owner answer (28 Dec 2026): hints use the tile wiggle only. The GDD rows that disagree (498/503 against 492) are resolved in favour of the wiggle, and the owner will fix those GDD rows. IR-257 is firm on this. Still an AI default (not asked): both pieces shake, amplitude and period left to the engineer.
Brief: "a wiggle or shake of the tile". GDD: "a valid swap wiggles". Not said: one tile or both, size, length, whether the hand also shows.
Option A (default): both pieces of the move shake sideways inside their own cells until a touch or move; no hand, no arrow. Option B: only the piece IR-149 calls the mover wiggles. The amplitude and period are left to the engineer inside "never leaves its own cell".
Also: GDD Feel table row 503 says "In the level 1 hint and every swap demo, only the two real pieces move; … they snap back" while row 492 says the idle hint wiggles. Read together: the level 1 start hint is a tutorial stage (swap demo, IR-253) and the idle hint after it is the wiggle. If the owner means the level 1 idle hint to stay a swap demo, say so.

### OQ-332 · Does a tutorial level's teaching swap stay first in the idle hint? (IR-258) — OPEN, provisional default in use
Brief: "Only moves that help a level goal." IR-111: a level with a `tutorial` block shows its `hint_cells` while that swap is legal, and IR-124 level 5's prompt waits for the first hint showing. A teaching swap (for example the Crane swap) may not hit a goal.
Option A (default): the teaching swap is wiggled first while legal, then the goal-helping rule. Option B: the teaching swap is treated like any other move (shown only if it helps a goal); the level 5 prompt then needs a different trigger.

### OQ-333 · What "helps a goal" means (IR-258) — OPEN, provisional default in use
Schema: every goal is an obstacle goal (`{"obstacle": "OBnn", "count": n}`, plus `"fragment": true`); GDD row 62 counts a unit when an obstacle is fully gone. The built finder counts a hit or clear in the swap's first resolve.
(a) Layer or unit: Option A (default): any hit on an unfinished goal's obstacle helps (a layer removed). Option B: only a finished unit (obstacle fully gone) helps.
(b) How far: Option A (default): first resolve only, as built. Option B: the whole move including cascades after refills, run on a copy of the board and the random stream.
(c) Drop items (OB11) and fragments riding them: Option A (default): only a collected item counts. Option B: a move that makes the item fall at least one row also counts.
(d) Enablers: Option A (default): a hit on an obstacle that blocks a goal but is no goal (moss over a goal piece) does not help. Option B: it helps.

### OQ-334 · Facing for other poses, other characters and single-sprite panels (IR-260, IR-261) — OPEN, provisional default in use
The table is exact for the `idle` pose (verified by eye, see IR-261 note). The cheer poses are almost fully front with props at one side. Not covered: the Monkey, the Rat, guardians; a story panel with one hero and no board.
(a) Option A (default): the table covers hero names only, by hero, for all poses; Option B: a table per sprite key (`HERO_<name>_<pose>`), the owner or art lead states each.
(b) Non-table characters: Option A (default): never auto-mirrored; Option B: the owner adds them to the table.
(c) One sprite alone: Option A (default): faces the screen centre; Option B: keeps its written `mirror`.
(d) Override flag name: default `"auto_face": false` on a story sprite entry; the owner may rename.

### OQ-335 · How hero height is measured (IR-251) — OPEN, provisional default in use
Brief: "hero height about 0.65 of the board's height". "About" has no number; hero and board height can be read several ways.
Option A (default): 0.65 within 0.05, hero = opaque pixel height, board = rows times cell size (no frame). Option B: hero = the sprite's whole canvas height, or board = frame height; ratio and tolerance restated by the owner.

### OQ-336 · GDD has no tutorial layout rows (IR-250 to IR-256, IR-260, IR-261) — CLOSED 28 Dec 2026 (Option B)
Owner answer (28 Dec 2026): the 26 Dec brief is the authority for tutorial layout; the owner will add tutorial layout rows to the GDD. The spec cites the brief until then. Original question follows.
The five-step format, 0.65 height, the constant board and the facing table are decisions in the 26 Dec 2026 brief, not in the GDD. CLAUDE.md puts the GDD first. Option A: the owner adds these rows to the GDD (suggested: Feel and animation, plus Rules clarifications row 98). Option B: the owner states the brief is the authority for these presentation rules and the spec cites it.
### OQ-314 · The GDD still puts the scene before the result screen (IR-234) — CLOSED 28 Dec 2026
OWNER ANSWER (28 Dec 2026): the owner edits the GDD row so the story scene comes after the win popup. The spec follows the owner's order (IR-234). The GDD text below is quoted for history and will be stale until the owner edits it.
GDD › Story › Story beats intro: "Finales 25 and 50: after the level is won, on the board, after the win finale and before the win result screen". Fairness rules: "on finales: the chapter poster, then the result screen". Owner decision 26 Dec 2026 (handoff part 2): "win finale, then the 'Level won!' popup, then the story scene, then 'Next level'". They disagree.
Option A (default, in use): follow the 26 Dec decision, and the owner edits the GDD rows (docs/ is owner-only). Option B: keep the GDD order and drop the 26 Dec decision.

### OQ-315 · Does "every level" move the start-of-level scenes too? (IR-234) — CLOSED 28 Dec 2026
OWNER ANSWER, FLIPPED 28 Dec 2026 (later the same day, `handoffs/playtest-2026-12-28.md` section 7): YES, every scene plays in the slot after "Level won!" and before "Next level", start-of-level scenes included; this is Option B below; the level 1 opening comic still plays at game start. IR-234 to IR-239 are changed to match (IR-234 now says which win each beat follows; open follow-ups: OQ-367). The earlier answer, kept for history: only the scenes that already play after a win move (the 16, 25 and 50 after-win scenes); start-of-level scenes stay (Option A).
Owner brief: "Order for every level: win finale, popup, story scene, Next level, booster choice, the level." Today only the beats of 16, 25 and 50 play after a win; 1 and 15 play before the board, and 7, 17, 20, 30, 35, 40, 45 right after Play (GDD Story beats intro, "never before Play").
Option A (default, in use): only the after-win scenes move; the others keep their moments. Option B: every beat plays after the win of the level before it (so level 7's scene plays after level 6's popup, before "Next level"), level 1's comic stays at launch. This makes a first-time key scene unmissable even when a fail ends the attempt, but changes GDD rows 7, 15, 17, 20, 30, 35, 40, 45.

### OQ-316 · How does the scene start after the "Level won!" popup? (IR-234) — OPEN, AI default (provisional) in use
Owner brief gives the order only. Option A (default): the scene opens by itself right after the popup has shown; "Next level" is not pressable until it closes. Option B: the popup has a button (e.g. "Continue") that opens the scene, and "Next level" appears after it.

### OQ-317 · The exact list of key first-time scenes (IR-235) — CLOSED 28 Dec 2026
OWNER ANSWER (28 Dec 2026): the key scenes are beats 7, 17, 25 and 30 exactly. So (a) the level 1 comic is not key, (b) beat_030 is key, (c) no new scenes are added. The text below is history.
Owner brief: "the Monkey introduction (beat_025), the first scene for each new obstacle and each new hero or booster". Derived default: beat_007, beat_017, beat_025, beat_030 (data field `key_first_view`). Open points: (a) the level 1 comic introduces the four heroes; GDD says "skippable". Option A (default): not key. Option B: key. (b) beat_030 (the gourd handover) is the first scene about the Water gourd and dew, though they debut at 31. Option A (default): key. Option B: not key. (c) Obstacle debuts at 4, 10, 13, 19, 31, 41 and the hero boosters at 11, 23, 29, 36 have no scene, so none is flagged. Option A (default): no new scenes. Option B: the owner asks for scenes there (new beat levels).

### OQ-318 · Mark every beat seen when it ends, not only key beats? (IR-237) — OPEN, AI default (provisional) in use
IR-87 default (c) (a rules-keeper default, not GDD text) marks a beat seen when it starts. The owner brief says a quit mid-scene is "not seen". Option A (default): only key beats are marked at the end; the rest stay marked at the start. Option B: all beats are marked at the end (a quit mid-scene replays any scene; the level 1 comic's IR-127 launch rule would change too).

### OQ-319 · A key after-win scene interrupted by a quit or a kill (IR-238) — CLOSED 28 Dec 2026
OWNER ANSWER (28 Dec 2026): an interrupted level 25 scene replays at the next Play press (Option A).
Level 25 is won, so it can't be replayed (IR-79), yet the Monkey introduction is unseen. Option A (default): the scene plays on the next Play press, before the booster choice. Option B: the scene is lost; the player never sees the Monkey introduction. Option C: it plays at the next app launch, before the home screen.

### OQ-320 · Is there any way to see a scene a second time? (IR-236, IR-239) — CLOSED 28 Dec 2026
OWNER ANSWER (28 Dec 2026, also closes the replay question OQ-310): no replay feature for now. Skip stays hidden on the first viewing of a key scene and comes back once the beat is in `seen_beats` (Option A).
Owner: "Skip comes back from the second viewing on." Today a seen beat never plays again (IR-87) and won levels can't be replayed (IR-79), so no second viewing exists for a key scene unless the first was interrupted (and then Skip is still hidden, since it is still unseen). Option A (default): no replay; the rule is correct but only visible after a future feature. Option B: add a story replay (e.g. a gallery on the home screen), which is a new feature and needs owner scope approval.

### OQ-321 · Does a fail screen ever show a scene? (IR-239) — OPEN, AI default (provisional) in use
GDD says only that a failed attempt never plays the finale scenes. It doesn't say whether any other scene shows on a fail. Option A (default): the fail screen shows no scene. Option B: a fail on a key level shows its unseen scene.

## Final visuals test, 28 Dec 2026: OQ-365 to OQ-376

Each question has a default A that the spec already uses (provisional, the owner may change it).

### OQ-365 · Pace: what "15 percent slower" scales, and which caps follow (IR-285, IR-286, IR-287, IR-288) — OPEN, provisional defaults in use (28 Dec 2026)
Owner: "Slow every piece movement by about 15%"; "raise [the 0.25 s empty limit] to about 0.29 s (0.25 s plus 15%)"; "Reference for a good pace: the rocket at 6:09 ... do not rush other things past it"; "Rockets feel rushed: about 15% slower than now". The GDD (Feel and animation, lines 485 to 506) still gives swap 0.12 s, pop 0.12 s, chain step 0.4 s, move 3 s, empty 0.25 s.
(a) **Caps.** The owner named only the 0.25 s limit. Option A (default): the other caps that bound a movement scale with it: chain step 0.4 s to 0.46 s, move 3.0 s to 3.45 s, non-win plan 2.5 s to 2.9 s, Crane floors 0.40 s to 0.46 s and 0.35 s to 0.40 s; the standstill limit (0.4 s, IR-232) and dead time (0.05 s, IR-165) stay. Option B: keep 0.4 s, 3.0 s and 2.5 s, which makes the plan compress the new slower steps back to near the old speed (against the owner's wish).
(b) **What scales.** Default A: every movement and effect travel (swap, fall, spawn, ball, beam, Crane hop, flap, arc, grow, glide, lantern float, cart roll-off). Not scaled: pop 0.12 s, cross-fade 0.12 s, landing squash 0.12 s (they are not travel and the GDD names them), finale stagger 0.15 s. Option B: scale the pop and squash as well (the GDD's 0.12 s then changes to 0.14 s).
(c) **Finale.** The finale cap of 6.0 s (IR-109) and the 0.1 s replaced-tile rule (IR-168) are not scaled by default A (the finale is "let it flow nicely", OQ-322 (a)); option B: 6.0 s to 6.9 s and 0.1 s to 0.115 s. IR-242 stays consistent either way, as its only 0.25 s number is check (4).
(d) **Reference rocket.** Playtest item 1 says keep the pace of the rocket at 6:09 (level 9, 18 moves left) and item 2 says rockets feel rushed. Default A: all rockets, that one included, become 15 percent slower than the current build; the build logs the 6:09 rocket's cells per second before and after so the owner can judge. Option B: that rocket's current speed is the target for all rockets.
(e) **What "wobble" is.** Default A: the overshoot and settle of the swap slide (IR-145's ease-out-back). Option B: also the landing squash after a fall (IR-147), which would make the switch cover more than the swap. Default value of `SWAP_WOBBLE_ENABLED` is true (current look).
(f) **GDD lines are now stale.** The owner edits `docs/`: swap and fall numbers (line 485, 487), chain speed (line 496), "cells empty at most 0.25 s" (lines 501 and 506). Until she does, the GDD says 0.25 s and the spec says 0.29 s; the spec follows the owner's order (as OQ-314).
(g) **Standstill.** IR-288 uses the 0.05 s dead time of IR-165 (1) measured on the built scene, and IR-232 (3)'s 0.4 s stays as the outer gate. Option B: replace the 0.4 s by 0.05 s everywhere (stricter than the gate was built for).
Blocks: the numbers in IR-285 to IR-288; `tests/` for IR-171, IR-231, IR-232, IR-233, IR-242, IR-130, IR-151 need their numbers updated (see the list in the report).

### OQ-366 · Question-mark pieces: caps and what they are (IR-294) — OPEN, provisional defaults in use (28 Dec 2026)
Owner: "many small question-mark shapes coming out at once ... keep it to a few pieces, spread over the cascade, not all in one frame. If they are a real piece type, tell us what they are." The GDD gives no puff count.
(a) Default A: at most 3 new puffs in any frame, 12 in a move, starts at least 30 ms apart per tile (IR-225's stagger), and 0 placeholder pictures on the board in any frame. Option B: per-frame 2 and per-move 8 (fewer, calmer).
(b) What they are is a finding for the crew: puff, missing-picture placeholder (IR-204 test 5 shows a placeholder for an unknown picture key) or a real piece type. If a placeholder, it is a bug and the fix is the picture key, not a cap.

### OQ-367 · Story slot follow-ups (IR-234, IR-302) — OPEN, provisional defaults in use (28 Dec 2026)
(a) **Two scenes in one slot.** The win of level 16 now holds beat 16 and beat 17. GDD Fairness: "After a win, at most 2 screens". Popup plus two scenes is three screens. Default A: scenes 16 and 17 play back to back in beat order as one story slot after one popup, and the rule is read as "the popup plus the story slot". Option B: beat 17 plays after the win of level 17 (its own level), so each slot holds one scene (this moves 17 later than the playtest wording, "the level 16 and 17 scenes no longer play before the final blast").
(b) **Which win a beat follows.** Default A (IR-234): a beat that used to play before the board or after Play follows the win of the level before it; a beat that played after a win follows its own level. Option B: every beat follows the win of its own level number (so beat 7 after level 7's win).
(c) **Saves already past a level.** A save that has won level 6 but not seen beat 7 under the old rules. Default A: the unseen beat plays at the next Play press, before the booster choice and the board, as IR-238 test 4 (from page 1, no Skip if key). Option B: it is never played (the Journal still lists it as "???").

### OQ-368 · Crane group: what "together" means (IR-289, IR-132, IR-158, IR-159) — OPEN, provisional default in use (28 Dec 2026)
Owner: "all 3 or 4 cranes fly up gracefully and away together, not one at a time with others stuck." IR-132 launches Cranes about 0.10 s apart (now 0.115 s); IR-158 test 1 and IR-159 test 1 have the Cranes fly one after another with a fall and refill between (the next Crane picks its target on the board as it then stands, IR-49). Default A: all Cranes lift together at one start, take off 0.115 s apart in logic order, and overlap in the air; targets, landing order and results are the logic's. Option B: take-offs in the same frame (gap 0), which needs the targets chosen before the earlier landings (a logic change, so it needs the owner's rule decision).

### OQ-369 · Tutorial pointing: the coordinates, the arrows, the closing moment (IR-298, IR-299, IR-301) — OPEN, provisional defaults in use (28 Dec 2026)
(a) **The level 4 example cannot be a legal swap as written.** The owner says "the blue fan at column 5, row 4, swapping with the peach at column 4, row 5". Those two cells touch only at a corner (a diagonal), so they are not a legal swap. In `levels/level_004.json` moss covers rows 4 to 6 (0-based), so whichever way the numbers count (0 or 1 based), the second cell is under moss (locked, cannot be swapped). Default A: the hint algorithm's own choice is pointed at and the listed cells are examples; the test asserts a legal helping swap that touches no item cell. Option B: the owner sends a corrected pair of cells.
(b) **Counting.** Default A: the owner counts columns and rows from 1 (the test reads them as x − 1, y − 1). Option B: from 0 as in the spec's (x,y).
(c) **Which arrows are removed.** The owner says "the red arrow in every tile-match tutorial (levels 1 to 6, 8, 12)". Default A: that is the swap arrow of IR-253 between the two cells; the Peach Toss line arrows (IR-194) and single-cell hands stay. Option B: every arrow picture is removed from every tutorial including level 29's lines (the lines are then shown by highlight alone).
(d) **Level 26 closing moment name.** The file has `26.start`. Default A: the second step is `26.after_first_collect` (the engineer may name it otherwise; the test reads the two texts, not the name).

### OQ-370 · Booster banner sizes (IR-300) — DECIDED/OWNER 29 Dec 2026 (width, hero); tolerance still PROVISIONAL
Owner (29 Dec 2026): every tutorial banner, including the booster tutorials (11, 23, 29, 36), is the same size as in the other tutorials: about 90% of the screen width, ribbon name tag, two readable lines; never shrunk to fit a band; it may overlap the bottom board rows but never a booster button, the target or the hero. Every tutorial hero is 80% of its current size (0.52 of board height). The old defaults (80% width, 70% width) are withdrawn. Rules: IR-300, IR-251, IR-252, IR-161, IR-255.
Still open (small): "about 90%" is written as 0.87 to 0.93 and the hero tolerance as 0.48 to 0.56 (AI default). If the existing banners measure differently (the test prints them), the owner or engineer reports the real number and the spec follows it.

### OQ-371 · Pause menu: restart, the life line and reaching screens from a level (IR-313, IR-317) — (a2) DECIDED/OWNER 29 Dec 2026; (a), (b), (c) still OPEN with provisional defaults (28 Dec 2026)
(a) **Restart.** The GDD has no restart. The pause line says "Quitting or restarting uses up a life". Default A: restart is a quit (a fail, IR-38) followed by a new attempt with a new seed; refused at 0 lives after the loss (the player goes home). Option B: restart costs nothing the first time.
(a2) **Booster choice on Restart — DECIDED/OWNER 29 Dec 2026 (Option B).** Owner: from level 16 on, Restart always shows the booster choice before the level restarts; before level 16 it restarts at once. Nothing is switched on when the choice opens (GDD › Rules clarifications row 133: "nothing is switched on when the screen opens, retries included"). Rules: IR-313 (tests 5 to 8), IR-95 (note). The old text, "Restart skips the booster choice (provisional, AI)", is withdrawn. A new open point from this is OQ-378.
(b) **The line on finales and during unlimited lives.** A fail there costs no life (GDD rows 70, 91). Default A: the line is hidden there. Option B: always shown.
(c) **Screens from a level.** The final test brief says "every screen in item 8 opened from the landing page and from inside a level", but the pause menu has only Resume, Restart and Quit. Default A: Journal, Guardians, How to play and Settings open only from the landing page; inside a level only the pause menu and the three result popups exist. Option B: add a Settings or How to play button to the pause menu (the owner said no sound switches there).

### OQ-378 · Leaving the booster choice opened by Restart without starting (IR-313 tests 5 to 12) — DECIDED/OWNER 29 Dec 2026 (second round)
DECIDED/OWNER 29 Dec 2026: Restart from level 16 on always shows the booster choice WITH a Back button. If no move was made before the Restart, no life is used and Back returns home with nothing lost (GDD row 97: "Everything: the save returns exactly to how it was before the attempt (booster use or coins, the streak chest, any booster it unlocked, a story beat it marked seen); back to the screen it started from..."). If at least one move was made, the life is spent at the Restart and Back goes home without taking a second life. Start begins a new attempt under the normal life rules (a Start after a spent life does not charge another life; a Start after a no-move Restart uses none until the normal rule applies to the new attempt). Neither Option A nor Option B below was taken as written; the owner's answer is a Back button (Option B) with the no-move refinement. Rules: IR-313 (tests 3, 5, 6, 8 changed; tests 9 to 12 new). Follow-up details: OQ-380 (a) to (c).
Old text for the record: The GDD (row 133, Booster choice screen) describes taps on items but no Back or Cancel, and the owner's Restart decision (OQ-371 (a2)) says only that the choice shows before the level restarts. With Restart the life is already used up when the choice opens (IR-38), so a way out matters. Option A: no way out; the player must press Start (with nothing on if they want) and the new attempt begins. Option B: a Back button that goes home (the attempt is already counted as a quit, so no second life is lost). The spec adds no rule until the owner answers.

### OQ-372 · Journal and replay reverse the "no replay" answers (IR-310, IR-307, IR-239) — OPEN, provisional defaults in use (28 Dec 2026)
(a) OQ-310 and OQ-320 were answered "no replay feature for now" on 28 Dec; the Journal and "Replay the opening story" are a replay feature, decided later the same day. Default A: the later decision wins; a replay changes no progress and the game never opens a seen scene by itself. Option B: confirm the earlier answer and drop the Journal's Replay buttons.
(b) **Level 4.** The Journal list in the playtest has a level 4 scene; IR-235 says `beat_004` is deleted or unplayed (OQ-303) and IR-234 lists no beat 4. Default A: the Journal lists exactly the beat files that exist and play, so a level 4 row appears only if `beat_004.json` is revived. Option B: the owner confirms beat 4 is a scene and the story file is added.
(c) **"Reach Level N".** Default A: N is the beat's own number as listed (the scene itself plays after the win of the level before, IR-234). Option B: N is the level whose win plays it.

### OQ-373 · Story panel details (IR-303, IR-304, IR-305) — OPEN, provisional defaults in use (28 Dec 2026)
(a) **Facing of Peafowl cheer.** The audit says it looks slightly left; IR-305 puts it in the LEFT row. Default A: as the audit. Option B: treat as FRONT.
(b) **`beat_025` panel 1 speaker label.** The note says the label "Red Panda" sits over a line drawn with Kancil left and Red Panda right. Default A: no change (the owner said not to change beats beyond the seven edits). Option B: the label is checked against the line and corrected by the owner.
(c) **Peafowl fan size.** The art note says scale her up about 10 percent in the story if she looks small. Default A: no scaling; the owner judges on screen. Option B: scale 1.1 on `HERO_peafowl_fan`.

### OQ-374 · Landing page and Settings details (IR-306 to IR-309, IR-311, IR-314, IR-316) — OPEN, provisional defaults in use (28 Dec 2026)
(a) **Texts.** Kancil's welcome line and the exact chapter text are not given. Default A: the line is IR-127's first-visit and later-visit lines; the chapter text is "Chapter 1" for levels 1 to 25 and "Chapter 2" for 26 to 50. After level 50 is won the button reads "All levels won" and is disabled (IR-107 (e): Play does nothing). Option B: the owner writes the lines.
(b) **Switch defaults.** Default A: all three on for a new player.
(c) **AI-use screen.** ANSWERED 29 Dec 2026 (owner/art handoff, screen-texts-2026-12-29.md section 5): the short line is given; see IR-307 and OQ-379 (a). Earlier text: the owner writes the wording; default A was a placeholder line.
(d) **"Audio buses".** The owner says Music, Sound effects and Vibration on separate audio buses. Vibration is a haptic call, not sound. Default A: two buses (`Music`, `SFX`) and Vibration as its own saved flag. Option B: a third silent bus named `Vibration` that the haptic call reads.
(e) **What New game erases.** The dialog names levels, fragments and guardians. Default A: also coins, lives and the tutorial and story marks (IR-138); the three audio switches are kept. Option B: also the switches; or only levels, fragments and guardians.
(f) **Guardians at 8 of 8.** Default A: the line reads "The Rat is awake" and the pips are all filled. Option B: the card changes to the restored statue (art later).
(g) **Result popups.** Quip text and hero poses for won, worried and try again: default A: the existing hero quips and poses (cheer, worried, and the idle pose for try again); art swaps later.

### OQ-375 · Lanterns: starting hits and size (IR-270, IR-275, IR-318) — OPEN, provisional defaults in use (28 Dec 2026)
(a) **Hits left against hp.** The handoff says "hits needed = screen hp + 1, as before; only level 40 has hp 3, so only level 40 starts at 3" and "only level 40 shows the patchy picture". With hits needed = hp + 1, hp 1 starts at 2 (`open`), hp 2 starts at 3 (`closed`) and hp 3 (level 40) starts at 4. The level files hold hp 2 lanterns on levels 10, 15 and 22, so they would also start `closed`, and level 40's picture at 4 hits is not in the handoff table. Default A: 3 or more hits left shows `closed` (so levels 10, 15, 22's hp 2 lanterns start `closed`, and level 40's start `closed` and stay `closed` after the first hit); no hit counts change. Option B: the owner means level 40's lanterns need only 3 hits (a level data change, against "No rule changes"); or hp 2 lanterns also show `open` at the start (3 hits left shows `open`).
(b) **Sprite scale.** The art is about 24 percent bigger. Default A: the engineer finds the one scale at which no lantern overlaps its neighbours (IR-318) and tells the owner the number. Option B: the owner names the scale.
(c) **Optional pulse.** The handoff allows a pulse under 10 percent brightness on `lit`. Default A: none (not tested). Option B: add it.
(d) **Level 10 line.** IR-277 and OQ-362 stay as they were; the words "tear" and "torn" are not player text.

### OQ-376 · Reproducing the 17 stuck moments, and the lantern order against the empty limit (IR-292, IR-296) — OPEN, provisional defaults in use (28 Dec 2026)
(a) **Lantern first, then the piece.** The owner wants the lantern to lift away before a piece comes into its cell (row S11). The float is about one cell in about 0.4 s, and the empty limit is 0.29 s from the pop start (IR-287), so a fall that waits for the whole lift could break the limit. Default A: the piece may start once the lantern's first lift frame has drawn, timed so the two never overlap by more than a quarter of a cell; the cell counts empty only while no live piece overlaps it (IR-233 (2)). Option B: the lantern's float is made quicker (about one cell in about 0.25 s) so the lantern has left before the empty limit runs out. Option C: the lantern lifts first and the empty limit is waived for lantern cells.
(a2) **DECIDED 29 Dec 2026 (OWNER DECISION: approved with changes; replaces the earlier AI provisional default).** The float rises at most 0.25 of a cell and fades over exactly 0.25 s (accept 0.22 to 0.25 s); the light-up step is 0.12 s cross-fade + 0.25 s float = about 0.37 s (accept 0.34 to 0.40 s); ONLY the lantern's own cell waits: the pieces that must enter that cell are held until the float's last frame, every other column and cell keeps moving (no whole-board hold). Also owner-requested: the fuzz run prints (a) the longest single empty-cell time and (b) the count of moves where the whole board stands still over 0.3 s while something resolves (informational; the pass/fail standstill limit stays 0.4 s). Earlier AI wording kept for the record: no piece enters or passes through the lantern's cell until the float has finished; the float never overlaps a neighbouring piece by more than 0.25 of a cell at any frame; the float counts as movement for IR-288 and the 0.4 s standstill check; the lantern picture/float counts as occupying its cell, and the cells above a held lantern are not "empty" while their piece waits, for the IR-287 limit. This is Option C of (a) limited to lantern cells (IR-273, IR-274, IR-296). Option B (quicker float) is no longer needed. Owner may reverse.
(b) **Boards.** The playtest gives only level, moves left and video time, not seeds or boards. Default A: the test engineer reproduces each row on the nearest scripted position of that level and says so; a row that cannot be reproduced is listed with its reason (IR-292 test 2). Option B: the owner sends the save or the exact moves.

### OQ-377 · Empty-cell limit against the 15 percent slower pace: keep the 0.2835 s fall floor or speed pieces up? (IR-287, IR-232 tests 2 and 2a) — DECIDED/OWNER 29 Dec 2026 (second round)
DECIDED/OWNER 29 Dec 2026: keep the current slower pace (Option A, the 0.2835 s fall floor stays). Condition, now PASS/FAIL (replaces "informational only"): the longest single empty cell stays under about 0.5 s (`EMPTY_CELL_MAX` 0.50 s), EXCEPT while a lantern is floating away (only the lantern's own wait, IR-296). The 0.4 s whole-board standstill stays. The engineer must explain the 2.54 s empty cell (level 20, seed 1, move 9, column 3, row 7) and say whether the 0.40 s stall on level 25, seed 4, move 17 is the lantern wait (IR-287 test 7). Rules: IR-287 (rule, tests 5 to 7), IR-232 (test 2, 2a). The exact cut-off reading of "about 0.5 s" is OQ-380 (g). Old text for the record:
Facts: after slowing every piece 15 percent, about 196 of 894 fuzz moves have a cell empty over 0.29 s (baseline at the old pace: 41; the gate already failed at baseline). IR-287 says "A cleared cell stays empty at most 0.29 s". The owner said smoothness is judged by each piece's pace, not by a time limit for the cascade.
Default in use (producer, PROVISIONAL): IR-287 stays 0.29 s as the target for ordinary single cascades; the fuzz gate's empty-cell count (IR-232 tests 2 and 2a) is INFORMATIONAL ONLY, a KNOWN, ACCEPTED failure; the count is reported each run.
Option A: keep pieces at the 0.2835 s fall floor (each piece's pace stays as is); accept the fuzz count, or raise the limit to a figure the owner names for multi-step cascades.
Option B: speed pieces up (shorter fall or earlier starts) until the fuzz count falls to a number the owner names (for example the old 41 of 894), at the cost of the 15 percent slower feel.

### OQ-379 · Screen texts of 29 Dec 2026: combo table size and small gaps (IR-312, IR-314, IR-315, IR-316, IR-307) — (b), (c), (d) DECIDED/OWNER 29 Dec 2026 (second round); (a) credits fine as is; (e) still open with provisional default
DECIDED/OWNER 29 Dec 2026 (second round): (b) keep 8 rows on the Combos screen; the GDD table has 9, the screen merges Crane + Rocket and Crane + Firecracker; no change; closed (IR-312). (c) the win button shows the total ("+35 coins" for 3 finale rockets) with a small line below it, "20 for the win, 15 for 3 finale rockets"; with 0 rockets the line is "20 for the win"; closed (IR-314). (d) "Offer k of 5" becomes "Continue k of 5"; closed (IR-315). (a) Credits are fine as they are, no change (IR-307). Old text for the record:
(a) **Short AI line.** The handoff says the short line goes in "Settings, About, and the credits", but its credits block (section 4) has no such line and the Settings screen has no "About". Default A (owner's instruction): the credits block is verbatim without the short line; the short line is the AI-use screen in Settings (IR-307). Option B: add the short line to the end of the credits block.
(b) **Combo table size.** Handoff section 1 lists 8 Combos rows (Crane + Rocket or Firecracker merged). IR-312 before this change said one entry per row of the GDD combo table, and earlier work read that table as 9 rows (IR-22 to IR-27, IR-91, IR-93, IR-94). The handoff says "If a number here and the game disagree, the GDD wins; tell art." Default A: the screen shows the handoff's 8 rows as written; the owner confirms the GDD combo table (does it have 8 or 9 rows, and is the merged Crane row the only difference). Option B: the screen shows one row per GDD row (9), splitting Crane + Rocket and Crane + Firecracker.
(c) **Win button amount.** Handoff: Next level "Shows '+20 coins' (plus 5 per finale rocket)". Default A: the shown number is the total, 20 + 5 per rocket (for example "+35 coins"). Option B: always "+20 coins" with a second line "+5 per finale rocket" and the count. The old popup's separate "bonus rockets" line is dropped either way.
(d) **"Offer k of 5".** The handoff's buttons list does not mention it. Default A (owner's instruction): keep "Offer k of 5". Option B: remove it.
(e) **Lives "n / 5" on the failed popup.** The handoff's failed table does not mention it. Default A: keep it (IR-316). Option B: remove it. Also, the "No lives left" popup is now its own pop-up with its own title; default A: it shows when a fail takes lives to 0 instead of "Level failed", as IR-316 tests say.

### OQ-380 · Small gaps left by the owner round of 29 Dec 2026 (second): Restart without a move, banner touches, the 0.5 s cut-off, rocket text (IR-313, IR-300, IR-161, IR-124, IR-287, IR-314) — OPEN, provisional defaults in use (29 Dec 2026)
(a) **Restart before level 16 with no move.** The owner's rule (no move, no life) was given for Restart from level 16 on, where the choice and Back exist. Before level 16 Restart starts the new attempt at once. IR-313 (a) says only "from level 16". Option A (default, as written in IR-313): before level 16 the Restart keeps IR-38 (a quit uses up a life) even with no move. Option B: the same no-move rule (no life) at every level, so a Restart before any move is free everywhere. Also unsaid: Quit level with no move (IR-38 says quitting counts as a fail); default A: unchanged.
(b) **What counts as "a move".** IR-313 reads it as the moves counter below its start value (an accepted swap or a special tap). Not said: a hero booster use (it may cost coins, not a move), a bought continue (+5 moves), or a pre-level booster paid at Start. Option A (default): only a spent move counts; hero booster use and a bought continue also count as "a move was made" (so the life is spent). Option B: only the moves counter counts, a booster use alone does not. Also: on a no-move Restart then Back, is a pre-level booster already paid at the first Start refunded (GDD row 97 says a cancelled attempt gives back "everything")? Option A (default, tests use untouched coins): no refund, the attempt was started and its items placed (IR-83). Option B: the coins are refunded.
(c) **The pause line.** "Quitting or restarting uses up a life." (IR-313) is now untrue for a no-move Restart. Option A (default): the text is unchanged (the owner's wording). Option B: the line is hidden or changed until a move is made.
(d) **Locked booster buttons.** The owner says the banner never covers "a booster button". IR-161 (2) used to allow faint locked buttons behind the banner. Option A (default): every booster button drawn, locked or not, is kept clear. Option B: only unlocked (usable) buttons are kept clear.
(e) **Touch on banner pixels over no cell.** The banner never blocks a touch to a cell under it, and only its own Skip button takes a touch. A touch on banner pixels that is over no cell and not on Skip (the ribbon, text, margin outside the board): Option A (default): it does nothing, the banner stays. Option B: it dismisses the banner as the old rule did. Also: levels with no "Skip link" (IR-119 has one on forced booster steps only): Option A (default): no new button is added; the banner is dismissed by the first move or a touch that reaches the board or the booster row. Option B: every banner gets its own small Skip button.
(f) **Banner overlap of rows.** The owner allows the banner to cover bottom board rows but not a target. Not said: how many rows at most. Option A (default): any number of bottom rows that does not touch a target, pointer or hero rect. Option B: at most 2 rows.
(g) **"About 0.5 s".** IR-287 reads it as: 0.50 s or more fails, 0.49 s passes (`EMPTY_CELL_MAX`). Option A (default): that. Option B: the owner names another figure (for example 0.55 s) or a tolerance.
(h) **Singular "rocket".** The owner's line for 3 rockets is "20 for the win, 15 for 3 finale rockets". For 1 rocket: Option A (default): "20 for the win, 5 for 1 finale rocket". Option B: always "rockets".

### OQ-381 · Small gaps left by the 29 Dec 2026 playtest fix list: level 50 label, Red Panda poses, beat 4, bounce aftermath, hero size basis, banner vs move, Monkey height, Orb whirl cap (IR-320 to IR-335) — OPEN, provisional defaults in use (29 Dec 2026)
(a) **Level 50 button label.** GDD row 181: "Level 50 has no Next level, so its pop-up carries a button that starts the scene and the celebration". It gives no label. Option A (default, AI PROVISIONAL, IR-323): "Thank you, come back soon!". Option B: the owner names another label (for example "Finish the story"). Also unsaid: whether the popup keeps a Home button after the celebration; default A: yes, as IR-234 test 5 said.
(b) **Red Panda and other front-on poses.** GDD row 182: "a directional pose of the same feeling is used or a new pose is made". Only Red Panda `ready` looks right; every other Red Panda pose is front-on. Option A (default, IR-327): a panel whose pair has no directional pose of the same feeling goes to a printed MISSING_POSES list, the test stays pending, and the owner generates the pose. Option B: until the new poses exist, use Red Panda `ready` (mirrored on the right) in every Red Panda panel, accepting that the feeling differs.
(c) **Beat 4 and what happens to a touched special after its bounce.** (i) `data/story/beat_004.json` is never played (IR-87), yet the audit lists beat 4 panel 1 as failing. Option A (default): IR-327 checks every `beat_*.json` file, so beat 4 is fixed or listed like the rest. Option B: the old file is excluded from the check. (ii) GDD row 184 says a touched special bounces and returns; GDD row 04 says a set-off special is lifted off the board and waits on a shared list. Option A (default): the bounce is the contact reaction, the special returns to its cell, and then the lifted hover of IR-142 / IR-166 (5) continues as before. Option B: the bounce is the whole reaction and the special waits on its cell, unlifted, until it fires.
(d) **"80% of its original size".** IR-251 said the old 0.65 of the board height was reduced to 80 percent (0.52). The owner now removes the 0.52 placement but keeps 80 percent of the original. Option A (default, IR-325): the original is the 0.65-of-board-height size, so the drawn height stays about 0.52 of the board height, tolerance 0.04, and only the placement rule is gone. Option B: the original is the size of the 28 Dec build's sprite scale, which the engineer reports and the owner confirms.
(e) **Banner standard place vs the demonstrated move.** GDD row 179 says the banner is at the bottom, always the same size, and never covers the cells of the move. If a move sits so low that the standard bottom place would cover it (small or short screens), the GDD does not say which wins. Option A (default): the banner keeps its size and moves up just enough to clear the move cells (its place changes, its size does not). Option B: the banner stays at the bottom and the hint swap is chosen away from the covered rows (IR-299). Also, what counts as "the move" for the four booster tutorials is read in IR-325 as the target cell plus the Peach Toss pop-up cells and line arrows; the owner confirms or narrows it.
(f) **Monkey height.** GDD row 182: the Monkey is "the tallest, up to 1.5 times a hero (set at 1.4)". The 1.4 is applied to the 512 px canvas scale (IR-328), but visible heights vary 353 to 474 px between hero poses and the Monkey's own art may fill its canvas differently, so a Monkey pose might not come out taller than the tallest hero pose. Option A (default): the test prints the heights and, if a Monkey pose is not taller, the engineer reports it and the owner decides. Option B: the ratio is raised up to 1.5 for that case by the owner's word.
(g) **Orb whirl and the 3.0 s cap.** GDD row 184 sets the three whirling rounds and says nothing about the plan length of IR-129 (0.8 s to 3.0 s) for Orb + Orb. Option A (default): the whirl is a hold outside IR-129's 3.0 s, which counts only the wave and balls after it. Option B: the 3.0 s includes the whirl, so the wave and balls must fit in the remaining 1.65 s. The length 1.35 s itself is AI PROVISIONAL (owner range 1.2 to 1.5 s).
(h) **Moments of 4e not specified as rules.** The hangs and rushes list (playtest 29 Dec 2026 section 4e) asks for a reproduction report, not a rule. No IR was written for it (IR-287 and IR-232 still hold); say if you want the 17 or so timestamps added to IR-292 as regression cases.

### OQ-382 · No-flash on specials: what counts as a flash, and how a Rocket and a Firecracker start (IR-331, IR-170, IR-142) — OPEN, provisional defaults in use (30 Dec 2026)
Owner decision of 30 Dec 2026: no white flash on any special at any time. The rest is not said.
(a) **Flash against effect picture.** The owner keeps "blast effect pictures (explosion art, dust, beams)". Option A (default, IR-331 scope): a flash is any change of the special's own picture, or an overlay on its cell tile, to white or a bright tint for a short time; anything drawn as a separate effect node (explosion, dust, beams, balls, rings, sparks) stays. Option B: also forbid any bright full-cell burst behind or over a special's cell at its fire time, even as a separate effect node (the explosion art then must not be a white-filled disc).
(b) **Jade Orb idle glow and the glow before its balls.** IR-219 has the Orb glow and pulse at its list turn before the first ball. Option A (default): that glow is the `orb_glow` effect picture, it stays, and the Orb's own picture is not brightened. Option B: the glow before the balls is also removed, so the Orb fires at once (IR-219 would be changed).
(c) **Rocket and Firecracker at their own fire.** The owner allows a Rocket to bounce then shoot, or shoot at once, and a Firecracker to explode at once. Option A (default): both allowed in tests; IR-331 test 7 accepts either. Option B: the owner picks one (bounce then shoot, or no bounce) so the plan has one fixed timing.

### OQ-383 · Facing check: "not both front", and Monkey rows not re-checked (IR-327, IR-305) — (a) ANSWERED 30 Dec 2026 (Option A, closed); (b) OPEN, default in use (30 Dec 2026)
Owner decision of 30 Dec 2026: truly front-on is acceptable; slightly turned pictures have a direction; the producer classifies by eye. GDD row 182 says: "a front-on picture does not count as facing". The owner relaxes this for truly front-on pictures. Not said: two front-on pictures in one panel.
(a) **Both characters F.** ANSWERED, CLOSED (owner decision, chat 30 Dec 2026): Option A. A panel with both F FAILS; at least one must visibly turn toward the other, if a pose allows it. A deliberate exception is only a one-line "allowed" note on that single panel, never a general relaxation (IR-327). (Option B, both F passes, was not chosen.)
(b) **Monkey rows not re-checked.** (UPDATE 30 Dec 2026: the mirror decision now comes from the tail table of IR-347, so the facing table matters only as a second check; the Monkey's tail rows are in OQ-388 (b).) The classification of `MENTOR_MONKEY_surprised` (R) was not re-checked by eye, and the Monkey rows (idle SR, lecturing R, pointing R, reveal SR, approving F) are the producer's first reading. Option A (default): use the table as written until the owner corrects it. Option B: the owner or producer re-checks the surprised picture (and the others) before the facing test is treated as final.

### OQ-384 · Fall rework: diagonal distance, the 0.46 s stage cap, and the primed-wait exemption (IR-336, IR-337, IR-338, IR-231, IR-287) — OPEN, provisional defaults in use (30 Dec 2026)
Owner decision of 30 Dec 2026 (chat): one continuous move per piece, starts when its own target is free, no cell empty 0.50 s or more except the lantern float wait and the Orb + Orb whirl. Three things are not said.
(a) **How a diagonal leg counts as distance.** IR-336 says duration comes from path length. Option A (default, AI PROVISIONAL): the true straight-line length of each leg (a one-cell diagonal is about 1.41 cells) at the same cells-per-second as a vertical fall. Option B: a diagonal leg counts as one cell step.
(b) **Stage cap against the empty limit.** IR-231 (4) caps a fall stage at 0.46 s and IR-288 (2) caps a wait at 0.46 s; a long chain of slides may need more to avoid an empty cell, or less to avoid a long stage. Option A (default, IR-338 (6)): the 0.50 s / 0.29 s empty limit wins and the stage may run longer, inside the move cap of IR-171. Option B: the 0.46 s cap wins and the 0.50 s limit is then allowed to fail for that cell (the owner is told).
(c) **The old "primed wait" exemptions.** IR-287 and IR-180 (4) also exempt a converted special's held cell (IR-140) and a Crane's slot (IR-224 tests 9 and 11). The owner now says "only" the lantern and the whirl. Option A (default): those held cells stay unmeasured, because the cell is held on purpose. Option B: they are measured too and must be under 0.50 s from the hold's end.
(UPDATE 30 Dec 2026, owner decision on the 127 logic rows, IR-363, IR-366: held cells are no longer simply unmeasured or measured. A held cell is a group a row (a visible logic wait) and is information when the visible thing is the cause of its refill; it fails at 0.50 s when nothing on the board moves (group b) or when the visible thing is not the cause. Option A of this question is replaced by this reading; option B stays only as a stricter choice the owner can still name.)

### OQ-385 · Start over and "coming soon": dialog text, what counts as a setting, the opening story, the message wording, Settings during a level (IR-340 to IR-344, IR-309, IR-138) — OPEN, provisional defaults in use (30 Dec 2026)
Owner decision of 30 Dec 2026 (chat): a "Start over" button in Settings, an "are you sure?" step with two buttons (e.g. "Yes, start over" / "Keep my progress"), reset to a brand-new player, settings kept, player lands on the home screen. The GDD does not mention a reset. IR-309 (28 Dec) already had "New game (erases progress)" with different words. Not said:
(a) **Wording.** The button and dialog text are only examples. Option A (default, AI PROVISIONAL): button "Start over"; dialog "Start over from Level 1? All your progress will be lost." with "Yes, start over" and "Keep my progress". Option B: the owner writes the text; it goes into the screen-text file.
(b) **What counts as a setting.** Music, sound effects and vibration are kept (IR-308). Option A (default): only those three switches are kept; every other saved value is progress and is reset. Option B: the owner lists any other kept values (for example language or a "tutorial hints on" switch, if one exists).
(c) **Opening story after the reset.** The owner says the player lands on the home screen as a new player. IR-138 says a new player sees the opening story first. Option A (default, AI PROVISIONAL): the opening story plays as on first launch, then the home screen. Option B: go straight to the home screen and play the opening story only when the player taps Play (level 1 comic).
(d) **"Coming soon" wording and reach** (IR-344, future). Option A (default, AI PROVISIONAL): "Level N is coming soon! Thanks for playing." on the Play button's message, one "OK" button. Option B: the owner writes it. Also open: whether the Play button greys out instead of showing a message.
(e) **Settings during a level.** IR-317 and OQ-371 (c) leave open whether Settings can be opened from inside a level. Option A (default): Settings opens from a level without "Start over" (hidden). Option B: Settings is not reachable from a level at all.

### OQ-386 · Hero scale reading, tail table keys, record marks and the Orb + Orb blast (IR-345 to IR-351) — OPEN, provisional defaults in use (30 Dec 2026)
Owner feedback of 30 Dec 2026. The GDD (row 182) gives one fixed hero scale and the Monkey at 1.4; it does not give screen sizes for pop-ups or the landing page.
(a) **Pop-ups and landing page factor.** Owner: same rule on every screen. Option A (default, AI PROVISIONAL, IR-346): `SCREEN_FACTOR` for pop-ups and landing = 1.0 (same as story), the engineer reports how big that looks. Option B: the owner names a factor per screen (a pop-up hero is probably smaller than a story hero).
(b) **Tutorial magnitude.** (UPDATE 30 Dec 2026: the shared constant is now 0.7225, so the tutorial hero is 0.80 x 0.7225 = 0.578, IR-357; the Option A reading below stays, the numbers are new.) IR-325 said "80 percent of the old size", and the old size was a share of the board height. The shared constant is the story's (0.85), so the tutorial hero becomes 0.80 x 0.85. Option A (default, IR-346): that; the tutorial hero may change size from the 29 Dec build. Option B: keep the tutorial hero's current drawn canvas scale for Kancil and set the tutorial `SCREEN_FACTOR` to match it (the engineer measures it and reports; story unchanged).
(c) **Which Peafowl pictures look left, and the "beat 15" panel.** (UPDATE 30 Dec 2026: the owner's chat makes the tail table decide the mirror (IR-347 update); the Binturong "Why would it do that?" flag is now derived from the NEW picture and is `mirror: false`; the Peafowl booster and the tail rows are still the producer's by-eye reading, OQ-388 (a), (b).) Owner says Peafowl "cheer" looks LEFT, with a big fan tail, and "check fan and booster". The panel "Then let's scrub it clean!" is in `beat_007.json` and uses `HERO_peafowl_fan`, not cheer; "Why would it do that?" is also in `beat_007.json`, not beat 15. Option A (default, IR-327/IR-348): cheer and fan are L with tail R; booster stays F until the producer's by-eye check; the beat 7 and 35 panels get the flags of IR-348. Option B: the owner confirms the keys first (for example if beat 15 has other panels).
(d) **Record marks.** "1.50", "3.07", "11.00", "32.12" and "level 1?": units and level are not certain. Option A (default): minutes.seconds on the owner's clock, minus about 15 s for the file; levels R02, R03, R05 unknown, the engineer finds the nearest position (IR-350). Option B: the owner names the level for each mark.
(e) **Banner height against the move.** A three-line banner is taller and may cover a move cell. OQ-381 (e) options apply (A: banner moves up just enough; B: banner stays and the hint swap moves). Not repeated here.
(f) **Orb + Orb blast: centre, and the empty-cell limit.** (See also OQ-387.) Owner: "radial from the centre". Option A (default, IR-349): the board's centre; the blast is not an exempt hold, so every cell's empty time from its own clearing stays under 0.50 s (refill starts as the cell clears). Option B: the orbs' midpoint is the centre, and the blast (up to 0.4 s) is named a hold outside the empty-cell limit like the whirl (IR-338).

### OQ-387 · Slow-move scan: held cells, Crane scope, the 0.25 s set-off hold, the Orb + Orb blast and the plan length (IR-352 to IR-356) — OPEN, provisional defaults in use (30 Dec 2026)
Trigger: the producer's slow-move scan of 30 Dec 2026 (153 moves with a board-visible cell empty 0.5 s or more, 229 plans over 2.5 s). GDD row 512 says "One continuous move: the pieces above a cleared cell start falling in the same frame and new pieces enter from the top without waiting for the clear animation. No fixed wait between a clear and the refill"; row 513 says "The next step of a chain starts the moment the previous one lands, with no fixed wait between steps". No GDD text conflicts with IR-352 to IR-356. These are not said:
(UPDATE 30 Dec 2026: (a) is now read through the groups a|b of IR-363 and IR-352 (7): a held cell with a visible cause is information (group a); a held cell with nothing moving is a failure (group b). The lantern rows are information (IR-364) and the invariant of IR-365 is closed. OQ-389 holds what is still open.)
(a) **Held cells and the empty-cell gate** (IR-352 (3), (5); replaces the default of OQ-384 (c)). OQ-384 (c) default A left a converted special's held cell and a Crane's slot unmeasured. The owner's "only the lantern and the whirl" and the board-visible scan say they should count. Option A (default in use, AI PROVISIONAL, IR-352): a special that stays visible on its slot fills the cell, so it needs no exemption; a held cell whose picture is hidden is bare time and fails at 0.50 s. Option B: a named list of holds where the special picture is visible is exempt by name even if the picture is dim or small, and only the cells without any picture are measured.
(b) **Crane scope and start** (IR-353). The owner decision of 27 Dec 2026 (IR-224 (10)) covers a single plain Crane. The producer's request is that the column falls into the slot at take-off, and that the flight may start in parallel with the cascade fall, for every Crane, if the logic result is unchanged. Option A (default in use, AI PROVISIONAL): every flying Crane, with the landing guard of IR-353 (3) (a landing never before an earlier-in-order fall into its target cell). Option B: only the single plain Crane keeps the slot fall; combo and converted Cranes keep their old timing. The take-off time itself is still OQ-306 (a).
(c) **Where the 0.25 s hold on set-off specials came from** (IR-354). Not found in the GDD or the spec. Nearest: GDD › "Special created" (0.25 s merge and glow, for a special being made) and IR-140 (converted growth). Option A (default in use, AI PROVISIONAL): drop it for a set-off special already visible at normal size, with GDD rows 512 and 513 as the source; a made or converted special keeps its growth. Option B: the owner says it is wanted (for example a short beat before a chain special fires); it is kept, named as a hold in IR-189 and the gate, and the slow-move chains stay about 0.25 s per step longer.
(d) **The Firecracker explosion time** (IR-354 (4)). The explosion is drawn at contact, the logic clears after the earlier falls (GDD row 27: fire after pieces fall). Option A (default in use): the explosion is drawn when the clear happens; only the swell may start at contact. Option B: the clear is shown at contact and the earlier falls are drawn to match, which needs the logic to give the 3x3 as the board stands at contact; the owner confirms this does not change which pieces are cleared.
(e) **A limit for plan length** (IR-356 (3)). 229 plans are over 2.5 s; the GDD gives a move cap (IR-171: 3.0 s, read 3.45 s) and no "plan over 2.5 s" limit. Option A (default in use): print the count before and after, no pass limit. Option B: the owner sets a limit (for example 2.5 s for moves without a Crane flight or Orb whirl) and it becomes a gate.
(f) **The Orb + Orb blast in the empty-cell gate.** The scan notes name "the Orb+Orb whirl/blast" as exempt. The owner decision of 30 Dec 2026 names only the whirl, and OQ-386 (f) is still open. Option A (default in use, IR-352 (5)): only the whirl is exempt; the blast is measured. Option B: the blast (up to about 0.4 s) is exempt too, as OQ-386 (f) option B.

### OQ-388 · Tail rule gaps, juice switch names and debug panel, step-7 defaults, screenshot sizes (IR-357 to IR-362, IR-347, IR-359) — OPEN, provisional defaults in use (30 Dec 2026)
Owner decisions of 30 Dec 2026 (chat) are in IR-357 to IR-362; these parts are not said.
(a) **Tail N (no visible tail side).** The tail rule derives the mirror from a tail of L or R. Not said: what decides for a picture with tail N (a straight front-on pose). Option A (default, AI PROVISIONAL, IR-347 update): the by-eye facing table of IR-327 decides, and F with N is not mirrored. Option B: the owner or producer gives every picture an L or R tail (the nearest visible tail), so N is not used for story or tutorial heroes.
(b) **Tail rows of the unchanged Binturong pictures and of the other heroes.** The handoff gives tail L / facing R only for the eight new Binturong pictures. `binturong_idle` (was SR) and `binturong_try_again` (was R) are unchanged pictures and their tail sides are not given; the same for every Kancil, Peafowl, Red Panda and Monkey row not named in IR-347. Option A (default): the producer enters them by eye (as IR-347 says), the flags of `beat_025` and `beat_030` panels with Binturong `idle` on the right stay as they are until then. Option B: the owner states them (the redrawn Binturong was made from the revised idle picture, so idle probably has tail L, but this is a guess and is not used).
(c) **Juice switch decision.** The owner will compare the juice on and off this round and decide. Not said: what happens to the plan numbers if "off" wins (the keys are kept for now, IR-359). Option A (default): both switches stay in the build, default false, until the owner decides; then the unwanted code is removed in a later rule. Option B: the owner picks a tuned in-between ("tune the wobble down", handoff step 0), which needs new numbers from the owner. Also not said: the name of the landing switch (the spec calls it `LANDING_JUICE_ENABLED`; the engineer may name it).
(d) **Debug panel scope.** Option A (default): debug builds and tests only, off in a web or Android export for players. Option B: also reachable in the itch.io build behind a hidden gesture so the owner can compare on her phone. The owner's chat says "toggled in a debug panel at run time" and does not say which builds; the GDD has no debug panel.
(e) **Step-7 switch defaults.** The handoff lists mipmaps/trilinear, whole-pixel positions, the landing-settle overlap and 60 fps as steps to try, not as changes to keep. Option A (default, IR-360): each switch defaults to the current build's behaviour (off) and the owner or producer turns each on to test. Option B: the producer turns on any switch that clearly removes a shiver and keeps it on by default.
(f) **Hero scale on every screen.** The owner's "85 percent on every screen" is read as the same 0.7225 for the story, pop-ups and landing page (OQ-386 (a) still open for pop-up and landing factors); the tutorial 0.80 factor is unchanged, so the tutorial hero is 0.578. Option A (default): that reading. Option B: the pop-up and landing heroes keep their current size and only the story and tutorial shrink (the owner says "every screen", so B is unlikely).
(g) **Screenshot sizes and pop-up choice.** IR-361 uses 412x915 and 538x802 and one pop-up. Option A (default): the Level won pop-up as the pop-up, plus the story panel with two heroes. Option B: the owner names which pop-up and which story scene she wants to see.
(h) **"Before" build of the fall-rework table.** IR-362 needs a build to call "before". Option A (default): the last commit before the fall rework started, named in the report. Option B: the owner names the commit or build.

### OQ-389 · Long-empty rows: what counts as "something visible", how the cause is judged, and merging two steps (IR-363 to IR-366, IR-352 (7), IR-356 (5)) — (a) ANSWERED, (b) ANSWERED, (c) ANSWERED by the owner 30 Dec 2026 (chat)
ANSWERS: (a) NARROW list: only gameplay motion (a fall, a pop, a Crane in flight, a lantern lighting, a special firing), and only when it is the step holding that cell; ambient motion (idle hints, hero idles, background effects) never counts, because it could hide a real hang. This is Option B, narrowed further. In IR-363 (1). (b) The producer's tool names the holding step from the plan (Option A); BEFORE the tool is trusted the test-engineer checks ten sampled rows by hand against the plan and keeps a hand-check list file (tests/data or reports) with a verdict per row. In IR-363 (1a), test 7. (c) No merging of steps that touch different cells (Option A); revisit only if real hangs remain after the presentation fixes, case by case, with the owner's approval and an identical fuzz set. In IR-363 (1b), IR-366 (5).
(Original text kept below.) Owner decisions of 30 Dec 2026 (chat) are in IR-363 to IR-366 (groups a|b, lantern rows are information, invariant closed, rows that cannot fill earlier are listed). These parts are not said:
(a) **What "something visible happens" means for group a.** The owner names a Crane flying, a lantern lighting and a special firing. Option A (default, AI PROVISIONAL, IR-363 (1)): any picture that moves, grows, flies, lights or pops anywhere on the board counts, so only a fully still board is group b. Option B: only the named things (Crane, lantern, special, pop) count; a plain piece falling in another column does not make a row group a.
(b) **Who judges "the visible thing is the cause of the cell's own refill".** The 0.50 s limit applies only when it is not. Option A (default, AI PROVISIONAL): the producer's tool names the step that holds the cell's own refill (from the plan, as `logic_rows.gd` does) and that step is the cause; the test engineer checks the named step. Option B: the owner or producer reads each group a row by hand and marks it.
(c) **Merging two consecutive steps in presentation** (the owner's question; IR-366 (5), IR-365). Two steps that touch different cells could be drawn together to shorten a long wait, but the logic order, events and seeded refill order must not change. Option A (default: not done): steps are never merged, set-off waits stay as the rule is written. Option B: allowed only for steps that touch different cells and only if the IR-365 check passes on the whole fuzz set; the owner approves the first case before it is built.
(UPDATE 30 Dec 2026: the owner asked it as "owner question 1". The answer (reasoned from IR-365, IR-51, IR-337, GDD rows 04 and 27, not measured) is in the Rules Keeper report and in CHANGELOG: pure fall and refill steps that touch different columns already start independently (IR-337), so no merging is needed there; the five causes that cannot change are (1) a cell cannot be filled before the event that clears it (Crane landing, set-off fire), (2) the order of set-off specials (GDD rows 04 and 27: lowest, then left-most, one at a time), (3) a diagonal slide cannot start before its source piece has left (IR-337), (4) the seeded refill draw order (IR-365 (1)), and (5) the lantern's float before its piece enters (IR-296). With IR-367 the cells that wait for these are drawn, so merging is no longer needed to hide them; this option stays open only as a way to shorten the waits themselves.)

### OQ-390 · A playable cell that nothing can reach (a blocker above it, both upper diagonals blocked): stay bare floor, or fill sideways? (IR-51, IR-367 (7), IR-366 `slide_only`) — OPEN, DESIGN DECISION FOR THE OWNER (30 Dec 2026); not decided by the Rules Keeper, no default in use for the logic (the logic today is Option A)
What the GDD and the spec say now: IR-51 (GDD › Rules clarifications › OQ-19, OQ-35): pieces fall straight down; "where a cell can't be filled from above because of a blocker, a piece may slide in diagonally", upper-left first, then upper-right; the owner's cited row 19 says pieces locked under a blocker do not fall into it. Nothing in the GDD or spec lets a piece move sideways, and nothing says what a cell looks like when no rule can ever fill it. IR-367 (7) draws it with its floor tile (the same as today), so it is no longer "bare" on the screen either way; the question is whether the CELL should stay unfilled.
Small board (5 wide, 5 high, x 0 to 4, y 0 at the top; the three cells (1,1), (2,1), (3,1) hold brambles, OB02; every other cell is playable with a plain piece). A 3-match clears (1,2), (2,2), (3,2).
- (1,2): straight above is the bramble (1,1); upper-left (0,1) is free, so its piece slides in diagonally. (3,2): upper-left (2,1) is a bramble, upper-right (4,1) is free, so it slides in. (2,2): above is the bramble (2,1), upper-left (1,1) and upper-right (3,1) are brambles. Nothing can fill it.
- Option A (this is the logic today; no change): (2,2) stays empty for the rest of the level, drawn as floor. Cascades go on around it; a piece in (2,3) that is cleared later is refilled diagonally from (1,2) or (3,2). A match cannot use (2,2). A goal piece (fragment, drop item) can never be in (2,2) or pass through it.
- Option B (a new rule, owner decides the wording): when a cell cannot be filled by the straight fall or by either diagonal slide, a piece slides in sideways from the cell on its left, else from the cell on its right, in the same step order as the diagonal. Here (1,2)'s piece moves right into (2,2) and (1,2) is refilled diagonally from (0,1); the final board has no empty cell. Open wording points if B is chosen: which side first, whether the sideways slide is tried before or after the diagonal, whether a locked covered piece may be the source (default no, locked pieces do not move), and whether it is allowed on every level or only some.
Consequences. Option A: no change to the GDD, IR-51, the logic, the seeded tests, the bot, the validator or any level file. Pockets keep reducing the playable area as play goes on. The brief's checklist already forbids isolated pockets on hard and finale boards (`level_agent_brief.md` line 30 and the checklist line "Hard/finale boards have no isolated pockets: every playable cell connects to the main area through at least 2 neighbours"), which is a connection rule, not a rule that every cell can be refilled; the level designer may keep or add a "no cell that nothing can fill" check (an extra rule for the owner to add to the brief). Option B: a logic change. The owner edits GDD OQ-19 / OQ-35 (the rows that say diagonal only) and IR-51 and its tests change; IR-365's invariant does not cover it (it is not presentation), so every final board, event list and seeded refill draw order changes on every move that meets such a pocket; the GUT tests with those boards, the fuzz reference lists and the frozen 153-move list (`tests/data/slow_moves_153_frozen.txt`) must be regenerated; every affected level must be re-validated and re-run by the bot (500 runs each) because win rates go up where pockets were dead (the tier bands may be exceeded, goals and moves may need the bounded tweaks of CLAUDE.md or a new tuning); the class `slide_only` and IR-366 change; new animation (a horizontal slide, IR-336 and IR-337 legs) and tests.
Which levels and obstacles are affected: not scanned (the level files were not read for this answer). Any blocker in IR-51 can make a pocket: obstacles that sit in a cell (for example OB02 withered bramble, OB06 petrified pillar, other cell-filling obstacles of the brief) and locked covered pieces under an overlay (moss, shutter, IR-54), when three of them (or a blocker and the board edge or a hole of the shape) close a cell's three upper neighbours. Ask the godot-engineer for a scan tool that lists, per level file, every playable cell whose straight-above cell and both upper diagonals can never supply a piece, so the owner sees the number of affected levels before deciding. Until the owner answers, Option A is what the code does and IR-367 (7) draws.

### OQ-391 · Small readings made while writing IR-367 (no cell is ever drawn bare) — (a) to (e) ANSWERED 30 Dec 2026 (owner, chat); (f) is an owner GDD edit (row 178, owner is updating it)
ANSWERS (30 Dec 2026): (a) held-picture floor is alpha 0.50, the held lantern stays at 0.50 or more until hand-over. (b) strict default kept, which literally was the 2/60 s run: a bare run over 2/60 s and 0.50 s fail everywhere; a run of 1 or 2 frames is printed as information (producer's reading, AI provisional, 30 Dec 2026, see OQ-392); only a CLOSED named-exemption list relieves single unfillable frames, first entry `crane_lift_frame`, each entry needs an owner OK (IR-367 (5a)). (c) Option B: from the refill start 0.50 s per blast cell, no 2-frame rule, NO ghosts (IR-349 stays whole). (d) dead cell: darker modulate on the existing floor tile if simple, else the default floor tile; engineer judges. (e) ghost = the piece's normal picture at the held transparency, slightly dimmed, judged on the built scene. Applied in IR-367 (2), (5), (5a), (6), (7) and tests 8, 12 to 14. The original options follow for the record.
(a) **Alpha of a held picture.** IR-273 fades the lantern to nothing in 0.25 s; a picture at alpha 0 is not drawn. Option A (default): a held picture counts as drawn while its alpha is 0.25 or more, so the lantern fades to 0.25 and is removed at the hand-over, and any fading piece is held at 0.25 or more. Option B: the owner names another floor (for example 0.5 or a visible ghost at 0.15).
(b) **Zero or two frames.** The owner's words are "never". Option A (default): a run of `bare` over 2/60 s fails everywhere (fuzz set and named cases), and 0.50 s fails as before. Option B: only the named cases fail at 2 frames; on the fuzz set a run over 2 frames is printed and only 0.50 s fails. Option B is the way out if the engineer finds frames that cannot be filled by a physical rule (a Crane lifted copy leaving, one frame).
(c) **The Orb + Orb blast after the refill starts** (the owner: "cells emptied by the blast count from the start of the refill, then the rule applies again"). Option A (default, literal): from that frame every blast cell must be drawn, so a cell whose filler is still falling in holds the blast's own faded picture (a ghost) until the filler is drawn; this fights IR-349's "leaving no piece behind" for the ghost only after the refill starts. Option B: from the refill start the 0.50 s limit applies to each blast cell but the 2-frame check of IR-367 (5) does not (cells low on the board cannot be filled in 2 frames). This supersedes OQ-386 (f) options A and B (blast measured from its own clearing; blast a named hold) as the owner now names the refill start.
(d) **A cell the logic never fills** (OQ-390). Option A (default): it keeps its floor tile (and the blocker's picture where drawn across it), counts as drawn and is not measured. Option B: the owner wants it to look different (a hole, a dark tile) so the player sees that it is dead. The code's floor art today: a checkerboard `floor_light` / `floor_dark` per playable square.
(e) **The ghost is visible.** A cleared piece's last pop frame stays on the board until the next picture arrives (IR-367 (2a)). Option A (default): it is the pop's last frame at the held alpha, on the fade layer. Option B: it is the piece's normal picture at the held alpha (looks like the piece never left). The owner checks it on the built scene.
(f) **Row 178.** The owner will edit GDD row 178 to say that no cell is drawn bare, with the single Orb + Orb exception. Until then the GDD row (as the owner cited it: the lantern float-away is exempt from the 0.5 s limit) and IR-367 disagree; IR-367 follows the owner's chat decision of 30 Dec 2026. Not a question; an owner GDD edit item.

### OQ-392 · Should a single unnamed bare frame (1 or 2 frames, not on the IR-367 (5a) list) fail the test? (IR-367 (5), (5a), test 13) — OPEN (30 Dec 2026)
Option A (default in use): no, it is printed as information with cell and frame count; only a run over 2/60 s fails. Option B: yes, any bare frame not matched by a listed name fails (the stricter reading of "never").

### OQ-393 · Lantern cell: can the entering piece be "25 percent or less during the float" AND "over 25 percent the next frame"? (IR-296, IR-367 (3a), IR-273 tests 2 and 6) — OPEN, AI PROVISIONAL reading in use (30 Dec 2026)
IR-296 says the piece overlaps the lantern cell by 25 percent or less while the lantern floats (0.25 cell above its cell). IR-367 (3a) said the piece is drawn over 25 percent in the very next frame. A 1-cell fall at about 3.7 cells per second cannot do both (it would need about 7 cells per second). Option A (in use): the held lantern covers the cell until the piece overlaps it by more than 25 percent, cross-fade at most 0.12 s; the 25 percent limit applies only to the full-alpha floating phase at the bell's centre; the test is "no bare frame". Option B: keep the 25 percent limit for the whole float and let the cell show the held lantern picture for the gap (no early start, the piece enters after the float, a short overlap-free hold), which makes the cell take longer to refill.

### OQ-394 · Hero scale trial: GDD still says 80 percent; fit at 1.05; the landing factor (IR-368, IR-346, IR-357) — OPEN (31 Dec 2026), provisional values in use
(a) GDD conflict. GDD row 179: "Every hero in a tutorial is drawn at 80% of its former size". Row 185: "tutorial heroes stay at 80% of the old size". The owner's trial (31 Dec) sets the tutorial factor to 1.0 and the scale to 1.05. The spec follows the owner's trial and marks it TRIAL. Option A: when the trial is kept, the owner edits rows 179 and 185 to the final numbers. Option B: if the trial is dropped, the spec goes back to IR-357's 0.7225 and 0.80. (An owner GDD edit item; not decided here.)
(b) Fit. At 1.05 a hero canvas is about 538 px on the 1080 x 1920 design view and the Monkey about 753 px, so two story heroes at x 300 and x 780 overlap in canvas and the Monkey may reach past the screen edge. Option A: the test only prints any cut or overlap and the owner judges. Option B: slot x values move apart (a layout change in `StoryScene`). The tutorial hero at 1.05 may also cover more of the board and make the "never covers the move" rule (IR-325, IR-369) harder; the engineer reports it.
(c) Pop-up and landing factors. Today `SCREEN_FACTOR` is popup 1.0 and landing 1.0 (read from code). The owner said "say what they are now". With the new scale both are 1.05. The landing's four heroes (IR-376) side by side at 1.05 are about 538 px wide each, wider than a 540 px screen can hold in one row without heavy overlap. Option A: landing factor stays 1.0 and the row overlaps by the draw order of IR-376. Option B: the owner names a smaller landing factor (for example 0.6). No default is written; the engineer reports the look.
UPDATE 31 Dec 2026 (engineer measurement): the largest no-overlap landing factor is about 0.66 at 412 x 915 and about 0.64 at 538 x 802, so factor 1.0 hides Red Panda and Binturong. AI PROVISIONAL default in use: `SCREEN_FACTOR["landing"]` = 0.6 (landing hero scale 0.63), with the 30 / 540 Kancil-Binturong gap; story and tutorial stay 1.0 / 1.05. OWNER TO CONFIRM: Option A keep 0.6; Option B name another factor (0.64 or less fits at both sizes). Rules: IR-368, IR-376.

### OQ-395 · Tutorial banner placement: GDD says bottom; row 5 and column 5; small boards; a conflict with a must-tap booster (IR-369) — OPEN (31 Dec 2026), defaults for (b) in use for the owner to confirm
(a) GDD conflict. Row 179: "One tutorial banner at a time, at the bottom of the screen ... never the cells of the move". Row 186 describes only the box. The owner now wants top or bottom by the demo item's height. Option A: the owner edits row 179 to the two placements. Option B: the bottom stays the GDD rule and the top placement is dropped.
(b) The middle row and the middle column (the owner asked: "tell us what you do for row 5 and column 5"). PROPOSED DEFAULT, in use until the owner answers: a demo whose mean row is exactly 5 counts as HIGH (banner at the bottom; this is the GDD's standard place, and a banner that stays no higher than row 7 never touches a row-5 cell); a mean row of 5.5 (rows 5 and 6) is LOW (banner on top, ending no further than row 3). A demo whose mean column is exactly 5 counts as on the RIGHT, so the hero stands on the LEFT (this is the existing IR-325 / IR-252 default for the centre line: "exactly on the board's centre line, or no target: the hero is on the left"). Option A (the default above). Option B: row 5 counts as LOW (banner on top) and column 5 counts as LEFT (hero on the right). Option C: for row 5 and column 5 the banner and hero use whichever side keeps farther from the demo item (a distance reading; more complex to test).
(c) Boards smaller than 9 rows or columns (some levels are 7 wide or 8 high, IR-64). Option A: row and column numbers are counted from the top and left of the board rect, the rows 3 and 7 limits and "row 5 is the middle" stay as written for 9, and the test prints boards of other sizes. Option B: the limits scale (middle = (n + 1) / 2, top banner ends no lower than row 3, bottom banner starts no higher than row n - 2).
(d) A "never cover" clause against a row limit. Example: a booster tutorial (levels 11, 23, 29, 36) whose booster button sits in the booster row at the bottom while the demo cell is high. The hard clauses win, so the bottom banner cannot cover the button. Option A: the banner rises just above the button (its upper edge may go higher than row 7). Option B: the banner goes on top instead (its lower edge may go lower than row 3, but never over the demo cell). Option C: the banner for that step is shortened by the owner's text edit (not a layout rule). Peach Toss (pop-up cells and line arrows spread over many rows) is the likeliest case for B.
(e) Engineer judgement calls, AI PROVISIONAL defaults in use since 31 Dec 2026, owner to confirm: (1) when the place chosen by the demo's height would cover the demo, use the other place if it is clear; (2) if both places are blocked (Peach Toss `pick_line`), keep the banner at the bottom and slide it up until clear. Also: a top banner grows downward from a fixed top edge under the goal counter and top bar and may cover board rows 1 to 3; the IR-161 band checks apply to bottom banners only (IR-369). Option B for (2): go on top and slide down instead.

### OQ-396 · Binturong old pictures: GDD row 188 conflict; which beat is "beat 15"; are the old files complete (IR-370) — OPEN (31 Dec 2026)
(a) GDD row 188: "Cheer, worried, surprised, concern, solemn, gourd, ready and booster were redrawn ... All face right with the tail on the viewer's left". The owner now restores the OLD solemn and concern pictures (tail on the viewer's right, front-facing). Option A: the owner edits row 188 to six redrawn poses (and the old solemn and concern kept). Option B: the owner keeps row 188 and drops the restore (the redrawn two return, IR-347 update (2) stands). GDD row 182 ("a front-on picture does not count as facing") also still reads as in 29 Dec; IR-327 already allows F by the owner's 30 Dec chat decision; row 182 may need the same edit.
(b) Which file is "beat 15". IR-348 already says the owner's "beat 15" is `beat_007.json` (line "Why would it do that?"). "If the guardians are stone, who will save the forest now?" is in `beat_030.json`, not beat 15. The spec lists the three panels that use the two pictures (`beat_007`, `beat_016` panel 3, `beat_030` panel 1). Option A: those three; Option B: the owner names more panels.
(c) A front-on picture shows no inward look. With `mirror: true` in a left slot the tail is on the outside (left), and the facing is F, which IR-327 allows when the partner is not also F. If the owner wants a visibly inward look, a new pose is needed; not a rule today.

### OQ-397 · Rocket + Rocket beams: where each mark starts, and how long it must be visible (IR-371) — OPEN (31 Dec 2026), provisional reading in use
IR-182 (3) says each beam starts at its own Rocket's cell centre. The producer's probe note says "from the swap target". IR-22 says the row and column go through the swap's target cell. Option A (in use, IR-371): each mark starts at its Rocket's own cell and runs the whole line edge to edge, as IR-133 says; nothing is asserted about the start being the target cell. Option B: both marks start at the swap's target cell and run outward in both directions along their line. Also (b): the visible time is IR-108's provisional 0.15 to 0.40 s per line (OQ-211); the owner may name a longer, more "firing outward" time.

### OQ-398 · How a piece looks while it passes a void (IR-372) — OPEN (31 Dec 2026), AI PROVISIONAL default in use
(a) The look at the void's edge. The rule only says no piece is drawn with its centre over a void and the move is unchanged. Option A (default, in use): the picture is hidden (clipped) as it enters the void and appears again at the far edge, same speed and arrival time. Option B: it fades out over a few frames at the near edge and fades in at the far edge. Option C: it hops (arcs) over the void. Option D: the picture jumps (is not drawn) and the fall time over the void is cut (this changes timing and would need IR-336 and IR-337 changed).
(b) Effects. Beams, Crane flights, balls and debris are not pieces, so they may cross a void (IR-372 test 5). Option A (default): allowed. Option B: they are hidden over a void too.
(c) Whether the pieces falling past a void should look as if they enter the void is a design choice for the owner; the GDD says only that the board shape has no cell there (IR-64).

### OQ-399 · Main-page UI details not fixed by the handoff (IR-373 to IR-375) — OPEN (31 Dec 2026), AI PROVISIONAL defaults in use
(a) Units and tolerance. The handoff gives "about 14 px", "about 12 px", "about 52 x 52" and "about 22 px" at 412 x 915. Default: layout px of the design view, tolerance 2 px (1 px for the picture slots). Option B: the owner names tolerances or says the numbers are exact.
(b) Fragment counts. The handoff shows "0 of 12" for the 11 guardians and the Rat at 8, and asks "say if you want it changed" (GDD Meta and economy: Rat 8, others 12). Option A: as written (IR-374). Option B: all guardians the same number (the owner edits the GDD).
(c) The last row of guardian cards (two cards). Default: left aligned on the same grid as the rows above. Option B: centred.
(d) Hero booster prices: the take-stock item (100, 200, 150, 100 by hero, or one flat price; the owner said "150 each time"). IR-375 shows the GDD's four prices. If the prices change, the GDD economy table, rows 146 to 153 and this screen change together.
(e) Journal: the "Replay" gap (12 px) and the row padding are given but not the font size or the minimum shrink of a long title. Default: the title shrinks down to the 18 px minimum used elsewhere, then wraps.
(f) Not specified: the red heading style, the booster icon size on the Boosters tab, the coin picture size, and the order of the pre-level rows (default: Bamboo Rocket, Paper Crane, Firecracker as in the handoff).

### OQ-400 · Landing page with four heroes (IR-376) — OPEN (31 Dec 2026), AI PROVISIONAL defaults in use
(a) Scale: see OQ-394 (c) (landing factor at 1.05 does not fit a 540 px row without overlap). AI PROVISIONAL default in use since 31 Dec 2026: landing factor 0.6 (hero 0.63); owner to confirm.
(b) The gap "about one Binturong step (about 30 px at 540 px)". Default: 30 / 540 of the screen width, tolerance 2 percent of the width, measured between the opaque rects. Option B: the owner gives a number per screen size.
(c) The clean landing background without a painted Kancil is an owner art task (the mock-up has a smudge). Until it is delivered the test for "no Kancil in the background" is a manual check, not a code check.
(d) The tail rule for the landing: Red Panda and Kancil look right (tails on the left) and Binturong and Peafowl are mirrored (tails on the right). The `idle` rows for tail side are OQ-388 (b); if Binturong's `idle` has no tail table row yet, the mirror is the owner's written one (mirror true).
(e) Where Kancil's welcome box and button sit relative to a taller hero row is not fixed.
(f) 31 Dec 2026: (a) and (b) are superseded by IR-378 (factor 0.78, hero 0.819, small cheek gap); see OQ-402.

### OQ-401 · Level 26 and 38 tutorial texts swapped (IR-377): wording points — OPEN (31 Dec 2026)
No conflict found with GDD rows 196 and 197, which put the fragment in a cocoon at 26 to 33 and riding a piece from 38; the GDD holds no tutorial text for either level. Two small points:
(a) The owner's text says "pangolin cocoon"; GDD row 196 says "creep cocoon" and row 195 uses pangolins for wrapped creatures (OB07 too). Option A: keep "pangolin cocoon" as the owner wrote it. Option B: "creep cocoon", as the GDD names it.
(b) Level 26's text is about 134 characters and may need 4 lines in the banner at the Monkey's size. Option A: the banner is allowed 4 lines for this one step (the owner edits GDD row 179 / IR-345). Option B: the owner shortens the text.
(c) Step `26.after_first_collect` ("One piece of the Rat's soul is safe!...") now follows a cocoon being freed, not a piece brought down. Option A: unchanged text, shown when the cocoon is freed and the fragment is collected. Option B: the owner rewrites it.

### OQ-402 · Landing page: measurable defaults for IR-378 — OPEN (31 Dec 2026), AI PROVISIONAL defaults in use
(a) Cheek gap. The owner said "small gap between Kancil's and Binturong's cheeks" with no number. Proposed default: at least 2 px and at most 12 px at 540 px wide (2.2 percent of the width), measured between opaque pixels inside the head band (top 40 percent of the opaque rect). Option B: the owner gives another number or "touching".
(b) Overlap matrix. Proposed default: tail zone = outer 30 percent of the rect width on the tail side; only Red Panda over Kancil's tail zone, Peafowl over Binturong's tail zone, and Kancil over Binturong may overlap; any other pair 0 px. Option B: the owner names a different tail zone size or allows more overlap.
(c) If four heroes at 0.819 do not fit in one row inside 412 px without breaking a priority: Option A: report and keep the largest factor that passes. Option B: allow more Red Panda and Peafowl overlap before shrinking.
(d) The owner's message was cut off after "Same". What was meant? Option A: "Same position" (heroes stay where IR-376 puts them). Option B: "Same size for all four" (no hero bigger than another). Option C: something else, please say.
(e) The 1.5 times staggered two-level arrangement is a measurement and picture request only (IR-378); the default stays one row.

### OQ-403 · Hang log thresholds (IR-379) — OPEN (31 Dec 2026), AI PROVISIONAL default in use
The owner gave 0.3 s for both hang kinds. GDD row 646 gives about 0.29 s as the empty-cell limit and IR-352 gates at 0.50 s. Default: the log lists above 0.3 s as the owner said, as a report only. Option B: use 0.29 s so it matches the GDD row.

### OQ-404 · Faint shadows left after moves (V1 and V3, not seen in V2) — OPEN issue (31 Dec 2026), no rule yet
Owner report: faint shadows stay on the board after moves in version branches V1 and V3, not in V2. Suspected cause (not confirmed): held or fading ghost pictures (IR-367, held pictures dimmed) not removed after hand-over, or the dead-cell dimmer floor tile (IR-367 (7)) staying after the cell is live again. Next step: compare V1, V2 and V3 for how ghosts and the dead-cell tint are removed, then the Rules Keeper writes a rule (for example "after the board settles, no ghost picture and no dim tile remains") once the cause is known. Proposed check meanwhile: after every move settles, count ghost nodes and non-default floor tiles (expected 0 apart from really dead cells).
(NOTE 1 Jan 2027: IR-380 to IR-382 remove the held ghosts and the dead-cell tint, so both suspected causes of the shadows go away in the combined build. Check on the combined build that no faint shadow remains after a move; if one does, the cause is something else.)

### OQ-405 · Flow principle (IR-380 to IR-382): GDD row 189 conflict and the limits for rule waits — ANSWERED WITH ONE CORRECTION (1 Jan 2027, OWNER)
(OWNER ANSWER 1 Jan 2027: (b) accepted with one correction. A bare cell waiting on a rule shows the plain floor tile, is reported, and has no BARE limit; other bare cells fail at 0.5 s. But the freeze check still applies to those waits: never more than 0.25 s with nothing moving anywhere while input or Skip is closed. The Rocket-beam-to-Crane wait (0.8 to 1.5 s) is a rule wait AND a freeze and must be fixed. Now in IR-382 (4) and IR-391. The owner is editing GDD row 189 herself, so (a) is hers.)
(a) CONFLICT for the owner to edit. GDD row 189 says: "a dimmed copy of the popped piece (the normal picture, slightly dimmed, never fainter than 50% visible)", "A cell with nothing drawn for more than 2 frames (about 0.033 s) fails everywhere" and "Waits that the rules cause ... are listed and counted as information, and still drawn with a held picture", and "a simple tint ... drawn dimmer or recessed" for a dead cell. The owner's decision of 1 Jan 2027 ("Option A") says: the real picture at full brightness until its own clear effect, no dimming, no ghost copies, rule waits show the plain floor tile and are reported. The spec follows the owner's chat (IR-380 to IR-382); row 189 must be edited to match.
(b) With Option A a cleared cell is bare until its filler overlaps it by 25 percent, about 5 frames at normal fall speed, so the GDD's "more than 2 frames fails" cannot hold. Option A (default): the 2-frame bare fail is dropped; a bare cell that is not a rule wait fails at 0.50 s; the 0.29 s target is printed; the picture-gone check (2 frames, IR-381) is the new strict check; rule waits are information with no limit except the lantern ceiling 0.37 s. Option B: keep a limit on rule waits too (for example 1.0 s) so a rule wait that is too long still fails.
(c) Is the lantern's plain floor tile during the wait after its float acceptable to the owner (the lantern is gone, the floor shows about 0.37 s or less), or should the lantern picture stay until the piece arrives? Option A (default): plain floor, as the owner's words "plain floor tile" say. Option B: the lantern stays at full brightness (not dimmed) until the entering piece overlaps the cell, with no cross-fade.
(d) `crane_lift_frame` (IR-367 (5a)) kept as the one named exemption with owner OK still pending.

### OQ-406 · Jade Orb + Rocket gap (IR-383): what "the conversion" is — OPEN (1 Jan 2027), AI PROVISIONAL default in use
(a) The owner said "time from the conversion step to the first rocket_fire step start <= 0.40 s". IR-140 has the converted Rockets grow for 0.35 s inside the conversion step. Option A (default): measure from the END of the conversion step (all converted Rockets full size) to the first fire start. Option B: measure from the START of the conversion step, which leaves 0.05 s after a 0.35 s growth; this would force the growth to be cut.
(b) Was 0.40 s meant to include the 0.08 s fire gap of IR-140? Default: no, only the first fire.
(c) Orb + Firecracker and Orb + Crane: same 0.40 s? Default yes, as a DEFAULT; Option B: only Orb + Rocket.

### OQ-407 · Win finale numbers (IR-384) — (b) ACCEPTED by the owner 1 Jan 2027 (counter ticks over at most 1.0 s, reaches 0 by take-off); GDD edit is the owner's; rest OPEN, AI PROVISIONAL defaults in use
(a) CONFLICT for the owner to edit: GDD "Win finale" (row 506 of the file) says Rockets all appear at once while the counter counts down, then all take off together (this agrees with IR-384), but no time cap; IR-109 and IR-241 gave 6.0 s and 0.15 s stagger (now superseded). The GDD should be edited to say "about 2.5 s".
(b) How the Moves counter counts (the owner's default: "counts down in step with the firings"). The Rockets fire together, so a count in step with the firing would be one jump. Option A (default): the counter ticks at equal spacing while the Rockets appear (at most 1.0 s), one value per tick, reaching 0 by take-off. Option B: one tick per Rocket as each appears in its own turn with stagger (contradicts "appear together").
(c) The "no stretch longer than 0.25 s with nothing moving" limit: Option A (default) 0.25 s as the owner said; Option B: 0.29 s to match the empty-cell limit.
(d) Large N (over 30 leftover moves): Option A (default): the counter may skip values to stay inside 2.5 s. Option B: extend the cap by 0.02 s per Rocket above 30.
(e) Does the 2.5 s end at the pop-up's first frame (default) or at the last board motion? Option B: last motion, pop-up after.

### OQ-408 · Speed numbers for falls and Crane flights (IR-385, IR-386) — (c) ACCEPTED by the owner 1 Jan 2027 (closest four-segment fall for the Level 1 move); rest OPEN, AI PROVISIONAL defaults in use
(a) Join speed after a chained fall at least 70 percent of the speed before it (owner's default). Option B: at least 100 percent (the speed never drops at all, because a falling piece only speeds up).
(b) Crane flight: speed never below 50 percent of the flight's mean after the first 2 frames (owner's default). Option B: 70 percent. The last frames before the landing contact may need an exception if the owner wants an ease-in to the target; default: none.
(c) The Level 1 move (28 to 27): seed not recorded. The test engineer reproduces it from the owner's V3 recording; if the move cannot be found, the report uses the closest Level 1 move with a 4-segment fall.

### OQ-409 · Landing page on the path (IR-388) — CLOSED (1 Jan 2027, OWNER ANSWER)
(OWNER ANSWER: heroes stand on the grass path, feet at about 57 percent of the screen height (as in the current page), never up in the trees. Now IR-388 (1): feet y = 0.57 x view height, tolerance +-2 percent of the height (default, owner gave none). (b) and (c) below stay as notes.)
(a) ANSWERED, see above.
(b) Accepted pending a screenshot: one row at 1.3 times (0.819). If the screenshot shows heroes clipped or covering, the owner decides: Option A keep 1.3 times; Option B go back to 0.63 (1.0 times).
(c) Staggered layouts are not built unless the owner asks; the 1.5 times report of IR-378 is dropped.

### OQ-410 · Combined build details (IR-389, IR-390) — OPEN (1 Jan 2027), AI PROVISIONAL defaults in use
(Owner asked what this means, 1 Jan 2027; defaults stay for now.)
(a) In plain words: "the guard that refuses a tap on a piece that is still moving". The spec's IR-176 is a different thing (the stuck-board watchdog: stall detector and snap), so the guard has no name in the spec. Default: the guard is a tap on a piece still moving (or a swap of a piece not yet on its cell) is refused and logged with `reason=moving_tile`, and IR-176 itself is unchanged. Option B: the owner names the code that the guard means, and the spec follows it.
(b) Refused-tap log size: default truncated at the start of each run; Option B: appended with a cap of 1 MB.
(c) Pace and juice baseline: IR-359 says wobble and landing squash are OFF by default; the owner says "tilt and crouch" are in the combined baseline. Default: the combined build ships the V2 settings as built; the engineer prints them at start-up and the owner says if a switch must change.
(d) The GDD still says 0.29 s for the empty-cell target (a number that came with pace 1.15). Default: stays 0.29 s with pace 1.0; Option B: the owner returns it to 0.25 s.

### OQ-411 · Finale: is a cell empty (plain floor tile) for about 1.3 s acceptable while a fall waits for a Crane? (IR-183, IR-240, IR-242 amendments) — OPEN (1 Jan 2027)
Found: with all Rockets firing together (IR-384), a beam can set off a Paper Crane, and a fall that needs that Crane's cell can wait for the Crane's flight (about 1 s). The amendments say the limit there is the flight time plus 0.31 s, and the cell shows the plain floor tile (IR-382), reported. Flow principle (IR-380 to IR-382, OQ-405): a cleared cell should refill without visible pauses; a rule wait is allowed but shown and reported.
Option A: accept it in the finale only (about 1.3 s of plain floor tile, inside the 2.5 s cap of IR-384). Option B: no wait: the fall is not held for the Crane (the Crane flies while the pieces fall; the order of results may differ from a strict wait, so the owner must also say which result is correct).
Also for the owner: does the 2.5 s cap of IR-384 still hold when a Crane waits (flight about 1 s plus the normal fall and settle)? Not decided here.

### OQ-412 · Landing page, Kancil closer to Binturong (IR-392): how much, how much fan may be covered, who moves, how F is measured — OPEN (1 Jan 2027), AI PROVISIONAL defaults in use
Owner said: "at least one foot closer ... Kancil can block Binturong's fan. Change nothing else.", then corrected: "sorry, 2 Binturong feet closer". The words leave four things open.
(UPDATED 2 Jan 2027: the owner saw the 2-foot mock-up, said "way too much", and gave the numbers below. (a) to (c) are now her decision, (d) stays an AI default.)
(a) ANSWERED: exactly F in total (the new distance is the old one minus F, within 2 px), split half each: Kancil 0.5F, Binturong 0.5F, from the ORIGINAL positions.
(b) ANSWERED: Kancil may cover the fan but does not have to; there is no depth limit; Binturong's face is never covered (the only hard limit). Other fur of Binturong is information only.
(c) ANSWERED: Kancil 0.5F and Binturong 0.5F toward each other; Red Panda and Peafowl keep their original absolute positions. Option B: no limit on the fan, only the face stays clear.
(c, note) Side effects for the engineer to report: Kancil moves toward Binturong, away from Red Panda, so their overlap shrinks or stays; Binturong moves away from Peafowl, so that overlap shrinks or stays. Both stay inside the IR-378 (f) tail zones.
(d) Measuring F: default is the unbroken opaque run holding the lowest opaque pixel, read 3 px above the lowest opaque row. Option B: the owner states the foot length in pixels.
Also for information: IR-378 priority (2) "Binturong's fan never covers Kancil" stays true (Kancil is in front); the new part is only that Kancil may cover the fan.
