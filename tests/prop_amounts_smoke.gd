# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String) -> void:
	map.index_room({"room_id": id, "server_id": str(1000 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func stood(map: MapCatalogue, overlay: MapOverlay, id: String, kind: String) -> Array:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	if not view.has_node("Props"):
		MapProps.build(view, map, overlay)
	var count: int = 0
	var unplaced: Array = []
	if view.has_node("Props"):
		for child: Node in view.get_node("Props").get_children():
			count += int(str(child.get_meta("kind", "")) == kind)
		unplaced = view.get_node("Props").get_meta("unplaced", [])
	view.free()
	return [count, unplaced]

func pocket_field(half_open: float) -> CaveRoomField:
	var field := CaveRoomField.new()
	field.columns = 21
	field.rows = 21
	field.west = -10.0
	field.north = -10.0
	field.depths.resize(field.columns * field.rows)
	field.floors.resize(field.columns * field.rows * 2)
	for j: int in range(field.rows):
		for i: int in range(field.columns):
			var x: float = field.west + float(i) * CaveRoomField.STEP
			var z: float = field.north + float(j) * CaveRoomField.STEP
			var d: float = clampf(half_open - maxf(absf(x), absf(z)), -4.0, 7.0)
			field.depths.encode_s8(j * field.columns + i, clampi(roundi(d * CaveRoomField.DEPTH_STEPS), -127, 127))
			field.floors.encode_s16((j * field.columns + i) * 2, 0)
	return field

func check_cave_pocket_and_fates() -> void:
	var map := MapCatalogue.new()
	add_room(map, "10", Vector3i(0, 0, 0), "FIELD")
	var overlay := MapOverlay.new()
	var bones: Dictionary = {"prop": "bones", "origin": "reading", "builder": "props", "amount": "littered", "evidence": "reading: bones \"countless bones\""}
	var corpses: Dictionary = {"prop": "corpse:body", "origin": "reading", "builder": "props", "n": 4, "evidence": "reading: corpse \"littered with corpses\""}
	for held: Dictionary in [overlay.data, overlay.base]:
		held["rooms"]["10"] = {"baked_props": [bones, corpses]}
	overlay.forget_resolved()
	map.layout = LayoutPipeline.relayout(map, overlay).layout
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "10")
	if view.has_node("Props"):
		var old: Node = view.get_node("Props")
		view.remove_child(old)
		old.free()
	var field: CaveRoomField = pocket_field(5.5)
	CaveRoomField.attach(view, field)
	for corner: Vector3 in [Vector3(4.4, 0.0, 4.4), Vector3(6.7, 0.0, 0.0), Vector3(-5.4, 0.0, 4.0)]:
		var clear: Vector3 = CaveRoomField.clear_of_rock(view, corner, 0.8)
		check(clear != Vector3.INF and not CaveRoomField.in_rock(view, clear, 0.8), "A set-out pillar stands clear of the rock: %s" % clear)
	check(CaveRoomField.clear_of_rock(view, Vector3(2.0, 0.0, 1.0), 0.8) == Vector3(2.0, 0.0, 1.0), "A pillar already clear stays put")
	check(CaveRoomField.clear_of_rock(view, Vector3(4.4, 0.0, 0.0), 6.0) == Vector3.INF, "Where the rock leaves no room no pillar stands")
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		sides.append(KnownExits.closure_on(map, "10", side))
	for at: Array in [[4.0, 3.5], [-4.5, -4.5]]:
		var tucked: Dictionary = PropSlots.tucked_slot(view, sides, at, 0.4, [])
		check(tucked.is_empty() or not CaveRoomField.in_rock(view, tucked["position"], 0.4),
			"A seeded thing is not tucked into the rock: %s" % str(tucked))
	view.play_zone = {
		"scale": 1.0,
		"zone": [[-5.0, -5.0], [5.0, -5.0], [5.0, 5.0], [-5.0, 5.0]],
		"stand": [0.0, 0.0],
		"dressing": PlayZone.SCALED,
		"source": "cave",
		"row": "cave_shell",
	}
	view.remove_meta(RoomArea.META)
	view.remove_meta(RoomArea.LAID_META)
	MapProps.build(view, map, overlay)
	var placed_bones: int = 0
	var placed_corpses: int = 0
	var all_inside: bool = true
	var group: Node = view.get_node_or_null("Props")
	if group != null:
		for child: Node in group.get_children():
			var node := child as Node3D
			var kind: String = str(node.get_meta("kind", ""))
			var foot: float = float(node.get_meta("footprint", 0.5))
			if CaveRoomField.in_rock(view, node.position, foot):
				all_inside = false
			if kind == "bones":
				placed_bones += 1
			elif kind == "corpse":
				placed_corpses += 1
	var asked_map: Dictionary = view.get_meta(PropFates.ASKED, {})
	check(placed_bones >= 12 and all_inside, "Cave shell pocket scatters littered bones on the cave floor: %d (inside=%s)" % [placed_bones, all_inside])
	check(placed_corpses == 4, "Cave shell pocket places all 4 counted corpses on the cave floor: %d" % placed_corpses)
	check(int(asked_map.get("baked:bones#0", 0)) >= 20 and int(asked_map.get("baked:corpse:body#0", 0)) == 4,
		"MapProps records expanded asked counts per item: %s" % JSON.stringify(asked_map))
	view.free()

func check_hand_amount_word() -> void:
	var line: Dictionary = {"prop": "bones", "origin": "hand", "amount": "many"}
	check(OverlaySchema.valid_prop(line) and not OverlaySchema.valid_prop({"prop": "bones", "amount": "loads"}), "A hand line may say its amount word")
	var items: Array[Dictionary] = MapOverlay.listed_items("hand", [line], "hand")
	var stood_out: Array[Dictionary] = PropAmounts.expand(items, "10", 1.0)
	check(stood_out.size() >= 6, "A hand line saying many stands as many: %d" % stood_out.size())
	check(stood_out.any(func(item: Dictionary) -> bool: return item.has(PropAmounts.DIAL_END)), "Some of them thin out when zooming out")
	check(PropAmounts.expand(MapOverlay.listed_items("hand", [{"prop": "bones", "origin": "hand", "n": 12}], "hand"), "10", 1.0)
		.all(func(item: Dictionary) -> bool: return not item.has(PropAmounts.DIAL_END)), "A stated count never thins")
	var kept: Dictionary = MapOverlay.stored(MapOverlay.listed_items("hand", [line], "hand")[0])
	check(str(kept.get("amount", "")) == "many", "The word is kept when the line is stored")

func check_stated_numbers_of_arranged_kinds() -> void:
	var map := MapCatalogue.new()
	for n: int in range(5):
		map.index_room({"room_id": str(n + 1), "server_id": str(1001 + n), "name": "Hall", "map_position_enu": [n * 4, 0, 0],
			"fields": {"terrain": ["INDOORS"]}, "exits": {}})
	var overlay := MapOverlay.new()
	var bench: Dictionary = {"prop": "bench", "origin": "reading", "builder": "props", "evidence": "reading: bench \"sturdy benches\""}
	for held: Dictionary in [overlay.data, overlay.base]:
		held["rooms"]["1"] = {"props": [{"prop": "bench", "n": 2}]}
		held["rooms"]["2"] = {"baked_props": [bench.merged({"n": 3})]}
		held["rooms"]["3"] = {"baked_props": [bench.merged({"n": 2, "where": "along the walls"})]}
		held["rooms"]["4"] = {"baked_props": [bench.duplicate()]}
		held["rooms"]["5"] = {"baked_props": [{"prop": "torch", "origin": "reading", "builder": "props", "n": 16, "where": "along the walls",
			"evidence": "reading: torch \"sixteen torches\""}]}
	overlay.forget_resolved()
	bake_made_up(map, overlay)
	var hand: Array = stood(map, overlay, "1", "bench")
	var read: Array = stood(map, overlay, "2", "bench")
	var set_out: Array = stood(map, overlay, "3", "bench")
	var single: Array = stood(map, overlay, "4", "bench")
	var past_the_set: Array = stood(map, overlay, "5", "torch")
	check(past_the_set[0] > 1 and past_the_set[0] <= PropArrangement.MOST, "No loose torches stand beside a set along the walls: %d" % past_the_set[0])
	var counted: Array[Dictionary] = [{"id": "hand:column#0", "prop": "column", "origin": "hand", "n": PropArrangement.MOST + 8}]
	var pieces: int = PropAmounts.expand(counted, "1", 1.0).size()
	check(pieces == PropArrangement.MOST, "A counted arranged kind stands no more than a room ever stands: %d" % pieces)
	check(hand[0] == 2, "A hand line of two benches in a room whose words name no wall stands two: %d" % hand[0])
	check(read[0] == 3, "Three benches the reading counted stand three though no words set them out: %d" % read[0])
	check(set_out[0] == 2, "Two benches the words set along the walls stand as that set, not doubled: %d" % set_out[0])
	check(single[0] == 1, "A bench with no number stands one: %d" % single[0])

func check_a_further_piece_keeps_out_of_the_way() -> void:
	var view := MapRoomView.new()
	root.add_child(view)
	view.id = "1"
	var half: float = Grid.SIZE / 2
	RoomArea.keep(view, ActiveArea.inside(Rect2(-half, -half, Grid.SIZE, Grid.SIZE), [Vector3(-half, 0.0, 0.0)] as Array[Vector3]))
	var spec: Dictionary = {"place": "quadrant", "footprint": 0.5}
	var on_way: Dictionary = {"position": Vector3(-4.0, 0.0, 0.0), "yaw": 0.0, "side": -1}
	var off_way: Dictionary = {"position": Vector3(-4.0, 0.0, 5.0), "yaw": 0.0, "side": -1}
	var further: Dictionary = spec.merged({PropAmounts.KEEPS_WAYS: true})
	check(PropSlots.usable(view, on_way, spec, [] as Array[Vector3]) and not PropSlots.usable(view, on_way, further, [] as Array[Vector3]),
		"A further piece of a counted item stands in no way, also indoors")
	check(PropSlots.usable(view, off_way, further, [] as Array[Vector3]), "and stands beside the way")
	view.free()

func check_the_further_pieces_of_a_room_stand_beside_its_ways() -> void:
	var map: MapCatalogue = made_up_catalogue({
		"1": {"cell": Vector3i(0, 0, 0), "terrain": "INDOORS", "exits": {"north": "2", "south": "3", "east": "4", "west": "5"}},
		"2": {"cell": Vector3i(0, 1, 0), "terrain": "INDOORS", "exits": {"south": "1"}},
		"3": {"cell": Vector3i(0, -1, 0), "terrain": "INDOORS", "exits": {"north": "1"}},
		"4": {"cell": Vector3i(1, 0, 0), "terrain": "INDOORS", "exits": {"west": "1"}},
		"5": {"cell": Vector3i(-1, 0, 0), "terrain": "INDOORS", "exits": {"east": "1"}}})
	var overlay := MapOverlay.new()
	for held: Dictionary in [overlay.data, overlay.base]:
		held["rooms"]["1"] = {"props": [{"prop": "statue", "n": PropArrangement.MOST}]}
	overlay.forget_resolved()
	bake_made_up(map, overlay)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "1")
	if not view.has_node("Props"):
		MapProps.build(view, map, overlay)
	var area: ActiveArea = RoomArea.dressing_of(view)
	var further: int = 0
	var in_a_way: int = 0
	for holder: Node3D in view.get_node("Props").get_children():
		if not str(holder.get_meta("item", "")).contains("~"):
			continue
		further += 1
		var at := Vector3(holder.position.x, 0.0, holder.position.z)
		in_a_way += int(area.on_way(at, float(holder.get_meta("footprint", 0.5))))
	check(further > 0 and in_a_way == 0, "The further statues of a stated number stand in no way: %d of %d do" % [in_a_way, further])
	view.free()

func check_a_stated_number_takes_nothing_from_the_room() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {"terrain": "INDOORS"}})
	var alone: Dictionary = others(map, 1)
	var many: Dictionary = others(map, PropArrangement.MOST)
	var lost: Array = alone.keys().filter(func(item: String) -> bool: return alone[item] != many.get(item))
	check(alone.size() > 1 and lost.is_empty(),
		"More benches move or remove nothing else of the room: %s of %d" % [lost, alone.size()])

