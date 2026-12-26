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

func seats(view: MapRoomView, piece: Dictionary, others: Array) -> String:
	var text: String = ""
	var at: Vector3 = piece["at"]
	for side: int in range(4):
		var normal: Vector3 = view.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var offset: float = at.dot(tangent)
		var own: Dictionary = PropSlots.wall_slot(view, normal, offset, PropSlots.ROUGH_INSET, {"side": side})
		if own.is_empty() or (own["position"] as Vector3).distance_to(at) > 0.3 or at.dot(normal) < 0.0:
			continue
		var wide: bool = view.wide_sides[side]
		var least: float = (PropSlots.WIDE_OPENING_HALF if wide else PropSlots.OPENING_HALF) + 0.15 if view.open_sides[side] else 0.0
		text += " wall %d offset %.1f off_wall %.2f least %.2f:" % [side, offset, float(own.get("off_wall", -1.0)), least]
		for next: float in PropSlots.seats_beside(offset, least):
			var seat: Dictionary = PropSlots.wall_slot(view, normal, next, PropSlots.ROUGH_INSET, {"side": side})
			var code: String = "free"
			if seat.is_empty():
				code = "no seat"
			elif not PropSlots.clear_of_other_ways(view, seat, 0.15, true):
				code = "other way"
			elif not PropSlots.clear_of_opening(view, [], seat, 0.15, true):
				code = "own way or no wall"
			elif others.any(func(other: Dictionary) -> bool: return (other["at"] as Vector3).distance_to(seat["position"]) < PropSlots.SEAT_APART):
				code = "taken"
			text += " %.1f=%s" % [next, code]
	return text

func census(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var ids: Array[String] = ids_of(catalogue, overlay)
	var totals: Array[Dictionary] = []
	for mode: int in range(3):
		totals.append({"hung": 0, "all": 0, "lit": 0, "lights": 0, "in": 0, "unplaced": 0})
	for id: String in ids:
		var found: Array[Dictionary] = []
		var view: MapRoomView = null
		for mode: int in range(3):
			PropSlots.census_mode = mode
			view = built(catalogue, overlay, id)
			var got: Dictionary = pieces_of(view)
			found.append(got)
			totals[mode]["hung"] += (got["hung"] as Array).size()
			totals[mode]["all"] += int(got["all"])
			totals[mode]["lights"] += int(got["lights"])
			totals[mode]["lit"] += int(int(got["lights"]) > 0)
			totals[mode]["in"] += (got["hung"] as Array).filter(func(p: Dictionary) -> bool: return p["in"]).size()
			totals[mode]["unplaced"] += (got["unplaced"] as Array).size()
			if mode < 2:
				view.free()
		for mode: int in [1, 2]:
			if int(found[0]["lights"]) > 0 and int(found[mode]["lights"]) == 0:
				print("DARK mode %d room %s: had %d lights" % [mode, id, found[0]["lights"]])
		var old: Array = found[0]["hung"]
		for mode: int in [1, 2]:
			var now: Array = found[mode]["hung"]
			PropSlots.census_mode = mode
			for piece: Dictionary in old:
				if held(now, piece):
					continue
				print("GONE mode %d room %s %s %s wedge side %d seat_along %.2f to_way %.2f seat %s drawn %s along %.2f reach %.2f %s count %d>%d%s" % [mode, id, piece["kind"], piece["item"], piece["side"],
					(piece["at"] as Vector3).dot(Vector3(-view.normals[piece["side"]].z, 0.0, view.normals[piece["side"]].x)), absf(float(piece["along"])) - float(piece["reach"]) - (PropSlots.WIDE_OPENING_HALF if view.wide_sides[piece["side"]] else PropSlots.OPENING_HALF),
					str(piece["at"]), str(piece["drawn"]), piece["along"], piece["reach"], "IN THE WAY" if piece["in"] else "stood free",
					old.size(), now.size(), seats(view, piece, now) if mode == 2 else ""])
			for piece: Dictionary in now:
				if not held(old, piece):
					print("NEW mode %d room %s %s wedge side %d seat %s along %.2f" % [mode, id, piece["kind"], piece["side"], str(piece["at"]), piece["along"]])
			if found[0]["all"] != found[mode]["all"] or found[0]["unplaced"] != found[mode]["unplaced"]:
				print("ROOM mode %d %s props %d>%d lights %d>%d unplaced %s>%s open %s" % [mode, id, found[0]["all"], found[mode]["all"],
					found[0]["lights"], found[mode]["lights"], str(found[0]["unplaced"]), str(found[mode]["unplaced"]), str(view.open_sides)])
		view.free()
	for mode: int in range(3):
		print("TOTAL mode %d: %d rooms, %d hung, %d props, %d rooms lit, %d lights, %d in a way, %d unplaced" % [mode, ids.size(),
			totals[mode]["hung"], totals[mode]["all"], totals[mode]["lit"], totals[mode]["lights"], totals[mode]["in"], totals[mode]["unplaced"]])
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
			open += int(side < view.open_sides.size() and view.open_sides[side])
			if bool(baked["opening"]) and not bool(told["opening"]):
				raw += 1
				print("SECRET room %s side %d: baked opening, unfound closure wall; room open_sides %s, arranged %s" % [id, side,
					str(view.open_sides), str(view.has_node("Props") and view.get_node("Props").get_children().any(func(c: Node) -> bool: return c.has_meta("kind") and str(c.get_meta("kind")) in HUNG_KINDS))])
		view.free()
		catalogue.discovery = null
	print("TOTAL secret: %d unfound sides in rooms with hung props, %d read open by the room, %d where the baked closure opens and the found-knowledge one does not" % [sides, open, raw])
