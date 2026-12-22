# tier: fast
extends "res://tests/test_support.gd"

const WAY: String = "home:north|lane:south"
const TILE := Vector4i(0, 0, 0, 0)

var failed: bool = false

class OneWall extends SidePieces:
	func _init() -> void:
		loaded = true
		edges = [WAY]
		edge_index = {WAY: 0}
		closed = PackedByteArray([1])
		_walls = PackedInt32Array([-1])
		for room: String in ["home", "lane"]:
			add_room_tile(room, TILE)

	func key_of(_ways: BakedEdges, id: String, side: int) -> String:
		return WAY if "%s:%s" % [id, Grid.SIDES[side]] in WAY.split("|") else ""

func _initialize() -> void:
	call_deferred("run")

func wall(from: float, to: float, kind: String = "wall") -> Dictionary:
	return {"kind": kind, "from": from, "to": to, "face": 7.5}

func door(hiding: Array) -> Dictionary:
	var faces := {}
	for side: Array in [["a", "home", "north", 7.4], ["b", "lane", "south", -7.4]]:
		var hides: bool = side[1] in hiding
		faces[side[0]] = {"room": side[1], "dir": side[2], "frame": "world", "exit": true, "wall": "kit", "far": "lane" if side[1] == "home" else "home",
			"secret": hides, "covered": hides, "cover": {"of": "kit", "family": "worked", "kit": "", "reach": [0.7, 0.7]} if hides else null,
			"window": {"at": [0.0, side[3]], "width": 1.4, "height": 2.4, "depth": 0.6}}
	return {"key": WAY, "kind": "door", "states": ["open", "closed"], "drawer": WayObject.DRAWER, "frame": {"kind": "none"}, "faces": faces,
		"leaf": {"kind": "plank", "material": "timber", "file": "", "hinge": "a", "pivot": "left", "size": [1.4, 2.4]}}

func town(way: Dictionary, planned: bool = true) -> MapCatalogue:
	var map := MapCatalogue.new()
	var plots := {"home": [0, "INDOORS", BakedRooms.ROOFED, "north", "lane"], "lane": [1, "CITY", BakedRooms.OPEN, "south", "home"]}
	var skies := {}
	for id: String in plots:
		var plot: Array = plots[id]
		var exits := {} if way.is_empty() else {plot[3]: {"flags": ["DOOR", "EXIT"], "outgoing": [plot[4]], "door_name": "", "door_flags": ["HIDDEN"], "fields": {}}}
		map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [1, plot[0], 0],
			"fields": {"terrain": [plot[1]]}, "exits": exits})
		skies[id] = {"sky": plot[2]}
	BakedFixture.room_rows(map, skies)
	map.layout.take_grounds({"home": {"f": 0.0}, "lane": {"f": 0.0}})
	for id: String in plots:
		map.layout.rects.sizes[id] = Vector2.ONE
		map.layout.rects.centres[id] = Vector2(1.0, float((plots[id] as Array)[0]))
	map.set_meta(BakedEdges.HELD, BakedEdges.new())
	var ways := WayRecords.new()
	ways.found = true
	ways.side_rows = {} if way.is_empty() else {WAY: way}
	map.set_meta(&"way_records", ways)
	if not planned:
		return map
	var spans := [wall(-8.0, 8.0)] if way.is_empty() else [wall(-8.0, -2.0), wall(-2.0, 2.0, "gate"), wall(2.0, 8.0)]
	var beam := {"key": "north/rail", "part": "sill_beam", "shape": "box", "role": "exterior", "origin": [0.0, 1.0, 0.0], "size": [15.0, 0.3, 0.3], "material": "timber"}
	var plan := {"family": "timber_house", "miniature_ground": [beam], "frames": {"home": {"north": {"way": [], "out": 0.0, "rows": [0]}}}}
	map.derived_set(BuildingIndex.PLANS, &"current", {"owners": {"home": "home"}, "sockets": {"home": Vector2(0.0, 4.6)},
		"finishes": {"home": {"material": "plank", "lining": "plaster", "colour": "4e8a4e", "offset": [1.0, 0.0], "plan": plan}},
		"courses": {WAY: {"spans": spans, "way": way}}})
	return map

func built(map: MapCatalogue) -> Node3D:
	var tile := Node3D.new()
	SideKitDraw.new().build(OneWall.new(), tile, {"groups": {WAY: {}}, "lines": {}, "locals": {}}, map)
	return tile

func pieces_of(tile: Node3D) -> Array[String]:
	var found: Array[String] = []
	for holder: Node in tile.get_children():
		for piece: Node in holder.get_children():
			var layer := piece as MultiMeshInstance3D
			var solid := piece as MeshInstance3D
			found.append("%s %s" % [piece.name, BatchPoses.of(layer) if layer != null else [solid.mesh.get_aabb() if solid != null else AABB()]])
	found.sort()
	return found

