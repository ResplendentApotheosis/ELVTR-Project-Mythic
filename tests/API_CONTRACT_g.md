# API contract g (31 Dec 2026): IR-377, IR-378

No new API. IR-377 uses data/tutorial/prompts.json, PromptBubble.line_count()/text_block_rect() (already in contract b section S).
IR-378 uses the landing nodes of contract f section F4: TextureRect `LandingHero_<key>` (red_panda, kancil, binturong, peafowl), one shared parent, child index = draw order
(binturong < kancil < red_panda, binturong < peafowl), flip_h true for binturong and peafowl. Needed values: HeroScale.SCREEN_FACTOR["landing"] = 0.78 (drawn 0.819).
Tests measure opaque pixels (alpha > 0.5 of assets/heroes/<key>_idle.png). If the four cannot meet feet/gap/overlap/inside-viewport at 0.78 the tests fail with numbers; report the largest passing factor.
