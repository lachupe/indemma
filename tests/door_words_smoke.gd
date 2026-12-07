# tier: fast
extends "res://tests/test_support.gd"
# A door with no name takes its look from the rooms' words, and a found secret door from its surround (FEAT.144 T1b-2; the
# fixtures study's T1 acceptance, and D4, the user, 2026-11-08: "a found secret opens as a natural door with a leaf of the
# surround's material, never a built frame on a natural face"). Rules on synthetic rooms, no map: each pair is a room and one
# across its east side joined by a DOOR exit.
#
#   ./run.sh --headless --script tests/door_words_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const WayFixture = preload("res://tests/way_fixture.gd")
const EAST: int = 2

var failed: bool = false

func _initialize() -> void: call_deferred("run")

## One pair of rooms at row `row`: `here` east-door to `there`, the door named `name`, hidden or not; `words` is the first
## room's description, `across` the other's.
func pair(map: MapCatalogue, overlay: MapOverlay, row: int, here: String, there: String, name: String, hidden: bool,
		words: String = "", across: String = "") -> String:
	var id: String = str(100 + row * 2)
	var other: String = str(101 + row * 2)
	LayoutOrder.add_room(map, id, Vector3i(0, row * 4, 0), here, {}, {"description": words} if not words.is_empty() else {})
	LayoutOrder.add_room(map, other, Vector3i(1, row * 4, 0), there, {}, {"description": across} if not across.is_empty() else {})
	for ends: Array in [[id, "east", other], [other, "west", id]]:
		map.rooms[ends[0]]["exits"][ends[1]] = {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"] if hidden else [],
			"door_name": name, "outgoing": [ends[2]]}
	return id

