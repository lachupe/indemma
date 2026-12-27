# tier: fast
extends "res://tests/test_support.gd"

# A forest's way in (MapLayout.ICONS "thicket"; the user, 2026-10-18, MAPEDIT.63, of the Decomposed Cottage: "Needs some
# forest-instance type of entrance"). Synthetic: no map.
#
#   - LayoutPlacement.forest_entrance() and SpaceKind's forest rung, through LayoutSpaces.apply_spaces() on a made-up map: a portal entered from a FOREST
#     room whose icon its rooms guess is a thicket with the variant its rooms' words pick -- the Decomposed Cottage's
#     words a fallen trunk with the ruin behind, a spider's lair under the trees (CAVERN, webs) a web-hung opening, the
#     Hidden Stream (beneath the forest floor, roots) a mouth among roots, the Avenue of Black Willows an opening in the
#     willows, the Cave-like Bower a bower; a cave entered from the hills and a cave whose words say a hillside's rock
#     mouth stay a stone cave; a woodcutter's hut of INDOORS rooms stays a house; a hand's icon wins, and a hand's
#     "thicket" takes its variant from the words;
#   - PortalIcon.build_thicket(): each variant builds pieces, its dark opening at the front (-Z) with no brush across
#     it, no taller than the trees round it (PortalIcon.THICKET_TALLEST), within its footprint.
#
#   ./run.sh --headless --script tests/forest_portal_smoke.gd

const SpaceFixture = preload("res://tests/space_fixture.gd")
const VARIANTS: Array[String] = ["thicket", "fallen_trunk", "willows", "web", "bower", "roots"]
## The words of the batch's rooms (adra.xml, 2026-10-18), shortened.
const COTTAGE: String = "Two and a half walls and a narrow, unoccupied floor space between the invading bushes, vines and a massive, fallen tree trunk is all that is left of this cottage."
const LAIR_TUNNEL: String = "This dark, narrow tunnel between the huge trunks and interwoven branches has sticky walls made of spider webs."
const LAIR: String = "Thick, large, white web covers the ceiling where three different mummified bodies have been spun up within the web. The extensive floor is of clean, flat rock."
const STREAM: String = "This narrow tunnel runs a few feet beneath the forest floor of Mirkwood. Thick roots poke through the roof, making the low tunnel even lower."
const WILLOWS: String = "A twisting and narrow pathway exists between an exceptionally dense and bushy cluster of black willow trees."
const BOWER: String = "This dark bower deep within the forest looks amazingly like a cave, a strange cave where the surfaces are of living wood, not stone."
## Eleven more rooms of a wood, to make a space of twelve that its rooms guess a gate.
const FOREST_FILL: Array = [["FOREST", "In the Outpost", "Trees."], ["FOREST", "In the Outpost", "Trees."], ["FOREST", "In the Outpost", "Trees."],
	["FOREST", "In the Outpost", "Trees."], ["FOREST", "In the Outpost", "Trees."], ["FOREST", "In the Outpost", "Trees."],
	["FOREST", "In the Outpost", "Trees."], ["FOREST", "In the Outpost", "Trees."], ["FOREST", "In the Outpost", "Trees."],
	["FOREST", "In the Outpost", "Trees."], ["FOREST", "In the Outpost", "Trees."]]
const HILL_CAVE: String = "The mouth of the cave opens in the rocky hillside, a low arch of grey stone."

var failed: bool = false
var scratch: Array[String] = []

func run() -> void:
	word_checks()
	layout_checks()
	model_checks()
	ring_ground_checks()
	for path: String in scratch:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	end_test(1 if failed else 0)

## The variant from the words alone (LayoutPlacement.forest_variant()).
func word_checks() -> void:
	var cases: Array[Array] = [["FOREST", false, COTTAGE, "fallen_trunk"], ["CAVERN", true, LAIR_TUNNEL + " " + LAIR, "web"],
		["CAVERN", true, STREAM, "roots"], ["FOREST", false, WILLOWS, "willows"], ["FOREST", false, BOWER, "bower"],
		["FOREST", false, "Dense thorn-bushes press in on every side.", "thicket"], ["CAVERN", true, HILL_CAVE, ""],
		["CAVERN", true, "A damp cave, dark and cold.", ""], ["INDOORS", false, "A small hut of logs.", ""],
		["FOREST", false, "Thick brambles and fallen trees have closed off this area; webs of spiders hang high.", "fallen_trunk"]]
	for entry: Array in cases:
		var said: String = LayoutPlacement.forest_variant(str(entry[0]), bool(entry[1]), str(entry[2]).to_lower())
		check(said == str(entry[3]), "%s rooms saying \"%s...\" are %s: %s" % [entry[0], str(entry[2]).left(40), entry[3], said])
	# The rooms' names come first: an avenue of willows whose description tells of spiders' webs is the willows.
	var avenue: String = LayoutPlacement.forest_variant("FOREST", false, (WILLOWS + " Spider webs hang between the willow trunks.").to_lower(),
		"avenue of black, wild willows")
	# Drawn other than as a portal, a space keeps the icon its rooms gave it (SpaceKind's forest rung; tests/space_kind_smoke.gd holds the rungs).
	var miniature: Dictionary = SpaceKind.of({}, {}, "X", "house", {"forest": true, "display": "miniature"})
	check(str(miniature["icon"]) == "house" and str(miniature["rung"]) == "rooms", "a miniature keeps its rooms' icon: %s" % [miniature])
	check(avenue == "willows", "the Avenue of Black, Wild Willows, its webs notwithstanding, is the willows: %s" % avenue)

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, room_name: String, words: String = "") -> void:
	map.index_room({"room_id": id, "server_id": str(7000 + int(id)), "name": room_name,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain], "description": [words]}, "exits": {}})

