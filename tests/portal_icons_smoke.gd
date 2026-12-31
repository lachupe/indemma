# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	for size: float in [32.0, 16.0]:
		var icon := PortalIcon.new()
		root.add_child(icon)
		icon.build({"id": &"barrow:test", "icon": "door", "kind": "barrow",
			"front_fit": SpaceSchema.spot_fit(Vector2.ZERO, Vector2.ONE * size, 180.0)}, {})
		check_mound(icon, size, 0.0)
		icon.free()
	check_blocking()
	check_porch_glows()
	check_faded_turf_hill()
	hobbit_hole_models()
	if argument("map").is_empty():
		print("Portal icons: made-up checks done; no --map, so the real map's are skipped")
		end_test(1 if failed else 0)
		return
	await real_map()
	end_test(1 if failed else 0)

func check_blocking() -> void:
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.build({"id": &"barrow:turned", "icon": "door", "kind": "barrow",
		"front_fit": SpaceSchema.spot_fit(Vector2.ZERO, Vector2.ONE * 16.0, 180.0)}, {})
	icon.rotation_degrees.y = 45.0
	var low: float = icon.extent.get_center().y
	check(icon.blocks(Vector3(0.0, low, -20.0), Vector3(0.0, low, 20.0)), "A look through a turned model is blocked by it")
	check(not icon.blocks(Vector3(10.0, low, -20.0), Vector3(10.0, low, -8.0)),
		"A look past the corner of a turned model, inside its box in world axes, is not")
	check(icon.blocks(Vector3(0.0, low, 0.0), Vector3(0.0, low, 20.0)), "An eye inside the model is blocked")
	icon.rotation_degrees.y = 0.0
	var corner: Vector3 = icon.global_transform * (icon.extent.position + Vector3(0.05, 0.0, 0.05))
	var outward: Vector3 = (corner - icon.global_transform * icon.extent.get_center()) * Vector3(1.0, 0.0, 1.0)
	check(not icon.blocks(corner + outward.normalized() * 20.0 + Vector3.UP * 20.0, corner),
		"A body in the corner of the model's box, beside the model, seen from outside that corner, is not hidden by it")
	check(PortalIcon.FADE_OPACITY >= 0.4 and PortalIcon.FADE_OPACITY < 1.0, "A faded model stays well visible")
	icon.free()

func check_faded_turf_hill() -> void:
	var colour := Color(0.40, 0.55, 0.30)
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.build_smial(16.0, 16.0, {"turf": colour})
	icon.set_faded(true)
	var turf: MeshInstance3D = null
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.get_meta("label")) == "Turf":
			turf = piece
	check(turf != null, "A miniature hill has its turf")
	if turf != null:
		var flat: ShaderMaterial = Palette.faded(Palette.shade(null, colour, 1.0, 0.0, Palette.DETAIL_NONE))
		var seen := turf.material_override as ShaderMaterial
		check(seen != null and seen.shader == flat.shader, "A faded miniature hill is drawn by the fade shader")
		if seen != null:
			check_eq(seen.get_shader_parameter("tint"), flat.get_shader_parameter("tint"), "A faded miniature hill keeps its turf colour")
			check_eq(seen.get_shader_parameter("use_texture"), flat.get_shader_parameter("use_texture"), "A faded miniature hill is not a white veil")
	icon.set_faded(false)
	icon.free()

func check_porch_glows() -> void:
	for kind: String in ["house", "hut", "tower"]:
		check_glows_fade(kind, {}, false)
	check_glows_fade("house", {"model": "res://assets/town/meshy-mannish/Prancing_Pony_Inn.glb"}, true)

func check_glows_fade(kind: String, more: Dictionary, windows: bool) -> void:
	var icon := PortalIcon.new()
	root.add_child(icon)
	var record: Dictionary = {"id": StringName("%s:lit" % kind), "icon": kind, "kind": kind, "name": "A Lit House",
		"front_fit": SpaceSchema.spot_fit(Vector2.ZERO, Vector2.ONE * 16.0, 180.0)}
	record.merge(more)
	icon.build(record, {})
	check(not icon.find_children("LampGlow*", "MeshInstance3D", true, false).is_empty(), "A lived-in %s has a lit porch lantern" % kind)
	var lit: Array[GeometryInstance3D] = []
	for node: Node in icon.find_children("*", "GeometryInstance3D", true, false):
		if not (node is MeshInstance3D and icon.pieces.has(node as MeshInstance3D)):
			lit.append(node as GeometryInstance3D)
	check(not windows or lit.any(func(glow: GeometryInstance3D) -> bool: return glow is MultiMeshInstance3D), "The inn's model has lit windows")
	icon.set_faded(true)
	check(lit.all(func(glow: GeometryInstance3D) -> bool: return not glow.is_visible_in_tree()),
		"No lantern or window of a %s hangs in the air while it is seen through" % kind)
	icon.set_faded(false)
	check(lit.all(func(glow: GeometryInstance3D) -> bool: return glow.is_visible_in_tree()),
		"The lantern and windows of a %s are back when it is solid again" % kind)
	icon.free()

func argument(name: String) -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return ""

