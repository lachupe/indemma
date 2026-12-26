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

func read(more: Dictionary) -> Dictionary:
	return TreeWords.read(tree(more), "")

func told_as(words: String) -> Dictionary:
	return read({"evidence": "reading: %s [rr-7]" % words, "size": "massive"})

func known(item: Dictionary) -> Dictionary:
	return TreeWords.read(item, "")

func check_words() -> void:
	var more: Dictionary = {"size": "massive", "where": "middle of the intersection", "n": 3.0,
		"evidence": "reading: tree \"humongous oak tree stands proudly\" (humongous oak tree; middle of the intersection) [rr-7]",
		"also": ["prop tree \"Two large trees stand in the\"", "words tree-seen: a humongous oak tree"]}
	var oak: Dictionary = read(more)
	check(oak["place"] == TreeWords.MIDDLE and oak["size"] == "massive" and oak["state"] == TreeWords.LIVING, "Words that say the middle place a living tree there")
	check(oak["species"] == "trees_1119_broad_oak", "Words that say oak name the oak model: %s" % oak["species"])
	check(NamedTrees.voice(tree(more), 0, 3).is_empty() and NamedTrees.voice(tree(more), 1, 3)["size"] == "large" and NamedTrees.voice(tree(more), 2, 3)["size"] == "large",
		"Two readings in one item keep a size each")
	var fruit: Dictionary = read({"evidence": "reading: tree \"A few fruit trees grow in\" (fruit trees; in front of some houses) [rr-7]", "where": "in front of some houses"})
	check(fruit["species"] == TreeWords.FRUIT and fruit["place"] == TreeWords.FRONT and NamedTrees.models_of(TreeWords.FRUIT).size() == 2,
		"Fruit trees before the houses are the orchard's models there")
	check(read({"evidence": "reading: tree \"a tall pine tree grows here\" [rr-7]"})["size"] == "large"
		and read({"evidence": "reading: tree \"a small clearing among the trees\" [rr-7]"})["size"] == TreeWords.NORMAL
		and read({"evidence": "reading: tree \"a great number of trees\" [rr-7]"})["size"] == TreeWords.NORMAL, "A size word counts only where it tells of the tree")
	check(read({"evidence": "reading: row:vegetation.trees low, gnarled \"low, gnarled and\" [rr-7: tree]"})["size"] == "small", "A size that begins the summary of the trees is theirs")
	check(read({"prop": "tree@north", "where": "centre"})["place"] == "", "A tree told on a side keeps that side")
	check(told_as("row:vegetation.trees pine, fir, deciduous \"massive deciduous trees all thrive\"")["species"] == TreeWords.MIXED
		and told_as("row:vegetation.trees mallorn giving way to tall firs \"a clump of tall firs\"")["species"] == "trees_1119_fir", "The kind is that of the quoted trees, not the first of the summary")
	var plural: Array[Dictionary] = [tree({"evidence": "reading: row:vegetation.trees big old trees \"big, old trees\" [rr-7: tree]"})]
	for wooded: bool in [true, false]:
		var told: Array[Dictionary] = PropAmounts.expand(NamedTrees.told(plural, known, func() -> bool: return wooded), "mume:1", 1.0)
		check(told.size() == 1 if wooded else told.size() >= 2, "Trees in the plural are several, but where the wood already grows them: %d" % told.size())
	for amount: String in ["one", "few", "many"]:
		var line: Array[Dictionary] = [tree({"amount": amount, "where": "both sides of the road", "evidence": "reading: tree \"tall oaks line the road\" [rr-7]"})]
		var row: Array[Dictionary] = PropAmounts.expand(NamedTrees.told(line, known, func() -> bool: return false), "mume:1", 1.0)
		check(row.size() == int(NamedTrees.size_row("large")["row"]) and not row.any(func(one: Dictionary) -> bool: return one.has(PropAmounts.DIAL_END)),
			"The trees of a row stand near and far alike (%s): %d" % [amount, row.size()])
	var statue: Dictionary = {"id": "s", "prop": "statue", "origin": "reading", "evidence": "", "where": "between the two trees"}
	var pair: Array[Dictionary] = PropAmounts.expand(NamedTrees.told([statue, tree({})] as Array[Dictionary], known, func() -> bool: return true), "mume:1", 1.0)
	check(pair.size() == 3 and pair[1]["flank"] == 0 and pair[2]["flank"] == 1, "What stands between two trees has a pair of them: %d" % pair.size())

