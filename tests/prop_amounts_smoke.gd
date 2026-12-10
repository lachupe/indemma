# tier: fast
extends "res://tests/test_support.gd"

# A reading's amount stands as many pieces (FEAT.126 amounts, FEAT.306 step 2b; src/runtime/rooms/prop_amounts.gd on the one
# amount scale, PiecePlacer.of_words() / pieces(), data/render/piece_kinds.json `amounts`): "the floor is littered with bones" is
# loads of bones, not one and not a few; "two troughs" is exactly two. The counts for each amount and a kind's cap (`scatter_max`),
# and synthetic rooms of the props layer: bones littered, bones many, bones with no amount, troughs counted.
#
#   ./run.sh --headless --script tests/prop_amounts_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String) -> void:
	map.index_room({"room_id": id, "server_id": str(1000 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

## How many of `kind` room `id` stands, built alone, and the room's unplaced names: [count, unplaced].
func stood(map: MapCatalogue, overlay: MapOverlay, id: String, kind: String) -> Array:
	var view := MapRoomView.new()
	root.add_child(view)
	bake_made_up(map, overlay)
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

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	var counted := func(n: int) -> Dictionary: return PiecePlacer.amount(PiecePlacer.COUNTED, n)
	var few: Dictionary = PiecePlacer.amount(PiecePlacer.FEW)
	var many: Dictionary = PiecePlacer.amount(PiecePlacer.MANY)
	var littered: Dictionary = PiecePlacer.amount(PiecePlacer.LITTERED)
	var most: float = float(PiecePlacer.layer("amounts").get("scale_most", 3.0))
	# Counted is exactly n whatever the kind's cap (none: 1) and the room; few 2 to 4; many within its row and the cap; littered
	# above any many and not capped by scatter_max; a kind that does not scatter is one piece unless counted.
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
	# A large room (a cavern over many cells) stands more than a small one, its cap raised with its floor but never past
	# scale_most times a cell's; a room of a cell or less stands as a cell, and a few stays a few.
	var grows: bool = true
	for seed: int in range(40):
		var small: int = PiecePlacer.pieces(many, 8, 1.0, seed)
		var big: int = PiecePlacer.pieces(many, 8, 6.0, seed)
		grows = grows and big > small and big <= int(round(8 * most))
		grows = grows and PiecePlacer.pieces(many, 8, 40.0, seed) <= int(round(8 * most))
		grows = grows and PiecePlacer.pieces(many, 8, 0.5, seed) == small and PiecePlacer.pieces(few, 8, 6.0, seed) <= 4
		grows = grows and PiecePlacer.pieces(littered, 8, 6.0, seed) > PiecePlacer.pieces(littered, 8, 1.0, seed)
	check(grows, "A big room's many stands more than a small room's, at most %.0f times a cell's cap" % most)
	# The layer's words on the scale: a stated number is counted whatever the word; no word is one counted.
	check(PiecePlacer.of_words("many", 12)["class"] == PiecePlacer.COUNTED and PiecePlacer.of_words("many", 12)["n"] == 12
		and PiecePlacer.of_words("", 0)["class"] == PiecePlacer.COUNTED and not PiecePlacer.of_words("", 0)["stated"]
		and PiecePlacer.of_words("one", 1)["stated"] and PiecePlacer.of_words("littered", 0)["class"] == PiecePlacer.LITTERED
		and PiecePlacer.of_words("few", 1)["class"] == PiecePlacer.FEW, "The layer's words map onto the one scale")
	check(int(PropNames.kinds()["bones"].get("scatter_max", 1)) >= int(PiecePlacer.amount_row(PiecePlacer.MANY)["least"]), "Bones may be many")
	check(int(PropNames.kinds()["statue"].get("scatter_max", 1)) <= 3, "A statue caps at a small count")
	# Copies: after their item, each its own id and place key; none for a hand's placed item.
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
	# Rooms of the props layer, outdoors and apart: bones littered, many and with no amount; three troughs counted.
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
	check(OverlaySchema.BAKED_AMOUNTS == words, "The schema's amounts are the scale's words")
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
	end_test(1 if failed else 0)
