extends "res://tools/lib/tool_base.gd"

# Where the wall art stands, room by room (TODO FEAT.17; the user, 2026-10-17: "Check all props in rooms where murals
# landed, they likely need to be replaced and need to take proper, prominent place"). Builds every room of the map that
# draws a mural as the game does (walls, their dressing and raising, then the props) and reports each mural that
#   window   lies over a window or a way through in its wall (PropWallArt.opening_stretch())
#   hidden   has something standing between it and the middle of the room (a column, a statue: PropWallArt.hidden_fresco())
#   painting shares the room with a small framed painting (`wall_painting`)
#   off      is not on its wall's face (more than OFF_WALL in front of it or behind it)
#   missing  is named by the words or a hand but not drawn, on a wall or the ceiling, in a room with a kit wall
# and notes, not faults: `detail` (over a kit's niche, buttress or band, where no plain wall took it), `nowall` (the
# room has no wall to hang it on: a street, a field, a water room; not drawn, as before).
#
#   ./run.sh --headless --script tools/murals/check_places.gd -- --map=/path/to/arda.xml [--out=FILE] [--rooms=a,b]
#
# Exit 0 when no room is reported, 1 otherwise.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const OFF_WALL: float = 0.1

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		end_test(1)
		return
	var out_path: String = ""
	var only: PackedStringArray = []
	out_path = HeadlessWorld.argument("out", out_path)
	only = HeadlessWorld.list("rooms", only)
	var catalogue := MapCatalogue.new()
	catalogue.load_map(map_path)
	var overlay := MapOverlay.new()
	OverlayMerge.load_files(overlay, MapOverlay.DEFAULTS, catalogue)
	var lines: PackedStringArray = []
	var counts: Dictionary = {"rooms": 0, "wall": 0, "ceiling": 0, "window": 0, "hidden": 0, "painting": 0, "off": 0, "missing": 0,
		"detail": 0, "nowall": 0, "unread": 0, "side": 0}
	for id: String in catalogue.room_table.ids():
		if not only.is_empty() and not id in only:
			continue
		var key: String = OverlayKeys.stable_key(catalogue, id)
		var items: Array[Dictionary] = overlay.room_items(catalogue, id, false)
		var named: bool = not PropWallArt.mural_item(key, items).is_empty()
		for item: Dictionary in items:
			if PropNames.kind_of(str(item["prop"])) == PropWallArt.MURAL:
				named = true
		if not named:
			continue
		counts["rooms"] += 1
		checks_run += 1
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		RoomMaterials.dress(view, catalogue, overlay)
		MapProps.build(view, catalogue, overlay)
		var faults: PackedStringArray = report(view, PropWallArt.wall_art(key))
		if view.has_meta("ceiling_mural"):
			counts["ceiling"] += 1
		elif not faults.has("missing") and not faults.has("nowall"):
			counts["wall"] += 1
		for fault: String in faults:
			counts[fault.get_slice(" ", 0)] += 1
		var where: String = "ceiling" if view.has_meta("ceiling_mural") else "wall"
		lines.append("%s\t%s\t%s\t%s\t%s" % [id, catalogue.room_table.name_of(id), catalogue.field(id, "area", ""), where,
			"ok" if faults.is_empty() else ", ".join(faults)])
		view.free()
	var summary: String = ("mural places: %d rooms (%d on a wall, %d on the ceiling, %d with no wall); faults: window %d, hidden %d, " \
		+ "painting %d, off %d, missing %d, unread %d, side %d; over a kit's detail %d") % [counts["rooms"], counts["wall"], counts["ceiling"], counts["nowall"],
		counts["window"], counts["hidden"], counts["painting"], counts["off"], counts["missing"], counts["unread"], counts["side"], counts["detail"]]
	print(summary)
	for line: String in lines:
		if not line.ends_with("\tok") and not line.ends_with("\tnowall") and not line.ends_with("\tdetail"):
			print(line)
	if not out_path.is_empty():
		var file := FileAccess.open(out_path, FileAccess.WRITE)
		file.store_line("# " + summary)
		file.store_line("# id\tname\tarea\twhere\tfaults")
		for line: String in lines:
			file.store_line(line)
		file.close()
	var faulty: int = counts["window"] + counts["hidden"] + counts["painting"] + counts["off"] + counts["missing"] + counts["unread"] + counts["side"]
	end_test(0 if faulty == 0 else 1)

