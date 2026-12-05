extends SceneTree

# FIX.922 slice 5 (A1, Fable 2026-12-05, conditions 3 and 4): a way whose leaf a model draws (its row's drawer "model:<...>", or a leaf way
# whose seat face a model holds: face.wall "model:<...>", which way_records.set_walls() turns into that drawer) has no WayObject leaf; the
# model is its door. Condition 3: the model shows a doorway on that face and the player walks through it, not through its wall. Condition 4:
# the way's shut or open state stays readable (a leaf the door state moves: WayLid.door_leaves(), a model's own HouseDoor or a gem's gate).
#
# For every such way, from each face's room as the game draws it (the game booted, the room asked for, the window drawn round it):
#   passage  rays across the side through the face's window (WayObject.window_transform(), on the room's ground), at three heights up to
#            a door's and three places across it, from REACH inside the room to REACH past the window's depth; each ray is clear where it
#            meets no drawn mesh but a door's leaf (and the land under a low ray). The way passes where the middle column is clear from
#            both faces (WALK_HEIGHTS: the body's height), and lists what stops the rest (the model, a room's wall, the land).
#   state    the leaves the door state swings on that way (WayLid.door_leaves() of either face's room), each opened and shut again by
#            WayLid.set_door_open() without a swing: readable where one moves.
# Prints one line per way (PASS / FAIL with the reasons) and the totals; --out= writes them as JSON. Headless, one Godot; changes no file
# but --out.
#
#   ./run.sh --headless --script tools/model_door_check.gd -- --map=MAP.xml [--out=FILE] [--keys=K1,K2] [--seat-only]
#
# --seat-only: only the ways set_walls() gives to a model's own leaf (FIX.934, by.drawer bake/model_doors.py's); without it every way a model
# draws. A way WayObject draws the leaf of is no model door: never tested. Secret faces are measured as found (DiscoveryPolicy.learn()).
# one leaf (FIX.934 slice 2, fact house.front): every leaf way WayObject draws in a model's wall (a face's wall "model:<...>") has no leaf of
#            the model's own on it too (WayLid.door_leaves() from either face's room: none), whatever --seat-only says: ONE / TWO.
# Exit 0 when every way passes or waits on FIX.935 (WAITS: walled, its leaf moving) and no way has two leaves, 1 on any other failure, 2 on
# bad arguments.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## The model-drawn ways that fail by their walling alone (FIX.935: a space's rooms, a shell or a neighbour's mesh stand across the way):
## key -> why. The list may only shrink (tests/test_door_fit.py WalledOnlyShrink); a way on it still fails if anything but the walling fails.
const WAITS: String = "res://tools/model_door_waits.json"

static func walled_waits() -> Dictionary:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(WAITS))
	return (doc as Dictionary).get("FIX.935", {}) if doc is Dictionary else {}

## Heights over the room's ground the rays cross the side at; the middle column's at WALK_HEIGHTS must be clear for the body to pass.
const HEIGHTS: Array[float] = [0.4, 1.1, 1.8]
const WALK_HEIGHTS: Array[float] = [1.1, 1.8]
## Places across the window, as shares of its half width (at most ACROSS_MOST metres off the middle).
const ACROSS: Array[float] = [-0.5, 0.0, 0.5]
const ACROSS_MOST: float = 0.6
## How far each ray runs into the room before the window and past its depth beyond it.
const REACH: float = 1.5
## Below this over the room's ground a hit on the land is the floor, not a wall.
const LAND_LOW: float = 0.6
## A drawn way's window where the row gives none (a model's own door).
const DEFAULT_WIDTH: float = 1.2

