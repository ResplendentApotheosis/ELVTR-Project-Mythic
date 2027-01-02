# Zodiac Forest — Match-3 GDD (MVP)

Nov 25, 2026 · @Angeline

## Overview

Zodiac Forest is a 2D chibi match-3 where four animal friends (Kancil the mouse-deer, Binturong, Red Panda and Peafowl) clear a spreading curse from their forest, free mummified creatures, and recover the scattered souls of the 12 Zodiac guardians. The MVP ships levels 1–50: the journey to the Jade Temple, the Proboscis Monkey's revelation, and the full restoration of the first guardian, the Rat, at level 50. Levels 1–50 are the whole MVP scope, ending on the Rat's restoration; nothing is added to it before launch.

**Pitch:** Fast, physical match-3 feel (to the measured timings in Feel, juice & sound) and layered boards, wrapped in a Chinese-zodiac rescue story told by four Asian forest animals, each of whom is also a booster. Every soul fragment visibly brings a guardian closer to waking.

**Design pillars**

1. **Feel first.** Every swap, fall and blast is fast, bouncy and loud; feel is measured, not guessed.
2. **Every board is a rescue.** Goals are framed as freeing creatures and dispelling creep, never "collect 30 blue".
3. **Layers make the puzzle.** Underlays, overlays and blockers turn colour-matching into small spatial puzzles.
4. **Story as reward.** A story beat on every hard level (every 5th from 15) and a chapter card every 25 levels.
5. **Souls restore the world.** Every fragment the player frees visibly brings a guardian closer to waking. Carrying fragments into Part 2 games and PvP is a post-MVP goal, not an MVP feature.

