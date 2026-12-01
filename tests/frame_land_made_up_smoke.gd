# tier: fast
extends "res://tests/test_support.gd"

# FrameLand (FEAT.231 C), the reader and the drawer, on a made-up frame_land: one frame of 2 by 1 cells (4 by 2 points at 2 a cell), its west half a
# body of sea (bed -1.5, level 0) and its east half open land standing 3 up, rock never drawn. The file decodes; the land's mesh is built with a face
# at the drop; the water sheet is at the body's level, as the sea's; a room's middle in the body is a room of the sea, whose water the land's sheet draws alone. FIX.449: the surround's
# rock round a room under rock a storey up keeps under the land's rooms and water (SurroundField.cap_at()). The land is cut at the storey
# shown (the east half is storey 1's): with storey 0 shown no point or face stands over storey 0's cut; with the top storey shown it is whole.
# FIX.504: a room drawn with the storey shown has no land over its floor, whatever the cut or the land's height there.
#
#   ./run.sh --headless --script tests/frame_land_made_up_smoke.gd

func _initialize() -> void: call_deferred("run")

func made_up(kind: String = "sea") -> PackedByteArray:
	var bodies: Array = [{"id": 1, "level": 0.0, "storey": 0, "kind": kind, "kind_by": "world", "rooms": ["a"], "opens": "west"}]
	var frames: Dictionary = {"f": {"west": 0, "north": 0, "wide": 2, "deep": 1, "offset": 0, "count": 8, "base": -1.5, "storeys": [0, 1], "bodies": bodies}}
	var head: PackedByteArray = JSON.stringify({"schema": FrameLandFile.SCHEMA, "per": 2, "level_height": 4.6, "families": ["rock", "clay"], "frames": frames}).to_utf8_buffer()
	var raw := PackedByteArray()
	raw.append_array("FLND".to_ascii_buffer())
	var size := PackedByteArray()
	size.resize(4)
	size.encode_u32(0, head.size())
	raw.append_array(size)
	raw.append_array(head)
	var heights := PackedByteArray()
	heights.resize(16)
	for row: int in range(2):
		for column: int in range(4):
			heights.encode_s16(2 * (row * 4 + column), -150 if column < 2 else 300)
	raw.append_array(heights)
	var kinds := PackedByteArray([3, 3, 0, 0, 3, 3, 0, 0])
	var face := PackedByteArray([0, 0, 2, 0, 0, 0, 2, 0])
	var water := PackedByteArray([1, 1, 0, 0, 1, 1, 0, 0])
	raw.append_array(kinds)
	raw.append_array(face)
	raw.append_array(water)
	raw.append_array(PackedByteArray([0, 0, 1, 1, 0, 0, 1, 1]))
	return raw