func others(map: MapCatalogue, benches: int) -> Dictionary:
	var overlay := MapOverlay.new()
	for held: Dictionary in [overlay.data, overlay.base]:
		held["rooms"]["1"] = {"props": [{"prop": "bench", "n": benches}, {"prop": "hearth"}, {"prop": "barrel"}, {"prop": "crate"},
			{"prop": "chair", "n": 3}, {"prop": "rubble", "amount": "many"}]}
	overlay.forget_resolved()
	bake_made_up(map, overlay)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "1")
	if not view.has_node("Props"):
		MapProps.build(view, map, overlay)
	var found: Dictionary = {}
	for holder: Node3D in view.get_node("Props").get_children():
		var item: String = str(holder.get_meta("item", ""))
		if item.begins_with("hand:bench") and item.contains("~"):
			continue
		found[item] = holder.position
	view.free()
	return found

func check_places_strewn_in_pieces_are_those_strewn_at_once() -> void:
	var half: float = Grid.SIZE / 2
	var square := Rect2(-half, -half, Grid.SIZE, Grid.SIZE)
	var lanes: Array[Vector3] = [Vector3(-half, 0.0, 0.0)]
	for field: CaveRoomField in [null, pocket_field(5.5)] as Array[CaveRoomField]:
		for foot: float in [0.15, 0.4, 0.9]:
			var area: ActiveArea = ActiveArea.inside(square, lanes)
			area.indoor = false
			var whole: StrewnPlaces = StrewnPlaces.over(field, area, foot, 7)
			whole.strip.rect = whole.strip.whole
			var at_once: Array = StrewnPlaces.hash_order(PiecePlacer.place(whole.strip, whole.clear, whole.row, whole.evenly, whole.salt), whole.salt + StrewnPlaces.TURN_SALT)
			var pieces: StrewnPlaces = StrewnPlaces.over(field, area, foot, 7)
			var turns: int = 1
			while not pieces.run(0):
				turns += 1
			check(turns > 1 and not at_once.is_empty() and pieces.poses == at_once,
				"Places strewn in %d pieces are the %d strewn at once, in their order: %d (footprint %.2f)" % [turns, at_once.size(), pieces.poses.size(), foot])

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	check_hand_amount_word()
	var counted := func(n: int) -> Dictionary: return PiecePlacer.amount(PiecePlacer.COUNTED, n)
	var few: Dictionary = PiecePlacer.amount(PiecePlacer.FEW)
	var many: Dictionary = PiecePlacer.amount(PiecePlacer.MANY)
	var littered: Dictionary = PiecePlacer.amount(PiecePlacer.LITTERED)
	var most: float = float(PiecePlacer.layer("amounts").get("scale_most", 3.0))
	var ok: bool = true
	for seed: int in range(40):
		for n: int in [1, 2, 3, 7, 12, 20]:
			for cap: int in [1, 2, 12]:
				ok = ok and PiecePlacer.pieces(counted.call(n), cap, 1.0, seed) == n and PiecePlacer.pieces(counted.call(n), cap, 6.0, seed) == n
		var f: int = PiecePlacer.pieces(few, 12, 1.0, seed)
		var m: int = PiecePlacer.pieces(many, 12, 1.0, seed)
		var row: Dictionary = PiecePlacer.amount_row(PiecePlacer.MANY)
		ok = ok and f >= 2 and f <= 4 and m >= int(row["least"]) and m <= mini(int(row["most"]), 12)
		ok = ok and PiecePlacer.pieces(many, 3, 1.0, seed) == 3 and PiecePlacer.pieces(many, 1, 4.0, seed) == 1
		ok = ok and PiecePlacer.pieces(littered, 1, 1.0, seed) == 1 and PiecePlacer.pieces(littered, 2, 1.0, seed) > 2
		for cells: float in [1.0, 2.0, 3.0, 6.0]:
			ok = ok and PiecePlacer.pieces(littered, 12, cells, seed) > PiecePlacer.pieces(many, 99, cells, seed)
	check(ok, "Counted is exactly n, few 2-4, many within its row and the cap, littered above many and not capped")
	var grows: bool = true
	for seed: int in range(40):
		var small: int = PiecePlacer.pieces(many, 8, 1.0, seed)
		var big: int = PiecePlacer.pieces(many, 8, 6.0, seed)
		grows = grows and big > small and big <= int(round(8 * most))
		grows = grows and PiecePlacer.pieces(many, 8, 40.0, seed) <= int(round(8 * most))
		grows = grows and PiecePlacer.pieces(many, 8, 0.5, seed) == small and PiecePlacer.pieces(few, 8, 6.0, seed) <= 4
		grows = grows and PiecePlacer.pieces(littered, 8, 6.0, seed) > PiecePlacer.pieces(littered, 8, 1.0, seed)
	check(grows, "A big room's many stands more than a small room's, at most %.0f times a cell's cap" % most)
	check(PiecePlacer.of_words("many", 12)["class"] == PiecePlacer.COUNTED and PiecePlacer.of_words("many", 12)["n"] == 12
		and PiecePlacer.of_words("", 0)["class"] == PiecePlacer.COUNTED and not PiecePlacer.of_words("", 0)["stated"]
		and PiecePlacer.of_words("one", 1)["stated"] and PiecePlacer.of_words("littered", 0)["class"] == PiecePlacer.LITTERED
		and PiecePlacer.of_words("few", 1)["class"] == PiecePlacer.FEW, "The layer's words map onto the one scale")
	check(int(PropNames.kind_row("bones").get("scatter_max", 1)) >= int(PiecePlacer.amount_row(PiecePlacer.MANY)["least"]), "Bones may be many")
	check(int(PropNames.kind_row("statue").get("scatter_max", 1)) <= 3, "A statue caps at a small count")
	var item: Dictionary = {"id": "baked:bones#0", "prop": "bones", "origin": "reading", "amount": "many"}
	var expanded: Array[Dictionary] = PropAmounts.expand([item] as Array[Dictionary], "mume:1", 1.0)
	var ids: Dictionary = {}
	for one: Dictionary in expanded:
		ids[str(one["id"]) + "|" + str(one.get("place_key", one["id"]))] = true
	check(expanded.size() >= 6 and ids.size() == expanded.size() and expanded[0] == item, "A many item is followed by its copies, each its own: %d" % expanded.size())
	var strewn: Array[Dictionary] = PropAmounts.expand([item.merged({"amount": "littered"}, true)] as Array[Dictionary], "mume:1", 1.0)
	check(strewn.size() >= int(PiecePlacer.amount_row(PiecePlacer.LITTERED)["least"]) and strewn[1].has("strewn") and PropAmounts.spare(strewn[1]),
		"A littered item stands loads, its copies strewn and spare: %d" % strewn.size())
	var walled: Array[Dictionary] = PropAmounts.expand([{"id": "b#0", "prop": "barrel", "origin": "reading", "amount": "littered"}] as Array[Dictionary], "mume:1", 1.0)
	check(walled.size() <= 8 and not walled[-1].has("strewn"), "A kind on a wall stands a many scatter for littered: %d" % walled.size())
	var placed: Dictionary = item.duplicate()
	placed["at"] = [1.0, 1.0]
	check(PropAmounts.expand([placed] as Array[Dictionary], "mume:1", 1.0).size() == 1, "A hand's placed item gets no copies")
	for pair: Array in [["barrel", 2], ["trough", 2], ["boulder", 5], ["bones", 13]]:
		var told: Array[Dictionary] = PropAmounts.expand([{"id": "c#0", "prop": pair[0], "origin": "reading", "n": pair[1], "amount": "many"}] as Array[Dictionary], "mume:1", 1.0)
		check(told.size() == int(pair[1]) and told[-1].has("counted") and not PropAmounts.spare(told[-1]),
			"%d %s the bake counted stand exactly %d, never capped, none spare: %d" % [pair[1], pair[0], pair[1], told.size()])
	var map := MapCatalogue.new()
	for n: int in range(4):
		add_room(map, str(n + 1), Vector3i(n * 4, 0, 0), "FIELD")
	var overlay := MapOverlay.new()
	var bones: Dictionary = {"prop": "bones", "origin": "reading", "builder": "props", "evidence": "reading: bones \"littered with bones\""}
	for held: Dictionary in [overlay.data, overlay.base]:
		held["rooms"]["1"] = {"baked_props": [bones.merged({"amount": "littered"})]}
		held["rooms"]["2"] = {"baked_props": [bones.merged({"amount": "many"})]}
		held["rooms"]["3"] = {"baked_props": [bones.duplicate()]}
		held["rooms"]["4"] = {"baked_props": [{"prop": "trough", "origin": "reading", "builder": "props", "n": 3, "evidence": "reading: trough \"three troughs\""},
			{"prop": "boulder", "origin": "reading", "builder": "props", "n": 7, "evidence": "reading: boulder \"seven boulders\""}]}
	overlay.forget_resolved()
	check(OverlaySchema.valid_baked(bones.merged({"amount": "littered"})) and not OverlaySchema.valid_baked(bones.merged({"amount": "lots"})),
		"The layer's schema takes an amount it knows and refuses another")
	var words: Array[String] = []
	words.assign((PiecePlacer.layer("amounts").get("words", {}) as Dictionary).keys())
	check(OverlaySchema.AMOUNT_WORDS == words, "The schema's amounts are the scale's words")
	map.layout = LayoutPipeline.relayout(map, overlay).layout
	var loads: int = stood(map, overlay, "1", "bones")[0]
	var scatter: int = stood(map, overlay, "2", "bones")[0]
	var one: int = stood(map, overlay, "3", "bones")[0]
	var troughs: Array = stood(map, overlay, "4", "trough")
	var boulders: Array = stood(map, overlay, "4", "boulder")
	print("bones stood: littered %d, many %d, one %d; troughs %d, boulders %d, unplaced %s" % [loads, scatter, one, troughs[0], boulders[0], troughs[1]])
	check(loads >= 20 and loads >= scatter + 10, "A room littered with bones stands loads, far above many: %d against %d" % [loads, scatter])
	check(scatter >= 5, "A room with many bones stands at least five: %d" % scatter)
	check(one == 1, "A room with bones and no amount stands one: %d" % one)
	check(troughs[0] == 3 and boulders[0] == 7 and troughs[1].is_empty(),
		"Three troughs and seven boulders the words count stand exactly so, none unplaced: %d, %d" % [troughs[0], boulders[0]])
	check_stated_numbers_of_arranged_kinds()
	check_a_further_piece_keeps_out_of_the_way()
	check_the_further_pieces_of_a_room_stand_beside_its_ways()
	check_a_stated_number_takes_nothing_from_the_room()
	check_cave_pocket_and_fates()
	check_places_strewn_in_pieces_are_those_strewn_at_once()
	end_test(1 if failed else 0)
