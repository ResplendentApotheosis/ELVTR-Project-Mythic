# withdrawn 30 Dec 2026: replaced by IR-340..343 (tests/screens/test_start_over_ir340_342.gd). The old New game button, NewGameDialog and
# HomeScreen.request_reset no longer exist; the Start over tests cover the same intent (confirm dialog, keep audio switches, erase to a new player).
# Check: run this file with -gselect=test_new_game_ir309 (one pending test).
extends GutTest


func test_IR309_withdrawn_replaced_by_IR340_to_IR343() -> void:
	pending("withdrawn 30 Dec 2026: replaced by IR-340..343")
