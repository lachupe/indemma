# tier: map
# world: readonly
extends "res://tests/test_support.gd"

# The ways into buildings drawn as a model stand on their room's side line (FEAT.224 tower entrances, 2026-11-12; the user at End of the
# Worn Trail 87: "the tower is exactly this room's east exit, so its entrance must stand at the room's east side line, facing this
# room"): tools/building_fronts_census.gd measures every front (a tower, a dark tower, a house, a hut, a chapel, a gate)
# as the window builds it, and the counts may only fall (tests/building_fronts_ratchet.json): a front off its side line,
# a front turned away from its room, a model on a spike of rock or a pedestal raised just for it. A fall prints "lower it".
#
#   ./run.sh --headless --script tests/building_fronts_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const Census = preload("res://tools/building_fronts_census.gd")
## The least height of the model over the deck it is entered from that holds a way in (bake/planes/aloft_fronts.py WAY_TALL).
const WAY_TALL: float = 3.5
const RATCHET: String = "res://tests/building_fronts_ratchet.json"
const SMALL_ROOM_HOME: StringName = &"space:inside-the-hut"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	# a bake from before the rule (mouth_seats.json without `buildings`: bake/planes/building_fronts.py) has nothing to hold yet
	var seats: Variant = JsonFile.read(BakeFolder.folder().path_join(BuildingFront.SEATS))
	if not seats is Dictionary or not (seats as Dictionary).has("buildings"):
		print("building_fronts_smoke: the bake has no building fronts yet (baked before the rule): skipped")
		check(true, "a bake before the rule: nothing to hold")
		end_test(0)
		return
	var map_path: String = MapSource.require()
	var loaded: Dictionary = open_baked_parts(map_path)
	check(not loaded.has("error"), "the map loads: %s" % str(loaded.get("error", "")))
	if loaded.has("error"):
		end_test(1)
		return
	var census: Dictionary = Census.measure(self, loaded["catalogue"], loaded["overlay"])
	var counts: Dictionary = census["counts"]
	check(int(counts["fronts"]) > 0, "the map has building fronts to measure")
	var held: Dictionary = JsonFile.read(RATCHET)
	for key: String in ["off_line", "inside", "turned", "spikes"]:
		var most: int = int(held.get(key, 0))
		if int(counts[key]) > most: print("building fronts %s: %d, held %d (report only, the user 2026-11-15)" % [key, int(counts[key]), most])
		if int(counts[key]) < most:
			print("building_fronts_smoke: %s fell to %d (held at %d): lower it" % [key, int(counts[key]), most])
	for row: Dictionary in census["rows"]:
		if bool(row.get("off_line", false)) or bool(row.get("turned", false)) or bool(row.get("spike", false)):
			print("  %-8s %-6s %-12s %-40s off %s aside %s turned %s foot %s base %s" % [row["room"], row["dir"], row["piece"], row["space"],
				row.get("off", "-"), row.get("aside", "-"), row.get("facing_error", "-"), row.get("foot", "-"), row.get("base_over_floor", "-")])
	# a rule, not a count: a model the bake MOVED (no seat laid, ADR 0216) is drawn on its floor, never inside the land (FIX.797, 7816 E)
	for row: Dictionary in census["rows"]:
		if bool(row.get("aloft", false)) and bool(row.get("drawn", true)):
			off_a_deck(row)
			continue
		if bool(row.get("moved", false)):
			check(not bool(row.get("buried", false)), "%s %s (%s, moved): land %s over its base, inside the land" % [row["room"], row["dir"], row["space"], row.get("land_over_base", "-")])
		if not is_zero_approx(float(row.get("rise", 0.0))):
			check(absf(float(row["base_over_floor"])) <= 0.3 and float(row["land_over_base"]) <= 0.5, "%s %s (%s): its base stands on the ground the bake laid at its row's rise %s: %s over it, land %s over the base" % [
				row["room"], row["dir"], row["space"], row["rise"], row["base_over_floor"], row["land_over_base"]])
	towns_alone(loaded["catalogue"], loaded["overlay"])
	kit_homes(loaded["catalogue"], loaded["overlay"], census["rows"])
	deck_doorway_rule(loaded["catalogue"], loaded["overlay"])
	print("building_fronts_smoke: %s" % JSON.stringify(counts, "", true))
	end_test(1 if failed else 0)

