# tier: map
# world: readonly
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
	var spec: Dictionary = PropNames.kind_row("mural")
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
	check_waiting_picture()
	check_free_runs()
	check_house_wall()
	check_bays()
	check_choose_art()
	check_hand_art()
	check_rough_shell()
	check_faded_and_few()
	check_reread_amount()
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
	for id: String in catalogue.room_table.ids():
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
		MapProps.build(view, catalogue, overlay)
		var faults: PackedStringArray = CheckPlaces.report(view, PropWallArt.wall_art(key), overlay.room_items(catalogue, id, false))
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
	check_every_room(catalogue, overlay, keys)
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
		check(PropWallArt.lay_art(holder, at), "A picture panel is laid")
		var fitted: Dictionary = PropWallArt.framed(at, 3.0)
		var laid := panel.mesh as QuadMesh
		var material := laid.material as StandardMaterial3D
		check(material.uv1_scale == Vector3.ONE and material.uv1_offset == Vector3.ZERO and not material.texture_repeat,
			"Wall art is one picture, never repeated or cropped (uv %s, repeat %s)" % [material.uv1_scale, material.texture_repeat])
		check(is_equal_approx(laid.size.x, place[2]) and is_equal_approx(laid.size.y, place[3]) and is_equal_approx(laid.size.x * place[1] / laid.size.y, 3.0),
			"Wall art keeps its picture's shape, as large as its place takes: %s in %s wide, %s drawn" % [laid.size, place[0], place[1]])
		check(is_equal_approx(float(fitted["width"]), laid.size.x) and is_equal_approx(laid.center_offset.y, (float(fitted["foot"]) + float(fitted["top"])) / 2.0) and float(fitted["foot"]) >= 0.5 and float(fitted["top"]) <= 2.5,
			"The place wall art takes is the picture's own: %s" % fitted)
		holder.free()

func check_hand_art() -> void:
	var view := synthetic_walled_room()
	var group := Node3D.new()
	group.name = "Props"
	view.add_child(group)
	var mural := {"prop": "mural", "pieces": ["mural_dunland-cave-painting"], "anchor": "wall", "side": "north",
		"along": 0.5, "off": 0.6, "up": 1.0, "facing": 0.0, "height": 2.0, "tint": "none", "evidence": "test", "id": "hand:mural#0", "origin": "hand", "authored": true}
	var hand := MapProps.lay_exact(group, view, null, null, mural)
	var murals: Array[Dictionary] = []
	if hand != null:
		PropWallArt.record_hand_mural(murals, view, hand, mural)
	var reading := {"pieces": [{"medium": "fresco", "cover": "panel", "picture": "dunland-cave-painting", "sides": ["north", "south"]}]}
	var sides: Array[Dictionary] = []
	for _index: int in range(4):
		sides.append({"kind": "wall", "opening": false})
	var records: Array[Dictionary] = []
	PropWallArt.place_wall_art(group, view, sides, PropWallArt.read_wall_art(reading, []), [], records, murals)
	var placed: Vector3 = records[0]["position"] if records.size() == 1 else Vector3.ZERO
	check(hand != null and group.get_child_count() == 2 and placed.z > 0.0,
		"The north wall keeps its hand mural once and the distant south wall still gets its own copy")
	var frame := mural.merged({"prop": "wall_painting", "side": "east", "id": "hand:wall_painting#0"}, true)
	check(CheckPlaces.report(view, reading, [frame]).has("missing hand painting " + str(frame["id"])), "A missing hand panel is reported alongside a mural")
	MapProps.lay_exact(group, view, null, null, frame)
	check(CheckPlaces.report(view, reading, [frame]).is_empty(), "A hand panel matches its model and wall alongside the mural")
	check(CheckPlaces.report(view, reading, []).has("painting"), "An unrequested panel is still a fault")
	check(CheckPlaces.report(view, reading, [frame.merged({"side": "west"}, true)]).has("painting"), "A hand panel on the wrong wall is a fault")
	check(CheckPlaces.report(view, reading, [frame.merged({"pieces": ["other"]}, true)]).has("painting"), "A substituted hand panel is a fault")
	for key: String in ["pieces", "side"]:
		var partial := frame.duplicate()
		partial.erase(key)
		check(CheckPlaces.report(view, reading, [partial]).has("painting"), "An incomplete hand line without %s cannot justify a panel" % key)
	view.free()

