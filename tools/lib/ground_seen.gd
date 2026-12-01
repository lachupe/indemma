extends RefCounted

# The ground the player sees in a room the window draws (FIX.519): what stands, of everything drawn and visible, under the room's
# points at its floors height, and what stands over them. Not the floors terrain (PlaceFloor) nor a node's name: the triangles of
# the meshes drawn, whoever made them (the room's own floor, a frame's land, the surround, the world's land, a miniature's ground).
#
#   var seen: Dictionary = GroundSeen.measure(app, ["5096", "5405"])     # id -> a room's record (measure_room()'s)
#
# A room's points: where its player stands and four more a quarter of the room out. At each: "ground", the highest visible
# surface facing up within UNDER under and OVER over the floor there (the floor itself, or the land it stands on), and "cover", a
# ground-like surface (a floor, a land, a surround: GROUND_LIKE) facing up between OVER and HEAD over it, which stands where the
# floor should be seen. A room of water wants its water: a sheet or a floor that draws water there.
# Verdicts: "ok"; "none" (no ground at the player's point, or at three of the five); "covered" (the same count of points covered);
# "dry" (a room of water with neither a sheet nor a floor of water); "no view" (the window drew no view of it).

## How far under and over the floor a surface still is the room's ground; how far over it a ground-like surface covers it.
const UNDER: float = 0.45
const OVER: float = 0.12
const HEAD: float = 1.8
## How far under the floor of a room of water its bed may lie, and how far from the floor its water's surface.
const BED: float = 6.0
const WATER_OFF: float = 1.6
## The room's points beside its player's (its own units, x east and z south from its middle).
const QUARTER: float = 4.5
## How many of the five points may lack ground (or be covered) in a room that is still whole: a way down's hole takes one.
const POINTS_SPARED: int = 2

## The records of `ids` as the window of `app` draws them now: id -> measure_room()'s. One pass over the meshes drawn.
static func measure(app: MapExplorer, ids: Array) -> Dictionary:
	var window: MapWindow = app.window
	var catalogue: MapCatalogue = app.catalogue
	var out: Dictionary = {}
	var points: Array[Dictionary] = []
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for id: String in ids:
		var view: MapRoomView = window.view_of(id)
		if view == null or not is_instance_valid(view) or not view.is_inside_tree():
			out[id] = {"id": id, "verdict": "no view"}
			continue
		var record: Dictionary = {"id": id, "view": view, "points": [], "water_room": GroundEdges.ground_type(catalogue, id) >= GroundEdges.TYPES["WATER"]}
		var spot: Dictionary = view.anchors.get("spot:player", {})
		var stand: Vector3 = RoomLayout.point(spot) if not spot.is_empty() else Vector3.ZERO
		for local: Vector3 in [Vector3(stand.x, 0.0, stand.z), Vector3(-QUARTER, 0.0, -QUARTER), Vector3(QUARTER, 0.0, -QUARTER),
				Vector3(QUARTER, 0.0, QUARTER), Vector3(-QUARTER, 0.0, QUARTER)]:
			var at: Vector3 = view.global_transform * Vector3(local.x, GroundHeight.in_room(view, local), local.z)
			var point: Dictionary = {"at": at, "room": record, "hits": []}
			(record["points"] as Array).append(point)
			points.append(point)
			low = low.min(Vector2(at.x, at.z))
			high = high.max(Vector2(at.x, at.z))
		out[id] = record
	if points.is_empty():
		return out
	var buckets: Dictionary = {}
	for point: Dictionary in points:
		var key := Vector2i(floori(point["at"].x / 16.0), floori(point["at"].z / 16.0))
		if not buckets.has(key):
			buckets[key] = []
		(buckets[key] as Array).append(point)
	var roots: Array[Node] = [window]
	var land: Node = app.world_terrain
	if land != null:
		roots.append(land)
	for root: Node in roots:
		for node: Node in root.find_children("*", "MeshInstance3D", true, false):
			var shown := node as MeshInstance3D
			if shown.mesh == null or not shown.is_visible_in_tree():
				continue
			var box: AABB = shown.global_transform * shown.mesh.get_aabb()
			if box.end.x < low.x or box.position.x > high.x or box.end.z < low.y or box.position.z > high.y:
				continue
			hits_of(shown, app, land, buckets, low, high)
	for id: Variant in out:
		if (out[id] as Dictionary).has("points"):
			judge(out[id])
	return out