| Item | MVP decision |
| --- | --- |
| Levels | 1–50, ending on the Rat's restoration (51–60 move to the first update) |
| Audience | Casual mobile players aged 18–45 and the wider Lunar New Year audience who enjoy cute animals and folklore; new match-3 players are welcome (proposed, confirm) |
| Why switch to it | Four named animal heroes who talk, quip and act as the boosters; the Paper Crane; a fair lives and pop-up model. Full launch timed to a Lunar New Year with a community push |
| Success test | Android D1 ≥ 35% and D7 ≥ 12% (see Retention test) |
| Platforms | Web (itch.io) and Android first; iOS later |
| Engine | Godot 4.7.x stable, GDScript |
| Art | 2D chibi, primary colours (tbc) |
| Monetization | None in MVP; prove retention first |
| Budget | Option A (lean, about US$210) until live feedback |
| Out of scope | Sort games, The Great Race and other Part 2 ideas (kept in the project's Part 2 backlog) |

## Research basis

This GDD now follows your Match Villains research pack (118 levels of footage plus a sound analysis): we copy MV's measured rhythm and feel, keep regular levels lighter than MV, and fix its top complaints. All MV names, art, characters and UI stay out.

**Research files (Mythic project, `research/match-villains/`)**

| File | Used in |
| --- | --- |
| `README.md` | Benchmarks, market context, design stance |
| `level_agent_brief.md` | Obstacle IDs OB02–OB17, level design rules, level JSON schema, validation checklist |
| `levels_1_100_plan.csv` | The level plan for 1–100 (tier, moves, goals, unlocks, board shape, target win rate) |
| `mv_level_log_1_40.md`, `mv_level_log_41_118.md` | Pacing benchmarks, debut levels, hardest levels |
| `mv_sound_analysis.md` | Feel, juice & sound |

**What the footage showed, and what we do with it**

| MV finding | Mythic decision |
| --- | --- |
| 4 tile colours through all 118 levels | 4 colours throughout (primary colours for the chibi style) |
| Moves 16–39, mostly 20–26 after level 26 | Moves 30 early, 24–26 mid, 21–25 later; never below 16 |
| New obstacle every 3–5 levels early, then every \~10, debuting on the level after a hard one | Same rhythm: 11 obstacles in the MVP (the last at 41; the Water gourd, added 15 Dec 2026, debuts at 31 with Healing dew; moved from 4 on 25 Dec 2026, row 175), 17 by level 96; Nian's Eye moves to 61 |
| Hard level every 5th from 15, 3–5 goals | Hard every 5th from 15 with 3–4 goals; finales at 25/50/75/100 |
| Difficulty from goal load, not move starvation; hardest levels are open boards | Regular levels stay at 1–3 goals (MV's 4–5-goal regular levels caused its stalls at 59, 67, 87, 98) |
| Boosters unlock one at a time with free uses (11, 16, 22, 29) | Unlocks at 11, 16, 23, 29 and 36, each a hero booster; none shares a level with an obstacle debut |
| Three-layer move sound; cascades every \~160 ms; shard-style breaks | Sound spec in Feel, juice & sound |
| Top complaints: pay-to-pass difficulty, 8–9 pop-ups before Play, double-pressure fail flow, lives lock-out, misleading ads | An optional continue that's never hidden, generous lives, a clean lobby, honest store video |
| 14-day "100 new levels" cycle and \~20 event types | Not feasible solo; at most 3 evergreen live-ops loops after launch |

**Market context (AppMagic estimates via the pack):** MV launched November 2024; ad-free, IAP-only; roughly US$25–36m lifetime IAP by end-2025. We copy design lessons, not its user-acquisition spend.

## Story & world

The Nian has cursed Zodiac Forest: a creeping decay spreads across it and wraps its creatures like mummies. Kancil the mouse-deer and three friends set out for the Jade Temple to ask the 12 Zodiac guardians for help, only to learn the guardians have already fallen. At level 30 they choose to restore the guardians themselves, one soul at a time.

**Cast**

| Character | Role | Notes |
| --- | --- | --- |
| 4 heroes: Kancil, Binturong, Red Panda, Peafowl | Player's party, led by Kancil; they narrate levels and posters, and each one is a booster | Cute chibi animals; profiles, voices and boosters in The four heroes below |
| Proboscis Monkey | Guardian of the Jade Temple, not one of the 12 zodiac guardians; gives the reveal at 25 and joins as guide at 30 | Sage mentor with a big nose and bigger opinions |
| The Nian | Main villain | Folklore beast that fears red, fire and loud noise; never fought directly in the MVP |
| Nian's forces | Faces of the hard levels, shown in story cards | Two forces in the MVP, the Creep Wraith (first sighting at 7, its fights at 15 and 20) and the Stone Golem (from 40), reused across every hard-level story card |
| 12 Zodiac guardians | Turned to stone; souls shattered into fragments | Restored one by one; Rat first |
| Mummified creatures | Forest friends wrapped in creep | Freeing them is the most common level goal |

**How the folklore shapes play:** because the Nian fears red, fire and noise, the player's best tools are themed that way: firecracker specials, red lanterns that burn away creep, drum combos that shake loose stone. Fire, red and noise belong only to the player's side; the Nian's own hazards use a separate Curse family.

**Story beats, levels 1–50 (51–60 kept as the post-MVP plan)**

Each beat plays once, the first time its level is reached; retries skip it; the save remembers which were seen. Every story scene plays in the in-between slot: after the "Level won!" pop-up and before "Next level" (owner decision, 28 Dec 2026), including the scenes that introduce a level and the finales 25 and 50; a failed attempt never plays one. The level 1 opening comic still plays at game start, before the board.

| Level | Beat | Delivered as |
| --- | --- | --- |
| 1 | Home is decaying; friends are being wrapped by creep. The four set out | Intro comic (4 panels, skippable; see The four heroes) |
| 7 | The Creep Wraith drifts over the forest and leaves a trail of purple creep goo on the ground. Kancil: it is the Wraith's trail, and a match on top of it scrubs it clean (added 25 Dec 2026; the goo now has a cause, and the water gourds are no longer introduced at 4) | Story scene (after Play) |
| 15 | Hard level: a Creep Wraith blocks the river crossing. Binturong asks how to get past; Kancil tricks it into chasing its own shadow | Story scene |
| 16 | A sleeping pangolin lies wrapped in creep goo. "Look, what have we here?" The party decides to unwrap it (added 21 Dec 2026, so the first rescue is not a surprise) | Story scene (after the win) |
| 17 | First freed creature tells of a dark beast at the river | Story scene |
| 20 | The Creep Wraith, the first mid-boss, guards the temple road; party breaks through | Hard level + story scene |
| 25 | Jade Temple. Proboscis Monkey: the Nian defeated all 12 guardians; their bodies are stone, their souls scattered. He survived only because the temple's red lanterns kept the Nian out; the guardians fell because the Nian caught them away from the temple. But a soul can be gathered again, and a guardian whose soul is whole will wake | 12-page story scene (the heroes meet the Monkey at the Jade Temple, then he tells the story) after the win, shown on the Jade Temple picture; soul fragments unlock |
| 30 | Monkey joins as guide. Binturong asks who will save the forest now; Kancil's answer: the four will wake the guardians themselves. The Rat fragment freed at 26 begins to glow. The Monkey hands the Binturong the first water gourds, filled at the Jade Temple's spring; the Binturong sees that Purifying Water can heal the goo and the forest (moved from level 4, 25 Dec 2026, row 173) | Story scene |
| 35 | Hard level: the Creep Wraith returns to snatch the next Rat fragment; Red Panda spots it from the treetops | Story scene |
| 40 | Hard level: Nian's Stone Golem tries to smash the Rat's statue in the bamboo grove; Kancil tricks it into smashing a boulder instead | Story scene |
| 45 | Hard level: the Stone Golem stirs again; Peafowl's loud call warns the party just in time | Story scene |
| 50 | Rat guardian restored: the statue cracks, the Rat wakes, blesses the party and sniffs the wind toward the Ox's valley. Kancil: "One guardian down. Eleven to go." End of the MVP | Story scene + celebration after the win |
| 51 (post-MVP) | The Rat sniffs out the Ox's trail; every fragment in 51–60 is an Ox fragment | Dialogue |
| 55 (post-MVP) | Hard level: the Ox's statue lies half-buried in stone; Binturong asks whether the Ox can hear them, and the Rat says yes | Story scene |
| 60 (post-MVP) | Cliffhanger: the Nian notices the Rat has woken. Its great Eye opens over the Ox's valley. Kancil: "Then we just have to be quicker than it." | Dialogue + cliffhanger card (Nian's Eye reaches the board at 61, after the MVP) |

**Story choices to confirm** are listed under Open questions at the end of this doc.

## The four heroes

Kancil the mouse-deer leads and narrates the story. Binturong asks the questions that set up Kancil's ideas, and Red Panda and Peafowl chip in with one short line each. All four are real animals whose ranges meet around Yunnan and northern Myanmar, which anchors the forest's look. Each hero is also an in-level booster, so the cast appears on the board and not only in cutscenes.

| Hero | Real animal | Role | Personality | Colour | Booster (unlock level) |
| --- | --- | --- | --- | --- | --- |
| **Kancil** | Lesser mouse-deer, one of the smallest hoofed mammals (about 2 kg); the clever trickster Sang Kancil of Malay and Indonesian folklore | Lead narrator; brings the ideas and solutions | Quick, cheeky, calm under pressure; wins by thinking, not fighting | Yellow | Hoof Tap: removes one single tile (11) |
| **Binturong** | Bearcat with a bushy, prehensile tail; its musk smells like popcorn | Second lead; asks the questions | Big, slow, gentle and curious; always a little hungry | Blue | Tail Slam: smashes a 3×3 block (23) |
| **Red Panda** | Tree-dwelling bamboo eater with a ringed tail; stands on its hind legs to play-fight | Supporting; the scout who acts first | Bold, bouncy, impatient, loyal | Red | Peach Toss: clears one full line in any direction (29) |
| **Peafowl** | Green peafowl: iridescent green, a long eyespot train and a loud "ki-wao" call | Supporting; the lookout and the show-off | Proud, dramatic and loud, but secretly kind | Green | Feather Fan: reshuffles the board (36) |

Animal facts: [Lesser mouse-deer](https://en.wikipedia.org/wiki/Lesser_mouse-deer) · [Binturong](https://en.wikipedia.org/wiki/Binturong) · [Red panda](https://en.wikipedia.org/wiki/Red_panda) · [Green peafowl](https://en.wikipedia.org/wiki/Green_peafowl). Each hero owns one of the four piece colours, so a hero's colour on the board always points back to them.

**How they talk**

- Kancil has the plan or the closing line in every story beat, poster and chapter card; the others may speak more, but the answer is always Kancil's.
- The usual pattern: Binturong asks, Kancil answers with a plan, then Red Panda or Peafowl adds one line.
- In-level lines stay under 12 words; story-card lines stay under 25.
- Combo callouts: the hero whose colour made the combo says the quip.
- On a fail, nobody blames the player; Kancil always offers the next try.
- Using a booster shows that hero acting on the board with one line.

| Moment | Kancil | Binturong | Red Panda | Peafowl |
| --- | --- | --- | --- | --- |
| Level start | "Small hooves, big plan. Let's go." | "Wait, which one do we free first?" | "Race you there!" | "Behold. The forest awaits us." |
| Big combo | "Just as I planned. Mostly." | "Did... did we do that?" | "Again! Again!" | "Magnificent. Almost as magnificent as me." |
| Booster used | "One tap, one problem gone." | "Tail coming through!" | "Straight line, no stopping!" | "Everybody shuffle. Elegantly." |
| Few moves left | "Think first, then hop." | "Is now a good time to worry?" | "Go, go, go!" | "Do not panic. I will panic for all of us." |
| Level failed | "Every good trick needs a second try." | "Hmm. What did we learn?" | "Rematch!" | "A setback. The comeback will be legendary." |
| Level won | "Told you there was a way." | "Can we have snacks now?" | "Too easy!" | "Applause is welcome." |
| Fragment freed | "One more piece of the {guardian}'s soul." | "Is it warm? It feels warm." | "Got it!" | "It glows almost as much as I do." |

**Level 1 intro comic (4 panels, skippable; plays before the board)**

1. The grey forest; creep wraps a sleeping hedgehog. Peafowl: "Our forest is fading!"
2. Binturong: "Oh no, what do we do?"
3. Kancil: "We need to get to the Zodiac guardians. They can stop this!"&#32;
4. Red Panda, already running: "The Jade Temple is upriver. We go now!"

## Core gameplay

Standard swap-to-match on a board up to 9×9 with 4 colours, four special pieces (taught on levels 2, 3, 5 and 6), and rescue-themed goals inside a move limit that never drops below 16.

**Rules**

- Swap two adjacent pieces; a swap that makes no match snaps back (no move used).
- 3+ in a row or column clears. Pieces fall, new ones drop from the top, cascades chain automatically.
- **4 colours** on every level (3 only on a very cramped intro level), as in MV's first 118 levels.
- Every level starts with at least 3 valid moves, no pre-made matches, and one area where a special is easy to make.
- No possible move: free shuffle with a short animation.
- Specials fire when swapped, tapped (tap costs a move) or hit by another special; they have no colour and are never part of a match.
- Win: all goals done before moves run out. Leftover moves become Bamboo Rockets that fire for bonus coins ("Forest Festival" finale). Each finale Rocket is a row or column Rocket, 50/50, picked independently (seeded), and replaces a random uncovered plain piece (seeded), never a special, fragment, drop item, hatchling or obstacle; if none is left, it still pays 5 coins and fires along a row or column from just outside the board edge, replacing nothing (owner, 23 Dec 2026). All finale Rockets appear at once, in the same frame (at most 0.05 s apart), each replacing its piece in place, while the moves counter counts down to 0; then they all take off together and fire. The board settles fully after the blasts (owner, 24 Dec 2026). Everything a move does (matches, cascades, specials) counts for it, so finishing the goals on the last move is a win with 0 finale Rockets. The moment a goal's count is reached, the game shows it as done (a "goal done" event) while the rest of the move still plays; if one hit finishes two goals, they show in goal-bar order. When the last goal is done, the rest of that move still happens in full (the rest of the match or special, falls, refills, waiting specials, second blasts, cascades, any free shuffle); the win is declared once the move has fully settled, and the finale starts on that settled board. The fail is also checked only once the move has fully settled.
- **Fail flow:** an optional "+5 moves" when moves run out, offered up to 5 times per attempt (300 coins, then 500 each) whatever the board state; declining goes to the retry screen. No "you'll lose event progress" warning.
- **Retries:** each attempt gets a new random seed, so a retry shows a new starting board and new refills; every "seeded" draw uses the attempt's seed. Tests and the bot pass a seed in to repeat a run exactly.

**Pieces (4 colours):** pink peach, golden bell, light-blue fan, green peafowl feather. Shapes differ as well as colours, for colour-blind players.

**Special pieces**

| Made by | Special | Tutorial level | Effect |
| --- | --- | --- | --- |
| 4 in a line | Bamboo Rocket | 2 | Clears its full row or column |
| L or T shape (5) | Firecracker | 3 | One 3×3 blast (noise scares the Nian). Changed 13 Dec 2026: was twice (row 158) |
| 2×2 square | **Paper Crane** (signature) | 5 | Flies to a goal tile; its target is shown with a dotted path before it flies. Bumps other Cranes: a swap that leaves a Crane touching another Crane sets that Crane off too (see Combos and Interaction rules) |
| 5 in a line | Jade Orb | 6 | Clears every uncovered plain piece of the colour it's swapped with; specials and pieces under an overlay are left alone |

The Paper Crane is the one "signature, telegraphed" twist the research recommends: always helpful, and always shows where it will land.

**Combos (swap two specials)**

| Combo | Result |
| --- | --- |
| Rocket + Rocket | Row and column cross |
| Rocket + Firecracker | 3-wide row and 3-wide column |
| Firecracker + Firecracker | One 5×5 blast. Changed 13 Dec 2026: was twice (row 159) |
| Paper Crane + Firecracker | The Crane picks up the Firecracker, flies to its usual target (shown with the dotted path) and the Firecracker's 3×3 blast goes off where it lands. Added 4 Dec 2026; one blast since 13 Dec 2026 (row 158) *Landing cell chosen by blast value since 14 Dec 2026 (row 168).* |
| Paper Crane + Rocket | The Crane carries the Rocket to its usual target; the Rocket fires its own line (row or column, as it was) through the landing cell. Added 4 Dec 2026 *Landing cell chosen by blast value since 14 Dec 2026 (row 168).* |
| Paper Crane + Paper Crane | The most important combo: 3 Paper Cranes fly instead of 2. Each is its own special and picks a different target; they fly one after another. Added 13 Dec 2026 (row 160) |
| Paper Crane + Jade Orb | Like Jade Orb + special: every uncovered plain piece of the most common colour turns into a Paper Crane, and the Cranes fly one at a time to their own targets. The Orb and the swapped Crane are used up. Added 4 Dec 2026, corrected the same day (the Crane no longer carries the Orb first) |
| Jade Orb + special | Every uncovered plain piece of the most common colour becomes that special. The converted pieces leave the board at once and their cells refill; each fires from the cell it was converted in, lowest then left-most, one at a time |
| Jade Orb + Jade Orb | Clears the whole board and hits the top layer of every cell once |

The Paper Crane always takes the lead in a combo: swapped with a Rocket or Firecracker it carries that special to its target, and swapped with a Jade Orb the most common colour turns into Cranes (above). Crane + Crane is a combo (since 13 Dec 2026, row 160): 3 Cranes fly, each to its own target. Cranes also bump each other: if a swap leaves a Crane touching another Crane (up, down, left or right, any colour), that Crane is set off too, and the bump carries on to every Crane touching it, like a Newton's cradle, so a row of Cranes goes off together. It works the same for every player: there is no swipe strength to get right. Only Cranes bump; Rockets, Firecrackers and Jade Orbs do not. Each Crane then flies on its own to its own target. Two combos get a tutorial: Rocket + Rocket at level 8 and Rocket + Firecracker at level 12. The others are found through play, and the idle hint shows a combo swap whenever one exists. The Crane bump is not taught and the idle hint does not show it; players find it through play.

**Goals per level:** 1 on intro levels, 1–2 on easy levels, 2–3 on medium levels, 3–4 on hard levels, 4 on finales. Goals are always obstacles to clear, free or collect (see the obstacle table); No colour goals in levels 1–50; every goal is an obstacle goal. One unit of a goal is one obstacle fully gone (a bramble with no layers left, a moss or goo cell cleared, a pillar ground down, a creature freed, an idol cleared, a cart freed, a drop item collected, a cell given dew); the count equals the number placed (trial). A goal's progress stops at its count. On a fragment level the soul fragment is always one of the goals and uses one of the tier's slots, never an extra one, so a level cannot be won without it.

## Allies and goals (owner decisions, 21 Dec 2026)

Every board is a rescue (principle 2). Creatures and soul fragments are **allies**: they are freed or saved, never "cleared" or "destroyed", and no special, combo or booster deletes one. There are only two verbs for them.

| Ally | Where | What the player does | What the player sees |
|---|---|---|---|
| Wrapped creature (Mummified creature, OB07), for example the pangolins | From level 17 | **Unwrap** it: match next to it; a special also loosens the wrap | The bandages loosen with each hit. On the last one the creature pops free, says "Thank you!" or "Yay!" in a small bubble (shown only for the first one freed in each level), and **rolls off the board**. The goal counter says "freed" |
| Soul fragment in a creep cocoon (OB07) | Levels 26–33 | **Unwrap** it the same way | It floats up to the goal bar. The counter says "freed" |
| Lost hatchling (OB11) and a soul fragment riding a piece (OB11) | Hatchlings from 34, fragments from 38 | **Bring it down** to the bottom row | It hops into the goal bar. The counter says "saved" |

Rolling off the board is the animation of freedom, not a new rule: a freed creature does not hit anything and nothing else on the board reacts. A rolling-and-hitting pangolin is not part of the MVP.

**Names used in play and in the GDD**

| Said in play | GDD name |
|---|---|
| Harvest cart | Harvest cart (OB05; replaced the Lantern shrine, row 176) |
| Fallen stone | Fallen pillar (OB06) |
| The water in the gourds | Purifying Water; opening a gourd spreads healing dew |

## Interaction rules

Every special, obstacle and layer follows this one table. MatchResolver, the GUT tests and the level bot all read from it, and it must be finished before the week-9 grey-box.

| Question | Rule |
| --- | --- |
| One match fits two specials | Make only the strongest: Jade Orb (5 in a line) > Firecracker (L or T) > Bamboo Rocket (4 in a line) > Paper Crane (2×2) |
| Tapping a Jade Orb | Clears every piece of the most common colour on the board; costs a move like any tap |
| What a special hits | Each cell it covers takes one hit, on the top layer only (overlay, then content, then underlay); a special made during the same move is never hit (row 177) |
| Obstacles bigger than one cell | Take at most one hit per special, however many of their cells it covers |
| Two-hit obstacles (Frozen idol) | Each adjacent match or each special counts as one hit |
| Where the Paper Crane flies | To the remaining goal with the fewest hits left; an unfreed soul fragment always comes first. Dew goal: an uncovered target cell. Harvest cart: counts as one piece of a colour it still needs. Paper-screen lantern: a landing is one screen hit on a closed lantern and lights an open one *A Crane carrying a Rocket or Firecracker picks its goal and landing cell by blast value, row 168 (14 and 24 Dec 2026).* |
| Soul fragments and drop items | Never destroyed by any special, combo or board clear. A freed cocoon collects its fragment at once; a drop item still has to reach the bottom row unless a Crane or Orb + Orb collects it |
| Jade Orb + Jade Orb | Clears the whole board, collects every collectible goal item (fragments included) and hits the top obstacle layer of every cell once (goo under moss is not hit). Other specials are cleared without firing |
| Hazards | None in the MVP. Nian's Eye moves to level 61 and Nian's Jar stays at 86; their beam and trap rules are written before level 61 is built |
| Crane swapped with another special (Jade Orb included) | The Crane takes the lead: with a Rocket or Firecracker it carries that special to its target, where the special goes off; with a Jade Orb the most common colour turns into Cranes that each fly to a target (see Combos). With another Crane it is a combo (13 Dec 2026, row 160): 3 Cranes fly, each its own special with a different target, one after another |
| Crane bump | A swap that leaves a Crane touching another Crane (up, down, left or right, any colour) sets that Crane off, and the bump carries on to every Crane touching a bumped Crane. Each bumped Crane is lifted off the board and fires as its own special after the swapped Crane, from the shared waiting list (row 04: lowest, then left-most), picking its own target, so in a row Crane 1, Crane 2, tile, Crane 3 the flights are Crane 3, Crane 1, Crane 2 (owner, 28 Dec 2026: the swapped Crane and every bumped Crane, 3 or 4, lift off the board together, not as a wave; only the flights follow this order). The swapped Crane flies as usual. Only Cranes bump. Only the player's swap bumps (not a tap, booster, fall, refill, cascade or a Crane made by a match; row 138). The carry reaches the whole connected group of Cranes, sideways and round corners (row 139). Contact is read on the board as the swap leaves it; a match the swap makes resolves first, then the bump; a Crane in that match is not bumped twice but passes the carry on (row 140). Every accepted Crane swap bumps, combos included, Crane + Jade Orb too (row 142). A Crane under moss is not bumped and passes nothing on (row 144) |
| Firecracker blast | One blast, once: a Firecracker's 3×3 and Firecracker + Firecracker's 5×5 each go off once (changed 13 Dec 2026, rows 158, 159; was two blasts counting as one hit) |
| Which obstacles are multi-cell | Fallen pillar (OB06) and any obstacle drawn across 2 or more cells. Creep moss (OB03) is one obstacle per cell |
| Hero boosters on fragments and drop items | Never deleted. Hoof Tap, Tail Slam and Peach Toss collect a fragment or drop item they hit; Feather Fan moves pieces only, never fragments or drop items |
| Hero boosters on everything else | Like a special: one hit per cell, top layer only; a multi-cell obstacle takes at most one hit per use. Peach Toss's diagonal follows the same rule. A booster that hits a special sets it off (a chain, row 04), and the cell takes both the booster's hit and the special's own hit; this includes a special locked under moss. Hoof Tap on a Jade Orb acts as an Orb tap: the Orb's cell clears, pieces fall and refill, then the most common colour on the new board is cleared (the Orb's own cell left out); if no plain piece is left, the use still counts and the Orb is removed |
| Continue offer | Always shown when moves run out (never after quitting), whether or not the goals can still be reached. Up to 5 offers per attempt: the 1st costs 300 coins, the 2nd to 5th cost 500 each. A player who can't pay still sees the offer with "you have less than N coins" (N = that offer's price) and can only decline. Declining ends the attempt and goes to the retry screen |
| Quitting mid-level | Counts as a fail: costs a life (except on finales) and counts as that level's first try. Goes straight to the fail result, with no continue offer. Closing the app, a crash or the phone killing it mid-level counts as a quit (life lost where a fail costs one, first try used and logged, win streak reset); the next launch opens the map, not the level |

### Rules clarifications (owner decisions, 27 Nov 2026)

These answer the Rules Keeper's open questions OQ-01 to OQ-153, and OQ-158 to OQ-167 (owner's specials review, 13 Dec 2026) (`spec/open_questions.md`). Later questions are tracked there until answered. Rows marked *trial* are trial decisions to revisit after playtesting.

| OQ | Question | Rule |
| --- | --- | --- |
| 01 | Rocket direction | Fires ACROSS the line it was made from (changed 17 Dec 2026, owner decision): a horizontal 4 makes a Rocket that clears its column (up and down), a vertical 4 makes a Rocket that clears its row. Its icon shows the direction, and faces where it will shoot (presentation only, owner decision 17 Dec 2026, OQ-206): a column Rocket faces down in the upper half of the board and up in the lower half; a row Rocket faces right in the left half and left in the right half. The halves are counted on the level's 9×9 grid, holes ignored. On the exact middle line (row 5 or column 5) a column Rocket faces down and a row Rocket faces right. A falling Rocket turns when it lands. Applies to swaps and cascades alike |
| 02 | Where a new special appears | A special made by a swap (Rocket, Firecracker or Paper Crane) appears on a swapped cell that is in its match: the cell the player moved into if the match contains it, otherwise the other swapped cell (the start cell). In cascades: the lowest then leftmost cell of the match (the crossing cell for an L or T). A Jade Orb, in a swap or a cascade, appears on the middle cell of its line (for an even line, the lower then left-most of the two middle cells) Two crossing lines of 5 or more make one Orb, on the middle of the longer line (the horizontal line if they are equal) (owner decision, 17 Dec 2026) |
| 03 | Special swapped with a plain piece, no match | The special fires and the swap costs a move. Snap-back applies to two plain pieces, and to a drop item swapped with a plain piece (no move used). A Jade Orb swapped with a plain piece clears that piece's colour |
| 04 | Special hit by another special | It fires too (a chain). Set-off specials are lifted off the board and share one waiting list: the lowest, then left-most, fires next. Before each waiting special fires, pieces fall and refill; cascade matches wait until all waiting specials have fired (between a Firecracker's two blasts, pieces fall, refill and cascades clear; a special matched in those cascades joins the waiting list and fires after both blasts). A set-off Jade Orb fires when its turn comes: like a tapped Orb, it clears the most common colour, counted after pieces fall, with its own cell left out (changed 3 Dec 2026; was "removed without effect") *Exception 26 Dec 2026: a special made during the move is not hit by it, row 177.* |
| 05 | Cascade matches | Make specials by the same rules as player matches |
| 06 | 6 or more in a line | Makes a Jade Orb. Mixed shapes follow the shape-priority rule |
| 07 | One swap making two matches | Both resolve, and each can make its own special; each appears on the swapped cell in its own match |
| 08 | One match next to a multi-piece obstacle | One hit to that obstacle. Only up, down, left and right count as "next to", never diagonals |
| 09 | Specials and underlays | Pieces are not obstacle layers. A special clears the piece and gives one hit to the top obstacle layer in that cell; with no overlay or blocker, the underlay (goo or dew) takes the hit. A Jade Orb covers every cell whose piece it clears |
| 10 | Pieces cleared by a special | Don't hit neighbouring obstacles. Only matches hit neighbours; specials hit only the cells they cover |
| 11 | Firecracker's second blast | Hits the same centre cell after pieces have fallen. An obstacle hit by the first blast takes no hit from the second *Replaced 13 Dec 2026: row 158.* |
| 12 | Combos and the one-hit rule | A combo counts as one special *Replaced 13 Dec 2026: row 163.* |
| 13 | Combo centre | The cell the player moved the special into |
| 14 | Colour ties ("most common colour") | Broken in a fixed order: red, yellow, blue, green |
| 15 | Jade Orb swapped with a Crane | A combo since 4 Dec 2026, like Jade Orb + special: every uncovered plain piece of the most common colour turns into a Crane and each flies to its own target; the Orb and the swapped Crane are used up (was: the Orb clears the most common colour, then the Crane flies) |
| 16 | Crane landing | Gives one hit to its target cell, or collects the fragment or drop item there. It also clears its own starting cell when it takes off |
| 17 | Crane targeting | Aims at one obstacle cell of the goal with the fewest hits left (an unfreed fragment always first). Ties: closest to the Crane, then top-most, then left-most. No goal left: the nearest remaining obstacle; if none, a seeded random piece *Changed 14 and 24 Dec 2026 for a Crane carrying a Rocket or Firecracker: row 168.* *26 Dec 2026: a special made this move is never picked, row 177.* |
| 18 | Do specials keep a colour? | No (changed 5 Dec 2026, row 131): no special has a colour (one asset each) and none is ever part of a match; a special between pieces breaks the line. Specials fire when swapped, tapped or hit by another special (a Crane also by the Crane bump) |
| 19 | Falling and refill | Pieces locked under an overlay (moss) don't fall. Other pieces fall straight down; where a cell can't be filled from above because of a blocker, a piece may slide in diagonally. New pieces drop in at the top of each column, or at spawner cells where the level has them. A locked piece counts as a blocker (the cell below fills by a diagonal slide). Pieces fall straight through non-playable cells |
| 20 | Where drop items are collected | On reaching the bottom playable cell of their column. If a level lists `exit_columns`, only those columns collect |
| 21 | What can be swapped | Any two orthogonally adjacent pieces, including specials and drop items. Not obstacles, cocooned fragments, empty cells, or pieces locked under an overlay (moss) |
| 22 | Free shuffle | Moves only plain pieces and specials, never obstacles, fragments, drop items or pieces locked under an overlay; must leave at least one valid move and no ready-made matches |
| 23 | When the continue offer is shown | Always when moves run out, whether or not the goals can still be reached (count and prices: row 39) |
| 24 | Rockets made by Jade Orb + Rocket | Each gets its own direction, row or column, 50/50, drawn independently from the level's seeded random number generator, one draw per Rocket in order lowest then left-most; the direction of the swapped Rocket is not copied (owner decision, 17 Dec 2026) |
| 25 | A special whose match doesn't include the player's cell | Appears on the start cell (the other swapped cell). If a match contains both swapped cells, the cell the player moved into. Cascade placement is only for cascades. This does not apply to the Jade Orb, which always appears on the middle cell of its line. |
| 26 | Swapped specials that don't combo | The swap completes; any match it makes resolves first, then each special fires from the cell it sits in. When a swap makes a match, the swapped special is lifted off the board as the match resolves; its cell refills in the fall and it fires from the cell it was in right after the swap |
| 27 | Chain order | Set-off specials fire lowest first, then left-most, from their cell after pieces fall. A set-off Jade Orb clears the most common colour (row 04). Orb + Orb still clears other specials without firing them |
| 28 | The "+" shape | Counts as an L/T and makes a Firecracker |
| 29 | Pieces under an overlay (moss) | Locked: can't be swapped and don't fall, but can be part of a match. A match through a covered piece clears it and hits the overlay, not the underlay. A cell emptied under a surviving overlay refills by normal falling. A special made in a covered cell appears there under the overlay, locked (can't be swapped, fall or be tapped); another special can set it off |
| 30 | Drop item swaps | No match: snaps back with no move used. A Rocket, Firecracker or Crane swapped with a drop item fires as with a plain piece; a Jade Orb swapped with one acts as an Orb tap |
| 31 | Healing dew | When a match clears a piece on a dew cell, every cell cleared by that match gets dew. When a special clears a piece on a dew cell, dew spreads one step: a cell the special covers (obstacle cells included) gets dew only if it touches, up, down, left or right, a cell that had dew before the special fired (row 46). Goo blocks dew: the goo takes its hit first, and the cell gets dew only if that hit removed the goo. A Crane landing on an uncovered target cell clears the piece there and gives it dew *Changed 13 Dec 2026: row 162.* |
| 32 | Between the Firecracker's blasts | Pieces fall, refill and cascades clear, then the second blast. A special matched in those cascades waits on the shared list and fires after both blasts (changed 3 Dec 2026). Firecracker + Firecracker and Firecrackers made by Jade Orb + Firecracker use the same timing *Replaced 13 Dec 2026: row 158.* |
| 33 | "Of a colour" for the Jade Orb | Only uncovered plain pieces count towards the most common colour and are cleared or converted; pieces under an overlay are ignored (Orb + Orb still clears the whole board) |
| 34 | Paper Crane details | Distance is straight-line. Hits left: dew = uncovered target cells, cart = pieces still needed, drop items = items still to collect, paper-screen lanterns = remaining screen hp + 1 for each unlit lantern. A cart landing counts as the colour it needs most (ties: seeded random). Take-off counts as a special on its own cell. In Crane + Crane, the dragged Crane flies first *26 Dec 2026: a special made this move on the take-off cell is not hit, row 177.* |
| 35 | Gravity order | Straight falls first, then diagonal slides (upper-left before upper-right). Every column refills at its top playable cell; spawners add extra entry points |
| 36 | Boosters on a cell with a piece and an obstacle | Every booster clears the piece and gives the top obstacle layer one hit |
| 37 | Jade Orb + Jade Orb on two layers | Top layer only: moss over goo loses one moss layer; the goo is untouched |
| 38 | Crane with no goal left | Uncovered dew target cells count as remaining obstacles; landing there gives the cell dew |
| 39 | Continue offer count, price, decline | Up to 5 offers per attempt: 1st 300 coins, 2nd to 5th 500 each. Declining ends the attempt (retry screen). A player who can't pay sees "you have less than N coins" and can only decline |
| 40 | Win-finale Rocket direction | Random per Rocket, row or column (seeded) |
| 41 | Locked covered pieces | A match through one clears it and hits the overlay, not the underlay; the shuffle leaves it in place; it acts as a blocker, so the cell below fills by a diagonal slide |
| 42 | Jade Orb and covered pieces | Ignores plain pieces under an overlay: they don't count, aren't cleared or converted, and their cells are untouched |
| 43 | Crane on a cart needing two colours equally | Seeded random picks the colour the landing counts as |
| 44 | Falls before a waiting special fires | Pieces fall and refill before each waiting special fires; cascade matches wait until every waiting special has fired. Between a Firecracker's two blasts, cascades still clear; specials matched there wait (row 32) *Changed 13 Dec 2026: row 158.* |
| 45 | Holes in a column | Pieces fall straight through non-playable cells |
| 46 | Dew from a special (*trial*) | Dew spreads one step: a playable cell the special covers gets dew only if it touches (up, down, left or right) a cell that had dew before the special fired, including cells where it only hit an obstacle or held a fragment or drop item. Changed 4 Dec 2026 (was every covered cell): one special flooded a dew goal, so dew levels were won with many moves to spare *Replaced 13 Dec 2026: row 162.* |
| 47 | Chain inside a chain (*trial*) | One shared waiting list: the lowest, then left-most set-off special fires next |
| 48 | Jade Orb + Rocket/Firecracker waiting (*trial*) | Converted pieces leave at once and their cells refill; each fires from its converted cell, lowest then left-most, one finishing before the next |
| 49 | Crane landing on an uncovered dew target | Acts like a special on that cell (the piece is cleared) and gives it dew |
| 50 | Specials on a lantern shrine (*trial*) | A special covering a shrine lowers its hp by 1 (once per special) and doesn't change the colours it needs *Replaced 25 Dec 2026: row 176.* |
| 51 | Continue offer after quitting | Never: quitting goes straight to the fail result |
| 52 | Offers 2–5 for a player with 300–499 coins | The offer still shows; the message names that offer's price; only Decline works |
| 53 | Finale Rocket odds | Each Rocket is its own 50/50 row-or-column pick (seeded); a finale can by chance be all rows or all columns |
| 54 | Swapped specials during the fall | Lifted off the board as the match resolves; their cells refill; each fires from the cell it was in right after the swap |
| 55 | How matches fill a lantern shrine | Each needed-colour piece in a match next to it fills it by one; lit when no colours are needed or hp reaches 0; a Crane landing counts as one needed piece and doesn't lower hp *Changed 13 Dec 2026: row 161.* *Replaced 25 Dec 2026: row 176.* |
| 56 | Dew onto creep goo | Goo blocks dew: the goo takes its hit first; the cell gets dew only if that hit removed the goo |
| 57 | Cascade special made on a covered cell | Appears under the overlay, locked: can't be swapped, fall or be tapped; another special can set it off |
| 58 | Where a finale Rocket appears | Replaces a random uncovered plain piece (seeded), never a special, fragment, drop item, hatchling or obstacle; if none is left, it still pays 5 coins and fires from the board edge (row 60). *Changed 23 Dec 2026* |
| 59 | Shrine: which match pieces count | If any piece of a match touches it, every needed-colour piece in that match fills it. Matches never lower hp. A lit shrine is removed and its cells fill by falling *Replaced 25 Dec 2026: row 176.* |
| 60 | Fallback finale Rocket and settling | With no plain piece left, the Rocket fires along a row or column from just outside the board edge, replacing nothing and hitting each cell on its line like any special. All finale Rockets, edge ones included, take off together once they have appeared; the board settles fully after the blasts. *Changed 23 and 24 Dec 2026* |
| 61 | Coloured special in a match next to a shrine | Void since row 131: no special is ever part of a match |
| 62 | One unit of a goal (*trial*) | One obstacle fully gone (a bramble with no layers left, a moss or goo cell cleared, a pillar ground down, a creature freed, an idol cleared, a cart freed, a drop item collected, a cell given dew); the count equals the number placed |
| 63 | Goals finished by the last move | Everything a move does counts for it; finishing on the last move is a win with 0 finale Rockets |
| 64 | When win and fail are checked | Both only once the move has fully settled. Each goal shows as done the moment its count is reached, while the move still plays. The winning move plays out in full, then the finale starts on the settled board (changed by OQ-72) |
| 65 | Fragment in `goals` | An obstacle goal with a flag, e.g. `{"obstacle": "OB07", "count": 1, "fragment": true}`; its cocoon or drop item also counts toward a plain OB07 / OB11 goal on the same level |
| 66 | Dew goal targets (*trial*) | Every playable cell is a target; progress counts cells with dew, seed cells included from the start *Replaced 15 Dec 2026: row 169 (every playable cell, and no seed cells).* |
| 67 | Boosters and moves | Using a hero booster uses no move |
| 68 | Colour goals | None in levels 1–50; every goal is an obstacle goal |
| 69 | Goals on easy and medium levels | Easy 1–2, medium 2–3 (the tier table) |
| 70 | Continues and lives | A life is lost only when the attempt ends in a fail (declined offer, moves out a 6th time, or a quit); at most one per attempt; a win after continues costs no life |
| 71 | Which cocoon or drop item holds the fragment | The OB07 entry in `objects` with `"fragment": true`, or `"fragment_item": n` in `spawn.drop_items` (the n-th item spawned) |
| 72 | The winning move | The whole match or special that finishes the last goal applies, and the rest of the move continues (falls, refills, waiting specials, second blasts, cascades, free shuffle); the win comes once it has settled |
| 73 | Progress past the count | Stops at the count (e.g. 72/72); extra dew is not counted |
| 74 | Dew goal met by seed cells at the start | Not allowed: the count must be more than the number of seed cells *No longer applies since 15 Dec 2026: there are no seed cells (row 170).* |
| 75 | Which obstacle debuts at 4 and which at 17 | Creep moss (OB03) at 4, mummified creature (OB07) at 17 *Changed 25 Dec 2026: moss moved from 7 to 4 (row 175). The level plan file `levels_1_100_plan.csv` is not in this repo and needs the new debuts.* |
| 76 | Retries | Each attempt gets a new seed: a new starting board and new refills. Tests and the bot pass a seed to repeat a run |
| 77 | How a level file lists a harvest cart's tied colours | A count per colour, e.g. `"needs": {"red": 2, "blue": 1}`, colours among the level's colours *25 Dec 2026: the Harvest cart uses the same field; its counts are the pieces tied in the cart, 1 to 4 in total (row 176).* |
| 78 | Paper-screen lantern in the file (*trial*) | A content obstacle (no piece in its cell) with `"color"` and `hp`: adjacent matches or specials take the screen off, then an adjacent match of its colour lights it |
| 79 | When and where drop items appear (*trial*) | The first `max_on_board` start in the top row (seeded columns); each collected item is replaced at the next refill at the top of a random column (seeded), until `total` have appeared |
| 80 | `fixed_tiles` names and colours (*trial*) | `red`, `yellow`, `blue`, `green`, `line_h`, `line_v`, `firecracker`, `crane`, `orb`; no special tile takes a `"color"` (one is rejected, as on an `orb`; row 151); only on cells that would hold a piece, under moss allowed |
| 81 | Smaller level-file rules | A 3-colour level names its colours in `color_set`; no underlay on a `.` cell; no spawners in levels 1–50; `hp` 1–3 for moss and creature (pillar: row 87; a cart has no hp, row 176) |
| 82 | Where pre-level and streak-chest specials appear | Each replaces a random plain piece of the finished starting board (seeded), not under moss, and takes no colour; the board still has no match (the 3-matching-swaps check is made before they are placed, row 152); a Rocket points along whichever of its row and column holds more targets. Pre-level specials are placed in the order Rocket, Crane, Firecracker, each on its own piece; the streak chest's Rocket and Crane come after them |
| 83 | The level 10 story beat | Moves to level 17, the creature intro |
| 84 | Paper-screen lantern details | Lit = removed, its cell fills by falling; a colour match that takes the last screen hit also lights it; a special, combo, booster or Orb + Orb covering an open lantern lights it; a Crane landing is one screen hit on a closed lantern and lights an open one; `hp` 1–3; `"color"` one of the level's colours |
| 85 | Drop-item placement details | Starting items go in the top playable cell of different columns whose top cell holds an uncovered plain piece, numbered left to right; replacements enter in the same refill, in columns getting a new piece, each in a different column |
| 86 | Pre-level Rocket ties and targets | A tie (0 and 0 included) is a seeded 50/50; each goal obstacle with a cell in the line counts once, a dew goal counts the line's playable cells without dew, each drop item counts 1 |
| 87 | Fallen pillar `hp` | 1–4 (other obstacles 1–3) |
| 88 | Smaller level-file errors | Rejected: `color_set` on a 4-colour level, `"color"` on any special tile (`line_h`, `line_v`, `firecracker`, `crane`, `orb`), a cart with missing or empty `needs` or a count of 0 |
| 89 | How lives refill | On real time, also while the game is closed; 20 minutes per life from when lives drop below 5; a clock set back gives nothing back and takes nothing away |
| 90 | Playing at 0 lives | No level can be started or retried, except the chapter finales (25, 50) and while unlimited lives run; the retry screen offers only waiting or buying all 5 |
| 91 | Unlimited lives | 10 minutes after winning a chapter finale, in real time from the win; a fail during them costs no life |
| 92 | App closed or killed mid-level | Counts as a quit: life lost where a fail costs one, first try used, streak reset; the next launch opens the map |
| 93 | Booster unlocks and payment | Unlocks when its level is first started; paid at the moment of use, never ahead; pre-level boosters are three separate items (Rocket, Crane, Firecracker) in any mix, each 150 coins unless owned, spent per attempt |
| 94 | Win streak and the chest | The streak resets when the chest drops; the chest board's attempt uses it up, won or failed; no chest from a 6th win on level 50 |
| 95 | Upgrade milestones at 20 and 50 | Shown, but nothing saved in the MVP; rewards come with the upgrade flow |
| 96 | Story beats | Play once, the first time the level is reached; retries skip them |
| 97 | What a cancelled attempt gives back | Everything: the save returns exactly to how it was before the attempt (booster use or coins, the streak chest, any booster it unlocked, a story beat it marked seen); back to the screen it started from with "This level couldn't be loaded" |
| 98 | Tutorial hints | A `tutorial` field in the level file, `{"teach": ..., "hint_cells": [[x,y],[x,y]]}`, on levels 2, 3, 4, 5 and 6 (Rocket, Firecracker, creep moss, Paper Crane, Jade Orb; the Rocket-on-the-gourd lesson moves to level 31, row 175), and the combo tutorials on levels 8 (Rocket + Rocket) and 12 (Rocket + Firecracker), where the two hint cells hold the two specials; it changes no rule. Since 21 Dec 2026 every new mechanic also has a written prompt, listed in `handoffs/tutorial-and-welcome-scripts.md` (levels 1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13, 16, 17, 19, 23, 26, 29, 31, 34, 36, 38; since 25 Dec 2026 each new element's prompts are a guided tutorial, section 6 of that file, and the old one-line prompts for levels 4, 7, 10, 13, 22 and 34 are replaced). The hint on levels 1, 4 and 5 must point at the move that teaches the level, not the middle of the board |
| 99 | Story beat on level 17 | `"mini"` (the first freed creature); `"intro"` only on level 1 |
| 100 | Which specials move to the swapped cell | Three: Rocket, Firecracker and Paper Crane made by a swap appear on a swapped cell in their match (row 02). The Jade Orb goes on the middle cell of its line instead (17 Dec 2026) |
| 101 | Goal done: two goals finished by one hit | They show as done in goal-bar order (the order listed in the level file); the event carries the goal's index and obstacle ID |
| 102 | How Hoof Tap is used | Arm then tap: the button arms it, a cell tap uses it; the button again or a tap off the board cancels, nothing spent |
| 103 | Hoof Tap refused for coins | The tap is refused and the button stays armed |
| 104 | Armed Hoof Tap on a hole in the board | Counts as off the board: cancels, nothing spent |
| 105 | When Hoof Tap can't be used | While a move or booster resolves, in the win finale, on result screens and during the continue offer |
| 106 | Hoof Tap on a special | Sets it off (a chain, row 04) instead of just clearing it |
| 107 | Hoof Tap on a Jade Orb | Acts as an Orb tap: the most common colour is cleared; no move used; can win |
| 108 | Hoof Tap on a special under moss | Works: the special is set off |
| 109 | Booster hit plus the special's own hit | Both count on the tapped cell |
| 110 | Tail Slam and Peach Toss on specials | Every booster sets off a special it hits |
| 111 | Hoof Tap on an Orb with no plain piece left | The use goes through, the Orb is removed, the use is spent (judged after the fall) |
| 112 | Timing of Hoof Tap on an Orb | Like a set-off special: the Orb's cell clears, pieces fall and refill, then the most common colour of the new board is cleared, then its fall, refill and cascades |
| 113 | The Orb's own cell after the refill | Left out of both the colour count and the clear |
| 114 | A set-off Jade Orb when an earlier Orb in the chain has already cleared the top colour | It counts again on the board as it is when its turn comes and clears whichever colour is most common then. Only when no uncovered plain piece is left at all is it removed with nothing cleared, and the chain carries on |
| 115 | Specials matched between a Firecracker's blasts | They wait on the shared list and fire after both blasts, so a chain always finishes (no crash) |
| 116 | Same waiting rule for the combos | Yes: Firecracker + Firecracker (5×5) and Firecrackers made by Jade Orb + Firecracker defer in the same way. Every special still fires *Replaced 13 Dec 2026: row 159.* |
| 117 | Limit on fires per move | No limit: the chain runs until the waiting list is empty. The explosions are the fun of the game. Once the list is empty, the normal cascades run; a special matched in one of those fires straight after that match |
| 118 | Which dew counts as "before" for a special that fires in steps (*trial*) | The dew from just before the special or combo starts, once for the whole thing: a Firecracker's second blast, Firecracker + Firecracker and the specials made by Jade Orb + Rocket/Firecracker all spread one step from that same dew *Replaced 13 Dec 2026: row 162.* |
| 119 | Checking combo tutorials | The level checker makes sure a combo tutorial's two hint cells hold the two specials, pinned in `fixed_tiles` |
| 120 | Hero boosters and dew (*trial*) | A booster spreads dew like a special: one step, from cells that had dew before it was used *Replaced 13 Dec 2026: row 162.* |
| 121 | Tutorial hint cell under moss | Not allowed: the level checker refuses a tutorial whose hint cell is under moss, for every tutorial, because the shown swap couldn't be made |
| 122 | Crane + Firecracker: the Firecracker's cell | Not hit: the Crane picks the Firecracker up and that cell just refills. Only the Crane's own take-off cell takes a hit |
| 123 | Crane + Firecracker landing | The Crane does its normal landing first (collects a drop item or fragment, frees a tied piece of a cart, gives dew, hits or lights a lantern), then the double blast goes off there *Changed 13 Dec 2026: row 158.* |
| 124 | A combo swap that also lines up a colour match | The combo wins: no match is made, for every combo |
| 125 | Crane + Rocket, the carried special's cell and the landing | Same as Crane + Firecracker (rows 122, 123): the carried Rocket's cell is not hit and just refills, and the Crane does its normal landing first, then the Rocket fires. (Crane + Jade Orb carries nothing since the 4 Dec correction: see row 15) |
| 126 | The carried special later covers its old cell | That cell takes the normal one hit, like any other cell the special covers |
| 127 | Crane + Jade Orb: when the colour is counted | At the swap, as for Jade Orb + special, on the board the player sees; if no uncovered plain piece is left, nothing is converted and the combo ends (corrected 4 Dec 2026: was "right after the landing") |
| 128 | Crane + Jade Orb: the new Cranes' targets | Each new Crane picks its target when its turn comes (lowest, then left-most, one finishing before the next), so they spread over the goals |
| 129 | Crane + Jade Orb: hits from the new Cranes | Each new Crane is its own special: every landing does its full job, even on an obstacle the combo already hit |
| 130 | Crane + Jade Orb: a special set off by one of the new Cranes (*trial*) | It waits until the last new Crane has landed, then fires (shared waiting list, lowest then left-most) |
| 131 | Coloured or colourless specials (owner decision, 5 Dec 2026) | Like the Orb: Rockets, Firecrackers and Cranes have no colour, one asset each, and are never part of a colour match; they fire when swapped, tapped (costs a move) or hit by another special. A special next to its old colour no longer goes off by a match *26 Dec 2026: a special made this move is not set off by that move, row 177.* |
| 132 | Cells of the two specials a combo uses up (Jade Orb + Rocket/Firecracker, Crane + Jade Orb) | Not hit: they just refill |
| 133 | The booster choice screen (owner decision, 5 Dec 2026) | Every item can be tapped; one you can't afford doesn't switch on and shows "you have less than N coins"; nothing is switched on when the screen opens, retries included. Labels: "150 coins", or "Free" only for an owned item |
| 134 | Booster choice and story beats (owner decision, 5 Dec 2026) | The booster choice is the one pop-up before Play; story scenes play in the in-between slot, after "Level won!" and before "Next level" (row 148, changed 28 Dec 2026), never before Play. Level 1's comic plays at game start: row 145 |
| 135 | Pre-level boosters as three items (owner decision, 4 Dec 2026) | Rocket, Crane and Firecracker are chosen separately, any mix, 150 coins each, no free uses; owned items (always 0 in the MVP) are used before coins; a pick that would take the total above the coins held is refused; a cancelled attempt gives every chosen item back; the streak chest is a gift and is unchanged |
| 136 | Pre-level boosters: edge cases (owner decision, 5 Dec 2026) | A whole start request over the coins held is refused; the same item twice is refused; old free uses are dropped and owned counts start at 0; in the refusal message N is the total the pick would reach (300 for a 2nd paid item, 450 for a 3rd) |
| 137 | Crane bump (owner decision, 5 Dec 2026) | A swap that leaves a Crane touching another Crane bumps it, and the bump carries on down the line like Newton's cradle; each Crane then flies on its own as today. No swipe-strength dependence. Cranes only: Rockets, Firecrackers and Jade Orbs do not bump |
| 138 | Crane bump: what sets it off | Only the player's swap: a tap, a booster, a fall, a refill, a cascade or a Crane made by a match never bumps |
| 139 | Crane bump: how far it carries | The whole connected group of touching Cranes, sideways and round corners |
| 140 | Crane bump and a match made by the same swap | The match resolves first, then the bump |
| 141 | Crane bump: flight order | The shared waiting list order (row 04); in a row Crane 1, Crane 2, tile, Crane 3 the flights are Crane 3, Crane 1, Crane 2 |
| 142 | Crane bump in combos | Every accepted Crane swap bumps, combos included (Crane + Rocket, Crane + Firecracker, Crane + Jade Orb) |
| 143 | Is the Crane bump taught? | No tutorial and no idle hint: players find it through play. The level bot never plans a bump but does not avoid one |
| 144 | Crane under moss | Not bumped, and passes nothing on |
| 145 | Story beats on levels 1 and 15 (owner decision, 5 Dec 2026) | Changed 28 Dec 2026: level 1's opening comic plays at game start, before the board (row 150); level 15's scene plays in the in-between slot like every other scene (row 148). It used to play before Play as the one pop-up |
| 146 | Hero boosters: three free uses, tutorial level only (owner decision, 5 Dec 2026; changed from one to three for all four heroes on 21 Dec 2026) | Each hero booster has three free uses in the level that unlocks it (11, 23, 29, 36), spent only when a cell is tapped or the booster fired; the tutorial forces the first use (the first move on that level is the booster); retries keep the unused ones; a cancelled attempt gives it back; unused ones are gone when the level is won; then 100 / 200 / 150 / 100 coins a use; the save keeps only which are unlocked; a save with old counts drops them |
| 147 | How Tail Slam is used (owner decision, 5 Dec 2026) | As Hoof Tap (rows 102 to 105): arm, then tap a playable cell = the centre of the 3×3; near an edge or a hole only playable cells are hit; a hole tapped cancels; 200 coins, free once on level 23 |
| 148 | Finale posters (owner decision, 5 Dec 2026) | Levels 25 and 50: after the win finale and the "Level won!" pop-up, before "Next level", like every other story scene (owner decision, 28 Dec 2026; it used to play before the result screen); never on a failed attempt |
| 149 | Story-card text in the grey box (owner decision, 5 Dec 2026) | Placeholder = the GDD beat text (level 1: the 4 intro-comic lines), one file per beat in `data/story/`, Skip or tap-to-continue; art and final words replace it later |
| 150 | Level 1 intro comic (owner decision, 5 Dec 2026) | Plays before the board; the player makes no swap before it |
| 151 | A colour on a pinned special in a level file (owner decision, 5 Dec 2026) | Rejected, as on an orb tile: no line_h, line_v, firecracker, crane or orb tile takes a "color" |
| 152 | Start check after pre-level and streak-chest specials (owner decision, 5 Dec 2026) | The "at least 3 swaps that make a match" check is made before those specials are placed, with no re-check; each placed special is itself a move |
| 153 | How Peach Toss (called Bamboo Dash until 16 Dec 2026) is used (owner decision, 5 Dec 2026) | As Hoof Tap (rows 102 to 105): arm, then tap a playable cell; a small pop-up offers the 4 lines through that cell (its row, its column, either diagonal), and picking one fires it along the whole line (every playable cell of it, as a Rocket); cancelling, refusal for coins and when it can't be used are as for Hoof Tap; 150 coins, free once on level 29 |
| 158 | Single Firecracker (owner decision, 13 Dec 2026) | One 3×3 blast, once (was: the same 3×3 twice, with the board settling in between). Each cell it covers takes one hit on its top layer, as for any special. Rows 11 and 32 no longer apply; a Crane + Firecracker landing (row 123) sets off this one blast |
| 159 | Firecracker + Firecracker (owner decision, 13 Dec 2026) | One 5×5 blast, once (was: twice). Two Firecrackers that go off near each other without being swapped together (one sets the other off, row 04) stay two separate specials, each giving its own hits |
| 160 | Crane + Crane (owner decision, 13 Dec 2026; wording 17 Dec 2026) | A combo, and the most important one: 3 Paper Cranes fly instead of 2. All 3 launch from the dragged Crane's cell after the swap, and each take-off hits that cell. Each Crane is its own special (its own hits and its full landing, as row 129). They fly one after another. Each Crane picks its target at its own turn, by row 17 on the board as it then stands, leaving out any cell an earlier Crane of this combo targeted; when no such cell is left, it picks by row 17 over all cells, so the Cranes share. The cell where the other swapped Crane sat is simply emptied: no hit, no take-off, no dew, and it refills. A special set off by one of the flights waits until the 3rd Crane has landed, then fires from the shared waiting list (as row 130). The Crane bump (rows 137–144) is on hold (row 166) |
| 161 | Specials on a lantern shrine (owner decision, 13 Dec 2026) | Each special hit lowers its hp by 1 (at most once per special, as before) and also fills 1 needed colour (was: no colour). Which colour: the one it needs most, ties as for a Crane landing. A Crane + Firecracker or Crane + Rocket that lands on a lantern shrine fills 2 colours: 1 from the landing (row 55) and 1 from the blast or line (this row). The shrine loses 1 hp, once for the combo *Replaced 25 Dec 2026: row 176.* |
| 162 | Dew from a special (owner decision, 13 Dec 2026, *trial*; changed 17 Dec 2026 to option B) | A special, combo or hero booster gives dew only if the cell where it STARTS already had dew before it started; then every playable cell it covers gets dew. (Until 17 Dec 2026 it was enough that it cleared a piece on any dew cell it passed. Changed after a bot test, owner decision: dew should be a key layer, so players plan where their specials land.) The starting cell: a Rocket or Firecracker, the cell it sits on when it fires (also when another special sets it off); an Orb tap, the Orb's cell; each Rocket or Firecracker made by Jade Orb + Rocket or Firecracker, its own cell; each Crane of Crane + Crane or Crane + Jade Orb, its own take-off cell; Crane + Rocket and Crane + Firecracker, the Crane's take-off cell; a combo of two swapped specials, either of the two swapped cells (it is enough that one of them had dew); Hoof Tap and Peach Toss, the tapped cell; Tail Slam, its centre cell. A Rocket that starts on dew gives its whole row or column dew. Unchanged: a Crane landing on an uncovered dew target gives that cell dew; matches (row 31); water gourds (row 171); goo still blocks dew (row 56). Later chapters can push back with returning creep |
| 163 | Combos and the one-hit rule (owner decision, 13 Dec 2026) | A combo of two swapped specials still counts as one special: where its own areas overlap, a cell takes one hit, and a multi-cell obstacle takes one hit. The specials made by Jade Orb + Rocket and Jade Orb + Firecracker are each their own special, like the Cranes of Crane + Jade Orb (row 129): 12 converted Rockets crossing one bramble give it 12 hits. Orb combos are the big moment of the game |
| 164 | A special on an open paper-screen lantern (owner, 13 Dec 2026) | Confirmed: it lights it (already row 84) |
| 165 | Reviewed and kept (owner, 13 Dec 2026) | Specials hit the top layer only, in every cell they cover (row 09); a multi-cell obstacle takes one hit per special; pieces cleared by a special don't hit their neighbours (row 10) |
| 166 | Crane bump (owner, 13 Dec 2026) | On hold: rows 137–144 stay as they are; revisit with the animation work. Intent: a bump should keep its multiplying effect on the 3-Crane flight of Crane + Crane. How the two fit together is decided with the animation work |
| 167 | Rewards for combos (owner, 13 Dec 2026) | No coin bonus. Later, outside the MVP: a separate PvP side competition between players that rewards combos |
| 168 | A Crane carrying a Rocket or Firecracker picks its goal and landing cell by blast value (owner decisions, 14 Dec 2026 option B, and 24 Dec 2026 option B) | An unfreed fragment still comes first. Otherwise the goal is no longer chosen by fewest hits left (changed 24 Dec 2026, so one goal with few hits left, such as the Level 11 shrine, does not pull every Crane): the Crane looks at the cells of every unfinished goal and lands where the carried special hits the **most unfinished-goal targets**: a Rocket counts the targets on its row or column (the direction it was made with), a Firecracker the targets in its 3×3 around the landing cell. Ties: the goal with the most hits left, then closest to the Crane, then top-most, then left-most. A plain Crane, and a Crane + Crane or Crane + Jade Orb flight, are unchanged. Details (owner, 14 and 17 Dec 2026): a "target" is a cell of an unfinished goal that the carried special can finish or hit: obstacle layers, uncovered dew cells, cart pieces and lanterns. Fragments and drop items are collected only by the Crane's own landing, so a fragment goal still lands on the fragment. With several drop items still to collect, blast value chooses among them. Each obstacle counts once, whatever its layers or cells; every uncovered dew cell in the line or 3×3 counts; a cell that is both an uncovered dew cell and another goal's obstacle counts as two targets; a fragment cocoon is not a target for another goal's blast value. |
| 169 | Dew goal covers the whole board (owner decision, 15 Dec 2026) | A dew goal is met only when every playable cell has dew, so the whole board looks restored (was: a count of 51–75 of the cells; the dry cells that stayed after a win looked like missed cells). The level file's dew count equals the number of playable cells. Replaces rows 66 and 74. Levels with a dew goal (4, 5, 6, 12, 30, 38, 40, and later ones in the plan) get new layouts and move counts |
| 170 | Water gourd: a new obstacle (owner decision, 15 Dec 2026) | Dew no longer starts from seed cells. It starts when the player opens a **water gourd** (working name and ID OB17), a one-cell obstacle on the board. Dew levels have gourds and no seed cells. Matches never damage a gourd. Only a special opens it, with 1 hit: a Bamboo Rocket, a Firecracker or a Paper Crane (including a Crane's take-off and landing hits, and the specials a combo makes). Opening it is how Healing dew gets its water, so the dew of row 31 spreads from there. It is a new obstacle type, so the MVP has 11 obstacle types (art and asset count updated). It debuts at level 31, together with Healing dew (was level 4 until 25 Dec 2026, row 175) |
| 171 | Opening a water gourd (owner decision, 15 Dec 2026, option C) | When a gourd opens, dew spreads to every playable cell within 2 steps of it, counted up, down, left and right (a diamond of up to 13 cells, including the gourd's own cell, which becomes a normal playable cell with dew). Goo still blocks dew (row 56). Pieces fall and refill as usual |
| 172 | Levels with gourds (provisional, 15 Dec 2026) | Every level with a gourd must give the player a way to open one: the level starts with at least one Rocket, Firecracker or Crane pinned on the board, or can make one in its first moves. A level can have several gourds; the level designer decides how many. Dew that is already on the board still spreads by matches (row 31) and by specials (rows 46, 162) |
| 173 | Story: where the gourds come from (owner decisions, 15 and 16 Dec 2026; **changed 25 Dec 2026**) | At the story scene on level 30 the Proboscis Monkey, now the party's guide, gives the Binturong the first water gourds, filled at the Jade Temple's spring, and the Binturong realises Purifying Water can heal the creep goo and the forest. The gourds are first used on level 31. (Until 25 Dec 2026 the Binturong already carried gourds on level 4 and the Monkey handed over more supplies at 25 to 30.) Story text: drafts in `handoffs/level-order-v2-brief.md`, to be approved |
| 174 | Dew spring OB14 (post-MVP, level 66) | Unchanged for now. It also spreads dew, so it may overlap with the gourd; revisit when the post-MVP chapters are planned |
| 175 | Level order v2: problems first, then the cure (owner decision, 25 Dec 2026) | Obstacles debut in this order: bramble 1, creep moss 4, creep goo 7 (the Creep Wraith's trail), paper-screen lantern 10, harvest cart 13, mummified creature 17, fallen pillar 19, first soul fragment 26, water gourd and Healing dew 31, hatchling 34, frozen idol 41. The Monkey is met at 25 and gives the gourds at 30, so the cure comes after the problems. A level may only use obstacles that have debuted by its number. Specials and boosters stay on their levels (Rocket 2, Firecracker 3, Crane 5, Orb 6, Rocket + Rocket 8, Rocket + Firecracker 12; boosters 11, 16, 23, 29, 36), and none shares a level with an obstacle debut. Every debut has a guided tutorial (tutorial scripts, section 6). The old dew levels 4, 5, 6, 12 and 30 and the shrine and pillar levels placed before their new debuts need new goals; the level-by-level list is in `handoffs/level-order-v2-brief.md` |
| 176 | Harvest cart replaces the Lantern shrine (owner decisions, 25 Dec 2026, *trial*) | The Lantern shrine (OB05) is replaced by the **Harvest cart**. It is an obstacle, not a colour goal, so row 68 (every goal is an obstacle goal) stands: a level's goal is "free this cart", as it was "light this shrine". The cart fills 2×2 cells and holds 1 to 4 tied pieces, one per cell, any mix of colours (for example 4 peaches, 2 peaches and 2 fans, or 3 tails and 1 bell). The level file keeps the shrine's `needs` field (row 77) and the code OB05; the counts add up to the tied pieces. A match with any piece touching the cart (up, down, left or right) frees one tied piece of a colour for each piece of that colour in the match, so a match of 3 frees up to 3. Freed pieces fly out with a sparkle and are collected; the compartment stays empty. A special that covers the cart frees one tied piece, of the colour it needs most (ties as row 34), once per special. A Crane landing counts as one piece of a needed colour. The cart has no hp. When its last piece is freed it rolls off the board and its four cells fill by falling. One cart fully freed is one unit of the goal (row 62). A level may hold several carts, from later levels on. Every shrine row (34, 43, 50, 55, 59, 77, 81, 88, 123, 161, 168) applies to the cart with "cart" read for "shrine", except where this row differs; the crew says if two rows conflict, and the words are renamed in one pass later |
| 177 | A special made during a move is never set off by that move (owner decision, 26 Dec 2026, option B) | A Bamboo Rocket, Firecracker, Paper Crane or Jade Orb that a match makes during a move forms, settles and waits for the player's next move. "Made during a move" means made by the swap's own match, by any cascade match after it, or by the matches that follow a hero booster use. While that move plays, nothing sets it off, lifts it, clears it or counts it: not a Rocket line, a Firecracker blast, a combo area, an Orb colour clear, a Crane's take-off or landing, or a hero booster. The cells around it clear as normal, the blast visibly passes over it, and it keeps glowing. It still falls like any piece when the cell under it empties, so an Orb can drop into the cell a swapped Crane left empty, and the Crane's take-off then flies past it. It is never a Crane's target or pickup, never counts as a cleared piece for goals, coins or dew, and never bumps or is bumped. Only the piece is spared: goo, dew or moss in its cell still take the blast's hit, and a cell a Crane lands on still gets its dew. Specials already on the board before the move (left by an earlier move, a booster used before the level, a streak chest) still chain as row 04 says. A special made by a combo conversion (Jade Orb + Rocket or Firecracker, Crane + Jade Orb) is not made by a match and is not covered. From the next move it is an ordinary special, and a special made on the winning move is ordinary once the win finale starts. This replaces the clause "it may set off a special just made" in owner decision OQ-26; rows 44, 138 and 140 stand. The full wording and test cases are IR-217 to IR-221 in `spec/interaction_rules.md` |
| 178 | Fall, refill, obstacle pictures and hero booster presentation (owner decisions, 26 Dec 2026) | A cell stays empty for at most about 0.29 s counted from the start of its pop (was 0.25 s: every piece now moves about 15% slower, judged by speed, owner 28 Dec 2026), and 0.15 s is the aim for ordinary moves. The count of moves with a cell empty longer than that is information only; the longest single empty cell should stay under about 0.5 s, and a lantern float-away is no longer an exception: its cell keeps the lantern picture and row 189 (30 Dec 2026) sets the never-bare rule. A fall starts in the first frame of its cell's own pop. Dying pictures are drawn under every live piece. Obstacle hit effects start with the clear that caused them, add at most 0.3 s and never delay the fall or the next chain step. An obstacle's picture cross-fades to the next over 0.12 s with a small pop (100%, 108%, 100%), cells 30 ms apart, one group's stagger totals at most 0.2 s, and a pillar's blocks never all change on the same frame. A hero booster first pops its own icon for about 0.3 s (over the target cell, or the board centre for Feather Fan), then plays four frames on the board: Hoof Tap drops from above with its flat top hidden, Tail Slam sweeps the 3×3 block and the nine pieces pop from the centre outward 0.02 s apart, Peach Toss sends one peach down the line (9 cells in 0.35 s), and Feather Fan sweeps top to bottom in 0.3 s. The announcement plus the effect (about 0.7 s) sits outside the 0.4 s chain-step limit, and the whole move still stays within 3 s. A Jade Orb that fires shows a glow, then a wave from the Orb to each target, nearest first, and dissolves last. Presentation only: no rule changes. The full wording is IR-222 to IR-230 in `spec/interaction_rules.md` |
| 179 | Tutorial layout (owner decisions, 28 and 29 Dec 2026; layout reverted 29 Dec after the playtest) | One tutorial banner at a time, at the bottom of the screen. Every banner is the same size in every tutorial (about 90% of the screen width, a ribbon name tag, two readable lines) and is never shrunk. It may cover the hero, board cells or the booster row if it has to, but never the cells of the move being shown, and touches pass through it except on its own Skip button. The hero comes out at the start of the level on the side opposite the shown move (move on the left, hero on the right, and the other way round) and may cover board cells but never the move itself. Every hero in a tutorial is drawn at 80% of its former size. The red arrow is removed; the swap demo and the finger pointer stay. Checked at 412 × 915 and 538 × 802 |
| 180 | Restart and Back (owner decision, 29 Dec 2026) | From level 16, Restart always shows the booster choice, with a Back button. If no move had been made, no life is used and Back returns home with nothing lost (row 97). If at least one move had been made, the Restart is a quit: the life is spent there (Economy section) and Back goes home without taking a second one. Start begins a new attempt under the normal life rules |
| 181 | Story timing, all scenes (owner decision, 29 Dec 2026, asked three times) | A level always finishes clean. After a win: the finale plays out fully, then the "Level won!" pop-up is visible, then the player taps Next level, then every due scene plays in order, then the booster choice (level 16 on), then the next level. A scene never plays during or straight after the finale and never covers the pop-up. Level 50 has no Next level, so its pop-up carries a button that starts the scene and the celebration |
| 182 | Story pictures (owner decisions, 29 Dec 2026) | In every story panel the left character looks right and the right one looks left, whatever they are talking about; a front-on picture does not count as facing, so a directional pose of the same feeling is used or a new pose is made. A creature is the same size in every frame of every scene (one fixed scale for all heroes). The Proboscis Monkey is the tallest, up to 1.5 times a hero (set at 1.4). Beat 40 panel 1 ("Something huge is coming") uses the Peafowl concerned pose, not worried |
| 183 | Lantern size on the board (owner decision, 29 Dec 2026) | The three lantern pictures are drawn at 90% of their former size so neighbouring lanterns do not overlap. Rules and hits unchanged |
| 184 | Specials touching each other and the Orb pair (owner decisions, 29 Dec 2026) | A special hit by another special's path bounces a little away from the source like a real object (about 15% to 25% of a cell, out 0.15 s, back 0.2 s, one small overshoot); it does not flash, including a Firecracker just before it blasts. Orb + Orb: the two orbs circle each other for three whirling rounds, then blast the whole board; this is a named hold, outside the empty-cell limit, and can be skipped. The cart rolls off with visibly turning wheels or has no wheel; it must not slide like a carpet |
| 185 | Facing by the tail, and one size for every hero (owner decisions, 30 Dec 2026; refines row 182) | The tail is the guide: if a character's tail is on the outside, it faces inward. In every two-character panel the left character looks right (tail on the left) and the right character looks left (tail on the right); a picture with its tail on the viewer's left is used as it is in a left-hand slot and mirrored in a right-hand slot. The Peafowl cheer picture (big fan tail) natively looks left, so it is mirrored when it stands on the left. Tutorials, story scenes, pop-ups and the landing page all draw every hero at one fixed scale taken from the picture's full canvas (never fitted to the visible part), with the Monkey fixed at 1.4 times a hero; the sizes are in row 190. Four pictures to mirror: Binturong in beat 15, Peafowl in "Then let's scrub it clean!", Red Panda in "Look up in the treetops!", the Monkey in the level 38 tutorial |
| 186 | Tutorial banner text (owner decision, 30 Dec 2026) | Every banner keeps one standard width. Its height follows the number of lines (one, two or three), with even padding above and below and the text centred under the ribbon. Text is never clipped or allowed to spill out of the box. Checked at 412 x 915 and 538 x 802 |
| 187 | Orb + Orb blast (owner decision, 30 Dec 2026; refines row 184) | After the whirl, both orbs fly outward in the blast. The second orb does not stay on the board. The whole board then disappears in a dramatic, fully outward blast from both orbs. The whirl stays a named hold, outside the empty-cell limit, and can be skipped |
| 188 | Binturong poses (owner decision, 30 Dec 2026) | Cheer, worried, surprised, concern, solemn, gourd, ready and booster were redrawn from the revised idle picture (smaller head, normal cartoon proportions). All face right with the tail on the viewer's left (the booster was mirrored). The idle and try_again pictures are unchanged, and the other three heroes keep their current pictures. On 31 Dec 2026 the solemn and concern pictures went back to the first ones (row 192). A more cheerful Kancil picture is kept for posters and marketing only, not as a game pose |
| 189 | No cell is drawn bare and no ghost lingers while a level is played (owner decisions, 30 Dec 2026, changed 1 Jan 2027 to option A; refines row 178; spec IR-363 to IR-367 and IR-380 to IR-390) | **The rule.** A cell keeps its real piece, at full brightness, until that piece's own clear effect hits it. Then the piece disappears and the refill starts at once. There is no dimmed copy and no ghost of a cleared piece (changed 1 Jan 2027: the 30 Dec version kept a dimmed copy, and the owner judged it a bad look). A cleared piece's picture is gone within 2 frames of its clear effect starting. A lit lantern keeps its lantern picture while it floats, and an obstacle keeps its last picture until the Crane lands. Where a piece can start arriving early, it does. A fall still starts in the first frame of its own cell's pop, never earlier. **Bare cells.** A cell with nothing drawn that the rules do not cause fails at 0.5 s; the aim is 0.15 s for ordinary moves (row 178). **Waits that the rules cause** (a cell under an obstacle that a Crane has to clear first, cells between set-offs, a lantern light-up) show the plain floor tile, are listed and counted as information, and have no time limit of their own. A lantern's 0.37 s is a ceiling on the wait, not a fixed wait. A frame that physically cannot be filled (for example the frame a Crane's lifted copy leaves its cell) is exempted by name in the spec, not by loosening the rule. **No freeze (new, 1 Jan 2027).** From the swap until the board is ready for the next swap, there is never a stretch longer than 0.25 s where nothing on the board moves while the Skip button is showing or input is closed. Waits the rules cause do not excuse a freeze: the wait between a Rocket beam and a Crane move must be shortened. The target is 0 freezes; the tool names the holding step from the plan and ten rows are checked by hand before the result is trusted. **One exception.** Jade Orb + Orb: the whole board is bare by design for a moment. From the first refill frame each blast cell may be bare for at most 0.5 s, the 2-frame rule does not apply, and no ghost of a blasted piece is left behind. **Step order is closed.** Any change to step order or timing must not change the final board, the events or the order of the seeded refill draws. Steps that touch different cells are not merged for now; this can be revisited case by case with the owner's approval and an identical result on the whole fuzz set. **A cell below a blocker that nothing can fill** (rule 19's diagonal slide cannot reach it) stays floor, as the game does today, drawn as the plain floor tile, with no sideways fill (it would change seeded boards and level balance) |
| 190 | Hero sizes (owner decision, 31 Dec 2026; replaces the size sentence in row 185) | One scale for story scenes, tutorials and pop-ups: 1.05 screen pixels per picture pixel of the 512 px canvas in the 1080 x 1920 design view, never fitted to the visible part. The tutorial factor is 1.0 (it was 0.80) and the Monkey stays 1.4 times a hero. Why: yesterday's size came from the old rule (tallest visible character 30% of the view height, at most 36% of the width), about 0.9 to 1.4 on the canvas scale; the 30 Dec figure of 0.7225 with tutorials at 80% had shrunk heroes by 40 to 55%, not the 15% the owner asked for. After the 31 Dec test the owner confirmed sizes, tutorials and facing are fixed. Landing page (owner, 31 Dec 2026 and 1 Jan 2027): all four heroes on the same ground line, in the order Red Panda, Kancil, Binturong, Peafowl, standing on the grass path with their feet at about 57% of the screen height, never up in the trees. Kancil stands in front of Binturong and close to him. Since 2 Jan 2027 Kancil and Binturong are one Binturong foot closer than in the 1 Jan build (each moves half a foot toward the other; the foot is the width of Binturong's front foot, read 3 px above the lowest opaque row of his picture and measured from the picture), and Kancil may cover Binturong's fan but never his face. This replaces the 2 to 12 px cheek gap agreed on 1 Jan 2027 and the sentence that Binturong's fan never covers Kancil. Red Panda may cover Kancil's tail, Peafowl may cover Binturong's tail, and neither moved. Built by the crew (spec IR-392) and confirmed by the owner in a real window on 2 Jan 2027. Size about 1.3 times the earlier landing size (landing factor 0.78), built 1 Jan 2027. 1.5 times does not fit one row at 412 x 915, so it is not adopted; a two-level arrangement is only acceptable if the heroes still stand on the path |
| 191 | Tutorial banner and hero placement (owner decision, 31 Dec 2026; refines rows 179 and 186) | (i) Demo item in the lower part of the board: the banner sits on top and covers no further than row 3. (ii) Demo item in the upper part: the banner sits at the bottom, no higher than row 7, and may cover the booster row. (iii) Demo item on the left: the hero stands on the right. (iv) Demo item on the right: the hero stands on the left. (v) The hero always faces inward toward the demo item, tail on the outside (row 185). The banner or hero never covers the demo item, the pointing hand or a booster the player has to tap (levels 11, 23, 29 and 36 keep the banner on top). The crew decides and reports what counts as upper, lower, left and right for the middle row and middle column (row 5, column 5) |
| 192 | Binturong solemn and concern (owner decision, 31 Dec 2026; refines row 188) | The solemn and concern pictures go back to the first ones (front-facing, tail on the viewer's right); the 30 Dec redraws are kept in a backup folder. When Binturong stands on the left, these two are mirrored so the tail is on the outside (beat 15, "Why would it do that?", and "If the guardians are stone"). The other six redrawn poses are unchanged (tail on the left, facing right) |
| 193 | Soul fragment texts on levels 26 and 38 (owner decision, 31 Dec 2026) | On level 26 the fragment sits inside a pangolin cocoon and is freed by matching next to it; on level 38 it rides a falling piece that must reach the bottom row. The two Monkey texts were the wrong way round and are swapped, the levels stay where they are. Level 26: "This glowing fragment is a piece of the Rat's soul. It is trapped inside a pangolin cocoon. Match next to the cocoon to break it free." Level 38: "Here is a loose soul fragment. Bring it down to the bottom row to save it." Take-stock item: after the MVP and before the public beta, review the order in which the two fragment types are taught (a loose piece first would be the more natural start; it needs a new easy level, not a swap, because level 38 uses goo, dew and gourds) |
| 194 | Continuous, readable flow (owner principle, 1 Jan 2027; spec IR-380 to IR-390) | From the swap until the board is ready again, the player can follow what happens in order: what is eliminated, what flows back down, and where a Crane goes. The board never freezes mid-move (row 189). Falls that follow each other join into one continuous fall, with no restart from rest and no upward nudge at the join (measured on 1 Jan 2027: chained falls came in bursts of about 9 frames, each starting from rest). A Crane's flight is one smooth movement (take-off, flight, landing) with no stop-start speed changes. Orb + a special fires within about 0.4 s of the conversion (measured 1 to 1.3 s). The win finale is capped at about 2.5 s (measured 3.6 to 4.2 s). Pace factor 1.0 (owner, 1 Jan 2027: the owner can feel that 0.88 is slightly faster but prefers 1.0 if it helps readability). Checks, each pass or fail: no stretch longer than 0.25 s with nothing moving while Skip shows or input is closed; a cleared piece's picture gone within 2 frames of its clear effect; a measured per-frame speed curve of one column shows no drop to zero between chained falls. Measured again in the owner's playtest of 2 Jan 2027: see row 195 |
| 195 | Stops measured in the 2 Jan 2027 playtest and what the fixes must look like (owner playtest of the combined build, checked against an external engineer's review; applies rows 189 and 194) | Two recordings (10 and 22 minutes) show 20 and 24 stops of 0.5 s or more while the Skip button was showing; about 6 and 8 of them last 0.8 s or longer. (1) **Hold after a conversion.** Orb + special converts the pieces, then nothing moves for 1.1 to 1.2 s before the blast (Levels 24 and 20); after the last finale rocket on Level 13 the board stood still for about 1.5 s before the win popup. None of these holds may pass 0.25 s: the conversion and the fire are one continuous movement. (2) **Combo swap.** After swapping two specials (Rocket + Firecracker, Rocket + Rocket) the two pieces sat side by side for about 0.6 s before the blast. They must slide together onto the target cell over about 0.16 s (scaling up to about 1.28 times and tilting about 12 degrees), and the blast starts straight after. (3) **No response to taps.** On Level 39 a drag on a bottom-row piece was ignored for 5 s, with Skip not showing and Moves unchanged. Every refused tap must show a visible no (a small shake and bounce back), and each refused tap is logged with its reason (the busy flag, a rule, or a blocked move) so the cause can be told apart. (4) **Overlaps at the ending.** In the win finale each rocket was drawn as several stacked copies of different sizes, faded ghosts of cleared pieces sat over the new pieces falling in, and cloud puffs stayed under them after the rockets had gone. One picture per object; a cleared piece and its puff are gone within 2 frames (row 189). (5) **Finale length.** Skip stayed on for 3.4 s on average before the win popup (up to 5.1 s) in the first recording and about 2.5 s in the second; the cap in row 194 stays about 2.5 s. (6) **Still to check, not confirmed.** A Crane that is hit may snap upright for 1 to 2 frames between its reaction and take-off (the flying Crane should start from the tile's current position, tilt and squash); the engineer's report of tutorial portraits covering text on Levels 16 and 38 was not seen in the recordings. Checks: as row 194, plus a per-move list of every stop over 0.25 s with the step that holds it |

## Board layers & obstacles

Obstacles use the research pack's neutral behaviour IDs (OB02–OB17), each given an original Zodiac Forest look and one of five element families. 10 debut in the MVP (levels 1–50) and 6 more by level 96, following `levels_1_100_plan.csv`.

**Cell layer model (top to bottom)**

| Layer | Holds | Cleared by |
| --- | --- | --- |
| 3 · Overlay | Cover clusters | Adjacent matches |
| 2 · Content | A piece, a blocker, a container or a drop item | Matching / adjacent matches / specials (harvest cart: adjacent matches free its tied pieces, and it has no hp; paper-screen lantern: adjacent matches and specials take off its screen, then an adjacent match of its colour lights it) |
| 1 · Underlay | Creep goo, healing dew | Matching on top of it |
| 0 · Floor | Open cell, no cell, spawner, exit | Fixed by level design |

**Element families (look and sound):** Earth = stone, wood, roots (deep knocks) · Water = ice, dew, goo (pitch glides) · Fire = lanterns, embers (crackle shards) · Air = feathers, chimes (whooshes, glassy ticks) · Curse = the Nian's own hazards only (low drones, one heavy heartbeat), so Fire stays on the player's side. These can later tie to the guardians' elements.

**Obstacle set**

| Debut | ID · behaviour | Mythic obstacle | Element | Rule |
| --- | --- | --- | --- | --- |
| 1 | OB02 · breakable, layered | Withered bramble | Earth | Match next to it; up to 3 layers |
| 4 | OB03 · cover cluster | Creep moss | Earth | Match next to it to clear; fills whole areas *Debut moved from 7 on 25 Dec 2026 (row 175).* |
| 7 | OB10 · underlay clear | Creep goo | Water | Make a match on top to clear it *Debut moved from 28 on 25 Dec 2026. It is the Creep Wraith's trail (story scene at 7). Row 175.* |
| 10 | OB08 · shutter + colour | Paper-screen lantern | Fire | Open the screen, then match its colour to light it. A one-cell content obstacle (no piece) with a colour and a screen of `hp` hits. Each adjacent match, of any colour, or each special takes one hit off the screen; once it is open, an adjacent match of its colour lights it (trial). A match of its colour that takes the screen's last hit also lights it. A special, combo, booster or Orb + Orb covering an open lantern lights it. A Paper Crane landing is one screen hit on a closed lantern and lights an open one. A lit lantern is removed and its cell fills by normal falling. `hp` 1–3 *Debut moved from 22 on 25 Dec 2026 (row 175).* |
| 13 | OB05 · colour lock, 2×2 | **Harvest cart** (replaces the Lantern shrine, 25 Dec 2026) | Earth | A 2×2 obstacle holding 1 to 4 tied pieces, one per cell, any mix of colours. Free them to roll it away. Full rules in row 176 *(trial)* |
| 17 | OB07 · container release | **Mummified creature** | Earth | Match next to it to unwrap and free the creature (the core rescue goal) |
| 19 | OB06 · tall column | Fallen pillar | Earth | Ground down by adjacent matches *Debut moved from 13 on 25 Dec 2026 (row 175).* |
| 31 | OB04 · spread goal | Healing dew | Water | Matches made on dew spread it; cover the target cells (heals the forest). Every playable cell is a target; progress counts the playable cells that have dew, seed cells included from the start (trial). Progress stops at the count; extra dew is not counted. The count must be more than the number of seed cells *Changed 15 Dec 2026: the goal is every playable cell (row 169), and dew starts only when a water gourd opens (rows 170, 171).* *Debut moved from 4 on 25 Dec 2026, with the gourd (row 175).* |
| 31 | OB17 · special-opened source | Water gourd | Water | One cell holding Purifying Water (the name is final since 21 Dec 2026). Only a special can open it (matches never hurt it); it takes 1 hit. When it opens, dew spreads to every playable cell within 2 steps of it. It is how dew starts in every dew level (rows 170–172). Added 15 Dec 2026 *Debut moved from 4 on 25 Dec 2026: the Monkey gives the first gourds at 30 (row 173).* |
| 34 | OB11 · drop item | **Lost hatchlings** (soul fragments use it from level 38) | Air | Bring it to the bottom row to collect it. The first `max_on_board` items start in the top playable cells of different columns (seeded), only in columns whose top playable cell holds an uncovered plain piece, numbered left to right; every item collected in a move is replaced in the next refill, each in a different column (seeded) among the columns that get a new piece in that refill, until `total` have appeared (trial) |
| 41 | OB12 · two-hit | Frozen idol | Water | Needs 2 adjacent matches |
| 56 (post-MVP) | OB15 · specials only | Terracotta minion | Earth | Only specials can damage it |
| 61 (post-MVP) | OB09 · hazard, beam | Nian's Eye | Curse | Hit 3 times with specials; its visible beam destroys specials that cross it |
| 66 | OB14 · spreader source | Dew spring | Water | 3 adjacent matches make it spread dew |
| 76 | OB16 · multi-release | Bamboo nest | Air | Adjacent matches release many collectibles |
| 86 | OB13 · hazard, trap | Nian's Jar | Curse | Catches specials; needs 4 special hits |
| 96 | OB17 · generator (optional) | Wind chime | Air | 3 adjacent matches make it produce collectibles |

**Rules from the research brief**

- Intro level: the new obstacle is the only goal, placed where the first 2–3 obvious matches touch it; under 30% of cells blocked.
- The 3–5 levels after an intro each include it, paired with one or two familiar obstacles.
- From level 41, new obstacles debut on the relief level right after a hard level. Earlier debuts follow the table instead, because level 26 carries a scripted fragment and level 16 is a booster unlock.
- At most one hazard type (OB09 or OB13) per level; never put a goal behind a hazard's beam or range; the beam is always visible.
- Hazards arrive later than in MV (61 and 86, both after the MVP) because they are MV's most-complained-about obstacles.

## Feel, juice & sound

Every move should sound and feel physical: a quiet input, a loud impact, then a brighter tail, with cascades landing on a steady \~160 ms pulse. The sound numbers below are measured from MV footage (`mv_sound_analysis.md`); the visual timings are starting targets until the video frames are measured.

**Every move is three sounds**

| Layer | When | Level | Character |
| --- | --- | --- | --- |
| Swap tick | 100–300 ms before the move registers | 10–12 dB below the hit | Soft, low (\~400 Hz), \~115 ms decay |
| Match hit | 0–150 ms after | Loudest | Short, punchy (\~570 Hz), \~90 ms decay |
| Collect ring | 250–300 ms after | Nearly as loud as the hit | Brighter (\~970 Hz), \~200 ms tail as pieces fly to the goal counter |

Each layer is pitched above the last, so every move resolves upwards; the quiet swap means it can play hundreds of times without fatigue.

**Rhythm and materials**

- Cascade hits every 120–180 ms; if several land within \~40 ms, delay or drop some.
- Breaks are 3–7 tiny randomised "shard" hits 60–120 ms apart, never one sample.
- Randomise every sound: ±1–2 semitones, ±2 dB, 4–6 variants.
- Material by element: Earth = deep dry knocks with some resonance; Water = viscous pitch glides (rising when dew spreads, falling when goo clears); Fire = crackle-and-snap shards with an airy tail; Air = swept whooshes and glassy ticks.
- Big combos build in stages: a shimmer bed → rhythmic zaps → one big release → a separate final pop. The Paper Crane gets a rising charge and one crystalline ping.

**Visual timing (starting targets)**

| Moment | Target |
| --- | --- |
| Swap | 0.12 s with a small overshoot (back-out curve); invalid swap bounces back in 0.2 s |
| Match clear | Pop to 120%, gone in 0.12 s, particle burst in the piece's colour |
| Fall | Accelerating, columns staggered 0.02 s; only a piece that comes to rest at its final cell lands with a 12% squash and one 4% overshoot with a 0.12 s settle; a piece passing through gets none |
| Special created | 0.25 s merge and glow |
| Firecracker | 0.2 s blast, short phone haptic |
| Combo callouts | Only a quip from the hero whose colour made the combo (see The four heroes). There are no "Great!", "Amazing!" or "Legendary!" words (owner, 24 Dec 2026) |
| Win finale | Starts once the winning move has fully settled. Leftover moves become Rockets that all appear in place at once while the moves counter counts down to 0, then all take off together (owner, 24 Dec 2026). A **Skip** button shows while it plays: it jumps straight to the result with the same coins (added 4 Dec 2026; build it with the full animations). The whole finale, from the settled board to the "Level won!" pop-up, takes about 2.5 s at most, however many moves are left: the Rockets take off and fire together, and the moves counter ticks down over at most 1.0 s and is at 0 by take-off (owner, 1 Jan 2027, row 194) |
| Idle hint | After 5 s, a valid swap wiggles (owner confirmed 5 s on 21 Dec 2026). The two pieces wiggle; there is no hand and no arrow (owner, 28 Dec 2026). The finger pointer belongs to tutorial swap demos only (row 503) |
| Finale Rockets arrive | Each finale Rocket appears in its cell in place (the piece it replaces is gone in the same frame), with no flying in and no bounce, all in the same frame or at most 0.05 s apart; they then take off together. It is never drawn over a special (owner, 23 and 24 Dec 2026) |
| Chain reactions | When a moving special passes through or hits another special, that special reacts at the moment of contact (timed by distance and speed); it does not wait for the first blast to finish (owner, 23 Dec 2026) |
| Combo start | No flash before a combo; the spin of Rocket + Firecracker starts directly (owner, 23 Dec 2026) |
| Chain speed | Each chain step at most 0.4 s and a whole move at most 3 s with Skip; if a move's animation runs past 3 s, every piece snaps to its final state and play continues (owner, 23 Dec 2026) |
| Screen shake | Only in the win finale and Orb + Orb, one at a time (owner, 22 Dec 2026) |
| Crane landing | The 4 neighbours push 3 px and settle with one overshoot in 0.18 s, plus a dust puff, no shake (22 Dec 2026) |
| Still board | A still board never moves; idle specials pulse at most 3% in scale (22 Dec 2026) |
| Smooth playback | No dead time over 0.05 s apart from named holds; no frame over 25 ms at 60 fps; effects are pooled (22 Dec 2026) |
| Fall, refill, obstacles, boosters | Cells empty at most about 0.29 s from the start of their pop (information only, row 178), obstacle pictures cross-fade over 0.12 s, hero boosters play an icon pop and four frames (owner, 26 Dec 2026, row 178) |
| Crane carrying a special | A Crane carrying a Rocket or Firecracker is drawn as one picture holding the item small under its body (about 45% size), and the item leaves its cell at take-off (22 Dec 2026) |
| Swap demo | In the level 1 hint and every swap demo, only the two real pieces move; nothing is left under them and nothing is committed; they snap back at the end (owner, 23 Dec 2026) |
| Paper-screen lantern display | The lantern is drawn in the colour it needs: a red, blue, green or yellow lantern, picked by the lantern's `"color"`. No colour circle is drawn on it. Three pictures per colour, by how many hits it still needs: patchy with some panels dark (3 hits left), full colour but unlit (2 left), and lit with a bright warm centre (1 left; the glow is painted into the picture). The last hit makes it rise at most a quarter of a cell and fade over 0.25 s after a 0.12 s cross-fade into the lit picture (about 0.37 s in all); only a piece that must enter its cell waits for the fade. No candle, no tassel, no black outline. Display only, no rule change (owner, 28 and 29 Dec 2026). Replaces the four pictures of 25 and 27 Dec 2026 |
| New special appears | A new special (made by a match, a swap, an Orb or a combination) grows from 0.4x to 1.0x over 0.35 s with one ease-out tween, peaking at most 1.04x. The matched pieces glide into its cell over 0.15 s and a short spark plays (0.35 s at most). No pulse, landing squash or bounce for the first 0.5 s (owner, 24 Dec 2026) |
| Fall and refill | One continuous move: the pieces above a cleared cell start falling in the same frame and new pieces enter from the top without waiting for the clear animation. No fixed wait between a clear and the refill, and a piece never pauses halfway down. Target: a cleared cell stays empty at most about 0.29 s (was 0.25 s, see row 178; owner, 24 Dec 2026; the build is at 0.18 to 0.40 s for now) |
| Chain steps | The next step of a chain starts the moment the previous one lands, with no fixed wait between steps (owner, 24 Dec 2026) |
| Peach Toss line preview | When the pop-up opens, each of the 4 lines (row, column, two diagonals) is drawn on the board as a highlighted arrow; the pop-up must not cover an arrow (owner, 24 Dec 2026) |

**Godot setup:** a pool of 8–12 `AudioStreamPlayer` voices; one `AudioStreamRandomizer` per sound family; separate SFX and Music buses, with music ducked 3–6 dB during big combos; shard sequences scheduled by a small timer queue. Record real objects for sources (ceramic cups, a wooden box, stirring honey, a cork pop): free, and they sound more ASMR than synthesised tones.

**Rule:** game logic resolves instantly; a separate animation and sound queue plays the results.

## Level progression

Levels follow `levels_1_100_plan.csv`: 25-level chapters with finales at 25, 50, 75 and 100, a hard level every 5th level from 15, and a relief level after each hard one (from level 41, new obstacles debut there). The MVP covers chapters 1–2 (levels 1–50).

&#91;embedded content: Level progression · story trails and guardian restorations, levels 1–200\]

**Level tiers (from the plan and brief)**

| Tier | When | Moves | Goals | First-try win target |
| --- | --- | --- | --- | --- |
| Intro | New obstacle debuts | 30 early, 25–26 later | 1 (the new obstacle) | 95% |
| Easy (relief) | After intros and hard levels | 28 early, 23–24 later | 1–2 | 85–90% |
| Medium | Between | 26 early, 21–22 later | 2–3 | 60–70% |
| Hard | Every 5th from 15 | 30 early, 24–25 later | 3–4 | 35–45% |
| Finale | 25, 50, 75, 100 | 32 / 27 / 26 / 26 | 4 | 25–35% |

**Fair difficulty:** hard and finale boards are wide and open (no dead corners or 1-cell pockets holding goals), so failing feels like bad luck, not confusion. Difficulty rises through goal counts, never by starving moves below 16. No two consecutive levels share a board shape. The story finales at 25 and 50 are tuned to the top of the finale band (35%) and never carry more goal load than the heaviest hard level in their chapter. Every win target is a human first-try rate without boosters, pre-level boosters, streak-chest specials or continues.

**Chapters:** 1 (1–25) Journey to the Jade Temple · 2 (26–50) Rat's trail · 3 (51–75) Ox's trail begins · 4 (76–100) deeper forest. Each finale ends with a chapter story card; each hard level carries a mini story beat. A new backdrop every 10 levels (5 in the MVP), so the forest visibly heals within each chapter.

**Your 20/50-level upgrade milestones** can sit on top of this; see Open questions on whether to align them to the 25-level chapters. MVP: winning 20 and 50 shows the milestone but gives nothing saved yet; rewards come with the upgrade flow.

## Soul fragments

Fragments start at level 26, right after the temple reveal. The Rat's 8 fragments are scripted so it is restored at exactly level 50. The MVP ends there. In the first update every fragment from 51–60 is an Ox fragment; after that, every hard level and about 1 in 5 other levels carry a fragment, weighted toward one "trail" guardian at a time, so about 3 guardians are restored by level 200 and the other 8 come later.

**Rules**

- A fragment level shows a glowing fragment icon on the map and level card, so players know before they play.
- Levels 26–33: the fragment is sealed in a creep cocoon (OB07 behaviour) and freed by adjacent matches. From level 38 it can also be an OB11 drop item (drop items debut at 34 with lost hatchlings, so players practise before a fragment rides one) that must reach the bottom row. Fail the level and the fragment stays for the retry. The fragment is one of the level's goals, so winning always collects it, and no special can destroy it (see Interaction rules). Won levels cannot be replayed in the MVP. Levels are played in order, with no skipping. In the MVP the save counts a fragment by the level number (26, 30, 33, 35, 38, 40, 45, 50); revisit when another guardian gets fragments.
- The Rat needs 8 fragments; every other guardian needs 12.
- **Trail guardian:** after 50, the story points to one guardian at a time; in levels 51–60 every drop is for the trail guardian, the Ox. From level 61, each drop has a 70% chance of being for the trail guardian and 30% for a random guardian who is not yet restored. The roll happens when the level is won, so quitting and re-entering cannot change it.
- **Pity rule:** from level 61, if 4 random rolls in a row miss the trail guardian, the next drop is guaranteed for it; scripted drops don't count.
- **No waste:** restored guardians are never in the random pool, so no fragment is wasted. Soul Dust is cut from the MVP and returns only if a Part 2 game gives it a use.
- From level 26, hard and finale levels always carry a fragment. Intro levels never do (they teach one thing only), and the validation checklist rejects a fragment placed on one. The trail moves on only when the trail guardian is restored.

**Schedule (target; tune with the level bot)**

| Levels | Fragment levels | Who they're for | Outcome |
| --- | --- | --- | --- |
| 1–25 | None | — | Journey to the temple |
| 26–50 | 26, 30, 33, 35, 38, 40, 45, 50 (scripted) | Rat 8/8 | **Rat restored at 50** |
| 51–110 | \~20 (12 hard + \~8 others) | Trail: Ox (every drop in 51–60) | **Ox restored around 110** |
| 111–165 | \~18 | Trail: Rabbit | **Rabbit restored around 165** |
| 166–200 | \~12 | Trail: Dog (may already hold \~1 from random drops) | **Dog restored around 200** |
| 201+ | Continues, plus events and Part 2 games | Other 8 guardians (each holding about 1–2 of 12 from the random 30%) | One guardian every \~50–60 levels |

**Arithmetic check (redo in a spreadsheet before level 61):** the rules give about 0.36 drops per level and about 0.25 trail fragments per level, so the Ox lands nearer level 100 than 110. The \~17 random drops spread over about 10 unrestored guardians, roughly 1–2 each. Treat the dates after level 60 in this table as estimates, not commitments.

## Meta & economy

The MVP economy is small and fair: coins, generous lives, four hero boosters that unlock one at a time, and coins with real things to spend on: continues, life refills and boosters. It deliberately avoids MV's top complaints. You design the wider meta (forest restoration); this section fixes only the numbers the levels depend on.

**Currencies and limits (starting values, tune in playtests)**

| Item | Rule |
| --- | --- |
| Coins | Start 500. Win = 20 + 5 per finale rocket (about 40 a win). Spent on the continue, life refills, hero boosters and pre-level boosters; balance coin income against prices for each 5-level block in the economy sheet. No purchase (continue, life refill, booster) can be made with fewer coins than its price; coins never go below 0 |
| Lives | 5 max; lose one when an attempt ends in a fail (a declined offer, moves out a 6th time, or a quit), at most one per attempt; an attempt won after continues costs no life; chapter finales cost no life on a fail; refill 1 per 20 min, or buy all 5 back for 150 coins; 10 min of unlimited lives after winning a chapter finale, counted in real time from the win; during them a fail costs no life. A new player starts with 5 lives. The refill runs on real time, also while the game is closed: the 20 minutes start when lives drop below 5, each life back starts the next 20, another loss doesn't restart them, and they stop at 5 lives or when all 5 are bought. If the device clock is set back, no life comes back until it passes the saved time again, and no life is taken away. The refill countdown doesn't run during unlimited lives: a countdown running when they begin is dropped, and when they end, if lives are below 5, a fresh 20 minutes start (also while the game is closed). Buying all 5 at 5 lives is refused (no coins charged) with the message "You already have 5 lives". No level can be started or retried at 0 lives unless unlimited lives are running, except the chapter finales (25, 50), which can be played at 0 lives. At 0 lives the retry screen offers only waiting or buying all 5 |
| Continue | Optional "+5 moves" when moves run out: 300 coins for the 1st offer, 500 for the 2nd to 5th; at most 5 per attempt |
| Win streak | 6 wins in a row: a chest drops a free Rocket and Crane onto the next board, placed as for pre-level boosters. The streak goes back to 0 when the chest drops (the next chest needs 6 more wins). The chest board's attempt uses the chest up, won or failed. A 6th win on level 50 gives no chest. A fail (declined offer, moves out a 6th time, or a quit) sets the streak to 0; a win after continues counts. A pre-level booster can be used on the chest board; the chest's Rocket and Crane are placed after the booster's specials. The chest is a gift, not a booster choice: it costs nothing and uses no owned pre-level items |
| Soul fragments | Not spendable; restore guardians |
| Soul Dust | Cut from the MVP (see Soul fragments) |

**Booster unlocks (MV's proven levels, our themes)**

A booster unlocks when its level is first started, so it can be used on that level. Each hero booster has three free uses, in its tutorial level only (the level that unlocks it), and the tutorial forces the first one; a use is spent only when a cell is actually tapped or the booster fired, retries of that level still have the unused ones, and unused ones are gone when the level is won. Every other use costs its price at the moment of use; uses are never bought ahead. Pre-level boosters: Rocket, Crane and Firecracker are three separate items; before an attempt the player turns each on or off, in any mix. Each chosen item is spent per attempt (a retry needs them again) and costs 150 coins, or one owned item of that kind if the player has one (owned items are used before coins). A pick that would take the attempt's total above the coins the player has is refused; the other picks stay. None is free.

| Unlock | Booster | Type | Effect | Free use, then |
| --- | --- | --- | --- | --- |
| 11 | Kancil's Hoof Tap | In-level | Clears the piece in one cell of the player's choice and gives that cell's top obstacle layer one hit. Tap the button to arm it, then tap a cell; tapping the button again, or anywhere off the board (a hole in the board shape included), cancels with nothing spent. With too few coins the tap is refused and the button stays armed. Can't be used while a move or booster resolves, in the win finale, on result screens or during the continue offer | 3 free uses in the tutorial level only (the tutorial forces the first), then 100 coins |
| 16 | Pre-level boosters | Pre-level | Start with any mix of a Rocket, a Crane and a Firecracker (three separate items, each on or off). Each special replaces a random plain piece of the starting board (seeded), not under moss, and takes no colour; a Rocket points along its row or its column, whichever holds more targets, 50/50 (seeded) on a tie. Targets in a line: each goal obstacle with a cell in it counts once; for a dew goal, its playable cells without dew; each drop item, 1. Placed in the order Rocket, Crane, Firecracker, each on its own piece | 150 coins each (an owned item is used first); no free uses |
| 23 | Binturong's Tail Slam | In-level | Smashes a 3×3 block (one hit to every cell in it). Tap the button to arm it, then tap a cell: the block is centred on that cell; near an edge or a hole only the board's playable cells in the block are hit. Cancelling, refusal for coins and when it can't be used are as for Hoof Tap | 3 free uses in the tutorial level only (the tutorial forces the first), then 200 coins |
| 29 | Red Panda's Peach Toss | In-level | Clears one full line in any direction: a row, a column or a diagonal. Tap the button to arm it, then tap a cell; a small pop-up offers the 4 lines through that cell (its row, its column, either diagonal), and picking one fires it. Cancelling, refusal for coins and when it can't be used are as for Hoof Tap | 3 free uses in the tutorial level only (the tutorial forces the first), then 150 coins |
| 30 | Monkey's Staff (story gift) | In-level | Removes one layer from every cell of one multi-cell obstacle | Cut from the MVP for now |
| 36 | Peafowl's Feather Fan | In-level | Reshuffles the board (the free auto-shuffle still happens when no move exists) | 3 free uses in the tutorial level only (the tutorial forces the first), then 100 coins |
| 50 | **Rat's Nibble** (first guardian power) | In-level | Rat gnaws through a whole row of obstacles | Post-MVP (first update) |
| \~110 / \~165 / \~200 | Ox's Charge / Rabbit's Hop / Dog's Fetch | In-level | Column smash ignoring stone / swap any two pieces / pull a goal item to the counter | Post-MVP; 1 free charge every level |

Using a booster uses no move. Prices are starting values for the economy sheet. Win targets assume no boosters, so a player who never buys one must still be able to hit every target.

**Fairness rules (from the research)**

- At most one pop-up between the lobby and Play (from level 16 this pop-up is the booster choice; story scenes are never shown before Play). After a win, at most 2 screens (the result screen and, on finales, the chapter poster), plus any story scene, which plays in the in-between slot (owner, 28 Dec 2026); any other reward (an unlock, a gift, the unlimited-lives grant) shows as a badge on the map. Owner, 21 Dec 2026: clear gameplay matters more than the one-pop-up limit, so tutorial prompts and hints may show whenever a level needs them.
- No "pay to pass" spikes: every level's human first-try win rate must sit inside its tier's band: never below it and no more than 5 points above it, since 500 bot runs carry about ±4 points of noise. Measured without boosters or continues.
- After launch, at most 3 evergreen live-ops loops (for example a daily puzzle, a weekly event and a collection).

**Owner: you.** Forest restoration meta, collections and the heroes' upgrade flow. The research recommends passive story cards over decoration chores; the save data already tracks levels, fragments and restored guardians.

## Art & audio direction

The art is 2D storybook chibi with a sense of wonder and innocence, in deep, rich colours, set against a forest that visibly shifts from grey, creep-covered decay to lush, lantern-lit colour as the player wins. That contrast is the core visual story.

**Two art styles (changed 13 Dec 2026 after user feedback).** Story art keeps rich painterly shading in deep, rich colours. The game board is light, bright and cheerful, so it reads clearly in play. This split is still on trial: more styles will be tried before the whole game's look is settled. Kancil's master, the backgrounds and the UI stay as they are until then. The art change log at the end of this section lists each change and the reason for it.

| Area | Direction |
| --- | --- |
| Characters | Chibi, about 2.5 heads tall, big glossy eyes, soft painterly shading and rim light in deep, rich colours, no heavy black outlines (a soft darker edge keeps the silhouette crisp). This is the story-art style for the intro comic, story cards and posters; each hero owns one piece colour: Kancil yellow, Binturong blue, Red Panda red, Peafowl green |
| Guardians | Stone statue version + restored version for each of the 12; a glowing cracked-statue stage for the reveal |
| Board pieces | Light board style. 4 icons in bright, cheerful colours, with clean soft two-tone shading and a soft rounded outline: pink peach, golden bell with a red tassel, light-blue folding fan and green peafowl feather (replaces the leaf). They have distinct shapes as well as colours, are readable at 48 px, and sit on a light-green checker floor. Specials are now coloured and have no disc: a bright-orange chunky Rocket (enlarged 13 Dec so it reads at 48 px), a red Firecracker bundle and a white Paper Crane. Watch one risk in playtests: the red Firecracker is close to the peach's red |
| Obstacles | Creep: purple-grey goo with eyes; wraps: grubby bandage over a peeking creature; stone: carved jade-grey |
| Backgrounds | One every 10 levels inside the 25-level chapters (5 in the MVP); decayed and restored versions. Unchanged for now; decided after more style tests |
| UI | Rounded, chunky buttons; rose red and gold accents for the festival feel. Locked on 19 Dec 2026 after a style test on a phone-shaped mock-up (see the Art change log) |
| Music | Pentatonic, upbeat loops: map, play, boss, win |
| SFX | Physical, layered sounds by element family (see Feel, juice & sound) |

**AI art pipeline:** make assets in Google Gemini, which allows commercial use. Make them as sheets of 2–4 separate items on plain white, with a shared style prefix and an approved image attached as the style reference. Cut the sheets apart in code, then clean up in Krita. Scenario is paused after its credits ran out at about 60 images, and its older masters stay in the repo. Log which tool made each asset (for store disclosure). Story art and board art each use their own style prefix. Locked hero designs and their painterly masters stand for story art. Kancil (design locked on 7 Dec) is on hold: no new master until more styles are tried.

**Asset count for the MVP:** 4 heroes (6 poses each, plus one booster action each), Monkey (6 poses), Rat statue + restored, the Nian and 2 of its forces (story cards), 4 pieces, 4 specials, 11 obstacles (the Water gourd added 15 Dec 2026), 5 backgrounds × 2 states, 10 story scenes (levels 7, 15, 17, 20, 25, 30, 35, 40, 45 and 50; see the Art change log of 20 Dec 2026), plus the Binturong holding the water gourd.

**Landing page and screens (owner decisions, 28 Dec 2026):** option B. Top bar of coins and hearts (with the next-life timer), the title, a large hero picture, Kancil's welcome box (chapter name only; there is no "levels won out of 50" count, because levels are not replayed), a big "Play Level N" button, and a bottom row of four buttons: Journal, Guardians, How to play and Settings. **Journal:** the story scenes (opening story and every later scene) to replay; unseen ones show "???". **Guardians:** the Rat's card with its fragment count ("3 of 8", "5 more to wake the Rat") and the other guardians locked; it becomes Heroes after the MVP. **How to play:** tabs for Specials, Combos and Boosters. **Settings:** Music, Sound effects and Vibration switches (only here, never on the landing page or in a level), Replay the opening story, Credits, an AI-use note for the store, and "New game (erases progress)" behind a confirm step. The in-level pause menu has Resume, Restart level and Quit level only, no sound switches. Result pop-ups (Level won, Out of moves, Level failed, No lives left) are drawn from the numbers in Core gameplay and Meta & economy. Mock-ups: the "Zodiac Forest landing page options" design.

**Post-MVP ideas, parked until after level 50 and a stock-take (owner, 28 Dec 2026):** a player profile, a team, daily gift drops the player can collect, a shop (coins, boosters, specials), an inventory list, and the **soul keeper jar**, a jar that holds the soul fragments, introduced in later levels. None is built for the MVP; the landing page leaves room for them.

**Art change log**

| Date | Change | Reason |
| --- | --- | --- |
| 2 Jan 2027 | Row 190 corrected: Kancil and Binturong one Binturong foot closer, Kancil may cover Binturong's fan (replaces the 2 to 12 px cheek gap and "the fan never covers Kancil"); new row 195 (stops measured in the 2 Jan playtest and what the fixes must look like); row 194 points to row 195 | Owner's playtest of 1 Jan (gap still too far) and approval in a real window on 2 Jan; owner's two recordings and the external engineer's review |
| 1 Jan 2027 | Row 189 rewritten for option A (real piece at full brightness until its own clear effect, no dimmed copy, plain floor tile for rule waits, new 0.25 s no-freeze rule); new row 194 (continuous, readable flow, pace 1.0, finale cap, Orb + special gap); win finale row gets the 2.5 s cap; row 190 landing sentence corrected to the owner's final arrangement | Owner playtest of v1, v2, v2b and v3 on 31 Dec and 1 Jan 2027 |
| 31 Dec 2026 | Hero sizes set to 1.05 with tutorials at 1.0 (row 190), tutorial banner and hero placement rules (row 191), Binturong solemn and concern back to the first pictures (row 192), Monkey texts on levels 26 and 38 swapped (row 193). Rows 185 and 188 each got one pointer sentence in place of or before an old one | Owner playtest of the four test builds on 31 Dec 2026 |
| 30 Dec 2026 | No cell is drawn bare while a level is played, with the Orb + Orb blast as the only exception, and real hangs split from rule-caused waits (row 189). Row 178 reworded in one place: the lantern float-away exception for the 0.5 s limit is removed. | Owner: even the waits should not look empty; the empty-cell check had been measuring something other than what the board draws. |
| 30 Dec 2026 | Playtest decisions: facing by the tail and one fixed hero size everywhere (row 185), tutorial banner text fits its box (row 186), Orb + Orb outward blast (row 187). Binturong's eight poses redrawn from the revised idle picture (row 188). A cheerful Kancil picture kept for posters. | Owner's playtest of the final visuals test build, 30 Dec 2026, and a Binturong picture check against the idle master. |
| 29 Dec 2026 | Playtest decisions: tutorial layout reverted (row 179), story timing after the pop-up for every scene (row 181), story characters face each other with fixed sizes and a Monkey at most 1.5 times a hero (row 182), lanterns 90% (row 183), special bounce, Orb + Orb prelude and cart roll (row 184) | Owner's playtest of the final visuals test build, 29 Dec 2026 |
| 29 Dec 2026 | GDD brought in line with the final visuals test decisions: story scenes in the in-between slot (rows 134, 145, 148, the story timing paragraph and the pop-up rule), crane bump lift-off together, pace about 15% slower with the empty-cell limit at about 0.29 s as information only, idle hint wiggle, lantern display of three pictures, new rows 179 (tutorial layout) and 180 (Restart and Back). | Owner decisions of 28 and 29 Dec 2026; the build and the GDD now agree. |
| 29 Dec 2026 | Real texts written for How to play (Specials, Combos, Boosters), the result pop-ups, the credits and the AI-use line; credits say "the owner". Test target for the final visuals test set to a 412 x 915 phone window; iPad, iPhone and wide layouts parked. | Placeholders removed so nothing but music is outstanding. |
| 28 Dec 2026 | Lanterns (OB08) redrawn: three pictures per colour (patchy, full colour, lit) instead of four, bigger, thin gold ribs, no black outline. Shown by hits left: 3 patchy, 2 full colour, 1 lit, last hit floats away. Goal icon rebuilt. Rules unchanged. | Owner: lanterns looked weak and too small. |
| 28 Dec 2026 | Screens designed: landing page (bottom row Journal, Guardians, How to play, Settings), Settings, Journal, Guardians, How to play (Specials, Combos, Boosters), pause menu, and the Level won, Out of moves, Level failed and No lives left pop-ups. Sound switches only in Settings. No levels-won count on any screen | Owner decisions after the first landing page mock-ups; the crew had no sound switches, no settings and no instructions list |
| 28 Dec 2026 | Landing page changed to option B (hero picture, welcome box, big Play button, bottom row of Journal, Guardians, Sound and Settings) with a Settings panel (Music, Sound effects, Vibration, replay story, credits, AI-use note, New game behind a confirm). Story scenes now follow one rule: in every conversation the characters face each other (replaces the 21 Dec left-looks-right rule). New Kancil "ready" and Peafowl "big fan" poses and smaller-head idle poses for Kancil, Binturong and Red Panda are being cut (art notes follow). Tutorial arrows removed | Owner decisions from the 28 Dec playtest and her landing page choice; the crew had no sound switches or settings and the old landing page was crowded |
| 27 Dec 2026 | Paper-screen lanterns redrawn in four colours and four pictures each (grey with colour patches, waking, full colour unlit, lit), 16 pictures, no tassel, about 30% bigger; a lit lantern floats away. Display row reworded (line 504). Rules unchanged | The owner found the old last stage hard to read at small size and wanted the lantern to go from lifeless, to coloured, to lit. See `DECISION_LOG.md` 27 Dec 2026 and `handoffs/lantern-v2.md` |
| 26 Dec 2026 | GDD brought in line with the owner decisions of 26 Dec 2026: new rows 177 (a special made during a move is never set off by that move, with cascades and hero booster matches counted) and 178 (fall, refill, obstacle cross-fades and hero booster presentation, with the 0.25 s empty time counted from the start of a pop and a 0.2 s cap on one group's stagger), a new Feel row, and exception notes on rows 04, 17, 34, 131 and "What a special hits". The words "Lantern shrine" are changed to "harvest cart" where the obstacle is meant (rows 34, 43, 62, 77, 81, 88, 123, 168, the goal and crane tables, the layer table and the name table); rows 50, 55, 59 and 161 are marked replaced by row 176 and keep their old words. Row 81 no longer lists hp for the cart (a cart has no hp). Row 175 now says "Rocket 2" (it said "Rocket 2 and 4" by mistake). Older log rows keep the old words | The Orb disappeared in the playtest clips because a Crane's take-off set off an Orb the same move had just made; the harvest cart replaced the shrine on 25 Dec 2026 and row 176 asked for the words to be renamed in one pass; the new animation rules and timings were agreed with the crew |
| 26 Dec 2026 | Hero booster animation frames added: Hoof Tap, Tail Slam, Peach Toss and Peacock Fan, 4 frames each (`fx_hoof_1` to `_4`, `fx_tail_`, `fx_peach_`, `fx_fan_`, in 256 and 128), redrawn from the booster icons so they match them, plus a code-drawn Orb glow and shockwave ring. The icon pops up as the announcement and the frames play on the board. No rule changes | The first single effect pictures looked nothing like the booster icons; the owner wanted the booster move to be visible as a short animation in the icons' own style |
| 26 Dec 2026 | Animation feedback round 1 handed to the crew in `handoffs/animation-feedback-2026-12-26.md` (with frame strips): visible cause for every board change, a Crane that never vanishes at a merge, a visible Jade Orb wave, one continuous fall and refill, cross-faded obstacle pictures, and visible Hoof Tap, Tail Slam and Peach Toss effects. No rule changes; rows 484 and 487 stay on hold until the crew has finished | The owner found the flicker is tile transitions, and could not tell what a special did when a piece vanished |
| 25 Dec 2026 | New water burst picture for opening a water gourd (`fx_water_burst`, 256 and 128) and a four-lantern goal icon (`goal_lanterns_all`) for levels with lanterns in several colours. The level 7 and level 30 story lines in `handoffs/level-order-v2-brief.md` section 4 are approved. No rule changes | The crew built the first burst from a tinted spark and code-drawn drops and reported it plain; the goal icon showed only the first lantern's colour, which misleads on levels with four lantern colours |
| 25 Dec 2026 | Paper-screen lanterns are now drawn in four colours (red, blue, green, yellow), each with closed, torn and open pictures (12 pictures); the colour circle is gone (display row reworded, line 501). Rules unchanged | The first redone lantern was red, which looks like it always needs red and is one of the four piece colours; with the colour in the lantern itself the player can read what lights it at a glance |
| 25 Dec 2026 | Level order v2: obstacles now debut problem first, cure after the Monkey: bramble 1, moss 4 (was 7), goo 7 (was 28), paper-screen lantern 10 (was 22), harvest cart 13 (replaces the Lantern shrine, was 10), mummified creature 17, fallen pillar 19 (was 13), water gourd and Healing dew 31 (were 4). Story: new level 7 scene (the Creep Wraith's goo trail); level 4 scene dropped; at level 30 the Monkey gives the Binturong the first gourds. New rows 175 and 176 (level order and the harvest cart's rules); rows 75, 77, 98, 170 and 173, the obstacle table, the story table, the Nian's forces row and the asset line reworded to match | The owner wanted the player to meet the creep first, learn why it spreads (the Wraith), and only then get the cure (temple water from the Monkey). Levels 4, 5, 6, 10 to 15, 18, 30 and the shrine levels need rework by the crew; the brief is in `handoffs/level-order-v2-brief.md` |
| 25 Dec 2026 | New obstacle pictures: Water gourd (dark teal, sealed and open), pangolin with a scale crest (curled ball, freed, three bandage stages), Fallen pillar in three damage stages (fresh, cracked, crumbling) for cap, middle and base, and a harvest cart (open and tied) that is meant to replace the lantern shrine. Asset count unchanged until the cart rules are written; the cart is not wired and the shrine picture is untouched | The owner found the pangolin and the pillar too weak at phone size and the shrine not working. Small-size tests with real pieces, in colour and greyscale, were done before approval |
| 24 Dec 2026 | Combo words "Great!", "Amazing!" and "Legendary!" removed (the hero quip stays; the "Festival (combo word)" name row is gone); new finale: all Rockets appear in place at once while the moves counter counts to 0, then take off together (line 154, rows 58 to 60, Win finale and Finale Rockets arrive rows); new Feel rows for a new special growing in, continuous fall and refill, chain steps and the Peach Toss line preview; lantern colour circle gets an outline and inner ring; a Crane carrying a Rocket or Firecracker now picks its goal by blast value (rows 17, 168 and the Crane flight row) | Playtest of 24 Dec and the crew's round 10 questions OQ-271 to OQ-278 |
| 23 Dec 2026 | Feel and rules text brought in line with the 22 and 23 Dec playtests: finale Rockets replace only plain pieces and fire from the board edge when none is left (line 154, rows 58 and 60); fall bounce is 4% and only at rest (was 6% on every landing); Firecracker no longer shakes the screen; pangolin bubble shows once per level; new Feel rows for finale arrival, chain reactions, combo start, chain speed and watchdog, screen shake, Crane landing, still board, smooth playback, Crane carry look, swap demo and lantern colour display | Playtest rounds 5b, 7 and 8; the crew's round 16 list of GDD text to update |
| 22 Dec 2026 | Effect pictures added in `assets/fx/`: Orb ball, spark, dust puff, rocket flame, Firecracker burst, wing swish, a spare glitter Orb, and the breaking set (rock, goo, dust, splinter). Asset count unchanged (these are effects, not pieces) | The crew's animation pass draws code versions until real pictures exist; these replace them |
| 22 Dec 2026 | Visual timing changed to the owner's round 4 numbers: swap 0.12 s (was 0.15 s), fall stagger 0.02 s (was 0.03 s), landing squash 12% with a 6% overshoot and a 0.12 s settle (was a 10% squash and one small bounce). The Paper Crane gets four wing pictures for the flap, flight and hit hop (`assets/board/crane_fly_a.png`, `_b`, `_c`, `_hit`) | The playtest of 22 Dec found the movement heavy and the Crane not flapping. The crew's code-drawn wings were too faint to see; real pictures fix that |
| 21 Dec 2026 | All four hero boosters (Hoof Tap, Tail Slam, Peach Toss, Feather Fan) have three free uses in their tutorial level, and the tutorial forces the first one (row 146 and the booster table; Hoof Tap alone was three before). Juice targets from the owner's reference video are in `handoffs/juice-targets-s1-video.md` | The owner decided on 21 Dec 2026 that every hero gets three free uses; the crew had already built it that way |
| 21 Dec 2026 | New "Allies and goals" section: allies are unwrapped (matches) or brought down (bottom row), freed pangolins roll off the board with "Thank you!" or "Yay!", and nothing deletes an ally. Names fixed to the GDD wording: Lantern shrine, Fallen pillar (was Petrified pillar), Legendary (combo word), Water gourd and Purifying Water (no longer provisional). Idle hint 5 s confirmed. Hoof Tap has 3 free uses (row 146 and the booster table updated). Story format rows say "Story scene"; rows for levels 4 and 16 added. Tutorial row 98 lists levels 1 to 38 with written prompts; the level 4 Rocket tutorial is added. The one-pop-up limit is relaxed for tutorials | The 21 Dec playtest showed the rules for freeing and saving allies read as contradictory, the names did not match, and the tutorials were missing |
| 21 Dec 2026 | Story scenes follow one facing rule: a character on the left looks right, one on the right looks left. A story page is added for level 16 (the sleeping pangolin). The Hoof Tap tutorial (level 11) gives 3 free Hoof Taps with the first move forced (row 146 said one free use). Tutorial, hint and welcome-page scripts are drafted in `handoffs/tutorial-and-welcome-scripts.md` | The 21 Dec playtest: characters faced away from each other, the pangolin appeared out of nowhere, and the tutorials were missing |
| 20 Dec 2026 | Story scenes (the level 25 format) are added for levels 4, 15, 17, 20, 30, 35, 40, 45 and 50, replacing the planned text cards, poster and short dialogues in rows 86 to 94 and the level 4 gap. Level 4 is new (the Binturong shows the gourds and the party tries them). The water in the gourds is called "Purifying Water". The Binturong gets a pose holding the gourd (level 4 and 30). Level 15 plays before Play, 50 after the win, the rest right after Play | One story format is simpler to build than cards, posters and dialogues, and the villains and the Rat can speak. The owner approved the scripts on 20 Dec 2026 |
| 20 Dec 2026 | The level screen uses a beige background with that world's restored picture washed out at 30%, on every level (the first 20 Dec choice of plain beige was too plain; the dark picture was distracting). Booster buttons use the cream button, not the red one, with the booster names. Level 25 is a 12-page story scene (the heroes meet the Proboscis Monkey at the Jade Temple), not a poster. The opening comic is rebuilt without shading | The painted picture behind the board, especially around empty holes, was distracting; the red booster buttons were jarring; the level 25 reveal needed the heroes' arrival and the Monkey's introduction first |
| 20 Dec 2026 | The top combo word "Festival!" is replaced by "Legendary!" (crown and stars, same style). The water gourd (OB17) gets two pictures: sealed, and opened with spilled water | The old word did not fit; the gourd is the one-cell obstacle that starts the dew (rows 170 to 171) and had only a placeholder |
| 19 Dec 2026 | Six map marker pieces (locked, next, won, hard, chapter finale, path dots) and five reward badges (unlimited lives, unlock, gift, soul fragment, guardian restored) are added to the UI kit, in rose red and gold | The map needs them (GDD: the map or lobby, rewards shown as badges, a glowing fragment mark on fragment levels). Made for a scrolling path of markers; the map layout is still to be decided |
| 19 Dec 2026 | Four direction arrows for the Peach Toss pop-up and three combo words ("Great!", "Amazing!", "Festival!") are added to the UI kit, in rose red and gold. The sleeping pangolin is for in-game use only, not the intro comic | They finish the UI pieces the crew needs for levels up to 30, in the locked UI style. The words carry English text; a styled font would replace them if the game is translated |
| 19 Dec 2026 | The level 1 intro comic is made: four full-screen panels of the decayed forest with a hero in each (Peafowl, Binturong, Kancil, Red Panda). The forest is softened and dimmed. Dialogue in story scenes now uses a rectangular gold-cornered box at the bottom with the speaker's name ribbon on its corner, instead of the oval bubble | A redrawn chibi-style forest was tried but still looked different from the heroes, so the blurred painted forest was chosen. The box needs no tail, since the ribbon names the speaker, and it stretches to any text length |
| 19 Dec 2026 | The UI style is locked: rose red and gold, chunky rounded shapes, cream panels and a thin soft outline. A kit of 18 blank pieces is made for panels, buttons (normal, pressed, disabled), coin, heart, lock, tick, price badge, board frame, round goal slot, pause button, tutorial hand, speech bubble and name ribbon | The first sheet matched the board art and the festival colours, and a second sheet filled the gaps found in the phone mock-up. The pieces fit the top and bottom strips around a 9 x 9 board on a 1080 x 1920 screen |
| 18 Dec 2026 | The Stone Golem is drawn: a small chunky chibi creature of cracked slate with big round violet eyes and glowing violet cracks on its chest | It matches the Creep Wraith's chibi style, so the villains read as a pair. This completes the two story villains needed up to level 50 |
| 18 Dec 2026 | The Creep Wraith is drawn: a small floating hooded ghost of smoke and violet goo in tattered bandages, with big round glowing eyes and a sulky pout | The owner chose the rounder, cuter version over a darker first try, so the villains match the chibi heroes |
| 17 Dec 2026 | The intro comic's sleeping creature is drawn: the same pangolin as the board art, curled up and wrapped in bandages and purple creep goo | The owner approved a pangolin in place of the hedgehog, and it matches the creature the player frees on the board |
| 17 Dec 2026 | Five backgrounds are made, each with a restored and a decayed version, in portrait 1080 x 1920 for phones: the home forest clearing (levels 1 to 10), the river crossing and temple road (11 to 20), the humble Jade Temple courtyard (21 to 30), the bamboo grove (31 to 40) and the peach-blossom glade around the Rat's shrine (41 to 50). The Proboscis Monkey has six poses in the taller standard style, not chibi | The owner chose phone first, and expects the board to sit near the middle or cover most of the screen, so each picture keeps its scenery in the top and bottom strips. The owner chose the taller style for the Monkey. The level ranges are still a proposal |
| 16 Dec 2026 | Hero art uses the rounder chibi style, with six poses for each of the four heroes. The Red Panda's booster is Peach Toss, replacing Bamboo Dash | The owner tried both looks and chose chibi; they were very close. The Red Panda carries a peach in every pose and on the board, and the pangolin now does the rolling dash |
| 13 Dec 2026 | The style is still on trial. Kancil's new master is on hold, and the backgrounds and UI stay unchanged | The owner wants to try more styles before changing the whole game's look |
| 13 Dec 2026 | Story art keeps rich painterly shading and deep, rich colours; only the game board goes light | Owner decision after the board change. The story moments keep their storybook depth, and the board gets the light look where clear reading matters most |
| 13 Dec 2026 | Board art (pieces, specials, floor) moved to a light, bright, cheerful style with clean two-tone shading | User feedback: the Scenario board art looked too dark, too thick and solid, and too realistic. Mock-ups showed the dark floor caused part of it and the heavy rendering the rest |
| 13 Dec 2026 | Light-green checker floor replaces the dark floor | The dark floor was part of why the board felt heavy |
| 13 Dec 2026 | Green leaf piece replaced by a green peafowl feather | Ties the green piece to Peafowl, so each hero now carries their own piece: Kancil the bell, Binturong the fan, Red Panda the peach |
| 13 Dec 2026 | Specials are coloured and have no cream disc (reverses the 5 Dec rule, OQ-131) | Owner's choice after seeing the new sheets. Claude advised keeping the discs; playtests watch the red Firecracker against the peach. The Rocket was made bigger and bright orange the same day, because it was the weakest piece at 48 px |
| 13 Dec 2026 | Art tool moved from Scenario to Google Gemini | Scenario's credits ran out after about 60 images (about 25 credits each), far fewer than planned for US$15 a month. Gemini is on the owner's Google plan and allows commercial use |

## Technical design

Build our own board core in Godot around the 4-layer cell model, with logic separate from animation and sound. Levels use the research brief's JSON schema and are produced by a level-design agent, then checked by a bot. Kenney's Starter Kit Match-3 is a learning and feel reference only.

**Code structure**

| Module | Responsibility |
| --- | --- |
| `BoardModel` | Pure data: grid of cells, each a layer stack. No visuals |
| `MatchResolver` | Matches, specials, damage to layers, gravity, refill, all as set in Interaction rules; returns a list of events |
| `ObstacleBehaviours` | One script per OB ID (OB02–OB17); looks and names come from a theme file |
| `AnimationQueue` + `SfxQueue` | Plays events with the timings in Feel, juice & sound |
| `GoalTracker` | Goals and moves; win or fail |
| `LevelLoader` | Reads `res://levels/level_NNN.json` |
| `SaveService` | A local save with a schema version and a migration hook. Sharing one profile across Zodiac games is post-MVP and needs an account server |
| `StoryPlayer` | Dialogues and story cards from `data/story/*.json`, one file per beat (`beat_NNN.json`); in the grey box each shows its Story beats text as a placeholder, with Skip and tap-to-continue |
| `tools/level_bot` | Headless bot: plays each level 500× with a greedy, human-like policy that uses only taught specials and combos (it never plans a Crane bump but does not avoid one: if its chosen swap bumps, the bump happens), no boosters, pre-level boosters, streak-chest specials or continues; reports first-try win rate |

**Level format:** exactly the schema in `level_agent_brief.md` section 5 (`id`, `chapter`, `tier`, `moves`, `colors`, `cells`, `underlay`, `objects` by OB ID, `fixed_tiles`, `spawn`, `goals`, `story_beat`, `designer_notes`), plus one Mythic field: `"fragment": {"guardian": "rat", "scripted": true}` on fragment levels. A fragment level also lists the fragment in goals, inside the tier's goal count, as an obstacle goal with a flag, e.g. `{"obstacle": "OB07", "count": 1, "fragment": true}`; the fragment's cocoon or drop item also counts toward a plain OB07 / OB11 goal on the same level. The fragment's cocoon is the OB07 entry in `objects` with `"fragment": true`; a fragment drop item is set by `"fragment_item": n` in `spawn.drop_items` (the n-th item spawned carries it).

**Level pipeline**

1. Level agent (Claude) gets sections 3–6 of the brief as instructions and one 5-level block of the plan at a time.
2. It returns one JSON file per level and runs the brief's validation checklist.
3. The level bot plays it; if the win rate misses the tier target, adjust goal counts (±20%) or moves (±2) and note why in `designer_notes`.
4. You playtest the intro, hard and finale levels yourself.

**Bot calibration:** the week-9 testers' results on levels 1–10 set a first bot-to-human offset. A second round at week 14, with testers on hard levels 15–30, sets the offset for the hard and finale tiers. Levels are tuned to the bot's rate after the offset is applied.

**Save file (local, versioned)**

The save also keeps the life refill time, the unlimited-lives end time, which boosters are unlocked, the owned count of each pre-level item (Rocket, Crane, Firecracker; always 0 in the MVP), the win streak and a waiting chest, seen story beats and an "attempt in progress" mark (field names are the engineer's choice). A save that can't be read, with no temporary copy, starts the player as a new player.

```json
{
  "schema_version": 1,
  "level": 28,
  "coins": 840,
  "lives": 5,
  "fragments": {"rat": 1, "ox": 0},
  "restored": [],
  "boosters": ["hoof_tap", "tail_slam"]
}
```

**Testing:** GUT unit tests for `MatchResolver` (every special and combo, and every row of Interaction rules) and each OB behaviour; the level bot runs on every level before it ships.

## MVP milestones, budget & open questions

The MVP keeps the 20-week plan and Option A budget (about US$210) until live players give feedback. Scope is fixed at levels 1–50. If a milestone slips, cut from the list below instead of moving the date.

| Week | Milestone | Done when |
| --- | --- | --- |
| 3 | Godot basics + GDD signed off | You can explain this GDD's layer model and Interaction rules |
| 6 | Open questions closed; hero designs locked | Every item under Open questions is answered |
| 9 | Grey-box core (no art) | Interaction rules pass their GUT tests; 5 testers play levels 1–10 and ask for more; sound timing checked on one Android phone and one browser |
| 14 | Art style locked; levels 1–30 built | Second bot calibration on hard levels done; temple reveal playable |
| 16 | Android closed test starts | At least 15 testers opted in (Google needs 12 for 14 days in a row, plus spares) |
| 18 | Levels 31–50; Rat restoration live | Rat restored at 50 in a full playthrough; apply for Google Play production access |
| 20 | Public on web; Android public once Google approves | Retention test running (below) |

**Budget (Option A):** Claude Pro US$20/mo × 6, Scenario Starter US$15/mo × 3 (paused 13 Dec 2026; art is now made in Gemini on the owner's Google plan, so later months may not be needed), music \~US$20, Google Play US$25 ≈ **US$210**. Revisit after live feedback.

**Cut list, in this order, if a milestone slips**

1. Win-streak chest.
2. Pre-level boosters (level 16).
3. Recorded sound library: use stock sounds and keep the three-layer timing rules.
4. Hero quip table: one templated line per moment instead of four.
5. Jade Orb + Rocket/Firecracker and Firecracker + Firecracker combos. Neither is taught, so tuned win rates don't change. The Crane combos and the Crane bump are never cut: the Crane is the selling point.
6. Content (levels, story beats) is cut last.

Already out of the MVP: levels 51–60, the Monkey's Staff, Rat's Nibble, the Terracotta minion, Nian's Eye, random fragments, the pity rule, Soul Dust and the shared cross-game profile.

**Retention test**

The MVP passes if Android players reach D1 ≥ 35% and D7 ≥ 12% (proposed bars). Android decides because new personal Play accounts must run a closed test with at least 12 testers for 14 days before going public ([Google Play testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465)); itch.io web numbers are reported separately.

- Leave closed-test accounts out. Read the bars only once at least 200 public Android players have installed; if organic installs fall short by week 22, run a small ad test (budget to be set).
- Read D7 only for players who haven't finished all 50 levels, and report finishers separately: 50 levels with no replay can be finished in a few days.
- Log per player: furthest level, every attempt and win, lives run out, life refills bought and mid-level quits.
- Track how many players quit within 2 sessions after running out of lives on levels 15 or 20.
- Both bars met: plan monetisation and the next levels.
- D1 met, D7 missed among non-finishers: fix the pacing of levels 20–50 and retest for 4 weeks.
- Many players finished by D7: content ran out, so build the first update (levels 51–60) before changing pacing.
- D1 missed: rework the first session before adding any content.

**Open questions**

| Question | Answer |
| --- | --- |
| Confirm the proposed audience and the D1 35% / D7 12% retention bars | Confirm |
| Hero booster prices and coin income: confirm once the economy sheet is built | Confirm for now |
| Guardians turned to stone, ice, or a mix by element? | stone only |
| Order of the "easier" guardians after Rat: Ox → Rabbit → Dog is proposed | agreed |
| Element families: should each guardian belong to Fire, Earth, Water or Air (ties obstacles to heroes for Part 2)? | yes for now |
| Your upgrade flow: keep milestones at every 20/50 levels, or align them to the 25-level chapters (25/50/75/100)? Plus the forest restoration meta | keep at 20/50 for now&#32; |
