# tier: fast
extends "res://tests/test_support.gd"

# SavedStore, the one debounced-save discipline (ARCH.10), for one fake store: a change opens the window and a second one
# does not move it; the save is due at the time, or sooner at a quiet moment where the store asks for one; began() and
# clear() close the window; the close request and the free write what is left, once, and the close request names a
# store with nothing to write in the quit's log; QuitExit finds the store in the registry (not by has_method) and only
# those under the root it is given; the JsonFile writer lays a file out in each style, whole floats as ints in one.
#
#   ./run.sh --headless --script tests/saved_store_smoke.gd
#
# Synthetic: no map, no files but one scratch file in the test's user://, removed at the end.

class FakeStore extends Node:
	var pending: bool = false
	var wrote: int = 0
	var saver: SavedStore = null
	func _init(delay: int = 60000) -> void:
		saver = SavedStore.new(self, save_at_exit, delay)
	func change() -> void:
		pending = true
		saver.touch()
	func save_at_exit() -> bool:
		var did: bool = pending
		if did:
			wrote += 1
			pending = false
		return did
	func _notification(what: int) -> void:
		saver.notify(what, "fake store")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	# (a) The window: opened by the first change, not moved by the next.
	var store := FakeStore.new()
	check(not store.saver.waiting() and not store.saver.due(), "nothing waits before a change")
	store.change()
	var due: int = store.saver.due_ms
	check(store.saver.waiting() and due - Time.get_ticks_msec() > 59000, "a change is due its delay after it")
	store.change()
	check(store.saver.due_ms == due, "a second change in the window does not move it")
	check(not store.saver.due(false), "not due before its time")
	store.saver.due_ms = Time.get_ticks_msec()
	check(store.saver.due(false) and store.saver.due(), "due once its time has come")
	store.saver.began()
	check(not store.saver.waiting() and store.saver.saved_ms > 0, "a save beginning closes the window and notes the time")
	store.change()
	store.saver.clear()
	check(not store.saver.waiting(), "clear() closes it")
	store.saver.touch_now()
	check(store.saver.due(false), "touch_now() is due at once")
	store.saver.clear()

	# (b) The close request and the free write what is left, once.
	QuitClock.reset()
	QuitClock.start("saved_store_smoke close")
	store.change()
	store.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(store.wrote == 1 and not store.pending, "the close request writes what is left")
	store.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(store.wrote == 1 and QuitClock.steps().has("fake store: nothing to write"), "a second close request writes nothing and says so")
	store.notification(Node.NOTIFICATION_PREDELETE)
	check(store.wrote == 1, "nor does the free")
	store.change()
	check(not store.saver.notify(Node.NOTIFICATION_READY) and store.wrote == 1, "another notification asks for nothing")
	check(store.saver.notify(Node.NOTIFICATION_PREDELETE) and store.wrote == 2, "a change since is written at the free, and notify() says it wrote")
	QuitClock.reset()

	# (c) The quit without the free: the registry, for stores under the root only.
	var before: int = SavedStore.registered()
	var root := Node.new()
	var inside := FakeStore.new()
	var outside := FakeStore.new()
	root.add_child(Node.new())
	root.get_child(0).add_child(inside)
	check(SavedStore.registered() == before + 2, "each store registers itself")
	inside.change()
	outside.change()
	check(QuitExit.save_all(root) == 1, "save_all() asks the store deep in the tree, and no other")
	check(inside.wrote == 1 and outside.wrote == 0, "and only it writes")
	check(QuitExit.save_all(root) == 1 and inside.wrote == 1, "asked again it writes nothing more")
	root.free()
	outside.free()
	store.free()
	check(SavedStore.registered() == before - 1, "a freed store leaves the registry")

	# (d) JsonFile's writer: one layout per style.
	var data: Dictionary = {"b": 2.0, "a": [1.5, 3.0, {"z": 1, "y": 0.25}]}
	check(JsonFile.text(data, JsonFile.Style.SORTED) == JSON.stringify({"a": [1.5, 3, {"y": 0.25, "z": 1}], "b": 2}, " ", true) + "\n",
		"SORTED: one space of indent, sorted, whole floats as ints")
	check(JsonFile.text(data, JsonFile.Style.TAB) == JSON.stringify(data, "\t") + "\n" and JsonFile.text(data, JsonFile.Style.TAB).contains("2.0"),
		"TAB: a tab of indent, numbers as they are")
	check(JsonFile.text(data, JsonFile.Style.COMPACT) == JSON.stringify(data) + "\n" and not JsonFile.text(data, JsonFile.Style.COMPACT).contains("\t"),
		"COMPACT: one line")
	var kept_order: Dictionary = {"z": 1, "a": {"y": 2.0, "b": 1}}
	check(JsonFile.text(kept_order, JsonFile.Style.TAB_KEPT) == JSON.stringify(kept_order, "\t", false) + "\n" and JsonFile.text(kept_order, JsonFile.Style.TAB_KEPT).find("\"z\"") < JsonFile.text(kept_order, JsonFile.Style.TAB_KEPT).find("\"a\""),
		"TAB_KEPT: a tab of indent, keys in the order they are kept (heights_hand.json)")
	check(JsonFile.text(data, JsonFile.Style.TAB, false) == JSON.stringify(data, "\t") and JsonFile.text(data, JsonFile.Style.COMPACT, false) == JSON.stringify(data),
		"newline false: the same layout without the last newline, for the files written so before JsonFile")
	check(JsonFile.whole_numbers(-77.9999923706055) is float and JsonFile.whole_numbers(3.0) is int and JsonFile.whole_numbers(INF) is float,
		"whole_numbers() keeps every digit of a float that is not whole")
	var file: String = "user://saved-store-test-%d.json" % OS.get_process_id()
	check(JsonFile.write(file, data) == OK and FileAccess.get_file_as_string(file) == JsonFile.text(data) and not FileAccess.file_exists(file + ".tmp"),
		"write() writes the text beside the file and renames it into place")
	var taken: Dictionary = JsonFile.read_bytes_quiet(file)
	check((taken["data"] as Dictionary).has("a") and (taken["bytes"] as PackedByteArray) == FileAccess.get_file_as_bytes(file),
		"read_bytes_quiet() gives the bytes and what they parse to")
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	# (e) ProfileStore's fields: one pending set and one timer for every writer; the profile written as save_profile writes it.
	var profiles := ProfileStore.new(test_path("saved-store-profiles"), true)
	var mine: Dictionary = profiles.create({"name": "Fieldy"})
	var slug: String = str(mine.get("slug", ""))
	var path: String = profiles.folder(slug).path_join(ProfileStore.PROFILE_FILE)
	var bound_root := Node.new()
	get_root().add_child(bound_root)
	profiles.bind(bound_root)
	profiles.bind(bound_root)
	check(bound_root.get_child_count() == 1, "bind() twice leaves one timer")
	var first: String = FileAccess.get_file_as_string(path)
	profiles.set_field(mine, "friends", {"orc": "foe"})
	profiles.set_field(mine, "group_frames", {"Sam": "pinned"})
	check(profiles.pending() and FileAccess.get_file_as_string(path) == first and ProfileStore.get_field(mine, "friends") == {"orc": "foe"},
		"two writers' fields wait together, nothing written yet")
	check(profiles.saver().waiting(), "and one window is open")
	profiles.saver().due_ms = Time.get_ticks_msec()
	profiles.process_frame_work()
	var kept: Dictionary = ProfileStore.read_json(path)
	check(not profiles.pending() and kept.get("friends") == {"orc": "foe"} and kept.get("group_frames") == {"Sam": "pinned"}
		and not kept.has("slug"), "once due, one write holds both: %s" % [kept])
	check(profiles.set_field_now(mine, "mode", "explorer") == OK and not profiles.pending()
		and ProfileStore.read_json(path).get("mode") == "explorer", "set_field_now() writes at once")
	profiles.set_field(mine, "friends", {})
	check(profiles.save_at_exit() and not profiles.save_at_exit() and ProfileStore.read_json(path).get("friends") == {},
		"save_at_exit() writes what waits, once")
	var loose: Dictionary = {"x": 1}
	profiles.set_field(loose, "y", 2)
	check(loose == {"x": 1, "y": 2} and not profiles.pending(), "a profile without a slug is changed, not kept")
	check(profiles.set_discovery(mine, {DiscoveryOptions.DEATHTRAPS: false}) == OK and not profiles.pending()
		and ProfileStore.read_json(path).get("prefs") is Dictionary, "set_discovery() puts the options in the preferences and writes at once")
	bound_root.free()

	# (f) a LineRuleList's hit counts (the Highlight list): the same SavedStore window (five seconds), the free writes what is left, once.
	var gag_folder: String = test_path("saved-store-gags")
	DirAccess.make_dir_recursive_absolute(gag_folder)
	var gags := HighlightList.new()
	gags.folder = gag_folder
	gags.watching = false
	get_root().add_child(gags)
	gags.parse("Nothing here\n")
	check(gags.saver.delay_ms == 5000 and not gags.saver.waiting() and not gags.save_at_exit(), "a rule list with no hit waits for nothing")
	gags.hit({"text": "Nothing here"})
	gags.hit({"text": "Nothing here"})
	check(gags.saver.waiting() and not FileAccess.file_exists(gags.state_path()), "a hit opens the window and writes nothing yet")
	check(gags.save_at_exit() and not gags.saver.waiting() and JsonFile.read(gags.state_path()).get("hits", {}).get("Nothing here") == 2
		and not gags.save_at_exit(), "the free (or the quit) writes the counts, once")
	gags.free()

	print("saved_store_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