func check_mound(icon: PortalIcon, size: float, low: float) -> void:
	var names: Array = icon.pieces.map(func(piece: MeshInstance3D) -> String: return str(piece.name))
	var mound: MeshInstance3D = icon.get_node_or_null("Mound") as MeshInstance3D
	check(mound != null, "A barrow %s across has a mound: %s" % [size, names])
	if mound == null:
		return
	var shape: Dictionary = PortalIcon.barrow_shape(size, size, low)
	var box: AABB = mound.mesh.get_aabb()
	var radius: float = maxf(-box.position.x, box.end.x)
	var foot: float = radius * float(shape["foot"])
	var rise: float = box.end.y
	var under: float = foot
	while under > 0.0 and PortalIcon.mound_height(shape, Vector2(under, 0.0)) < -0.03:
		under -= 0.01
	var slope: float = (PortalIcon.mound_height(shape, Vector2(under - 0.25, 0.0)) - PortalIcon.mound_height(shape, Vector2(under, 0.0))) / 0.25
	print("Barrow on %s: radius %.2f, its foot at %.2f, rise %.2f over the floor (%.2f of its foot's radius), skirt %.2f under it, into the ground at %.2f at a slope of %.3f" % [
		size, radius, foot, rise, rise / foot, -box.position.y, under, slope])
	check(rise / foot >= 0.4, "Its mound rises a good share of its radius: %.2f of %.2f" % [rise, foot])
	check(box.position.y <= -PortalIcon.MOUND_SINK + 0.01 and box.position.y <= low - PortalIcon.MOUND_SINK + 0.01,
		"Its foot is sunk under the floor and the land's lowest %.2f: %.2f" % [low, box.position.y])
	check(slope < 0.35, "and it goes into the ground at a gentle slope, %.3f, not at a rim" % slope)
	check(icon.extent.position.x >= -size * 0.5 and icon.extent.end.x <= size * 0.5 and icon.extent.position.z >= -size * 0.5
		and icon.extent.end.z <= size * 0.5, "All of it stands within its footprint: %s" % icon.extent)
	check(mound.material_override is ShaderMaterial and (mound.material_override as ShaderMaterial).shader == RoomAttach.LAND_FLOOR,
		"Its turf is the ground's own")
	var arrays: Array = mound.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var top: int = 0
	for i: int in range(vertices.size()):
		if vertices[i].y > vertices[top].y:
			top = i
	check(normals[top].y > 0.9, "Its top faces up: %s" % normals[top])
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var a: Vector3 = vertices[indices[0]]
	var face_normal: Vector3 = (vertices[indices[2]] - a).cross(vertices[indices[1]] - a)
	check(face_normal.dot(normals[indices[0]]) > 0.0, "and its triangles are wound to face the way their normals do")
	var doorway: MeshInstance3D = icon.get_node_or_null("Doorway") as MeshInstance3D
	check(doorway != null and "Jamb" in names and "Capstone" in names and "Passage" in names and "Kerb" in names,
		"It has a doorway between jambs under a capstone, a walled passage and a kerb: %s" % [names])
	if doorway != null:
		var hole: AABB = doorway.transform * doorway.mesh.get_aabb()
		var face: float = float(shape["face"])
		check(hole.position.z < face and face < -radius * 0.3, "The doorway is at the mound's face towards the anchor: %s, face %.2f" % [hole, face])
		check(PortalIcon.mound_height(shape, Vector2(0.0, face + 0.01)) > hole.end.y + 0.6,
			"and the turf stands over it: %.2f over a doorway %.2f high" % [PortalIcon.mound_height(shape, Vector2(0.0, face + 0.01)), hole.end.y])

const NEAR: int = 2

func settle_scene() -> void:
	if await await_frames_until(func() -> bool: return app.window.drawn_whole()):
		return
	check(false, "The window settled")