func check_rough_shell() -> void:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return
	var room := Node3D.new()
	var holder := Node3D.new()
	room.add_child(holder)
	var field := CaveRoomField.new()
	field.columns = 2
	field.rows = 2
	field.depths = PackedByteArray([0, 0, 0, 0])
	CaveRoomField.attach(room, field)
	var texture := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGB8))
	check(not CaveWallArt.project(holder, Vector3.ZERO, Vector2.ONE, texture), "No projection without a seat or a rough surface")
	check(CaveWallArt.project(holder, Vector3.UP, Vector2.ONE, texture, true), "A rough wall keeps its picture when the cave field cannot seat it")
	var decal := holder.get_node_or_null("ArtOnRock") as Decal
	check(decal != null and decal.position == Vector3.UP and decal.cull_mask == RenderLayers.PAINTED_ROCK_LAYER, "A fallback projection still colours only the cave shell")
	room.free()

func check_faded_and_few() -> void:
	var numbers: Dictionary = (PropWallArt.LAYOUT.data as Dictionary)["numbers"]
	var faded_strength: float = float(numbers["faded_strength"])
	var few_limit: int = int(numbers["few_pictures"])
	var reading: Dictionary = {"pieces": [{"medium": "fresco", "cover": "panel", "height": "eye_level", "culture": "other",
		"picture": "dunland-cave-painting", "sides": ["all"], "quote": "paintings on them"}]}
	var faded_items: Array[Dictionary] = PropWallArt.read_wall_art(reading, [
		{"prop": "wall_painting", "id": "baked:wall_painting#0", "origin": "reading", "authored": false, "faded": true, "few": true}])
	check(faded_items.size() == 1 and bool((faded_items[0]["art"] as Dictionary).get("faded", false))
		and bool((faded_items[0]["art"] as Dictionary).get("few", false)),
		"read_wall_art carries baked faded and few onto mural art: %s" % [faded_items])
	var full_items: Array[Dictionary] = PropWallArt.read_wall_art(reading, [
		{"prop": "wall_painting", "id": "baked:wall_painting#0", "origin": "reading", "authored": false, "amount": "many"}])
	check(full_items.size() == 1 and not bool((full_items[0]["art"] as Dictionary).get("faded", false))
		and not bool((full_items[0]["art"] as Dictionary).get("few", false)),
		"read_wall_art leaves non-faded many art unflagged: %s" % [full_items])
	var authored_reading: Dictionary = {"pieces": [{"medium": "fresco", "cover": "panel", "height": "eye_level", "culture": "other",
		"picture": "dunland-cave-painting", "sides": ["all"], "faded": true, "few": true, "quote": "paintings on them"}]}
	var kept_reading: Array[Dictionary] = PropWallArt.read_wall_art(authored_reading, [])
	check(kept_reading.size() == 1 and bool((kept_reading[0]["art"] as Dictionary).get("faded", false))
		and bool((kept_reading[0]["art"] as Dictionary).get("few", false)),
		"read_wall_art preserves reading faded/few when no baked item exists: %s" % [kept_reading])
	var sides: Array[Dictionary] = []
	for _index: int in range(4):
		sides.append({"kind": "wall", "opening": false})
	var faded_room: MapRoomView = synthetic_walled_room()
	var faded_group := Node3D.new()
	faded_group.name = "Props"
	faded_room.add_child(faded_group)
	var faded_records: Array[Dictionary] = []
	PropWallArt.place_wall_art(faded_group, faded_room, sides, faded_items, [], faded_records)
	check(faded_records.size() == few_limit,
		"place_wall_art caps few art across 4 walls at %d: %d" % [few_limit, faded_records.size()])
	for panel: Node in faded_group.find_children("*", "MeshInstance3D", true, false):
		if bool(panel.get_meta("fresco", false)):
			var mat := ((panel as MeshInstance3D).mesh as QuadMesh).material as StandardMaterial3D
			check(mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and is_equal_approx(mat.albedo_color.a, faded_strength),
				"place_wall_art draws faded art at %.2f alpha: %s" % [faded_strength, mat.albedo_color])
	faded_room.free()
	var full_room: MapRoomView = synthetic_walled_room()
	var full_group := Node3D.new()
	full_group.name = "Props"
	full_room.add_child(full_group)
	var full_records: Array[Dictionary] = []
	PropWallArt.place_wall_art(full_group, full_room, sides, full_items, [], full_records)
	check(full_records.size() == 4, "place_wall_art lays non-few art across all 4 walls: %d" % full_records.size())
	for panel: Node in full_group.find_children("*", "MeshInstance3D", true, false):
		if bool(panel.get_meta("fresco", false)):
			var mat := ((panel as MeshInstance3D).mesh as QuadMesh).material as StandardMaterial3D
			check(mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and is_equal_approx(mat.albedo_color.a, 1.0),
				"place_wall_art draws non-faded art opaque: %s" % mat.albedo_color)
	full_room.free()
	var texture := ImageTexture.create_from_image(Image.create(300, 100, false, Image.FORMAT_RGB8))
	for strength: float in [faded_strength, 1.0]:
		var holder := Node3D.new()
		var panel := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.material = StandardMaterial3D.new()
		(quad.material as StandardMaterial3D).albedo_texture = texture
		panel.mesh = quad
		holder.add_child(panel)
		PropWallArt.lay_art(holder, {"centre": 0.0, "width": 6.0, "foot": 0.5, "top": 2.5, "face": 0.0, "band": false, "drawn": 1.0, "strength": strength})
		var material := (panel.mesh as QuadMesh).material as StandardMaterial3D
		var want_mode: int = BaseMaterial3D.TRANSPARENCY_ALPHA if strength < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
		check(material.transparency == want_mode and is_equal_approx(material.albedo_color.a, strength),
			"Wall art strength %.2f sets alpha material: %s" % [strength, material.albedo_color])
		if RenderingServer.get_current_rendering_method() == "gl_compatibility":
			skip("no rock decal under gl_compatibility")
		else:
			CaveWallArt.onto_rock(holder, true)
			var decal := holder.get_node_or_null("ArtOnRock") as Decal
			check(decal != null and not panel.visible and is_equal_approx(decal.albedo_mix, CaveWallArt.MIX * strength),
				"Rock decal at strength %.2f uses %.3f mix: %s" % [strength, CaveWallArt.MIX * strength, decal.albedo_mix if decal != null else -1.0])
		holder.free()
	var kept: Dictionary = PropWallArt.first_places({3: 0, 0: 1, 1: 0}, 2)
	check(kept == {0: 1, 1: 0}, "Few pictures keep the first places in the layout's order: %s" % kept)