func drawn(map: MapCatalogue) -> Array[String]:
	var tile := built(map)
	var found := pieces_of(tile)
	tile.free()
	return found

func hung(map: MapCatalogue) -> Array[WayObject]:
	var out: Array[WayObject] = []
	for face: String in ["a", "b"]:
		var way := WayObject.make(TypedRead.dict(WayRecords.sides(map), WAY), face)
		way.follow(map, null, DiscoveryPolicy.of(map))
		out.append(way)
	return out

func meshes(ways: Array[WayObject]) -> int:
	var count := 0
	for way: WayObject in ways:
		for piece: Node in way.find_children("*", "MeshInstance3D", true, false):
			count += 1 if not piece.is_queued_for_deletion() else 0
	return count

func pavement(map: MapCatalogue) -> int:
	return StreetDressing.pavement_runs("lane", map)[Grid.SIDES.find("south")].size()

func looks(map: MapCatalogue, blank: Array[String], plain: bool, said: String) -> void:
	check((drawn(map) == blank) != plain, "%s: the house wall is %s" % [said, "open at its door" if plain else "the wall of a side without a door, piece for piece"])
	var ways := hung(map)
	check((meshes(ways) > 0) == plain, "%s: the way draws %s" % [said, "its leaf" if plain else "nothing"])
	check(ways.any(func(way: WayObject) -> bool: return way.shown == WayObject.LEAF) == plain, "%s: a leaf hangs only in a known door" % said)
	check(not ways.any(func(way: WayObject) -> bool: return way.shown == WayObject.COVER), "%s: no patch of another wall stands on a house wall" % said)
	check(pavement(map) == (2 if plain else 1), "%s: the pavement %s" % [said, "opens at the door" if plain else "runs on"])
	for way: WayObject in ways:
		way.free()

func rule(hiding: Array, blank: Array[String]) -> void:
	var map := town(door(hiding))
	var policy := DiscoveryPolicy.of(map)
	for on: bool in [false, true]:
		var said := "hidden from %s, Discovery %s" % [" and ".join(PackedStringArray(hiding)), "on" if on else "off"]
		policy.configure(map, {}, on)
		looks(map, blank, not on, said + ", unfound")
		policy.learn("lane", "south")
		looks(map, blank, true, said + ", found")
		for room: String in ["home", "lane"]:
			policy.configure(map, {}, on)
			policy.visit(room)
			looks(map, blank, not on or not room in hiding, "%s, unfound, after a visit to the %s" % [said, room])

func follows(change: Callable, hiding: Array, said: String) -> void:
	var map := town(door(hiding))
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var ways := hung(map)
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.pieces = OneWall.new()
	var tile := built(map)
	tile.set_meta(&"side_posed", SideDraw.EMPTY_POSED)
	draw.add_child(tile)
	draw.built[TILE] = tile
	draw.masks[TILE] = PackedByteArray()
	draw.follow_discovery()
	check(draw.built.has(TILE), "%s: a wall drawn as it should be is not drawn again" % said)
	change.call(policy)
	draw.follow_discovery()
	check(not draw.built.has(TILE), "%s: the wall is drawn again" % said)
	for way: WayObject in ways:
		way.refresh()
	check(ways.any(func(way: WayObject) -> bool: return way.shown == WayObject.LEAF), "%s: the way standing there hangs its leaf" % said)
	for way: WayObject in ways:
		way.free()
	draw.free()

func neighbours() -> void:
	var map := town(door(["home", "lane"]), false)
	DiscoveryPolicy.of(map).configure(map, {}, true)
	var ways := hung(map)
	check(ways.all(func(way: WayObject) -> bool: return way.shown == WayObject.COVER), "A wall of no planned house keeps its cover")
	check(pavement(map) == 2, "The pavement at a wall of no planned house is as it was")
	for way: WayObject in ways:
		way.free()

func run() -> void:
	var blank := drawn(town({}))
	check(blank.any(func(piece: String) -> bool: return piece.begins_with("GroundFrame")), "A side without a door has its planned frame: %s" % [blank])
	for hiding: Array in [["home", "lane"], ["lane"], ["home"]]:
		rule(hiding, blank)
	follows(func(policy: DiscoveryPolicy) -> void: policy.learn("lane", "south"), ["home", "lane"], "Found")
	follows(func(policy: DiscoveryPolicy) -> void: policy.visit("home"), ["lane"], "The house entered")
	follows(func(policy: DiscoveryPolicy) -> void: policy.visit("lane"), ["home"], "The street entered")
	neighbours()
	print("house_secret_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
