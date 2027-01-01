# tier: fast
extends "res://tests/test_support.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const Ring0TilesScript = preload("res://src/runtime/world/ring0_tiles.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")
const WayFixture = preload("res://tests/way_fixture.gd")

const WIDE: int = 6
const FINE: int = 48
const WEST: int = -2
const NORTH: int = 3
const ONE: String = "1:north"
const TWO: String = "2:north"
const PROBE := Vector2i(19, 20)
const SHARED := Vector2i(20, 21)

var failed: bool = false
var map: MapCatalogue
var overlay: MapOverlay
var surface: WorldSurfaceScript
var knowledge: ProfileKnowledge
var found: FoundLand
var told: Dictionary[String, Rect2] = {}
var standing: Array[Node3D] = []

func _initialize() -> void: call_deferred("run")

func room(id: String, cell: Vector3i, terrain: String, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT", "DOOR"], "outgoing": [str(exits[direction])], "door_name": "slab", "door_flags": ["HIDDEN"], "fields": {}}
	map.index_room({"room_id": id, "server_id": str(1000 + int(id)), "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": built})

func made_surface() -> WorldSurfaceScript:
	var made := WorldSurfaceScript.new()
	made.west = WEST
	made.north = NORTH
	made.east = WEST + WIDE - 1
	made.south = NORTH - WIDE + 1
	made.width = WIDE
	made.height = WIDE
	var fine := Image.create(FINE, FINE, false, Image.FORMAT_RH)
	for j: int in range(FINE):
		for i: int in range(FINE):
			fine.set_pixel(i, j, Color((FINE - j) * 0.25, 0.0, 0.0))
	made.fine = fine
	made.faces = Image.create_empty(WIDE * 2, WIDE * 2, false, Image.FORMAT_RG8)
	made.cuts = Image.create_empty(FINE, FINE, false, Image.FORMAT_R8)
	made.baked = fine
	made.heights = fine
	made.loaded = true
	return made

func write_seats() -> void:
	var seats: Dictionary = {"drawn": {ONE: {"drawn": "pocket"}, TWO: {"drawn": "knob", "hidden": true}}, "seats": {ONE: [0.0, 0.0]}, "hidden": [ONE],
		"hidden_patch": {
			ONE: {"h": "20:18=5,5,5,5;21:18=4,4,4,4", "c": "21:18=1,1", "f": "5:4=200/33,100/33", "fw": {"1": "nB2e--"}},
			TWO: {"h": "21:20=9,9", "c": "21:19=2", "f": "5:5=7/8", "fw": {"1": "sS1"}}},
		"hidden_laid": {ONE: "20:18-22 21:18-22", TWO: "21:20-23"}}
	write_file(BakeFolder.MOUTH_SEATS, seats)
	WorldPack.forget()

func write_file(name: String, data: Dictionary) -> void:
	var path: String = map.bake_folder.path_join(name)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	BakedFixture.twin(path)

func know(rooms: Array, on: bool = true) -> void:
	knowledge = ProfileKnowledge.new()
	knowledge.persist = false
	for id: String in rooms:
		knowledge.record_secret(map, id, "north", "searched")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, on)
	follow()

func follow() -> void:
	found.follow(map, surface, map.layout.ground)

func bytes() -> Array:
	return [surface.fine.get_data(), surface.cuts.get_data()]

func height_of(point: Vector2i) -> float:
	return surface.fine.get_pixel(point.x, point.y).r

func walked(point: Vector2i) -> float:
	var at: Vector2 = map.layout.ground.texel_xz(point.x, point.y)
	return map.layout.ground.land_at_point(at.x, at.y)

func stood() -> Node3D:
	var holder := Node3D.new()
	root.add_child(holder)
	standing.append(holder)
	return holder

func drawn_mouth() -> PortalIcon:
	var holder: Node3D = stood()
	var cave := LocalSpaceRoot.new()
	holder.add_child(cave)
	cave.configure(map, overlay, &"cave:test", null, Vector3i.ZERO)
	return cave.icon

func nothing_shows(said: String, way: WayObject) -> void:
	check(drawn_mouth() == null, "%s: no arch, frame or inset stands there" % said)
	check(KeptClear.mouth_approaches(map.layout, "1").is_empty(), "%s: no strip is kept bare before it" % said)
	way.refresh()
	check(not way.visible, "%s: neither leaf nor cover hangs there" % said)
	check(BuriedWays.bare(map).is_empty(), "%s: no grass or side piece is taken away" % said)