func check_reread_amount() -> void:
	var entry: Dictionary = PropWallArt.wall_art("mume:13057693")
	var several: Array[Dictionary] = PropWallArt.read_wall_art(entry, [{"prop": "wall_painting", "id": "baked:wall_painting#0",
		"origin": "reading", "authored": false, "amount": "few", "n": 2, "where": "north and south walls"}])
	check(several.size() == 1 and not (several[0]["art"] as Dictionary).has("few"),
		"13353 \"Large murals cover the north and south walls\" is not capped by the reread's amount of several: %s" % [several])

func synthetic_walled_room() -> MapRoomView:
	var view := MapRoomView.new()
	view.id = "synthetic_mural"
	view.sky = BakedRooms.UNDERGROUND
	view.set_meta(PropFates.META, {})
	root.add_child(view)
	view.wall_groups.clear()
	var face: float = Grid.SIZE / 2.0 - 0.5
	for side: int in range(4):
		var group := Node3D.new()
		var piece := MeshInstance3D.new()
		var box := BoxMesh.new()
		var normal: Vector3 = view.normals[side]
		box.size = Vector3(0.2, 4.0, Grid.SIZE) if absf(normal.x) > 0.5 else Vector3(Grid.SIZE, 4.0, 0.2)
		piece.mesh = box
		piece.position = normal * face + Vector3(0.0, 2.0, 0.0)
		WallPieceFacts.set_kind(piece, "wall")
		group.add_child(piece)
		view.add_child(group)
		view.wall_groups.append(group)
	return view

