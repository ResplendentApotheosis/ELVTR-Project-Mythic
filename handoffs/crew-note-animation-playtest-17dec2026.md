# Crew note for the animation agent: owner playtest, 17 Dec 2026

Status: presentation requirements only. None of these change a game rule. Written by the rules keeper. Related questions for the owner: OQ-200 and OQ-201 in `spec/open_questions.md` (not yet answered; do not build anything from them).

How the game works, in one line: the game logic runs instantly and returns a list of events. Your animation plays them afterwards and decides the timing. Logic code never waits.

## 1. Specials appear in their own cell and act from there (owner note 3)

When a Jade Orb combo turns pieces into specials (Orb + Rocket, Orb + Firecracker, Orb + Crane), each new special must visibly appear in the cell where the Orb put it. It then takes effect from that cell.

- The rules already say this (IR-25, IR-94). Each converted Rocket or Firecracker fires from the cell it was converted in, lowest first, then left-most, and each one finishes (fall and refill included) before the next starts. Each converted Crane takes off from its own cell and flies on its own.
- Events to read: `orb_fire` (the Orb's conversion), then the events of each converted special in turn (`rocket_fire`, `blast`, `crane_takeoff`, `crane_target`, `crane_landing`). Use the cell on each event as the place to show the special and as the start of its effect.

## 2. Dew splashes together with the special's effect (owner note 4)

Dew should appear when the special has done its job, in sync with that effect. Example: the Orb turns pieces into Firecrackers in the top left. The dew should splash with that Firecracker's blast, not afterwards.

- The rules already give the dew in the same step as the special's effect (IR-53, IR-105). Nothing is delayed in the logic, so the sync is yours to build in the AnimationQueue: play each dew splash with the effect step that caused it.
- Opening a water gourd (IR-105): events come in this order: the hit, `gourd_opened` (cell), then one `dew_given` for each cell that got dew. `dew_given` carries `data.source` (the gourd uses `"gourd"`). Splash these together with the special's blast or line.

## 3. Gaps in the animation code today

- `src/presentation/animation_steps.gd` has no step for `gourd_opened` or `dew_given`. They are ignored, so nothing plays when a gourd opens or when dew appears from a gourd. Add steps for both.
- Dew given by a match or by a special clearing a piece on dew (IR-53) sends no event at all. The animation cannot splash it in sync. This needs a small change by the godot-engineer: an event such as `dew_given` with a `data.source` (for example `"match"` or `"special"`). It changes no rule. Ask the producer to route it.

## 4. The visual reading of "specials appear at the box they merge into" (owner note 2, reading a)

Likely meaning: the matched pieces slide together into the cell where the special appears, then the special shows there. This is animation only and does not move the special. Where the special appears is still decided by the rules (IR-40) until the owner answers OQ-201. If she says she meant a rule change, this note will be updated.

Build it so the converging target is read from the `special_created` event's cell, not hard-coded. Then a later rule change (OQ-200 / OQ-201) needs no animation change.
