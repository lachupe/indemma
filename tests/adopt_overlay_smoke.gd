# tier: map own
extends "res://tests/test_support.gd"

# An overlay adopted in place of the one in use (OverlayDocument.adopt_overlay(), package D6: laid out through
# LayoutPipeline.relayout() on a thread and taken up in place) draws what a fresh load of that overlay draws: the same
# layout (LayoutPipeline.fingerprint()), the same ground floor (level 0's rooms as the distant map holds them, and the
# land's base: mask, grounds, roads, offsets) and the same rooms built around the player (their places). Twice: the
# hand's Hobbiton fixture with a terrain's colour changed, over the shipped layers (another layer: the ground made
# whole again, from the table the thread made); then that file again with a room of the hand's moved (the same
# layers: the ground kept and taken up a room at a time). While it is laid out the overlay in use stays, the editor
# does not edit and a save does not write.
#
# Until 2026-10-08 the fixture was adopted as it is first and then with the terrain's colour changed, as two cases.
# Both took the same way through the code: the second file has another path than the fixture, so GroundDiff
# .overlay_rooms() answered "another stack of layers" for it as for the first and never came to its loop over the
# terrains' and the regions' colours (tests/ground_diff_smoke.gd and tests/ground_model_smoke.gd take that loop with
# a region's colour). One case now adopts the fixture with the colour changed: the layer's rooms and the colour are
# both in what is compared with the fresh load. It saved one adopt and one load of the map, a quarter of the test.
#
#   ./run.sh --headless --script tests/adopt_overlay_smoke.gd -- --map=/path/to/adra.xml [--room=4657]
#
# Map tier: without --map it says so and passes. Writes one overlay file of its own under user://, removed at the end.

const MapSource = preload("res://tests/map_source.gd")
const HAND: String = "res://data/fixtures/hobbiton_hand.json"

var failed: bool = false
var app: MapExplorer
var map_path: String = ""

func _initialize() -> void: call_deferred("run")

func argument(name: String, fallback: String) -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return fallback

