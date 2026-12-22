# tier: map
extends "res://tests/test_support.gd"

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const ROOMS_EACH: int = 6
const EAVES: float = 4.55

var failed: bool = false
var catalogue: MapCatalogue
var overlay: MapOverlay

func _initialize() -> void:
	call_deferred("run")

func tree(more: Dictionary) -> Dictionary:
	return {"id": "baked:tree#0", "prop": "tree", "origin": "reading", "evidence": "reading: tree \"a tree\" [rr-7]"}.merged(more, true)

func check_words() -> void:
	var oak: Dictionary = tree({"size": "massive", "where": "middle of the intersection", "n": 3.0,
		"evidence": "reading: tree \"humongous oak tree stands proudly\" (humongous oak tree; middle of the intersection) [rr-7]",
		"also": ["prop tree \"Two large trees stand in the\"", "words tree-seen: a humongous oak tree"]})
	check(NamedTrees.place_of(oak) == NamedTrees.MIDDLE and NamedTrees.size_of(oak) == "massive", "Words that say the middle place a tree there")
	check(NamedTrees.species_of(oak, "") == "trees_1119_broad_oak", "Words that say oak name the oak model: " + NamedTrees.species_of(oak, ""))
	check(NamedTrees.voice(oak, 0, 3).is_empty() and NamedTrees.voice(oak, 1, 3)["size"] == "large" and NamedTrees.voice(oak, 2, 3)["size"] == "large",
		"Two readings in one item keep a size each")
	var fruit: Dictionary = tree({"evidence": "reading: tree \"A few fruit trees grow in\" (fruit trees; in front of some houses) [rr-7]", "where": "in front of some houses"})
	check(NamedTrees.species_of(fruit, "") == NamedTrees.FRUIT and NamedTrees.place_of(fruit) == NamedTrees.FRONT
		and NamedTrees.models_of(NamedTrees.FRUIT).size() == 2, "Fruit trees before the houses are the orchard's models there")
	check(NamedTrees.size_of(tree({"evidence": "reading: tree \"a tall pine tree grows here\" [rr-7]"})) == "large"
		and NamedTrees.size_of(tree({"evidence": "reading: tree \"a small clearing among the trees\" [rr-7]"})) == "normal", "A size word counts only beside its tree")
	check(NamedTrees.place_of(tree({"prop": "tree@north", "where": "centre"})).is_empty(), "A tree told on a side keeps that side")
	var plural: Array[Dictionary] = [tree({"evidence": "reading: row:vegetation.trees big old trees \"big, old trees\" [rr-7: tree]"})]
	for wooded: bool in [true, false]:
		var told: Array[Dictionary] = PropAmounts.expand(NamedTrees.told(plural, func() -> bool: return wooded), "mume:1", 1.0)
		check(told.size() == 1 if wooded else told.size() >= 2, "Trees in the plural are several, but where the wood already grows them: %d" % told.size())
	var statue: Dictionary = {"id": "s", "prop": "statue", "origin": "reading", "evidence": "", "where": "between the two trees"}
	var pair: Array[Dictionary] = PropAmounts.expand(NamedTrees.told([statue, tree({})] as Array[Dictionary], func() -> bool: return true), "mume:1", 1.0)
	check(pair.size() == 3 and pair[1]["flank"] == 0 and pair[2]["flank"] == 1, "What stands between two trees has a pair of them: %d" % pair.size())

func check_places() -> void:
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		sides.append({"kind": "none", "opening": true})
	var area: ActiveArea = ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())
	for size: String in NamedTrees.table()["sizes"]:
		var spec: Dictionary = {"size": size, "trunk": float(NamedTrees.size_row(size)["trunk"])}
		for seeded: int in range(12):
			var rng := RandomNumberGenerator.new()
			rng.seed = seeded
			for place: String in NamedTrees.PLACES:
				var pose: Dictionary = PropPlan.placement(NamedTrees.standing_at(spec, place), sides, area, [] as Array[Vector3], rng)
				check(not pose.is_empty(), "A %s tree finds %s where four roads cross" % [size, place])
				if pose.is_empty():
					continue
				var point: Vector3 = pose["slot"]["position"]
				check(not area.on_way(point, spec["trunk"]) and point.length() > float(spec["trunk"]) + NamedTrees.STAND_CLEAR, "Its trunk leaves the ways and the player's place clear")
				if place == NamedTrees.MIDDLE:
					check(point.length() < Grid.SIZE * 0.25, "The middle is nearer the middle than a corner: %.2f" % point.length())
	var heights: Array[float] = []
	for size: String in ["small", "normal", "large", "massive"]:
		heights.append(float(NamedTrees.size_row(size)["height"]))
	check(heights[2] > heights[1] * 1.4 and heights[3] > heights[2] * 1.3 and heights[2] > EAVES * 1.7, "Ordinary, large and massive clearly differ beside a house")

