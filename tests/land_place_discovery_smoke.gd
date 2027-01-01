# tier: fast
extends "res://tests/test_support.gd"

const Made = preload("res://tests/land_place_made.gd")
const HALL: StringName = &"space:hall"
const GROUND_WEST: int = 0
const GROUND_NORTH: int = 40

var failed: bool = false
var map: MapCatalogue
var policy: DiscoveryPolicy
var place: LandPlace
var home: Vector2i
var pair_index: int = -1
var mini_index: int = -1

func add_exit(from: String, direction: String, to: String) -> void:
	map.room_table.set_exit(from, direction, {"flags": ["EXIT", "DOOR", "ROAD"], "door_flags": ["HIDDEN"], "door_name": "slab", "outgoing": [to]})

func small_map(overlay: MapOverlay) -> void:
	map = MapCatalogue.new()
	var places: Dictionary = {"9": [0, 0], "10": [0, 1], "11": [0, -3]}
	for id: String in places:
		map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id, "description": "A plain chamber numbered " + id + ".",
			"map_position_enu": [places[id][0], places[id][1], 0], "fields": {"terrain": ["CAVERN"]}, "exits": {}})
	add_exit("9", "north", "10")
	add_exit("10", "south", "9")
	map.index_room({"room_id": "12", "server_id": "112", "name": "Room 12", "description": "A plain chamber numbered 12.",
		"map_position_enu": [6, 6, 0], "fields": {"terrain": ["CAVERN"]}, "exits": {}})
	add_exit("12", "east", "11")
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")

func stand_hall(shift: Vector2) -> void:
	var rect: Rect2 = place.file.miniatures[0].rect
	map.layout.frames.spaces[HALL] = {"members": ["11"], "front_fit": {"at": rect.get_center() + shift, "size": rect.size}}
	map.layout.space_grounds[HALL] = {"mg": place.file.miniatures[0].terrain}
	map.layout.version += 1

func place_settles(limit: int = 800) -> void:
	for n: int in range(limit):
		place.learn(map)
		place.step()
		if place.settled():
			return
		await process_frame
	check(false, "the place settles")

func laid() -> PackedInt32Array:
	return place.laid_subjects(home)

func shown() -> PackedInt32Array:
	var held: LandPlace.Ask = place.tiles.shown_with(home) as LandPlace.Ask
	return held.laid if held != null else PackedInt32Array()

func far_pixel(images: Array[Image], x: int, y: int) -> Color:
	return images[LandPlaceTile.FAR].get_pixel(x, y)

func check_change_while_queued() -> void:
	var before: int = place.tiles.pushed_total
	policy.configure(map, ProfileKnowledge.new().data, true)
	place.learn(map)
	place.step()
	check(not place.tiles.holds(home) and not place.tiles.busy(), "the tile waits to lose its secret way")
	policy.visit("11")
	place.learn(map)
	await place_settles()
	check_eq(laid(), PackedInt32Array([mini_index]), "the miniature is laid and the secret way is not")
	check(place.tiles.pushed_total - before >= Made.LAYERS * Made.tiles_with(place.file, LandPlaceFile.KIND_MINIATURE),
		"a tile that changes again while it waits uploads the layers of both changes (%d went up)" % (place.tiles.pushed_total - before))
	policy.configure(map, ProfileKnowledge.new().data, true)
	policy.visit("9")
	policy.learn("9", "north")
	place.learn(map)
	await place_settles()
	check_eq(shown(), PackedInt32Array([pair_index]), "the secret pair is shown again")

func check_mouth() -> void:
	var mouth: int = -1
	var rows: Array[LandPlaceFile.Patch] = place.file.patches_of(home)
	for n: int in range(rows.size()):
		mouth = n if rows[n].kind == LandPlaceFile.KIND_MOUTH else mouth
	check(mouth >= 0, "the sample's home tile holds a hidden mouth's patch")
	policy.configure(map, ProfileKnowledge.new().data, true)
	await place_settles()
	var plain: Array[Image] = place.compose(home, place.asked(home))
	check(not laid().has(mouth), "an unfound mouth is not laid")
	var before: int = place.tiles.pushed_total
	policy.visit("12")
	policy.learn("12", "east")
	place.learn(map)
	check_eq(laid(), PackedInt32Array([mouth]), "a found mouth is laid")
	await place_settles()
	check_eq(shown(), PackedInt32Array([mouth]), "the found mouth is shown")
	check_eq(place.tiles.pushed_total - before, Made.LAYERS * Made.tiles_with(place.file, LandPlaceFile.KIND_MOUTH), "a mouth uploads all the layers of its tile")
	var found: Array[Image] = place.compose(home, place.asked(home))
	check(found[LandPlaceTile.FAR].get_data() != plain[LandPlaceTile.FAR].get_data(), "a found mouth has its own colours")
	policy.configure(map, ProfileKnowledge.new().data, true)
	await place_settles()
	var taken: Array[Image] = place.compose(home, place.asked(home))
	check(Made.bytes_of(taken) == Made.bytes_of(plain), "a forgotten mouth leaves the plain pictures, byte for byte")