func real_map() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(MapSource.require(), MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.catalogue != null, "The explorer loaded the map")
	if app.catalogue == null:
		return
	var map: MapCatalogue = app.catalogue
	var layout: MapLayout = map.layout
	var one_way: Array[String] = []
	var two_way: StringName = &""
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if SpaceSchema.front_stair(record).is_empty():
			continue
		if LocalSpaceRoot.way_leads_in(map, record):
			if two_way.is_empty() and SpaceSchema.front_stair(record) == "down" and layout.frame_of(str(layout.front_way(id).get("room", ""))) == MapLayout.WORLD:
				two_way = id
			continue
		var outside: String = str(layout.front_way(id).get("room", ""))
		one_way.append("%s at %s \"%s\" (%s)" % [id, outside, map.room_table.name_of(outside), SpaceSchema.front_stair(record)])
	print("Spaces entered by a way their anchor has not: %d\n  %s" % [one_way.size(), "\n  ".join(PackedStringArray(one_way))])
	var escape: Dictionary = layout.space(space_holding(layout, "mume:14629994"))
	var escape_from: String = str(layout.front_way(space_holding(layout, "mume:14629994")).get("room", ""))
	check(not escape.is_empty() and escape_from == "7642" and SpaceSchema.front_stair(escape) == "down",
		"The Escape Passage is entered down from A Road through the Grey Mountains: %s %s" % [escape_from, SpaceSchema.front_stair(escape)])
	check(not LocalSpaceRoot.way_leads_in(map, escape), "and that road has no way down into it: %s" % [map.exits_of("7642").keys()])
	var escape_id: String = str(space_holding(layout, "mume:14629994"))
	check(one_way.any(func(line: String) -> bool: return line.begins_with(escape_id + " at 7642 ")),
		"The Escape Passage is among the spaces entered by a way their anchor has not (%d)" % one_way.size())
	var radius: int = app.window.radius
	app.window.radius = NEAR
	app.navigator.request_room("7642", true)
	await settle_scene()
	check(app.window.view_of("7642") != null, "The road (7642) is drawn, to look at what stands on it")
	var passage: LocalSpaceRoot = app.window.local_spaces.space_roots.get(space_holding(layout, "mume:14629994"))
	check(passage == null or passage.icon == null, "Nothing stands for it on the road: %s" % [
		passage.icon.kind if passage != null and passage.icon != null else "nothing"])
	check(not two_way.is_empty(), "Some space in the world is entered by a way down its anchor has")
	if not two_way.is_empty():
		var anchor: String = str(layout.front_way(two_way).get("room", ""))
		app.navigator.request_room(anchor, true)
		await settle_scene()
		var head: LocalSpaceRoot = app.window.local_spaces.space_roots.get(two_way)
		check(head != null and head.icon != null and head.icon.kind in ["stair", "shaft"],
			"At %s the space %s still has its head: %s" % [anchor, two_way, head.icon.kind if head != null and head.icon != null else "nothing"])
	app.window.radius = radius
	await lighthouses(map)
	place_models(map)
	entrances(map)
	shire_holes(map)
	await homes_outside(map)
	var angmar: StringName = space_holding(layout, "mume:14167223")
	var angmar_record: Dictionary = layout.space(angmar)
	var angmar_fit: Dictionary = angmar_record.get("front_fit", {})
	var hill: Vector3i = layout.cell_of("7589")
	var fit_at: Vector2 = angmar_fit.get("at", Vector2.INF)
	check(str(angmar_record.get("display", "")) == "portal" and str(layout.front_way(angmar).get("room", "")) == "7589",
		"The Angmar Burial Mound is an instance entered from the Strange-looking Hill: %s from %s" % [
			angmar_record.get("display", ""), layout.front_way(angmar).get("room", "")])
	check(absf(fit_at.x - hill.x) <= 0.5 and absf(fit_at.y - hill.y) <= 0.5,
		"and its Portal stands inside the Hill's cell %s: %s" % [hill, fit_at])
	var barrow_id: StringName = &""
	var ids: Array = SpaceRead.space_ids(layout)
	ids.sort()
	for id: StringName in ids:
		var candidate: Dictionary = layout.space(id)
		if str(candidate.get("kind", "")) == "barrow" and str(candidate.get("icon", "")) == "door" and str(candidate.get("display", "")) == "portal" \
				and not bool(candidate.get("inside", false)) and SpaceSchema.front_stair(candidate).is_empty() \
				and layout.frame_of(str(layout.front_way(id).get("room", ""))) == MapLayout.WORLD \
				and FootRead.land_owns_foot(layout, id, []):
			barrow_id = id
			break
	if barrow_id.is_empty():
		print("Portal icons: no barrow of the world with a footprint the land owns on this map; its blend checks skipped")
		return
	app.navigator.request_room(str(layout.front_way(barrow_id).get("room", "")), true)
	await settle_scene()
	var barrow: LocalSpaceRoot = app.window.local_spaces.space_roots.get(barrow_id)
	check(barrow != null and barrow.icon != null and barrow.icon.kind == "door", "The barrow %s stands off its front room: %s" % [barrow_id,
		barrow.icon.kind if barrow != null and barrow.icon != null else "nothing"])
	if barrow == null or barrow.icon == null:
		return
	var record: Dictionary = layout.space(barrow_id)
	var ground: Dictionary = barrow.icon.ground_of(record, barrow.look())
	var fit_size: Vector2 = record["front_fit"]["size"]
	check_mound(barrow.icon, fit_size.x * Grid.SIZE, float(ground["low"]))
	var mound: MeshInstance3D = barrow.icon.get_node_or_null("Mound") as MeshInstance3D
	check(barrow.ground == null or barrow.ground.get_child_count() == 0,
		"The land owns its footprint and lays its ground: %s pieces of its own" % [barrow.ground.get_child_count() if barrow.ground != null else 0])
	check(mound != null and ((mound.material_override as ShaderMaterial).get_shader_parameter("ground_color") as Color).is_equal_approx(ground["tint"]),
		"Its turf is its anchor's ground colour: %s and %s" % [
			(mound.material_override as ShaderMaterial).get_shader_parameter("ground_color") if mound != null else null, ground["tint"]])
	check_blend(barrow, barrow_id)

func entrances(map: MapCatalogue) -> void:
	var layout: MapLayout = map.layout
	var overlay: MapOverlay = app.overlay
	var by_look: Dictionary[String, PackedStringArray] = {}
	var wrong: PackedStringArray = []
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("display", "")) != "portal" or not SpaceSchema.front_stair(record).is_empty():
			continue
		var icon: String = str(record.get("icon", ""))
		var smial: bool = Settlements.hobbit_house(map, overlay, icon, SpaceRead.members_of(layout, id))
		var piece: String = BuildingFront.entrance_of(map, EntranceModels.way_of(map, record, {}))
		if piece.is_empty():
			continue
		var look: String = EntranceModels.look_of_piece(piece)
		var members: Array[String] = SpaceRead.members_of(layout, id)
		var region: String = Settlements.region_around(map, overlay, members)
		if not by_look.has(look):
			by_look[look] = PackedStringArray()
		by_look[look].append("%s \"%s\" (%s, %s, %s): %s" % [id, record.get("name", ""), icon, record.get("kind", ""), region, piece])
		if look == "evil" and region in ["rivendell", "lorien", "grey_havens", "valinor", "shire"]:
			wrong.append("%s: the evil gate in %s" % [id, region])
		var keep: bool = look == "dark_keep"
		var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
		if keep and (icon != "dark_tower" or minf(size.x, size.y) < DoorLook.DARK_KEEP_LEAST):
			wrong.append("%s: the dark keep for a %s on %s" % [id, icon, size])
		var cave_door: bool = look == "cave_door" and icon == "cave" and str(record.get("kind", "")) == "cave"
		if not cave_door and (icon in ["cave", "town", "village", "ship", "path", "shaft"] or (icon == "dark_tower" and not keep) or smial \
				or str(record.get("kind", "")) in ["barrow", "cave", "mine"]):
			wrong.append("%s: a model for a %s %s (hobbit-hole %s)" % [id, icon, record.get("kind", ""), smial])
		var storeys: int = int(record.get("storeys", 0))
		var least: int = 1 << 30
		for other: String in DoorLook.pieces_of(look):
			least = mini(least, DoorLook.piece_storeys(other))
		if storeys > 0 and DoorLook.piece_storeys(piece) > maxi(storeys, least):
			wrong.append("%s \"%s\": %s of %d storeys for a place of %d" % [id, record.get("name", ""), piece, DoorLook.piece_storeys(piece), storeys])
	for look: String in by_look:
		print("Entrances of the look %s: %d\n  %s" % [look, by_look[look].size(), "\n  ".join(by_look[look])])
	var housed: PackedStringArray = []
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("icon_rung", "")) == "hand":
			continue
		var said: bool = (record.get("hand", {}) as Dictionary).get("family", "") in ["village", "town"] \
			or not SpaceKind.named_icon(str(record.get("name", ""))).is_empty()
		if said and str(record.get("icon", "")) in SpaceKind.NAMED_OVER:
			housed.append("%s \"%s\" (%s by %s)" % [id, record.get("name", ""), record.get("icon", ""), record.get("icon_rung", "")])
	check(housed.is_empty(), "No village or town is drawn as a house or a hut (FIX.797 step 4): %s" % [housed])
	check(wrong.is_empty(), "Every Meshy entrance on the map is where its look belongs: %s" % [wrong])
	check(by_look.has("tower") and by_look.has("ruined_tower") and by_look.has("ruined_house") and not by_look.has("castle"),
		"The map has towers and ruins drawn by the Meshy models, and no castle's towers for a gate (FIX.522): %s" % [by_look.keys()])