func run() -> void:
	var land := FrameLandFile.new()
	check(land.from_raw(made_up()), "the made-up file decodes (%s)" % land.reason)
	check(land.has_frame(&"f") and not land.has_frame(&"g"), "a frame has a land by the file")
	check_eq(land.point_count(&"f"), 8, "8 points")
	check(is_equal_approx(land.height_at_index(&"f", 0), -1.5) and is_equal_approx(land.height_at_index(&"f", 3), 3.0), "heights are hundredths")
	check(is_equal_approx(land.height_at_index(&"f", 3), 3.0) and land.plane_at_index(&"f", 2, 2) == 2, "the face plane is read")
	check(land.storey_at_index(&"f", 0) == 0 and land.storey_at_index(&"f", 3) == 1, "the storey plane is read")
	var made: Dictionary = FrameLand.make(land, &"f", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], 1)
	var ground: Array = made["ground"]
	check((ground[0] as PackedVector3Array).size() > 0, "the land's mesh is built")
	var tall: bool = false
	for point: Vector3 in ground[0]:
		tall = tall or is_equal_approx(point.y, 3.0)
	check(tall, "land stands at its height")
	var step: bool = false
	for k: int in range(0, (ground[0] as PackedVector3Array).size(), 6):
		var a: Vector3 = ground[0][k]
		var c: Vector3 = ground[0][k + 2]
		step = step or (is_equal_approx(a.x, c.x) and absf(a.y - c.y) > 4.0)
	check(step, "a face stands at the 4.5 drop")
	check_eq((made["water"] as Dictionary).keys(), [1], "one water sheet, the body's")
	for point: Vector3 in (made["water"][1] as Array)[0]:
		check(is_equal_approx(point.y, 0.0), "the sheet is at the body's level")
		break
	var root_node: Node3D = FrameLand.build(land, &"f", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), 1)
	check(root_node != null and root_node.get_node_or_null("Land") != null and root_node.get_node_or_null("Water1") != null, "the node has land and the body's sheet")
	check(str(land.body_at(&"f", Vector2(0.0, 0.0)).get("kind", "")) == "sea", "a room's middle in the body is the sea's")
	check(land.body_at(&"f", Vector2(1.5, 0.0)).is_empty(), "a room on the land is in no body")
	check(land.sheet_of(&"f", "a", Rect2(-0.5, -0.5, 1.0, 1.0)) and not land.sheet_of(&"f", "a", Rect2(1.0, -0.5, 1.0, 1.0)),
		"the land's sheet draws the water of a room in its own body (its own plate is hidden: one surface), not a dry room's")
	# FIX.519: a room of water over or under another room's body (a flooded room under the pool, "b") is not the body's: it keeps its floor.
	check(not land.sheet_of(&"f", "b", Rect2(-0.5, -0.5, 1.0, 1.0)), "a room in another room's body keeps its own floor and water")
	if root_node != null:
		root_node.free()
	check_body_surface()
	check_cut(land)
	check_floors(land)
	check_rock_cap(land)
	end_test()

## FIX.519: the sheet of a body, whatever its kind, is water people see: the rooms standing in it have no floor and no water of their own
## (FrameLandFile.sheet_room()), so a sheet that is see-through and clears round the character (water_surface.gdshader without `body`,
## the sheet over a room at the water's bottom) left a pool's room a pit with its bed showing.
func check_body_surface() -> void:
	for kind: String in ["sea", "lake", "river"]:
		var land := FrameLandFile.new()
		land.from_raw(made_up(kind))
		var node: Node3D = FrameLand.build(land, &"f", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE), 0)
		var sheet := node.get_node_or_null("Water1") as MeshInstance3D
		check(sheet != null, "a %s has its sheet" % kind)
		if sheet != null:
			var material := sheet.material_override as ShaderMaterial
			var body: Variant = material.get_shader_parameter("body") if material != null else null
			var veil: bool = material != null and material.shader == FrameLand.WATER_SURFACE_SHADER and (body == null or float(body) < 0.5)
			check(material != null and not veil, "a %s's sheet is the water's surface, not the see-through sheet over a room under water" % kind)
		node.free()

## The land cut at the storey shown (FrameLand.make()), as the window draws no room of a storey over the body's: with storey s shown no
## vertex of the land (tops, faces, skirt) stands over the higher of s's cut level and the highest point of a storey at or under s; with
## the top storey shown the land is whole (its highest point drawn). A rule over every storey of the frame, not this file's numbers.
func check_cut(land: FrameLandFile) -> void:
	var storeys: Array = land.entry(&"f")["storeys"]
	var top: int = int(storeys[1])
	var highest: float = -INF
	for k: int in range(land.point_count(&"f")):
		highest = maxf(highest, land.height_at_index(&"f", k))
	for shown: int in range(int(storeys[0]), top + 1):
		var own: float = -INF
		for k: int in range(land.point_count(&"f")):
			if land.storey_at_index(&"f", k) <= shown:
				own = maxf(own, land.height_at_index(&"f", k))
		var most: float = maxf(FrameLand.cut_level(land.header, shown), own)
		var drawn: float = -INF
		for point: Vector3 in (FrameLand.make(land, &"f", Vector3i.ZERO, [Color(0.4, 0.5, 0.3)], shown)["ground"] as Array)[0]:
			drawn = maxf(drawn, point.y)
		check(drawn <= most + 0.001, "storey %d shown: no land over its cut (%.2f, the cut %.2f)" % [shown, drawn, most])
		if shown == top:
			check(is_equal_approx(drawn, highest), "the top storey shown: the land is whole (%.2f of %.2f)" % [drawn, highest])
	var low: Node3D = FrameLand.build(land, &"f", Vector3i.ZERO, [Color.WHITE], null, int(storeys[0]))
	var whole: Node3D = FrameLand.build(land, &"f", Vector3i.ZERO, [Color.WHITE], null, top)
	check((low.get_node("Land") as MeshInstance3D).mesh != (whole.get_node("Land") as MeshInstance3D).mesh, "the mesh is kept by the storey shown")
	low.free()
	whole.free()