func run() -> void:
	var overlay := MapOverlay.new()
	small_map(overlay)
	var folder: String = ProjectSettings.globalize_path(test_path("land_place_discovery"))
	var why: String = Made.make(folder, false)
	check(why.is_empty(), "the Python writer made the sample: %s" % why)
	if not why.is_empty():
		end_test(1)
		return
	place = LandPlace.open(folder.path_join(Made.LOSSY))
	check(place != null, "the place opens")
	if place == null:
		end_test(1)
		return
	home = Made.home_of(place.file)
	var rows: Array[LandPlaceFile.Patch] = place.file.patches_of(home)
	for n: int in range(rows.size()):
		pair_index = n if rows[n].kind == LandPlaceFile.KIND_PAIR else pair_index
		mini_index = n if rows[n].kind == LandPlaceFile.KIND_MINIATURE else mini_index
	stand_hall(Vector2.ZERO)
	policy = DiscoveryPolicy.of(map)
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	policy.configure(map, knowledge.data, false)
	place.follow(Vector2(home) * float(LandPlaceFile.TILE_UNITS) + Vector2(128.0, 128.0), Vector2.ZERO)
	place.learn(map)
	check_eq(laid(), Made.all_laid(place.file, home), "Discovery off lays every patch")
	await place_settles()
	check_eq(shown(), laid(), "what is shown is what is laid")

	knowledge.record_visit(map, "9", "live")
	policy.configure(map, knowledge.data, true)
	await place_settles()
	check_eq(laid(), PackedInt32Array(), "configure() asks every subject again: with one room mapped and no secret found none is laid")
	check_eq(shown(), PackedInt32Array(), "an unfound secret and an unmapped miniature show no patch")

	var before: int = place.tiles.pushed_total
	policy.learn("9", "north")
	place.learn(map)
	check_eq(laid(), PackedInt32Array([pair_index]), "a secret found from its own side lays the pair")
	await place_settles()
	check_eq(shown(), PackedInt32Array([pair_index]), "the found pair is shown")
	check_eq(place.tiles.pushed_total - before, Made.tiles_with(place.file, LandPlaceFile.KIND_PAIR), "a change that touches only pairs uploads one layer a tile")

	policy.configure(map, ProfileKnowledge.new().data, true)
	place.learn(map)
	check_eq(laid(), PackedInt32Array(), "a new configure() forgets what was found")
	policy.learn("10", "south")
	place.learn(map)
	check_eq(laid(), PackedInt32Array([pair_index]), "a secret found from its far side lays the pair")
	await place_settles()

	before = place.tiles.pushed_total
	policy.visit("11")
	place.learn(map)
	check_eq(laid(), PackedInt32Array([pair_index, mini_index]), "a miniature is laid once a room of its space is mapped")
	await place_settles()
	check_eq(place.tiles.pushed_total - before, Made.LAYERS * Made.tiles_with(place.file, LandPlaceFile.KIND_MINIATURE), "a miniature uploads all the layers of its tile")

	policy.configure(map, ProfileKnowledge.new().data, true)
	place.learn(map)
	place.step()
	policy.visit("9")
	place.learn(map)
	policy.learn("9", "north")
	place.learn(map)
	await place_settles()
	check_eq(shown(), laid(), "a change made while a tile was being read is not lost")
	check_eq(laid(), PackedInt32Array([pair_index]), "found from the near side the secret pair is laid, the rest wait")
	await check_change_while_queued()
	await check_mouth()

	await check_lit()

	policy.visit("11")
	place.learn(map)
	check(laid().has(mini_index), "the miniature is laid again")
	stand_hall(Vector2(5.0, 5.0))
	place.learn(map)
	check(not laid().has(mini_index), "a miniature that moved is not laid")
	await place_settles()
	check(not shown().has(mini_index), "a miniature that moved is not shown")

	place.release()
	place = null
	print("Land place discovery smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_lit() -> void:
	var grounds := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	grounds.set_pixel(1, GROUND_NORTH + 1, Color8(10, 20, 30, 255))
	var before: int = place.tiles.pushed_total
	place.set_grounds(grounds, GROUND_WEST, GROUND_NORTH)
	await place_settles()
	check_eq(place.tiles.pushed_total - before, LandPlaceTile.SQUARES + 1, "a cell that becomes lit uploads the near and far tone only")
	var ask: LandPlace.Ask = place.asked(home)
	var lit: Array[Image] = place.file.composed(home, ask.laid, Made.lit_all(true))
	var dark: Array[Image] = place.file.composed(home, ask.laid, Made.lit_all(false))
	var got: Array[Image] = place.compose(home, ask)
	check(far_pixel(lit, 20, 20) != far_pixel(dark, 20, 20), "a room's colour is not the plain ground's")
	check_eq(far_pixel(got, 20, 20), far_pixel(lit, 20, 20), "the lit cell has its room's colour")
	check_eq(far_pixel(got, 52, 20), far_pixel(dark, 52, 20), "the next room in the row has none")
	check_eq(far_pixel(got, 20, 52), far_pixel(dark, 20, 52), "the next room in the column has none")
	grounds.set_pixel(3, GROUND_NORTH + 1, Color8(10, 20, 30, 255))
	before = place.tiles.pushed_total
	place.lit_changed(Rect2i(3, GROUND_NORTH + 1, 1, 1))
	await place_settles()
	check_eq(place.tiles.pushed_total - before, LandPlaceTile.SQUARES + 1, "a cell lit later uploads the tone again")
	got = place.compose(home, place.asked(home))
	check_eq(far_pixel(got, 52, 20), far_pixel(lit, 52, 20), "the cell that became lit gets its room's colour")
	check_eq(far_pixel(got, 20, 52), far_pixel(dark, 20, 52), "its neighbours in the column do not")
	place.rooms = false
	await place_settles()
	got = place.compose(home, place.asked(home))
	check_eq(far_pixel(got, 20, 20), far_pixel(dark, 20, 20), "rooms_drawn off lays the tone without rooms")
	place.rooms = true
	await place_settles()