func hobbit_hole_models() -> void:
	var pool: Array[String] = SmialModel.names()
	check(not pool.is_empty() and pool.all(func(name: String) -> bool: return not (SmialModel.models()[name] as Dictionary).has("retired")),
		"The hobbit-house pool holds only current models: %s" % [pool])
	var ground: Rect2 = PortalIcon.smial_ground(16.0, 16.0)
	for name: String in pool:
		var placed: Dictionary = SmialModel.fit(name, ground)
		check(not placed.is_empty(), "The %s fits a smial's ground on a cell: %s" % [name, ground])
		print("Hobbit house %s on a cell: %s" % [name, placed.get("size", "does not fit")])
		if placed.is_empty():
			continue
		var parts: Array[Array] = SmialModel.parts(name)
		var box := AABB()
		for each: Array in parts:
			var piece: AABB = ((placed["transform"] as Transform3D) * (each[1] as Transform3D)) * (each[0] as Mesh).get_aabb()
			box = piece if box.size == Vector3.ZERO else box.merge(piece)
		check(not parts.is_empty() and box.position.x >= ground.position.x - 0.05 and box.end.x <= ground.end.x + 0.05
			and box.position.z >= ground.position.y - 0.05 and box.end.z <= ground.end.y + 0.05 and absf(box.position.y) < 0.2,
			"and stands on it: %s on %s" % [box, ground])
		var door: Vector3 = placed["door"]
		var facing: Vector3 = ((placed["transform"] as Transform3D).basis * Vector3.BACK).normalized()
		check(placed["out"] == Vector3.FORWARD and facing.is_equal_approx(Vector3.FORWARD) and absf(door.x - ground.get_center().x) < 0.01
			and door.z >= ground.position.y - 0.01 and door.z < ground.get_center().y,
			"its round door faces -Z in the middle of its front: %s, facing %s" % [door, facing])
		check(float(placed["door_height"]) >= FolkSize.door_least(SmialModel.HOBBIT) and float(placed["door_height"]) <= FolkSize.door_most(SmialModel.HOBBIT),
			"and is a door's size: %.2f" % float(placed["door_height"]))
	var chosen: Dictionary[String, int] = {}
	var steady: bool = true
	for i: int in range(40):
		var place: String = "house:mume:%d" % (1000 + 37 * i)
		var first: Dictionary = SmialModel.choose(place, ground)
		var again: Dictionary = SmialModel.choose(place, ground)
		steady = steady and not first.is_empty() and first.get("name") == again.get("name")
		chosen[str(first.get("name", ""))] = chosen.get(str(first.get("name", "")), 0) + 1
	check(steady and chosen.size() >= 3, "The same place keeps its model and places vary: %s" % [chosen])
	check(SmialModel.choose("house:test", PortalIcon.smial_ground(64.0, 16.0)).is_empty(),
		"A long house keeps the hill: no model fills a footprint four cells long")
	var icon := PortalIcon.new()
	icon.space = &"house:test"
	root.add_child(icon)
	icon.build_hole(16.0, 16.0, {})
	var names: Array = icon.pieces.map(func(piece: MeshInstance3D) -> String: return str(piece.name))
	check("Model" in names and str(icon.get_meta("smial_model", "")) == str(SmialModel.choose("house:test", ground).get("name")),
		"A hobbit's house drawn as its model is the model chosen for it: %s, %s" % [names, icon.get_meta("smial_model", "")])
	icon.free()
	var hand := PortalIcon.new()
	hand.space = &"house:test"
	root.add_child(hand)
	check(hand.build_smial_model(16.0, 16.0, "hobbit_stone_cottage") and str(hand.get_meta("smial_model", "")) == "hobbit_stone_cottage",
		"and a hand's choice stands instead")
	hand.free()
	var long := PortalIcon.new()
	long.space = &"house:test"
	root.add_child(long)
	long.build_hole(64.0, 16.0, {})
	var long_names: Array = long.pieces.map(func(piece: MeshInstance3D) -> String: return str(piece.name))
	check("Turf" in long_names and "Door" in long_names and not "Model" in long_names, "A long one is the hill: %s" % [long_names])
	long.free()
	cosy_homes()

