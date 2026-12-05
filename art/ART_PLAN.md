# Zodiac Forest: art plan (board and heroes)

Last updated 5 Dec 2026. Repo copy of two claude.ai artifacts: the doc "Zodiac Forest — Art sourcing plan, levels 1–15" and the deck "Zodiac Forest — Hero art plan with Scenario". The GDD's "Art & audio direction" section still wins if anything here disagrees.

## Decisions

- **One source for everything:** a single Scenario style model makes the board (pieces, specials, obstacles), the four heroes and the Proboscis Monkey. Cleanup in Krita.
- **Budget:** Scenario free plan for exploring and training samples; then Starter, US$15 a month, paid month by month for about three months (US$45, already in the GDD budget). Final art is generated only while subscribed (commercial use is on the paid plan).
- **Animation:** no paid animation. Booster actions and pose changes are still images moved by Godot tweens in `src/presentation/`.
- **Not chosen:** asset packs (none match the theme), a full commission (over budget), SpriteHatch (extra cost, a second style, trains on uploads).
- **Jade Orb look (owner, 5 Dec 2026, option A):** totally different from the colour pieces, never green or any piece colour: a white, pearl or clear crystal gem with rainbow glints, its own gem-cut shape and a slow constant shimmer. Rules unchanged (the GDD already says the Orb has no colour). Chosen because players kept expecting a green Orb to match green pieces (levels 17 and 19).
- **Waiting specials:** a special that is set off and waiting to fire is off the board (IR-41), so it must not look matchable. Done in code, no extra art: lift it above the board with a shadow under it and fade its colour slightly, as well as the glow.
- **Fallback:** if the style model can't hold a consistent look after about a week, commission only the 8 core board images (4 pieces, 4 special badges) and keep AI for the rest.

## Scope (confirmed 4 Dec 2026)

### Board, levels 1–15: 22 images, plus a background and the Hoof Tap icon

| First level | Asset | Key in `obstacle_theme.gd` | Images | Notes |
|---|---|---|---|---|
| 1 | Red peach | `R` | 1 | Round silhouette |
| 1 | Yellow bell | `Y` | 1 | Bell silhouette with a clapper |
| 1 | Blue fan | `B` | 1 | Open folding fan |
| 1 | Green leaf | `G` | 1 | Pointed leaf, one curl |
| 1 | Withered bramble | `OB02` | 3 | One per layer left (3, 2, 1) |
| 1 | Floor tile | floor | 2 | Light and dark, low contrast |
| 2 | Bamboo Rocket badge | `rocket_row` / `rocket_col` | 1 | Column version = same image turned 90° |
| 3 | Firecracker badge | `firecracker` | 1 | |
| 4 | Healing dew | `OB04` | 1 | Underlay; tiles edge to edge |
| 5 | Paper Crane badge | `crane` | 1 | Signature piece (folded) |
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

**Proposed poses (still to confirm):** idle/talking, ready (level start), cheer (big combo), worried (few moves left), try again (level failed), celebrate (level won). Monkey: idle, lecturing, the level 25 reveal, pointing the way, surprised, approving.

Out of scope here: the Nian, its two forces, the Rat statue and the story posters.

## Format for every image

Transparent PNG, drawn at 256 × 256 px for board images and checked at 48 px. Light from the top left. Thick, clean outline, the same weight on board and heroes. Each piece identifiable in greyscale by shape alone (colour-blind players).

## Code changes needed before final art (presentation only, `src/theme/`)

Built on branch `art/theme-art-slots`; once merged, the key names are listed at the top of `src/theme/obstacle_theme.gd`.

`obstacle_theme.gd` maps one key to one image, with no colour or hp in the key. Fix before dropping art in:

1. **Specials lose their colour.** Draw the coloured plain piece first, then the special's badge on top (4 badge images instead of 13).
2. **Layered obstacles lose their damage state.** Look up `OB02_3`, `OB02_2`, `OB02_1` first, then fall back to `OB02`.
3. **The pillar would stretch.** Build it from cap, middle and base images, one block per hp left.
4. **The shrine's needed colours must stay visible.** Keep the code-drawn colour row on top of the shrine image.

Also: the rocket column = row image turned 90° in code, and `draw_floor` needs a texture lookup.

## Scenario pipeline

1. **Explore** on the free plan: Kancil, one piece, one obstacle.
2. **Samples:** approve 20–30 images that share outline, light and palette, hero poses included. Only images we generated or drew.
3. **Train** one style model when Starter starts.
4. **Generate** each asset with the style prefix plus its subject line; 6–8 tries, keep the best. Heroes use the locked design as reference.
5. **Clean up** in Krita: remove background, even the outline, centre on the canvas, export transparent PNG.
6. **Into Godot:** add the key to `TEXTURES` (board) or the hero sprite; press F5 in the grey box; check at phone size and in greyscale. Log it in `ASSET_LOG.md`.

**Style prefix:**

```
match-3 game icon, 2D chibi style, thick clean dark outline, bright primary colours, soft cel shading, light from top left, centred single object, plain white background, Asian forest festival theme
```

**Board subject lines:**

| Key | Subject line |
|---|---|
| `R` | a plump red peach with one small green leaf, round silhouette |
| `Y` | a golden temple bell with a red tassel, bell silhouette |
| `B` | an open blue paper folding fan with bamboo ribs, wide fan silhouette |
| `G` | a single bright green leaf with a curled tip, pointed silhouette |
| `OB02` | a tangle of withered grey-brown thorny bramble filling a square tile (then 2 thinner versions) |
| `OB03` | a blob of purple-grey creeping moss with small sleepy eyes, translucent centre |
| `OB04` | a soft sheen of glowing dew droplets on a square tile, mostly transparent, seamless edges |
| `OB05` | a small carved stone lantern shrine, unlit (then the same shrine glowing warm gold) |
| `OB06` | a petrified jade-grey stone pillar segment with carved bands (cap, middle and base) |
| `rocket_row` | a small horizontal green bamboo rocket with a spark at one end, badge style |
| `firecracker` | a small red paper firecracker with gold trim and a lit fuse, badge style |
| `crane` | a white origami paper crane with a faint gold edge, wings spread, badge style |
| `orb` | a faceted white crystal gem with pearly rainbow glints, colourless, gem-cut silhouette, soft sparkle (no green) |
| `crane_fly` | the same white origami paper crane, wings fully open mid take-off, faint gold edge |
| floor | a flat square forest-floor tile, muted moss green, very low detail |

## Timeline and cost

| When | Plan | What gets made | Cost |
|---|---|---|---|
| Now | Free | Exploring the look; training samples | US$0 |
| Starter month 1 | Starter | Style model; board for levels 1–15; Chapter 1 background; Kancil and Hoof Tap | US$15 |
| Starter month 2 | Starter | Binturong, the Monkey; obstacles for levels 16–50 | US$15 |
| Starter month 3 (by week 14, art lock) | Starter | Red Panda, Peafowl; other backgrounds; two posters | US$15 |

The only art deadline is art lock in week 14. Testers now play after levels 1–50 and the art are in (owner, 4 Dec), so there is no week-9 art gate.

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
- [ ] AI art: generated on a paid Scenario plan, from a model trained only on our own samples
- [ ] Licence page saved in `docs/licences/` (owner adds it; agents can't write in `docs/`)
- [ ] Row added to `ASSET_LOG.md`
