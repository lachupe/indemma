# tier: fast
extends "res://tests/test_support.gd"

# A tent's walls of cloth (TODO Y.21, decided 2026-10-05: "tents with hide walls get cloth walls"; wire what's read,
# package 5). On made-up rooms (no map):
#
# - MaterialRule.tent_look() hangs the readings' `hide` walls as canvas or as leather by the words their evidence
#   quotes, and leaves a padded or upholstered lining (a building's, not a tent) to the kit's walls;
# - over the shipped layer (data/overlays/readings_materials.json) every `hide` room is canvas, leather or such a lining;
# - WallPieces' canvas and leather pieces are the kit's module (width, height, the back on the boundary), the doorway
#   faced both ways within the arch's span, shared, told from the kit's;
# - the bake's face facts (KitFace.of()): a canvas tent's faces of its walls are canvas, the face towards the unlisted room beside it stays the
#   kit's; a leather tent's are leather; a padded room keeps the kit's.
#
#   ./run.sh --headless --script tests/tent_walls_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_rule()
	check_layer()
	if not WallKits.available("worked"):
		print("Tent walls smoke: the dungeon kit is not installed; the walls were not checked")
	else:
		check_pieces()
		check_rooms()
	print("Tent walls smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_rule() -> void:
	var cases: Dictionary = {
		'reading (Y.21): walls hide (stated) canvas: "limits of the canvas walls"; floor rushes (stated) straw': MaterialRule.CANVAS,
		'reading (Y.21): walls hide (desc) "the tent walls are threadbare and tears"': MaterialRule.CANVAS,
		'reading (Y.21): walls hide (stated) coarse canvas and hard leather: "tent made of coarse canvas"': MaterialRule.CANVAS,
		'reading (Y.21): walls hide (stated) oiled leather: "leather tent\'s oiled walls"; floor earth': MaterialRule.LEATHER,
		'reading (Y.21): walls hide (stated) leather skins: "Leather skins line the walls"': MaterialRule.LEATHER,
		'reading (Y.21): walls hide (building) as The Training Room, 1 step away, soft padded leather plates': "",
		'reading (Y.21): walls hide (stated) soft padded leather plates: "upholstered with soft, padded leather"': "",
	}
	for evidence: String in cases:
		check(MaterialRule.wall_look({"walls": "hide", "evidence": evidence}) == cases[evidence],
			"%s hangs as %s: %s" % [evidence.left(70), cases[evidence], MaterialRule.wall_look({"walls": "hide", "evidence": evidence})])
	check(MaterialRule.wall_look({"walls": "timber"}) == MaterialRule.TIMBER, "Timber stays timber")
	check(MaterialRule.CANVAS in MaterialRule.PIECE_LOOKS and MaterialRule.LEATHER in MaterialRule.PIECE_LOOKS, "WallPieces builds both cloths")

func check_layer() -> void:
	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/readings_materials.json"))
	check(layer is Dictionary, "The materials layer parses")
	if not layer is Dictionary:
		return
	var counts: Dictionary = {}
	for key: String in (layer as Dictionary).get("rooms", {}):
		var said: Variant = (layer["rooms"][key] as Dictionary).get("materials")
		if said is Dictionary and str((said as Dictionary).get("walls", "")) == "hide":
			var look: String = MaterialRule.wall_look(said)
			counts[look] = int(counts.get(look, 0)) + 1
	check(int(counts.get(MaterialRule.CANVAS, 0)) >= 10 and int(counts.get(MaterialRule.LEATHER, 0)) >= 8,
		"The layer's tents hang in canvas and leather: %s" % str(counts))
	print("Tent walls smoke: hide rooms by look %s" % str(counts))

func check_pieces() -> void:
	var kit: AABB = CaveKit.mesh("wall", "worked").get_aabb()
	for look: String in [MaterialRule.CANVAS, MaterialRule.LEATHER]:
		var wall: AABB = WallPieces.mesh("wall", look).get_aabb()
		check(absf(wall.size.x - kit.size.x) < 0.02 and wall.end.y <= kit.end.y + 0.01 and wall.end.y > kit.end.y - 0.25
			and absf(wall.position.y) < 0.01 and wall.end.z <= 0.001 and wall.position.z > -kit.size.z - 0.001,
			"The %s wall is the kit's module: %s against %s" % [look, wall, kit])
		check(absf(WallPieces.mesh("wall_half", look).get_aabb().size.x - 2.0) < 0.02, "and its half is half as wide")
		var detail: AABB = WallPieces.mesh("wall_detail", look).get_aabb()
		check(detail.end.z <= 0.001 and absf(detail.size.x - kit.size.x) < 0.02, "and its variant too: %s" % detail)
		var gate: AABB = WallPieces.mesh("gate", look).get_aabb()
		check(gate.position.x >= -2.21 and gate.end.x <= 2.21 and gate.position.z < 0.0 and gate.end.z > 0.0,
			"and its doorway is faced both ways within the arch's span: %s" % gate)
		check(WallPieces.mesh("wall", look) == WallPieces.mesh("wall", look) and WallPieces.is_piece(WallPieces.mesh("wall", look))
			and not WallPieces.is_model(WallPieces.mesh("wall", look)), "and is shared, built here, told from the kit's")
	check(WallPieces.mesh("wall", MaterialRule.CANVAS) != WallPieces.mesh("wall", MaterialRule.LEATHER), "Canvas and leather are two meshes")

func check_rooms() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "3", Vector3i(3, 0, 0), "INDOORS")
	LayoutOrder.add_room(map, "4", Vector3i(5, 0, 0), "INDOORS")
	var overlay: MapOverlay = RoomLook.adopt(LayoutOrder.empty_overlay())
	overlay.set_room_entry("1", {"materials": {"walls": "hide", "how": {"walls": "stated"},
		"evidence": 'reading (Y.21): walls hide (stated) canvas: "This peaked canvas tent creates"'}})
	overlay.set_room_entry("3", {"materials": {"walls": "hide", "how": {"walls": "stated"},
		"evidence": 'reading (Y.21): walls hide (stated) leather: "tan leather walls"'}})
	overlay.set_room_entry("4", {"materials": {"walls": "hide", "how": {"walls": "stated"},
		"evidence": 'reading (Y.21): walls hide (stated) soft padded leather plates: "upholstered with soft, padded leather"'}})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	# The walls are the bake's (SideDraw, FEAT.67): its own decision, KitFace.of() (the face that looks into the room), is asked here.
	var tent: Dictionary = KitFace.of(map, overlay, "1", 2)
	check(str(tent.get("look", "-")) == MaterialRule.CANVAS, "The canvas tent's own face of its east wall is canvas: %s" % tent)
	var beside: Dictionary = KitFace.of(map, overlay, "2", 0)
	check(not beside.is_empty() and str(beside.get("look", "-")).is_empty(), "and the face towards the unlisted room beside it is the kit's: %s" % beside)
	for side: int in range(4):
		var leather: Dictionary = KitFace.of(map, overlay, "3", side)
		check(str(leather.get("look", "-")) == MaterialRule.LEATHER, "The leather tent's walls are leather (side %d): %s" % [side, leather])
		var padded: Dictionary = KitFace.of(map, overlay, "4", side)
		check(not padded.is_empty() and str(padded.get("look", "-")).is_empty(), "The padded room keeps the kit's walls (side %d): %s" % [side, padded])

