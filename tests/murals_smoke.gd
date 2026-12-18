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
	check_choose_art()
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
	for key: String in walls:
		if not keys.has(key):
			continue
		var id: String = keys[key]
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		RoomMaterials.dress(view, catalogue, overlay)
		RoomSides.raise_walls(view, catalogue, overlay, null)
		MapProps.build(view, catalogue, overlay)
		counts["rooms"] += 1
		var faults: PackedStringArray = CheckPlaces.report(view, PropWallArt.wall_art(key))
		check(Array(faults).filter(func(fault: String) -> bool: return fault.begins_with("window")).is_empty(),
			"%s (%s) hangs no wall art over a way, a door or a window: %s" % [id, name_of(catalogue, id), ", ".join(faults)])
		var laid: Array[Dictionary] = []
		var props: Node = view.get_node_or_null("Props")
		for child: Node in ([] if props == null else props.get_children()):
			if str(child.get_meta("kind", "")) != PropWallArt.MURAL:
				continue
			laid.append({"picture": str(child.get_meta("picture", "")), "plan": plan_of(child as Node3D)})
			for panel: Node in child.find_children("*", "MeshInstance3D", true, false):
				if bool(panel.get_meta("fresco", false)):
					counts["pictures"] += 1
					var quad := (panel as MeshInstance3D).mesh as QuadMesh
					var basis: Basis = (panel as MeshInstance3D).global_basis
					var texture: Texture2D = (quad.material as StandardMaterial3D).albedo_texture
					picture_kept(id, catalogue, Vector2((basis.x * quad.size.x).length(), (basis.y * quad.size.y).length()), texture, least)
			for decal: Node in child.find_children("ArtOnRock", "Decal", true, false):
				counts["rock"] += 1
				var on_rock := decal as Decal
				var frame: Basis = on_rock.global_basis
				picture_kept(id, catalogue, Vector2((frame.x * on_rock.size.x).length(), (frame.z * on_rock.size.z).length()), on_rock.texture_albedo, least)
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
	var numbers: Dictionary = (PropWallArt.LAYOUT.data as Dictionary)["numbers"]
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
		sides[MapPresentation.SIDES[side]] = Vector3(maxf(box.size.x, box.size.z), box.position.y, box.end.y)
	for side: String in ["north", "south"]:
		var size: Vector3 = sides.get(side, Vector3.ZERO)
		var top: float = 0.0
		for stretch: Dictionary in PropWallArt.wall_stretches(view, MapPresentation.SIDES.find(side)):
			top = maxf(top, float(stretch["top"]))
		var foot: float = top * float(numbers["foot_share"])
		var head: float = top * float(numbers["centre_head_share"])
		check(top > 0.0 and absf(size.y - foot) < 0.05 and absf(size.z - head) < 0.05 and size.x >= head - foot - 0.05,
			"13353's mural covers its %s wall's whole band, floor to ceiling, as large as its picture takes (%.1f m wide, %.1f to %.1f m up, band %.1f to %.1f of %.1f)" \
			% [side, size.x, size.y, size.z, foot, head, top])
	check(sides.size() == 2, "13353 draws murals on the north and south walls only: %s" % [sides.keys()])
	check(bench == "east", "13353's bench stands against the eastern wall (%s)" % bench)
	var spec: Dictionary = PropNames.kinds()[PropWallArt.MURAL]
	var look: Dictionary = spec["appearances"].get(PropLooks.facet_appearance(spec, view, catalogue, overlay, "mume:13057693"), {})
	var fallback: Array[Dictionary] = PropWallArt.art_choices(spec, {}, view, catalogue, overlay, "mume:13057693")
	var drawn: Array = fallback.map(func(choice: Dictionary) -> String: return str(choice["piece"]))
	check(not fallback.is_empty() and drawn.all(func(piece: String) -> bool: return piece in look.get("any", [look.get("piece", "")]) and drawn.count(piece) == 1),
		"Wall art the words name no picture for draws from the room's look's set, each once: %s" % [drawn])
	view.free()