func check_waiting_picture() -> void:
	var piece: String = "mural_noldor-frieze"
	var path: String = str(NatureKit.entry_of(piece)["path"])
	var texture := load(path.trim_suffix(".tscn") + ".jpg") as Texture2D
	check(absf(PropWallArt.picture_aspect(piece) - texture.get_width() / float(texture.get_height())) < 0.02, "A picture's shape is known before it is read")
	var holder := Node3D.new()
	var panel := MeshInstance3D.new()
	panel.mesh = KitLoad.stand_in_mesh(path)
	holder.add_child(panel)
	var at: Dictionary = {"centre": 0.0, "width": 6.0, "foot": 0.5, "top": 2.5, "face": 0.0, "band": false, "drawn": 1.0}
	PropWallArt.hang(holder, {"at": at, "rock": false})
	check(not panel.visible, "The wall stays plain until the picture is read")
	holder.free()

func wall(from: float, to: float, kind: String = "wall", face: float = 7.5) -> Dictionary:
	return {"from": from, "to": to, "kind": kind, "face": face, "top": 4.0}

func spans_of(runs: Array[Dictionary]) -> Array:
	return runs.map(func(run: Dictionary) -> Vector2: return Vector2(snappedf(float(run["from"]), 0.01), snappedf(float(run["to"]), 0.01)))

func check_free_runs() -> void:
	var ends := Vector2(-7.5, 7.5)
	check(spans_of(PropWallArt.free_runs([wall(-8.0, 8.0)], ends)) == [Vector2(-7.5, 7.5)], "A wall's art ends where the walls beside it begin")
	var windowed: Array[Dictionary] = PropWallArt.overlaid([wall(-8.0, -2.0), wall(-2.0, 2.0, "gate"), wall(2.0, 8.0)],
		[wall(-8.0, -2.0, "wall", 7.85), wall(4.0, 8.0, "window", 7.85), wall(2.0, 4.0, "wall", 7.85)])
	var runs: Array[Dictionary] = PropWallArt.free_runs(windowed, ends)
	check(spans_of(runs) == [Vector2(-7.5, -2.0), Vector2(2.0, 4.0)], "Art keeps off a way and a window: %s" % [spans_of(runs)])
	check(spans_of(PropWallArt.free_runs([wall(-8.0, 8.0)], ends, [Vector2(-2.0, 2.0)])) == [Vector2(-7.5, -2.0), Vector2(2.0, 7.5)],
		"Art laid already leaves the rest of its wall free")
	var linings: Array[Dictionary] = PropWallArt.overlaid([wall(-8.0, 8.0)], [wall(-8.0, 0.0, "wall", 7.85), wall(0.0, 8.0, "wall", 7.0)])
	runs = PropWallArt.free_runs(linings, ends)
	check(runs.size() == 2 and is_equal_approx(float(runs[0]["face"]), 7.85) and is_equal_approx(float(runs[1]["face"]), 7.0),
		"Art hangs on each wall's own inner face, none across a step: %s" % [runs])
	var pier: Array[Dictionary] = PropWallArt.overlaid([wall(-8.0, 8.0)], [wall(-8.0, -2.0), wall(-2.0, 2.0, "pier", 7.2), wall(2.0, 8.0)])
	check(spans_of(PropWallArt.free_runs(pier, ends)) == [Vector2(-7.5, -2.0), Vector2(2.0, 7.5)], "Art keeps off a pier where the wall beside it is plain")