var app: MapExplorer
var _tri: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(2)
		return
	var keys: PackedStringArray = HeadlessWorld.list("keys")
	var seat_only: bool = HeadlessWorld.flag("seat-only")
	app = await HeadlessWorld.boot(self, map_path) as MapExplorer
	var rows: Dictionary = WayRecords.sides(app.catalogue)
	var chosen: Array[String] = []
	for key: Variant in rows:
		var row: Dictionary = rows[key]
		if (keys.is_empty() or str(key) in keys) and wanted(row, seat_only):
			chosen.append(str(key))
	chosen.sort()
	# A secret face is measured as found (the Coordinator, 2026-12-05: a hidden leaf is the secret working, not a missing leaf): each chosen
	# way's secret faces are learnt through the game's own path (DiscoveryPolicy.learn(), as DiscoveryController.learn_discovery_secret()
	# does), before any room is drawn, so HouseDoor.leaves_of() hands the model's leaves as it does once the player has found the door.
	var learnt: int = 0
	var walled_in: Array[String] = []
	for key: Variant in rows:
		if (keys.is_empty() or str(key) in keys) and in_model_wall(rows[key]):
			walled_in.append(str(key))
	walled_in.sort()
	for key: String in chosen + walled_in:
		for face: Variant in ((rows[key] as Dictionary).get("faces", {}) as Dictionary).values():
			var room: String = str((face as Dictionary).get("room", ""))
			var dir: String = str((face as Dictionary).get("dir", ""))
			if app.catalogue.discovery != null and app.catalogue.discovery.secret_unknown(app.catalogue, room, dir):
				learnt += 1 if app.catalogue.discovery.learn(room, dir) else 0
	print("model_door_check: %d secret faces learnt as found" % learnt)
	var walled: Dictionary = walled_waits()
	print("model_door_check: %d ways drawn by a model (%s)" % [chosen.size(), "seat only" if seat_only else "all"])
	var results: Array[Dictionary] = []
	var failed: int = 0
	for key: String in chosen:
		var result: Dictionary = await judge(key, rows[key])
		# A way FIX.935 names (WAITS, its row's reason) may fail only by its walling: passage walled, and its leaf moving
		result["waits"] = str(walled.get(key, ""))
		var excused: bool = not bool(result["pass"]) and walled.has(key) and str(result["passage"]) == "walled" \
				and str(result["state"]).begins_with("moves")
		results.append(result)
		failed += 0 if bool(result["pass"]) or excused else 1
		print("%s %s [%s] seat %s: passage %s, state %s%s%s" % ["PASS" if result["pass"] else ("WAITS" if excused else "FAIL"), key,
			result["drawer"], result["seat"], result["passage"], result["state"], "" if str(result["why"]).is_empty() else " -- " + str(result["why"]),
			(" (%s)" % result["waits"]) if excused else (" (passes: may leave %s)" % WAITS if bool(result["pass"]) and walled.has(key) else "")])
	# FIX.934 slice 2 (fact house.front): a leaf way WayObject draws in a model's wall has no leaf of the model's too (the double door at
	# 118096 north: the bake gave the leaf to WayObject, the window hung the model's own leaves on the same way).
	var twice: Array[Dictionary] = []
	for key: String in walled_in:
		var one: Dictionary = await one_leaf(key, rows[key])
		twice.append(one)
		failed += 0 if bool(one["pass"]) else 1
		print("%s %s [%s]: the model's own leaves on it %d" % ["ONE" if one["pass"] else "TWO", one["key"], one["drawer"], one["leaves"]])
	print("model_door_check: %d ways WayObject draws in a model's wall, %d with the model's leaves too" % [twice.size(),
		twice.filter(func(r: Dictionary) -> bool: return not bool(r["pass"])).size()])
	print("model_door_check: %d ways, %d pass, %d wait on FIX.935, %d fail" % [results.size(),
		results.filter(func(r: Dictionary) -> bool: return bool(r["pass"])).size(), results.size() - failed -
		results.filter(func(r: Dictionary) -> bool: return bool(r["pass"])).size(), failed])
	var out: String = HeadlessWorld.argument("out")
	if not out.is_empty():
		var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify({"ways": results, "one_leaf": twice}, "\t", true) + "\n")
		file.close()
	quit(1 if failed > 0 else 0)

## The seat face of `row`'s leaf ("a" | "b"), "" where it has no leaf.
static func seat_of(row: Dictionary) -> String:
	var leaf: Dictionary = row.get("leaf", {}) if row.get("leaf") is Dictionary else {}
	if str(leaf.get("kind", "none")) in ["none", ""]:
		return ""
	return str(leaf.get("hinge", "a"))

## Whether `row` is a leaf way a model draws: drawer "model:<...>" (WayObject draws none). `seat_only`: only the ways the side stage gives
## to a model's own leaf (FIX.934: set_walls(), by.drawer bake/model_doors.py's, the measured table), not an entrance model's own row. A way
## whose leaf WayObject draws is no model door and is never tested here.
static func wanted(row: Dictionary, seat_only: bool) -> bool:
	if seat_of(row).is_empty() or not str(row.get("drawer", "")).begins_with("model:"):
		return false
	var by: String = str((row.get("by", {}) as Dictionary).get("drawer", "")) if row.get("by") is Dictionary else ""
	return by.begins_with("bake/model_doors.py") or not seat_only

## Whether `row` is a leaf way WayObject draws (no "model:" drawer) on a side a model's wall holds (a face's wall "model:<...>").
static func in_model_wall(row: Dictionary) -> bool:
	if seat_of(row).is_empty() or str(row.get("drawer", "")).begins_with("model:"):
		return false
	for face: Variant in (row.get("faces", {}) as Dictionary).values():
		if face is Dictionary and str((face as Dictionary).get("wall", "")).begins_with("model:"):
			return true
	return false

