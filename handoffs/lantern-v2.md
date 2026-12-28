# Lantern v2: pictures and float-away (crew note)

> **Superseded on 28 Dec 2026** by `handoffs/final-visuals-test-2026-12-28.md` (three pictures, bigger, no `torn`). Kept for history; do not build from this note.

Written by Claude (art). Owner decisions are in the DECISION_LOG row of 27 Dec 2026. This is presentation only: the paper-screen lantern rules (OB08, GDD rows 84 and 436) do not change.

## What changed
- 16 new pictures replace the old lantern pictures: `assets/board/obstacle_ob08_<colour>_<stage>.png`, colours `r`, `b`, `g`, `y`, stages `closed`, `torn`, `open`, and the new `lit`. 256 x 256, transparent.
- The tassel is gone. The lantern is about 30% wider than before and fills its cell. The candle is bigger.
- All four stages of one colour share the same canvas and position, so swapping pictures does not move the lantern.
- `lit` has a soft glow halo. It reaches the edge of the 256 canvas, so do not crop it tight.

## Which picture shows when
Each picture means "how many hits the lantern still needs". A hit is a screen hit (any adjacent match or special) or, once the screen is off, a match of the lantern's colour.

| Hits still needed | File stage | Look |
|---|---|---|
| 3 | `closed` | grey with colour patches |
| 2 | `torn` | waking, about half colour |
| 1 | `open` | full colour, unlit; waiting for a match of its colour |
| 0 | `lit` | glowing, candle burning; floats away |

A lantern with 1 screen hp needs 2 hits (the screen hit, then the colour match), so it starts on `torn`. A lantern with 2 screen hp starts on `closed`. A colour match that takes the last screen hit also lights it in the same move (row 84): skip straight to `lit`.
Only level 40 has lanterns with hp 3 (two of them). They need 4 hits: start on `closed`, then a 50 % cross-fade of `closed` into `torn`, then `torn`, then `open`.

## Transitions
- Use the 0.12 s cross-fade for the hit steps (the P3 obstacle cross-fade).
- When a lantern is lit: cross-fade `open` to `lit` over 0.12 s, then float it up about one cell and fade it out over about 0.4 s. This is outside the 0.4 s chain-step limit like the booster icon pop, and the whole move still stays within 3 s. The cell fills by falling as today. The lantern rule (lit = removed) is unchanged; only its picture floats.
- Do not let the floating picture block input or the next cascade step.

## Tests to add
- The 16 files exist and are the same size.
- Stage choice: hits still needed 3, 2, 1, 0 select `closed`, `torn`, `open`, `lit`; hp 3 shows the cross-fade.
- A lantern's picture never changes the lantern's cell size or position.

## Story line for level 10 (Binturong or whoever speaks the first lantern scene)
"The creep has drained the colour from these lanterns. Clear it, then light each one with its own colour." Owner approved the wording on 27 Dec 2026. Put it where the level 10 hint or scene is written; tell Claude if it does not fit the banner.

## Tutorial prompt wording
If a tutorial prompt for level 10 says "tear" or "open the screen", change it to "bring the colour back" (same meaning, no rule change). Send the old and new text to Claude to log.
