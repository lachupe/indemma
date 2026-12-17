# tier: map
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const CheckPlaces = preload("res://tools/murals/check_places.gd")

const SECOND_SEARCH: Dictionary[String, String] = {
	"mume:5819312": "men_battle",
	"mume:1940443": "dwarven",
	"mume:11914490": "elven",
	"mume:16513628": "dwarven",
	"mume:10860421": "orcish",
	"mume:9818829": "fornost_citadel",
	"mume:13687411": "men_battle",
}

const BUILT: Dictionary[String, String] = {
	"mume:598433": "wall",
	"mume:11696219": "wall",
	"mume:5819312": "wall",
	"mume:9068073": "ceiling",
}

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	var laid: Array[Dictionary] = [{"normal": Vector3.LEFT, "face": 7.48, "from": -3.0, "to": 3.0}]
	check(PropWallArt.art_over_art(laid, Vector3.LEFT, {"centre": 0.0, "width": 2.0, "face": 7.48})
		and not PropWallArt.art_over_art(laid, Vector3.LEFT, {"centre": 5.0, "width": 2.0, "face": 7.48})
		and not PropWallArt.art_over_art(laid, Vector3.RIGHT, {"centre": 0.0, "width": 2.0, "face": 7.48}), "Art over art on one wall is left out")
	var spec: Dictionary = PropNames.kinds()["mural"]
	var looks: Dictionary = spec["appearances"]
	for look: String in looks:
		var entry: Dictionary = looks[look]
		for model: Variant in entry.get("any", [entry["piece"]]):
			check(NatureKit.has(str(model)) and NatureMeshes.mesh(str(model)) != null, "Mural look %s's %s is a piece with a mesh" % [look, model])
	for piece: Variant in spec["pieces"][0].get("any", []):
		check(NatureMeshes.mesh(str(piece)) != null, "The kind's own %s is a mesh" % piece)
	var facets: Dictionary = spec["facets"]
	check(PropLooks.faceted(facets, looks, "k", "The walls are covered with cracked murals of dwarves at their forges.", "", "") == "dwarven",
		"Murals of dwarves are dwarven")
	check(PropLooks.faceted(facets, looks, "k", "Crude scrawlings of orcs and a red eye mar the walls.", "dwarven", "") == "orcish",
		"Orc scrawls in a dwarven hall are orcish")
	check(PropLooks.faceted(facets, looks, "k", "The walls were carved with scenes, now defaced and hacked.", "dwarven", "") == "dwarven_defaced",
		"Defaced carving in a dwarven place is the defaced relief")
	check(PropLooks.faceted(facets, looks, "k", "Carvings cover the walls.", "silvan", "") == "elven_wood", "A silvan place's carving is the wood's")
	check(PropLooks.faceted(facets, looks, "mume:598433", "On the walls are frescoes.", "elven", "") == "osse_temple", "Osse's Temple by hand")
	check(PropLooks.faceted(facets, looks, "k", "Pictures hang on the walls.", "mannish", "", "Bree") == "bree", "A Bree room's art is Bree's own set")
	check(PropLooks.faceted(facets, looks, "k", "Pictures hang on the walls.", "mannish", "") == "mannish", "Elsewhere a mannish room's art is the Men's")
	check_one_picture()
	var ceilings: Dictionary = (RoomCeiling.MURALS.data as Dictionary)["ceilings"]
	for key: String in ceilings:
		check(ResourceLoader.exists(str(ceilings[key]["picture"])), "Ceiling picture of %s is there" % key)

	var map_path: String = MapSource.require()
	if map_path.is_empty():
		end_test(1 if failed else 0)
		return
	var opened: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not opened.error.is_empty():
		end_test(1)
		return
	var catalogue: MapCatalogue = opened.catalogue
	var overlay: MapOverlay = opened.overlay
	var by_look: Dictionary = {}
	var keys: Dictionary = {}
	for id: String in catalogue.rooms:
		var key: String = OverlayKeys.stable_key(catalogue, id)
		keys[key] = id
		var named: bool = false
		var said: String = ""
		var items: Array[Dictionary] = overlay.room_items(catalogue, id, false)
		for item: Dictionary in items:
			if PropNames.kind_of(str(item["prop"])) == "mural":
				named = true
				said = PropNames.appearance_of(str(item["prop"]))
		var hand: Dictionary = PropWallArt.mural_item(key, items)
		if not hand.is_empty():
			named = true
			said = PropNames.appearance_of(str(hand["prop"]))
		if not named:
			continue
		var patch: Dictionary = overlay.resolve(catalogue, id)
		var materials: Variant = patch.get("materials")
		var culture: String = PlacePeople.kit_culture(catalogue, id)
		var state: String = str((materials as Dictionary).get("state", "")) if materials is Dictionary else ""
		var text: String = catalogue.field(id, "description", "") + " " + catalogue.field(id, "contents", "")
		var look: String = said if not said.is_empty() else PropLooks.faceted(facets, looks, key, text, culture, state, catalogue.field(id, "area", ""))
		if look.is_empty():
			look = "(the kind's own: Men)"
		if not by_look.has(look):
			by_look[look] = []
		(by_look[look] as Array).append(id)
	var total: int = 0
	for look: String in by_look:
		total += (by_look[look] as Array).size()
	print("murals: %d rooms; by look: %s" % [total, ", ".join(by_look.keys().map(func(l: String) -> String: return "%s %d" % [l, (by_look[l] as Array).size()]))])
	check(total > 0, "Rooms draw a mural (%d)" % total)
	for key: String in facets["rooms"]:
		if not keys.has(key):
			skip("the map has no room %s" % key)
			continue
		var look: String = str(facets["rooms"][key])
		check(by_look.has(look) and keys[key] in by_look[look], "%s (%s) draws its hand look %s" % [keys[key], name_of(catalogue, keys[key]), look])
	var drawn: Dictionary = {}
	for look: String in by_look:
		for id: String in by_look[look]:
			drawn[id] = look
	for key: String in SECOND_SEARCH:
		if not keys.has(key):
			skip("the map has no room %s" % key)
			continue
		var id: String = keys[key]
		if not drawn.has(id):
			skip("%s (%s) draws no mural in the props layer" % [id, name_of(catalogue, id)])
			continue
		check(str(drawn.get(id, "")) == SECOND_SEARCH[key], "%s (%s) should draw %s; draws %s" % [id, name_of(catalogue, id),
			SECOND_SEARCH[key], drawn.get(id, "no mural")])
	for key: String in ceilings:
		check(keys.has(key), "The painted ceiling's room %s is on the map" % key)
		if keys.has(key):
			laid_once(catalogue, overlay, keys[key], not bool((ceilings[key] as Dictionary).get("repeat", false)))
	for key: String in BUILT:
		if not keys.has(key):
			skip("the map has no room %s" % key)
			continue
		var id: String = keys[key]
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		RoomMaterials.dress(view, catalogue, overlay)
		RoomSides.raise_walls(view, catalogue, overlay, null)
		MapProps.build(view, catalogue, overlay)
		var faults: PackedStringArray = CheckPlaces.report(view, PropWallArt.wall_art(key))
		var panel: Node = null
		var props: Node = view.get_node_or_null("Props")
		if props != null:
			for child: Node in props.get_children():
				if str(child.get_meta("kind", "")) == PropWallArt.MURAL:
					panel = child
		if BUILT[key] == "wall":
			check(panel != null and not panel.find_children("*", "MeshInstance3D", true, false).filter(
				func(node: Node) -> bool: return bool(node.get_meta("fresco", false))).is_empty(),
				"%s (%s) hangs a fresco on a wall" % [id, name_of(catalogue, id)])
		else:
			check(panel == null and RoomCeiling.ceiling_art(view, catalogue, {}) != null,
				"%s (%s) has its art on the ceiling, none on a wall" % [id, name_of(catalogue, id)])
		check(Array(faults).filter(func(fault: String) -> bool: return fault != "detail").is_empty(),
			"%s (%s) has its wall art in place: %s" % [id, name_of(catalogue, id), ", ".join(faults)])
		view.free()
	check_readings(catalogue, overlay, keys)
	var list_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--list="):
			list_path = argument.trim_prefix("--list=")
	if not list_path.is_empty():
		var file := FileAccess.open(list_path, FileAccess.WRITE)
		for look: String in by_look:
			var rows: Array = []
			for id: String in by_look[look]:
				rows.append("%s %s (%s)" % [id, name_of(catalogue, id), catalogue.field(id, "area", "")])
			file.store_line("%s\t%s" % [look, " | ".join(rows)])
		file.close()
	end_test(1 if failed else 0)