func check_states() -> void:
	for words: String in ["contents: a fallen tree lies on the ground, its clump of roots pointing upwards.", "tree \"a large willow has toppled over\"",
			"tree \"monstrous tree has been uprooted\"", "tree \"an old felled oak\" (felled oak; here)"]:
		check(told_as(words)["state"] == TreeWords.LYING, "A tree that fell lies: %s" % words)
	for words: String in ["tree \"a dead tree stands toward\" (a dead tree; middle)", "tree \"branches are devoid of leaves\"", "tree \"a few charred trees\"",
			"tree \"a gigantic tree, at least\" (a gigantic leafless tree; centre)"]:
		check(told_as(words)["state"] == TreeWords.DEAD, "A dead or leafless tree is bare: %s" % words)
	for case: Array in [["a pine tree, five feet thick, is blocking the path to the north", TreeWords.LYING], ["a pine tree stands where a boulder is blocking the path to the north", TreeWords.LIVING]]:
		check(TreeWords.read(tree({"evidence": "reading: log \"blocking the path to the north\" (a huge pine trunk) [rr-7]"}), case[0])["state"] == case[1], "A tree that blocks the path has fallen: %s" % case[0])
	check(told_as("tree \"the burnt stump of an oak\"")["state"] == TreeWords.STUMP, "A stump is no tree")
	for words: String in ["row:vegetation.trees none \"not a copse or a solitary tree\"", "row:vegetation.trees hazel \"the hazels grow high\""]:
		check(told_as(words)["state"] == TreeWords.NONE, "Words that name no tree draw none: %s" % words)
	for words: String in ["row:vegetation.trees pine \"fallen pine needles\"", "row:vegetation.trees oak \"leaves fallen from the oaks\"", "row:vegetation.trees oak, dying pines \"great oaks that stand\"",
			"row:vegetation.trees mature trees, an ash among the felled \"an ash tree stands tall among\"", "tree \"a knotty tree grows here\" (a knotty tree in rotten shrubbery; here)",
			"tree \"a huge, flourishing tree stands tall\"", "row:vegetation.trees oak, some dead trees \"tall oaks\""]:
		check(told_as(words)["state"] == TreeWords.LIVING, "What fell or died beside a tree is not the tree: %s" % words)
	var base: Dictionary = PropNames.kind_row(TreeWords.KIND)
	var lies: Dictionary = NamedTrees.spec_of(base, told_as("tree \"monstrous tree has been uprooted\""), [] as Array[Dictionary], 1.0, true)
	check(float(lies["length"]) > float(NamedTrees.size_row("large")["height"]) and not (lies["pieces"][0] as Dictionary).has("height") and not lies.has(TreeStand.TRUNK), "A massive tree that lies is long, not tall")
	var bare: Dictionary = NamedTrees.spec_of(base, told_as("tree \"a dead tree stands toward\""), [] as Array[Dictionary], 1.0, true)
	check(((bare["pieces"][0] as Dictionary)["any"] as Array).all(func(model: String) -> bool: return model.contains("dead")), "A dead tree is a bare model")
	var wanted: Array = NamedTrees.pieces_wanted()[0]["any"]
	for spec: Dictionary in [lies, bare, NamedTrees.spec_of(base, told_as("tree \"apple tree\""), [] as Array[Dictionary], 1.0, true), NamedTrees.spec_of(base, told_as("tree \"a yew\""), [] as Array[Dictionary], 1.0, true)]:
		check(((spec["pieces"][0] as Dictionary)["any"] as Array).all(func(model: String) -> bool: return model in wanted), "Loading prepares the models of every named tree: %s" % [spec["pieces"][0]["any"]])
	var far: Dictionary = read({"prop": "tree@east", "size": "massive", "where": "east", "evidence": "reading: row:vegetation.trees monstrous trees shading a small street \"shaded by monstrous trees\""})
	for case: Array in [[told_as("tree \"a mighty oak\""), false], [far, true]]:
		check(NamedTrees.spec_of(base, case[0], [] as Array[Dictionary], 1.0, case[1])["size"] == TreeWords.NORMAL, "A tree off the room's own ground is not enlarged")
	for case: Array in [["\"a large tree on the south\"", "you spot a large tree on the south side of the road", true], ["\"foot of a large tree\"", "at the foot of a large tree on the south side, tall grass seems to conceal something", true],
			["\"large pines grow\"", "large pines grow to the south, at the foot of the mountains", false], ["\"large trees\"", "in the distance large trees stand on the south side of the valley", false]]:
		var sided: Dictionary = TreeWords.read(tree({"prop": "tree@south", "size": "large", "where": "south", "evidence": "reading: tree %s [rr-7]" % case[0]}), case[1])
		check(sided["here"] == case[2], "A tree told on a side stands in the room only where its sentence puts it there: %s" % case[1])