## A way WayObject draws in a model's wall from both its faces' rooms: {key, drawer, leaves (the model's own the door state would move,
## WayLid.door_leaves()), pass (none)}.
func one_leaf(key: String, row: Dictionary) -> Dictionary:
	var leaves: int = 0
	for face: Variant in (row.get("faces", {}) as Dictionary).values():
		var room: String = str((face as Dictionary).get("room", ""))
		if not app.catalogue.rooms.has(room) or not app.navigator.request_room(room, true):
			continue
		await HeadlessWorld.view_drawn(self, app, room, 60.0)
		var view: MapRoomView = app.window.view_of(room)
		if view != null and is_instance_valid(view):
			leaves += WayLid.door_leaves(view, str((face as Dictionary).get("dir", ""))).size()
	return {"key": key, "drawer": str(row.get("drawer", "")), "leaves": leaves, "pass": leaves == 0}

## One way from both its faces' rooms: {key, drawer, seat, passage, state, pass, why, faces: {f: {...}}}.
func judge(key: String, row: Dictionary) -> Dictionary:
	var faces: Dictionary = row.get("faces", {})
	var seat: String = seat_of(row)
	var result: Dictionary = {"key": key, "drawer": str(row.get("drawer", "")), "seat": "%s %s" % [seat, str((faces.get(seat, {}) as Dictionary).get("wall", ""))],
		"faces": {}}
	var walk: bool = true
	var drawn: int = 0
	var leaves: int = 0
	var moved: int = 0
	var why: PackedStringArray = []
	for f: String in ["a", "b"]:
		if not faces.has(f):
			continue
		var face: Dictionary = faces[f]
		var room: String = str(face.get("room", ""))
		var seen: Dictionary = await from_room(room, face, row)
		(result["faces"] as Dictionary)[f] = seen
		if not bool(seen.get("drawn", false)):
			why.append("%s %s not drawn" % [f, room])
			continue
		drawn += 1
		if not bool(seen["walk"]):
			walk = false
			why.append("%s %s stopped by %s" % [f, room, ", ".join(PackedStringArray(seen["stoppers"]))])
		leaves += int(seen["leaves"])
		moved += int(seen["moved"])
	result["passage"] = "open" if walk and drawn > 0 else ("unmeasured" if drawn == 0 else "walled")
	result["state"] = "moves (%d leaves)" % leaves if moved > 0 else ("leaves that do not move" if leaves > 0 else "no leaf")
	if moved == 0:
		why.append("no leaf the door state moves")
	result["pass"] = walk and drawn > 0 and moved > 0
	result["why"] = "; ".join(why)
	return result

## The window of `face` seen from its room `room` as the game draws it: {drawn, walk, open (clear rays / rays), stoppers, leaves, moved}.
func from_room(room: String, face: Dictionary, row: Dictionary) -> Dictionary:
	if not app.catalogue.rooms.has(room) or not app.navigator.request_room(room, true):
		return {"drawn": false}
	await HeadlessWorld.view_drawn(self, app, room, 60.0)
	var view: MapRoomView = app.window.view_of(room)
	if view == null or not is_instance_valid(view):
		return {"drawn": false}
	# The window stood on its room's ground as WayObject stands it (stand_on()): the game's one ground reading.
	var stand := WayObject.new()
	stand.transform = WayObject.window_transform(face)
	stand.stand_on(Placement.view_ground(view))
	var at: Transform3D = view.global_transform * stand.transform
	stand.free()
	var out: Vector3 = at.basis.z.normalized()
	var across: Vector3 = at.basis.x.normalized()
	var window: Dictionary = face.get("window", {}) if face.get("window") is Dictionary else {}
	var opening: Dictionary = row.get("opening", {}) if row.get("opening") is Dictionary else {}
	var wide: float = float(opening.get("width", window.get("width", DEFAULT_WIDTH)))
	var deep: float = float(window.get("depth", 0.6))
	var meshes: Array[GeometryInstance3D] = drawn_meshes()
	var clear: int = 0
	var rays: int = 0
	var walk: bool = true
	var stoppers: Array[String] = []
	for h: float in HEIGHTS:
		for share: float in ACROSS:
			var off: float = clampf(share * wide * 0.5, -ACROSS_MOST, ACROSS_MOST)
			var middle: Vector3 = at.origin + across * off + Vector3.UP * h
			var hit: String = first_hit(meshes, middle - out * REACH, middle + out * (deep + REACH), h)
			rays += 1
			if hit.is_empty():
				clear += 1
				continue
			if not hit in stoppers:
				stoppers.append(hit)
			if is_zero_approx(share) and h in WALK_HEIGHTS:
				walk = false
	var leaves: Array[MeshInstance3D] = WayLid.door_leaves(view, str(face.get("dir", "")))
	var moved: int = 0
	for leaf: MeshInstance3D in leaves:
		var shut: Transform3D = leaf.transform
		WayLid.set_door_open(view, str(face.get("dir", "")), true, false)
		if not leaf.transform.is_equal_approx(shut):
			moved += 1
		WayLid.set_door_open(view, str(face.get("dir", "")), false, false)
	return {"drawn": true, "walk": walk, "open": "%d/%d" % [clear, rays], "stoppers": stoppers, "leaves": leaves.size(), "moved": moved,
		"at": [snappedf(at.origin.x, 0.01), snappedf(at.origin.y, 0.01), snappedf(at.origin.z, 0.01)], "width": wide, "depth": deep}

