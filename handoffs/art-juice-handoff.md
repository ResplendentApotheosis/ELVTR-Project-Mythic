# Zodiac Forest: handoff for the art, animation and juice chat

Last updated 13 Dec 2026. **The art direction changed on 13 Dec: two styles, still on trial.** The game board is light, bright and cheerful; story art (intro comic, story cards, posters) keeps rich painterly shading in deep, rich colours. Art is made in Google Gemini. The owner will try more styles before changing the whole game's look, so **Kancil's new master is on hold, and the backgrounds and UI stay as they are** until then. The new board art and a light-green floor are in PR "Art: brighter Gemini board" (branch `art/gemini-board`). To start a new chat, paste this note's path, or say "read claude/art-juice-handoff.md in the Mythic project". The repo copy is `handoffs/art-juice-handoff.md`; the Project copy can be newer, so read that first.

## Sources of truth
- **GDD:** `docs/gdd/zodiac-forest-gdd-final.md` (repo) and the live claude.ai doc "Zodiac Forest — Match-3 GDD (MVP)". Its "Art & audio direction" was updated on 13 Dec at the owner's request (two styles, the feather piece, disc-free coloured specials, items on hold) and ends with an **Art change log** giving each change and its reason. Agents still never edit `docs/` unless the owner asks.
- **Art plan:** `art/ART_PLAN.md`. Its top section, "Change of direction (13 Dec 2026)", overrides anything older below it.
- **Character brief:** `art/CHARACTER_BRIEF.md`: poses, design notes, guardian and villain prompts. The poses and design decisions still stand; the style prefix inside it is the old Scenario one (see "Characters" below).
- **Kancil survey:** `art/surveys/2026-12-07-kancil-master.md`.
- **Asset log** `ASSET_LOG.md` (a row per shipped file) and **decision log** `DECISION_LOG.md` (newest first, human vs AI labels). Each PR adds its own rows; if a PR conflicts there, keep both sides' rows.