func trees_of(id: String) -> Array[Node3D]:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	if not view.has_node("Props"):
		MapProps.build(view, catalogue, overlay)
	var found: Array[Node3D] = []
	if view.has_node("Props"):
		for child: Node in view.get_node("Props").get_children():
			if child.has_meta(TreeStand.TRUNK):
				found.append(child as Node3D)
	return found

func height_of(holder: Node3D) -> float:
	return (holder.get_meta("extent") as AABB).size.y * holder.scale.y

func rooms_where(rule: Callable) -> Array[String]:
	var found: Array[String] = []
	for id: String in overlay.data["rooms"]:
		if not catalogue.rooms.has(id) or not catalogue.drawn(id):
			continue
		for item: Dictionary in (overlay.data["rooms"][id] as Dictionary).get("baked_props", []):
			if NamedTrees.is_one(item) and bool(rule.call(id, item)):
				found.append(id)
				break
		if found.size() >= ROOMS_EACH:
			break
	return found

func check_drawn() -> void:
	var great_oak := func(id: String, item: Dictionary) -> bool:
		return str(item.get("size", "")) == "massive" and NamedTrees.leads(item) and not BakedRooms.indoor(catalogue, id) \
			and NamedTrees.species_of(item, RoomWords.description_of(catalogue, id)) == "trees_1119_broad_oak"
	var oaks: Array[String] = rooms_where(great_oak)
	check(not oaks.is_empty(), "The words name a massive oak in the middle of a room somewhere")
	for id: String in oaks:
		var stood: Array[Node3D] = trees_of(id)
		check(not stood.is_empty(), "%s: the great oak stands" % id)
		if stood.is_empty():
			continue
		var oak: Node3D = stood[0]
		check(height_of(oak) > float(NamedTrees.size_row("large")["height"]), "%s: a massive oak is taller than a large tree: %.1f" % [id, height_of(oak)])
		check("trees_1119_broad_oak" in (oak.get_meta("pieces") as Array), "%s: an oak is an oak: %s" % [id, str(oak.get_meta("pieces"))])
		check(Vector2(oak.position.x, oak.position.z).length() < Grid.SIZE * 0.25, "%s: it is in the middle, not in a corner: %s" % [id, oak.position])
		var drawn := oak.get_child(0) as MeshInstance3D
		check((drawn.get_surface_override_material(0) as ShaderMaterial).shader == Palette.CANOPY_SHADER, "%s: its crown opens for the camera" % id)
		check(WindowRoofs.shells_of(oak.get_parent().get_parent() as MapRoomView).is_empty(), "%s: no crown is taken for a shell round the room" % id)
		oak.get_parent().get_parent().queue_free()
	var open_plural := func(id: String, item: Dictionary) -> bool:
		return int(item.get("n", 0)) == 0 and NamedTrees.said(str(NamedTrees.table()["plural"]), NamedTrees.words_of(str(item["evidence"]))) \
			and catalogue.field(id, "terrain", "") in ["CITY", "ROAD"] and not TreeStand.new(view_of(id), catalogue, overlay).wooded()
	for id: String in rooms_where(open_plural):
		var stood: Array[Node3D] = trees_of(id)
		check(stood.size() >= 2, "%s: trees in the plural are never one tree: %d" % [id, stood.size()])
		if not stood.is_empty():
			stood[0].get_parent().get_parent().queue_free()

	var with_guest := func(id: String, _item: Dictionary) -> bool:
		return ((overlay.data["rooms"][id] as Dictionary)["baked_props"] as Array).any(func(item: Dictionary) -> bool:
			return NamedTrees.stands_between(item) and str((PropNames.kinds()[PropNames.kind_of(str(item["prop"]))] as Dictionary).get("place", "edge")) in PropAmounts.STREWN_PLACES)
	for id: String in rooms_where(with_guest):
		var stood: Array[Node3D] = trees_of(id)
		check(stood.size() >= 2, "%s: what stands between two trees has two trees: %d" % [id, stood.size()])
		if stood.size() < 2:
			continue
		var found: bool = false
		for child: Node in stood[0].get_parent().get_children():
			var guest := child as Node3D
			if guest in stood:
				continue
			for one: Node3D in stood:
				for other: Node3D in stood:
					var middle: Vector3 = (one.position + other.position) * 0.5
					found = found or one != other and Vector2(middle.x - guest.position.x, middle.z - guest.position.z).length() < 0.5
		check(found, "%s: it stands between them" % id)
		stood[0].get_parent().get_parent().queue_free()

func view_of(id: String) -> MapRoomView:
	var view := MapRoomView.new()
	view.id = id
	root.add_child(view)
	view.queue_free()
	return view

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	check_words()
	check_places()
	var laid: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	if laid.error.is_empty():
		catalogue = laid.catalogue
		overlay = laid.overlay
		check_drawn()
	end_test(1 if failed else 0)
