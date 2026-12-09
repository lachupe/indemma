# tier: fast
extends "res://tests/test_support.gd"
# A door in a wall of timber look hangs the timber kit's pair of plank leaves in its doorway, never the dungeon kit's
# leaf (FEAT.144 T1b-1). Rules on synthetic rooms, no map: an INDOORS room whose walls are timber with a nameless door,
# a plain "door", and an "oakdoor" hangs timber/gate-leaf; a door whose name is cloth (a curtain) is still cloth, one named for
# stone (a stonedoor) keeps stone; a room of rough stone with a nameless door keeps the dungeon kit's leaf.
#
#   ./run.sh --headless --script tests/timber_doorway_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const EAST: int = 1

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var names: Dictionary = {"10": "", "11": "door", "12": "oakdoor", "13": "curtain", "14": "stonedoor", "15": ""}
	for id: String in names:
		var at: int = int(id) - 10
		LayoutOrder.add_room(map, id, Vector3i(0, at * 4, 0), "INDOORS", {}, {"area": "Hamlet"})
		LayoutOrder.add_room(map, str(int(id) + 10), Vector3i(1, at * 4, 0), "FIELD", {}, {"area": "Hamlet"})
		map.rooms[id]["exits"]["east"] = {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": names[id], "outgoing": [str(int(id) + 10)]}
		map.rooms[str(int(id) + 10)]["exits"]["west"] = {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": names[id], "outgoing": [id]}
		overlay.set_room_entry(id, {"materials": {"walls": "rough_stone" if id == "15" else "timber"}})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	var timber_mesh: Mesh = CaveKit.loaded("look/leaf/gate-leaf.glb", WallKitRule.look_leaf("timber", "gate").path)
	for id: String in names:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		RoomMaterials.dress(view, map, overlay)
		var leaves: Array = view.find_children("DoorLeaf", "MeshInstance3D", true, false)
		var meshes: Array = leaves.map(func(leaf: Node) -> Mesh: return (leaf as MeshInstance3D).mesh)
		var timber: bool = timber_mesh != null and timber_mesh in meshes
		var dungeon: bool = CaveKit.door_leaf() != null and CaveKit.door_leaf() in meshes
		var want: bool = id in ["10", "11", "12"]
		check(timber == want and (not want or not dungeon),
			"Door '%s' in a %s wall %s the timber pair and %s the dungeon kit's leaf (%d leaves)" % [names[id],
				"stone" if id == "15" else "timber", "hangs" if want else "does not hang", "not" if want else "may be", leaves.size()])
		check(not leaves.is_empty(), "Door '%s' has a leaf" % names[id])
		view.free()
	var cloth: String = MapPresentation.door_family("curtain")
	check(cloth == "cloth", "A curtain is cloth whatever the wall (%s)" % cloth)
	check(WallKitRule.look_leaf("rough", "") == null, "A look with no leaf of its own hangs none")
	print("Timber doorway smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