func run() -> void:
	map = MapCatalogue.new()
	overlay = MapOverlay.new()
	room("1", Vector3i(0, 0, 0), "FIELD", {"north": "3"})
	room("2", Vector3i(1, 0, 0), "FIELD", {"north": "4"})
	room("3", Vector3i(0, 1, 0), "CAVERN", {"south": "1"})
	room("4", Vector3i(1, 1, 0), "CAVERN", {"south": "2"})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"cave:test": {"rooms": ["3"], "front": "1 north", "origin": "hand", "display": "instance"}}))
	bake_made_up(map, overlay)
	write_seats()
	surface = made_surface()
	map.layout.ground.attach(surface)
	var story := HeightStory.new()
	story.data = {"rooms": {"1": {"faces": "eR1wC0"}}}
	map.layout.story = story
	var texels: PackedByteArray = surface.faces.get_data()
	var plain: Array = bytes()
	var slope: float = walked(PROBE)
	found = FoundLand.new()
	found.threaded = false
	found.changed.connect(func(areas: Dictionary[String, Rect2], _cuts: Array[Vector2i], _faced: Array[String]) -> void: told = areas)
	var near: NearWindow = NearWindow.of(map.layout.ground)
	near.follow(Vector2.ZERO)
	found.changed.connect(func(_areas: Dictionary[String, Rect2], _cuts: Array[Vector2i], _faced: Array[String]) -> void: near.renew(surface.fine, surface.cuts))

	know([])
	check(not DiscoveryPolicy.of(map).way_buried(map, "3", "north"), "a side with no way is not a buried one")
	check(bytes() == plain, "unfound: the land and the cuts are the plain ones")
	check(surface.faces.get_data() == texels, "unfound: the face texels are the plain ones")
	check_eq(str(story.faced("1").get("faces")), "eR1wC0", "unfound: the faces word is the plain one")
	check_eq(walked(PROBE), slope, "unfound: a walker stays on the slope")
	var row: Dictionary = WayFixture.row_between("1", 1, "3", {}, true, 1.4, 2.4, 0.6, true)
	var way: WayObject = WayObject.make(row, "a")
	var holder: Node3D = stood()
	var doors := WayFixture.FakeDoors.new()
	holder.add_child(doors)
	holder.add_child(way)
	way.follow(map, doors, DiscoveryPolicy.of(map))
	nothing_shows("unfound", way)
	InsideOnly.blind(way, PackedStringArray(["1"]), false)
	InsideOnly.blind(way, PackedStringArray(), false)
	InsideOnly.follow(root.get_tree(), "1")
	check(not way.visible, "unfound: the rule for who sees a leaf does not show it again")
	var house_door: WayObject = WayObject.make(WayFixture.row_between("1", 2, "2", {}), "a")
	holder.add_child(house_door)
	house_door.follow(map, doors, DiscoveryPolicy.of(map))
	house_door.visible = false
	house_door.refresh()
	check(not house_door.visible, "a house door kept from sight stays so when it is refreshed")

	var listed: Array = found.hidden
	follow()
	check(listed.size() == 2 and is_same(listed, found.hidden), "a frame in which nothing changed does not list the hidden ways again")
	var bare := MapCatalogue.new()
	bare.bake_folder = map.bake_folder.path_join("without_seats")
	found.follow(bare, surface, null)
	check(found.hidden.is_empty(), "another map has its own list of hidden ways")
	follow()
	check_eq(found.hidden, listed, "and the first map's list is back with that map")

	var land_before: GroundLand = map.layout.ground.land
	know(["1"])
	check_eq(told.keys(), [ONE], "found: the one way is told as changed")
	check(told[ONE].size.is_equal_approx(Vector2(1.0, 0.5) * Grid.SIZE), "found: only the patch's own ground is told as changed: %s" % told)
	check_eq(height_of(PROBE), 5.0, "found: the patched heights are in the land")
	check_eq(height_of(SHARED), 4.0, "found: the whole patch is written")
	check(is_equal_approx(surface.cuts.get_pixel(18, 21).r * 255.0, 1.0), "found: the patched cuts are in")
	check(walked(PROBE) != slope, "found: the walker's ground is the patched one")
	check_eq(land_before.image.get_pixel(PROBE.x, PROBE.y).r, (FINE - PROBE.y) * 0.25, "the land a running job holds is not written")
	var icon: PortalIcon = drawn_mouth()
	check(icon != null and icon.kind == "cave", "found: the mouth stands")
	check_eq(KeptClear.mouth_approaches(map.layout, "1").size(), 1, "found: its approach is kept clear")
	way.refresh()
	check(way.visible, "found: its door's object shows")
	var at: Vector2 = map.layout.ground.texel_xz(PROBE.x, PROBE.y)
	check(BuriedWays.bare_at(BuriedWays.bare(map), at.x, at.y), "found: the footprint is kept bare of grass")
	near.follow(Vector2.ZERO)
	check_eq(near.image.get_pixel(PROBE.x, PROBE.y).r, 5.0, "found: the near window reads the new land")
	side_pieces_leave(at)
	tiles_renew()
	painted_faces(story)
	check("1" in FoundLand.rooms_under(map, {ONE: Rect2(at - Vector2.ONE, Vector2.ONE * 2.0)}), "found: its room is drawn again")
	var apart: Array[String] = FoundLand.rooms_under(map, {ONE: square_at(Vector2i.ZERO), "4:south": square_at(Vector2i.ONE)})
	check("1" in apart and "4" in apart and not "2" in apart, "two ways at once: the rooms between them are not drawn again: %s" % [apart])
	check("1" in FoundLand.rooms_under(map, {"4:south": Rect2(Vector2(0.5 * Grid.SIZE, 0.0), Vector2.ONE)}), "a change on a room's very edge draws the room on both sides again")

	know([])
	check(bytes() == plain, "forgotten: plain again to the byte")
	check(surface.faces.get_data() == texels, "forgotten: the face texels are plain again to the byte")
	check_eq(str(story.faced("1").get("faces")), "eR1wC0", "forgotten: the faces word is the plain one")
	nothing_shows("forgotten", way)

	var alone: Rect2 = told[ONE]
	know([], false)
	check(told.size() == 2 and told[ONE] == alone and told[TWO] != alone, "discovery off: each way is told with its own ground: %s" % told)
	check_eq(height_of(PROBE), 5.0, "discovery off: the first patch is laid")
	check_eq(height_of(SHARED), 9.0, "discovery off: the second patch is laid over the shared point")
	var both: Array = bytes()

	check_eq(str(story.faced("1").get("faces")), "nB2sS1wC0", "discovery off: two mouths of one room merge by side")
	check_eq(str(story.data["rooms"]["1"]["faces"]), "eR1wC0", "the read story is left as it was")
	overlapping(plain, both)
	for node: Node3D in standing:
		node.free()
	standing.clear()
	found.close()
	end_test(1 if failed else 0)