func both(map: MapCatalogue, a: String, direction: String, b: String) -> void:
	map.room_table.set_exit(a, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [b]})
	map.room_table.set_exit(b, MapPresentation.opposite(direction), {"flags": ["EXIT"], "door_flags": [], "door_name": "",
		"outgoing": [a]})

## Each case a space of its own north of its anchor room, far enough apart: [id, the anchor's terrain, the rooms
## [terrain, name, words], a hand's icon or "", the icon and the variant expected].
func layout_checks() -> void:
	var cases: Array[Array] = [
		["cottage", "FOREST", [["FOREST", "Decomposed Cottage within Dense Vegetation", COTTAGE]], "", "thicket", "fallen_trunk"],
		["lair", "FOREST", [["TUNNEL", "Dark, Narrow Tunnel", LAIR_TUNNEL], ["CAVERN", "A Webbed Spider Lair", LAIR]], "", "thicket", "web"],
		["stream", "FOREST", [["CAVERN", "Hidden Stream", STREAM]], "", "thicket", "roots"],
		["willows", "FOREST", [["FOREST", "Avenue of Black, Wild Willows", WILLOWS]], "", "thicket", "willows"],
		["bower", "FOREST", [["FOREST", "The Cave-like Bower", BOWER]], "", "thicket", "bower"],
		["hillcave", "HILLS", [["CAVERN", "A Damp Cave", "A damp cave, dark and cold."]], "", "cave", ""],
		["rockmouth", "FOREST", [["CAVERN", "A Cave in the Hillside", HILL_CAVE]], "", "cave", ""],
		["woodcutter", "FOREST", [["INDOORS", "A Woodcutter's Hut", "A small hut of logs, a fire in its hearth."]], "", "house", ""],
		["handhouse", "FOREST", [["FOREST", "The Cave-like Bower", BOWER]], "house", "house", ""],
		["handthicket", "FIELD", [["FOREST", "Avenue of Black, Wild Willows", WILLOWS]], "thicket", "thicket", "willows"],
		["brush", "BRUSH", [["FOREST", "Avenue of Black, Wild Willows", WILLOWS]], "", "thicket", "willows"],
		["brushcave", "BRUSH", [["CAVERN", "Hidden Stream", STREAM]], "", "cave", ""],
		["outpost", "FOREST", [["FOREST", "Orkish Outpost", "Around the outpost there is a wooden palisade of sharpened stakes."]] + FOREST_FILL, "", "gate", ""]]
	var map := MapCatalogue.new()
	var spaces: Dictionary = {}
	for i: int in range(cases.size()):
		var entry: Array = cases[i]
		var anchor: String = str(1000 + i * 100)
		add_room(map, anchor, Vector3i(i * 6, 0, 0), str(entry[1]), "A Wood" if str(entry[1]) == "FOREST" else "Open Ground")
		var rooms: Array = []
		var before: String = anchor
		for j: int in range((entry[2] as Array).size()):
			var room: Array = entry[2][j]
			var id: String = str(1000 + i * 100 + j + 1)
			add_room(map, id, Vector3i(i * 6, j + 1, 0), str(room[0]), str(room[1]), str(room[2]))
			both(map, before, "north", id)
			before = id
			rooms.append(id)
		var front: String = anchor + " north"
		var space: Dictionary = {"rooms": rooms, "front": front, "display": "instance", "origin": "hand",
			"portals": {front: {"at": [i * 6, 1], "size": [1, 1]}}}
		if not str(entry[3]).is_empty():
			space["icon"] = str(entry[3])
		spaces["space:test:" + str(entry[0])] = space
	var file: String = "user://forest-portal-%d.json" % OS.get_process_id()
	scratch.append(file)
	AtomicFile.write_text(file, JSON.stringify(SpaceFixture.file(spaces)))
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [file], map), "the layer of made-up spaces loads: %s" % overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), SpaceRulesLoad.derive(map, overlay, false), OverlayPositions.room_positions(overlay))
	for entry: Array in cases:
		var record: Dictionary = map.layout.space(StringName("space:test:" + str(entry[0])))
		check(str(record.get("icon", "")) == str(entry[4]) and str(record.get("variant", "")) == str(entry[5]),
			"%s (anchor %s, %s) is a %s %s: %s %s, by the %s" % [entry[0], entry[1], (entry[2][0] as Array)[1], entry[4], entry[5],
				record.get("icon"), record.get("variant", ""), record.get("icon_by")])
	var cottage: Dictionary = map.layout.space(&"space:test:cottage")
	check(bool(cottage.get("ruin", false)) and str(cottage.get("icon_rooms", "")) == "house",
		"the cottage shows its ruined walls behind, over the house its rooms gave: %s %s" % [cottage.get("ruin"), cottage.get("icon_rooms")])
	var lair: Dictionary = map.layout.space(&"space:test:lair")
	check(str(lair.get("icon_rooms", "")) == "cave" and str(lair.get("kind", "")) == "cave" and not bool(lair.get("ruin", true)),
		"the spider's lair was a cave by its rooms and stays a cave inside (its kind): %s %s" % [lair.get("icon_rooms"), lair.get("kind")])
	check(not map.layout.space(&"space:test:bower").get("ruin", true), "a bower's walls of living wood are no ruin")