## The hits of one mesh on the points: each triangle facing up over a point, {"y", "by", "kind", "water", "own"}.
static func hits_of(shown: MeshInstance3D, app: Node, land: Node, buckets: Dictionary, low: Vector2, high: Vector2) -> void:
	var faces: PackedVector3Array = shown.mesh.get_faces()
	if faces.is_empty():
		return
	var placed: Transform3D = shown.global_transform
	var kind: String = kind_of(shown, land)
	var water: bool = draws_water(shown)
	if veil(shown):
		return
	var by: String = str(app.get_path_to(shown))
	var owner_view: Node = shown
	while owner_view != null and not owner_view is MapRoomView:
		owner_view = owner_view.get_parent()
	for k: int in range(0, faces.size() - 2, 3):
		var a: Vector3 = placed * faces[k]
		var b: Vector3 = placed * faces[k + 1]
		var c: Vector3 = placed * faces[k + 2]
		var x0: float = minf(a.x, minf(b.x, c.x))
		var x1: float = maxf(a.x, maxf(b.x, c.x))
		var z0: float = minf(a.z, minf(b.z, c.z))
		var z1: float = maxf(a.z, maxf(b.z, c.z))
		if x1 < low.x or x0 > high.x or z1 < low.y or z0 > high.y:
			continue
		var normal: Vector3 = (b - a).cross(c - a)
		if absf(normal.y) < 0.5 * normal.length() or normal.length_squared() < 1e-9:
			continue
		for i: int in range(floori(maxf(x0, low.x) / 16.0), floori(minf(x1, high.x) / 16.0) + 1):
			for j: int in range(floori(maxf(z0, low.y) / 16.0), floori(minf(z1, high.y) / 16.0) + 1):
				for point: Dictionary in buckets.get(Vector2i(i, j), []):
					var at: Vector3 = point["at"]
					var y: float = height_in(a, b, c, at.x, at.z)
					if is_nan(y):
						continue
					(point["hits"] as Array).append({"y": y - at.y, "by": by, "kind": kind, "water": water,
						"own": owner_view != null and owner_view == (point["room"] as Dictionary)["view"]})

