# Crane bump: proposal for a "pull to bump" rule (22 Dec 2026)

Status: **PROPOSAL. Not a rule.** Nothing in `spec/interaction_rules.md`, `tests/` or `src/` changes until the owner approves one design below. Questions are in `spec/open_questions.md` as **OQ-244** (also touches OQ-166, OQ-178, OQ-233).

Words used: a **bump** is when a special you move knocks a special next to it and sets it off. A **cell** is one square of the board. **Drag distance** is how far your finger moves from where it touched down, measured in cells (1.0 = one full cell width), so it is the same on a phone and an iPad.

## 1. What the GDD says now

1. Rows 137 to 143 (5 Dec 2026): a swap that leaves a Crane touching another Crane bumps it, and the bump carries down the line like Newton's cradle. **No swipe-strength dependence.**
2. Cranes only bump. Rockets, Firecrackers and Jade Orbs do not bump (row 137).
3. Only the player's swap bumps. Taps, boosters, falls, refills, cascades and Cranes made by a match never do (row 138). A Crane under moss is not bumped (row 144).
4. A special fires when swapped, tapped or **hit by another special** (row 131, Core gameplay). Spec: IR-96 (the bump), IR-144 (how the knock looks).
5. Row 166 puts the bump on hold until the animation work; OQ-178 (Crane + Crane next to a third Crane) and OQ-233 (a more likely bump) are open.

## 2. The owner's new idea, restated

How hard the player pulls decides if a bump happens. Pull just enough to swap and the special works **alone**, as a single special. Pull further so the moved piece "bumps into" the neighbour and it is **set off by accident**. This holds for every special sitting side by side, not only Cranes.

Owner's example: a Rocket with a Firecracker below it. If you do not pull to bump, the Rocket fires and the Firecracker stays untouched. If the Rocket bumps into the Firecracker, the Firecracker goes off too.

How I read it (please confirm in OQ-244): the bump is a separate, new kind of contact. It is not the same as being caught in a blast (row 131). A special that sits inside a blast's line still fires, as today. The bump is for neighbours **outside** the blast, touching the moved piece. The Crane bump becomes the same rule as for every special, and the old "Cranes only" (row 137) goes away.

## 3. Three designs

All three share the same drag measuring and the same "tension" feel, so the player can see what will happen before letting go. They differ in the trigger and in how far a bump reaches.

