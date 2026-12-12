# tier: map
extends "res://tests/test_support.gd"

# Wall art the words name (TODO FEAT.17, 2026-10-17): the `mural` kind (data/props/rules.json, rule mural-desc), its
# panels and models (assets/murals, tools/murals/install.py) and the painted ceilings (data/props/murals.json).
#
#   ./run.sh --headless --script tests/murals_smoke.gd -- --map=/path/to/arda.xml [--list=FILE]
#
# Every look's pieces load as meshes; the facets read who made the art and its state from the words and the place;
# on a real map, the prominent rooms take their hand looks, enough rooms draw a mural, and every ceiling listed is a
# room of the map. --list writes the rooms by look (for the user's walk: where each picture can be seen).

const MapSource = preload("res://tests/map_source.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const CheckPlaces = preload("res://tools/murals/check_places.gd")

const SECOND_SEARCH: Dictionary[String, String] = {
	"mume:5819312": "men_battle", # 9634 A Chamber Hollowed out of the Earth: "a coarsely-depicted but vivid battle picture"
	"mume:1940443": "dwarven", # 795 A Small Chamber: "The northern wall pictures dwarves fighting dragons"
	"mume:11914490": "elven", # 1501 Cave in the Tower Hills: "covered with elven pictures"
	"mume:16513628": "dwarven", # 37516 The Tomb of Duraz II: "Paintings depicting scenes from his life" (by hand)
	"mume:10860421": "orcish", # 115911 Black Cavern: "pictographs depicting what appear to be scenes of war"
	"mume:9818829": "fornost_citadel", # 3974 Inside the Old House: "a splendid mosaic on the south wall"
	"mume:13687411": "men_battle", # 3864 The Soldiers Quarters: "a couple of paintings of famous battles" (by hand)
}

## Real rooms built as the game builds them (the user, 2026-10-17, of 1773: "covers the window"; of 13354: half behind a
## column, the words' mural on the ceiling): "wall" where a fresco must hang on plain wall, in front of nothing, with no
## framed painting beside it (tools/murals/check_places.gd); "ceiling" where the words put the art overhead.
const BUILT: Dictionary[String, String] = {
	"mume:598433": "wall", # 1773 Osse's Temple
	"mume:11696219": "wall", # 13355 Court of the Mirdain
	"mume:5819312": "wall", # 9634 A Chamber Hollowed out of the Earth
	"mume:9068073": "ceiling", # 13354 Inside a Circular Antechamber
}

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	# Two pieces of art never lie over each other on one wall (FIX.429: three pictures in one plane flickered).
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
		# A prominent room whose words gave none takes the hand's (PropWallArt.mural_item()).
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
		var look: String = said if not said.is_empty() else PropLooks.faceted(facets, looks, key, text, culture, state)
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
	# The second search (2026-10-17): the user's barrow 9634 and rooms the wider words or the hand name, by their look.
	var drawn: Dictionary = {}
	for look: String in by_look:
		for id: String in by_look[look]:
			drawn[id] = look
	for key: String in SECOND_SEARCH:
		if not keys.has(key):
			skip("the map has no room %s" % key)
			continue
		var id: String = keys[key]
		# Which rooms draw a mural is the props layer's (the readings'); where one does, it is in the look the room's culture says.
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

func laid_once(catalogue: MapCatalogue, overlay: MapOverlay, id: String, once: bool) -> void:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	var ceiling: MeshInstance3D = RoomCeiling.build(view, catalogue, overlay)
	var art: ShaderMaterial = RoomCeiling.ceiling_art(view, catalogue, {}) as ShaderMaterial
	check(art != null and bool(art.get_shader_parameter("once")) == once,
		"%s (%s): a scene or dome is laid once over the room's ceiling, a pattern one picture a cell (once %s)" % [id, name_of(catalogue, id), once])
	if once and ceiling.mesh != null:
		var box: AABB = ceiling.mesh.get_aabb()
		var middle: Vector3 = box.get_center()
		check(absf(middle.x) < 0.5 and absf(middle.z) < 0.5,
			"%s (%s): the picture laid once is centred on the room's ceiling (its mesh's middle %s in the room's own frame)" % [id, name_of(catalogue, id), middle])
	ceiling.free()
	view.free()

func name_of(catalogue: MapCatalogue, id: String) -> String:
	return str((catalogue.rooms[id] as Dictionary).get("name", ""))

## The readings of the rooms' words (data/props/murals.json `walls`, the review of 2026-10-17): every one a room of the
## map, every picture it names there, and 13353 An Ornate Archway as its words have it -- "Large murals cover the north
## and south walls" across both walls and up under the arches, its bench "pushed against the eastern wall".
func check_readings(catalogue: MapCatalogue, overlay: MapOverlay, keys: Dictionary) -> void:
	var walls: Dictionary = (RoomCeiling.MURALS.data as Dictionary).get("walls", {})
	check(walls.size() >= 400, "The rooms' words are read for their wall art (%d)" % walls.size())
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
		# up under its wall's top, whoever draws the wall (the bake's kit wall since FEAT.67 S4c, PropWallArt.wall_stretches())
		var top: float = 0.0
		for stretch: Dictionary in PropWallArt.wall_stretches(view, MapPresentation.SIDES.find(side)):
			top = maxf(top, float(stretch["top"]))
		check(size.x > 12.0 and top > 0.0 and size.y > top - 0.5, "13353's mural covers its %s wall (%.1f m wide, %.1f m up of %.1f)" % [side, size.x, size.y, top])
	check(sides.size() == 2, "13353 draws murals on the north and south walls only: %s" % [sides.keys()])
	check(bench == "east", "13353's bench stands against the eastern wall (%s)" % bench)
	view.free()