func check_one_picture() -> void:
	var texture := ImageTexture.create_from_image(Image.create(300, 100, false, Image.FORMAT_RGB8))
	for place: Array in [[10.0, 1.0, 6.0, 2.0], [2.0, 1.0, 2.0, 2.0 / 3.0], [10.0, 2.0, 3.0, 2.0]]:
		var holder := Node3D.new()
		var panel := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(4.5, 1.5)
		quad.material = StandardMaterial3D.new()
		(quad.material as StandardMaterial3D).albedo_texture = texture
		panel.mesh = quad
		holder.add_child(panel)
		var at: Dictionary = {"centre": 0.0, "width": place[0], "foot": 0.5, "top": 2.5, "face": 0.0, "band": false, "drawn": place[1]}
		var fitted: Dictionary = PropWallArt.lay_art(holder, at)
		var laid := panel.mesh as QuadMesh
		var material := laid.material as StandardMaterial3D
		check(material.uv1_scale == Vector3.ONE and material.uv1_offset == Vector3.ZERO and not material.texture_repeat,
			"Wall art is one picture, never repeated or cropped (uv %s, repeat %s)" % [material.uv1_scale, material.texture_repeat])
		check(is_equal_approx(laid.size.x, place[2]) and is_equal_approx(laid.size.y, place[3]) and is_equal_approx(laid.size.x * place[1] / laid.size.y, 3.0),
			"Wall art keeps its picture's shape, as large as its place takes: %s in %s wide, %s drawn" % [laid.size, place[0], place[1]])
		check(is_equal_approx(float(fitted["width"]), laid.size.x) and float(fitted["foot"]) >= 0.5 and float(fitted["top"]) <= 2.5,
			"The place wall art takes is the picture's own: %s" % fitted)
		holder.free()

