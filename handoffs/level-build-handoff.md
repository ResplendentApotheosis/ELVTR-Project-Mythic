# Zodiac Forest: handoff for building levels 16–50

Written 4 Dec 2026. Also in the claude.ai project "Mythic" as `claude/level-build-handoff.md`. A new chat can read this file from the repo: `handoffs/level-build-handoff.md`.

## First thing to do
Add a `DECISION_LOG.md` row (Human): on 4 Dec 2026 the owner decided to build levels 16–50 and add the art before any tester round, because the grey box isn't friendly enough for testers. The owner has calibrated by playing the levels herself.

## Goal
Build levels 16–50 block by block (5 levels each), plus the features each block needs, before any tester sees the game. A separate chat handles art (`handoffs/art-juice-handoff.md`).

## Sources of truth
- **GDD:** `docs/gdd/zodiac-forest-gdd-final.md` in GitHub `ResplendentApotheosis/ELVTR-Project-Mythic`, and the live claude.ai doc https://claude.ai/artifact/RuehTBiuKSD5ERij2VauE7. Update both together when a rule changes (Rules clarifications rows run to 132; OQ-131 is deferred until user testing).
- **Project rules:** `CLAUDE.md` (crew, workflows, owner decisions, cut list) and `CREW.md`.
- **Level plan:** `research/match-villains/levels_1_100_plan.csv` and `level_agent_brief.md` (schema, tiers, validation checklist).
- **Spec:** `spec/interaction_rules.md` (IR-01…IR-94), `spec/open_questions.md`, `spec/CHANGELOG.md`.
- **Decision log:** `DECISION_LOG.md`, one row per decision or deliverable, newest first. Only one chat should edit it at a time (two chats adding top rows caused merge conflicts on 4 Dec; fix = keep both rows).

## Where to run the crew
**Option A, Claude Code on the owner's PC** (the folder `C:\Users\aquam\Documents\ELVTR-Project-Mythic`): `GODOT_BIN` in `.claude/settings.json` already points at the owner's Godot. Start from `main` after `git pull`, make a branch per block, and push or open a PR at the end.

**Option B, a cloud chat** (worked on 4 Dec):
1. Attach the repo (push access) and clone it.
2. Download Godot 4.7.2 Linux from the godotengine GitHub releases (`Godot_v4.7.2-stable_linux.x86_64.zip`), unzip, run `--headless --import` once in the repo.
3. Export `GODOT_BIN` to that Linux binary and tell every agent to use it (the settings file holds the Windows path).
4. Open PRs with `gh api repos/ResplendentApotheosis/ELVTR-Project-Mythic/pulls` (GraphQL is blocked). The chat can't merge: the owner merges on GitHub, then runs `git checkout main` and `git pull`.

Either way:
- Main suite: `"$GODOT_BIN" --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit` (1,036 tests on main after PR #18: 1,034 pass, 2 pending).
- The main session is the producer: rules-keeper → test-engineer → godot-engineer → test-engineer for features (`/build`); level-designer → balance-analyst for levels (`/level-block`). No agent checks its own work.
- A 500-run bot pass takes 3–10 minutes per level.

## Plan, block by block
| Levels | New in the block | Already built | Build first |
|---|---|---|---|
| 16–20 | Pre-level boosters unlock (16), mummified creature OB07 (17), hard 20 | OB07 logic; pre-level booster rules (`meta_rules.gd`) | Pre-level booster choice in the grey box |
| 21–25 | Paper-screen lantern OB08 (22), Tail Slam (23), **chapter 1 finale 25** + story card | Tail Slam logic | OB08 behaviour (1 test pending on it); Tail Slam button; story card playback |
| 26–30 | Rat fragments (26, 30), creep goo OB10 debut (28), Bamboo Dash (29) | Goo; fragment goal rules | Bamboo Dash diagonal (1 test pending) + button; fragment flow end to end |
| 31–35 | Drop items OB11 (34), fragments 33, 35 | Drop-item gravity and collection | Level checks for drop items |
| 36–40 | Feather Fan (36), fragments ride drop items from 38, 40 | Feather Fan logic | Feather Fan button |
| 41–45 | Frozen idol OB12 (41), fragment 45 | OB12 | — |
| 46–50 | **Chapter 2 finale 50**: the Rat restored | — | Restoration beat + chapter card |

**Known conflict to follow the owner on:** the plan CSV's booster rows ("column clear" at 22, "board shuffle" at 29) disagree with the owner's decisions in `CLAUDE.md` (Hoof Tap 11, Tail Slam 23, Bamboo Dash 29, Feather Fan 36). Follow `CLAUDE.md`, and tell the owner.

## Balance: how to read the bot
- There is no `tools/level_bot/calibration.json`, and the bot doesn't read one yet, so every bot report says UNCALIBRATED.
- **The owner's own playtests are the calibration for now** (owner, 4 Dec 2026). The bot tries every legal move and takes the best, so it wins far more than a first-time human: most levels 1–15 sit at 90–100%.
- Use the bot as a ceiling and a "can this be won" check. Judge difficulty by the owner's playtests of the intro, hard and finale levels in each block. Don't loop redesigns chasing bot bands. The owner accepted level 15 as hard after playing it, despite the bot's 97.6%.
- The bot never uses untaught combos, so the Crane combos (the game's selling point) never show up in its numbers.
- A real calibration comes from the tester round (week-9 tester sheet, now 6 questions), once the levels and the art are in.

## Rules state (4 Dec 2026)
- Set-off specials fire; a set-off Orb clears the most common colour; chained specials stay visible until they fire.
- Specials, combos and boosters spread dew one step from the dew present before they fire (trial, rows 46, 118, 120).
- The Crane takes the lead: Crane + Firecracker / Rocket = carried to the Crane's target, then it goes off; Crane + Jade Orb = the most common colour becomes Cranes, each its own special; Crane + Crane = two separate flights. Combo swaps never make a colour match.
- Combo tutorials on levels 8 (Rocket + Rocket) and 12 (Rocket + Firecracker); tutorial hint cells can't be under moss.
- Win finale gets a Skip button with the full animations (art chat).

## Owner preferences
- Plain English, short; the owner is learning Godot. Ask before guessing a game rule; offer 2–4 options with a recommendation.
- Ask the owner for decisions in batches; write answers into the GDD (repo + live doc) as numbered rows, then spec, tests, code.
- End each block with a PR, a short summary and what to playtest.