func cosy_homes() -> void:
	var square := Rect2(-8.0, -8.0, 16.0, 16.0)
	var chosen: Dictionary[String, int] = {}
	var steady: bool = true
	for i: int in range(40):
		var place: String = "cave:mume:%d" % (5000 + 41 * i)
		var first: Dictionary = SmialModel.cosy(place, square)
		steady = steady and not first.is_empty() and first.get("name") == SmialModel.cosy(place, square).get("name")
		chosen[str(first.get("name", ""))] = chosen.get(str(first.get("name", "")), 0) + 1
	var pool: Array = chosen.keys()
	pool.sort()
	var cosy: Array = SmialModel.COSY.duplicate()
	cosy.sort()
	check(steady and pool == cosy, "A home keeps its small model, one of the two cosy ones: %s" % [chosen])
	var small: Array[String] = SmialModel.COSY.duplicate()
	for name: String in small:
		var placed: Dictionary = SmialModel.cosy("cave:test", square, name)
		check(str(placed.get("name", "")) == name, "The %s stands as a cosy home where a hand names it" % name)
		if placed.is_empty():
			continue
		var box := AABB()
		for each: Array in SmialModel.parts(name):
			var piece: AABB = ((placed["transform"] as Transform3D) * (each[1] as Transform3D)) * (each[0] as Mesh).get_aabb()
			box = piece if box.size == Vector3.ZERO else box.merge(piece)
		var size: Vector3 = placed["size"]
		print("Cosy %s: %.2f across, %.2f deep, %.2f high, door %.2f, scale %.2f, box %s" % [name, size.x, size.z, size.y,
			float(placed["door_height"]), float(placed["scale"]), box])
		check(size.x <= SmialModel.COSY_ACROSS + 0.01 and size.z <= SmialModel.COSY_ACROSS + 0.01 and size.y < 4.15 + 0.5,
			"It is small, half a cell across and no higher than a house's eaves: %s" % size)
		check(float(placed["door_height"]) <= SmialModel.COSY_DOOR + 0.01 and (name == "hobbit_mossy_hole" or float(placed["door_height"]) >= 1.5),
			"with a hobbit's door: %.2f" % float(placed["door_height"]))
		check(absf(box.get_center().x) < 0.6 and absf(box.get_center().z) < 0.05 and absf(box.position.y) < 0.2,
			"in the middle of its square, on the ground: %s" % box)
		var facing: Vector3 = ((placed["transform"] as Transform3D).basis * Vector3.BACK).normalized()
		var door: Vector3 = placed["door"]
		check(facing.is_equal_approx(Vector3.FORWARD) and absf(door.x) < 0.01 and door.z < 0.0 and door.z >= box.position.z - 0.01,
			"its round door towards -Z: %s" % door)
	var icon := PortalIcon.new()
	icon.space = &"cave:test"
	root.add_child(icon)
	check(icon.build_home(16.0, 16.0) and bool(icon.get_meta("smial_home", false))
		and str(icon.get_meta("smial_model", "")) == str(SmialModel.cosy("cave:test", square).get("name")),
		"PortalIcon draws a home as the cosy model chosen for it: %s" % icon.get_meta("smial_model", ""))
	icon.free()

func homes_outside(map: MapCatalogue) -> void:
	var layout: MapLayout = map.layout
	for case: Array in [[space_holding(layout, "mume:6762355"), "118124", "117736", "Cosy Smial"]]:
		var id: StringName = case[0]
		var room: String = case[1]
		var anchor: String = case[2]
		var record: Dictionary = layout.space(id)
		if not map.room_table.has(room) or record.is_empty():
			check(false, "%s (%s) and its space %s are on the map" % [case[3], room, id])
			continue
		var members: Array[String] = SpaceRead.members_of(layout, id)
		check(room in members and str(layout.front_way(id).get("room", "")) == anchor, "%s is of %s, entered from %s: %s, %s" % [case[3], id, anchor, members, layout.front_way(id).get("room")])
		check(Settlements.is_home(map, app.overlay, members) and not Settlements.is_smial(map, app.overlay, members),
			"%s is a hobbit's home outside the Shire (%s)" % [case[3], Settlements.region_around(map, app.overlay, members)])
		check(str(record.get("display", "")) == "portal" and SpaceSchema.front_stair(record).is_empty() and str(record.get("icon", "")) in ["house", "hut"],
			"and an instance entered through its model: %s by %s, icon %s, way '%s'" % [record.get("display"), record.get("display_by"), record.get("icon"), SpaceSchema.front_stair(record)])
		var grass: String = FootRead.ground_terrain(map, record, str(map.layout.front_way(StringName(str(record["id"]))).get("room", "")))
		check(grass == "FIELD", "on grass: %s" % grass)
		app.navigator.request_room(anchor, true)
		await settle_scene()
		var home: LocalSpaceRoot = app.window.local_spaces.space_roots.get(id)
		check(home != null and home.icon != null and home.cap == null, "At %s its model stands, and no rock: %s" % [anchor, app.window.local_spaces.space_roots.keys().filter(
			func(key: StringName) -> bool: return str(key).begins_with(str(id)))])
		for member: String in members:
			check(app.window.view_of(member) == null, "Its room %s is not drawn outside it" % member)
		if home == null or home.icon == null:
			continue
		var icon: PortalIcon = home.icon
		var names: Array = icon.pieces.map(func(piece: MeshInstance3D) -> String: return str(piece.name))
		var model: String = str(icon.get_meta("smial_model", ""))
		var footprint: Vector2 = SpaceSchema.fit_units(record, Vector2.ZERO)
		var again := PortalIcon.new()
		home.add_child(again)
		again.build(record, {})
		check("Model" in names and bool(icon.get_meta("smial_home", false)) and model in SmialModel.COSY and again.get_meta("smial_model", "") == model
			and not "Turf" in names and not "Mound" in names, "It is a cosy hobbit-hole model, the same when built again: %s %s" % [model, names])
		again.free()
		var size: Vector3 = icon.get_meta("smial_size", Vector3.ZERO)
		check(size.x > 3.0 and size.x <= SmialModel.COSY_ACROSS + 0.01 and size.x <= footprint.x * 0.6 and size.y < 4.6,
			"small on its square: %s on a footprint %s" % [size, footprint])
		var to_anchor: Vector3 = app.window.center(anchor) - home.global_position
		var out: Vector3 = (home.global_transform.basis * Vector3.FORWARD).normalized()
		to_anchor.y = 0.0
		check(to_anchor.length() > 0.01 and out.dot(to_anchor.normalized()) > 0.9, "its round door towards %s: facing %s, the anchor at %s" % [anchor, out, to_anchor])
		var scale: float = home.global_transform.basis.get_scale().y
		var parent: StringName = record.get("parent", MapLayout.WORLD)
		var around: float = float(layout.space(parent).get("scale", 1.0)) if str(layout.space(parent).get("display", "")) == "miniature" else 1.0
		var lift: float = home.global_position.y - app.window.center(anchor).y
		print("Home %s \"%s\": %s, %.2f x %.2f x %.2f in its frame, drawn at %.3f (its frame at %.3f: parent %s %s at %.3f), %.3f over the anchor's middle, footprint %s by %s, %.2f from the anchor" % [
			id, case[3], model, size.x, size.z, size.y, scale, around, parent, layout.space(parent).get("display", ""),
			float(layout.space(parent).get("scale", 1.0)), lift, footprint, record.get("footprint_by", ""), to_anchor.length()])
		check(absf(scale - around) < 0.001, "drawn at the scale of the frame it stands in (a miniature's, or 1): %.3f, the frame %.3f" % [scale, around])
		check(absf(lift) <= 1.5 * scale, "standing on the anchor's ground: %.3f over it at scale %.3f" % [lift, scale])