func laid_once(catalogue: MapCatalogue, overlay: MapOverlay, id: String, once: bool) -> void:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	var ceiling: MeshInstance3D = RoomCeiling.build(view, catalogue, overlay)
	view.add_child(ceiling)
	var art := ceiling.get_active_material(0) as ShaderMaterial if ceiling.mesh != null else null
	check(art != null and bool(art.get_shader_parameter("once")) == once,
		"%s (%s): a scene or dome is laid once over the room's ceiling, a pattern one picture a cell (once %s)" % [id, name_of(catalogue, id), once])
	if once and ceiling.mesh != null:
		var box: AABB = ceiling.mesh.get_aabb()
		var middle: Vector3 = box.get_center()
		check(absf(middle.x) < 0.5 and absf(middle.z) < 0.5,
			"%s (%s): the picture laid once is centred on the room's ceiling (its mesh's middle %s in the room's own frame)" % [id, name_of(catalogue, id), middle])
	view.free()

func name_of(catalogue: MapCatalogue, id: String) -> String:
	return str((catalogue.rooms[id] as Dictionary).get("name", ""))

func check_readings(catalogue: MapCatalogue, overlay: MapOverlay, keys: Dictionary) -> void:
	var walls: Dictionary = (RoomCeiling.MURALS.data as Dictionary).get("walls", {})
	check(not walls.is_empty(), "The rooms' words are read for their wall art (%d)" % walls.size())
	for key: String in walls:
		for piece: Variant in (walls[key] as Dictionary).get("pieces", []):
			var picture: String = str((piece as Dictionary).get("picture", ""))
			check(picture.is_empty() or NatureKit.has("mural_" + picture) or NatureKit.has(picture),
				"%s's picture %s is in the library" % [key, picture])
	if not keys.has("mume:13057693"):
		skip("the map has no room 13353")
		return
	var id: String = keys["mume:13057693"]
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	RoomMaterials.dress(view, catalogue, overlay)
	RoomSides.raise_walls(view, catalogue, overlay, null)
	MapProps.build(view, catalogue, overlay)
	var sides: Dictionary = {}
	var bench: String = ""
	for child: Node in view.get_node("Props").get_children():
		var holder := child as Node3D
		var side: int = 0
		for index: int in range(4):
			if holder.position.dot(view.normals[index]) > holder.position.dot(view.normals[side]):
				side = index
		if str(holder.get_meta("kind", "")) == "bench":
			bench = MapPresentation.SIDES[side]
		if str(holder.get_meta("kind", "")) != PropWallArt.MURAL:
			continue
		var box: AABB = MapProps.extent_of(holder)
		sides[MapPresentation.SIDES[side]] = Vector2(box.size.x, box.end.y)
	for side: String in ["north", "south"]:
		var size: Vector2 = sides.get(side, Vector2.ZERO)
		var top: float = 0.0
		for stretch: Dictionary in PropWallArt.wall_stretches(view, MapPresentation.SIDES.find(side)):
			top = maxf(top, float(stretch["top"]))
		check(size.x > 0.0 and top > 0.0 and size.y <= top + 0.05, "13353's mural hangs on its %s wall under its top (%.1f m wide, %.1f m up of %.1f)" % [side, size.x, size.y, top])
	check(sides.size() == 2, "13353 draws murals on the north and south walls only: %s" % [sides.keys()])
	check(bench == "east", "13353's bench stands against the eastern wall (%s)" % bench)
	view.free()