func check_places() -> void:
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		sides.append({"kind": "none", "opening": true})
	var area: ActiveArea = ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())
	for size: String in TreeWords.table()["sizes"]:
		var spec: Dictionary = {"size": size, "trunk": float(NamedTrees.size_row(size)["trunk"])}
		check_lying(size, sides, area)
		for seeded: int in range(12):
			var rng := RandomNumberGenerator.new()
			rng.seed = seeded
			for place: String in [NamedTrees.MIDDLE, NamedTrees.ROWS, NamedTrees.FRONT]:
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

func check_lying(size: String, sides: Array[Dictionary], area: ActiveArea) -> void:
	var words: Dictionary = told_as("contents: a fallen tree lies on the ground").merged({"size": size}, true)
	var whole: Dictionary = NamedTrees.spec_of(PropNames.kind_row(TreeWords.KIND), words, sides, 1.0, true)
	for share: float in (TreeWords.table()["lying"] as Dictionary)["shares"]:
		var spec: Dictionary = NamedTrees.shorter(whole, share)
		var pose: Dictionary = PropPlan.placement(spec, sides, area, [] as Array[Vector3], RandomNumberGenerator.new())
		if pose.is_empty():
			continue
		check(PropPlan.footprints(spec, pose["slot"]).all(func(circle: Vector3) -> bool: return not area.on_way(Vector3(circle.x, 0.0, circle.y), circle.z)),
			"A %s tree that lies leaves the ways clear along its whole length" % size)
		return
	check(false, "A %s tree that lies finds a place where four roads cross" % size)

func trees_of(id: String, planned_now: bool = false) -> Array[Node3D]:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	if planned_now:
		view.prop_plan = RoomEmit.prop_plan(catalogue, overlay, id)
	if not view.has_node("Props"):
		MapProps.build(view, catalogue, overlay)
	var found: Array[Node3D] = []
	if view.has_node("Props"):
		for child: Node in view.get_node("Props").get_children():
			if child.has_meta(TreeStand.FOOT):
				found.append(child as Node3D)
	return found

func height_of(holder: Node3D) -> float:
	return (holder.get_meta("extent") as AABB).size.y * holder.scale.y

func rooms_where(rule: Callable, most: int = ROOMS_EACH) -> Array[String]:
	var found: Array[String] = []
	for id: String in overlay.data["rooms"]:
		if not catalogue.room_table.has(id) or not catalogue.drawn(id):
			continue
		for item: Dictionary in (overlay.data["rooms"][id] as Dictionary).get("baked_props", []):
			if TreeWords.is_one(item) and bool(rule.call(id, item)):
				found.append(id)
				break
		if found.size() >= most:
			break
	return found

func matched(what: String, rule: Callable, most: int = ROOMS_EACH) -> Array[String]:
	var ids: Array[String] = rooms_where(rule, most)
	check(not ids.is_empty(), "The map has a room for: %s" % what)
	return ids

func words_at(id: String, item: Dictionary) -> Dictionary:
	return TreeWords.of(catalogue, id, item)

func only_living(id: String) -> bool:
	return ((overlay.data["rooms"][id] as Dictionary)["baked_props"] as Array).all(func(item: Dictionary) -> bool:
		return not TreeWords.is_one(item) or words_at(id, item)["state"] == TreeWords.LIVING)

func check_crown(id: String, holder: Node3D) -> void:
	var stand := TreeStand.new(holder.get_parent().get_parent() as MapRoomView, catalogue, overlay)
	var drawn := holder.get_child(0) as MeshInstance3D
	var seen: int = 0
	for surface: int in range(drawn.mesh.get_surface_count()):
		var material := drawn.get_surface_override_material(surface) as ShaderMaterial
		if material != null and Palette.is_canopy(material.shader):
			seen += 1
			check(bool(material.get_shader_parameter("from_above")) == stand.opens_from_above(),
				"%s: a crown opens from above under a wood's roof and on the line of sight elsewhere" % id)
	check(seen > 0, "%s: its crown opens for the camera" % id)
	if drawn.mesh.has_meta(Palette.CANOPY_CUTOUT):
		check(seen == drawn.mesh.get_surface_count(), "%s opens both the wood and the leaf cards for the camera" % id)

func deck_over(id: String) -> String:
	for over: String in RectIndex.above(catalogue.layout, id):
		if BakedRooms.flag(catalogue, over, "aloft"):
			return over
	return ""

