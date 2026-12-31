# Pace 0.88 (branch final/visuals-v2-pace088): tests left failing on purpose

Run: the timing-related test files of 283, Godot 4.7.2, headless. Tests were NOT loosened. The owner decides by feel.

## A. Floor / rule-value breaks (rule says one number, 0.88 gives a smaller one)

| Rule | Rule value | Value at 0.88 | Test (file: test) |
|---|---|---|---|
| IR-151 Crane reaction floor | 0.35 s | 0.308 s | test_speed_caps_ir171.gd: test_IR171_a_plan_of_4_2_s_is_compressed_by_3_over_4_2_and_ends_by_3_s_keeping_the_crane_reaction |
| IR-171 Crane take-off floor / chain-step cap | 0.40 s | 0.352 s | test_plan_compress_ir171.gd: test_IR171_4a_OQ310_a_step_that_can_finish_by_3_s_plays_normally, ..._starts_at_2_8_s_with_a_0_4_s_floor_is_snapped_at_2_8_s_not_at_3_0_s, ..._would_start_after_3_s_is_snapped_no_later_than_3_s, ..._event_order_and_counts_are_unchanged_and_no_snap_is_after_3_s (the file hardcodes the 1.15 pair: floor 0.46, cap 3.45; it follows the floor, so it was not rewritten) |
| IR-171 / IR-331 Crane take-off after the 0.35 s bounce | take-off at least 0.485 s after the bounce starts | 0.443 s | test_special_bounce_ir331.gd: test_IR331_1_a_row_rocket_over_a_crane_bounces_it_right_and_the_crane_still_flies_after_0_35_s |
| IR-132 Crane flight inside a combo | at least 0.40 s | 0.396 s | test_converted_visible_ir140.gd: test_IR140_orb_plus_crane_four_converted_cranes_sit_on_their_slots_until_take_off |
| IR-139 / IR-187 (8) Orb + special: swap to last growth end | at most 0.65 s x 0.88 = 0.5725 s | 0.578 s | test_converted_visible_ir140.gd: test_IR140_orb_plus_firecracker_three_converted_firecrackers_use_the_rocket_pop_in; test_orb_projectiles_ir139.gd: test_IR139_orb_plus_rocket_seven_converted_pieces_land_within_0_30_s |
| IR-139 Orb ball lands | at most 0.30 s x 0.88 = 0.2645 s after swap | 0.270 s | test_orb_projectiles_ir139.gd: same test |
| IR-224 (OQ-311) Orb + special: first leaving after conversion | at least 0.8 s | 0.724 s | test_fall_at_pop_ir224.gd: test_IR224_T9_OQ311_a_converted_special_holds_its_cell_so_its_pop_is_the_frame_it_leaves (orb_rocket and orb_firecracker) |

Reported by the engineer but NOT seen failing in this run: swap slide 0.106 s (rule 0.12 x PACE), refused bounce 0.176 s, "1.10 x old" checks in test_pace_ir285_288.gd (the file passes at 0.88).

## B. Look like src behaviour, not a floor (engineer should look)

| What | Expected | Got | Test |
|---|---|---|---|
| Rocket + Firecracker spin and beams scaled twice? SPIN const is 0.4 but the plan plays 0.352; beam 0.35 x 0.88 = 0.308 plays 0.271 (= 0.88 squared) | spin 0.4, beam 0.308 | 0.352, 0.271 | test_rocket_firecracker_spin_ir141.gd: test_IR141_centre_of_the_board_spins_0_4_s_then_six_beams_start_together; test_no_flash_ir170.gd: test_IR170_rocket_plus_firecracker_is_swap_then_spin_with_no_flash |
| Glide fade keys are not paced: fade still starts at 0.10 s of a 0.132 s glide | alpha at free <= 0.05 | 0.393 | test_special_grow_ir187.gd: test_IR187_T9_on_the_screen_the_rocket_grows_0_4_to_1_0_the_others_glide_and_nothing_pulses_for_half_a_second |
| IR-154 Skip test: its 4-cascade move is now 1.25 s, under the 1.5 s Skip threshold (the threshold is a rule value, not paced) | > 1.5 s | 1.246 s | test_skip_any_long_plan_ir154.gd: test_IR154_a_move_with_four_cascades_... (fixture needs a longer move) |
| IR-232 T4: L15 seed 4 move 10 has 3 snapped steps (fails only at 0.88, passes at 1.15) | 0 | 3 | test_acceptance_fuzz_ir232.gd: test_IR232_T4_L15_seed_4_move_10_and_L6_seed_2_move_3_plan_at_most_2_5_s_with_no_snapped_step |
| IR-351 slow-moves report file was made at 1.15 and is stale (file 215 plans over 2.5 s, run 0) | regenerate the report | | test_slow_moves_report_ir351.gd (2 tests) |

## C. Fail at 1.15 too (come from v2-1 fall exponent 1.75, not from pace)

| Test | Failure |
|---|---|
| test_fall_start_ir337.gd (T1 x2, T5) | 17-18 late/early starts, L25 seed 1 |
| test_orb_fall_after_pop_ir355.gd: IR355_1b | 66-72 falls not within 1/60 s of their pop |
| test_no_flicker_ir179.gd: IR179_T3, T6b | L5 max 81 live pictures of 78 playable (also 1-2 same-spot frames at 1.15) |

## D. Fixed in tests (only hardcoded 1.15 / pace-bound numbers)

test_pace_ir285_288, test_crane_pictures_round5, test_fall_at_pop_ir224 (T4), test_land_bounce_ir147 (landing numbers; fall 0.25 to 0.35 x PACE_FACTOR), test_juice_switches_ir359, test_calm_board_ir166, tests/helpers/juice_switch.gd (landing defaults ON), test_no_stale_pictures_ir164 (scans the swap's own length, not a fixed 0.11 s), test_pop_scale_ir146 (cascade 0.25 to 0.40 x PACE_FACTOR).