func off_a_deck(row: Dictionary) -> void:
	var what: String = "%s %s (%s), off a deck up a tree" % [row["room"], row["dir"], row["space"]]
	check(float(row["base_over_land"]) <= 0.3, "%s: its base hangs %s over the land" % [what, row["base_over_land"]])
	check(absf(float(row["base_over_floor"])) <= 0.3, "%s: its base stands %s off its row's rise %s" % [what, row["base_over_floor"], row["rise"]])
	if bool(row.get("moved", false)):
		return
	var want_door: bool = BuildingFront.needs_deck_doorway(str(row["model"]), float(row["tall"]), float(row["rise"]))
	check(bool(row.get("deck_doorway", false)) == want_door, "%s: deck doorway %s, wanted %s" % [what, row.get("deck_doorway", false), want_door])
	if row.has("way_over_deck"):
		check(absf(float(row["way_over_deck"])) <= 0.3, "%s: its own way in stands %s over the deck" % [what, row["way_over_deck"]])
	else:
		check(float(row["top_over_floor"]) >= WAY_TALL - 0.1, "%s: it rises %s over the deck, too low for a way in" % [what, row["top_over_floor"]])

const FLUSH: float = 0.25
const BARK_ABOVE: float = 1.0
const RECEDE: float = 0.5

