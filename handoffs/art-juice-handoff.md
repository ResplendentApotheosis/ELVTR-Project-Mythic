# Zodiac Forest: handoff for the art, animation and juice chat

Last updated 6 Dec 2026 (evening). Board art merged (PRs #33, #34). **Character brief: `art/CHARACTER_BRIEF.md` (PR #35, waiting to merge): prefix, subject lines, confirmed poses, format, order of work.** Paste this note's path into a new chat, or say "read claude/art-juice-handoff.md in the Mythic project". The repo copy is `handoffs/art-juice-handoff.md`.

## Sources of truth
- **GDD:** GitHub `ResplendentApotheosis/ELVTR-Project-Mythic`, `docs/gdd/zodiac-forest-gdd-final.md`, also the live claude.ai doc "Zodiac Forest — Match-3 GDD (MVP)" (https://claude.ai/artifact/RuehTBiuKSD5ERij2VauE7). "Art & audio direction" (updated to the owner's look and feel in PR #31; live doc edited too) and "Feel, juice & sound". Keep the repo file and the live doc in step. Hero profiles: GDD "The four heroes" table (~line 108).
- **Art plan:** `art/ART_PLAN.md` in the repo. Look and feel, scope, style prefix, prompts, timeline, licences. Art lock (week 14) is the only art deadline.
- **Character brief:** `art/CHARACTER_BRIEF.md` (PR #35). The working prompt sheet for the heroes and the Monkey.
- **Hero plan deck:** claude.ai Slides "Zodiac Forest — Hero art plan with Scenario" (https://claude.ai/artifact/78ckYRMSweZrFkQnpDvKCd). Scope confirmed 4 Dec: 5 characters, 34 images (6 poses each for 4 heroes + Monkey, plus 1 booster-action pose per hero). **Hero poses confirmed 6 Dec (see below); the deck's pose slide is out of date.**
- **Asset log:** `ASSET_LOG.md`. Every shipped art, sound or font file gets a row (source, licence, credit, Made by). 9 board rows so far.
- **Decision log:** `DECISION_LOG.md`, newest first, human vs AI labels. This chat adds its own rows inside its PRs (the owner doesn't copy rows by hand). If a PR conflicts there, keep both sides' rows.

## Character art: how to run it
- **Tool and model:** Scenario (owner's paid Starter plan, US$15/month from 5 Dec, 1,500 credits ≈ 300 images), model **GPT Image 2.5 Sunburst**. No custom model training on Starter (that's Pro, US$45). Consistency comes from the same model + the same style prefix + the owner's approved images as references. Free-plan images are not for commercial use.
- **Order:** for each character, generate 6–8 full-body images and pick ONE as the locked design master (don't mix features). The master is also the idle/talking pose. Then make the other poses with the master attached as a reference, changing only the pose words. Lock all four hero masters before poses; check each beside the others and beside the board pieces (same chibi size, ~2.5 heads tall; each hero's piece colour as an accent only).
- **Format:** three-quarter view facing right in every pose; same head size and ground line in every pose; plain white background, no ground shadow; 1024 px masters in `art/source/heroes/<hero>/`, 512 px game files proposed in `assets/heroes/`.
- **Prefix, subject lines and avoid box:** in `art/CHARACTER_BRIEF.md`. The subject lines are the 6 Dec ones below, with "mouth slightly open as if talking" and "standing relaxed" added, and the Monkey's raised finger and lantern glow removed.
- **Subject lines given 6 Dec:**
  - Kancil (yellow): `full body character, Kancil a tiny clever lesser mouse-deer, about 2.5 heads tall, warm brown fur, big glossy amber eyes, slender legs and tiny hooves, small golden-yellow scarf, cheeky confident smile, standing pose, Asian forest festival feel`. Add `tiny round mouse-deer, short body, no spots` if it drifts to a tall fawn (a Gemini try did; it also drifted towards a famous Disney fawn: avoid).
  - Binturong (blue): `full body character, Binturong a big gentle bearcat, about 2.5 heads tall, slightly larger and rounder than the others, shaggy dark charcoal fur with soft silver tips, long bushy curling tail, small tufted ears, sleepy kind amber eyes, small deep sapphire-blue scarf, shy curious smile, standing pose, Asian forest festival feel`
  - Red Panda (red): `full body character, Red Panda a bold bouncy red panda, about 2.5 heads tall, rich russet-red fur, white face markings, big fluffy ringed tail, dark legs, bright eager eyes, small deep crimson scarf, cheeky determined grin, standing on hind legs in a playful ready pose, Asian forest festival feel`
  - Peafowl (green): `full body character, Peafowl a proud green peafowl, about 2.5 heads tall, iridescent deep emerald and teal feathers, tall crest, long eyespot tail train held up with a dramatic flourish, warm kind eyes, small gold accents, confident showy smile, standing pose, Asian forest festival feel`
  - Proboscis Monkey: `full body character, a wise old proboscis monkey, about 2.5 heads tall, big long nose, round belly, warm orange-tan fur with cream face and arms, bushy white eyebrows, small round spectacles, simple jade-green temple robe with a red sash, a string of jade beads, one finger raised as if giving advice, knowing smile, standing pose, glow of red paper lanterns behind him`. No staff (Monkey's Staff is cut).
  - Rat statue / Rat awakened, 12-guardian template (statue + awakened; zodiac Monkey = golden snub-nosed monkey), Jade Temple courtyard (compose 12 statues in Krita; AI miscounts), the Nian, Creep Wraith, Stone Golem: villains in cold Curse colours (indigo, violet, ash grey, ink-black smoke), never red or fire, storybook-spooky not scary. MVP needs only the Rat, the 12-statue poster, the Nian and its 2 forces.
- **Hero poses (owner, 6 Dec):** idle/talking = the design master itself; ready = playful fight stance, never fierce (level start); cheer/celebrate as one pose (big combo, level won, fragment freed); worried (few moves left); try again (level failed); surprised/amazed (story moments: 25, 30, 50). Still 6 per hero. Booster-action pose per hero: Hoof Tap, Tail Slam, Bamboo Dash, Feather Fan. Monkey (still to confirm): idle, lecturing, level 25 reveal, pointing the way, surprised, approving.
- **Animation is not bought:** still poses are moved with Godot tweens (hop, squash, slide) in `src/presentation/`.
- **Finishing (same as the board):** background removed by flood-fill from the edges only (light areas inside stay); originals + 1024 px masters in `art/source/` (has `.gdignore`); game copies in `assets/`; asset-log row per image ("Scenario (Starter, paid plan), model GPT Image 2.5 Sunburst; owner prompted and chose; Claude cut out and resized"; Made by "AI → Human"). Hero sprites have no slot in the code yet: plan where they show (story cards, booster buttons, level start) before wiring.
- **Gemini** (owner's Google AI Plus, outside Scenario): tried; nice scenes, weak at small edits, separate licence. Not for shipped art; if wanted for backgrounds, use Gemini inside Scenario.
- **Scenario website freezes and downloads are manual.** Suggested fix, not yet confirmed set up: connect Scenario to the Claude Code crew so images save straight into the repo: `claude mcp add --transport http scenario https://mcp.scenario.com/mcp` (log in when asked; uses credits).

## Board art (done)
- **v1 (PR #33, merged):** owner-made in Scenario (GPT Image 2.5 Sunburst): peach (R), bell (Y), fan (B), leaf option C (G); Crane, Firecracker, Rocket row and column on one shared pearl disc; Orb as a pearl bubble without a disc. `assets/board/*.png` at 256 px (~640 KB). Originals/masters in `art/source/board/`; no-disc Crane/Rocket/Firecracker kept for launch animations. `ObstacleTheme.TEXTURES` holds the 9 keys. Tests: `tests/greybox/test_board_art.gd`.
- **Board look (PR #34, merged; owner said it looked "heavy"):** final art drawn at 86% of its square (`ObstacleTheme.ART_SCALE`, `art_rect`); deep indigo-teal background `Color(0.06, 0.16, 0.20)`; soft teal checker floor `Color(0.11, 0.27, 0.31)` / `Color(0.13, 0.30, 0.34)`. Tests: `tests/greybox/test_board_look.gd`; placeholder-era `test_background_is_green_dominant` retired. Suite: 1,256 tests, 1,255 pass, 1 pending (Bamboo Dash diagonal).
- **Still placeholders:** obstacles (bramble ×3 hp, dew, moss ×2, shrine, pillar cap/mid/base, crate…), floor art, drop items, backgrounds, and the whole game-screen UI (goals, moves, hero buttons are grey-box text). Suggested later: design a phone-portrait game screen as a mockup for the owner before building.
- **Review method:** mock board at 48 px per square on the dark teal board, colour and greyscale; real grey-box screenshots via `xvfb-run -a` + `--rendering-driver opengl3` + a SceneTree script that instantiates `res://scenes/greybox/greybox.tscn`, waits 90 frames and saves the viewport.

## Look and feel (owner, 5 Dec)
2D storybook art with a sense of wonder and innocence, in deeper colours: dusk/night forest light (deep teal and indigo shadows, warm amber lantern and firefly glows), chibi characters with big glossy eyes, soft painterly shading, no heavy black outlines, rich jewel tones; Asian forest details (paper lanterns, bamboo, peach blossom, mossy stone). Board readability first. Mood board images are other people's art: direction only, never uploaded or committed. Specials are colourless (cream-pearl disc, gold rim).

## Where the build is (main after PR #34)
- Godot 4.7.2, GDScript, Compatibility renderer; web (itch.io) and Android, mobile-first portrait. Owner's clone: `C:\Users\aquam\Documents\ELVTR-Project-Mythic`. Levels 1–25 exist (the level-build chat owns level work).
- Final board art plugs in through `src/theme/obstacle_theme.gd` (`TEXTURES`). Keys: `R` `Y` `B` `G`; `rocket_row`, `rocket_col`, `firecracker`, `crane`, `orb`; `drop`/`drop_<item>`; obstacle ids with optional hp suffix (`OB02_3`); `OB06_cap`/`_mid`/`_base`; `floor`/`floor_light`/`floor_dark`.
- Game logic returns events; `src/presentation/` (AnimationQueue) plays them. All juice goes there.

## Decided (owner)
Jade Orb option A (pearl, never a piece colour). Waiting specials: quick juice, no waiting look. Open-wing Crane (`crane_fly`) approved for take-off (not made yet). Look and feel as above. Image model: GPT Image 2.5 Sunburst in Scenario. Leaf C. Board at 86% art size on deep teal. Hero poses (6 Dec, above).

## Next steps
1. Owner: merge PR #35, `git pull`.
2. **Characters:** Kancil's master is locked (bell; revised 7 Dec after a 12-person survey; `assets/heroes/kancil_idle.png`). Heroes carry their piece: Binturong the fan, Red Panda the peach; Peafowl the feather (owner, 13 Dec: the green piece becomes a peafowl feather, replacing leaf C; new `G` piece art needed). Generate masters for Binturong, Red Panda, Peafowl (the master is also the idle pose); review each at real size beside the board pieces; then Kancil's other 5 poses and Hoof Tap. Binturong poses and the Monkey in Starter month 2; Red Panda and Peafowl in month 3.
3. Later art: obstacles for levels 1–15, floor tiles, Chapter 1 background (decayed), Hoof Tap icon (subject lines in `art/ART_PLAN.md`); the game-screen UI design.
4. Animation work (below).

## Owner requests for the animation work
- **Skip button for the win finale:** while leftover moves play as finale Rockets, Skip jumps to the result with the same coins (logic already resolves at once; stop the AnimationQueue and sync the view). Levels 9–10 finales ran 15–20 s.
- **Chained specials:** fire quickly with punchy juice; no waiting look (rule row 04: pieces fall and refill before each waiting special fires; keep steps snappy; 0.25 / 0.3 / 0.4 s are first guesses).
- **The Paper Crane is the selling point:** Crane + Firecracker / Rocket: the Crane carries the other special to its target, then it goes off. Crane + Orb: the most common colour turns into Cranes that each fly to their own target. Most polish; dotted path before flying; the Crane lifts off its disc as the no-disc Crane.
- **Crane bump** (OQ-137, IR-96; logic not built): a Newton's-cradle knock down a line of touching Cranes, ~0.1 s per step, then each takes off. Wooden tick or paper flutter, rising in pitch. Cranes under moss don't knock.

## Open follow-ups (owner, 5 Dec; NOT fixed)
1. Jade Orb looked like a colour piece (levels 17, 19): re-test now that it's a pearl bubble.
2. A match that would not form near an Orb (level not recorded): check on the same board.
3. Crane bump logic (IR-96): test-engineer first, then godot-engineer, then the visual knock.

## Constraints
- Budget about US$210 for the whole project; art has US$45 (three Scenario Starter months).
- Art lock: week 14. Testers play after levels 1–50 and the art are in.
- Store AI disclosure: keep `ASSET_LOG.md` and `DECISION_LOG.md` exact.

## Working style that worked
- The owner is learning Godot: plain English, short answers, explain a term the first time.
- Changes go on a branch and a PR; the owner merges on GitHub, then `git checkout main` and `git pull`.
- A cloud chat can attach the GitHub repo, push branches and open PRs (via `gh api .../pulls`; `gh pr create` is blocked; leave merging to the owner). Godot 4.7.2 Linux runs tests headless; set `GODOT_BIN` or 4 command-line tests skip. Clear stale `.uid` files with `git clean -f -- '*.uid'` before switching branches.
- Crew order: test-engineer writes tests first, godot-engineer writes code, someone other than the engineer runs the suite. The crew has no UI agent; look and feel is planned in the art chat and built by godot-engineer in the presentation layer.
- Check vendor plan features on the vendor's own page before building a plan on them.
- For art reviews: test at 48 px on the dark teal board, colour and greyscale, before approving.
- Read this Project copy of the handoff first: it can be newer than the repo copy.
