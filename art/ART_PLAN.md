# Zodiac Forest: art plan (board and heroes)

Last updated 5 Dec 2026 (evening: look and feel, Starter without training, colourless specials). Repo copy of two claude.ai artifacts: the doc "Zodiac Forest — Art sourcing plan, levels 1–15" and the deck "Zodiac Forest — Hero art plan with Scenario". The GDD's "Art & audio direction" section still wins if anything here disagrees.

## Change of direction (owner, 13 Dec 2026): read this first

This section replaces anything below that disagrees with it. The sections below are kept for history.

- **Look:** light, bright and cheerful, with simpler, flatter shapes. Out: the deep dusk jewel tones, heavy gloss and realistic rendering (the owner found them "too dark, too thick and solid, too realistic"). The GDD's "Art & audio direction" still describes the old look; the owner updates it.
- **Tool:** Google Gemini on the owner's Google plan (commercial use allowed, owner confirmed 13 Dec). Scenario is paused: GPT Image 2.5 Sunburst cost about 25 credits an image, so a Starter month (1,500 credits) buys about 60 images, not 300.
- **Board (done 13 Dec):** pink peach, golden bell with red tassel, light-blue fan, **green peafowl feather** (replaces the leaf). Light-green checker floor. Specials **without discs** and **with colour**: bright-orange chunky Rocket (no fuse), red Firecracker bundle, white Crane. This reverses the 5 Dec "specials are colourless on a disc" rule. Jade Orb: still the old pearl, to be remade.
- **Make sheets, not single images:** ask Gemini for a 2x2 (or 1x3) sheet of separate items on plain white, and attach an approved image with "in the same style as the attached image". Items drawn together match each other. Claude cuts them apart.
- **Board style prefix** (pieces and specials):
  `2D casual mobile match-3 game icon, bright cheerful cartoon style, clean soft cel shading with two tones per colour and one small white highlight, soft rounded outline a little darker than the fill, simple chunky rounded shapes, bold readable silhouettes, no texture, no heavy gloss, no dark shadows, plain white background, no text, no sparkles`
- **Characters:** the Kancil master (Scenario, 7 Dec) is in the old heavier style, so the cast needs restyling to match the new board; the poses, the design notes and the survey decisions in `art/CHARACTER_BRIEF.md` still stand (round body, rounded ears, no fawn spots, bell). Use the lighter character wording in the handoff.
- **Every image:** check at 48 px on the light-green floor, in colour and in greyscale, before approving.

## Decisions