## The height of triangle a, b, c over (x, z), NAN where the point is not under it.
static func height_in(a: Vector3, b: Vector3, c: Vector3, x: float, z: float) -> float:
	var d: float = (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
	if absf(d) < 1e-9:
		return NAN
	var u: float = ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d
	var v: float = ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d
	var w: float = 1.0 - u - v
	if u < -1e-6 or v < -1e-6 or w < -1e-6:
		return NAN
	return u * a.y + v * b.y + w * c.y

## What a mesh is of the ground: "floor" (a room's TerrainSurface), "room" (anything else of a room's Ground), "land" (a frame's
## land), "surround" (the instance's rock, ground and sea), "world" (the world's land), "space" (a miniature's ground), "" (anything else:
## a prop, a wall, a roof).
const GROUND_LIKE: Array[String] = ["floor", "land", "surround", "world", "space"]
static func kind_of(shown: MeshInstance3D, land: Node = null) -> String:
	var node: Node = shown
	var under_ground: bool = false
	while node != null:
		if node == land:
			return "world"
		if node is InstanceSurround:
			return "land" if str(shown.get_parent().name) == "FrameLand" else "surround"
		if node is MapRoomView:
			if not under_ground:
				return ""
			return "floor" if str(shown.name) == "TerrainSurface" else "room"
		if node is LocalSpaceRoot:
			return "space" if under_ground or str(shown.name) == "Ground" else ""
		if str(node.name) == "Ground":
			under_ground = true
		node = node.get_parent()
	return ""

## Whether a mesh draws water people see as water: a floor whose terrain is water, the sea's sheet, or a body's surface
## (water_surface.gdshader with `body`). The see-through sheet over a room at the bottom of the water (the same shader without it,
## which clears round the character) is no surface: under it the bed shows, and a room drawn by it alone reads as a pit.
static func draws_water(shown: MeshInstance3D) -> bool:
	var material := shown.material_override as ShaderMaterial
	if material == null or material.shader == null:
		return false
	var path: String = material.shader.resource_path
	if path.ends_with("water_surface.gdshader"):
		var body: Variant = material.get_shader_parameter("body")
		return body != null and float(body) >= 0.5
	if path.contains("sea"):
		return true
	var terrain: Variant = material.get_shader_parameter("terrain_type")
	return str(shown.name) == "TerrainSurface" and terrain != null and int(terrain) >= GroundEdges.TYPES["WATER"]

## Whether a mesh is the see-through sheet (draws_water()): no ground and no water.
static func veil(shown: MeshInstance3D) -> bool:
	var material := shown.material_override as ShaderMaterial
	return material != null and material.shader != null and material.shader.resource_path.ends_with("water_surface.gdshader") and not draws_water(shown)

## Sets a record's "verdict", "floor" (the ground found at the player's point, over its floor; NAN none), "by" and "why".
static func judge(record: Dictionary) -> void:
	var water_room: bool = record["water_room"]
	var bare: int = 0
	var covered: int = 0
	var dry: int = 0
	var first: bool = true
	record["floor"] = NAN
	record["by"] = ""
	record["why"] = ""
	for point: Dictionary in record["points"]:
		var best: Dictionary = {}
		var cover: Dictionary = {}
		var wet: bool = false
		for hit: Dictionary in point["hits"]:
			var y: float = hit["y"]
			if hit["water"] and absf(y) <= WATER_OFF:
				wet = true
			var solid: bool = str(hit["kind"]) != "" and not (hit["water"] and str(hit["kind"]) != "floor")
			if solid and y <= OVER and y >= -(BED if water_room else UNDER) and (best.is_empty() or y > float(best["y"])):
				best = hit
			if solid and str(hit["kind"]) in GROUND_LIKE and y > OVER and y <= HEAD and (cover.is_empty() or y > float(cover["y"])):
				cover = hit
		point["ground"] = best
		point["cover"] = cover
		point["wet"] = wet
		var lacks: bool = best.is_empty() and not (water_room and wet)
		bare += 1 if lacks else 0
		covered += 1 if not cover.is_empty() else 0
		dry += 1 if water_room and not wet else 0
		if first:
			first = false
			record["floor"] = float(best["y"]) if not best.is_empty() else NAN
			record["by"] = str(best.get("by", ""))
			if lacks:
				record["verdict"] = "none"
			elif not cover.is_empty():
				record["verdict"] = "covered"
				record["why"] = "%s %.2f over the floor" % [cover["by"], float(cover["y"])]
			elif water_room and not wet:
				record["verdict"] = "dry"
	if record.has("verdict"):
		return
	if bare > POINTS_SPARED:
		record["verdict"] = "none"
	elif covered > POINTS_SPARED:
		record["verdict"] = "covered"
	elif water_room and dry > POINTS_SPARED:
		record["verdict"] = "dry"
	else:
		record["verdict"] = "ok"

## A record as one line.
static func line(record: Dictionary, catalogue: MapCatalogue) -> String:
	var id: String = record["id"]
	return "%s %s [%s %s storey %d]: %s%s%s" % [id, catalogue.rooms[id].get("name", ""), catalogue.field(id, "terrain", ""),
		catalogue.layout.frame_of(id), catalogue.layout.storey_of(id), record["verdict"],
		(", ground %.2f by %s" % [float(record.get("floor", NAN)), record.get("by", "")]) if record.has("floor") and not is_nan(float(record["floor"])) else "",
		(", " + str(record["why"])) if not str(record.get("why", "")).is_empty() else ""]