func check_house_wall() -> void:
	var finish: Dictionary = {"framing": [], "windows": {1: [Rect2(1.0, 1.0, 1.2, 1.4)]}}
	var spans: Array[Dictionary] = [wall(-8.0, 8.0)]
	var runs: Array[Dictionary] = PropWallArt.free_runs(PropWallArt.overlaid(spans, PropWallArt.house_parts(finish, 1, true, Vector2.ONE)), Vector2(-7.5, 7.5))
	var hole := Vector2(-2.2 - PropWallArt.WINDOW_TRIM, -1.0 + PropWallArt.WINDOW_TRIM)
	check(spans_of(runs) == [Vector2(-7.5, snappedf(hole.x, 0.01)), Vector2(snappedf(hole.y, 0.01), 7.5)], "Art keeps off a house's own window and its trim: %s" % [spans_of(runs)])
	check(runs.all(func(run: Dictionary) -> bool: return is_equal_approx(float(run["face"]), 8.0 - HouseKitCrown.PROUD)), "Art in a house hangs on the lining")
	var small := finish.merged({"plan": {"whole": true, "small": true, "inside": [3.0, 4.0, 4.5, 5.0]}})
	for side: int in range(4):
		var face := BuildingIndex.reach_of([3.0, 4.0, 4.5, 5.0], RectIndex.side_normal(side))
		var parts := PropWallArt.house_parts(small, side, true, Vector2(1.0, 1.5))
		check(parts.all(func(part: Dictionary) -> bool: return is_equal_approx(float(part["face"]) * 1.5, face)), "Art uses the small house lining on each side")
	finish["framing"] = ["brace", "mid_rail", "stud"]
	check(PropWallArt.free_runs(PropWallArt.overlaid(spans, PropWallArt.house_parts(finish, 1, true, Vector2.ONE)), Vector2(-7.5, 7.5)).is_empty(),
		"No art hangs across the beams of a framed outer wall")
	check(PropWallArt.free_runs(PropWallArt.overlaid(spans, PropWallArt.house_parts(finish, 1, false, Vector2.ONE)), Vector2(-7.5, 7.5)).size() == 1,
		"The wall between two rooms of a house has no beams and takes art")

func check_bays() -> void:
	var numbers: Dictionary = (PropWallArt.LAYOUT.data as Dictionary)["numbers"]
	var least: float = float(numbers["least_picture"])
	var long: float = float(numbers["most_bay"]) * 2.0 - 1.0
	var runs: Array[Dictionary] = [{"from": -long / 2.0, "to": long / 2.0, "face": 7.5, "top": 4.0}]
	check(PropWallArt.art_bays(runs, "whole_wall", 9, Vector2.ONE, 1.0, numbers).size() == 2, "A long wall is split into bays")
	var one: Array[Dictionary] = PropWallArt.art_bays(runs, "whole_wall", 1, Vector2.ONE, 1.0, numbers)
	check(one.size() == 1 and is_zero_approx(float(one[0]["from"]) + float(one[0]["to"])), "One picture for a long wall hangs in its middle: %s" % [one])
	check(PropWallArt.art_bays([{"from": 0.0, "to": least, "face": 7.5, "top": 4.0}], "band", 9, Vector2.ONE, 1.0, numbers).is_empty(), "A run too short for a picture and its margins has no bay")
	var widths: Array[float] = []
	for length: float in [16.0, 32.0]:
		var small: Array[Dictionary] = PropWallArt.art_bays([{"from": 0.0, "to": length, "face": 7.5, "top": 4.0}], "small", 9, Vector2.ONE, 1.0, numbers)
		widths.append(float(small[0]["to"]) - float(small[0]["from"]))
	check(widths[1] > widths[0], "Small art grows with its wall: %s" % [widths])
	for shape: float in [0.6667, 1.0, 3.0]:
		var shapes := Vector2(shape, shape)
		var small_bay: Dictionary = PropWallArt.art_bays(runs, "small", 1, shapes, 1.0, numbers)[0]
		for height: String in ["eye_level", "upper", "floor_to_ceiling"]:
			var band: Vector2 = PropWallArt.art_band(height, 4.15, shapes, numbers)
			var at: Dictionary = {"side": 0, "width": float(small_bay["to"]) - float(small_bay["from"]) - 2.0 * float(numbers["margin"]), "foot": band.x, "top": band.y,
				"drawn": 1.0, "ends": [Vector2.ZERO, Vector2.RIGHT]}
			var choice: Array[Dictionary] = [{"piece": "p", "picture": "p", "aspect": shape, "once": true}]
			check(PropWallArt.choose_art([at], choice, [], numbers).size() == 1, "A %.2f picture %s fits a storey's wall at a readable size" % [shape, height])
	check(PropWallArt.art_band("eye_level", 8.0, Vector2.ONE, numbers).y > PropWallArt.art_band("eye_level", 4.0, Vector2.ONE, numbers).y, "Art grows with the height of its wall")

