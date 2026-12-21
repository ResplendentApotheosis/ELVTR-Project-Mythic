# The coin count-up on the win screen (IR-134): the number rises from 0 to the coins won in 1.2 s or less, and a tap shows
# the final number at once. Pure maths: it never touches the save (the coins are saved when the result is decided).
# Check: GUT tests/presentation/test_coin_tally_ir134.gd.
class_name CoinTally
extends RefCounted

const MAX_SECONDS: float = 1.2
const COINS_PER_SECOND: float = 100.0   # a small amount finishes sooner than the cap


## How long the count takes: 0 for no coins, otherwise at most 1.2 s.
static func duration(coins: int) -> float:
	if coins <= 0:
		return 0.0
	return clampf(float(coins) / COINS_PER_SECOND, 0.3, MAX_SECONDS)


## The number to show `t` seconds after the count started: starts at 0, only rises, ends exactly on `coins`.
static func value_at(coins: int, t: float) -> int:
	if coins <= 0:
		return 0
	var total: float = duration(coins)
	if t >= total:
		return coins
	if t <= 0.0:
		return 0
	var eased: float = 1.0 - pow(1.0 - t / total, 2.0)   # quick at first, slowing down as it arrives
	return mini(int(floor(float(coins) * eased)), coins)


## A tap on the screen during the count: the final number shows at once; nothing else changes.
static func tap(coins: int, _t: float) -> Dictionary:
	return {"value": coins, "screen_open": true, "button_pressed": false, "coins_change": 0}


## Only a win shows the tally.
static func visible_for(outcome: String) -> bool:
	return outcome == "win"
