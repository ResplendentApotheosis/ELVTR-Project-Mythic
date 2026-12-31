# API contract, part F: main pages (IR-373 Journal, IR-374 Guardians, IR-375 How to play, IR-376 landing four heroes), 31 Dec 2026. Written by test-engineer; tests first, they FAIL today.
Run each file alone: `-gdir=res://tests/screens -gselect=test_journal_ir373` (also `test_guardians_ir374`, `test_how_to_play_ir375`, `test_landing_heroes_ir376`).
Names marked NEW are proposals; the engineer may rename only by telling test-engineer.

Units: every px below is a PHONE px: virtual px x (phone width / view width). At 412x915 the test view is 1080 x 2403 (1 phone px = 2.62 virtual px); at 538x802 it is 1288 x 1920 (1 phone px = 2.39). Tolerance 2 px, picture squares and "+" 1 px (OQ-399 (a), AI provisional). Rects are `get_global_rect()` of the named Control. Each screen is opened with `GreyboxScene.show_screen(name)` (exists) after `set_view_size(vp)`, then 3 to 4 frames.

## F1. Journal (test_journal_ir373.gd)
- Row banner: `JournalRow_<beat>` (exists, PanelContainer).
- NEW `RowText` inside each row: the Control that holds the title and the sub-line (one block). Its left = banner left + 14; its vertical centre = banner centre; its right edge at least 10 before the Replay button's left.
- `ReplayButton_<beat>` (exists): right = banner right - 12; top gap = bottom gap = 12 (measured against the banner rect).
- Every visible Label in a row: rect inside the banner, left at least 12 (14 - 2) from the banner's left, and its text fits its rect (wrapped or shrunk; a Label that wraps needs `autowrap_mode` on).
- A locked row: its labels are `???` and `Level N` (the second keeps `theme_type_variation` `NumberLabel`). `JournalModel.entries()` `button` for an unseen scene is `"Level N"` (not `"Reach Level N"`); no text on the screen begins with `Reach`.
- Title `TitleLabel` and the landing button read `Journal` (already true).