func check_choose_art() -> void:
	var numbers: Dictionary = (PropWallArt.LAYOUT.data as Dictionary)["numbers"]
	var reach: float = float(numbers["neighbour_reach"])
	var row: Array[Dictionary] = []
	for from: float in [0.0, 5.0, 10.0]:
		row.append(bay(from, from + 4.0))
	var named: Array[Dictionary] = [{"piece": "p", "picture": "named", "aspect": 1.5, "once": true}]
	check(PropWallArt.choose_art(row, named, [], numbers).size() == 1, "A named picture hangs once on a wall, the other bays plain")
	var two: Array[Dictionary] = [{"piece": "a", "picture": "a", "aspect": 1.5, "once": false}, {"piece": "b", "picture": "b", "aspect": 1.5, "once": false}]
	var given: Dictionary = PropWallArt.choose_art(row, two, [], numbers)
	check(given.size() == 3 and given[0] != given[1] and given[1] != given[2],
		"Two fillers over three bays in a row alternate, never the same side by side: %s" % given)
	var close: Array[Dictionary] = [bay(0.0, 3.0), bay(3.5, 6.5), bay(7.0, 10.0)]
	given = PropWallArt.choose_art(close, two, [], numbers)
	check(given.size() == 2 and given.values()[0] != given.values()[1],
		"A bay whose every picture already hangs beside it stays plain: %s" % given)
	var hung: Array[Dictionary] = [{"ends": [Vector2(0.0, 2.0), Vector2(4.0, 2.0)], "side": 1, "picture": "a", "once": false}]
	given = PropWallArt.choose_art([bay(0.0, 4.0)], two, hung, numbers)
	check(given.size() == 1 and int(given[0]) == 1, "A picture hung within %.1f m on another item keeps its neighbour from it: %s" % [reach, given])
	var narrow: Array[Dictionary] = [bay(0.0, 1.2)]
	check(PropWallArt.choose_art(narrow, two, [], numbers).is_empty(), "A bay narrower than the least picture stays plain")
	var low: Dictionary = bay(0.0, 4.0)
	low["foot"] = 2.0
	check(PropWallArt.choose_art([low], two, [], numbers).is_empty(), "A band too low for the least picture stays plain")
	var wide: Array[Dictionary] = [{"piece": "w", "picture": "w", "aspect": 3.0, "once": false}, {"piece": "t", "picture": "t", "aspect": 0.7, "once": false}]
	given = PropWallArt.choose_art([bay(0.0, 6.0)], wide, [], numbers)
	check(given.size() == 1 and int(given[0]) == 0, "A bay takes the picture whose shape fits it best: %s" % given)

func bay(from: float, to: float) -> Dictionary:
	return {"side": 0, "centre": (from + to) / 2.0, "width": to - from, "foot": 0.5, "top": 2.5, "drawn": 1.0,
		"ends": [Vector2(from, 0.0), Vector2(to, 0.0)]}

