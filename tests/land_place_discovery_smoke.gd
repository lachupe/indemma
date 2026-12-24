# tier: map
extends "res://tests/test_support.gd"

const Made = preload("res://tests/land_place_made.gd")
const HUT: StringName = &"space:hut"
const HOME := Vector2i(0, 0)

var failed: bool = false
var map: MapCatalogue
var policy: DiscoveryPolicy
var place: LandPlace

func add_exit(from: String, direction: String, to: String, hidden: bool) -> void:
	map.rooms[from]["exits"][direction] = {"flags": ["EXIT", "DOOR", "ROAD"] if hidden else ["EXIT"], "door_flags": ["HIDDEN"] if hidden else [],
		"door_name": "slab" if hidden else "", "outgoing": [to]}

func small_map(overlay: MapOverlay) -> void:
	map = MapCatalogue.new()
	var places: Dictionary = {"1": [0, 0], "2": [1, 0], "3": [2, 0], "4": [3, 0], "6": [0, -3]}
	for id: String in places:
		map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id, "description": "A plain chamber numbered " + id + ".",
			"map_position_enu": [places[id][0], places[id][1], 0], "fields": {"terrain": ["CAVERN"]}, "exits": {}})
	for step: Array in [["1", "east", "2"], ["2", "west", "1"], ["3", "east", "4"], ["4", "west", "3"]]:
		add_exit(step[0], step[1], step[2], false)
	add_exit("2", "east", "3", true)
	add_exit("3", "west", "2", true)
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	stand_hut(Vector2(4.0, 4.0))

func stand_hut(at: Vector2) -> void:
	map.layout.frames.spaces[HUT] = {"members": ["6"], "front_fit": {"at": at, "size": Vector2(2.0, 2.0)}}
	map.layout.space_grounds[HUT] = {"mg": "FIELD"}
	map.layout.version += 1

func write_file(folder: String) -> void:
	var words: Dictionary = {
		"miniatures": [{"rect": [3.0, 3.0, 2.0, 2.0], "space": str(HUT), "terrain": "FIELD"}],
		"pairs": [
			{"a": "2", "b": "3", "exits": [["2", "east", 1], ["3", "west", 1]]},
			{"a": "3", "b": "4", "exits": [["3", "east", 0], ["4", "west", 0]]},
		],
	}
	var patches: Array = [
		Made.pair_patch(0, Rect2i(10, 12, 3, 2), [200, 100, 50, 77], [131, 120, 64, 255], 1),
		Made.pair_patch(1, Rect2i(30, 12, 3, 2), [180, 90, 40, 20], [131, 120, 64, 255], 1),
		Made.miniature_patch(0, Rect2i(50, 50, 2, 2), 99, 98, 97, 96, 1),
	]
	check_eq(Made.write(folder.path_join(LandPlaceFile.NAME), words, {HOME: patches}), OK, "the made-up file is written")

func settle(limit: int = 600) -> void:
	for n: int in range(limit):
		place.learn(map)
		place.step()
		if place.settled():
			return
		await process_frame
	check(false, "the place settles")

func laid() -> PackedInt32Array:
	return place.laid_subjects(HOME)

func shown() -> PackedInt32Array:
	var held: Variant = place.tiles.shown_with(HOME)
	var list := PackedInt32Array()
	if held is PackedInt32Array:
		list = held
	return list

func run() -> void:
	var overlay := MapOverlay.new()
	small_map(overlay)
	var folder: String = ProjectSettings.globalize_path(test_path("land_place_discovery"))
	DirAccess.make_dir_recursive_absolute(folder)
	write_file(folder)
	place = LandPlace.open(folder)
	check(place != null, "the place opens")
	if place == null:
		end_test(1)
		return
	policy = DiscoveryPolicy.of(map)
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	policy.configure(map, knowledge.data, false)
	place.follow(Vector2(128.0, 128.0), Vector2.ZERO)
	place.learn(map)
	check_eq(laid(), PackedInt32Array([0, 1, 2]), "Discovery off lays every patch")
	await settle()
	check_eq(shown(), PackedInt32Array([0, 1, 2]), "what is shown is what is laid")

	knowledge.record_visit(map, "1", "live")
	policy.configure(map, knowledge.data, true)
	await settle()
	check_eq(laid(), PackedInt32Array(), "configure() asks every subject again: with one room mapped and no secret found none is laid")
	check_eq(shown(), PackedInt32Array(), "an unfound secret and unmapped rooms show no patch")

	var before: int = place.tiles.pushed_total
	policy.visit("4")
	place.learn(map)
	check_eq(laid(), PackedInt32Array([1]), "a plain exit lays its pair once its room is mapped")
	await settle()
	check_eq(shown(), PackedInt32Array([1]), "the plain pair is shown")
	check_eq(place.tiles.pushed_total - before, 1, "a change that touches only pairs uploads one layer")

	policy.learn("3", "west")
	place.learn(map)
	check_eq(laid(), PackedInt32Array([0, 1]), "a secret found from its far side lays the pair")
	await settle()
	check_eq(shown(), PackedInt32Array([0, 1]), "the found pair is shown")

	before = place.tiles.pushed_total
	policy.visit("6")
	place.learn(map)
	check_eq(laid(), PackedInt32Array([0, 1, 2]), "a miniature is laid once a room of its space is mapped")
	await settle()
	check_eq(place.tiles.pushed_total - before, Made.LAYERS, "a miniature uploads all the layers of its tile")

	policy.configure(map, ProfileKnowledge.new().data, true)
	place.learn(map)
	place.step()
	policy.visit("1")
	place.learn(map)
	policy.learn("2", "east")
	place.learn(map)
	await settle()
	check_eq(shown(), laid(), "a change made while a tile was being read is not lost")
	check_eq(laid(), PackedInt32Array([0]), "found from the near side the secret pair is laid, the rest wait")

	stand_hut(Vector2(9.0, 9.0))
	policy.visit("6")
	place.learn(map)
	check(not laid().has(2), "a miniature that moved is not laid")
	await settle()
	check(not shown().has(2), "a miniature that moved is not shown")

	place.release()
	print("Land place discovery smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