## The faults of the room's mural ("window", "hidden", "painting", "off", "missing"), with a word on each.
##
## A room with a reading of its words (data/props/murals.json `walls`, PropWallArt.wall_art()) is checked against it: no
## art where it reads `none`; framed paintings where it names them; each side it names carrying art where that side has
## a wall ("side <name>"); "missing" only where it names art for a wall and nothing is drawn.
static func report(view: MapRoomView, reading: Dictionary = {}) -> PackedStringArray:
	var faults: PackedStringArray = []
	if not reading.is_empty():
		return read_report(view, reading)
	var props: Node = view.get_node_or_null("Props")
	var mural: Node3D = null
	var taken: Array[Vector3] = PropSlots.occupied(view)
	if props != null:
		for child: Node in props.get_children():
			var holder := child as Node3D
			if holder == null:
				continue
			var kind: String = str(holder.get_meta("kind", ""))
			if kind == PropWallArt.MURAL:
				mural = holder
				continue
			if kind == "wall_painting":
				faults.append("painting")
			var radius: float = float(holder.get_meta("footprint", 0.5))
			if radius > 0.0:
				taken.append(Vector3(holder.position.x, holder.position.z, radius))
	if mural == null:
		if not view.has_meta("ceiling_mural"):
			var walled: bool = false
			for index: int in range(4):
				walled = walled or not PropWallArt.wall_stretches(view, index).is_empty()
			faults.append("missing" if walled else "nowall")
		return faults
	# The side it hangs on: the one whose normal it lies furthest along.
	var side: int = 0
	for index: int in range(4):
		if mural.position.dot(view.normals[index]) > mural.position.dot(view.normals[side]):
			side = index
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var width: float = 0.0
	for child: Node in mural.find_children("*", "MeshInstance3D", true, false):
		var panel := child as MeshInstance3D
		var box: AABB = mural.transform * (panel.transform * panel.mesh.get_aabb())
		width = maxf(width, absf(box.size.dot(tangent)))
	var centre: float = mural.position.dot(tangent)
	var depth: float = mural.position.dot(normal)
	var stretches: Array[Dictionary] = PropWallArt.wall_stretches(view, side)
	if stretches.is_empty():
		return faults
	var face: float = INF
	for stretch: Dictionary in stretches:
		if minf(centre + width / 2.0, float(stretch["to"])) - maxf(centre - width / 2.0, float(stretch["from"])) > 0.05:
			face = minf(face, float(stretch["face"]))
			if PropWallArt.opening_stretch(stretch):
				faults.append("window (%s at %.1f)" % [stretch["kind"], (float(stretch["from"]) + float(stretch["to"])) / 2.0])
			elif not str(stretch["kind"]) in PropWallArt.PLAIN_WALL and not faults.has("detail"):
				faults.append("detail")
	if face < INF and absf(depth - face) > OFF_WALL:
		faults.append("off (%.2f from its wall)" % (face - depth))
	if PropWallArt.hidden_fresco(taken, normal, tangent, face if face < INF else depth, centre, width):
		faults.append("hidden")
	return faults

## report() for a room with a reading of its words: every mural, relief and framed painting checked for windows, being
## over a window or a way through as report() does, and against what the reading names (a wall's whole length of art
## stands behind the columns the words line it with: not "hidden").
static func read_report(view: MapRoomView, reading: Dictionary) -> PackedStringArray:
	var faults: PackedStringArray = []
	var props: Node = view.get_node_or_null("Props")
	var drawn: Array[Node3D] = []
	var framed: int = 0
	if props != null:
		for child: Node in props.get_children():
			var holder := child as Node3D
			if holder == null:
				continue
			var kind: String = str(holder.get_meta("kind", ""))
			if kind == PropWallArt.MURAL or kind == "wall_relief":
				drawn.append(holder)
			elif kind == "wall_painting":
				framed += 1
	var walled: bool = false
	for index: int in range(4):
		walled = walled or not PropWallArt.wall_stretches(view, index).is_empty()
	if bool(reading.get("none", false)):
		if not drawn.is_empty() or framed > 0:
			faults.append("unread (art drawn where the words put none)")
		return faults
	var wants_framed: bool = false
	var wants_art: bool = false
	var named: Dictionary = {}
	for piece: Variant in reading.get("pieces", []):
		if str((piece as Dictionary).get("medium", "")) == "framed_painting":
			wants_framed = true
			continue
		wants_art = true
		for side: Variant in (piece as Dictionary).get("sides", []):
			if MapPresentation.SIDES.has(str(side)):
				named[str(side)] = true
	if framed > 0 and not wants_framed:
		faults.append("painting")
	if not walled:
		faults.append("nowall")
		return faults
	if wants_art and drawn.is_empty():
		faults.append("missing")
	var on: Dictionary = {}
	for holder: Node3D in drawn:
		var side: int = 0
		for index: int in range(4):
			if holder.position.dot(view.normals[index]) > holder.position.dot(view.normals[side]):
				side = index
		on[MapPresentation.SIDES[side]] = true
		var normal: Vector3 = view.normals[side]
		var tangent := Vector3(-normal.z, 0.0, normal.x)
		var width: float = 0.0
		for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
			var panel := child as MeshInstance3D
			var box: AABB = holder.transform * (panel.transform * panel.mesh.get_aabb())
			width = maxf(width, absf(box.size.dot(tangent)))
		var centre: float = holder.position.dot(tangent)
		for stretch: Dictionary in PropWallArt.wall_stretches(view, side):
			if minf(centre + width / 2.0, float(stretch["to"])) - maxf(centre - width / 2.0, float(stretch["from"])) > 0.05 \
					and PropWallArt.opening_stretch(stretch):
				faults.append("window (%s at %.1f)" % [stretch["kind"], (float(stretch["from"]) + float(stretch["to"])) / 2.0])
				break
		var under: Array = PropWallArt.wall_stretches(view, side).filter(func(stretch: Dictionary) -> bool:
			return minf(centre + width / 2.0, float(stretch["to"])) - maxf(centre - width / 2.0, float(stretch["from"])) > 0.05).map(
			func(stretch: Dictionary) -> float: return float(stretch["face"]))
		if holder.has_meta("art") and not under.is_empty() and absf(holder.position.dot(normal) - float(under.min())) > OFF_WALL:
			faults.append("off (%.2f from its wall)" % (float(under.min()) - holder.position.dot(normal)))
	for side: String in named:
		var index: int = MapPresentation.SIDES.find(side)
		if not on.has(side) and not PropWallArt.wall_stretches(view, index).is_empty() and not PropSlots.way_through(view, index):
			faults.append("side " + side)
	return faults