func check_every_room(catalogue: MapCatalogue, overlay: MapOverlay, keys: Dictionary) -> void:
	var walls: Dictionary = (RoomCeiling.MURALS.data as Dictionary).get("walls", {})
	var numbers: Dictionary = (PropWallArt.LAYOUT.data as Dictionary)["numbers"]
	var reach: float = float(numbers["neighbour_reach"])
	var least: float = float(numbers["least_picture"])
	var counts: Dictionary = {"rooms": 0, "pictures": 0, "rock": 0, "plain": 0}
	var faded_strength: float = float(numbers["faded_strength"])
	var few_limit: int = int(numbers["few_pictures"])
	for key: String in walls:
		if not keys.has(key):
			continue
		var id: String = keys[key]
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		RoomMaterials.dress(view, catalogue, overlay)
		MapProps.build(view, catalogue, overlay)
		counts["rooms"] += 1
		var faults: PackedStringArray = CheckPlaces.report(view, PropWallArt.wall_art(key), overlay.room_items(catalogue, id, false))
		check(Array(faults).filter(func(fault: String) -> bool: return fault.begins_with("window") or fault.begins_with("off")).is_empty(),
			"%s (%s) hangs its wall art on its wall, never over a way, a door or a window: %s" % [id, name_of(catalogue, id), ", ".join(faults)])
		if WholeHouse.is_small(catalogue, id):
			check(not "missing" in faults and not "nowall" in faults, "%s has its art inside the small house" % id)
		var laid: Array[Dictionary] = []
		var few_counts: Dictionary = {}
		var props: Node = view.get_node_or_null("Props")
		for child: Node in ([] if props == null else props.get_children()):
			if str(child.get_meta("kind", "")) != PropWallArt.MURAL:
				continue
			var art_meta: Dictionary = child.get_meta("art", {}) as Dictionary
			var is_faded: bool = bool(art_meta.get("faded", false))
			var want_strength: float = faded_strength if is_faded else 1.0
			if bool(art_meta.get("few", false)):
				var item_id: String = str(child.get_meta("item", ""))
				few_counts[item_id] = int(few_counts.get(item_id, 0)) + 1
			laid.append({"picture": picture_of(child as Node3D), "plan": plan_of(child as Node3D)})
			for panel: Node in child.find_children("*", "MeshInstance3D", true, false):
				if bool(panel.get_meta("fresco", false)):
					counts["pictures"] += 1
					var quad := (panel as MeshInstance3D).mesh as QuadMesh
					var basis: Basis = (panel as MeshInstance3D).global_basis
					var material := quad.material as StandardMaterial3D
					var texture: Texture2D = material.albedo_texture
					picture_kept(id, catalogue, Vector2((basis.x * quad.size.x).length(), (basis.y * quad.size.y).length()), texture, least)
					var want_mode: int = BaseMaterial3D.TRANSPARENCY_ALPHA if is_faded else BaseMaterial3D.TRANSPARENCY_DISABLED
					check(material.transparency == want_mode and is_equal_approx(material.albedo_color.a, want_strength),
						"%s (%s) draws faded=%s art at %.2f alpha: %s" % [id, name_of(catalogue, id), is_faded, want_strength, material.albedo_color])
			for decal: Node in child.find_children("ArtOnRock", "Decal", true, false):
				counts["rock"] += 1
				var picture: String = picture_of(child as Node3D)
				check(not str(NatureKit.entry_of("mural_" + picture).get("on_rock", "")).is_empty(),
					"%s (%s): %s on rock has its prepared picture (tools/murals_on_rock.py %s)" % [id, name_of(catalogue, id), picture, picture])
				var on_rock := decal as Decal
				check(on_rock.cull_mask == RenderLayers.PAINTED_ROCK_LAYER or CaveRoomField.of(view) == null,
					"%s (%s): %s on rock colours the rock alone, not what stands before it" % [id, name_of(catalogue, id), picture])
				var frame: Basis = on_rock.global_basis
				picture_kept(id, catalogue, Vector2((frame.x * on_rock.size.x).length(), (frame.z * on_rock.size.z).length()), on_rock.texture_albedo, least)
				check(is_equal_approx(on_rock.albedo_mix, CaveWallArt.MIX * want_strength),
					"%s (%s) projects faded=%s rock decal at %.3f mix: %.3f" % [id, name_of(catalogue, id), is_faded, CaveWallArt.MIX * want_strength, on_rock.albedo_mix])
		for item_id: String in few_counts:
			check(int(few_counts[item_id]) <= few_limit,
				"%s (%s) caps %s at %d pictures: %d" % [id, name_of(catalogue, id), item_id, few_limit, int(few_counts[item_id])])
		for fate: Variant in (view.get_meta(PropFates.META, {}) as Dictionary).values():
			if str(fate).begins_with("wall art left plain"):
				counts["plain"] += 1
		for first: int in range(laid.size()):
			for second: int in range(first + 1, laid.size()):
				if laid[first]["picture"] != laid[second]["picture"]:
					continue
				var apart: float = plan_apart(laid[first]["plan"], laid[second]["plan"])
				check(apart > reach - 0.05, "%s (%s) never hangs %s twice within %.1f m (%.2f m apart)" % [id, name_of(catalogue, id),
					laid[first]["picture"], reach, apart])
		if key == "mume:11679076":
			check(laid.is_empty(), "%s (%s) keeps its pilasters, no picture" % [id, name_of(catalogue, id)])
		view.free()
	print("murals on the map: %d rooms read, %d pictures on walls, %d on rock, %d items left plain" % [counts["rooms"], counts["pictures"], counts["rock"], counts["plain"]])
	check(int(counts["rooms"]) > 0 and int(counts["pictures"]) > 0, "Rooms the words give wall art hang pictures (%s)" % counts)
	if int(counts["rock"]) == 0:
		skip("no art projected onto rock under this renderer")

