# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const WORDS: Array[String] = ["knob", "free_rock", "water_rock", "abutment_opening"]
const MOUTH_DEEP: float = 2.5
const FILLS: float = 0.9
const FOOT_ABOVE: float = 0.1
const FOOT_SUNK: float = 0.25
const CLEAR_EDGE: float = 0.15
const PROUD_MOST: float = 0.15
const SIDE_SLACK: float = 0.05

var map: MapCatalogue
var overlay: MapOverlay

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	map = loaded["catalogue"]
	overlay = loaded["overlay"]
	var policy := DiscoveryPolicy.of(map)
	var shown_unfound: Array[String] = []
	var not_filled: Array[String] = []
	var not_shown: Array[String] = []
	var not_clear: Array[String] = []
	var not_built: Array[String] = []
	var proud: Array[String] = []
	var shallow: Array[String] = []
	var at_side: Array[String] = []
	var tally: Dictionary = {"faces": 0, "hidden": 0, "own_front": 0, "unbuilt": 0}
	var rows := WayRecords.sides(map)
	for key: String in rows:
		var row := TypedRead.dict(rows, key)
		var faces := TypedRead.dict(row, "faces")
		for f: String in faces:
			var face := TypedRead.dict(faces, f)
			var room := TypedRead.text(face, "room")
			var direction := TypedRead.text(face, "dir")
			var word := TypedRead.text(CaveMouth.drawn_of(map, {}, {"room": room, "dir": direction}), "drawn")
			var kind := TypedRead.text(TypedRead.dict(row, "leaf"), "kind")
			if not word in WORDS or kind in ["", "none"] or not WayRecords.shuts(row) or WayObject.leafless(row, f) or not map.room_table.has(room):
				continue
			var way: Dictionary = {}
			for each: Dictionary in map.layout.portals_from(room):
				if str(each["dir"]) == direction:
					way = each
			if way.is_empty():
				continue
			var named := "%s %s (%s)" % [room, direction, word]
			var hidden: bool = WayObject.covered(row, f)
			tally["faces"] += 1
			if hidden:
				tally["hidden"] += 1
			for state: String in ["unfound", "found"]:
				if state == "unfound" and not hidden:
					continue
				policy.configure(map, {}, true)
				policy.visit(room)
				if state == "found":
					policy.learn(room, direction)
				var frame: StringName = map.layout.frame_of(room)
				var space := LocalSpaceRoot.new()
				root.add_child(space)
				if bool(way["front"]):
					space.configure(map, overlay, StringName(str(way["space"])), null, Vector3i.ZERO, frame)
				else:
					space.configure_portal(map, overlay, way, null, Vector3i.ZERO, frame)
				var view := MapRoomView.new()
				root.add_child(view)
				view.build_map_room(map, overlay, room)
				view.transform = RectIndex.room_transform(map.layout, room, frame)
				await process_frame
				await process_frame
				var icon: PortalIcon = space.icon
				var hung: WayObject = null
				for one: WayObject in WayObject.of_view(view):
					if one.direction() == direction:
						hung = one
				if state == "unfound" and icon == null and hung != null and BuriedWays.buried(map, room, direction):
					tally["unbuilt"] += 1
				elif icon != null and not icon.has_meta(CaveMouth.MOUTH):
					tally["own_front"] += 1
				elif icon == null or not icon.has_meta(CaveMouth.KNOB) or hung == null:
					not_built.append("%s, %s: icon %s of %s, knob %s, drawn way %s, front %s, space %s" % [named, state, icon != null, {} if icon == null else icon.way_in(), icon != null and icon.has_meta(CaveMouth.KNOB), hung != null, way["front"], way["space"]])
				else:
					if state == "unfound":
						if icon.visible:
							shown_unfound.append(named)
					else:
						if not icon.visible:
							not_shown.append(named)
						var why := unfilled(icon, hung)
						if not why.is_empty():
							not_filled.append("%s: %s" % [named, why])
						WayObject.hold_open(view, true)
						await process_frame
						var blocked := uncleared(icon, hung, view)
						if not blocked.is_empty():
							not_clear.append("%s: %s" % [named, blocked])
						stands_out(icon, hung, view, named, proud, shallow, at_side)
				view.free()
				space.free()
	policy.configure(map, {}, false)
	print("knob_way_smoke: %d leaf ways through a standing rock mouth, %d hidden; %d show the mouth before they are found, %d leave it unfilled when found and shut, %d do not clear it when open" % [tally["faces"], tally["hidden"], shown_unfound.size(), not_filled.size(), not_clear.size()])
	print("knob_way_smoke: %d hidden mouths are not built at all before they are found" % tally["unbuilt"])
	print("knob_way_smoke: %d looks at a way whose space draws its own front instead of a mouth" % tally["own_front"])
	check(tally["hidden"] > 0, "the map has hidden ways through a standing rock mouth")
	check(not_built.is_empty(), "every way through a rock mouth has its mouth and its drawn way: %d do not, e.g. %s" % [not_built.size(), not_built.slice(0, 8)])
	check(shown_unfound.is_empty(), "before it is found no rock mouth shows that a way is there: %d do, e.g. %s" % [shown_unfound.size(), shown_unfound.slice(0, 8)])
	check(not_shown.is_empty(), "found, the mouth stands: %s" % [not_shown.slice(0, 8)])
	check(not_filled.is_empty(), "found and shut, the leaf stands in the drawn mouth and fills it: %d do not, e.g. %s" % [not_filled.size(), not_filled.slice(0, 8)])
	check(not_clear.is_empty(), "open, the leaf stands clear of the opening and stops nobody: %d do not, e.g. %s" % [not_clear.size(), not_clear.slice(0, 8)])
	print("knob_way_smoke: open leaves out in front of the mouth %d, in a mouth too shallow to hold them %d: %s" % [proud.size(), shallow.size(), shallow])
	print("knob_way_smoke: open leaves held at the room's side, their mouth standing past it %d: %s" % [at_side.size(), at_side])
	check(proud.is_empty(), "open, the leaf stands at the jambs and not out in front of the rock: %d do not, e.g. %s" % [proud.size(), proud.slice(0, 8)])
	end_test(0)