## What changed on 13 Dec, and why
- The owner found the Scenario art (GPT Image 2.5 Sunburst) "too dark, too thick and solid, too realistic". Mock-ups showed the floor caused part of it and the rendering the rest.
- **Scenario is paused.** The credits ran out after about 60 images: Sunburst costs about 25 credits an image, so a Starter month (US$15, 1,500 credits) buys about 60 images, not 300. Credits renew on the billing date (around 5 Jan), and top-ups cost the same per credit.
- **Gemini** (owner's Google plan) is now the art tool. The owner confirmed that commercial use is allowed. The same prompt gives different results in different models: each model has its own taste, and the prompt only steers within it.

## Board art (done, in the PR)
- **Pieces (256 px, `assets/board/`):** pink peach (R), golden bell with red tassel (Y), light-blue folding fan (B), **green peafowl feather (G; replaces the leaf)**.
- **Specials, without discs and with colour (owner's choice):** bright-orange chunky Rocket (row, no fuse; the column image is the row turned 90°; enlarged 13 Dec), red Firecracker bundle, white Paper Crane. This reverses the 5 Dec rule (OQ-131) that specials are colourless on a cream disc. Claude advised keeping the discs and flagged two risks: the red firecracker is close to the peach red, and the rocket was small at 48 px (fixed 13 Dec with the chunkier orange rocket). Watch the firecracker in playtests.
- **Floor:** light-green checker, `FLOOR_A` `Color(0.843, 0.902, 0.804)` and `FLOOR_B` `Color(0.886, 0.933, 0.847)` in `src/theme/obstacle_art.gd`. Dew placeholder alpha went from 0.50 to 0.60 so it still reads. The screen background (`ObstacleTheme.BACKGROUND`) stays dark teal until the Chapter 1 background exists; it is now the heaviest thing on screen.
- **Sources:** every Gemini sheet, tries included, is in `art/source/board/gemini_2026-12-13/` (finals: `sheet_pieces_final.jpg` and `sheet_specials_colour_final.jpg`). The old Sunburst masters stay in `art/source/board/`.
- **Still to do on the board:**
  1. **Jade Orb:** still the old glossy pearl, now the most realistic thing on the board. It must never be green or any piece colour (testers on levels 17 and 19).
  2. **Crane:** the disc-free Crane (`crane_nodisc`) and the open-wing Crane (`crane_fly`) for take-off.
  3. **Possibly a Crane with a stronger outline,** if it reads weakly in play. (The Rocket was made chunkier on 13 Dec.)
  4. **Obstacles** (bramble ×3 hp, dew, moss ×2, shrine, pillar cap/mid/base, crate…), now the odd ones out.
  5. **The Chapter 1 background** (decayed and restored): **on hold**, unchanged until more style tests.
  6. **The game-screen UI:** **on hold**, unchanged until more style tests.

## How to make art in Gemini
- **Make sheets, not single images.** Ask for a 2x2 or 1x3 sheet of separate items, evenly spaced, not touching, on plain white. Items drawn together match each other. Claude cuts them apart (flood-fill from each tile's edges) and can lift an object off a disc in code.
- **Attach an approved image** (for example the final pieces sheet) and start with "in the same style as the attached image".
- **Board style prefix:**
  `2D casual mobile match-3 game icon, bright cheerful cartoon style, clean soft cel shading with two tones per colour and one small white highlight, soft rounded outline a little darker than the fill, simple chunky rounded shapes, bold readable silhouettes, no texture, no heavy gloss, no dark shadows, plain white background, no text, no sparkles`
- **Next sheet (Orb and Cranes), suggested:** `[prefix], a sheet of 3 separate objects in a row, evenly spaced, not touching: a folded white paper crane with bold warm-brown outlines and gold-edged folds, wings down, facing right; the same paper crane with its wings spread wide open in flight, facing right; a round pearl bubble, milky white and see-through with soft rainbow glints, never green`
- **Review:** check at 48 px on the light-green floor, in colour and greyscale, then in the real grey box. Screenshots: `xvfb-run -a` + `--rendering-driver opengl3` + a small SceneTree script that instantiates `res://scenes/greybox/greybox.tscn`, waits 90 frames and saves the viewport. Godot 4.7.2 Linux is downloadable from GitHub releases.

## Characters
- **Kancil's design is locked (7 Dec); his master is on hold.** The design is set: round compact body, large rounded ears, eyelashes, temple bell with a red tassel, no fawn spots (survey of 12, see the survey file). Don't remake the master until the owner has tried more styles. Story art keeps rich painterly shading in deep, rich colours, so the current master may still fit it.
- **Heroes carry their board piece:** Kancil the bell, Binturong the blue fan, Red Panda the peach (his favourite fruit), Peafowl (now naturally linked to the feather piece).
- **Poses (owner, 6 Dec):** the idle pose is the design master itself; ready is a playful fight stance, never fierce; cheer and celebrate are one pose; then worried, try again, and surprised/amazed. Plus one booster-action pose per hero. The Monkey's six poses are still to confirm.
- **Lighter character wording (on hold; story art currently keeps the painterly style)**, for use only if the owner picks it after more style tests, in front of the subject lines in `art/CHARACTER_BRIEF.md`: `2D storybook game art, chibi style, sense of wonder and innocence, bright cheerful colours, clean soft cel shading with two tones per colour, soft rounded outline a little darker than the fill, simple rounded shapes, big glossy eyes, single cute chibi animal character about 2.5 heads tall, full body, three-quarter view facing right, plain white background, no ground shadow, no text, no sparkles`
- Characters face right, with the same scale and ground line in every pose. Game files are 512 px in `assets/heroes/` and masters 1024 px in `art/source/heroes/<hero>/`. The game has no hero view yet (crew task once heroes exist).
- **Guardians and villains:** prompts in `art/CHARACTER_BRIEF.md` (12-guardian template; the Monkey guardian is a golden snub-nosed monkey; the Nian, Creep Wraith and Stone Golem in cold Curse colours, never red or fire). Keep the story-art style (rich painterly) for now; don't restyle until more style tests are done. For the MVP, generate the 11 other guardian statues directly; the restored versions come later.

## Story art needed, in play order
| Level | Needs |
|---|---|
| 1 | Intro comic: Binturong, Red Panda and Peafowl masters, decayed Chapter 1 forest, a sleeping hedgehog wrapped in creep |
| 15, 20 | Creep Wraith; the level 11–20 background |
| 25, 26 | Proboscis Monkey, Jade Temple background, Rat statue plus 11 statues for the poster |
| 30 | Rat cracked-glow stage |
| 40, 45 | Stone Golem |
| 50 | Rat restored poster |

The story code already plays beats as text panels (`src/story/story_player.gd`). Adding pictures to panels is a crew task.

## Owner requests for the animation work (not started)
- **Skip button for the win finale:** while leftover moves play as finale Rockets, Skip jumps to the result with the same coins. The logic already resolves at once, so stop the AnimationQueue and sync the view.
- **Chained specials:** fire quickly with punchy juice and no waiting look.
- **The Paper Crane is the selling point:** Crane + Firecracker/Rocket carries the other special to its target. Crane + Orb turns the most common colour into Cranes that each fly. Show a dotted path before flying; the Crane lifts off as the open-wing Crane.
- **Crane bump** (OQ-137, IR-96): a Newton's-cradle knock down a line of touching Cranes, about 0.1 s per step, then each takes off.

## Open follow-ups
1. Re-test that the Jade Orb doesn't read as a colour piece once it's remade (levels 17, 19).
2. A match that would not form near an Orb (level not recorded): check on the same board.
3. Try more styles, then decide the whole game's look: Kancil's master, the backgrounds, the UI and the other heroes. Record the result in the GDD's Art change log.
4. GDD art section: done 13 Dec (two styles, change log). The `.docx` copy in `docs/gdd/` was not regenerated.

## Constraints
- Budget about US$210 for the whole project; US$15 already spent on Scenario. Art lock: week 14.
- Store AI disclosure: keep `ASSET_LOG.md` and `DECISION_LOG.md` exact (Gemini or Scenario, who prompted, who cut out).

## Working style that worked
- The owner is learning Godot: plain English, short answers, explain a term the first time.
- Show before changing: mock-ups (48 px, colour and greyscale), then a real grey-box screenshot, then a branch and PR that the owner merges.
- A cloud chat can attach the repo, push branches and open PRs (via `gh api .../pulls`; `gh pr create` is blocked). Run `git clean -f -- '*.uid'` before switching branches.
- Crew order for anything in `src/` or `tests/`: test-engineer writes or updates tests, godot-engineer changes code, test-engineer runs the full suite. Image swaps in `assets/` need no code change.
