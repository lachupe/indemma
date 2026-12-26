# tier: map
extends "res://tests/test_support.gd"

const HUNG_KINDS: Array[String] = ["lamp", "torch", "vine", "shackles"]
const LIGHTS: Array[String] = ["lamp", "torch"]

class Unfound extends DiscoveryPolicy:
	func way_unknown(map: MapCatalogue, id: String, direction: String) -> bool:
		return "HIDDEN" in (map.room_table.exit_of(id, direction).get("door_flags", []) as Array)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		end_test(0)
		return
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
	if loaded.error.is_empty():
		census(loaded.catalogue, loaded.overlay)
		unfound(loaded.catalogue, loaded.overlay)
	end_test(0)

func ids_of(catalogue: MapCatalogue, overlay: MapOverlay) -> Array[String]:
	var ids: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if overlay.room_props(catalogue, id).any(func(name: String) -> bool: return PropNames.kind_of(name) in HUNG_KINDS):
			ids.append(id)
	return ids

func built(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	MapProps.build(view, catalogue, overlay)
	return view

func pieces_of(view: MapRoomView) -> Dictionary:
	var out: Dictionary = {"hung": [], "all": 0, "lights": 0, "unplaced": []}
	if not view.has_node("Props"):
		return out
	var props: Node = view.get_node("Props")
	for name: Variant in props.get_meta("unplaced", []):
		(out["unplaced"] as Array).append(str(name))
	for child: Node in props.get_children():
		if not child.has_meta("kind"):
			continue
		out["all"] += 1
		out["lights"] += int(str(child.get_meta("kind")) in LIGHTS)
		if bool(child.get_meta("pinned", false)):
			continue
		var at: Vector3 = (child as Node3D).position
		var side: int = PropSlots.nearest_side(view, at)
		var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
		for node: Node in child.find_children("*", "MeshInstance3D", true, false):
			var drawn := node as MeshInstance3D
			if not drawn.has_meta("hung"):
				continue
			var box: AABB = NatureMeshes.relative_transform(drawn, view) * drawn.get_aabb()
			var reach: float = absf(Vector3(box.size.x, 0.0, box.size.z).dot(tangent)) * 0.5
			(out["hung"] as Array).append({"kind": str(child.get_meta("kind")), "item": str(child.get_meta("item", "")), "at": at,
				"yaw": (child as Node3D).rotation.y, "side": side, "drawn": box.get_center(), "along": box.get_center().dot(tangent),
				"reach": reach, "in": PropSlots.into_way(view, at, box.get_center(), reach)})
	return out

func held(list: Array, piece: Dictionary) -> bool:
	return list.any(func(other: Dictionary) -> bool: return (other["at"] as Vector3).distance_to(piece["at"]) < 0.05)

func flat_in(view: MapRoomView, id: String) -> int:
	var count: int = 0
	if not view.has_node("Props"):
		return 0
	for child: Node in view.get_node("Props").get_children():
		if not child.has_meta("kind") or bool(child.get_meta("pinned", false)) or child.has_meta("hung") or not MapProps.mounted(child as Node3D):
			continue
		var at: Vector3 = (child as Node3D).position
		var side: int = PropSlots.nearest_side(view, at)
		var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
		for node: Node in child.find_children("*", "MeshInstance3D", true, false):
			var drawn := node as MeshInstance3D
			var box: AABB = NatureMeshes.relative_transform(drawn, view) * drawn.get_aabb()
			var reach: float = absf(Vector3(box.size.x, 0.0, box.size.z).dot(tangent)) * 0.5
			if PropSlots.into_way(view, at, box.get_center(), reach):
				print("FLAT room %s %s side %d along %.2f reach %.2f height %.2f" % [id, child.get_meta("kind"), side, box.get_center().dot(tangent), reach, box.position.y])
				count += 1
				break
	return count

func lost_text(view: MapRoomView, piece: Dictionary) -> String:
	var side: int = piece["side"]
	var wide: bool = view.wide_sides[side]
	return "side %d at %s drawn along %.2f reach %.2f, %.2f clear of the gap, %s" % [side, str(piece["at"]), piece["along"], piece["reach"],
		absf(float(piece["along"])) - float(piece["reach"]) - (PropSlots.WIDE_OPENING_HALF if wide else PropSlots.OPENING_HALF),
		"IN THE WAY" if piece["in"] else "stood free"]

func census(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var ids: Array[String] = ids_of(catalogue, overlay)
	var totals: Array[Dictionary] = []
	for mode: int in range(2):
		totals.append({"hung": 0, "all": 0, "lit": 0, "lights": 0, "in": 0, "unplaced": 0})
	var flat: int = 0
	for id: String in ids:
		var found: Array[Dictionary] = []
		var view: MapRoomView = null
		for mode: int in range(2):
			PropSlots.census_mode = mode * 2
			view = built(catalogue, overlay, id)
			var got: Dictionary = pieces_of(view)
			found.append(got)
			totals[mode]["hung"] += (got["hung"] as Array).size()
			totals[mode]["all"] += int(got["all"])
			totals[mode]["lights"] += int(got["lights"])
			totals[mode]["lit"] += int(int(got["lights"]) > 0)
			totals[mode]["in"] += (got["hung"] as Array).filter(func(p: Dictionary) -> bool: return p["in"]).size()
			totals[mode]["unplaced"] += (got["unplaced"] as Array).size()
			if mode == 0:
				flat += flat_in(view, id)
				view.free()
		if int(found[0]["lights"]) > 0 and int(found[1]["lights"]) == 0:
			print("DARK room %s: had %d lights" % [id, found[0]["lights"]])
		var old: Array = found[0]["hung"]
		var now: Array = found[1]["hung"]
		for piece: Dictionary in old:
			if not held(now, piece):
				print("GONE room %s %s %s %s, count %d>%d" % [id, piece["kind"], piece["item"], lost_text(view, piece), old.size(), now.size()])
		for piece: Dictionary in now:
			if not held(old, piece):
				print("NEW room %s %s %s side %d at %s along %.2f reach %.2f" % [id, piece["kind"], piece["item"], piece["side"], str(piece["at"]), piece["along"], piece["reach"]])
		if found[0]["all"] != found[1]["all"] or found[0]["unplaced"] != found[1]["unplaced"]:
			print("ROOM %s props %d>%d lights %d>%d unplaced %s>%s open %s wide %s" % [id, found[0]["all"], found[1]["all"],
				found[0]["lights"], found[1]["lights"], str(found[0]["unplaced"]), str(found[1]["unplaced"]), str(view.open_sides), str(view.wide_sides)])
		view.free()
	for mode: int in range(2):
		print("TOTAL %s: %d rooms, %d hung, %d props, %d rooms lit, %d lights, %d in a way, %d unplaced" % [["before", "after"][mode], ids.size(),
			totals[mode]["hung"], totals[mode]["all"], totals[mode]["lit"], totals[mode]["lights"], totals[mode]["in"], totals[mode]["unplaced"]])
	print("TOTAL flat mounted pieces in a way before: %d" % flat)
	PropSlots.census_mode = 2

func unfound(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var sides: int = 0
	var open: int = 0
	var raw: int = 0
	var ids: Array[String] = ids_of(catalogue, overlay)
	for id: String in ids:
		var secret: Array[int] = []
		for side: int in range(4):
			if "HIDDEN" in (catalogue.room_table.exit_of(id, BakedEdges.SIDE_DIRS[side]).get("door_flags", []) as Array):
				secret.append(side)
		if secret.is_empty():
			continue
		catalogue.discovery = Unfound.new(catalogue)
		var view: MapRoomView = built(catalogue, overlay, id)
		for side: int in secret:
			sides += 1
			var told: Dictionary = KnownExits.closure_on(catalogue, id, side)
			var baked: Dictionary = BakedEdges.closure_on(catalogue, id, side)
			if side < view.open_sides.size() and view.open_sides[side]:
				open += 1
				print("SECRETOPEN room %s side %d: found-knowledge opening %s, baked %s, outdoor %s" % [id, side, str(told["opening"]), str(baked["opening"]), view.sky == BakedRooms.OPEN])
			if bool(baked["opening"]) and not bool(told["opening"]):
				raw += 1
				print("SECRET room %s side %d: baked opening, unfound closure wall; room open_sides %s, arranged %s" % [id, side,
					str(view.open_sides), str(view.has_node("Props") and view.get_node("Props").get_children().any(func(c: Node) -> bool: return c.has_meta("kind") and str(c.get_meta("kind")) in HUNG_KINDS))])
		view.free()
		catalogue.discovery = null
	print("TOTAL secret: %d unfound sides in rooms with hung props, %d read open by the room, %d where the baked closure opens and the found-knowledge one does not" % [sides, open, raw])
