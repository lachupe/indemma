# tier: fast
extends "res://tests/test_support.gd"

class Heap extends RefCounted:
	var supported: bool = true
	var trims: int = 0

	func is_supported() -> bool:
		return supported

	func trim() -> bool:
		trims += 1
		return true

var failed: bool = false
var folder: String = "user://heap-return-smoke-%d" % OS.get_process_id()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	check_once_at_the_end_of_loading()
	check_in_play()
	await check_the_game_waits_for_the_fight()
	check_without_the_class()
	check_this_library()
	print("heap_return_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

func watch_with(heap: Heap, name: String) -> StartupWatch:
	var watch := StartupWatch.new(null)
	watch.startup = StartupMonitor.new()
	watch.startup.log_path = folder.path_join(name + ".jsonl")
	watch.heap_return.opener = func() -> Variant: return heap
	var reads: Array[int] = [9000, 6000]
	watch.heap_return.memory_reader = func() -> Dictionary: return {"rss_mb": reads.pop_front(), "swap_mb": 0}
	watch.startup.start_run("made-up.xml")
	return watch

func finish_stages(watch: StartupWatch) -> void:
	for stage: Dictionary in StartupMonitor.STAGES:
		watch.startup.skip(stage["id"], "test")

func settled_row(watch: StartupWatch) -> Dictionary:
	return row_of(watch, "settled")

func row_of(watch: StartupWatch, stage: String) -> Dictionary:
	IoQueue.flush_shared()
	var row: Dictionary = {}
	for line: String in FileAccess.get_file_as_string(watch.startup.log_path).split("\n", false):
		var parsed: Dictionary = JSON.parse_string(line)
		if parsed.get("stage") == stage:
			row = parsed
	return row

func check_once_at_the_end_of_loading() -> void:
	var heap := Heap.new()
	var watch: StartupWatch = watch_with(heap, "once")
	watch.settle_when_done()
	check(heap.trims == 0 and not watch.startup.is_settled(), "nothing is given back while Loading has steps left")
	finish_stages(watch)
	watch.settle_when_done()
	check(heap.trims == 1 and watch.startup.is_settled(), "given back once, as the start settles: %d" % heap.trims)
	var told: Dictionary = TypedRead.dict(settled_row(watch), "heap_return")
	check(told.get("state") == "done" and TypedRead.int_of(told, "rss_before_mb", -1) == 9000
		and TypedRead.int_of(told, "rss_after_mb", -1) == 6000 and TypedRead.num(told, "ms", -1.0) >= 0.0,
		"the start's record holds rss before, rss after and the time taken: %s" % str(told))
	watch.startup.start_run("another.xml")
	finish_stages(watch)
	watch.settle_when_done()
	check(heap.trims == 1, "a second load gives nothing back: %d" % heap.trims)

func check_in_play() -> void:
	var heap := Heap.new()
	var watch: StartupWatch = watch_with(heap, "play")
	watch.note_session({"game": "playing"})
	finish_stages(watch)
	watch.settle_when_done()
	check(heap.trims == 1 and watch.startup.is_settled(), "a character already in the game gets the memory back too: %d" % heap.trims)

func check_the_game_waits_for_the_fight() -> void:
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	var heap := Heap.new()
	var watch: StartupWatch = app.startup_watch
	watch.heap_return.opener = func() -> Variant: return heap
	watch.startup.log_path = folder.path_join("fight.jsonl")
	link.feed([ProtocolFrames.char_vitals({"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"})])
	await settle()
	watch.startup.start_run("made-up.xml")
	watch.startup.begin("view")
	watch.startup.end("view")
	for stage: Dictionary in StartupMonitor.STAGES:
		if stage["id"] != "view":
			watch.startup.skip(stage["id"], "test")
	await settle(5)
	check(watch.startup.is_settled() and heap.trims == 0, "the start settles in a fight and nothing is given back: %d" % heap.trims)
	check(TypedRead.dict(settled_row(watch), "heap_return").get("state") == "waits for the fight", "the record says it waits")
	link.feed([ProtocolFrames.char_vitals({"opponent": "", "opponent-hits": "", "position": "standing"})])
	await settle(5)
	check(heap.trims == 1, "given back once the fight is over, and only once: %d" % heap.trims)
	var late: Dictionary = TypedRead.dict(row_of(watch, "heap_return"), "heap_return")
	check(late.get("state") == "done", "the late return has its own record: %s" % str(late))
	app.queue_free()
	await settle()

func check_without_the_class() -> void:
	var watch: StartupWatch = watch_with(Heap.new(), "missing")
	watch.heap_return.opener = func() -> Variant: return "an older library"
	finish_stages(watch)
	watch.settle_when_done()
	var told: Dictionary = TypedRead.dict(settled_row(watch), "heap_return")
	check(watch.startup.is_settled() and told.get("state") == "missing" and told.get("why") == "an older library",
		"a library without the class settles as before and the record says so: %s" % str(told))
	var heap := Heap.new()
	heap.supported = false
	watch = watch_with(heap, "unsupported")
	finish_stages(watch)
	watch.settle_when_done()
	check(heap.trims == 0 and TypedRead.dict(settled_row(watch), "heap_return").get("state") == "not supported",
		"where the system has no trim nothing is called")

func check_this_library() -> void:
	var real := HeapReturn.new()
	var told: Dictionary = TypedRead.dict(real.give_back(false), "heap_return")
	print("heap_return_smoke: this library: ", told)
	if ClassDB.class_exists(&"HeapTrim"):
		var glibc: bool = OS.get_name() == "Linux"
		check(told.get("state") == ("done" if glibc else "not supported"), "the built class answers: %s" % str(told))
	else:
		check(told.get("state") == "missing", "without the built class the call is harmless: %s" % str(told))
