# Crew task: show the new bramble and moss art (13 Dec 2026)

Images are already in `assets/board/` (logged in `ASSET_LOG.md`). They do nothing until the theme knows their keys. Work in the usual crew order: test-engineer first, then godot-engineer, then the test-engineer runs the full suite.

## 1. Add six keys to `TEXTURES` in `src/theme/obstacle_theme.gd`

```
"OB02_3": "res://assets/board/obstacle_ob02_3.png",
"OB02_2": "res://assets/board/obstacle_ob02_2.png",
"OB02_1": "res://assets/board/obstacle_ob02_1.png",
"OB03_3": "res://assets/board/overlay_ob03_3.png",
"OB03_2": "res://assets/board/overlay_ob03_2.png",
"OB03_1": "res://assets/board/overlay_ob03_1.png",
```

Bramble (OB02) is a content obstacle: `draw_content` already looks up `OB02_<hp>`, so it needs nothing else. Bramble tiles are drawn at the full cell size (not scaled by `ART_SCALE`).

## 2. Moss needs a see-through wash drawn in code (OB03)

Moss is an overlay: the piece under it must stay visible but look locked. The frame image alone looks like a picture frame, so `draw_overlay` must draw a wash first when `OB03` has art, then the frame image on top.

- Wash colour: `Color(0.69, 0.67, 0.80)`, a rounded rectangle inset about 12% from the cell edges (the empty middle of the frame).
- Alpha by layers left: 3 layers 0.62, 2 layers 0.42, 1 layer 0.22.
- Keep the existing placeholder behaviour when there is no image for the key.

Check: 48 px, colour and greyscale, a cluster of moss cells over different pieces. The piece colour must still be readable at 3 layers.

## 3. Tests

Update the tests that assume `OB02` and `OB03` use placeholders (`tests/greybox/test_obstacle_theme.gd`, `test_theme_art_slots.gd`, `test_board_art.gd`). Add a test for the moss wash alpha by hp.

## 4. Pillar and shrine keys (added 13 Dec, same branch of work)

Add to `TEXTURES`:

```
"OB06_cap": "res://assets/board/obstacle_ob06_cap.png",
"OB06_mid": "res://assets/board/obstacle_ob06_mid.png",
"OB06_base": "res://assets/board/obstacle_ob06_base.png",
"OB05": "res://assets/board/obstacle_ob05.png",
```

- Pillar: `pillar_plan` already stacks cap, mids and base and turns them for a wide pillar, so no drawing change is needed. The three images are flat, equal-width squares made to stack; they were checked at 4, 3, 2 and 1 blocks and sideways. They fill the whole block edge to edge, with no floor showing.
- Shrine: the image is the unlit lantern shrine on a square canvas, with the lantern centred. `draw_shrine_needs` already draws the needs row (colours with counts, or one flame per hp) over the bottom third; check that it stays readable over the lantern's base.
- The lit shrine is saved in `art/source/board/gemini_2026-12-13/` (`shrine_lit_256.png`) and is not wired in. It needs a decision on when a shrine counts as lit; do not add a key for it yet.
- Tests: update the tests that assume `OB05` and `OB06` use placeholders, and add a test that a 3-block pillar picks cap, mid and base.

## 5. Mummified creature keys (added 15 Dec)

Add to `TEXTURES`:

```
"OB07_3": "res://assets/board/obstacle_ob07_3.png",
"OB07_2": "res://assets/board/obstacle_ob07_2.png",
"OB07_1": "res://assets/board/obstacle_ob07_1.png",
```

- These are the pangolin, fully wrapped (3 layers), loosening (2 layers) and almost free (1 layer). Same scale, square 256 px canvas; the 2-layer image has ribbons that reach near the cell edge.
- All three layer images exist, so no fallback is needed. The 1-layer image shows the head, shoulders and paws out; it is still a board piece, not the freed pose.
- `pangolin_ball.png` and `pangolin_freed.png` are saved but have no key; see `handoffs/crew-task-pangolin-roller.md`.
- Tests: update the tests that assume `OB07` uses a placeholder.

## 6. Underlay keys: dew and goo (added 15 Dec)

Add to `TEXTURES`:

```
"OB04": "res://assets/board/underlay_ob04.png",
"OB10": "res://assets/board/underlay_ob10.png",
```

- `draw_underlay` draws these under the piece, filling the cell (the art is 97% of the cell with wavy edges, so neighbours show a thin floor gap; that is intended).
- `underlay_ob10_thin.png` is a spare for a 2-hit goo and has no key. If it is ever used, name the key `"OB10_1"` and make the full image `"OB10_2"`.
- Check: a moss cell over a goo cell on a real board. Both are purple and may blur together. If they do, change the moss wash colour in `draw_overlay`; do not redraw the goo.
- Tests: update the tests that assume `OB04` and `OB10` use placeholders.

## 7. Paper-screen lantern keys (added 15 Dec)

Add to `TEXTURES`:

```
"OB08_closed": "res://assets/board/obstacle_ob08_closed.png",
"OB08_torn": "res://assets/board/obstacle_ob08_torn.png",
"OB08_open": "res://assets/board/obstacle_ob08_open.png",
```