func square_at(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell.x, -cell.y) * Grid.SIZE - Vector2.ONE, Vector2.ONE * 2.0)

func overlapping(plain: Array, both: Array) -> void:
	for order: Array in [["1", "2"], ["2", "1"]]:
		know([])
		check(bytes() == plain, "%s: plain before" % [order])
		know([order[0]])
		know(order)
		check(bytes() == both, "%s: both laid give one land whatever was found first" % [order])
		know([order[1]])
		var alone: float = 9.0 if order[1] == "2" else 4.0
		check_eq(height_of(SHARED), alone, "%s: the first taken back leaves the other's value" % [order])
		check_eq(height_of(PROBE), 5.0 if order[1] == "1" else (FINE - PROBE.y) * 0.25, "%s: and its own points only" % [order])
		know([])
		check(bytes() == plain, "%s: plain after" % [order])

func painted_faces(story: HeightStory) -> void:
	check_eq(surface.faces.get_pixel(5, 5).r8, 100, "found: the patched face texels are in")
	check_eq(str(story.faced("1").get("faces")), "nB2wC0", "found: one side is added, one taken, the others stay")
	check_eq(str(story.side("1", 1).get("family")), "bank", "found: the face is read as the patched one")

func side_pieces_leave(at: Vector2) -> void:
	var sides := SideDraw.new()
	sides.catalogue = map
	var rows := PackedFloat32Array()
	for x: float in [at.x, at.x + 40.0]:
		rows.append_array(PackedFloat32Array([1.0, 0.0, 0.0, x, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, at.y]))
	var left: PackedFloat32Array = sides.cleared(rows, Vector4i.ZERO, 12)
	check(left[0] == 0.0 and left[12] == 1.0, "found: a side piece on the footprint is gone, one beside it stands")
	check(sides.opened("1:north|") and not sides.opened("2:north|"), "found: the way's own face lays no bank or wall across it")
	sides.free()

func tiles_renew() -> void:
	var tiles: Node3D = Ring0TilesScript.new()
	var ground: GroundHeight = map.layout.ground
	tiles.ground = ground
	for tile: Vector2i in [Vector2i(0, -1), Vector2i(5, 5)]:
		tiles.meshes[tile] = ArrayMesh.new()
	tiles.touch(ground, [Vector2i(18, 21)] as Array[Vector2i])
	check(not tiles.meshes.has(Vector2i(0, -1)) and tiles.meshes.has(Vector2i(5, 5)), "found: only the tiles over a changed cut are made again")
	tiles.free()