func check_climbed(id: String) -> void:
	var marked: Array[Node3D] = trees_of(id).filter(func(tree: Node3D) -> bool: return tree.has_meta(RoomTrees.CLIMBED))
	check(not marked.is_empty(), "%s: the tree climbed to the deck above is marked" % id)
	if marked.is_empty():
		return
	var below := marked[0].get_parent().get_parent() as MapRoomView
	var over := MapRoomView.new()
	root.add_child(over)
	over.build_map_room(catalogue, overlay, deck_over(id))
	if not over.has_node(NodePath(RoomTrees.TREE_NODE)):
		RoomTrees.build_tree(over, catalogue)
	var views: Dictionary[String, MapRoomView] = {id: below, over.id: over}
	var found: Array[MapRoomView] = RoomTrees.views_below(over, catalogue, views)
	check(found.size() == 1 and found[0] == below, "%s: the deck's room finds the room its tree stands in" % id)
	RoomTrees.share(below, true)
	check(not marked[0].visible, "%s: its own tree hides while the deck's shows" % id)
	RoomTrees.share(below, false)
	check(marked[0].visible, "%s: and stands again after" % id)
	over.queue_free()
	below.queue_free()

func rooms_over(id: String) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var over: Array[String] = []
	for x: int in range(-1, 2):
		for y: int in range(-1, 2):
			for up: int in range(1, TreeStand.STOREYS_OVER + 1):
				for other: Variant in layout.rooms_at(layout.frame_of(id), layout.cell_of(id) + Vector3i(x, y, up)):
					over.append(str(other))
	return over

func hollow_over(id: String) -> bool:
	var over: Array[String] = rooms_over(id)
	return over.all(func(other: String) -> bool: return TreeStand.held_by_tree(catalogue, other)) \
		and over.any(func(other: String) -> bool: return not BakedRooms.flag(catalogue, other, "aloft"))

func check_hollows() -> void:
	var crossing_only := func(id: String) -> bool:
		var added: Array = TypedRead.arr(BakedRooms.record(catalogue, id, "look"), "add")
		return not added.is_empty() and added.all(func(name: Variant) -> bool: return str(name).begins_with("bridge_cross"))
	var on_bridge := func(id: String) -> bool:
		return TypedRead.flag(BakedRooms.record(catalogue, id, "look"), "up_a_tree") and BakedRooms.flag(catalogue, id, "bridge") \
			and not BakedRooms.flag(catalogue, id, "aloft")
	var is_flet := func(id: String) -> bool:
		var note: String = str(BakedRooms.record(catalogue, id, "look").get("note", ""))
		return on_bridge.call(id) and crossing_only.call(id) and WordLists.compiled("\\b(?:flet|platform)\\b").search(note) != null \
			and WordLists.compiled("intersection|junction").search(note) == null
	var holds := func(id: String, item: Dictionary) -> bool:
		return words_at(id, item)["size"] == "massive" and words_at(id, item)["state"] == TreeWords.LIVING \
			and NamedTrees.on_open_ground(catalogue, id) and hollow_over(id)
	for id: String in matched("a massive tree with a closed room inside it", holds):
		var stood: Array[Node3D] = trees_of(id)
		var heights: Array = stood.map(height_of)
		check(not heights.is_empty() and float(heights.max()) > float(NamedTrees.size_row("large")["height"]),
			"%s: the room inside a massive tree does not cut its crown: %s" % [id, heights])
		if not stood.is_empty():
			stood[0].get_parent().get_parent().queue_free()
	var flet_that_holds := func(id: String) -> bool:
		return TreeStand.held_by_tree(catalogue, id) and not BakedRooms.flag(catalogue, id, "aloft")
	var over_flet := func(id: String, item: Dictionary) -> bool:
		return words_at(id, item)["size"] == "massive" and words_at(id, item)["state"] == TreeWords.LIVING \
			and NamedTrees.on_open_ground(catalogue, id) and rooms_over(id).any(flet_that_holds)
	for id: String in matched("a massive tree with a flet over it", over_flet, 100):
		for planned_now: bool in [false, true]:
			var stood: Array[Node3D] = trees_of(id, planned_now)
			var heights: Array = stood.map(height_of)
			check(not heights.is_empty() and float(heights.max()) > float(NamedTrees.size_row("large")["height"]),
				"%s: a massive tree that holds a flet stands taller than a large one (the plan the bake makes from the readings now: %s): %s" % [id, planned_now, heights])
			if not stood.is_empty():
				stood[0].get_parent().get_parent().queue_free()
	var wrong: Array = []
	for id: String in catalogue.room_table.ids():
		if on_bridge.call(id) and is_flet.call(id) != TreeStand.held_by_tree(catalogue, id):
			wrong.append(id)
	check(wrong.is_empty(), "A flet holds its tree and a room that is itself where rope bridges meet or run does not: %s" % [wrong])