- **Look and feel (owner, 5 Dec 2026):** 2D with a sense of wonder and innocence, and deeper colours. See "Look and feel" below.
- **One source for everything:** one Scenario setup (same model, same style prefix, same reference images) makes the board (pieces, specials, obstacles), the four heroes and the Proboscis Monkey. Cleanup in Krita.
- **Budget and plan (corrected 5 Dec 2026):** Starter, US$15 a month, bought 5 Dec (1,500 credits, about 300 images). **Starter does not include custom model training; that needs Pro (US$45 a month).** So consistency comes from reference images, not a trained model: pick one of Scenario's ready-made models, keep the same style prefix, and attach 2–3 of our own approved images as style references every time. Try this on the board set first. Only if the style drifts, take one Pro month for training (about US$60 in total, US$15 over the art budget; owner decides). Before paying for Pro, ask Scenario support whether a trained model still works after dropping back to Starter. Images made on the free plan are not for commercial use, so final art is generated only on a paid plan.
- **Animation:** no paid animation. Booster actions and pose changes are still images moved by Godot tweens in `src/presentation/`.
- **Not chosen:** asset packs (none match the theme), a full commission (over budget), SpriteHatch (extra cost, a second style, trains on uploads).
- **Jade Orb look (owner, 5 Dec 2026, option A):** totally different from the colour pieces, never green or any piece colour: a white, pearl or clear crystal gem with rainbow glints, its own gem-cut shape and a slow constant shimmer. Rules unchanged (the GDD already says the Orb has no colour). Chosen because players kept expecting a green Orb to match green pieces (levels 17 and 19).
- **Waiting specials (owner, 5 Dec 2026):** no special "waiting" look. Instead, chained specials fire with quick, punchy juice so the waiting moment is too short to be mistaken for a matchable piece. Code only, no extra art.
- **Specials have no colour (OQ-131, PR #28, 5 Dec 2026):** Rockets, Firecrackers, Cranes and the Orb never match, so each is one image, not a badge over a coloured piece. All four share one "special" look: a cream-pearl disc with a gold rim (as in the grey box), with the object drawn in gold, cream and white. Never fill a special with a piece colour (red, yellow, blue or green), or players will expect it to match.
- **Fallback:** if the look can't be held consistently, first try the Pro month; failing that, commission only the 8 core board images (4 pieces, 4 specials) and keep AI for the rest.

## Look and feel (owner, 5 Dec 2026)

**In one line:** 2D storybook art with a sense of wonder and innocence, in deeper, richer colours.

What the owner's mood board shares:
- **Light:** forests at dusk or night; deep teal and indigo shadows lit by warm amber and gold glows (fireflies, lanterns, soft blurred lights in the background).
- **Characters:** chibi proportions, big glossy eyes with bright highlights, soft painterly shading, soft rim light, fluffy textures, small sparkles. Gentle, happy, curious expressions.
- **Colour:** rich jewel tones (deep emerald, teal, indigo, warm amber, rose) rather than flat bright primaries.
- **Lines:** no heavy black outlines; shapes are defined by light, shading and a soft darker edge.

How it fits Zodiac Forest:
- **Asian forest:** add paper lanterns, bamboo, peach blossom, moss-covered stone, red-lacquer details. Lanterns double as the warm light source.
- **Decay to restoration (the GDD's core visual story):** decayed = cool grey-blue mist, few lights; restored = deep emerald and teal with many warm glows.
- **Board readability comes first:** pieces are simpler than characters. Each keeps a crisp, readable silhouette (a soft darker edge in place of a black outline), deep but clearly different colours, and no background clutter. They must read at 48 px and in greyscale.
- **Backgrounds** can be rich and blurred (bokeh lights work well), but darker and softer behind the board so pieces pop.

**Mood board images are for direction only.** They are other people's art (a published game's key art, stock images, social posts), so they are never uploaded to Scenario as references or training images and never go in the repo. Describe the look in words; our own approved Scenario images become the references.

**GDD needs an owner update:** "Art & audio direction" still says "bright primary colours" and "thick clean outlines". The owner decides the new wording (a draft is in the PR that added this section).

## Scope (confirmed 4 Dec 2026)

### Board, levels 1–15: 22 images, plus a background and the Hoof Tap icon

| First level | Asset | Key in `obstacle_theme.gd` | Images | Notes |
|---|---|---|---|---|
| 1 | Red peach | `R` | 1 | Round silhouette |
| 1 | Yellow bell | `Y` | 1 | Bell silhouette with a clapper |
| 1 | Blue fan | `B` | 1 | Open folding fan |
| 1 | Green peafowl feather | `G` | 1 | One feather with an eyespot, long tapered silhouette (replaces leaf C, owner 13 Dec) |
| 1 | Withered bramble | `OB02` | 3 | One per layer left (3, 2, 1) |
| 1 | Floor tile | floor | 2 | Light and dark, low contrast |
| 2 | Bamboo Rocket | `rocket_row` / `rocket_col` | 1 | Column version = same image turned 90°. Colourless special: cream-pearl disc, gold rim |
| 3 | Firecracker | `firecracker` | 1 | Colourless special: cream-pearl disc, gold rim |
| 4 | Healing dew | `OB04` | 1 | Underlay; tiles edge to edge |
| 5 | Paper Crane | `crane` | 1 | Signature piece (folded). Colourless special: cream-pearl disc, gold rim |
| 5 | Paper Crane, wings open | `crane_fly` | 1 | For the unfold and take-off (flights, Crane bump). Animation key, used by the presentation code later |
| 6 | Jade Orb | `orb` | 1 | No colour: white, pearl or clear crystal with rainbow glints; must never read as a piece colour |
| 7 | Creep moss | `OB03` | 2 | One per layer; piece must show through |
| 10 | Lantern shrine | `OB05` | 2 | Unlit and lit |
| 13 | Petrified pillar | `OB06` | 3 | Cap, middle block, base |
| — | Chapter 1 background | — | 1 | Decayed version only for now |
| 11 | Hoof Tap icon | — | 1 | Button icon |

The mummified creature debuts at level 17, so it comes in Starter month 2 with the other obstacles for levels 16–50.

### Heroes and the Monkey: 5 characters, 34 images

| Character | Poses | Booster action pose | First needed |
|---|---|---|---|
| Kancil | 6 | Hoof Tap | Level 1; booster at 11 |
| Binturong | 6 | Tail Slam | Level 1; booster at 23 |
| Red Panda | 6 | Bamboo Dash | Level 1; booster at 29 |
| Peafowl | 6 | Feather Fan | Level 1; booster at 36 |
| Proboscis Monkey | 6 | none | Level 25 |

**Design notes, prompts and poses for all five characters: `art/CHARACTER_BRIEF.md`.** Each hero carries their board piece (owner, 6 Dec): Kancil the bell (design locked), Binturong the fan, Red Panda the peach, Peafowl the feather (the green piece is a peafowl feather, owner 13 Dec).

**Hero poses (owner, 6 Dec 2026):** idle/talking (the design master itself), ready (playful fight stance, level start), cheer/celebrate (big combo, level won), worried (few moves left), try again (level failed), surprised/amazed (story moments). **Monkey (still to confirm):** idle, lecturing, the level 25 reveal, pointing the way, surprised, approving.

Out of scope here: the Nian, its two forces, the Rat statue and the story posters.

## Format for every image

Transparent PNG, drawn at 256 × 256 px for board images and checked at 48 px. Warm key light from the top left, cool teal-blue shadow side. No heavy black outline: a soft darker edge keeps each silhouette crisp, the same treatment on board and heroes. Each piece identifiable in greyscale by shape alone (colour-blind players).

## Code changes needed before final art (presentation only, `src/theme/`)

Built on branch `art/theme-art-slots`; once merged, the key names are listed at the top of `src/theme/obstacle_theme.gd`.

`obstacle_theme.gd` maps one key to one image, with no colour or hp in the key. Fix before dropping art in:

1. **Specials lose their colour.** Done in PR #20, then simplified in PR #28: specials have no colour, so each special is one image (`rocket_row`, `firecracker`, `crane`, `orb`).
2. **Layered obstacles lose their damage state.** Look up `OB02_3`, `OB02_2`, `OB02_1` first, then fall back to `OB02`.
3. **The pillar would stretch.** Build it from cap, middle and base images, one block per hp left.
4. **The shrine's needed colours must stay visible.** Keep the code-drawn colour row on top of the shrine image.

Also: the rocket column = row image turned 90° in code, and `draw_floor` needs a texture lookup.

## Scenario pipeline

1. **Pick one model.** In Scenario, try 2–3 of the ready-made models with the style prefix on one piece (the peach) and Kancil. Keep the one that best fits "Look and feel". Use only that model from then on.
2. **Make the first references.** Generate the 4 pieces, the Crane and the pearl Orb. Approve 2–3 that look most like the target; these become the style references. Only images we generated or drew; never the mood board images.
3. **Check consistency** (the Starter test): generate the rest of the board set with the same model, prefix and references. If the pieces look like one set at 48 px, stay on Starter. If they drift, the owner decides on one Pro month to train a model.
4. **Generate** each asset with the style prefix plus its subject line and the references; 6–8 tries, keep the best. Heroes also use their locked design as a reference.
5. **Clean up** in Krita: remove background, even the outline, centre on the canvas, export transparent PNG.
6. **Into Godot:** add the key to `TEXTURES` (board) or the hero sprite; press F5 in the grey box; check at phone size and in greyscale. Log it in `ASSET_LOG.md`.

**Style prefix:**

```
2D storybook game art, chibi style, sense of wonder and innocence, soft painterly shading, rich deep jewel colours, warm golden key light from top left, cool teal shadows, soft rim light, gentle glow and tiny sparkles, no black outline, crisp readable silhouette, centred single object, plain white background, Asian forest at dusk with paper lanterns
```

**Board subject lines:**

| Key | Subject line |
|---|---|
| `R` | a plump deep-red peach with one small leaf, round silhouette, soft blush highlight |
| `Y` | a warm golden temple bell with a small tassel, bell silhouette |
| `B` | an open deep sapphire-blue paper folding fan with bamboo ribs, wide fan silhouette |
| `G` | a single green peafowl feather, deep emerald and teal barbs, one round eyespot near the tip in gold and sapphire, long tapered silhouette, soft sheen |
| `OB02` | a tangle of withered grey-brown thorny bramble filling a square tile (then 2 thinner versions) |
| `OB03` | a blob of purple-grey creeping moss with small sleepy eyes, translucent centre |
| `OB04` | a soft sheen of glowing dew droplets on a square tile, mostly transparent, seamless edges |
| `OB05` | a small carved stone lantern shrine, unlit (then the same shrine glowing warm gold) |
| `OB06` | a petrified jade-grey stone pillar segment with carved bands (cap, middle and base) |
| `rocket_row` | a small horizontal cream-and-gold bamboo rocket with a spark at one end, on a round cream-pearl disc with a gold rim, no red, yellow, blue or green fill |
| `firecracker` | a small cream paper firecracker with gold trim and a lit fuse, on a round cream-pearl disc with a gold rim, no red, yellow, blue or green fill |
| `crane` | a white origami paper crane with a faint gold edge, wings folded, on a round cream-pearl disc with a gold rim |
| `orb` | a faceted white crystal gem with pearly rainbow glints, colourless, gem-cut silhouette, soft sparkle, on a round cream-pearl disc with a gold rim (no green) |
| `crane_fly` | the same white origami paper crane, wings fully open mid take-off, faint gold edge |
| floor | a flat square forest-floor tile, dark mossy teal-green, very low detail, low contrast |

## Timeline and cost

| When | Plan | What gets made | Cost |
|---|---|---|---|
| Starter month 1 (from 5 Dec) | Starter | Pick the model; first references; the Starter consistency test; board for levels 1–15; Chapter 1 background; Kancil and Hoof Tap | US$15 (paid) |
| Starter month 2 | Starter | Binturong, the Monkey; obstacles for levels 16–50 | US$15 |
| Starter month 3 (by week 14, art lock) | Starter | Red Panda, Peafowl; other backgrounds; two posters | US$15 |

The only art deadline is art lock in week 14. Testers now play after levels 1–50 and the art are in (owner, 4 Dec), so there is no week-9 art gate.

Only if the Starter test fails: one Pro month (US$45, 5,000 credits) replaces Starter months 2 and 3. It covers the training and the rest of the art, so about US$60 in total (owner decides).

If a week slips, cut from the list, don't move the date. Peafowl's booster arrives last (level 36), so Peafowl is the first to slip.

## Free off-board sources

| Need | Source | Licence |
|---|---|---|
| Particles (sparkles, glow) | Kenney Particle Pack (kenney.nl) | CC0 |
| Smoke puffs | Kenney Smoke Particles | CC0 |
| Sound effects | Freesound, filtered to CC0 and CC BY (never NC) | CC0 / CC BY (credit the author) |
| Retro effects | jsfxr | Made by us |

Sounds the Crane bump needs (GDD › Combos, IR-96): a wooden tick or paper flutter per knock, rising in pitch along the line, then the usual take-off. Record or pick these with the other Crane sounds.

## Licence checklist (every asset)

- [ ] Commercial use allowed
- [ ] Changes allowed
- [ ] No NC or ND terms
- [ ] Credit requirement noted word for word
- [ ] AI art: generated on a paid Scenario plan; references and any training images are only our own images (never the mood board)
- [ ] Licence page saved in `docs/licences/` (owner adds it; agents can't write in `docs/`)
- [ ] Row added to `ASSET_LOG.md`
