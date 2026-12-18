# UI art inventory (levels 1–50)

Read-only survey, 18 Dec 2026. Sources: `scenes/greybox/greybox.tscn` and `greybox.gd`, `greybox_board_view.gd`, `src/theme/`, `src/game/`, `project.godot`, `assets/ui/`, and the GDD (`docs/gdd/zodiac-forest-gdd-final.md`). Nothing was changed in code or art.

**Short version:** the only screen that exists is the grey-box game screen (`greybox.tscn`). Every pop-up lives inside it as a plain Godot panel with text buttons. No UI element has art yet, except a hoof-print icon drawn in code on the Hoof Tap button. Five booster icons sit in `assets/ui/` but no code loads them. The game is set up for a landscape PC window today, not a 1080 × 1920 phone.

Words used below:
- **Godot default theme**: Godot's built-in grey look for buttons and panels (no custom theme exists in the repo).
- **Text only**: a `Label` (a line of text) with no box or picture.
- **First**: needed for the first playable levels (levels 1–10, the week-9 playtest).
- **Later**: needed before level 50, but not for levels 1–10.

---

## 1. Screens and pop-ups

| Screen or pop-up | What is on it | Status |
|---|---|---|
| Game screen | Board, level number, moves left, goal list, coins and lives, hero booster buttons, message line. Today the board is on the left and the info column on the right (landscape) | Exists (grey box) |
| Win result | "Level won!", coins won, finale Rocket count. Today only a debug "Play again" button | Exists (grey box) |
| Continue offer ("Out of moves") | Price (300, then 500), "+5 moves" Accept, Decline, "you have less than N coins" warning | Exists (grey box) |
| Retry / fail screen | "Level failed", lives left, Retry. At 0 lives: wait or buy all 5 lives (150 coins), "Check lives again" | Exists (grey box) |
| Booster choice (level 16+) | Three on/off items (Rocket, Crane, Firecracker) with prices, total, refusal message, Start | Exists (grey box) |
| Story panel | Title, text, "1 / 4 Tap the card to continue", Skip. Used today for every story beat as plain text | Exists (grey box) |
| Peach Toss line pop-up (level 29+) | Four buttons (row, column, two diagonals) next to the tapped cell | Exists (grey box, built in code) |
| Debug panel | Level jump, moves override, forget story. Editor builds only | Exists, not needed in the game |
| Map / lobby | Where the player picks the next level and presses Play; badges for rewards; next launch after a quit opens here (GDD: "the map", "lobby") | Planned, not built |
| Level card (on the map) | The level about to be played, with Play; shows a glowing fragment icon on fragment levels (GDD › Soul fragments) | Planned, not built |
| Map badges | Unlimited lives, unlocks, gifts, fragment unlock at 25, Rat restored at 50 (GDD › Fairness rules: rewards are badges, not pop-ups) | Planned, not built |
| Intro comic (level 1) | 4 panels, skippable, before the board | Planned. Text version exists in the story panel; art exists for the sleeping pangolin only |
| Story card (levels 15, 20, 35, 40, 45) | "Text over existing art" | Planned. Text version exists |
| Dialogue (levels 17, 30) | Short dialogue on the board at level start; at 30 the Monkey joins as guide | Planned. Text version exists. Monkey has 6 poses in `assets/npcs/` |
| Level 25 reveal poster | The Monkey's big reveal, after the win, before the result | Planned. Text version exists for 25 (`data/story/beat_025.json`) |
| Level 50 poster + celebration | Rat restored, after the win, before the result | Planned. No `beat_050.json` yet |
| Win finale Skip button | Shows while leftover moves fire as Rockets; jumps to the result (GDD › Feel) | Planned, not built |
| Combo callouts | "Great!" / "Amazing!" / "Festival!" at 3 / 5 / 8 cascades, plus a hero quip | Planned, not built |
| Hero quip lines | One short line at level start, few moves left, fail, win, fragment freed, booster used (hero shown acting on the board) | Planned, not built (quip table is item 4 on the cut list) |
| Tutorial hint (levels 2, 3, 5, 6, 8, 12) | Shows the swap on the two `hint_cells` from the level file | Planned, not built (the field exists; nothing draws it) |
| Milestone at levels 20 and 50 | "Shows the milestone but gives nothing saved yet" | Planned, how it shows is not decided |
| Win-streak chest | Free Rocket + Crane on the next board after 6 wins | Planned, item 1 on the cut list |
| Idle hint | A valid swap wiggles after a few seconds | Planned, paused; board animation only, no UI art |
| Pause / quit in a level | GDD has a rule for quitting mid-level, so some quit control is implied, but no pause screen is named | Not named in the GDD: owner to decide |
| Settings | Not named in the GDD. GDD does plan separate Music and SFX volume channels | Not named in the GDD: owner to decide |
| Shop, Monkey's Staff, Rat's Nibble, Soul Dust, Nian's Eye card (level 60) | Monetisation and these items are out of scope | Not needed before level 50 |

