# Animation feedback, round 1 (owner playtest, 25 Dec 2026)

Owner recorded 19 screen clips on 25 Dec 2026 (`Screen_Recording_2026-12-25_122436_part_2` to `part_20`; part 5 was the wrong clip and is ignored; the first part 20 was replaced by a revised one). The crew cannot watch video, so this note lists every finding with the clip and the second it happens, and the frame strips for the ones Claude checked are in `handoffs/evidence/animation-2026-12-26/` (each picture is a numbered frame strip, one frame every 0.1 to 0.2 s, time shown top left). Times below are seconds into the clip.

**Status of each finding:** "seen" = Claude checked the frames; "owner" = reported by the owner, not yet checked in frames. The crew should treat both as real.

## 0. This is the game's differentiator, and the GDD already specifies it

The GDD pitch (line 9) names the "fast, physical match-3 feel" as what sets Zodiac Forest apart, and the section **Feel, juice & sound** holds the targets. The owner wrote it that way on purpose. The clips show the game missing its own targets in these places, so the job is to meet the section, not to invent new numbers:

| GDD target (Feel, juice & sound) | What the clips show |
|---|---|
| Smooth playback: no dead time over 0.05 s apart from named holds; no frame over 25 ms at 60 fps | Parts 13, 4, 18: 0.5 s with large parts of the board empty or frozen |
| Fall: accelerating, columns staggered 0.02 s, squash only for a piece that comes to rest | Pieces hang, then arrive in bursts (parts 4, 6, 13, 18) |
| Match clear: pop to 120%, gone in 0.12 s, particle burst in the piece's colour | Pieces vanish on one frame (part 3), and rows of old tiles still fade while new ones appear on top (part 3, part 7) |
| Special created: 0.25 s merge and glow | The special pops in with no merge; a Crane vanishes (parts 3, 19) |
| Chain reactions: a special reacts at the moment of contact, timed by distance and speed | Orb hit by a Rocket gives no visible reaction (parts 6, 20) |
| Chain speed: each step at most 0.4 s, a whole move at most 3 s | Merges taking about 1 s (parts 14, 17) |