func check_drawn() -> void:
	var great_oak := func(id: String, item: Dictionary) -> bool:
		return words_at(id, item)["size"] == "massive" and words_at(id, item)["state"] == TreeWords.LIVING and NamedTrees.on_open_ground(catalogue, id) \
			and NamedTrees.leads(item, TreeWords.reader(catalogue, id)) and words_at(id, item)["species"] == "trees_1119_broad_oak"
	for id: String in matched("a massive oak in the middle", great_oak):
		var stood: Array[Node3D] = trees_of(id)
		check(not stood.is_empty(), "%s: the great oak stands" % id)
		if stood.is_empty():
			continue
		var oak: Node3D = stood[0]
		check(height_of(oak) > float(NamedTrees.size_row("large")["height"]), "%s: a massive oak is taller than a large tree: %.1f" % [id, height_of(oak)])
		check("trees_1119_broad_oak" in (oak.get_meta("pieces") as Array), "%s: an oak is an oak: %s" % [id, str(oak.get_meta("pieces"))])
		check(Vector2(oak.position.x, oak.position.z).length() < Grid.SIZE * 0.25, "%s: it is in the middle, not in a corner: %s" % [id, oak.position])
		check_crown(id, oak)
		check(WindowRoofs.shells_of(oak.get_parent().get_parent() as MapRoomView).is_empty(), "%s: no crown is taken for a shell round the room" % id)
		oak.get_parent().get_parent().queue_free()
	var open_plural := func(id: String, item: Dictionary) -> bool:
		return int(item.get("n", 0)) == 0 and bool(words_at(id, item)["plural"]) and words_at(id, item)["state"] == TreeWords.LIVING \
			and catalogue.field(id, "terrain", "") in ["CITY", "ROAD"] and not TreeStand.new(view_of(id), catalogue, overlay).wooded()
	for id: String in matched("trees in the plural outside a wood", open_plural):
		var stood: Array[Node3D] = trees_of(id)
		check(stood.size() >= 2, "%s: trees in the plural are never one tree: %d" % [id, stood.size()])
		if not stood.is_empty():
			stood[0].get_parent().get_parent().queue_free()

	var carried := func(id: String, _item: Dictionary) -> bool:
		return BakedRooms.flag(catalogue, id, "aloft")
	for id: String in matched("a named tree that carries its room", carried):
		check(not NamedTrees.on_open_ground(catalogue, id), "%s: a room up in a tree is no open ground for a great one" % id)
	for realised: bool in [true, false]:
		var climbed := func(id: String, item: Dictionary) -> bool:
			return catalogue.layout.rects.realised.has(id) == realised and not BakedRooms.flag(catalogue, id, "aloft") and NamedTrees.leads(item, TreeWords.reader(catalogue, id)) and not deck_over(id).is_empty()
		for id: String in matched("a tree climbed to a deck, %s" % ("in a miniature" if realised else "in the world"), climbed):
			check_climbed(id)
	var under_wood := func(id: String, _item: Dictionary) -> bool:
		return only_living(id) and TreeStand.new(view_of(id), catalogue, overlay).opens_from_above()
	for id: String in matched("a named tree under a wood's roof", under_wood):
		for one: Node3D in trees_of(id):
			check_crown(id, one)
	var fell := func(id: String, item: Dictionary) -> bool:
		return words_at(id, item)["state"] == TreeWords.LYING
	for id: String in matched("a tree that fell", fell):
		var stood: Array[Node3D] = trees_of(id)
		check(not stood.is_empty() and stood.any(func(one: Node3D) -> bool:
			var box: AABB = one.get_meta("extent")
			return maxf(box.size.x, box.size.z) > box.size.y * 1.4), "%s: a tree that fell is drawn long and low" % id)

	var with_guest := func(id: String, _item: Dictionary) -> bool:
		return ((overlay.data["rooms"][id] as Dictionary)["baked_props"] as Array).any(func(item: Dictionary) -> bool:
			return TreeWords.stands_between(item) and str(PropNames.kind_value(PropNames.kind_of(str(item["prop"])), "place", "edge")) in PropAmounts.STREWN_PLACES)
	for id: String in matched("a thing between two trees", with_guest):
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
	check_states()
	check_places()
	var laid: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	check(laid.error.is_empty(), "The map loads: %s" % laid.error)
	if laid.error.is_empty():
		catalogue = laid.catalogue
		overlay = laid.overlay
		check_drawn()
		check_hollows()
	end_test(1 if failed else 0)