func deck_doorway_rule(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var trunk: String = "res://assets/props/meshy-mapedits-b/Tree_Trunk_Giant_Chamber.glb"
	var treehouse: String = "res://assets/props/meshy-houses/Treehouse.glb"
	check(not BuildingFront.needs_deck_doorway(trunk, 8.34, 0.0), "a front on the ground needs no deck doorway")
	check(not BuildingFront.needs_deck_doorway(trunk, 8.34, 1.5), "a front raised above its room needs no deck doorway")
	check(not BuildingFront.needs_deck_doorway(trunk, 8.34, -0.2), "a front nearly flush with its deck needs no deck doorway")
	check(not BuildingFront.needs_deck_doorway(trunk, 8.34, -8.5), "a front whose top lies under its deck needs no deck doorway")
	check(BuildingFront.needs_deck_doorway(trunk, 8.34, -2.22), "a trunk whose opening is at its foot needs a deck doorway")
	check(not BuildingFront.needs_deck_doorway(treehouse, 8.0, -3.266), "a treehouse whose own opening meets the deck needs no deck doorway")
	check(BuildingFront.needs_deck_doorway(treehouse, 8.0, -6.0), "a treehouse entered above its own opening needs a deck doorway")
	var layout: MapLayout = catalogue.layout
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var checked_aloft: int = 0
	for id: StringName in SpaceRead.space_ids(layout):
		var way: Dictionary = layout.front_way(id)
		var room: String = str(way.get("room", ""))
		if room.is_empty() or not layout.ground.is_aloft(room):
			continue
		var made := LocalSpaceRoot.new()
		root.add_child(made)
		made.configure(catalogue, overlay, id, buildings, Vector3i.ZERO, MapLayout.WORLD)
		made.follow("")
		if made.icon != null and made.icon.has_meta(BuildingFront.META) and BuildingFront.rise_of(made.icon.get_meta(BuildingFront.META)) < 0.0:
			checked_aloft += 1
			var rise: float = BuildingFront.rise_of(made.icon.get_meta(BuildingFront.META))
			var placed: Transform3D = made.global_transform * made.icon.transform
			var box: AABB = ModelFooting.bounds(made.icon)
			var tall: float = box.size.y * made.icon.transform.basis.y.length()
			var deck_y: float = RectIndex.room_transform(layout, room, MapLayout.WORLD, Vector3i.ZERO).origin.y
			var want: bool = BuildingFront.needs_deck_doorway(str(made.icon.get_meta("model", "")), tall, rise)
			var door_node := made.icon.get_node_or_null(BuildingFront.DECK_DOOR_NAME) as MeshInstance3D
			var dark_node := made.icon.get_node_or_null(BuildingFront.DECK_DOOR_DARK_NAME) as MeshInstance3D
			check((door_node != null and dark_node != null) == want, "%s %s (%s): deck doorway matches rule" % [room, way["dir"], id])
			if door_node != null:
				var door_foot_y: float = (placed * (door_node.transform * Vector3(0.0, door_node.mesh.get_aabb().position.y, 0.0))).y
				check(absf(door_foot_y - deck_y) <= 0.1, "%s %s (%s): deck doorway foot %.3f stands at deck %.3f" % [room, way["dir"], id, door_foot_y, deck_y])
				var proud: float = furthest_before_bark(made.icon, [door_node, dark_node])
				check(proud <= FLUSH, "%s %s (%s): deck doorway lies in the bark, %.3f before it" % [room, way["dir"], id, proud])
				var sunk: float = sunk_under_face(made.icon, [door_node, dark_node])
				check(sunk <= 0.01, "%s %s (%s): deck doorway keeps to the face over a hollow, sinks %.3f" % [room, way["dir"], id, sunk])
			var pivot: Vector3 = BuildingFront.door_of(made.icon, box)[0]
			check(absf((placed * pivot).y - deck_y) <= 0.1, "%s %s (%s): dial pivot %.3f stands at deck %.3f" % [room, way["dir"], id, (placed * pivot).y, deck_y])
			BuildingFront.mark_structure(made)
			if made.icon.has_meta(BuildingFront.STRUCTURE_META):
				var mark: Array = made.icon.get_meta(BuildingFront.STRUCTURE_META)
				for factor: float in [1.0, 0.8, 0.5, 0.3]:
					var at: Transform3D = made.global_transform * BuildingFront.sized(mark, factor)
					check(absf((at * pivot).y - deck_y) <= 0.1, "%s %s (%s): zoomed pivot at %.1f stays at deck %.3f" % [room, way["dir"], id, factor, deck_y])
					if door_node != null:
						var scaled_y: float = (at * (door_node.transform * Vector3(0.0, door_node.mesh.get_aabb().position.y, 0.0))).y
						check(absf(scaled_y - deck_y) <= 0.1, "%s %s (%s): deck doorway foot %.3f stays at deck %.3f at factor %.1f" % [room, way["dir"], id, scaled_y, deck_y, factor])
		made.free()
	check(checked_aloft >= 2, "checked aloft fronts for deck doorway and zoom scaling: %d" % checked_aloft)

func furthest_before_bark(icon: PortalIcon, door: Array) -> float:
	var shapes: Array[Array] = []
	for piece: MeshInstance3D in icon.pieces:
		if not piece in door and not Placement.is_foot(piece):
			shapes.append([GpuReadback.triangles(piece.mesh), piece.transform])
	var scale: float = icon.transform.basis.y.length()
	var start: float = ModelFooting.bounds(icon).position.z - 10.0
	var worst: float = 0.0
	for part: MeshInstance3D in door:
		for vertex: Vector3 in part.mesh.get_faces():
			var at: Vector3 = part.transform * vertex
			var nearest: float = INF
			for step: int in range(11):
				var from := Vector3(at.x, at.y + step * BARK_ABOVE / 10.0 / scale, start)
				var z: float = INF
				for entry: Array in shapes:
					var xform: Transform3D = entry[1]
					var into: Transform3D = xform.affine_inverse()
					var hit: Dictionary = (entry[0] as TriangleMesh).intersect_ray(into * from, (into.basis * Vector3.BACK).normalized())
					if not hit.is_empty():
						z = minf(z, (xform * (hit["position"] as Vector3)).z)
				nearest = minf(nearest, (z - at.z) * scale)
			worst = maxf(worst, nearest)
	return worst

func sunk_under_face(icon: PortalIcon, door: Array) -> float:
	var scale: float = icon.transform.basis.y.length()
	var worst: float = 0.0
	for part: MeshInstance3D in door:
		var columns: Dictionary = {}
		for vertex: Vector3 in part.mesh.get_faces():
			var at: Vector3 = part.transform * vertex
			var key: float = snappedf(at.x, 0.001)
			var column: Array = columns.get_or_add(key, [])
			column.append(at)
		for column: Array in columns.values():
			column.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y)
			for i: int in range(1, column.size()):
				var above: Vector3 = column[i - 1]
				var at: Vector3 = column[i]
				worst = maxf(worst, (at.z - above.z - RECEDE * (above.y - at.y)) * scale)
	return worst