---

## 2. UI elements

Sizes: no phone layout exists yet, so phone sizes are **unknown** unless noted. The "Today" size is in the grey box's landscape window. All code paths are under `scenes/greybox/` unless stated.

### Game screen: top information

| Element | Drawn today | Code | Size | States | Art? | When |
|---|---|---|---|---|---|---|
| Background | Plain colour (`ObstacleTheme.BACKGROUND`); the 10 background pictures are not loaded yet | `greybox.tscn` › `Background`; `greybox.gd` `_ready()` | Full screen; pictures are 1080 × 1920 | Decayed / restored | Has art (not wired) | First |
| Level number | Text only ("Level 12 (grey box)") | `Hud/LevelLabel`; `_refresh()` | Today: 22 pt text. Phone: unknown | Normal | Text can stay; frame or plate optional | First |
| Move counter | Text only ("Moves left: 24") | `Hud/MovesLabel`; `_refresh()` | Today: 22 pt text. Phone: unknown | Normal; "few moves left" look is open | Needs art (counter frame) | First |
| Goal bar (1–4 goals) | Text list ("OB02 3 / 8 DONE") | `Hud/GoalsLabel`; `_show_goals()`, `src/presentation/goal_hud.gd` | Phone: unknown. Levels have up to 4 goals | In progress / done (tick) | Needs art: goal slot frame, done tick, a small icon per goal type | First |
| Goal icon per type | None (goal ID as text) | `_show_goals()` | Unknown | Normal | Needs art: one per goal (each obstacle, dew, drop item, fragment). Board art could be reused | First (levels 1–10 goals), rest later |
| Fragment goal marker | Text "(fragment)" | `_show_goals()` | Unknown | Normal / freed | Needs art (glow or mark); fragment item art exists | Later (26+) |
| Coin counter | Text only ("Coins: 500") | `Hud/WalletLabel`; `_refresh()` | Today: 18 pt text. Phone: unknown | Normal | Needs art: coin icon + counter frame | First |
| Lives counter | Same label as coins ("Lives: 5") | `Hud/WalletLabel` | Unknown | Normal; unlimited lives look is open | Needs art: heart (or similar) icon | First |
| Message line | Text only, yellow (refusals, "+5 moves", "This level couldn't be loaded") | `Hud/NoteLabel`; `_note` throughout | Unknown | Normal | Can stay text; a small toast box would help | First |
| Help text | Text only, grey (how to swap) | `Hud/HelpLabel` | Unknown | Normal | Grey-box only; real tutorial hints replace it | Not needed |

### Game screen: board

| Element | Drawn today | Code | Size | States | Art? | When |
|---|---|---|---|---|---|---|
| Board frame / border | None (floor squares only) | `greybox_board_view.gd` `_draw()` | Board is 9 × 9 in 37 of 40 levels (also 9 × 8 and 8 × 8). Today 64 px cells. Phone: unknown, see Layout | Normal | Needs art (frame, so the board sits on the background) | First |
| Selected cell | Yellow outline, 3 px | `_draw_overlays()`, `SELECT_COLOR` | One cell | On / off | Can stay drawn; art optional | First |
| Booster preview tint | Yellow see-through tint (Peach Toss line) | `_draw_overlays()`, `HIGHLIGHT_COLOR` | Cells | On / off | Can stay drawn | Later (29+) |
| Crane target marker | Yellow-bordered box | `_show_target()` | One cell | On / off | Can stay drawn; art optional | First |
| Tutorial hint marker | Not built | — | Unknown | On / off | Needs art (hand or arrow), or a board wiggle | First (levels 2, 3, 5, 6, 8) |

### Game screen: hero booster buttons (bottom)