class MapHolder extends Node3D:
	var catalogue: MapCatalogue
	var overlay: MapOverlay

func shire_holes(map: MapCatalogue) -> void:
	var holder := MapHolder.new()
	holder.catalogue = map
	holder.overlay = app.overlay
	root.add_child(holder)
	var modelled: Array[String] = []
	var astray: Array[String] = []
	var homes: int = 0
	for id: StringName in SpaceRead.space_ids(map.layout):
		var record: Dictionary = map.layout.space(id)
		if not str(record.get("icon", "house")) in ["house", "hut"] or str(record.get("display", "")) != "portal":
			continue
		var icon := PortalIcon.new()
		holder.add_child(icon)
		icon.build(record, {})
		if icon.has_meta("smial_model"):
			var again := PortalIcon.new()
			holder.add_child(again)
			again.build(record, {})
			var region: String = Settlements.region_around(map, app.overlay, SpaceRead.members_of(map.layout, id))
			modelled.append("%s %s (%s%s)" % [id, icon.get_meta("smial_model"), region, ", a home outside the Shire" if icon.has_meta("smial_home") else ""])
			var is_home: bool = bool(icon.get_meta("smial_home", false))
			homes += 1 if is_home else 0
			if again.get_meta("smial_model", "") != icon.get_meta("smial_model") or (icon.home(record) and str(record.get("model", "")).is_empty()) != is_home \
					or (not is_home and (not icon.smial(record) or not region in Settlements.SMIAL_REGIONS)) or (is_home and region in Settlements.SMIAL_REGIONS):
				astray.append("%s: %s in %s, again %s" % [id, icon.get_meta("smial_model"), region, again.get_meta("smial_model", "")])
			again.free()
		icon.free()
	holder.free()
	print("Hobbit-hole models on the map: %d\n  %s" % [modelled.size(), "\n  ".join(PackedStringArray(modelled))])
	check(modelled.size() > homes and astray.is_empty(),
		"Hobbit-hole models stand for the Shire's hobbit-holes, and small for the homes named a hobbit hole or a smial outside it (%d), the same each build: %s" % [homes, astray])

func lighthouses(map: MapCatalogue) -> void:
	for id: StringName in [space_holding(map.layout, "mm:1648"), space_holding(map.layout, "mume:8271050")]:
		var record: Dictionary = map.layout.space(id)
		check(str(record.get("model", "")) == "res://assets/town/meshy-elven/Elven_Lighthouse.glb" and record.get("display", "") == "portal",
			"The lighthouse %s is drawn as the elven lighthouse: %s, %s" % [id, record.get("model"), record.get("display")])
		if record.is_empty():
			continue
		var tower_from: String = str(map.layout.front_way(id).get("room", ""))
		app.navigator.request_room(tower_from, true)
		await settle_scene()
		var tower: LocalSpaceRoot = app.window.local_spaces.space_roots.get(id)
		var icon: PortalIcon = tower.icon if tower != null else null
		check(icon != null and icon.has_meta("model") and icon.extent.size.y > 25.0 and icon.extent.size.y < 32.0,
			"and at %s it stands as the model, %s tall" % [tower_from, icon.extent.size.y if icon != null else -1.0])

