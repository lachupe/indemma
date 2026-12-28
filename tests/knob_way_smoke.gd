# tier: map timeout=900
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const WORDS: Array[String] = ["knob", "free_rock", "water_rock"]
const MOUTH_DEEP: float = 2.5
const FILLS: float = 0.9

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
	var tally: Dictionary = {"faces": 0, "hidden": 0}
	var rows := WayRecords.sides(map)
	for key: String in rows:
		var row := TypedRead.dict(rows, key)
		var faces := TypedRead.dict(row, "faces")
		for f: String in faces:
			var face := TypedRead.dict(faces, f)
			var room := TypedRead.text(face, "room")
			var direction := TypedRead.text(face, "dir")
			var word := TypedRead.text(CaveMouth.drawn_of(map, {}, {"room": room, "dir": direction}), "drawn")
			if not word in WORDS or not WayObject.hangs_leaf(row, f) or not map.room_table.has(room):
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
				if icon != null and icon.has_meta(CaveMouth.KNOB) and hung != null:
					if state == "unfound":
						if icon.visible:
							shown_unfound.append(named)
					else:
						if not icon.visible:
							not_shown.append(named)
						var why := unfilled(icon, hung)
						if not why.is_empty():
							not_filled.append("%s: %s" % [named, why])
				view.free()
				space.free()
	policy.configure(map, {}, false)
	print("knob_way_smoke: %d leaf ways through a standing rock mouth, %d hidden; %d show the mouth before they are found, %d leave it unfilled when found and shut" % [tally["faces"], tally["hidden"], shown_unfound.size(), not_filled.size()])
	check(tally["hidden"] > 0, "the map has hidden ways through a standing rock mouth")
	check(shown_unfound.is_empty(), "before it is found no rock mouth shows that a way is there: %d do, e.g. %s" % [shown_unfound.size(), shown_unfound.slice(0, 8)])
	check(not_shown.is_empty(), "found, the mouth stands: %s" % [not_shown.slice(0, 8)])
	check(not_filled.is_empty(), "found and shut, the leaf stands in the drawn mouth and fills it: %d do not, e.g. %s" % [not_filled.size(), not_filled.slice(0, 8)])
	end_test(0)

func unfilled(icon: PortalIcon, hung: WayObject) -> String:
	var piece: MeshInstance3D = null
	for one: MeshInstance3D in icon.pieces:
		if str(one.name).begins_with("Frame"):
			piece = one
	if piece == null:
		return ""
	var box := AABB()
	var first: bool = true
	for leaf: MeshInstance3D in WayObject.hung_leaves(hung):
		var here: AABB = icon.global_transform.affine_inverse() * leaf.global_transform * leaf.mesh.get_aabb()
		box = here if first else box.merge(here)
		first = false
	if first:
		return "no leaf"
	var opening: Vector2 = icon.get_meta(MouthFrame.DRAWN_OPENING, Vector2(2.0, 1.8))
	var deep: float = box.get_center().z
	if deep < -0.6 or deep > MOUTH_DEEP:
		return "its middle stands %.2f behind the mouth's front" % deep
	if box.size.x < opening.x * FILLS or box.end.y < opening.y * FILLS:
		return "leaf %.2f x %.2f in an opening %.2f x %.2f" % [box.size.x, box.end.y, opening.x, opening.y]
	return ""