func picture_kept(id: String, catalogue: MapCatalogue, size: Vector2, texture: Texture2D, least: float) -> void:
	var aspect: float = texture.get_width() / maxf(texture.get_height(), 1.0)
	check(absf(size.x / maxf(size.y, 0.001) - aspect) <= aspect * 0.02, "%s (%s) keeps its picture's shape: %s against %.2f" % [id, name_of(catalogue, id), size, aspect])
	check(minf(size.x, size.y) >= least - 0.01, "%s (%s) hangs no picture under %.1f m: %s" % [id, name_of(catalogue, id), least, size])

func plan_of(holder: Node3D) -> Rect2:
	var box := AABB()
	var first: bool = true
	for found: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		if piece.mesh == null:
			continue
		var own: AABB = piece.global_transform * piece.mesh.get_aabb()
		box = own if first else box.merge(own)
		first = false
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)

func picture_of(holder: Node3D) -> String:
	var picture: String = str(holder.get_meta("picture", ""))
	if not picture.is_empty():
		return picture
	var pieces: Array = holder.get_meta("pieces", [])
	return str(pieces[0]).trim_prefix("mural_") if pieces.size() == 1 else ""

func plan_apart(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(maxf(b.position.x - a.end.x, a.position.x - b.end.x), 0.0)
	var dz: float = maxf(maxf(b.position.y - a.end.y, a.position.y - b.end.y), 0.0)
	return Vector2(dx, dz).length()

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
	return catalogue.room_table.name_of(id)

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
	var numbers: Dictionary = (PropWallArt.LAYOUT.data as Dictionary)["numbers"]
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	RoomMaterials.dress(view, catalogue, overlay)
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
		sides[MapPresentation.SIDES[side]] = Vector3(maxf(box.size.x, box.size.z), box.position.y, box.end.y)
	for side: String in ["north", "south"]:
		var size: Vector3 = sides.get(side, Vector3.ZERO)
		var top: float = 0.0
		for stretch: Dictionary in PropWallArt.wall_stretches(view, MapPresentation.SIDES.find(side)):
			top = maxf(top, float(stretch["top"]))
		top = minf(top, PropWallArt.art_wall_height(view, catalogue, overlay, view.normals[MapPresentation.SIDES.find(side)]))
		var foot: float = top * float(numbers["foot_share"])
		var head: float = top * float(numbers["centre_head_share"])
		check(top > 0.0 and absf(size.y - foot) < 0.05 and absf(size.z - head) < 0.05 and size.x >= head - foot - 0.05,
			"13353's mural covers its %s wall's whole band, floor to ceiling, as large as its picture takes (%.1f m wide, %.1f to %.1f m up, band %.1f to %.1f of %.1f)" \
			% [side, size.x, size.y, size.z, foot, head, top])
	check(sides.size() == 2, "13353 draws murals on the north and south walls only: %s" % [sides.keys()])
	check(bench == "east", "13353's bench stands against the eastern wall (%s)" % bench)
	var spec: Dictionary = PropNames.kind_row(PropWallArt.MURAL)
	var look: Dictionary = spec["appearances"].get(PropLooks.facet_appearance(spec, view, catalogue, overlay, "mume:13057693"), {})
	var fallback: Array[Dictionary] = PropWallArt.art_choices(spec, {}, view, catalogue, overlay, "mume:13057693")
	var drawn: Array = fallback.map(func(choice: Dictionary) -> String: return str(choice["piece"]))
	check(not fallback.is_empty() and drawn.all(func(piece: String) -> bool: return piece in look.get("any", [look.get("piece", "")]) and drawn.count(piece) == 1),
		"Wall art the words name no picture for draws from the room's look's set, each once: %s" % [drawn])
	view.free()