func place_models(map: MapCatalogue) -> void:
	var bare: PackedStringArray = []
	var strayed: PackedStringArray = []
	var stood: int = 0
	var spent: PackedStringArray = []
	for id: StringName in SpaceRead.space_ids(map.layout):
		var record: Dictionary = map.layout.space(id)
		if str(record.get("display", "")) != "portal" or not str(record.get("icon", "")) in CaveMouth.SETTLEMENTS:
			continue
		var model: String = str(record.get("model", ""))
		if model.ends_with(".glb"):
			for way: Dictionary in ways_with_the_icon(map, id):
				stood += 1
				var drawn: String = model_drawn_at(map, id, way)
				if drawn != model:
					strayed.append("%s:%s %s draws %s, not %s" % [way["room"], way["dir"], id, drawn, model])
			continue
		if record.has("model"):
			continue
		var icon := PortalIcon.new()
		icon.space = id
		root.add_child(icon)
		var row: Dictionary = CampOutside.row_of(record)
		var asked: int = Time.get_ticks_usec()
		var parts: Array[MiniatureMeshes.Part] = CampOutside.parts_in(row)
		var loaded: int = Time.get_ticks_usec()
		if not parts.is_empty():
			CampOutside.outside_meshes(str(id), row)
		var began: int = Time.get_ticks_usec()
		icon.build(record, {})
		var made: int = Time.get_ticks_usec()
		Placement.drape(icon, icon.pieces, func(at: Vector3) -> float: return at.x * 0.1, 0.0, true)
		spent.append("%s %.1f + %.1f + %.1f + %.1f" % [id, (loaded - asked) / 1000.0, (began - loaded) / 1000.0, (made - began) / 1000.0, (Time.get_ticks_usec() - made) / 1000.0])
		if not icon.pieces.any(func(piece: MeshInstance3D) -> bool: return str(piece.get_meta("label", "")) == "Camp"):
			bare.append("%s %s" % [id, icon.pieces.map(func(piece: MeshInstance3D) -> String: return str(piece.get_meta("label", "")))])
		icon.free()
	print("ways of towns and villages with a model of their own: %d" % stood)
	print("small outsides, ms to load + to merge + to pour the houses and build + to lay on the land: %s" % ", ".join(spent))
	check(stood > 0, "The layout has ways of towns and villages with a model of their own")
	check(strayed.is_empty(), "Every way with a town's or village's icon draws the model its space has: %s" % [strayed])
	check(bare.is_empty(), "Every town or village without a model is a small outside or a kit house: %s" % [bare])

func ways_with_the_icon(map: MapCatalogue, id: StringName) -> Array[Dictionary]:
	var record: Dictionary = map.layout.space(id)
	var ways: Array[Dictionary] = []
	for way: Dictionary in map.layout.portals_of(id):
		if str(way["look"]) != "model" or GemStand.fronted_way(map.layout, str(id), str(way["room"])):
			continue
		if bool(way["front"]) and SpaceSchema.front_stair(record).is_empty() or not bool(way["front"]) and str(way["icon"]) == str(record["icon"]):
			ways.append(way)
	return ways

func model_drawn_at(map: MapCatalogue, id: StringName, way: Dictionary) -> String:
	var made := LocalSpaceRoot.new()
	root.add_child(made)
	var outer: StringName = map.layout.frame_of(str(way["room"]))
	if bool(way["front"]):
		made.configure(map, app.overlay, id, app.window.buildings, Vector3i.ZERO, outer)
	else:
		made.configure_portal(map, app.overlay, way, app.window.buildings, Vector3i.ZERO, outer)
	var drawn: String = str(made.icon.get_meta("model", "none")) if made.icon != null else "nothing"
	made.queue_free()
	return drawn

