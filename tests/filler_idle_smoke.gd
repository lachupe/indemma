# tier: fast
extends "res://tests/test_support.gd"

const MapFillerScript = preload("res://src/runtime/world/map_filler.gd")

class CountingFiller:
	extends "res://src/runtime/world/map_filler.gd"

	var looked: int = 0

	func middle_of(chunk: Vector2i) -> Vector2:
		looked += 1
		return super(chunk)

var failed: bool = false
var window: MapWindow
var filler: CountingFiller

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FOREST"]}, "exits": {}})

func shipped_regions() -> Dictionary:
	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/regions.json"))
	return (layer as Dictionary).get("regions", {}) if layer is Dictionary else {}

func frame() -> void:
	filler.refresh(window)
	filler.build_near(window, MapFillerScript.ASKED_AT_ONCE)

func frames(count: int) -> void:
	for k: int in range(count):
		frame()

func looks_of_a_frame() -> int:
	filler.looked = 0
	frame()
	return filler.looked

func stands(chunk: Vector2i) -> bool:
	return filler.chunks.has(chunk)

func settled_is_still(after: String) -> void:
	frames(12)
	filler.looked = 0
	frames(5)
	check(filler.looked == 0, "%s: a settled forest is not looked through again (%d chunks looked at in 5 frames)" % [after, filler.looked])

func run() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	overlay.data["regions"] = shipped_regions()
	for y: int in range(6):
		for x: int in range(6):
			var id: String = "%d" % (1 + x + y * 6)
			add_room(map, id, Vector3i(x, y, 0))
			overlay.set_room_entry(id, {"region": "fangorn"})
	add_room(map, "400", Vector3i(400, 0, 0))
	overlay.set_room_entry("400", {"region": "fangorn"})
	bake_made_up(map, overlay)
	window = MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	window.map_filler.set_process(false)
	filler = CountingFiller.new()
	filler.attach(window)
	filler.set_process(false)
	filler.threaded = false
	filler.detail = "normal"
	window.add_child(filler)
	frames(12)
	var near_home: Array = filler.chunks.keys()
	check(near_home.size() > 2, "The forest stands round the body (%d chunks)" % near_home.size())
	settled_is_still("At the start")

	var one: Vector2i = near_home[0]
	filler.free_chunk(one)
	frames(2)
	check(stands(one), "A chunk let go is built again")
	settled_is_still("After a chunk let go")

	var builds: int = filler.chunk_builds
	filler.grown({filler.band.cells.keys()[0]: true})
	frames(12)
	check(filler.chunk_builds > builds and filler.chunks.size() == near_home.size(), "Cells that grew are built again")
	settled_is_still("After the forest grew")

	window.current = "400"
	check(looks_of_a_frame() > 0, "A body elsewhere looks through the chunks")
	frames(12)
	check(not stands(one), "The chunks out of reach are let go")
	settled_is_still("Far from the wood")
	window.current = "1"
	frames(12)
	check(filler.chunks.size() == near_home.size(), "Back in the wood it stands again (%d of %d)" % [filler.chunks.size(), near_home.size()])

	builds = filler.chunk_builds
	filler.detail = "near"
	frames(12)
	check(filler.chunk_builds > builds, "Another detail setting builds the forest again")
	settled_is_still("After another detail setting")
	filler.detail = "normal"
	frames(12)

	window.origin += Vector3i(3, 0, 0)
	check(looks_of_a_frame() > 0, "Another origin looks through the chunks")
	settled_is_still("After another origin")

	filler.clear_chunks()
	(filler.get("_pieces") as Dictionary).clear()
	filler.threaded = true
	for round: int in range(200):
		frame()
		if not filler.building():
			break
		(filler.get("_jobs") as JobQueue).drain()
		filler.take_posed()
		await process_frame
	check(filler.chunks.size() == near_home.size(), "Posed on workers, two asked at once, every chunk still arrives (%d of %d)" % [filler.chunks.size(), near_home.size()])
	settled_is_still("Posed on workers")
	print("Filler idle smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