func built(map: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	RoomMaterials.dress(view, map, overlay)
	return view

## The arch standing on the east side: a DoorArch in its group.
func arched(view: MapRoomView) -> bool:
	return view.wall_groups[EAST].get_node_or_null("DoorArch") != null

## The way WayObject draws on the east side of room `id` from the door record the rooms' words give (the bake writes the row from the same
## record, FIX.794), hung in `view`, following `doors` and the map's finds.
func hung(map: MapCatalogue, overlay: MapOverlay, view: MapRoomView, id: String, doors: Node) -> WayObject:
	var door: Dictionary = EdgeWays.door_on(map, overlay, id, EAST)
	return WayFixture.hang(view, map, doors, WayFixture.row_of_door(view, EAST, str(int(id) + 1), door, 1.4, 2.4, map), overlay)

func made_meta(way: WayObject) -> String:
	for leaf: Node in WayFixture.pieces(way):
		if leaf.has_meta("made"):
			return str(leaf.get_meta("made"))
	return ""

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var curtain: String = pair(map, overlay, 0, "INDOORS", "INDOORS", "", false, "A heavy curtain hangs in the doorway to the east.")
	var slab: String = pair(map, overlay, 1, "CAVERN", "CAVERN", "", false, "A great slab of rock blocks the way east.")
	var bars: String = pair(map, overlay, 2, "INDOORS", "INDOORS", "", false, "Iron bars close the passage east.")
	var named: String = pair(map, overlay, 3, "INDOORS", "INDOORS", "oakdoor", false, "A heavy curtain hangs in the doorway to the east.")
	var other_side: String = pair(map, overlay, 4, "INDOORS", "INDOORS", "", false, "A heavy curtain hangs in the doorway to the north.")
	var silent: String = pair(map, overlay, 5, "INDOORS", "INDOORS", "", true, "A plain hall.")
	var hedge: String = pair(map, overlay, 6, "FIELD", "FIELD", "", true, "A meadow.", "A meadow.")
	var cave: String = pair(map, overlay, 7, "CAVERN", "CAVERN", "", true, "A cave.")
	var timber: String = pair(map, overlay, 8, "INDOORS", "FIELD", "", true, "A cabin.", "A trail.")
	overlay.set_room_entry(timber, {"materials": {"walls": "timber"}})
	var handed: String = pair(map, overlay, 9, "INDOORS", "INDOORS", "", false, "A heavy curtain hangs in the doorway to the east.")
	overlay.set_room_entry(handed, {"door_looks": {"east": "rock"}})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})

	var doors := WayFixture.FakeDoors.new()
	root.add_child(doors)
	for id: String in [curtain, slab, bars, silent, hedge, cave, timber]:
		map.rooms[id]["server_id"] = id
		map.rooms[str(int(id) + 1)]["server_id"] = str(int(id) + 1)
	# (A) words in built rooms
	check(EdgeWays.look_on(map, overlay, curtain, EAST) == "cloth", "A curtain in the words: cloth look, got '%s'" % EdgeWays.look_on(map, overlay, curtain, EAST))
	var view: MapRoomView = built(map, overlay, curtain)
	var way: WayObject = hung(map, overlay, view, curtain, doors)
	check(way.shown == WayObject.LEAF and made_meta(way) == "cloth", "indoors the curtain is a hanging leaf (%s, %s)" % [way.shown, made_meta(way)])
	check(not arched(view), "with no arched frame")
	doors.open(curtain, "east", true)
	check(way.shown == WayObject.NOTHING, "and open, nothing hangs")
	view.free()

	check(EdgeWays.look_on(map, overlay, slab, EAST) == "rock", "A slab of rock in a cavern's words: rock look")
	view = built(map, overlay, slab)
	check(view.boundary_styles[EAST] == "rock", "its side stays the cavern's rock, no masonry (%s)" % view.boundary_styles[EAST])
	way = hung(map, overlay, view, slab, doors)
	check(way.shown == WayObject.LEAF and made_meta(way) == "rock", "and its leaf is rock (%s)" % made_meta(way))
	view.free()

	check(EdgeWays.look_on(map, overlay, bars, EAST) == "barred", "Iron bars in the words: barred look")
	view = built(map, overlay, bars)
	way = hung(map, overlay, view, bars, doors)
	if WayLid.bars_leaf() != null:
		var bars_mesh: Mesh = CaveKit.loaded("look/leaf/%s" % WayLid.bars_leaf().path.get_file(), WayLid.bars_leaf().path)
		check(bars_mesh != null and WayFixture.pieces(way).any(func(leaf: MeshInstance3D) -> bool: return leaf.mesh == bars_mesh), "hangs the barred leaf")
	check(overlay.opening_on(map, bars, "east").is_empty() and RoomProps.derive(map, bars).filter(func(item: Dictionary) -> bool: return PropNames.kind_of(str(item.get("name", item.get("prop", "")))) in PropNames.DOORWAY_KINDS).is_empty(),
		"and draws no portcullis prop")
	view.free()

	check(EdgeWays.look_on(map, overlay, named, EAST) != "cloth" and MapPresentation.door_family("oakdoor").is_empty(), "A name (oakdoor) beats the words")
	check(EdgeWays.look_on(map, overlay, other_side, EAST) == "", "Words of another side say nothing of this one")
	check(EdgeWays.look_on(map, overlay, handed, EAST) == "rock", "A hand's door_looks beats everything")

	# (B) secrets: the cover stands until the way is found, then the door is the surround's, as a natural door and never a built frame
	# (the user, 2026-11-08). The look is the record's (the words' and the surround's), the row's leaf.
	view = built(map, overlay, silent)
	# FIX.512 (decided by Fable, 2026-11-14; the user on 5096 and 5098: "why do we have this strange default stone slab standing
	# everywhere as default?"): a nameless secret in a built wall hangs as the wall's own door once shown, no flush slab; HIDDEN
	# decides discovery only (WayObject stands the kit's wall over it while Discovery has not shown it).
	way = hung(map, overlay, view, silent, doors)
	check(way.shown == WayObject.COVER, "A hidden door stands covered until found (%s)" % way.shown)
	DiscoveryPolicy.of(map).learn(silent, "east")
	check(way.shown == WayObject.LEAF and way.find_child(WayObject.COVER_NODE, true, false) == null, "and found, shows a leaf and no cover (%s)" % way.shown)
	check(not WayFixture.pieces(way).is_empty() and made_meta(way) != "wall" and str(EdgeWays.door_on(map, overlay, silent, EAST).get("leaf", "")) != "slab",
		"A hidden door nothing names in a built wall hangs as the wall's door, no flush slab (%s, %s)" % [made_meta(way), EdgeWays.door_on(map, overlay, silent, EAST).get("leaf", "")])
	check(not arched(view), "silent hidden in indoors: no arch")
	view.free()
	view = built(map, overlay, hedge)
	way = hung(map, overlay, view, hedge, doors)
	DiscoveryPolicy.of(map).learn(hedge, "east")
	check(way.shown == WayObject.LEAF and made_meta(way).begins_with("growth") and not arched(view), "A hidden door in a hedge is growth with no arch (%s)" % made_meta(way))
	view.free()
	check(EdgeWays.look_on(map, overlay, cave, EAST) == "rock", "A hidden door nothing names in cave rock is rock")
	view = built(map, overlay, cave)
	way = hung(map, overlay, view, cave, doors)
	DiscoveryPolicy.of(map).learn(cave, "east")
	check(way.shown == WayObject.LEAF and made_meta(way) == "rock", "a rock leaf in the cave's own rock, not a dressed arch (%s)" % made_meta(way))
	check(view.boundary_styles[EAST] == "rock", "on a side of rock (%s)" % view.boundary_styles[EAST])
	view.free()
	view = built(map, overlay, timber)
	way = hung(map, overlay, view, timber, doors)
	DiscoveryPolicy.of(map).learn(timber, "east")
	check(not arched(view) and way.shown == WayObject.LEAF and not WayFixture.pieces(way).is_empty() and made_meta(way) != "wall",
		"A hidden door in a timber wall is the wall's door, no flush slab and no stone arch (%s)" % made_meta(way))
	view.free()
	doors.queue_free()
	print("Door words smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