func unfilled(icon: PortalIcon, hung: WayObject) -> String:
	var piece: MeshInstance3D = null
	for one: MeshInstance3D in icon.pieces:
		if str(one.name).begins_with("Frame") or str(one.name).begins_with("Opening"):
			piece = one
	if piece == null:
		return ""
	var box := AABB()
	var first: bool = true
	for leaf: MeshInstance3D in drawn_leaf(hung):
		var here: AABB = icon.global_transform.affine_inverse() * leaf.global_transform * leaf.mesh.get_aabb()
		box = here if first else box.merge(here)
		first = false
	if first:
		return "no leaf"
	var opening: Vector2 = icon.get_meta(MouthFrame.FRAME_OPENING, Vector2(2.0, 1.8))
	var deep: float = box.get_center().z
	if deep < -0.6 or deep > MOUTH_DEEP:
		return "its middle stands %.2f behind the mouth's front" % deep
	if str(piece.name).begins_with("Opening"):
		var dark: AABB = piece.transform * piece.mesh.get_aabb()
		if box.position.z >= dark.position.z:
			return "leaf hidden behind the dark at %.2f, its front at %.2f" % [dark.position.z, box.position.z]
	var sill: float = TypedRead.num_of(icon.get_meta(BankMouth.SILL, 0.0))
	if box.size.x < opening.x * FILLS or box.end.y < sill + opening.y * FILLS:
		return "leaf %.2f wide up to %.2f in an opening %.2f wide from %.2f to %.2f" % [box.size.x, box.end.y, opening.x, sill, sill + opening.y]
	if box.position.y > sill + FOOT_ABOVE or box.position.y < sill - opening.y * FOOT_SUNK:
		return "leaf foot at %.2f, the sill at %.2f" % [box.position.y, sill]
	return ""