func check_blend(barrow: LocalSpaceRoot, space: StringName) -> void:
	var layout: MapLayout = app.layout
	var record: Dictionary = layout.space(space)
	check(FootRead.blends_with_land(layout, space), "The barrow's footprint blends with the land")
	check(is_equal_approx(GroundKinds.LAND_ROUND, 16.0 / WorldTerrainScript.MASK_TEXELS),
		"The ground's corner is rounded by a texel of the land's mask, as the land's is: %.1f" % GroundKinds.LAND_ROUND)
	var level: float = float(record.get("land", 0.0)) + SurfaceRank.offset(SurfaceRank.Layer.FOOT_GROUND)
	var land_sides: int = 0
	var worst_rim: float = 0.0
	var worst_middle: float = 0.0
	var wander_range: float = 0.0
	var ground_sides: int = 0
	var worst_ground: float = 0.0
	var blended: int = 0
	var memo: Dictionary = {}
	var reach: float = LocalSpaceRoot.RIM_REACH + LocalSpaceRoot.RIM_EASE
	var ease: float = LocalSpaceRoot.GROUND_EASE
	for piece: Node in barrow.ground.get_children():
		var view := piece as MeshInstance3D
		var material := view.material_override as ShaderMaterial
		var origin: Vector2 = material.get_shader_parameter("map_origin")
		var cell := Vector2i(roundi(origin.x / Grid.SIZE), roundi(-origin.y / Grid.SIZE))
		var at_cell := Vector3i(cell.x, cell.y, 0)
		var joined: Array[int] = []
		for side: int in range(4):
			var across: Array = GroundEdges.owner(app.catalogue, at_cell + Grid.OFFSETS[side], memo)
			if int(across[0]) == GroundKinds.ROOM and GroundEdges.join(app.catalogue, app.overlay, at_cell, side, memo) == GroundKinds.GROUND:
				joined.append(side)
		if not (FootRead.rim(layout, space, at_cell).get("g", PackedColorArray()) as PackedColorArray).is_empty():
			blended += 1
		var sides: Variant = material.get_shader_parameter("land_sides")
		if not sides is Vector4:
			sides = Vector4.ZERO
		if not joined.is_empty():
			ground_sides += joined.size()
			for vertex: Vector3 in view.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var from_side := Vector4(vertex.x + 8.0, vertex.z + 8.0, 8.0 - vertex.x, 8.0 - vertex.z)
				if (sides as Vector4) != Vector4.ZERO and GroundKinds.from_land(sides, Vector2(vertex.x, vertex.z)) < reach:
					continue
				for side: int in joined:
					if from_side[side] > 0.01:
						continue
					var along: float = vertex.x if side % 2 == 1 else vertex.z
					var target: float = GroundEdges.join_level(app.catalogue, app.overlay, at_cell, side, along, memo)
					var y: float = (view.global_transform * vertex).y - barrow.ground.global_position.y
					worst_ground = maxf(worst_ground, absf(y - target))
		if sides == Vector4.ZERO:
			continue
		for side: int in range(4):
			if (sides as Vector4)[side] < 0.5:
				continue
			land_sides += 1
			var reaches: Array[float] = []
			for k: int in range(33):
				var along: float = -8.0 + 16.0 * k / 32.0
				var local: Vector2 = [Vector2(-8.0, along), Vector2(along, -8.0), Vector2(8.0, along), Vector2(along, 8.0)][side]
				reaches.append(footprint_reach(origin + local))
			wander_range = maxf(wander_range, reaches.max() - reaches.min())
		var vertices: PackedVector3Array = view.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for vertex: Vector3 in vertices:
			var in_from: float = GroundKinds.from_land(sides, Vector2(vertex.x, vertex.z))
			var at: Vector3 = view.global_transform * vertex
			var there := Vector2(cell.x + vertex.x / Grid.SIZE, cell.y - vertex.z / Grid.SIZE)
			var land: float = GroundHeight.land_between(layout, there) - SurfaceRank.LAND_UNDER
			var y: float = at.y - barrow.ground.global_position.y
			var near_room: bool = joined.any(func(side: int) -> bool:
				return Vector4(vertex.x + 8.0, vertex.z + 8.0, 8.0 - vertex.x, 8.0 - vertex.z)[side] < ease)
			if near_room:
				continue
			if in_from <= LocalSpaceRoot.RIM_REACH:
				worst_rim = maxf(worst_rim, absf(y - land))
			elif in_from >= LocalSpaceRoot.RIM_REACH + LocalSpaceRoot.RIM_EASE:
				worst_middle = maxf(worst_middle, absf(y - level))
	print("Barrow's footprint: %d sides the land lies across, the line wandering over %.2f units along one, the rim %.3f off the land, the middle %.3f off its level" % [
		land_sides, wander_range, worst_rim, worst_middle])
	print("Barrow's footprint: %d sides meet a room as one ground, their edge %.3f off the room's height; %d pieces blend their colour" % [
		ground_sides, worst_ground, blended])
	var owned: bool = FootRead.land_owns_foot(layout, space, [])
	if not owned:
		check(ground_sides > 0, "It meets its front room as one ground: %d sides" % ground_sides)
		check(blended > 0, "The rooms' colour runs on across: %d pieces blend" % blended)
		check(land_sides >= 4, "The land lies across several of its sides: %d" % land_sides)
		check(wander_range > 1.0, "Its edge is no straight cell edge: the line wanders over %.2f units along a side" % wander_range)
	check(worst_ground < 0.01, "Its edge there stands at the Hill's floor: %.3f off" % worst_ground)
	check(worst_rim < 0.01, "Its rim meets the land's height where the line runs: %.3f off" % worst_rim)
	check(worst_middle < 0.01, "and round the mound it stays level: %.3f off" % worst_middle)
	check(absf(barrow.icon.global_position.y - float(record.get("land", 0.0))) < 0.01, "The mound stands at the footprint's land: %.2f" % barrow.icon.global_position.y)
	var terrain: Variant = app.world_terrain
	var surface: Variant = terrain.surface
	if not (surface != null and surface.loaded and terrain.visible):
		print("The land's mask over the footprint was NOT looked at: the land is %s" % (
			"not there" if surface == null else "not loaded" if not surface.loaded else "not shown"))
	if surface != null and surface.loaded and terrain.visible:
		var t: int = WorldTerrainScript.MASK_TEXELS
		var rect: Rect2 = FootRead.footprint_rect(layout, space)
		var values: Dictionary = {}
		for j: int in range(roundi((surface.north + 0.5 - rect.end.y) * t), roundi((surface.north + 0.5 - rect.position.y) * t)):
			for i: int in range(roundi((rect.position.x - surface.west + 0.5) * t), roundi((rect.end.x - surface.west + 0.5) * t)):
				values[terrain._mask_base[j * surface.width * t + i]] = true
		check(values.keys() == ([0] if owned else [WorldTerrainScript.FOOTPRINT_MARK]),
			"The land's mask over the footprint: %s (%s)" % [values.keys(), "the land's own" if owned else "its hole marked apart"])

static func edge_reach(p: Vector2) -> float:
	var n: float = edge_noise(p * 0.19) * 0.7 + edge_noise(p * 0.71 + Vector2(17.0, 5.0)) * 0.3
	return 3.6 * smoothstep(0.18, 0.82, n)

static func footprint_reach(p: Vector2) -> float:
	return edge_reach(p) + 4.0 * smoothstep(0.2, 0.8, edge_noise(p * 0.025 + Vector2(-31.0, 11.0)))

static func edge_noise(p: Vector2) -> float:
	var i := Vector2(floorf(p.x), floorf(p.y))
	var f: Vector2 = p - i
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var c := Vector2i(int(i.x), int(i.y))
	return lerpf(lerpf(edge_hash(c), edge_hash(c + Vector2i(1, 0)), f.x), lerpf(edge_hash(c + Vector2i(0, 1)), edge_hash(c + Vector2i(1, 1)), f.x), f.y)

const U32: int = 0xFFFFFFFF

static func edge_hash(c: Vector2i) -> float:
	var h: int = mul32(c.x & U32, 1597334677) ^ mul32(c.y & U32, 3812015801)
	h ^= h >> 15
	h = mul32(h, 2246822519)
	h ^= h >> 13
	return float(h & 16777215) / 16777215.0

static func mul32(a: int, b: int) -> int:
	return (a * (b & 0xFFFF) + (((a * (b >> 16)) & 0xFFFF) << 16)) & U32
