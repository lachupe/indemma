extends "res://tools/lib/tool_base.gd"

# Every room whose words or a hand give it wall art (a `mural`, a framed `wall_painting`, a carved `wall_relief`) with
# what it is drawn with today, one JSON object a line (TODO FEAT.17's review by the words; the user, 2026-10-17: "go
# over all rooms, where murals / pictures etc are assigned and check according to the room description: placement,
# size, type, culture"). Each line: the room (id, key, name, area, terrain, description, contents), its art (kind,
# look, picture, side, width, height), its sides (exits, the wall's stretches with their kinds, length and top) and its
# other props (kind, origin, evidence, the side they stand at and how far from its wall).
#
#   ./run.sh --headless --script tools/murals/export_rooms.gd -- --map=/path/to/arda.xml --out=FILE [--rooms=a,b]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const ART_KINDS: Array[String] = ["mural", "wall_painting", "wall_relief"]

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
	var file := FileAccess.open(out_path, FileAccess.WRITE)
	var count: int = 0
	for id: String in catalogue.rooms:
		if not only.is_empty() and not id in only:
			continue
		var key: String = OverlayKeys.stable_key(catalogue, id)
		var items: Array[Dictionary] = overlay.room_items(catalogue, id, false)
		var named: bool = not PropWallArt.mural_item(key, items).is_empty()
		for item: Dictionary in items:
			if PropNames.kind_of(str(item["prop"])) in ART_KINDS:
				named = true
		if not named:
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		RoomMaterials.dress(view, catalogue, overlay)
		RoomSides.raise_walls(view, catalogue, overlay, null)
		MapProps.build(view, catalogue, overlay)
		file.store_line(JSON.stringify(describe(view, catalogue, overlay, id, key, items)))
		count += 1
		view.free()
	file.close()
	print("art rooms: %d" % count)
	end_test(0)

func describe(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, id: String, key: String,
		items: Array[Dictionary]) -> Dictionary:
	var sides: Array = []
	for side: int in range(4):
		var stretches: Array = []
		for stretch: Dictionary in PropWallArt.wall_stretches(view, side):
			stretches.append({"kind": stretch["kind"], "kit": stretch["kit"], "from": snappedf(float(stretch["from"]), 0.01),
				"to": snappedf(float(stretch["to"]), 0.01)})
		var top: float = 0.0
		if side < view.wall_groups.size() and view.wall_groups[side] != null:
			for child: Node in view.wall_groups[side].get_children():
				var piece := child as MeshInstance3D
				if piece != null and piece.mesh != null and piece.visible:
					top = maxf(top, RoomCeiling.box_in(piece, view).end.y)
		var boundary: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side)
		sides.append({"side": MapPresentation.SIDES[side], "kind": boundary["kind"], "opening": boundary["opening"],
			"wall_top": snappedf(top, 0.01), "stretches": stretches})
	var art: Array = []
	var props: Array = []
	var group: Node = view.get_node_or_null("Props")
	if group != null:
		for child: Node in group.get_children():
			var holder := child as Node3D
			if holder == null:
				continue
			var kind: String = str(holder.get_meta("kind", ""))
			var near: int = 0
			for side: int in range(4):
				if holder.position.dot(view.normals[side]) > holder.position.dot(view.normals[near]):
					near = side
			var entry: Dictionary = {"kind": kind, "name": holder.get_meta("name", ""), "look": holder.get_meta("appearance", ""),
				"origin": holder.get_meta("origin", ""), "item": holder.get_meta("item", ""),
				"evidence": str(holder.get_meta("evidence", "")).left(200), "side": MapPresentation.SIDES[near],
				"from_middle": snappedf(holder.position.dot(view.normals[near]), 0.01),
				"along": snappedf(holder.position.dot(Vector3(-view.normals[near].z, 0.0, view.normals[near].x)), 0.01),
				"footprint": holder.get_meta("footprint", 0.0), "pinned": holder.get_meta("pinned", false)}
			if kind in ART_KINDS:
				var box := AABB()
				var first: bool = true
				for mesh_node: Node in holder.find_children("*", "MeshInstance3D", true, false):
					var mesh := mesh_node as MeshInstance3D
					var part: AABB = holder.transform * (mesh.transform * mesh.mesh.get_aabb())
					box = part if first else box.merge(part)
					first = false
				var tangent := Vector3(-view.normals[near].z, 0.0, view.normals[near].x)
				entry["width"] = snappedf(absf(box.size.dot(tangent)), 0.01)
				entry["bottom"] = snappedf(box.position.y, 0.01)
				entry["top"] = snappedf(box.end.y, 0.01)
				art.append(entry)
			else:
				props.append(entry)
	var wanted: Array = []
	for item: Dictionary in items:
		wanted.append({"prop": item["prop"], "origin": item["origin"], "id": item["id"], "evidence": str(item.get("evidence", "")).left(200)})
	return {"id": id, "key": key, "name": str(catalogue.rooms[id].get("name", "")), "area": catalogue.field(id, "area", ""),
		"terrain": catalogue.field(id, "terrain", ""), "culture": view.culture, "things_culture": view.things_culture,
		"description": catalogue.field(id, "description", ""), "contents": catalogue.field(id, "contents", ""),
		"ceiling_mural": view.get_meta("ceiling_mural", ""), "art": art, "items": wanted, "props": props, "sides": sides,
		"unplaced": group.get_meta("unplaced", []) if group != null else []}
