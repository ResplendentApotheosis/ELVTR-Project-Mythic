# One content-layer obstacle (layer 2): a blocker or container such as a bramble or a pillar.
# A multi-cell obstacle is ONE BoardContent shared by every cell it covers, so it has one hp.
# Check: tests/match_resolver/test_damage_and_obstacles.gd (IR-10 pillar tests).
class_name BoardContent
extends RefCounted

var id: String = ""
var hp: int = 0
var hp_start: int = 0            # the hp it started with; a hit never changes it (IR-200: the pillar's picture stage)
var rect: Rect2i = Rect2i()      # top-left cell and size in cells
var fragment: bool = false       # true = a soul fragment is sealed inside (cocoon, IR-29)
var needs: Dictionary = {}       # harvest cart (OB05) only: tied pieces still held per colour, e.g. {"R": 3} (IR-206)
var needs_total: Dictionary = {}  # harvest cart only: the tied pieces at the start
var slots: Array[String] = []    # harvest cart only: one entry per piece tied at the start, "" once freed (IR-214)
var lit: bool = false            # old lantern shrine flag; a cart never sets it (kept so the view code still compiles)
var color: String = ""           # paper-screen lantern (OB08) only: "R", "Y", "B" or "G" (IR-74)


func _init(content_id: String = "", content_hp: int = 0, area: Rect2i = Rect2i(), has_fragment: bool = false) -> void:
	id = content_id
	hp = content_hp
	hp_start = content_hp
	rect = area
	fragment = has_fragment


## Every cell this obstacle covers.
func cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			out.append(Vector2i(x, y))
	return out