## Every mesh the game draws now (visible in the tree), meshes and multimeshes.
func drawn_meshes() -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	for node: Node in app.find_children("*", "GeometryInstance3D", true, false):
		var each := node as GeometryInstance3D
		if not each.is_visible_in_tree():
			continue
		if each is MeshInstance3D and (each as MeshInstance3D).mesh != null or each is MultiMeshInstance3D and (each as MultiMeshInstance3D).multimesh != null \
				and (each as MultiMeshInstance3D).multimesh.mesh != null:
			found.append(each)
	return found

## What the segment `from`-`to` meets first among `meshes`, as "kind name" (owner()), "" where nothing but a door's leaf, or the land under
## a low ray (`h` under LAND_LOW), stands on it.
func first_hit(meshes: Array[GeometryInstance3D], from: Vector3, to: Vector3, h: float) -> String:
	var best: float = INF
	var name: String = ""
	var box := AABB(from, Vector3.ZERO).expand(to).grow(0.05)
	for each: GeometryInstance3D in meshes:
		if not each.get_aabb().is_finite() or not (each.global_transform * each.get_aabb()).intersects(box):
			continue
		if is_leaf(each):
			continue
		var who: String = owner_of(each)
		if who.begins_with("land") and h < LAND_LOW:
			continue
		var d: float = segment_hit(each, from, to)
		if d < best:
			best = d
			name = who
	return name

## How far along `from`-`to` it meets `each`'s triangles (INF for not at all).
func segment_hit(each: GeometryInstance3D, from: Vector3, to: Vector3) -> float:
	var places: Array[Transform3D] = []
	var mesh: Mesh = null
	if each is MeshInstance3D:
		mesh = (each as MeshInstance3D).mesh
		places.append(each.global_transform)
	else:
		var multi: MultiMesh = (each as MultiMeshInstance3D).multimesh
		mesh = multi.mesh
		var box := AABB(from, Vector3.ZERO).expand(to).grow(0.05)
		for i: int in range(multi.instance_count):
			var place: Transform3D = each.global_transform * multi.get_instance_transform(i)
			if (place * mesh.get_aabb()).intersects(box):
				places.append(place)
	var best: float = INF
	for place: Transform3D in places:
		var into: Transform3D = place.affine_inverse()
		var hit: Dictionary = triangles(mesh).intersect_segment(into * from, into * to)
		if not hit.is_empty():
			best = minf(best, from.distance_to(place * (hit["position"] as Vector3)))
	return best

func triangles(mesh: Mesh) -> TriangleMesh:
	var key: int = mesh.get_instance_id()
	if not _tri.has(key):
		_tri[key] = mesh.generate_triangle_mesh()
	return _tri[key]

## Whether `each` is a door's leaf (the way's own leaf, a model's HouseDoor, a gem's gate): it shuts the way, it is no wall.
static func is_leaf(each: Node) -> bool:
	var node: Node = each
	while node != null:
		if node.has_meta(Door.META) or str(node.name).begins_with("DoorLeaf") or node is WayObject:
			return true
		node = node.get_parent()
	return false

## What `each` belongs to: "model <space>" (a PortalIcon), "space <id>" (a LocalSpaceRoot), "room <id>" (a MapRoomView), "land" (the
## world's terrain), else its parent's name.
func owner_of(each: Node) -> String:
	var node: Node = each
	while node != null and node != app:
		if node is PortalIcon:
			return "model %s %s" % [str((node as PortalIcon).space), str((node as PortalIcon).kind)]
		if node is LocalSpaceRoot:
			return "space %s" % str((node as LocalSpaceRoot).space)
		if node is MapRoomView:
			return "room %s %s" % [(node as MapRoomView).id, str(each.name)]
		if node == app.world_terrain:
			return "land"
		node = node.get_parent()
	return "other %s" % str(each.get_parent().name if each.get_parent() != null else each.name)