| Element | Drawn today | Code | Size | States | Art? | When |
|---|---|---|---|---|---|---|
| Booster button frame (×4) | Godot default theme button with text ("Kancil: Hoof Tap") | `Hud/HoofRow/HoofButton`, `TailRow/TailButton`, `DashRow/DashButton`, `FanRow/FanButton`; `_show_hero_buttons()` | Phone: unknown | Normal, pressed, disabled, armed (today a yellow tint), locked | Needs art | Later (11+) |
| Booster icon: Hoof Tap | Hoof print drawn in code from an SVG; a PNG also exists in `assets/ui/booster_hoof_tap.png` but is not used | `src/theme/obstacle_theme.gd` `hoof_icon()`; `greybox.gd` `_ready()` | Today 48 px | Normal | Has art (not wired) | Later (11) |
| Booster icon: Tail Slam, Peach Toss, Feather Fan | None (text). PNGs exist in `assets/ui/` but are not used | — | Unknown | Normal | Has art (not wired) | Later (23, 29, 36) |
| Old icon `booster_bamboo_dash.png` | Not used | `assets/ui/` | — | — | Leftover: Bamboo Dash became Peach Toss (16 Dec) | Not needed |
| Price / free / locked tag | Text label beside the button ("free", "100 coins", "Locked until level 11 is started", "tap a cell", "pick a line") | `Hud/*Row/*Status`; `_show_hero_buttons()` | Unknown | Free, price, locked, armed | Needs art: small price badge with coin icon, a lock icon, a "free" badge | Later (11+) |
| Peach Toss line pop-up | Godot default panel with 4 text buttons | `_build_line_popup()`, `_show_line_popup()` | Unknown | Normal, hover, pressed | Needs art: small panel and 4 direction arrows (row, column, 2 diagonals) | Later (29+) |
| Win finale Skip button | Not built | — | Unknown | Normal, pressed | Needs art (or shared button style) | First (every win has a finale) |
| Pause / quit button | Not built, not named in the GDD | — | Unknown | Normal, pressed | Open question | Open |

### Pop-ups