func towns_alone(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var towns: int = 0
	for id: StringName in SpaceRead.space_ids(catalogue.layout):
		var way: Dictionary = catalogue.layout.front_way(id)
		if way.is_empty() or str(BuildingFront.of(catalogue, way).get("piece", "")) != BuildingFront.CITY:
			continue
		towns += 1
		var made := LocalSpaceRoot.new()
		root.add_child(made)
		made.configure(catalogue, overlay, id, buildings, Vector3i.ZERO, MapLayout.WORLD)
		var icons: int = made.get_children().filter(func(child: Node) -> bool: return child is PortalIcon).size()
		check(icons == 1, "%s %s (%s): a town drawn as its model stands alone, no arch before it: %d models" % [way["room"], way["dir"], id, icons])
		made.free()
	check(towns > 0, "the map has towns drawn as their model to measure")

func kit_homes(catalogue: MapCatalogue, overlay: MapOverlay, rows: Array) -> void:
	var held: Array[String] = HouseKitCrown.portal_ids()
	for row: Dictionary in rows:
		if row["space"] in held:
			home_stands(row, str(row["space"]))
	var layout: MapLayout = catalogue.layout
	var way: Dictionary = layout.front_way(SMALL_ROOM_HOME)
	var row: Dictionary = WayRecords.side_row(catalogue, str(way.get("room", "")), str(way.get("dir", "")))
	var inside: Dictionary = {}
	var window: Dictionary = {}
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		if str(face["room"]) != str(way.get("room", "")):
			inside = face
			window = face["window"]
	check(not inside.is_empty() and layout.scale_of(str(way.get("room", ""))) < 0.999, "%s is entered from a room drawn smaller than its cell" % SMALL_ROOM_HOME)
	var like: Array[String] = held.filter(func(id: String) -> bool:
		return HouseKitCrown.portal_plan(id).get("door_side") == inside.get("dir") and HouseKitCrown.portal_plan(id).has("way_opening"))
	check(not like.is_empty(), "a kit home opens to the %s" % str(inside.get("dir", "")))
	if inside.is_empty() or like.is_empty():
		return
	var plans: Dictionary = (JsonFile.fixed(HouseKitCrown.OUTER_PATH) as Dictionary)["spaces"]
	var plan: Dictionary = HouseKitCrown.portal_plan(like[0]).duplicate(true)
	plan.merge({"rooms": [inside["room"]], "way": row["key"], "way_opening": [window["width"], window["height"]], "leaf_kind": row["leaf"]["kind"]}, true)
	var had: bool = plans.has(str(SMALL_ROOM_HOME))
	check(not had, "%s keeps its bought model, so the test may lend it a plan" % SMALL_ROOM_HOME)
	if had:
		return
	plans[str(SMALL_ROOM_HOME)] = plan
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var made := LocalSpaceRoot.new()
	root.add_child(made)
	made.configure(catalogue, overlay, SMALL_ROOM_HOME, buildings, Vector3i.ZERO, MapLayout.WORLD)
	made.follow("")
	check(made.icon != null and made.icon.has_meta(HouseKitCrown.DOOR_FOOT_META), "%s stands as the lent kit home" % SMALL_ROOM_HOME)
	if made.icon != null and made.icon.has_meta(HouseKitCrown.DOOR_FOOT_META):
		home_stands(Census.front_of(made, made.icon, layout, str(way["room"]), str(way["dir"])), "%s with a lent plan" % SMALL_ROOM_HOME)
	made.free()
	plans.erase(str(SMALL_ROOM_HOME))

func home_stands(row: Dictionary, label: String) -> void:
	print("  kit home %s: off %s aside %s turned %s" % [label, row.get("off", "-"), row.get("aside", "-"), row.get("facing_error", "-")])
	check(absf(float(row.get("off", INF))) <= 0.1 and absf(float(row.get("aside", INF))) <= float(row.get("half", 0.0)) and float(row.get("facing_error", INF)) <= 1.0,
		"%s: its door stands on the side line and faces its room" % label)