func uncleared(icon: PortalIcon, hung: WayObject, view: MapRoomView) -> String:
	var half: float = Vector2(icon.get_meta(MouthFrame.FRAME_OPENING, Vector2(2.0, 1.8))).x * 0.5 - CLEAR_EDGE
	for leaf: MeshInstance3D in WayObject.hung_leaves(hung):
		var door: Door = Door.of(leaf)
		if door.laid != null:
			continue
		var parent := leaf.get_parent() as Node3D
		var stands: Transform3D = parent.global_transform * door.transform_at(door.open_angle)
		var open_box: AABB = WayLid.leaf_bounds(leaf, icon.global_transform.affine_inverse() * stands)
		var in_room: AABB = WayLid.leaf_bounds(leaf, view.global_transform.affine_inverse() * stands)
		if open_box.position.z >= MouthFrame.FRAME_FRONT:
			return "open it stands behind the mouth's front, inside the rock, from %.2f" % open_box.position.z
		var far: Vector3 = in_room.get_center().abs()
		if maxf(far.x, far.z) > OverlaySchema.ROOM_HALF:
			return "open its middle stands outside the room, %.2f %.2f" % [far.x, far.z]
		if open_box.position.x < half and open_box.end.x > -half:
			return "open it stands from %.2f to %.2f across, the opening to %.2f either side" % [open_box.position.x, open_box.end.x, half + CLEAR_EDGE]
	for shape: Node in hung.find_children("*", "CollisionShape3D", true, false):
		var solid := shape as CollisionShape3D
		if str(solid.get_parent().get_parent().name) == WayObject.LEAF_NODE and not solid.disabled:
			return "its collider still stands"
	var node := hung.get_node_or_null(WayObject.LEAF_NODE) as Node3D
	if WayObject.hung_leaves(hung).is_empty() and node != null and node.visible:
		return "it still hangs there"
	return ""

func stands_out(icon: PortalIcon, hung: WayObject, view: MapRoomView, named: String, proud: Array[String], shallow: Array[String],
		at_side: Array[String]) -> void:
	var backing: float = TypedRead.num_of(icon.get_meta(CaveMouth.KNOB_BACKING, INF), INF)
	var room_deep: float = backing - CaveMouth.KNOB_BACKING_GAP - MouthFrame.FRAME_FRONT
	for leaf: MeshInstance3D in WayObject.hung_leaves(hung):
		var door: Door = Door.of(leaf)
		if door.laid != null:
			continue
		var stands: Transform3D = (leaf.get_parent() as Node3D).global_transform * door.transform_at(door.open_angle)
		var box: AABB = WayLid.leaf_bounds(leaf, icon.global_transform.affine_inverse() * stands)
		var out: float = MouthFrame.FRAME_FRONT - box.position.z
		if out <= PROUD_MOST:
			continue
		var middle: Vector3 = WayLid.leaf_bounds(leaf, view.global_transform.affine_inverse() * stands).get_center().abs()
		if maxf(middle.x, middle.z) >= OverlaySchema.ROOM_HALF - SIDE_SLACK:
			at_side.append("%s %.2f" % [named, out])
		elif minf(box.size.z, CaveMouth.KNOB_PROUD_MOST) > room_deep:
			shallow.append("%s %.2f of %.2f" % [named, out, box.size.z])
		else:
			proud.append("%s %.2f" % [named, out])

func drawn_leaf(hung: WayObject) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = WayObject.hung_leaves(hung)
	var node: Node = hung.get_node_or_null(WayObject.LEAF_NODE)
	if out.is_empty() and node != null:
		for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
			out.append(mesh as MeshInstance3D)
	return out