| Element | Drawn today | Code | Size | States | Art? | When |
|---|---|---|---|---|---|---|
| Popup panel (shared) | Godot default `PanelContainer` | `WinPanel`, `OfferPanel`, `RetryPanel`, `PrePanel`, `StoryPanel` | Today 360–520 px wide. Phone: unknown | Normal | Needs art (one panel style, 9-slice so it stretches) | First |
| Main button (shared) | Godot default theme button | All pop-up buttons | Unknown | Normal, pressed, disabled | Needs art (GDD: rounded, chunky, rose red and gold) | First |
| Second button style (Decline, Check again) | Same as main | `DeclineButton`, `CheckAgainButton` | Unknown | Normal, pressed | Needs art (a quieter variant) | First |
| Close button (X) | Not built; pop-ups close through their own buttons | — | Unknown | Normal, pressed | Open: may not be needed | Open |
| Win: title and coins line | Text only | `WinPanel/Box/Text`; `_refresh()` | 22 pt today | Normal | Text can stay; coin icon needed | First |
| Win: "Play again" | Default button, debug only | `WinPanel/Box/PlayAgainButton` | — | — | Replaced by a "Continue" / back-to-map button once the map exists | Not needed |
| Stars | Not in code, not in the GDD | — | — | — | Not needed (the GDD has no star rating) | Not needed |
| Continue offer: price and +5 moves | Text + default buttons | `OfferPanel/Box/*`; `_refresh()` | Unknown | Accept: normal, disabled (can't pay) | Needs art: "+5 moves" badge, coin icon on the price | First |
| Continue offer: warning | Red text ("you have less than N coins") | `OfferPanel/Box/Warning` | Unknown | Shown / hidden | Can stay text | First |
| Retry: lives line and buttons | Text + default buttons | `RetryPanel/Box/*`; `_refresh_retry_panel()` | Unknown | Retry; Buy lives (150 coins); Check again | Needs art: heart icon, coin price | First |
| Lives refill countdown | Not built ("Check lives again" button instead) | `_refresh_retry_panel()` | Unknown | Counting / full | Open: GDD has the 20-minute rule but not a timer display | Open |
| Booster choice: item toggles (×3) | Default toggle buttons with text ("✓ Rocket (150 coins)") | `PrePanel/Box/RocketButton`, `CraneButton`, `FirecrackerButton`; `_show_pre_labels()` | Unknown | Off, on (selected), can't afford | Needs art: item tile with on/off look; special art exists on the board | Later (16+) |
| Booster choice: total and Start | Text + default button | `PrePanel/Box/Total`, `Message`, `StartButton` | Unknown | Normal, pressed | Shared button; coin icon | Later (16+) |

### Story moments

| Element | Drawn today | Code | Size | States | Art? | When |
|---|---|---|---|---|---|---|
| Story panel frame | Default panel, title + text + page count | `StoryPanel`; `_show_story_panel()`, `src/story/story_player.gd` | Today 520 × 340 | Normal | Needs art | First (level 1 comic) |
| Skip button | Default button | `StoryPanel/Box/SkipButton` | Unknown | Normal, pressed | Needs art (shared small button) | First |
| "Tap to continue" hint | Grey text | `StoryPanel/Box/Hint` | Unknown | Normal | Can stay text; a small arrow icon optional | First |
| Intro comic panel frames (4) | Not built | — | Unknown (full screen?) | — | Needs art; one pangolin picture exists | First |
| Dialogue box with speaker | Not built (story panel shows plain text) | — | Unknown | One per speaker | Needs art: box, name plate, portrait slot. Hero and Monkey poses exist | Later (17, 30) |
| Story card layout (text over art) | Not built | — | Unknown | — | Needs art: text plate over the picture | Later (15+) |
| Poster frames (25, 50) | Not built | — | Unknown | — | Needs art; plus the poster pictures themselves | Later |
| Combo callout words | Not built | — | Unknown | Great / Amazing / Festival | Needs art (word art or styled text) | Later |
| Hero quip bubble | Not built | — | Unknown | One per hero | Needs art: speech bubble | Later |

### Map (not built)

| Element | Drawn today | Code | Size | States | Art? | When |
|---|---|---|---|---|---|---|
| Map background | Not built | — | Unknown | Decayed / restored? | Open: could reuse the 5 backgrounds | Later (needed once there is more than one level to pick) |
| Level node / marker | Not built | — | Unknown | Locked, next, won; hard; finale | Needs art | Later |
| Level card + Play button | Not built | — | Unknown | Normal, pressed, disabled (0 lives) | Needs art | Later |
| Fragment icon (glowing) | Not built; fragment item art exists for the board | — | Unknown | Normal, glowing | Needs art (small version) | Later (26+) |
| Map badges | Not built | — | Unknown | One per reward type | Needs art | Later |
| Coin and lives bar on the map | Not built | — | Unknown | — | Reuse the game screen icons | Later |

---

## 3. Layout on a 1080 × 1920 phone

**What the code does today**
- `project.godot` sets no screen size, so Godot uses its default 1152 × 648 landscape window. Stretch mode is `canvas_items` / `expand`.
- The board sits at the top-left (24, 24) with 64 px cells (a 9 × 9 board is 576 × 576 px). All info and buttons are in one column to the right (x 640–1120). Pop-ups are placed by fixed pixel numbers.
- There is no top bar or bottom bar yet. None of today's layout carries over to portrait.

**What is decided**
- Phone first, portrait 1080 × 1920 (GDD art log, 17 Dec 2026).
- Backgrounds keep the middle calm and the scenery in the top and bottom strips, because the board sits near the middle or covers most of the screen.
- Boards are 9 wide in 39 of 40 level files (one is 8 × 8).
- Board pieces must read at 48 px (GDD › Art).

**What is still open**
- Board size and position. If a 9-wide board fills the width with about 36 px margins each side, cells are about 112 px and the board is about 1008 × 1008, leaving about 456 px above and below. That would fit the "calm middle, scenery top and bottom" pictures well. This is a sketch, not a decision.
- Top bar contents and height (level, moves, goals, coins, lives?).
- Bottom bar contents and height (4 hero booster buttons, pause?).
- Where the coins and lives show during play: top bar, or only on the map and result screens.
- Phone notches and the Android gesture bar: no safe-area margin is set anywhere yet.
- Web (itch.io): whether the portrait game shows with side bars in a landscape browser window.
- Godot's project screen size has to change to 1080 × 1920 portrait before any UI is placed; that is a code task for later.

---

## 4. Open questions for the owner

1. **Pause and quit.** The GDD has a rule for quitting mid-level but no pause screen or quit button. Do you want a pause button in the level, and what is on it?
2. **Settings.** Not named in the GDD. Do you want sound and music on/off (the GDD plans separate Music and SFX channels), and where: map, pause screen, or both?
3. **Map.** Is the map a scrolling path of 50 level markers, or a simpler "next level" screen? What does the level card show besides Play and the fragment icon?
4. **Coins and lives in a level.** Shown in the top bar during play, or only on the map and pop-ups?
5. **Lives timer.** Show a "next life in 12:34" countdown (map, retry screen), or keep "Check lives again"?
6. **Goal icons.** Reuse the board art (obstacle pictures) as goal icons, or make separate small icons?
7. **Dialogue box.** For levels 17 and 30: portrait beside the box, name plate, which pose? Does the Monkey get the same box as the heroes?
8. **Story cards and posters.** Which existing art sits behind the story cards at 15, 35, 40, 45 ("text over existing art")? Are the 25 and 50 posters new pictures, and is the GDD's "chapter story card" the same thing as the poster?
9. **Milestones at 20 and 50.** How should "shows the milestone" look: a badge on the map, a line on the win screen, or part of the story card?
10. **Close button.** Should pop-ups have an X, or only their own buttons (for example, the continue offer closes only by Accept or Decline)?
11. **Win screen.** What goes on it besides coins: the next level button, back to map, any hero line?
12. **UI style.** The GDD says rose red and gold, rounded chunky buttons, "unchanged for now; decided after more style tests". Is it now locked enough to start the UI art?
13. **Old Hoof Tap icon.** The Hoof Tap button uses a hoof drawn in code; `assets/ui/booster_hoof_tap.png` is unused. Should the PNG replace it? And can `booster_bamboo_dash.png` be retired?