## F2. Guardians (test_guardians_ir374.gd)
- Rat card `RatCard`, `CountLabel`, `MoreLabel`, `PipRow` stay.
- NEW `WaitingLabel`: the line "Waiting to be woken", below `RatCard`, above every guardian card.
- NEW 11 cards named `GuardianCard_<lowercase name>` in tree order ox, tiger, rabbit, dragon, snake, horse, goat, monkey, rooster, dog, pig, anywhere under `GuardiansView` (inside the existing `Scroll`). Each card holds: `GuardianStatue` (TextureRect whose texture path ends `guardian_<name>_statue.png`), `GuardianName` (Label, the name; test compares lower case), `GuardianCount` (Label, `"{n} of 12"`; the saved count of that guardian, 0 for all in the MVP). Name, count and statue rects inside the card rect.
- Grid: 3 per row, last row of 2 left aligned on columns 1 and 2; equal widths and gaps in a row; same top y per row.
- REMOVED: `ChipRow`, every `Chip_*`, the lock picture; no node name contains `chip` or `lock`.
- `Scroll` (ScrollContainer, exists) must hold content taller than itself at 412x915 and 538x802 (the test sets `scroll_vertical` to the bar's max); `BackButton` stays outside the scroll, same rect at every scroll position, inside the view.

## F3. How to play (test_how_to_play_ir375.gd)
- Pages `SpecialsPage`, `CombosPage`, `BoostersPage`; tab buttons as today.
- Every row of a page: a Control named `Row_<n>` (any suffix after `Row_`; the banner PanelContainer) under its page. Specials 4, Combos 8, Boosters 7 (3 pre-level then 4 hero rows, in that order).
- NEW in every row: `IconSlot` (fixed width, same x and width in every row of the page, left = banner left + 14) and `RowText` (the title and text labels; same left x in every row of the page). Every Label in the row inside the banner and, except `PriceLabel`, at least 8 (10 - 2) before the banner's right edge; text fits its rect (the "Paper Crane" and "Jade Orb" second lines wrap or the banner grows).
- Combos row: `IconSlot` holds `ComboPic_0`, `ComboPlus`, `ComboPic_1`. Each `ComboPic_*` is 52 x 52 phone px; a TextureRect shows its 256 px canvas texture, NOT fitted to its visible height; meta `art_key` is a string containing the picture's key (`special_rocket_row`, `special_rocket_col`, `crane`, `firecracker`, `orb`, `rocket`...). Row keys: 1 row Rocket + column Rocket (`special_rocket_row`, `special_rocket_col`); 2 rocket + firecracker; 3 firecracker + firecracker; 4 crane + rocket; 5 crane + crane; 6 orb + a group; 7 crane + orb; 8 orb + orb. `ComboPlus` is 22 px wide, between the pictures (`assets/ui/kit/ui_plus.png`).
- Row 6's `ComboPic_1` is a 52 x 52 Control holding three `ComboMini_0..2` (meta `art_key`: rocket, firecracker, crane, left to right, inside the square).
- Boosters page: `BoostersPreHeading` ("Before a level starts (from level 16)") and `BoostersDuringHeading` ("During a level"), Labels with `font_color` `UiKit.NUMBER_RED` and font size at most `UiKit.FONT_SMALL` (OQ-399 (f) provisional); `BoostersPreLevel` (the pre-level line, name kept) and NEW `BoostersDuringLine`; `BoostersFooter` must not exist. Each row: `PriceLabel` (Label, only the number) and `PriceCoin` (TextureRect, `ui_coin.png`) side by side, not overlapping. The 4 hero rows' `IconSlot` holds a TextureRect with `assets/ui/booster_*.png`. Hero rows contain the booster name, the hero name, `level N` and the description (compared lower case with the multiplication sign as `x`).
- `data/ui/how_to_play.json` (the only home of the strings): `boosters_pre_level` = "Pick any mix. Each costs 150 coins and is placed on the board as a special piece."; NEW `boosters_during_line`, `boosters_pre_heading`, `boosters_during_heading`; `boosters_footer` REMOVED; each `boosters` entry gets `price` (100, 200, 150, 100) and its `text` as the handoff words it ("taps a piece to remove it", "smashes a 3x3 block", "clears one full line in any direction", "shuffles the board"; case and x/× free); NEW `pre_level_items` (3 entries `name`, `price` 150, `picture`); each `combos` entry gets `pictures`: Array of two art keys (the first is `["special_rocket_row", "special_rocket_col"]`).
- `HowToPlayModel`: NEW `boosters_during_line() -> String`; `boosters_footer()` removed. The scripts hold none of these strings (test_how_to_play_ir312 test 4 scans `res://src` and `res://scenes`).

## F4. Landing four heroes (test_landing_heroes_ir376.gd)
- Under `home_view` four `TextureRect` named `LandingHero_red_panda`, `LandingHero_kancil`, `LandingHero_binturong`, `LandingHero_peafowl`, all children of ONE parent; child index is the draw order (low = behind): binturong, red_panda, peafowl, kancil. `HeroPicture` and the large single Kancil are removed.
- Texture = `res://assets/heroes/<key>_idle.png` (512 px canvas). Mirror = `flip_h` (true for binturong and peafowl), NOT a negative node scale. `size` is the drawn canvas square: `HeroScale.square_side("landing", view)` for each hero, identical for all four (the test reads `min(size) / texture width` against `HERO_PICTURE_SCALE x SCREEN_FACTOR.landing x view_factor`). The picture is centred in the square (the test assumes `STRETCH_KEEP_ASPECT_CENTERED` on a square node).
- Measured on the opaque part (`Image.get_used_rect()`): centre x order red_panda < kancil < binturong < peafowl; lowest pixel y within 2 phone px for all four; each opaque rect inside the viewport; gap from Kancil's opaque right edge to Binturong's opaque left edge = 30/540 of the view width, +- 2 percent of the width (OQ-400 (b)); a negative gap (overlap) fails.
- A Label "Kancil" (the welcome box ribbon) stays on the landing page.
- `test_hero_scale_ir346.gd` 4a now looks for `LandingHero_kancil` instead of `HeroPicture`.

## Tests changed in this round
`test_journal_ir310.gd` ("Level N", no "Reach"), `test_guardians_ir311.gd` (no ChipRow; the chip assertions are gone), `test_how_to_play_ir312.gd` (new pre-level line, new during-level line, no footer, descriptions as the handoff words them), `tests/greybox/test_hero_scale_ir346.gd` (4a: `LandingHero_kancil`). New helper `tests/screens/main_pages_base.gd`.