Also read `handoffs/juice-targets-s1-video.md` (the owner's reference-video targets, mentioned in the 21 Dec 2026 Art change log row; if it is not on main yet, it is on one of your branches). The "animation and juice" agent below owns delivering this section.

## 1. What the owner wants (the principle)

Every change on the board must be visible and have a visible cause. The player should never have to guess what happened to a piece, never see an empty board while the game "thinks", and never see tiles pop in or out abruptly. The owner now believes the "flicker" is not the whole screen: it is **tile transitions** (appearing, disappearing, swapping pictures) that are too abrupt. Please fix all of the findings below before any other animation work. GDD rows 484 and 487 stay as they are until this is done.

Already good (keep as is): creep moss clearing (part 2), creep goo with its clack (part 14), Orb + Crane (part 9).

## 2. Findings by clip

| # | Clip, second | What happens | Status | What it should do |
|---|---|---|---|---|
| 1 | Part 2, 16 on (level 8) | Cascades start late | owner | Cascade clears start right after the fall settles |
| 2 | Part 3, 1 | A Crane next to a 4-peach match disappears at the moment the Rocket is made, and only comes back later to fly out. The 4 peaches vanish on one frame | seen (strip: part03) | Merged pieces slide into the Rocket's cell; the Rocket grows in (0.4x to 1.0x); the Crane lifts off and flies while the merge plays, and never disappears |
| 3 | Part 3, 8 | After the Rocket fires, tiles vanish abruptly and reappear jerkily. About 0.9 s into the first move old tiles are still fading while new ones appear on top of them | seen (part03) and owner | Tiles go as the flame passes each cell; refill starts only into cells that are clear, from above the board |
| 4 | Part 4, 7 and 11 | After Rocket + Firecracker, refill is jerky. The Orb disappears with no effect. At 11 "everything hangs, then reappears" | owner | See sections 3 and 4 |
| 5 | Part 6 (whole) | Jerky recovery, worst with multi-hit obstacles (pillars the worst) because every cell changes picture on the same frame | seen (part13 is the same pattern) and owner | Section 5 |
| 6 | Part 6, 30 | Five bells in a line make a Jade Orb at 30.3 s. The Orb is gone about 0.8 s later with no effect. At 31.8 s a whole colour fades out | seen (part06 strips) | The Orb stays. It glows while it waits, then fires with a visible wave (section 3) |
| 7 | Part 7, 5 to 6 | The owner tapped a Firecracker first. Old tiles are not cleared before new ones appear, so tiles overlap | owner | New pieces never occupy a cell that still holds a fading sprite |
| 8 | Part 8 | General jerkiness | owner | |
| 9 | Part 9 | Board is empty after a clearance. Low priority | owner | Refill starts at once (section 4) |
| 10 | Part 10 | Tail Slam shows a few splinters and nothing else. Hoof Tap and Peach Toss were not filmed but are expected to be the same | seen (part10) | Section 6 |
| 11 | Parts 11 and 12 | General jerkiness | owner | |
| 12 | Part 13, 12 to 16 (worst clip) | Things disappear and reappear abruptly. At 13.5 to 14.0 s large parts of the board are empty, then tiles arrive in bursts. The "flicker" the owner sees is the quick picture change of pangolins, lanterns and pillars | seen (part13) and owner | Section 5 |
| 13 | Part 14, 7 | A Firecracker blast crosses a Crane. The Crane does not react, vanishes for a split second and then flies | seen (part14) and owner | Section 3 (Crane) |
| 14 | Part 14, 8 | A group of peaches takes about a second to merge into a special | owner | Log it (section 7); a merge should take no longer than 0.2 s |
| 15 | Part 15 (level 30, 16 moves left at the start), 3.6 to 5.9 | Two Rockets fire along a horizontal line across the whole board (a wide white flame band, about 3.9 to 4.2 s and 4.65 to 5.15 s). A Crane at the bottom right does not bounce out of the blast before flying. At 5.55 to 5.85 s two Cranes take off together; the owner does not know why the second one (bottom left, one row up) flew | seen for the sequence (the Rocket lines and the two takeoffs are in the frames), not for the cause | Crane reaction as in section 3. Do not look for a replay: reproduce it by running level 30 headless with a scripted move and print, for each Crane, which rule set it off (Rocket line reach, Crane bump row 225, or chain row 04). Most likely a Rocket's line crossed both Cranes, but this is not verified |
| 16 | Part 16 | The Orb fires as a flash: at about 1.95 s every tile of one colour disappears on one frame and new ones appear | seen (part16) | Section 3 (Orb) |
| 17 | Part 17 | Four peaches in the bottom left take a long time to become a Rocket | owner | As finding 14 |
| 18 | Part 18, 2 (bottom right) | Tiles settle abruptly, as if they appeared or hung | owner | Section 4 |
| 19 | Part 19 | A Crane disappears before reappearing after a merge | owner | As finding 2 |
| 20 | Part 20 (revised), 4.4 to 4.8 | A new Jade Orb is hit by a Rocket's vertical flame at 4.7 s and is gone at 4.8 s, with no effect. Later a colour fades out | seen (part20) | See the rule note in section 3 |

## 3. Specials: show what they do

**Merge into a special.** The matched pieces slide into the cell where the special appears (the GDD target for a created special is a 0.25 s merge and glow). The new special grows from 0.4x to 1.0x (GDD row "New special appears"). It never pops in with nothing leading to it.

**Paper Crane.** If a Crane is part of a match or sits next to a merge, it lifts off straight away (wings open: `crane_fly_a`, `_b`, `_c`) and flies while the merge plays. When a blast crosses a Crane, it flinches (`crane_fly_hit`) and hops up a few pixels (0.1 s), then takes off on a curved path and circles back down to its target like a normal Crane flight. It never vanishes and reappears.

**Jade Orb.**
1. While it waits (in a chain, or after being set off), it glows and shakes so the player can see it is armed.
2. When it fires it pulses for about 0.15 s, then a glittering wave or bolt travels from the Orb to each target piece, nearest first (spread over about 0.3 to 0.4 s). Each target pops as the wave arrives. `fx_orb_ball` and `fx_orb_glitter` already exist in `assets/fx`.
3. The Orb itself dissolves last.

**Rule note (answers the owner's question "what are the rules for this?").** GDD rows 04 and 27: a special hit by another special fires too (a chain), and a set-off Jade Orb clears the most common colour. So in clips 6 and 20 the Orb was not lost; it was set off by a Rocket or by the Crane's landing and then fired with no visible effect. The fix is to show it. (Option for the owner to decide later, not part of this task: an Orb made this move is not set off by the same move's blasts.)

**Rocket and Firecracker.** Tiles disappear as the flame or blast passes each cell. Do not remove a whole line on one frame.

## 4. Fall and refill: one continuous flow

GDD row "Fall and refill" already requires this; the clips show it is not happening in many cases.

1. A cleared piece pops out (about 0.12 s).
2. Pieces above start falling in the same frame, with a little gravity (ease-in), and new pieces enter from above the board. Columns can be offset by about 20 ms so the board flows.
3. No cell stays empty for more than 0.25 s counted from the start of its pop (owner, 26 Dec 2026; the aim for ordinary moves is 0.15 s), and the board must never look empty or frozen while the game decides the next step. If the logic has to wait (a chain, a waiting special), the pieces that can fall should still fall.
4. A fading sprite and a falling piece may not occupy the same cell. Fade sprites live on a layer under the board.

## 5. Picture changes on obstacles (the "flicker")

Pangolin wrap stages, lantern states (closed, torn, open), pillar stages (fresh, cracked, crumbling) and the cart all change picture by a hard swap. Please cross-fade over about 0.12 s (old picture fades out while the new one fades in, same size), with a small squash-and-pop (1.0 to 1.08 to 1.0) on a hit. Stagger cells that change on the same frame by about 30 ms, so a whole group does not jump at once. Pillars are the worst because three stacked cells change together.

## 6. Hero boosters need visible effects

| Booster | Needed |
|---|---|
| Hoof Tap | A hoof stamps down on the cell with a small shockwave |
| Tail Slam (3x3) | A big tail smashes down on the block, with a shockwave and debris |
| Peach Toss | A peach flies along the chosen line, hitting cells as it passes |
| Feather Fan (reshuffle) | A feather wave sweeps the board as the pieces swap (a simple wave is enough) |

The owner is happy for the art chat to make new pictures if the crew lists what is missing. Tell the owner which pictures you need.

## 7. Please log timings before changing anything

The crew cannot see video, so please add a debug timeline log (event, start time, end time, cell) for one move that has a chain, and check:
1. What waits before the fall starts (waiting specials? merge animations?).
2. Where the 1 s merge lags (findings 14 and 17) come from.
3. Whether pieces are removed from the board model before their fade sprites finish (findings 3 and 7).
4. Whether obstacle pictures are replaced by `queue_free` plus a new sprite on the same frame (the owner's flicker).

Send the owner the log and your plan before building. **Create an "animation and juice" agent if the crew does not already have one** (the owner's name for it). It is a dedicated agent for animation and game feel ("juice"): timing and easing, squash-and-pop on hits, particles and impact effects, flow of falling pieces, and the small touches that make every action feel good and readable. It owns `src/presentation/animation_steps.gd` and everything that draws the board, the timeline log in this section, the frame-strip checks of each fixed case, and the list of pictures needed from the art chat. If an agent already covers this, say so in your first reply and name it.