func run() -> void:
	map_path = argument("map", "")
	if map_path.is_empty():
		print("  no --map: nothing adopted")
		print("Adopt overlay smoke: ok")
		end_test(0)
		return
	OS.low_processor_usage_mode_sleep_usec = 0
	# The overlay adopted: the fixture with a terrain's colour changed, in a file of the test's own.
	var whole_file: String = "user://adopt-overlay-whole-%d.json" % OS.get_process_id()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(HAND))
	check(data is Dictionary, "the fixture reads")
	if not data is Dictionary:
		finish(whole_file)
		return
	var terrain: Dictionary = (data as Dictionary).get("terrain", {})
	terrain["FIELD"] = {"ground_color": "8a7f4a"}
	(data as Dictionary)["terrain"] = terrain
	var file := FileAccess.open(whole_file, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.initial_reference = "local:" + argument("room", "4657")
	if not await load_fresh(MapSource.OVERLAY, "the shipped layers"):
		finish(whole_file)
		return
	await compare(whole_file, "the hand's Hobbiton with a terrain's colour changed (another layer: ground made whole)", true)
	# The same file with a room of the hand's moved: the same layers, so the ground is kept and taken up a room at a time.
	var rooms: Dictionary = (data as Dictionary)["rooms"]
	var moved: Dictionary = rooms["mume:11173232"]
	moved["position"]["at"] = [158.0, -64.0, 0.0]
	file = FileAccess.open(whole_file, FileAccess.WRITE)
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	# Noted as the game's own, as load_overlay() notes the file it takes up: else the watch takes the write for a change
	# on disk and reloads it after the adopt.
	app.document.note_overlay_on_disk()
	await compare(whole_file, "a room moved in the same file (ground kept)", false)
	finish(whole_file)

func finish(whole_file: String) -> void:
	if FileAccess.file_exists(whole_file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(whole_file))
	print("Adopt overlay smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## The map loaded afresh with `overlay` over the shipped layers, as the game loads it, and settled.
func load_fresh(overlay: String, what: String) -> bool:
	app.startup_watch.begin_load(map_path, overlay)
	if not await await_until(func() -> bool: return not app.loading, 600.0, "the load of " + what):
		return false
	check(app.catalogue != null and app.catalogue.rooms.size() > 2000, "the map loads with %s" % what)
	await settle_scene()
	return app.catalogue != null

## Everything the window and the land were making brought to its end.
func settle_scene() -> void:
	for i: int in range(4):
		await process_frame
	# By the clock: headless frames are short, and the thread laying the map out takes seconds.
	await await_until(func() -> bool: return not (app.document.busy() or app.window.horizon.building
		or app.window.horizon.making_any() or not app.window.drawn_whole() or not app.window.retiring.is_empty()),
		300.0, "the window and the land settled")
	app.world_terrain.settle_ground()
	for i: int in range(2):
		await process_frame

## `path` adopted in place of the overlay in use, against the same loaded afresh.
func compare(path: String, what: String, whole: bool) -> void:
	var candidate := MapOverlay.new()
	candidate.seeding = RoomSeeding.seeded_items
	check(OverlayIO.load_files(candidate, OverlayIO.stack(path), app.catalogue), "%s: the overlay reads %s" % [what, candidate.error])
	var before: MapOverlay = app.overlay
	var layout_before: MapLayout = app.catalogue.layout
	var grounds_before: int = int(app.world_terrain.stats.get("relayout_grounds", 0))
	var answer: Dictionary = {}
	var started: int = Time.get_ticks_usec()
	app.document.adopt_overlay(candidate, func(done: bool, stale: Dictionary) -> void:
		answer["done"] = done
		answer["stale"] = stale)
	var request_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	print("  %s: adopt_overlay() returned in %.1f ms" % [what, request_ms])
	check(app.document.busy() and app.overlay == before and app.catalogue.layout == layout_before,
		"%s: laid out on a thread, the overlay and layout in use kept meanwhile" % what)
	check(not app.editor.ready_to_edit() and not app.document.save_overlay("user://adopt-overlay-never.json")
		and not FileAccess.file_exists("user://adopt-overlay-never.json"), "%s: meanwhile the editor does not edit and a save does not write" % what)
	await settle_scene()
	check(bool(answer.get("done", false)) and app.overlay == candidate and app.window.overlay == candidate
		and app.hud.minimap.source.overlay == candidate and app.catalogue.layout != layout_before,
		"%s: taken up, the caller told, the window and the minimap drawing it (told %s, overlay %s, window %s, minimap %s, layout new %s)" % [
			what, answer.get("done", "nothing"), app.overlay == candidate, app.window.overlay == candidate,
			app.hud.minimap.source.overlay == candidate, app.catalogue.layout != layout_before])
	var tables: int = int(app.world_terrain.stats.get("relayout_grounds", 0)) - grounds_before
	check(tables == (1 if whole else 0), "%s: the ground %s (relayout tables taken up: %d)" % [what,
		"made whole from the thread's table" if whole else "kept, taken up a room at a time", tables])
	var adopted: Dictionary = state()
	# The fresh load starts in the room the adopt left the player in (a load reads its start room once).
	app.initial_reference = "local:" + app.body_view.current
	if not await load_fresh(path, what):
		return
	var fresh: Dictionary = state()
	for key: String in fresh:
		check(adopted[key] == fresh[key], "%s: the %s adopted is a fresh load's (%s, adopted %s)" % [what, key, str(fresh[key]).left(12), str(adopted[key]).left(12)])

## What is drawn now, part by part, as digests.
func state() -> Dictionary:
	var catalogue: MapCatalogue = app.catalogue
	var laid := LayoutPipeline.LayoutResult.new()
	laid.catalogue = catalogue
	laid.overlay = app.overlay
	laid.layout = catalogue.layout
	var terrain: Node3D = app.world_terrain
	return {"layout": LayoutPipeline.fingerprint(laid), "level 0": level_digest(app.window.horizon.kept_level(0)),
		"land's mask": md5(terrain.takeup.base.mask), "land's grounds": md5(terrain.takeup.base.grounds),
		"land's roads": md5(terrain.takeup.base.roads), "land's offsets": md5(terrain.takeup.base.offsets),
		"rooms built": views_digest(), "current room": app.body_view.current, "sky": app.lighting.sky}

## Level 0 as the distant map holds it, room by room whatever slot each stands in: its pose, colour, roads, fog.
func level_digest(record: Dictionary) -> String:
	if not record.has("indices"):
		return "none"
	var indices: Dictionary = record["indices"]
	var poses: Array = record["transforms"]
	var colours: PackedColorArray = record["colours"]
	var roads: PackedColorArray = record["roads"]
	var fogged: Dictionary = record.get("fogged", {})
	var ids: Array = indices.keys()
	ids.sort()
	var rows: PackedStringArray = []
	for id: Variant in ids:
		var slot: int = indices[id]
		var pose: Transform3D = poses[slot]
		rows.append("%s|%.3v|%.3v|%s|%s|%s" % [id, pose.origin, pose.basis.get_scale(), colours[slot].to_html(),
			roads[slot].to_html(), fogged.has(id)])
	return "\n".join(rows).md5_text()

## The rooms built around the player, and where each stands.
func views_digest() -> String:
	var ids: Array = app.window.views.keys()
	ids.sort()
	var rows: PackedStringArray = []
	for id: Variant in ids:
		var view: Node3D = app.window.views[id]
		rows.append("%s|%.3v|%s" % [id, view.global_position, view.get_child_count()])
	return "%d|%s" % [ids.size(), "\n".join(rows).md5_text()]

static func md5(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_MD5)
	context.update(bytes)
	return context.finish().hex_encode()