- The lantern is a content obstacle (no piece in its cell) with a screen of `hp` 1 to 3 and a colour. The images are named by how they look, not by hp, because the open cage is the state after the screen is gone and before an adjacent match of its colour lights it.
- Proposed mapping (the rules-keeper or crew may change it): screen hp 2 or 3 = `closed`; screen hp 1 = `torn`; screen gone, not yet lit = `open`. A lit lantern is removed from the board.
- The art has no colour. Draw a clear coloured marker (a dot or ring in the lantern's colour, like the shrine needs row) on all three looks. The red trim on the closed and torn images could be mistaken for a red piece, so do not rely on it. Check at 48 px with all four colours.
- The art is 174 by 240 px inside the 256 px canvas (taller than wide); keep the marker clear of the lantern's top and bottom bands.
- Spares not wired in: a square Japanese lantern sheet and a wooden screen-door sheet, saved in `art/source/board/gemini_2026-12-15/` for later challenges.
- Tests: update the tests that assume `OB08` uses a placeholder.

## 8. Hatchling, soul fragment and frozen idol keys (added 15 Dec)

Add to `TEXTURES`:

```
"OB11": "res://assets/board/obstacle_ob11.png",
"OB12_2": "res://assets/board/obstacle_ob12_2.png",
"OB12_1": "res://assets/board/obstacle_ob12_1.png",
"FRAGMENT": "res://assets/board/item_soul_fragment.png",
```

- **Hatchling (OB11):** the drop item image (a chick in a cracked egg). It fills about 86% of the cell, like a piece.
- **Frozen idol (OB12):** 2 hits. `OB12_2` is intact, `OB12_1` is cracked. It fills about 94% of the cell, like the other content obstacles.
- **Soul fragment:** a hot-pink lotus bud. `FRAGMENT` is a new key name; the crew can pick another, but it must be used for both ways a fragment appears (a drop item from level 38, and inside a cocoon from levels 26 to 33, where it could also show over the pangolin or other cocoon art). One image serves every guardian for now.
- **Shine:** the fragment is the most important item on the board, so it must stand out. Draw a soft pink-white glow behind it and a slow shimmer or pulse in code. The glow is not in the art on purpose, because a painted glow turns muddy when shrunk to 48 px. Do not use pink for any piece or overlay.
- **Check:** at 48 px, colour and greyscale, with all four piece colours around it. The hot pink must stay clearly different from the red peach.
- Tests: update the tests that assume `OB11` and `OB12` use placeholders, and add a test for the `FRAGMENT` key.

## 9. Booster button icons (added 15 Dec)

Four icons, each a gold-ringed round button, 256 px, in the new `assets/ui/` folder:

```
"booster_hoof_tap": "res://assets/ui/booster_hoof_tap.png",
"booster_tail_slam": "res://assets/ui/booster_tail_slam.png",
"booster_peach_toss": "res://assets/ui/booster_peach_toss.png",
"booster_feather_fan": "res://assets/ui/booster_feather_fan.png",
```

- Today only Hoof Tap has a code-drawn placeholder icon (`HOOF_SVG` in `src/theme/obstacle_theme.gd`); the other buttons are text. The keys can go in `TEXTURES` or in a UI theme file, whichever the crew prefers, as long as a button with no image keeps its placeholder.
- The ring is part of the image, so draw the icon at the button size without adding another frame. Keep a text label (hero name and cost) next to or under it; the icons alone do not say which hero or what it costs.
- Checked at 64 px and 48 px, colour and greyscale. The peach icon reads clearly at 48 px (the earlier bamboo icon was the faintest); do not shrink any of them below 48 px.
- The four are Hoof Tap (Kancil), Tail Slam (Binturong), Peach Toss (Red Panda, called Bamboo Dash until 16 Dec) and Feather Fan (Peafowl). Pre-level boosters (Rocket, Crane, Firecracker) are not in this set.
- Tests: update any test that assumes the hero booster buttons have no images, and add one that checks each key loads.

## 10. Zodiac guardian art (added 16 Dec)

36 images, 512 x 512 px transparent PNG, in the new `assets/guardians/` folder: 12 guardians x 3 states. Names are `guardian_<animal>_<state>.png`, with animal in `rat ox tiger rabbit dragon snake horse goat monkey rooster dog pig` and state in `restored statue cracked`.

There is no guardian view in the game yet, so nothing needs wiring today. When a view is built, suggested keys (crew can rename):

```
"GUARDIAN_rat_statue": "res://assets/guardians/guardian_rat_statue.png",
"GUARDIAN_rat_cracked": "res://assets/guardians/guardian_rat_cracked.png",
"GUARDIAN_rat_restored": "res://assets/guardians/guardian_rat_restored.png",
```

Same pattern for the other 11 animals.

- **States:** `statue` is the cursed look (carved stone, moss, blank eyes). `cracked` is the reveal stage (gold cracks, glowing eyes and medallion): per the GDD the Rat fragment freed at 26 begins to glow at 30, and at 50 the statue cracks and the Rat wakes (`restored`). The other 11 restored images are post-MVP; their statues are for the level 25 poster (compose the twelve in Krita, as AI miscounts).
- **MVP:** only the Rat needs all three. Wire the other 11 only when their guardian view exists.
- **Placement:** every image is fitted to the same box with the feet on one baseline, about 3.5% above the bottom edge, and centred sideways. Statues stand on a stone base, so a statue is a little wider at the feet than the restored image. If a cross-fade between states shifts the character, line them up by the baseline, not by the image centre.
- **Look:** each guardian has its own robe colour and a gentle tool, not a weapon. The jade medallion and gold trim are shared. Rat: sky-blue robe, bronze chisel. Ox: forest green, iron hoe. Tiger: vermilion, festival drum. Rabbit: bright pink, pestle. Dragon: imperial yellow with red cape, flaming pearl. Snake: lime green, scroll and brush. Horse: teal, red banner. Goat: ivory with red trim, crook and bell. Monkey: royal blue, slingshot. Rooster: tangerine, gong. Dog: copper brown, rope and hook. Pig: marigold, ladle and wok.
- **Checks:** tested at 64 px in colour and greyscale on the board floor colour. The twelve restored guardians are easy to tell apart. The statues look alike by design (all grey stone) and are told apart by silhouette and prop. Goat (ivory on white fur) and Dog (brown on tan fur) have the lowest colour contrast; they are story-only. The Rabbit's pink is a soft rose; the soul fragment is hot pink with a white glow, so keep the glow on the fragment and do not tint a guardian pink.
- **Not used:** the plain unrobed poses on each sheet (`art/source/guardians/gemini_2026-12-16/`) are kept for a possible second game and are not part of this task.
- Tests: add one that checks each key loads once the view exists. Nothing to change in current tests.

## 11. Hero pose art (added 16 Dec)

24 images, 512 x 512 px transparent PNG, in `assets/heroes/`: 4 heroes x 6 poses. Names are `<hero>_<pose>.png`, with hero in `kancil binturong red_panda peafowl` and pose in `ready cheer worried try_again surprised booster`. Suggested keys (crew can rename):

```
"HERO_kancil_ready": "res://assets/heroes/kancil_ready.png",
"HERO_kancil_cheer": "res://assets/heroes/kancil_cheer.png",
"HERO_kancil_worried": "res://assets/heroes/kancil_worried.png",
"HERO_kancil_try_again": "res://assets/heroes/kancil_try_again.png",
"HERO_kancil_surprised": "res://assets/heroes/kancil_surprised.png",
"HERO_kancil_booster": "res://assets/heroes/kancil_booster.png",
```

Same pattern for the other three heroes. Nothing needs wiring today; there is no hero view that swaps poses yet.

- **When to show a pose:** `ready` on the board, `cheer` on a good cascade or a win, `worried` when moves are low, `try_again` on a failed level, `surprised` on a surprise event, `booster` while the hero's booster plays. Those moments are suggestions; the owner can change them.
- **Boosters:** Kancil Hoof Tap (hoof raised, about to stamp), Binturong Tail Slam (tail overhead), Red Panda Peach Toss (peach raised, about to throw) and Peafowl Feather Fan (tail fanned). The Red Panda's booster was Bamboo Dash until 16 Dec. The booster is now called Peach Toss in the GDD, and its icon is `assets/ui/booster_peach_toss.png` (key `booster_peach_toss`, section 9). The old `assets/ui/booster_bamboo_dash.png` is no longer used and can be deleted.
- **Placement:** every pose of a hero uses one scale, with the feet on one baseline about 3.5% above the bottom edge, centred sideways. Line poses up by the baseline, not by the image centre, so a swap does not jump. The booster poses are wider or taller (the Binturong's tail, the Peafowl's fan), so they are a little smaller than the other five. Kancil's booster pose is about 12% smaller in the head.
- **Idle:** each hero also has `<hero>_idle.png` (the chibi design master, same size and baseline), with keys `HERO_<hero>_idle`. `assets/heroes/kancil_idle.png` was replaced on 17 Dec by the chibi Kancil, so any existing use of it now shows the new image; the file name and size (512 x 512) are the same. Run the tests, and look at where it is shown, before merging. The Peafowl idle is mirrored to face right like its poses.
- **Look:** chibi style with a dark outline. Peafowl (green on the light-green floor) has the lowest contrast; check it on a real board.
- Tests: add one that checks each key loads once the view exists. Nothing to change in current tests.

## 12. Level backgrounds (added 17 Dec)

Ten tall pictures, 1080 x 1920 (9:16, made for phones), in `assets/backgrounds/`: a **restored** and a **decayed** (cursed) version for each place. Suggested keys: `BG_<range>_<state>`, for example `BG_01_10_restored`.

| Levels (a proposal) | Place | Files |
|---|---|---|
| 1 to 10 | The four friends' home forest clearing | `bg_01_10_restored.jpg`, `bg_01_10_decayed.jpg` |
| 11 to 20 | River crossing and stone temple road | `bg_11_20_restored.jpg`, `bg_11_20_decayed.jpg` |
| 21 to 30 | The humble Jade Temple courtyard | `bg_21_30_restored.jpg`, `bg_21_30_decayed.jpg` |
| 31 to 40 | Bamboo grove | `bg_31_40_restored.jpg`, `bg_31_40_decayed.jpg` |
| 41 to 50 | Peach-blossom glade around the Rat's shrine | `bg_41_50_restored.jpg`, `bg_41_50_decayed.jpg` |

- **Which one shows when** (restored or decayed, and when it changes) is a design decision that is not made here. Each pair has the same layout, so a switch or fade between them lines up.
- **Safe areas:** the middle of every picture is kept calm and low contrast on purpose, because the board sits over it. The owner expects the board near the middle or covering most of the screen, so only the top and bottom strips (and thin side strips) will show. Keep the top bar and bottom buttons light: the lanterns, roofs and branches are in the top strip, and the water, rocks and path are in the bottom strip.
- **Scaling:** the pictures are exactly 9:16. For other screen shapes, scale to cover and crop the sides, and keep the top and bottom strips. The levels 1 to 50 ranges are a proposal and may move.
- The background mock-ups drew the board tiles about 85% opaque, so the picture showed faintly through. If the real tiles are fully opaque, the board hides a little more.
- Tests: add one that checks each key loads once the view exists. Nothing to change in current tests.

## 13. Proboscis Monkey (the Jade Temple guide) (added 17 Dec)

Six poses in `assets/npcs/`, each 512 x 512 with a transparent background: `mentor_monkey_idle.png`, `mentor_monkey_lecturing.png`, `mentor_monkey_reveal.png`, `mentor_monkey_pointing.png`, `mentor_monkey_surprised.png`, `mentor_monkey_approving.png`. Suggested keys: `MENTOR_MONKEY_<pose>`.

- **He is not one of the 12 zodiac guardians** (those are `assets/guardians/guardian_monkey_*`, a different, younger Monkey). He gives the reveal at level 25 (the `reveal` pose) and joins as guide at level 30. The folder name `npcs` is new and can be renamed if you prefer.
- **Style:** the taller standard painting style, not the chibi style of the heroes. He faces right in every pose.
- **Placement:** the same canvas and feet baseline as the heroes (feet at y = 494 of 512, centred sideways), so line poses up by the baseline. All five poses use one scale. The reveal pose is the widest (arms out); the surprised pose is stepping back.
- Tests: add one that checks each key loads once the view exists. Nothing to change in current tests.

## 14. Sleeping pangolin for the intro comic (added 17 Dec)

One picture, `assets/story/sleeping_pangolin.png`, 512 x 512 with a transparent background. Suggested key: `STORY_SLEEPING_PANGOLIN`. The folder name `story` is new and can be renamed if you prefer.

- It is the same pangolin as the board art (not a hedgehog): a baby curled in a ball, wrapped in grey bandages with purple creep goo, eyes closed. It is the creature the player frees in the story.
- Same canvas as the other characters (feet baseline y = 494). It is meant for the intro comic, built later from the decayed 1 to 10 background and the hero pictures, so nothing needs to load it yet.
- Tests: add one that checks the key loads once the view exists. Nothing to change in current tests.

## 15. Creep Wraith (added 18 Dec)

One picture, `assets/villains/creep_wraith.png`, 512 x 512 with a transparent background. Suggested key: `VILLAIN_CREEP_WRAITH`. The folder name `villains` is new and can be renamed if you prefer; the Stone Golem and the Nian would go in it too.

- He is the first villain, first needed at level 15 and again at levels 20 and 35. He floats, so there is no ground shadow in the picture.
- Same canvas as the other characters (the lowest point of the smoke tail sits at y = 494). The picture is tall and narrow, so he fills less of the width than the heroes do.
- Colours: indigo, violet and ash with purple goo, no warm colours. The bandages are cream and tan on purpose.
- Tests: add one that checks the key loads once the view exists. Nothing to change in current tests.

## 16. Stone Golem (added 18 Dec)

One picture, `assets/villains/stone_golem.png`, 512 x 512 with a transparent background. Suggested key: `VILLAIN_STONE_GOLEM`. It goes in the same `villains` folder as the Creep Wraith (section 15).

- The second villain, first needed at level 40 and again at 45. It stands on the ground, so the feet sit on the baseline (y = 494 of 512) and there is no shadow in the picture.
- Same chibi style as the Creep Wraith: thin dark outline, big round glowing violet eyes, a pout. Grey-blue slate with violet as the only glow (eyes and chest cracks); no moss, because moss is the friendly obstacle on the board.
- Tests: add one that checks the key loads once the view exists. Nothing to change in current tests.

## 17. UI kit (added 19 Dec)

18 blank pieces in `assets/ui/kit/` (PNG, transparent background, each trimmed to its edges, about 300 to 530 px wide so they stay sharp on phones; scale them down). **No text is baked in**: all words are added in Godot. Suggested keys: `UI_<name>`, for example `UI_BTN_RED`. The style is locked: rose red and gold (decision row, 19 Dec). Tested on a 1080 x 1920 mock-up with a 9 x 9 board.

| File | Use | Stretch (9-slice margin, in pixels of the picture) |
|---|---|---|
| `ui_panel.png` (530 x 425) | Pop-up panel, story panel, long dialogue box | Yes, about 100 on every side (the gold corners stay fixed) |
| `ui_plate.png` (511 x 304) | Small plain plates: level, moves, goal counts, toast | Yes, about 90 |
| `ui_btn_red.png` (520 x 305) | Main button; also the four hero booster buttons | Yes, about 110 (the thick bottom edge is part of it) |
| `ui_btn_red_pressed.png` | Pressed look of the main button | Same margins; it is a little shorter, so align it at the top |
| `ui_btn_red_disabled.png` | Greyed look (locked booster, cannot afford) | Same margins as `ui_btn_red.png` |
| `ui_btn_cream.png` (511 x 271) | Second button style (Decline, Check again) | Yes, about 100 |
| `ui_btn_cream_pressed.png` | Pressed look of the cream button | Same margins; align at the top |
| `ui_badge.png` (523 x 266) | Price badge under a booster button (coin and number go on it) | Stretch sideways only: about 130 at each end, none up and down, or the rounded ends go pointed |
| `ui_frame.png` (486 x 485) | Frame around the board; the centre is see-through | Yes, about 60. At 30 px thick it fits a 9 x 9 board of 112 px cells (outer size about 1068 x 1068) |
| `ui_slot.png` (456 x 462) | Round goal slot: put the goal icon (the board art) in the cream centre | No (scale as a whole, about 170 px) |
| `ui_pause.png` (454 x 462) | Pause button | No (about 130 px) |
| `ui_coin.png`, `ui_heart.png`, `ui_lock.png`, `ui_tick.png` | Coin and price icons, lives, locked booster, goal done | No |
| `ui_hand.png` (367 x 377) | Tutorial hand pointing at the cells to swap | No (about 120 px; nothing draws it yet) |
| `ui_bubble.png` (524 x 388) | Speech bubble for dialogue and hero quips | **Do not stretch.** Use at a fixed size (about 760 x 495, flattened). Flip sideways for a speaker on the right |
| `ui_ribbon.png` (528 x 183) | Name plate on the bubble: green for the Monkey; heroes and villains would need their own colours | No (about 300 px) |

The margins are a starting point; tune them by eye in the engine.

**Text colours that worked in the mock-up:** dark brown (about #78461C) on cream and panel pieces; cream text with a dark-red outline on the red buttons; a deeper red (about #BE1E3C) for numbers that matter (moves, prices).

**Phone layout from the mock-up (1080 x 1920):**
- Board: 9 x 9, 112 px cells, 1008 px wide (about 1068 with the frame), top at about y = 456, so about 430 px is left above and below it.
- Top strip: the pause button (about 130 px, left), the Level plate and the Moves plate (each about 330 x 120), then the goal slots (about 170 px) with count plates under them. This is tight: the count plates run up to the board frame, so the real layout needs about 30 px more room or slightly smaller slots.
- Bottom strip: the four booster buttons (about 235 px wide each) with a price badge under each.
- Keep coins and lives off the top bar during play (decision, 19 Dec); they live on the map and in pop-ups.

**Dialogue layout (bubble, ribbon, speaker):**
- Bubble about 760 x 495, its left edge about 230 px from the left of the 1080-wide screen, in the middle of the picture, above the speaker.
- Speaker on the left, about 70 px to the left of the tail, the tail tip about 55 px above the head and not touching it. The ribbon sits on the bubble's top-left edge.
- A speaker on the right: flip everything sideways.
- The speaker faces into the screen: the Monkey faces right, so he stands on the left.

**Monkey pose for each moment** (`assets/npcs/mentor_monkey_<pose>.png`): `idle` for the level 30 welcome and general chat; `lecturing` to explain a rule; `pointing` to show something on the board; `reveal` for the level 25 reveal; `surprised` and `approving` for reactions.

**Clean-up:** `assets/ui/booster_hoof_tap.png` replaces the hoof drawn in code on the Hoof Tap button, and `assets/ui/booster_bamboo_dash.png` is retired (the owner can `git rm` it).

**Not made yet (later batches):** the four line arrows for the Peach Toss pop-up, a rounded-rectangle bubble if we need a stretchy one, the combo words (Great, Amazing, Festival), the map pieces (path, level marker, level card) and the poster frames. Goal icons are the board art, not new pictures. Tests: add one that checks each key loads once the view exists. Nothing to change in current tests.

## 18. Level 1 intro comic (added 19 Dec)

Four pictures, each 1080 x 1920, no transparency, JPEG: `assets/story/comic_01_a.jpg` to `comic_01_d.jpg`. Suggested keys: `STORY_COMIC_01_A` to `STORY_COMIC_01_D`. They match the four panels in `data/story/beat_001.json`, in order. They have no text, box or ribbon: draw those in code from the story file.

| Picture | Speaker (hero pose in the picture) | Text from `beat_001.json` |
|---|---|---|
| `comic_01_a.jpg` | Peafowl (surprised) | Our forest is fading! |
| `comic_01_b.jpg` | Binturong (worried) | Oh no, what do we do? |
| `comic_01_c.jpg` | Kancil (Hoof Tap pose) | We need to get to the Zodiac guardians. They can stop this! |
| `comic_01_d.jpg` | Red Panda, already running (peach in paw) | The Jade Temple is upriver. We go now! |

**Dialogue box (this replaces the oval bubble layout in section 17 for story scenes):**
- Box: `ui_panel.png`, 9-slice with about 100 px margins, drawn about 940 x 320 at x = 70, y = 1490 (the bottom quarter of the picture is left clear for it). Give it a soft dark shadow under it and about 5% see-through.
- Text: dark brown (about #78461C), bold, about 46 px, centred in the box, wrapped to about 740 px wide. Three lines fit.
- Name ribbon: `ui_ribbon.png` at about 300 px wide, on the box's top-left corner (about 30 px in from the left, centred on the box's top edge), name in cream with a dark outline. For a speaker on the right, put it on the top-right corner.
- Ribbon colours used in the mock-up: Peafowl green, Binturong blue, Kancil gold, Red Panda red. Only the green ribbon is a real picture; the others were colour-shifted copies. Tint it in the engine, or ask for four real ribbons.
- Heroes in the pictures stand in the middle of the screen with their feet about 1395 px down, clear of the box and ribbon.
- The font is a placeholder (the mock-up used DejaVu Sans Bold); pick the real one when the UI font is chosen.

Notes:
- The baby pangolin (section 14) is not in the comic. It is kept for later (for example a story card).
- A Gemini redraw of the forest was tried and not used; it is in `art/source/story/comic/gemini_2026-12-19/` for the record.
- Tests: add one that checks each key loads once the view exists. Nothing to change in current tests.

## 19. Peach Toss arrows and combo words (added 19 Dec)

Seven pictures in `assets/ui/kit/`, all with transparent backgrounds. Suggested keys: `UI_ARROW_ROW`, `UI_ARROW_COL`, `UI_ARROW_DIAG_UP`, `UI_ARROW_DIAG_DOWN`, `UI_COMBO_GREAT`, `UI_COMBO_AMAZING`, `UI_COMBO_FESTIVAL`.

| File | Size | Use |
|---|---|---|
| `ui_arrow_row.png` | 480 x 246 | Peach Toss pop-up: clears the whole row (left and right) |
| `ui_arrow_col.png` | 237 x 481 | Peach Toss pop-up: clears the whole column (up and down) |
| `ui_arrow_diag_up.png` | 339 x 345 | Peach Toss pop-up: the diagonal running bottom-left to top-right |
| `ui_arrow_diag_down.png` | 339 x 346 | Peach Toss pop-up: the diagonal running top-left to bottom-right |
| `ui_combo_great.png` | 716 x 295 | Combo callout at 3 cascades |
| `ui_combo_amazing.png` | 1012 x 356 | Combo callout at 5 cascades (two stars are part of the picture) |
| `ui_combo_festival.png` | 1024 x 470 | Combo callout at 8 cascades (lantern and stars are part of the picture) |

- The four arrows are the same length and the same style. Draw them at about 100 to 120 px on the pop-up buttons (the cream button or the round slot works behind them); use a tint or a small scale change for hover and pressed, there are no pressed pictures.
- The words were all scaled by the same amount, so scale each to the same height on screen (not the same width) and the letters look equally big. About 150 to 200 px tall is a starting point on the 1080 wide phone screen. Pop them in with a quick scale and fade; keep them centred over the board, not over the goal slots.
- The words have English baked into the picture. If the game is translated later, swap them for a styled font.
- Correction: the sleeping pangolin (section 14) is for in-game use only. It is not in the intro comic, and earlier notes that say it is "for the intro comic" are out of date.
- Tests: add one that checks each key loads once the view exists. Nothing to change in current tests.

## 20. Map markers and reward badges (added 19 Dec)

Eleven pictures in `assets/ui/kit/`, all with transparent backgrounds. Suggested keys: `UI_MARKER_LOCKED`, `UI_MARKER_NEXT`, `UI_MARKER_WON`, `UI_MARKER_HARD`, `UI_MARKER_FINALE`, `UI_PATH_DOTS`, `UI_REWARD_LIVES`, `UI_REWARD_UNLOCK`, `UI_REWARD_GIFT`, `UI_REWARD_FRAGMENT`, `UI_REWARD_RESTORED`.

The markers were made for a scrolling path of level markers. The map layout (your question 3) is not decided yet; they also work on a simpler screen.

| File | Use |
|---|---|
| `ui_marker_locked.png` (290 x 326) | Level not reached yet. Padlock at the bottom edge |
| `ui_marker_next.png` (392 x 396) | The level to play next. Larger than the others; red with a gold rim |
| `ui_marker_won.png` (292 x 331) | A level already won. Gold, with a tick at the bottom edge |
| `ui_marker_hard.png` (292 x 349) | A hard level. Red, with a lantern at the top |
| `ui_marker_finale.png` (343 x 398) | A chapter finale. Larger, gold, with a lotus crown |
| `ui_path_dots.png` (295 x 233) | Three small gold dots in a gentle curve, to link markers; repeat and rotate them along the path |
| `ui_reward_lives.png` (268 x 268) | Unlimited lives badge |
| `ui_reward_unlock.png` (268 x 268) | Unlock badge |
| `ui_reward_gift.png` (268 x 268) | Gift badge |
| `ui_reward_fragment.png` (268 x 268) | Soul fragment badge (the petal glows); also use it as the glowing fragment mark on fragment levels from 26 |
| `ui_reward_restored.png` (268 x 268) | Guardian restored badge (level 50) |

- The numbers are not in the pictures: draw the level number in the centre (dark brown on locked, won and finale; cream on next and hard), in the same font as the rest of the UI.
- Scale all six marker pieces by the same factor (about 0.45 puts an ordinary marker at about 130 px wide) so the next level and the finale stay larger than the rest. Do not fit each to the same size.
- The hard marker's lantern covers the top of the number, so draw the number about 10% of the marker height lower on that marker.
- The next marker has only a faint glow in the picture. Add a soft pulsing glow in code.
- Reward badges: about 100 px on the map; they have no text, so add a tooltip or label in code.
- The level card needs no new art. Build it from the kit's panel, red button (normal, pressed, disabled), heart and lock, with the fragment badge on fragment levels.
- The map background can reuse the five level backgrounds (open question).
- Tests: add one that checks each key loads once the view exists. Nothing to change in current tests.

## 21. Second review round: Legendary word, water gourd, comic rebuild (added 20 Dec)

New and changed pictures, all in this branch:

| File | What |
|---|---|
| `assets/ui/kit/ui_combo_legendary.png` (1024 x 318) | The top combo word (8 cascades) replaces `ui_combo_festival.png`. Rename the key `UI_COMBO_FESTIVAL` to `UI_COMBO_LEGENDARY` everywhere. It is wider than the other words (about 3.2 times wider than tall): draw it at the same height as the others but never wider than 85% of the screen width. Once the rename is in, remove `ui_combo_festival.png` and its `.import` file. Spare words if a fourth tier is added later: "Spectacular!", "Lucky Star!" |
| `assets/board/obstacle_ob17_sealed.png` (256 x 256) | The water gourd on the board until a special opens it. Suggested key `OB17_SEALED` |
| `assets/board/obstacle_ob17_open.png` (256 x 256) | The opened gourd, tipped on its side, spilling water. Show it only for the moment of opening (a fade out of about 0.3 s); after that the cell is a normal playable cell with dew (GDD rows 170 and 171). Suggested key `OB17_OPEN`. Bottom aligned like the other obstacle pictures; its tipped shape is wider, so nudge it up a few px if its top touches the cell edge. Replace the code-drawn placeholder with these |
| `assets/story/comic_01_a.jpg` to `comic_01_d.jpg` | Rebuilt without blur, dimming or dark edges. Same names and size. The heroes are now placed higher: feet about 1190 px down the 1080 x 1920 picture (they were 1395), so they clear the 26%-tall dialogue box on every screen shape. The Peafowl is 56 px in from the left edge, so it is no longer cut on iPad. This replaces the feet position in section 18 and the "nudge the Peafowl" request |

Decisions to apply (owner, 20 Dec):
- **Level background:** plain beige RGB 236,224,200 with that world's RESTORED background picture (`bg_*_restored`) washed out over it at 30% picture strength, on every level; one constant for the strength; holes show it. This replaces the plain-beige-only choice and the earlier "decayed picture" provisional choice.
- **Booster buttons:** cream, not red (owner; see `DECISION_LOG.md`).
- **Level 25 is a story scene** (12 pages, `data/story/beat_025.json`). Story pages: two characters stand at 19% and 81% of the screen width on iPad (24% and 76% on phones), sprite height at most 34% (iPad) or 30% (phone) of the screen height, width at most 36% of the screen width, same scale for both, at least 10% of the screen width between them, feet about 5% of the screen height above the box. One character stands centred. The Monkey is scaled by body height so all his poses look equally big. Skip and the "n / N" counter sit above the box.
- **Not decided yet:** a styled font for the story text; real ribbon colours for each hero (they are still tinted copies of the green ribbon).

## 22. Story scenes for levels 4 to 50 (added 20 Dec)

Nine new beat files, all in the same `scene` format as `data/story/beat_025.json`: `beat_004`, `015`, `017`, `020`, `030`, `035`, `040`, `045`, `050`. They replace the old one-page card and dialogue files for 15, 17, 20, 30, 35 and 40. The same layout rules as section 21 apply (every line is 140 characters or less; two characters per page at 19% / 81% on iPad and 24% / 76% on phones, one character centred). `x` is 300 / 780 for two characters and 540 for one, as in level 25; there is no `darken` field in these files (add it if the pages look too bright).

When each scene plays: level 15 before Play; levels 4, 17, 20, 30, 35, 40 and 45 right after Play on the board; levels 25 and 50 after the win. After the level 50 scene the celebration plays (confetti and sparkles; effect pictures come in a later branch).

Answer to open question 8 in `handoffs/ui-art-inventory.md`: use the scene format for every remaining story beat, and "chapter story card" and "poster" mean the same thing: no separate card or poster pictures are needed. Milestones at 20 and 50 are shown in their story scene, plus a badge on the map.

| File or key | Used for |
|---|---|
| `assets/heroes/binturong_gourd.png` (key `HERO_binturong_gourd`) | New Binturong pose holding the water gourd. 512 x 512, same size and feet line as his other poses. Levels 4 and 30 |
| `VILLAIN_CREEP_WRAITH`, `VILLAIN_STONE_GOLEM` | Levels 15, 20, 35 (Wraith) and 40, 45 (Golem), one character, centred, speaking one short line |
| `GUARDIAN_rat_cracked`, `GUARDIAN_rat_restored` | Level 50: the statue cracking, then the awake Rat (512 x 512, drawn like a hero sprite) |
| `PANGOLIN_freed` (`assets/board/pangolin_freed.png`, a new key) | Level 17: the freed pangolin speaks. It is a 256 x 256 board picture, so draw it at the normal sprite height |
| `FRAGMENT` (`assets/board/item_soul_fragment.png`) | Level 30 page 3, next to the Monkey. Optional field `"scale": 0.5` on this one sprite means half the normal sprite height. If the story player does not read `scale` yet, please add it (default 1) |

- **Mirror:** the Peafowl is mirrored when she stands on the right so she faces the other character (`"mirror": true`), as in level 25.
- **Speaker ribbons:** four new speaker names need ribbon colours: Pangolin (warm amber), Creep Wraith (dark purple), Stone Golem (grey brown), Rat (warm sand). The owner has accepted the current hero ribbon colours as final, so this replaces the "real ribbon colours not decided" note in section 21.
- **Purifying Water:** the water in the water gourds is called "Purifying Water". Use that name anywhere the player reads it (tutorial text, tooltips). The level 30 page 4 line uses it.
- **Level 4:** the first scene that shows the water gourd. The tutorial for opening a gourd with a special is yours; the scene only introduces the idea.

## 23. Facing rule, level 16 scene, tutorial scripts (added 21 Dec)

- **Facing rule (owner, 21 Dec):** in every story scene a character on the left looks right and a character on the right looks left. The ten beat files (`beat_004` to `beat_050`) now carry `"mirror": true` on exactly the sprites that need it, so no code change is needed. For new scenes, use this table: a sprite is mirrored when it stands on the right and its picture looks right, or stands on the left and its picture looks left. Front-facing pictures are never mirrored.

| Looks right (mirror when on the right) | Looks left (mirror when on the left) | Front-facing (never mirror) |
|---|---|---|
| Kancil: idle, ready, booster, cheer, surprised, try_again. Binturong: idle, ready, try_again. Red Panda: ready. Peafowl: idle, ready, worried, surprised, try_again. Monkey: idle, approving, lecturing, pointing. Rat (`GUARDIAN_rat_cracked`, `_restored`) | Binturong: booster. Monkey: surprised | Kancil worried; Binturong cheer, surprised, worried, gourd; Red Panda: all other poses; Peafowl: booster, cheer; Monkey reveal; Creep Wraith; Stone Golem; pangolin; the sleeping pangolin |

- **New scene:** `data/story/beat_016.json`: the sleeping pangolin before level 17 ("Look, what have we here?"). It plays after level 16 is won. It uses `STORY_SLEEPING_PANGOLIN` (`assets/story/sleeping_pangolin.png`, 512 x 512), centred.
- **Tutorial, hint and welcome-page words:** all in `handoffs/tutorial-and-welcome-scripts.md` (draft, to be approved by the owner). Build the tutorials from it.
- **Hoof Tap tutorial (level 11):** the player gets **3 free Hoof Taps** on that level and the tutorial forces the first move to be one of them (owner, 21 Dec). This replaces "one free use" in GDD row 146 for Hoof Tap only.
- **Idle hint:** the owner wants it after 10 seconds without a move (the GDD says 5 s; please confirm and tell the owner which one you built).

## 24. Allies rule, names, tutorials, idle hint (added 21 Dec)

- **Allies (owner, 21 Dec):** read the new "Allies and goals" section in the GDD. In short: a wrapped creature (pangolins, level 17) and a cocooned fragment (26 to 33) are **freed** by matches next to them; hatchlings (34) and riding fragments (38) are **saved** by reaching the bottom row. Nothing "clears" or deletes an ally, and no special removes one (a special may loosen the wrap).
- **Pangolin animation:** the bandages loosen with each hit (use the existing three wrap pictures), and on the last hit the pangolin pops free, shows a small "Thank you!" or "Yay!" bubble, and **rolls off the board** (towards the nearest edge, about 0.6 s). Nothing else reacts to it. The goal counter says "freed" for creatures and fragments in cocoons and "saved" for drop items.
- **Names:** Lantern shrine and **Fallen pillar** (renamed from Petrified pillar; the key `OB06` and the pictures stay). "Legendary" is the combo word. Water gourd and Purifying Water are final names.
- **Lantern shrine and paper-screen lantern display (owner, 21 Dec):** show the needed colours as the real piece pictures (`assets/board/piece_*.png`) with a count, not colour symbols, so players see that matching those pieces beside it (or a special) lights it.
- **Tutorials:** `handoffs/tutorial-and-welcome-scripts.md` now has prompts for levels 1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13, 16, 17, 22, 26, 34 and 38. Build from it. The special levels stay as in the level files (Rocket 2 and 4, Firecracker 3, Paper Crane 5, Jade Orb 6). The one-pop-up limit is relaxed: clear gameplay comes first.
- **Idle hint:** 5 s is confirmed (what you built).
- **Missing levels:** the level files in `levels/` stop at 40. Levels 41 to 50 are needed for the MVP; please say if they are planned.

## 26. Paper Crane wing pictures (added 22 Dec)

Four new Crane pictures are in `assets/board/`, all 256 x 256, transparent, same crane as `special_crane.png`, beak point aligned so they swap without jumping:

| Key | File | Pose | Use |
|---|---|---|---|
| `crane_fly_a` | `assets/board/crane_fly_a.png` | wings up | top of the flap |
| `crane_fly_b` | `assets/board/crane_fly_b.png` | wings level | middle of the flap |
| `crane_fly_c` | `assets/board/crane_fly_c.png` | wings down | bottom of the flap |
| `crane_fly_hit` | `assets/board/crane_fly_hit.png` | wings flung wide | the hop when a blast hits a Crane |

- **Flap loop:** a, b, c, b, about 8 times a second (round 4 item 4). Replace the code-drawn wings.
- **Size:** wings spread wider than the piece. The pictures are drawn to fill the 256 box, so scale the whole sprite to the piece size (the body will look smaller than the closed Crane); check it on a phone.
- **Pose a hides most of the body** and looks a little larger than the others. If it flickers in the loop, tell the owner and a redo is possible.
- **Original sheet and 512 versions** are in `art/source/board/gemini_2026-12-22/`.
- **Timing numbers** (swap 0.12 s, stagger 0.02 s, squash 12%) are now in the GDD Visual timing table.
- **Level 4 text:** the crew has already fixed it in the game. The tutorial script in the repo may still say "gourd" until the crew's copy is merged; the crew's wording is the right one.

## 27. Effect pictures (added 22 Dec)

All in `assets/fx/`, transparent, 256 x 256 (the `_128` versions are for small uses). The game scales, rotates and tints them. Replace the code-drawn versions.

| File | Picture | Use |
|---|---|---|
| `fx_orb_ball.png` | glowing ball, jade halo, white-gold core | the ball that flies from a Jade Orb to each target (round 4 item 3) |
| `fx_spark.png` | gold four-point sparkle | pops, lantern glow, shrine sparkle |
| `fx_dust_puff.png` | cream cartoon dust cloud | Crane landing thud, falling pieces landing |
| `fx_rocket_flame.png` | orange and gold flame, points down | Rocket take-off and trail (rotate to the travel direction) |
| `fx_firecracker_burst.png` | red and gold confetti burst, bright core | Firecracker blast, Rocket + Firecracker combo |
| `fx_wing_swish.png` | cream curved streak | Crane flight trail |
| `fx_orb_glitter.png` | glitter sphere with brown rim | spare only; not for the projectile (too heavy and too like the Orb piece) |
| `fx_break_rock.png`, `fx_break_goo.png`, `fx_break_dust.png`, `fx_break_splinter.png` | rock chunk with moss, purple goo, dust, wood splinter | pieces that fly out when a rock, goo, gourd or crate breaks |

- **Wing swish:** cream on the beige board colour is hard to see. Tint it brighter or draw it over a darker area, and check on a phone.
- **Firecracker burst:** it turns to mush below about 48 px. Show it at least that size.
- **512 versions and cut sources** are in `art/source/board/gemini_2026-12-22/fx/`.
- **Not made yet:** sparkles and nature sheets were approved but not cut; the glows sheet has not arrived.

## 28. Obstacle pictures: gourd, pangolin, pillar, cart (added 25 Dec)

All in `assets/board/`, transparent PNG. Sources and 1024 originals are with the owner (Gemini sheets).

| Picture | Files | Notes |
|---|---|---|
| Water gourd | `obstacle_ob17_sealed.png`, `obstacle_ob17_open.png` (256 x 256, same names as before) | Replace in place. Opened and sealed look close at 64 px, so please add a water burst when it opens (the cork and splash are in the picture). |
| Pangolin | `pangolin_ball.png`, `pangolin_freed.png`, `obstacle_ob07_1.png` (lightest wrap), `_2`, `_3` (heaviest wrap), 256 x 256, same names as before | Replace in place. Wrapped stage keys stay `OB07_3` (3 layers left) to `OB07_1`. |
| Fallen pillar | `obstacle_ob06_cap.png`, `_mid.png`, `_base.png` (fresh, same names as before) and new `obstacle_ob06_cap_cracked.png`, `_mid_cracked.png`, `_base_cracked.png`, `obstacle_ob06_cap_crumbling.png`, `_mid_crumbling.png`, `_base_crumbling.png` | 256 x 256, edge to edge, same shaft width in all nine, so stacked cells join with no gap. Please add the three damage stages to the theme: the fresh picture while hp is full, cracked after the first hit, crumbling when 1 hp is left (hp 1 to 4). Each hit: a new crack look plus `fx_break_rock` chunks. Last hit: the column breaks apart top down into rubble, so no smooth column is left on screen. |
| Harvest cart | `obstacle_cart_open.png`, `obstacle_cart_tied.png` (640 x 640) | Art only. Do not wire it until the GDD rules for the cart are merged (it replaces the lantern shrine; the shrine picture and rules stay as they are for now). The middle 512 x 512 is the 2 x 2 board footprint; draw the picture centred on that block and do not clip the margin (wheels and handles). Trapped pieces sit in the four compartments, drawn under the iron bars of the tied picture, about 78% of normal piece size, a few pixels lower than the compartment centre so the bar does not cover them. While trapped, tint them a little darker and shake them when tapped. When freed, the rope pops, the bar drops away, and the open picture takes over. When all are freed the cart rolls off. |


## 29. Coloured paper-screen lanterns (added 25 Dec)

Replaces the picture and marker advice in section 7. All in `assets/board/`, transparent PNG, 256 x 256, lantern centred (taller than wide, hanging cord trimmed).

| Colour | Files |
|---|---|
| red (`r`) | `obstacle_ob08_r_closed.png`, `obstacle_ob08_r_torn.png`, `obstacle_ob08_r_open.png` |
| blue (`b`) | `obstacle_ob08_b_closed.png`, `obstacle_ob08_b_torn.png`, `obstacle_ob08_b_open.png` |
| green (`g`) | `obstacle_ob08_g_closed.png`, `obstacle_ob08_g_torn.png`, `obstacle_ob08_g_open.png` |
| yellow (`y`) | `obstacle_ob08_y_closed.png`, `obstacle_ob08_y_torn.png`, `obstacle_ob08_y_open.png` |

- Pick the file by the lantern's colour and its state. The letters match the piece files (`piece_r`, `piece_b`, `piece_g`, `piece_y`). Suggested keys: `OB08_r_closed` and so on. The state mapping in section 7 stays: screen hp 2 or 3 = closed, hp 1 = torn, screen gone and not yet lit = open.
- The lantern itself is the colour. Please stop drawing the colour circle (GDD row 501 is reworded).
- The open picture has a cage in the lantern's colour on purpose: the open state is when the colour decides what lights it.
- The old `obstacle_ob08_closed.png`, `obstacle_ob08_torn.png` and `obstacle_ob08_open.png` are no longer used once this is wired. Please delete them and their `.import` files then, in the same PR.
- The lantern colours are close to, not identical to, the piece colours (the pieces are a sky-blue fan, a peach-red peach, a green feather and a yellow-gold bell). If a playtester confuses a lantern with the wrong piece colour, tell the owner and the art can be tuned.

## 30. Water burst and lantern goal icon (added 25 Dec)

| Picture | Files | Notes |
|---|---|---|
| Water burst | `assets/fx/fx_water_burst.png` (256 x 256), `assets/fx/fx_water_burst_128.png` (128 x 128) | Replaces the tinted spark and code-drawn drops that play when a water gourd opens. Centre it on the gourd cell, scale up while it fades out (like `fx_break_goo`), and keep the cork-and-splash gourd picture. |
| Lantern goal icon | `assets/board/goal_lanterns_all.png` (256 x 256) | A 2 x 2 of the four lantern colours. Use it as the lantern goal picture instead of the first lantern's colour, at least when a level's lanterns are in more than one colour. A level whose lanterns are all one colour can keep that colour's lantern picture. |

Level 24 (owner playtested): set all 19 lanterns to hp 1 in the cart rework, re-run the bot and report the win rate.

## 31. Hero booster frames and two code-drawn effects (added 26 Dec)

For the animation work in `handoffs/animation-feedback-2026-12-26.md`. All in `assets/fx/`, transparent PNG, each in 256 x 256 and `_128` (128 x 128). Each hero's four frames share one canvas and one anchor, so they line up if you play them in place.

| Hero | Frame 1 | Frame 2 | Frame 3 | Frame 4 |
|---|---|---|---|---|
| Hoof Tap (`fx_hoof_1` to `_4`) | hoof raised high | dropping fast, motion lines | down, spiky burst and dust | dust and burst fading |
| Tail Slam (`fx_tail_1` to `_4`) | tail wound back | mid-swing, 2 arc streaks | full sweep, 3 long streaks | follow-through, streaks fading |
| Peach Toss (`fx_peach_1` to `_4`) | squashed, winding up | flying, short swoosh | stretched flight, long swoosh | bursting, juice drops and sparkles |
| Peacock Fan (`fx_fan_1` to `_4`) | closed | half open | fully open (as in the icon) | tilted, wind lines |

- Play frames 1 to 3 about 0.05 s each, hold frame 4 for 0.1 to 0.15 s, then fade out. Slide, scale or rotate between frames in code. Four frames is enough for a move of about 0.3 s.
- Before the frames, pop the booster's own icon (the gold medallion already in `assets/ui`) as the announcement, about 0.3 s, then shrink it away.
- The Hoof's leg has a flat cut at the top. Bring the hoof in from above the board edge, or fade the top out, so the leg does not end in mid-air.
- Peach frame 3 is stretched on purpose. Do not hold it for more than a frame or two.
- The Fan frames are wider than tall. Scale them to the board width for the row or column sweep.
- `fx_orb_glow` (soft white halo) and `fx_shockwave` (thin white ring) are neutral white. Tint them in code. Use the glow behind an armed Orb (in the Orb's colour) and the ring when a special fires.
- The first single pictures (hoof, tail, peach, feather) were not used and are not in the repo.
