# Zodiac Forest: handoff for the art, animation and juice chat

Last updated 4 Dec 2026 (evening). Also in the claude.ai project "Mythic" as `claude/art-juice-handoff.md`. A new chat can read this file from the repo: `handoffs/art-juice-handoff.md`.

## Sources of truth
- **GDD:** GitHub `ResplendentApotheosis/ELVTR-Project-Mythic`, `docs/gdd/zodiac-forest-gdd-final.md`, also the live claude.ai doc "Zodiac Forest — Match-3 GDD (MVP)" (https://claude.ai/artifact/RuehTBiuKSD5ERij2VauE7). "Art & audio direction" and "Feel, juice & sound" hold style, timings and the asset list. Keep the repo file and the live doc in step.
- **Art plan:** `art/ART_PLAN.md` (merged in PR #16): one Scenario style model for board, heroes and the Monkey; Krita cleanup; no paid animation (still poses moved by Godot tweens); fallback = commission only the 8 core board images.
- **Asset log:** `ASSET_LOG.md`. Every shipped art, sound or font file gets a row (source, licence, credit, Made by). Licence pages go in `docs/licences/`.
- **Decision log:** `DECISION_LOG.md`, newest first, human vs AI labels. Only one chat should edit it at a time: two chats adding a top row at once caused merge conflicts twice on 4 Dec (each time: keep both rows).

## Where the build is (main, after PR #18)
- Godot 4.7.2, GDScript, Compatibility renderer; web (itch.io) and Android. Owner's clone: `C:\Users\aquam\Documents\ELVTR-Project-Mythic`.
- 1,036 GUT tests (1,034 pass, 2 pending for unbuilt features). Levels 1–15 exist; a separate chat builds 16–50 (`handoffs/level-build-handoff.md`).
- Grey box `scenes/greybox/` (F5) with the placeholder skin (vector shapes). **Final art plugs in through `src/theme/obstacle_theme.gd`** (TEXTURES table), so art swaps never touch game logic.
- Game logic returns events; `src/presentation/` (AnimationQueue) plays them. Logic never animates or plays sound: all juice goes in the presentation layer.
- Code gaps to fix before art goes in (art sourcing plan doc, "Code gaps"): specials drawn as a badge over the coloured piece; per-hp images for layered obstacles (`OB02_3`…); the pillar built from cap/middle/base; the shrine's needed colours drawn on top; a floor texture lookup. These are a presentation-only crew task.

## Where the art is (6 Dec 2026)
- **Board:** 4 pieces and 5 specials are final and in the game (`assets/board/`, PR #33/#34). Obstacles, floor, background and drop items are still placeholders.
- **Characters:** brief and Scenario prompts in `art/CHARACTER_BRIEF.md`. Hero poses confirmed (6 Dec). Next: owner confirms the design notes, generates Kancil's design master, then the other three masters, then Kancil's 7 images. Claude cuts them out. The game has no hero view yet (crew task once Kancil exists).

## Owner requests for the animation work
- **Skip button for the win finale** (GDD › Feel › Win finale, 4 Dec): while leftover moves play as finale Rockets, a Skip button jumps to the result with the same coins. Logic already resolves the finale at once, so Skip just stops the AnimationQueue and syncs the view. Levels 9–10 finales ran 15–20 s.
- **Chained specials** (3 Dec): a special caught in a blast stays visible and glows until it fires. Current timings 0.25 / 0.3 / 0.4 s are first guesses; the owner wants more juice once art is in.
- **The Paper Crane is the selling point** (4 Dec). Crane + Firecracker and Crane + Rocket: the Crane visibly carries the other special to its target, then it goes off. Crane + Jade Orb: the most common colour turns into Cranes that each fly to their own target. These are the biggest moments in the game; give them the most polish. The Crane always shows a dotted path to its target before flying.
- **Friendlier visuals before testers** (4 Dec): the owner holds the tester round until the art is in, because the grey box isn't friendly enough for players.

## Constraints
- Budget about US$210 for the whole project (GDD › MVP milestones › Budget); art has US$45 (three Scenario months).
- Art lock milestone: week 14. The tester round waits for levels 1–50 and the art; the week-9 tester sheet (claude.ai doc "Zodiac Forest — Week 9 Playtest: Tester Sheet", now 6 questions) will be used then.
- Store AI disclosure: keep `ASSET_LOG.md` and `DECISION_LOG.md` exact.

## Working style that worked
- The owner is learning Godot: plain English, short answers, explain a term the first time.
- Changes go on a branch and a PR; the owner merges on GitHub, then runs `git checkout main` and `git pull` in PowerShell.
- A cloud chat can attach the GitHub repo, push branches and open PRs itself (it can't merge). Godot 4.7.2 for Linux can be downloaded from the godotengine GitHub releases to run the tests headless there.