**Shared drag measuring (designs A and B):**
- Distance `d` = finger travel along the swap direction, in cells, from touch-down. The dragged piece follows the finger.
- `d` below 0.5: release and the piece snaps back. No swap, no move used. (0.5 is my assumption for today's swap cut-off; the input layer must be checked.)
- `d` 0.5 to just under T (the "bump line"): the swap happens. **Soft swap, no bump.**
- `d` at T or more: the swap happens and the piece **bumps**.
- Proposed T = 1.0 cell (the piece is stretched a whole cell, past the neighbour's far edge). Tunable between 0.8 and 1.2 in playtests.
- Bump is decided **when the finger lifts**, from the furthest `d` reached in the last stretch of the drag. Dragging back under T before lifting cancels the bump.

**Tension feel (shared):** between 0.5 and T the piece stretches toward the neighbour like a rubber band (it moves slower than the finger). A neighbour special that would be bumped wobbles and glows a little once `d` passes T ("armed"). Release short and the piece snaps back (below 0.5) or settles as a soft swap (0.5 to T). The existing knock and cradle looks (IR-144) play only on a bump.

### Design A: pull past the line, bump travels (closest to today's Crane bump)

- Bump line T = 1.0. Applies to **all** specials.
- Above T: the moved special sets off every special touching its landing cell. If a set-off Crane touches more Cranes, the carry-on of row 139 stays for Cranes (Newton's cradle). Other specials set off only the ones touching the moved piece (no chain). Chain for Rockets and Firecrackers is a question in OQ-244.
- Below T: the moved special works alone. Neighbours untouched.

Pair table (moved special first, neighbour second, the neighbour sits outside the blast):

| Pair | Below T | At or above T |
|---|---|---|
| Crane, Crane | Moved Crane flies alone | Neighbour Crane also flies, after the first; chain goes on down the line (as rows 139, 141) |
| Rocket, Firecracker | Rocket fires its line, Firecracker stays | Rocket fires, then the Firecracker is set off and blows its 3×3 (double blast rule for the Firecracker stays) |
| Rocket, Crane | Rocket fires, Crane stays | Rocket fires, Crane then flies (waiting-list order, row 141) |
| Anything, Jade Orb | Orb stays | **Open:** Orb is knocked but has no colour to pick. Option 1, Orb is immune to bumps. Option 2, it fires like a tap on it does today. See OQ-244 (d) |

Swapping two specials directly (special into special) is still a combo, not a bump. The bump matters when a special is moved next to another special by a swap with a plain piece, or when a third special touches the landing cell.

Worked examples:
1. **Owner's example.** Rocket (fires a row) at (4,4), Firecracker at (5,4) below it, plain piece at (4,5). You drag the Rocket one cell right, `d` = 0.7. Rocket lands at (4,5), fires its row. The Firecracker at (5,4) is not in that row and not bumped: it stays. Same drag but `d` = 1.1: the Rocket fires, then bumps the Firecracker (it touches the landing cell), which blows 3×3. The Firecracker's two blasts count as one hit (existing rule).
2. **Cranes in a line.** Crane A (1,4), Crane B (2,4), plain piece at (3,4), Crane C swapped to (3,4). `d` = 0.6: only C flies. `d` = 1.0: C, then A and B fly (IR-96's example, now needing the pull).
3. **Crane + Crane next to a third Crane (OQ-178).** Two Cranes swapped (3-Crane combo), third Crane touches the landing cell. `d` below T: three combo flights only. `d` at T or more: the third Crane flies after them (OQ-178 option A, now player-controlled).

### Design B: pull past the line, bump reaches one neighbour only

- Same drag and T as Design A, all specials.
- A bump sets off only the single special directly in the drag direction, one step. No carry-on (rows 139 and 141 are dropped).
- Simpler to read and to test; loses the Newton's cradle line that the GDD describes.

Pair results are as in A, but a line of 3 Cranes only sets off the first neighbour.

Worked example: Crane A (1,4), B (2,4), C swapped to (3,4), `d` = 1.1. Only B is knocked (and flies after C). A is not.

### Design C: flick speed instead of distance

- A "bump" is a fast flick: finger speed over 8 cells per second at lift-off (tunable). Slow drag = soft swap.
- Tension feel is weaker: the piece cannot show tension before the lift.
- Speed depends on the device, the screen size and the player. Harder to test and to explain. Not recommended; included so the owner can reject it.

### Which GDD rows and IRs would change (any design)

- GDD: row 137 (drop "no swipe-strength dependence" and "Cranes only"), 139 and 141 (chain, Design A keeps Cranes only; Design B drops), 142 (combos: a combo swap is not a bump unless pulled), 143 (the bot, see section 4; "not taught" may need a hint, see OQ-244), 166 and 131 / Core gameplay line "hit by another special" (add "or bumped"), row 18 text. The owner edits `docs/`.
- Spec: IR-96 rewritten; IR-144 gains the tension visuals; the IRs for Crane + Crane (IR-27), specials hit by specials, and the drag and swap input rules need a pull-distance line (I will list the exact IR numbers when you approve).
- New rules would be needed for: the bump line T, cancel-by-dragging-back, the armed glow.

## 4. Effect on the level bot and on touch input

**Level bot.** The bot uses the real `BoardModel`, so each move would need one extra input, a **bump strength** (soft or bump). Old behaviour stays if the default is soft, but then the Crane bump no longer happens by accident, and the win rates of levels that relied on it move. The bot needs a rule for how often a human bumps: for example, a fixed chance per swap that leaves a special touching another, set from playtests. Every balance report must say which setting was used, and balance-analyst re-runs the 500 runs per level after the change. Row 143 ("the bot never plans a bump") would be rewritten to match.

**Touch input (phone and iPad).** The input layer must follow the finger from touch-down to lift-off, convert pixels to cells (so a drag is the same size on every screen), draw the stretch while dragging, and read the furthest `d` at lift. Risks:
- A thumb covers the piece. The glow and stretch must show beside the finger.
- Small phones: one cell is small, so 1.0 cell is a short pull and may bump by accident. A larger T (about 1.2) helps.
- A swipe that starts on a special and runs past the board edge or off the neighbour must still count.
- Mouse on web and touch on Android must use the same numbers.
- The drag threshold for swap (0.5) and the "tap or drag" cut-off must be checked in the current code before T is picked.

## 5. Recommendation

**Design A with T = 1.0 (tunable 0.8 to 1.2), all specials, Cranes keep the cradle chain, the bump decided at lift-off.** It matches your words, keeps the Crane combos and the Newton's cradle the GDD already promises, and gives the player a visible "tension" before they commit. Pick Design B only if the chain is too hard to read in playtests. I would ask three things first: confirm the reading in section 2, decide the Jade Orb case, and decide what the bot assumes about how often players pull to bump. Add a short hint in a late level (tutorial rule needed) because a hidden pull is easy to miss; that is OQ-244 (f).