func ring_ground_checks() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", "A Yard")
	add_room(map, "2", Vector3i(0, 1, 0), "FIELD", "Below a Tower")
	add_room(map, "3", Vector3i(0, 1, 1), "FOREST", "Lookout in the Trees")
	add_room(map, "4", Vector3i(0, 1, -1), "CAVERN", "Storage Cave")
	both(map, "1", "north", "2")
	both(map, "2", "up", "3")
	var found: Array = ["1", "2", "3", "4"].map(func(id: String) -> bool: return Settlements.stands_on_ground(map, id))
	check(found == [true, true, false, false], "a palisade stands on ground, not in a cave or round a perch: %s" % [found])

func model_checks() -> void:
	for size: float in [16.0, 7.0]:
		for variant: String in VARIANTS:
			for ruin: bool in ([true, false] if variant == "fallen_trunk" else [false]):
				var icon := PortalIcon.new()
				root.add_child(icon)
				icon.build({"id": StringName("space:test:" + variant), "icon": "thicket", "icon_by": "rooms", "variant": variant, "ruin": ruin,
					"front_fit": SpaceSchema.spot_fit(Vector2(0.0, size), Vector2.ONE * size, 180.0)}, {})
				var what: String = "%s%s on %s" % [variant, " with its ruin" if ruin else "", size]
				var names: Array = icon.pieces.map(func(piece: MeshInstance3D) -> String: return str(piece.get_meta("label", "")))
				check(icon.pieces.size() >= 8 and "Opening" in names and "Brush" in names, "%s has its opening and its growth: %d pieces" % [what, names.size()])
				check(not ruin or "Wall" in names, "%s has the ruin's walls behind" % what)
				var box: AABB = icon.extent
				check(box.end.y <= PortalIcon.THICKET_TALLEST + 0.01 and box.end.y > 1.2, "%s stands no taller than the trees round it: %.2f" % [what, box.end.y])
				check(box.position.x >= -size * 0.5 and box.end.x <= size * 0.5 and box.position.z >= -size * 0.5 and box.end.z <= size * 0.5,
					"%s stands within its footprint: %s" % [what, box])
				var opening: MeshInstance3D = icon.get_node_or_null("Opening") as MeshInstance3D
				if opening == null:
					icon.free()
					continue
				var hole: AABB = opening.transform * opening.mesh.get_aabb()
				var growth := Vector3.ZERO
				var count: int = 0
				var blocked: Array[String] = []
				var sight_y: float = maxf(hole.end.y * 0.5, 0.2)
				for piece: MeshInstance3D in icon.pieces:
					if str(piece.get_meta("label", "")) in ["Brush", "Wall"]:
						var at: AABB = piece.transform * piece.mesh.get_aabb()
						growth += at.get_center()
						count += 1
						if at.intersects_segment(Vector3(0.0, sight_y, box.position.z - 2.0), Vector3(0.0, sight_y, hole.get_center().z)):
							blocked.append(str(at))
				growth /= maxf(count, 1.0)
				check(hole.get_center().z < growth.z and absf(hole.get_center().x) < 0.01, "%s opens at its front, towards -Z: the opening at %.2f, its growth round %.2f" % [
					what, hole.get_center().z, growth.z])
				check(blocked.is_empty(), "%s: no brush stands across the way in: %s" % [what, blocked])
				icon.free()
