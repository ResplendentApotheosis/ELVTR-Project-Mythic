# Research files: what needs updating (for the owner, with chat)

Agents can't edit `research/` or `docs/`. This list is for you to work through with claude.ai chat. Written 17 Dec 2026. Nothing here blocks the build; the code and spec already follow the GDD.

## 1. `research/match-villains/level_agent_brief.md`

| Where | Out of date | Should say (GDD wins: rows 169-174, OQ-186 to OQ-199) |
|---|---|---|
| §4, line 36 (OB04 goal) | "seed cells (`s`) count from the start... must not exceed 90% of playable cells and more than the number of seed cells" | The dew goal is EVERY playable cell. No seed cells. No 90% limit. The count must equal the number of playable cells. |
| §5, line 106 (`underlay`) | "`s` = OB04 already covering that cell (a seed)" | Remove the `s` character. Underlay is `.` or `1`-`3` only. (The validator now rejects `s`.) |
| §6 checklist, line 126 | "number of seed cells < OB04 count <= 90% of playable cells" | "OB04 count = number of playable cells; the level has at least one water gourd and a pinned line_h, line_v, firecracker or crane tile" (IR-104) |
| Line 10 and 114 | OB17 is the post-MVP generator | OB17 is now the **water gourd** in the game (OQ-191). Pick a new ID for the generator (OB18?) and renumber it in the brief and the plan CSV, or keep OB17 for the gourd and say so. |
| Any mention of Bamboo Dash | old booster name | Peach Toss (OQ-199) |

Also add the new obstacle to the brief's obstacle list: **water gourd**: one cell, 1 hit, only a special's hit opens it, matches never damage it, opening spreads dew to every playable cell within 2 steps (goo blocks it).

## 2. `research/match-villains/levels_1_100_plan.csv`

- Every dew row (`OB04 xNN`) has an old count (for example level 12 is `x58`, levels 30, 38 and 40 are `x75`, level 44 is `x74`). In the game the count is now the number of playable cells (levels 4, 5, 6, 12, 30, 38, 40 are 77, 78, 69, 65, 81, 73, 81). Decide whether the plan column should read "all cells" instead of a number.
- Row 96-98 use `OB17` for the generator (see §1).
- Moves in the plan for the redesigned dew levels differ from the files (level 4: plan 30, file 32). The validator allows plus or minus 2. Update the plan moves if you want it to match.
- Levels 51-100: any dew level there needs a gourd and a pinned special too. Note it for the next level block.

## 3. GDD (your edits; already done unless noted)

- Rows 01, 02, 24, 25, 100: done 17 Dec.
- Row 01 could gain one sentence once you confirm the Rocket facing rule (the icon faces the way it will shoot, by where it sits on the board). The suggested wording comes from the rules-keeper; see `spec/open_questions.md`.
- The Crane's hit list when it carries or sits next to another special (see `handoffs/itch-io-test-items.md`, item 1). Not a change yet, only a note for after the itch.io test.

## 4. Questions only you can close

- OQ-166 / OQ-178 (Crane bump, on hold). One test is waiting on this.
- `CLAUDE.md` still says "Bamboo Dash" in the hero booster list (under Owner decisions). Only you edit it; change it to Peach Toss.