## FIX.504: the land never stands over the floor of a room drawn with the storey shown (FrameLand.make()'s `floors`): a room of storey 0
## in the east cell under the land of storey 1, at its own floor or under the cut, has no vertex of the land inside its rectangle over its
## floor, at every storey shown and every floor; the west cell's land is untouched.
func check_floors(land: FrameLandFile) -> void:
	var rect := Rect2(0.5 * Grid.SIZE, -0.5 * Grid.SIZE, Grid.SIZE, Grid.SIZE)
	var inner: Rect2 = rect.grow(-0.01)
	var storeys: Array = land.entry(&"f")["storeys"]
	for shown: int in range(int(storeys[0]), int(storeys[1]) + 1):
		for floor: float in [FrameLand.cut_level(land.header, shown) - 0.1, 0.0, -2.0]:
			var floors: Array = [{"rect": rect, "floor": floor}]
			var over: float = -INF
			var west: float = -INF
			for point: Vector3 in (FrameLand.make(land, &"f", Vector3i.ZERO, [Color.WHITE], shown, floors)["ground"] as Array)[0]:
				if inner.has_point(Vector2(point.x, point.z)):
					over = maxf(over, point.y)
				elif point.x < rect.position.x - 0.01 and point.x > -0.5 * Grid.SIZE:
					west = maxf(west, point.y)
			check(over <= floor + 0.001, "storey %d shown, a room's floor at %.2f: no land over it in its rectangle (%.2f)" % [shown, floor, over])
			check(is_equal_approx(west, -1.5), "the land outside the room keeps its height (%.2f)" % west)

## FIX.449: the surround's rock round a room under rock standing a storey up, east of the frame, rises high; over the frame land's
## body (a room of a lower storey's water) it keeps under the land's floor there, and away from the land it rises as before.
func check_rock_cap(land: FrameLandFile) -> void:
	var cap: Dictionary = land.cap_of(&"f")
	check(not cap.is_empty() and (cap["box"] as Rect2i).has_area(), "the frame's land has a ceiling for the rock")
	check(is_equal_approx(float((cap["cap"] as PackedFloat32Array)[2]), -1.5), "widened past the body by CAP_REACH points")
	var kept: FrameLandFile = FrameLandFile._shared
	var kept_path: String = FrameLandFile._shared_path
	FrameLandFile._shared = land
	FrameLandFile._shared_path = BakeFolder.named("frame_land.bin")
	var holes: Array[Dictionary] = [{"rect": Rect2(24.0, -8.0, 16.0, 16.0), "floor": 4.6, "sky": InstanceSurround.UNDERGROUND}]
	var field := SurroundField.new(holes, {"land_cap": {"frame": "f", "origin": Vector3i.ZERO}}, 1)
	check(field.has_cap, "the surround reads the frame's ceiling")
	field.sample(Vector2(-4.0, 0.0))
	check(field.s_height <= -1.5 - InstanceSurround.FOOT + 0.001, "over the lower storey's water the rock keeps under its bed: %.2f" % field.s_height)
	field.sample(Vector2(64.0, 0.0))
	check(field.s_height > 4.6 + 2.0, "away from the land the rock rises as before: %.2f" % field.s_height)
	FrameLandFile._shared = kept
	FrameLandFile._shared_path = kept_path
