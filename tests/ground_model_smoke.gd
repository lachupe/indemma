# tier: map
extends "res://tests/test_support.gd"

# The land's ground of level 0 kept in memory (docs/current/world-streaming.md, "Level 0 residency"; WorldTerrain
# .build_mask_base(), keep_base(), add_discoveries()): "the zero level ... should be always kept in memory" (the user,
# 2026-09-30).
#
#   ./run.sh --headless --script tests/ground_model_smoke.gd -- --map=/path/to/arda.xml [--seed=7] [--visits=400]
#
# The frozen digests (step 8, frozen()) are held on a fixed test map by tests/ground_model_fixture_smoke.gd (fast tier),
# which runs frozen() and paths_turned_on() there; on the map given here they are a report, printed and never failed on.
# --refreeze-ok (or INDEMMA_GROUND_REFREEZE=1) is the fixture's: a session changing its input on purpose.
#
# On the map given, from 1378, a room of the world on the ground: steps up and down a storey (1378, 1379) and into and out of an instance
# (Dim Cave, 116702 and 117184) leave the mask's base as it was, byte for byte, and work none of it out again. Then with
# Discovery mode on and a random half of the ground floor's rooms known, a few hundred random rooms entered -- rooms of
# level 0, the rooms spaces are entered from, entrances, rooms of spaces -- and secret doors found, taken in one or a few
# at a time as the game takes them (update_mask()), without working the base out again; the base, the grounds, the roads
# and the offsets are then the same bytes (md5) as the base worked out afresh from nothing, and so they are after the
# profile's knowledge is read again with more rooms known (reconcile()). Switching the mode off works it out once.
# Step 3 (sight()): the view turned into the character's eyes and back, in Discovery mode, beside rooms not entered, hands
# the land its mask no more; the rooms seen come apart (update_sight()), and what the land sees is the same bytes (md5)
# as the mask they were laid into before.
# Step 4 (check_resident()): the textures the land draws level 0 by are kept, each an Image made once. After the
# discoveries taken in one at a time -- the mask's mipmaps worked out on a worker over the tiles changed and taken up
# (WorldTerrain.request_mipmaps(), take_mipmaps()), the grounds, roads and offsets written in by the texel -- the mask's
# image holds the very bytes (md5) Image.generate_mipmaps() makes of the base, its grounds', roads' and offsets' images
# the base's bytes, and both are those of the base worked out afresh. No Image or texture is made for an update.
# Step 5 (layout_edits()): rounds of edits to the overlay as the editor makes them -- rooms moved, resized,
# coloured, their road style changed, a room taken off level 0 and put back, the anchor of a space moved -- each laid
# out again (LayoutPipeline.relayout(), commit()), told by GroundDiff.changed_level0() and taken up a room at a time
# (WorldTerrain.adopt_layout(), MapHorizon.adopt_layout()) without making level 0 or the base again: the level-0 record
# is then, room by room, the one made afresh (md5), its batch draws it (checked only with a renderer that keeps the
# batch's instances: headless it is skipped, and said so), rooms_on() is the map's order, and the base's
# mask, grounds, roads and offsets are the bytes of a base worked out afresh, with Discovery mode off and on. A region's
# colour changed, and a layer of the overlay added, make the whole level again, as before, to the same bytes. The
# times of the incremental take-up for 1, 10 and 100 rooms, and of a whole build, are printed.
# Step 6: the roads' offsets come with the load (LayoutResult.ground, WorldTerrain.take_ground()) and are carried across
# the layouts taken up a room at a time; the whole build at the end, with the ground's input, works none out itself and
# makes the same bytes as one working them all out on the main thread (tests/road_facts_smoke.gd checks every room).
# Step 8 (frozen()): the whole pass is one now (GroundRaster.build()), so the base after the load (a worker's) and the
# one worked out afresh on the main thread with Discovery mode off have their md5s printed (FROZEN on the fixture).
# The trodden paths (paths_turned_on(); docs/current/ground-and-ways.md, "Trodden paths", package P3): since the path rules' switch
# (2026-10-03) MapLayout.paths_drawn is on by default, so the base after the load is FROZEN_PATHS's (on the fixture). Then
# the paths are turned off and the base worked out again, FROZEN's (the land without paths); turned on again, the
# mask is the same bytes, the grounds, roads and offsets differ only in cells marked GroundRaster.PATH_MARK (no room, a
# path), and the base is the load's bytes again. The rest of the run (Discovery, the sight, the editor's steps, the
# layout's edits) goes on with the paths on, so that every "incremental == whole" check covers them; every layout is
# made with them on and lay_out_again() carries the flag. --paths=off turns them off after the load (the base then
# worked out on the main thread, FROZEN's) and keeps them off.

const MapSource = preload("res://tests/map_source.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
## The window's reach in this test (MapWindow.radius, 8 in the game): see run(). 5 until 2026-10-08.
const WINDOW_RADIUS: int = 3
## And in sight(), where the window must reach as far as the eyes see (MapWindow.EYES_REACH): the rooms seen from the
## eyes are those the window builds, so a smaller one there would see fewer.
const SIGHT_RADIUS: int = MapWindow.EYES_REACH

var failed: bool = false
## --refreeze-ok (or INDEMMA_GROUND_REFREEZE=1): the input is changed on purpose, so a differing input is a warning.
var refreeze_ok: bool = OS.get_cmdline_user_args().has("--refreeze-ok") or OS.get_environment("INDEMMA_GROUND_REFREEZE") == "1"
var app: Node3D

func _initialize() -> void: call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks_run += 1
	if not ok:
		failed = true
		push_error(message)

func argument(name: String, fallback: String) -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return fallback

## Frames until the window and the distant map have nothing left to make: a few for what follows a step, then what the
## window's frames would stream in done at once (MapWindow.settle_now()), and frames again for anything left.
func settle(frames: int = 4) -> void:
	for i: int in range(frames):
		await process_frame
	app.window.settle_now()
	await process_frame
	await await_frames_until(func() -> bool: return not (app.window.horizon.building or app.window.horizon.making_any() or not app.window.drawn_whole()))

static func md5(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_MD5)
	context.update(bytes)
	return context.finish().hex_encode()

## The base's bytes as they stand: the mask, the grounds, the roads, the offsets, the footprints' cells and how many
## texels are marked.
func snapshot(terrain: Node3D) -> Dictionary:
	var spaces: Array = (terrain.takeup.base.space_cells as Dictionary).keys()
	spaces.sort()
	var cells: Array = []
	for space: Variant in spaces:
		cells.append([str(space), terrain.takeup.base.space_cells[space]])
	return {"mask": md5(terrain.takeup.base.mask), "grounds": md5(terrain.takeup.base.grounds), "roads": md5(terrain.takeup.base.roads),
		"offsets": md5(terrain.takeup.base.offsets), "spaces": str(cells).md5_text(), "texels": terrain.takeup.mask_texels,
		"bytes": {"mask": terrain.takeup.base.mask.duplicate(), "grounds": terrain.takeup.base.grounds.duplicate(),
			"roads": terrain.takeup.base.roads.duplicate(), "offsets": terrain.takeup.base.offsets.duplicate()}}

## Where two snapshots differ, for the message: the parts, and the first few bytes of each that differ.
func differences(kept: Dictionary, fresh: Dictionary) -> String:
	var said: PackedStringArray = []
	for part: String in ["mask", "grounds", "roads", "offsets", "spaces", "texels"]:
		if kept[part] == fresh[part]:
			continue
		var line: String = part
		if (kept["bytes"] as Dictionary).has(part):
			var a: PackedByteArray = kept["bytes"][part]
			var b: PackedByteArray = fresh["bytes"][part]
			var wrong: PackedStringArray = []
			var total: int = 0
			for index: int in range(mini(a.size(), b.size())):
				if a[index] != b[index]:
					total += 1
					if wrong.size() < 6:
						wrong.append("%d: %d, fresh %d" % [index, a[index], b[index]])
			line += " (%d bytes differ: %s)" % [total, ", ".join(wrong)]
		else:
			line += " (%s, fresh %s)" % [kept[part], fresh[part]]
		said.append(line)
	return "; ".join(said)

## The base worked out afresh from nothing -- no offsets kept either -- compared with the one kept, and so the textures
## handed to the land (check_resident()).
func compare_fresh(terrain: Node3D, what: String) -> void:
	var kept: Dictionary = snapshot(terrain)
	var kept_chain: String = check_resident(terrain, what)
	terrain.ways._offsets_known.clear()
	terrain.ways._sensitive.clear()
	terrain.ways._offsets_key = ""
	terrain.build_mask_base(app.catalogue, app.window, true)
	var fresh: Dictionary = snapshot(terrain)
	var fresh_chain: String = check_resident(terrain, what + ", afresh")
	check(kept_chain == fresh_chain, "%s: the mask's chain kept is the chain of the base worked out afresh: %s, fresh %s" % [
		what, kept_chain.left(8), fresh_chain.left(8)])
	var same: bool = true
	for part: String in ["mask", "grounds", "roads", "offsets", "spaces", "texels"]:
		same = same and kept[part] == fresh[part]
	check(same, "%s: the base kept is the base worked out afresh: %s" % [what, differences(kept, fresh)])
	print("Ground model: %s, %d texels marked, mask %s (chain %s), grounds %s, roads %s, offsets %s%s" % [what, kept["texels"],
		kept["mask"].left(8), kept_chain.left(8), kept["grounds"].left(8), kept["roads"].left(8), kept["offsets"].left(8),
		"" if same else " -- DIFFERS"])

## Step 8: the base's bytes for one input, frozen. The whole pass has one implementation (GroundRaster.build(), which
## the worker's job and the main thread's fallback both run), so "worker == main" compares it with itself; what holds
## the pass to what it made before are the md5s of the mask, the grounds, the roads and the offsets for one input,
## whose md5 is the reference's "input" (input_digest(): the level's table, the surface's box, the footprints, the
## load's offsets, the paths' rows where they are painted).
##
## Since 2026-10-04 (the user: "Yes, fixture") the digests are frozen on a fixed test map, no longer on adra.xml with
## the shipped layers, which every data landing moved: tests/ground_model_fixture_smoke.gd (fast tier) holds the pass
## to its FROZEN and FROZEN_PATHS on tests/fixtures/ground_map.xml, with tests/fixtures/ground_map.json as its only
## layer and a made-up land, so that only a change of the ground's code moves them. On the map given here frozen() is
## a report: it prints the input's and the base's digests and never fails on them (`strict` off, reference() empty).
## The values frozen on adra.xml until then, and their history, are in this file's history.
##
## The fixture test sets `strict` and gives its references: there a differing input fails and says so, with the values
## to freeze again (after checking that nothing but the input changed); --refreeze-ok (or INDEMMA_GROUND_REFREEZE=1)
## makes that a warning.
var strict: bool = false

## The frozen digests with the paths painted (`paths_on`) or not: none on the live map (a report); the fixture test's own.
func reference(_paths_on: bool) -> Dictionary:
	return {}

## What the base of level 0 is worked out from just now (WorldTerrain.base_input()), as one md5.
func input_digest(terrain: Node3D, catalogue: MapCatalogue) -> String:
	var table: GroundModel.GroundTable = app.window.horizon.ground_table(catalogue)
	if table == null:
		return ""
	var input: GroundRaster.BaseInput = terrain.takeup.base_input(catalogue, table)
	var feet: Array = []
	for foot: Dictionary in input.feet:
		feet.append([str(foot["space"]), foot["cells"], foot["rects"], foot["blend"], foot["drawn"], foot["paint"],
			foot["colour"], foot["kind"], foot.get("roads", {})])
	var roads: Array = []
	if input.ground != null:
		for id: String in input.ground.offsets:
			roads.append([id, input.ground.offsets[id], input.ground.cells.get(id)])
	var parts: Array = [table.ids, table.rects, table.colours, table.kinds, table.roads, table.secret,
		table.secret_sides, table.ranks, table.rank_count, input.west, input.north, input.width, input.height,
		input.enabled, feet, roads]
	# The paths, where they are painted: with them off the digest is FROZEN's input.
	if input.paths_on:
		var paths: Array = []
		for row: GroundModel.PathRow in input.paths:
			paths.append([row.from, row.to, row.doors, row.cells, row.roads, row.offsets])
		parts.append(paths)
	return md5(var_to_bytes(parts))

## The base kept against the frozen bytes (reference()), where it stands for the frozen input; on the live map (not
## `strict`) its digests printed, a report.
func frozen(terrain: Node3D, catalogue: MapCatalogue, what: String) -> void:
	var digest: String = input_digest(terrain, catalogue)
	var now: Dictionary = snapshot(terrain)
	var named: String = "FROZEN_PATHS" if catalogue.layout.paths_drawn else "FROZEN"
	var values: String = "const %s: Dictionary = {\n\t\"input\": \"%s\",\n\t\"mask\": \"%s\",\n\t\"grounds\": \"%s\",\n\t\"roads\": \"%s\",\n\t\"offsets\": \"%s\",\n}" % [
		named, digest, now["mask"], now["grounds"], now["roads"], now["offsets"]]
	if not strict:
		print("Ground model: %s: the digests, a report (frozen on the fixture, tests/ground_model_fixture_smoke.gd): input %s, mask %s, grounds %s, roads %s, offsets %s (%s; %d texels marked)" % [
			what, digest.left(8), str(now["mask"]).left(8), str(now["grounds"]).left(8), str(now["roads"]).left(8),
			str(now["offsets"]).left(8), named, int(now["texels"])])
		return
	var reference: Dictionary = reference(catalogue.layout.paths_drawn)
	if digest != str(reference.get("input", "")):
		var how: String = ("the frozen digests stand for another input (frozen %s, now %s) and so compare nothing. The fixture's input "
			+ "changes only with tests/fixtures/ground_map.* or the code that lays it out and makes the ground's table; the session "
			+ "changing it on purpose freezes again, after confirming that the change is intended: paste these into "
			+ "tests/ground_model_fixture_smoke.gd and say old and new input hashes in the CHANGELOG. Now:\n%s") % [
			str(reference.get("input", "")), digest, values]
		if refreeze_ok:
			push_warning("Ground model: %s: %s (--refreeze-ok: NOT failing, nothing compared)" % [what, how])
			print("Ground model: %s: WARNING %s" % [what, how])
		else:
			check(false, "%s: %s (a session knowingly changing the input passes --refreeze-ok or INDEMMA_GROUND_REFREEZE=1)" % [what, how])
		return
	var differing: PackedStringArray = []
	for part: String in ["mask", "grounds", "roads", "offsets"]:
		if now[part] != reference[part]:
			differing.append("%s %s, frozen %s" % [part, now[part], reference[part]])
	check(differing.is_empty(), "%s: the base is the frozen bytes for its input: %s; now:\n%s" % [what, "; ".join(differing), values])
	print("Ground model: %s: the base is the frozen bytes for its input %s (mask %s, grounds %s, roads %s, offsets %s)" % [
		what, digest.left(8), str(now["mask"]).left(8), str(now["grounds"]).left(8), str(now["roads"]).left(8),
		str(now["offsets"]).left(8)])

## The textures the land draws level 0 by, with everything waiting brought to its end (WorldTerrain.settle_ground()): the
## mask's image is the base with Image.generate_mipmaps()'s chain over it, byte for byte, and at the offsets that lays
## its levels at; the grounds', roads' and offsets' images are their bytes. Returns the chain's md5.
func check_resident(terrain: Node3D, what: String) -> String:
	terrain.settle_ground()
	var surface: Variant = terrain.surface
	var width: int = surface.width * WorldTerrainScript.MASK_TEXELS
	var height: int = surface.height * WorldTerrainScript.MASK_TEXELS
	var image: Image = terrain.textures._mask_image
	check(image != null and terrain.takeup._mask_ready and image.get_width() == width and image.has_mipmaps(),
		"%s: the mask's image is kept, with its mipmaps" % what)
	if image == null:
		return ""
	var fresh := Image.create_from_data(width, height, false, Image.FORMAT_R8, terrain.takeup.base.mask)
	fresh.generate_mipmaps()
	var chain: String = md5(image.get_data())
	var levels_right: bool = true
	var sizes: Array[Vector2i] = GroundRaster.mip_sizes(width, height)
	var offset: int = 0
	for level: int in range(sizes.size()):
		levels_right = levels_right and fresh.get_mipmap_offset(level) == offset
		offset += sizes[level].x * sizes[level].y
	check(levels_right and sizes.size() == fresh.get_mipmap_count() + 1 and offset == fresh.get_data().size(),
		"%s: the levels the job works out lie where generate_mipmaps() lays them (%d levels)" % [what, sizes.size()])
	check(chain == md5(fresh.get_data()), "%s: the mask's image is the base and its mipmaps: %s, generate_mipmaps() %s%s" % [
		what, chain.left(8), md5(fresh.get_data()).left(8), chain_differences(image.get_data(), fresh.get_data(), sizes)])
	var parts: Array[PackedByteArray] = [terrain.takeup.base.grounds, terrain.takeup.base.roads, terrain.takeup.base.offsets]
	for which: int in range(3):
		var kept: Image = terrain.textures._images[which]
		check(kept != null and md5(kept.get_data()) == md5(parts[which]), "%s: the image kept of %s is its bytes" % [
			what, ["the grounds", "the roads", "the offsets"][which]])
	return chain

## Where two chains of mipmaps differ, for the message: the levels and how many texels of each.
func chain_differences(a: PackedByteArray, b: PackedByteArray, sizes: Array[Vector2i]) -> String:
	if a == b:
		return ""
	var said: PackedStringArray = []
	var offset: int = 0
	for level: int in range(sizes.size()):
		var count: int = sizes[level].x * sizes[level].y
		var wrong: int = 0
		for index: int in range(offset, mini(offset + count, mini(a.size(), b.size()))):
			wrong += 1 if a[index] != b[index] else 0
		if wrong > 0:
			said.append("level %d: %d" % [level, wrong])
		offset += count
	return " (%s; sizes %d, %d)" % [", ".join(said), a.size(), b.size()]

## The counters of what an update makes and hands over (WorldTerrain.stats), as they stand.
func made(terrain: Node3D) -> Dictionary:
	var result: Dictionary = {}
	for key: String in ["images_made", "textures_made", "mip_jobs", "mip_whole_jobs", "mask_uploads", "grounds_uploads",
			"grounds_whole", "mip_us", "takeup_us", "upload_us"]:
		result[key] = int(terrain.stats.get(key, 0))
	return result

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle()

func run() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		failed = true
		end_test(1)
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	# The map editor's commands are a developer's (FEAT.77).
	app.hud.menu.registry.set_developer(true)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.catalogue != null and app.world_terrain.surface != null and app.world_terrain.surface.loaded,
		"the map and the land are loaded")
	if app.catalogue == null or app.world_terrain.surface == null or not app.world_terrain.surface.loaded:
		end_test(1)
		return
	# A smaller window (49 rooms, not 289) built again at every step and relayout: what is checked here is level 0 and
	# the land's base, which do not depend on it (WorldTerrain reads the window's origin, its distant map and its
	# overlay, never its rooms), and each settle() was 1.5-3 s of building rooms (2026-10-01, 17 cells a side to 11:
	# 139 s of the test to 84 s; 2026-10-08, to 7: the 20-odd windows built were 5-6 s each of the test's 240 s).
	# sight() alone needs the window as wide as the eyes see, and sets it so (SIGHT_RADIUS).
	app.window.radius = WINDOW_RADIUS
	var catalogue: MapCatalogue = app.catalogue
	var terrain: Node3D = app.world_terrain
	var needed: Array[String] = ["1378", "1379", "116702", "117184"]
	for id: String in needed:
		check(catalogue.rooms.has(id), "the map has room %s" % id)
		if not catalogue.rooms.has(id):
			end_test(1)
			return
	await go("1378")
	check(terrain.visible and terrain.level == 0 and not terrain.takeup.base.mask.is_empty(), "the land is drawn on level 0 with its base: visible %s, level %d, frame %s" % [terrain.visible, terrain.level, app.window.active_frame])
	if argument("paths", "on") == "off": # only with --paths=off
		catalogue.layout.paths_drawn = false
		terrain.build_mask_base(catalogue, app.window, true)
		await settle()
	frozen(terrain, catalogue, "after the load")
	if argument("paths", "on") != "off":
		await paths_turned_on(terrain, catalogue)
	# Only with --only=layout (step 5 alone): all of them otherwise.
	if not argument("only", "") == "layout":
		await storeys_and_instance(terrain)
		await discovery(terrain, catalogue)
		await sight(terrain, catalogue)
	await layout_edits(terrain, catalogue)
	end_test(1 if failed else 0)

## The trodden paths turned off and on again (MapLayout.paths_drawn, on by default since the switch; docs/current/ground-and-ways.md, "Trodden paths",
## "Land"): off, the base worked out again is held to FROZEN (frozen(): on the fixture; a report on the live map); on
## again, it paints them, and differs from the one without them only in the paths' cells -- the mask not at all --,
## which are marked GroundRaster.PATH_MARK and have no owner; it is then the load's bytes and held to FROZEN_PATHS.
func paths_turned_on(terrain: Node3D, catalogue: MapCatalogue) -> void:
	var loaded: Dictionary = snapshot(terrain)
	check(catalogue.layout.paths_drawn, "the layout draws the paths by default")
	catalogue.layout.paths_drawn = false
	terrain.build_mask_base(catalogue, app.window, true)
	await settle()
	frozen(terrain, catalogue, "with the paths off")
	var before: Dictionary = snapshot(terrain)
	catalogue.layout.paths_drawn = true
	terrain.build_mask_base(catalogue, app.window, true)
	await settle()
	var after: Dictionary = snapshot(terrain)
	var base: GroundRaster.Base = terrain.takeup.base
	var cells: Dictionary[Vector2i, bool] = {}
	for row: GroundModel.PathRow in base.paths:
		for cell: Vector2i in row.cells:
			cells[cell] = true
	var outside: int = 0
	var marked: int = 0
	var grounds_before: PackedByteArray = before["bytes"]["grounds"]
	for index: int in range(base.width * base.height):
		var cell := Vector2i(base.west + index % base.width, base.north - index / base.width)
		var path: bool = base.grounds[index * 4 + 3] == GroundRaster.PATH_MARK
		marked += 1 if path else 0
		var differs: bool = false
		for part: String in ["grounds", "roads", "offsets"]:
			var a: PackedByteArray = before["bytes"][part]
			var b: PackedByteArray = after["bytes"][part]
			for k: int in range(4):
				differs = differs or a[index * 4 + k] != b[index * 4 + k]
		if differs and not (path and cells.has(cell) and grounds_before[index * 4 + 3] == 0 and base.ground_owner[index] == 0):
			outside += 1
	check(after["mask"] == before["mask"], "with the paths on the mask is the same bytes: %s, before %s" % [after["mask"], before["mask"]])
	check(outside == 0 and marked > 0 and marked <= cells.size(),
		"with the paths on only the paths' free cells change, each marked as a path's: %d outside, %d marked of %d cells in %d paths" % [
			outside, marked, cells.size(), base.paths.size()])
	print("Ground model: the paths on, %d paths, %d cells marked (%d in the paths' rows)" % [base.paths.size(), marked, cells.size()])
	for part: String in ["mask", "grounds", "roads", "offsets"]:
		check(after[part] == loaded[part], "turned on again, the base's %s is the load's: %s, loaded %s" % [part, after[part], loaded[part]])
	frozen(terrain, catalogue, "with the paths on")

## Up and down a storey and into and out of an instance, twice each: the base is not worked out again and its bytes stay.
func storeys_and_instance(terrain: Node3D) -> void:
	await go("1378")
	var builds: int = int(terrain.stats.get("mask_builds", 0))
	var before: Dictionary = snapshot(terrain)
	var rebuilt_level0: int = app.window.horizon.level0_builds
	check_resident(terrain, "on 1378")
	var made_before: Dictionary = made(terrain)
	for id: String in ["1379", "1378", "1379", "1378", "116702", "117184", "116702", "117184", "116702", "1378"]:
		await go(id)
	var after: Dictionary = snapshot(terrain)
	var made_after: Dictionary = made(terrain)
	for key: String in ["images_made", "textures_made", "mip_jobs", "mask_uploads", "grounds_uploads"]:
		check(made_after[key] == made_before[key], "storeys and an instance make or hand over nothing of the ground: %s %d" % [
			key, made_after[key] - made_before[key]])
	var builds_after: int = int(terrain.stats.get("mask_builds", 0))
	check(builds_after == builds, "storeys and an instance entered and left work the base out %d times, not 0" % [builds_after - builds])
	check(before["mask"] == after["mask"] and before["grounds"] == after["grounds"] and before["roads"] == after["roads"]
		and before["offsets"] == after["offsets"], "storeys and an instance leave the base as it was: %s" % differences(before, after))
	print("Ground model: storeys 1378/1379 and Dim Cave twice, the base worked out %d times, level 0 made %d times" % [
		builds_after - builds, app.window.horizon.level0_builds - rebuilt_level0])
	# The distant map made again from nothing, level 0 with it (MapWindow.reload_visuals(), as the props switched do):
	# the same rooms, so the same ground (MapHorizon.ground_version), and the base stays.
	var made: int = app.window.horizon.level0_builds
	var version: int = app.window.horizon.ground_version
	app.window.reload_visuals()
	await settle()
	app.world_terrain.follow(app.catalogue, app.window, app.body_view.current)
	await settle()
	var again: Dictionary = snapshot(terrain)
	check(app.window.horizon.level0_builds > made and app.window.horizon.ground_version == version
		and int(terrain.stats.get("mask_builds", 0)) == builds and again["mask"] == before["mask"]
		and again["grounds"] == before["grounds"],
		"level 0 made again with the same rooms keeps its ground and the base: made %d times, version %d to %d, base worked out %d times" % [
			app.window.horizon.level0_builds - made, version, app.window.horizon.ground_version,
			int(terrain.stats.get("mask_builds", 0)) - builds])

## Discovery mode on with half the ground floor known, then rooms entered and secret doors found at random.
func discovery(terrain: Node3D, catalogue: MapCatalogue) -> void:
	await go("1378")
	var layout: MapLayout = catalogue.layout
	var rng := RandomNumberGenerator.new()
	rng.seed = int(argument("seed", "7"))
	var visits: int = int(argument("visits", "400"))
	var ground: PackedStringArray = app.window.horizon.rooms_on(catalogue, 0)
	var known: Dictionary = {"1378": {"src": "live"}}
	var unknown: Array[String] = []
	for id: String in ground:
		if rng.randf() < 0.5:
			known[id] = {"src": "live"}
		elif id != "1378":
			unknown.append(id)
	# The rooms that make a space's way in known, and those of the spaces: entered too.
	var doors: Array[String] = []
	for space: StringName in RectIndex.spaces_in(layout, MapLayout.WORLD):
		var record: Dictionary = layout.space(space)
		for id: String in [SpaceEntries.front_room(record), SpaceEntries.front_into(record)]:
			if catalogue.rooms.has(id) and not known.has(id) and not doors.has(id):
				doors.append(id)
		var members: Array = record.get("members", [])
		if not members.is_empty() and rng.randf() < 0.3:
			var member: String = str(members[rng.randi_range(0, members.size() - 1)])
			if not known.has(member) and not doors.has(member):
				doors.append(member)
	var secrets: Array[Array] = []
	for id: String in catalogue.rooms:
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		for direction: String in exits:
			if MapPresentation.secret_door(exits[direction]):
				secrets.append([id, direction])
	app.knowledge.data["rooms"] = known
	app.knowledge.data["exits"] = {}
	app.profile["mode"] = "explorer"
	app.discovery.refresh_discovery(true)
	await settle()
	var policy: DiscoveryPolicy = catalogue.discovery
	check(policy.enabled and terrain.visible and terrain.level == 0, "Discovery mode is on, the land drawn on level 0")
	var builds: int = int(terrain.stats.get("mask_builds", 0))
	var visited: int = 0
	var learned: int = 0
	var spaces_before: int = (terrain.takeup.base.drawn_spaces as Dictionary).size()
	var started: int = Time.get_ticks_usec()
	var updates: int = 0
	var most_usec: int = 0
	var most_takeup: int = 0
	terrain.settle_ground()
	var made_before: Dictionary = made(terrain)
	for step: int in range(visits):
		var roll: float = rng.randf()
		var changed: bool = false
		if roll < 0.15 and not secrets.is_empty():
			var pick: Array = secrets[rng.randi_range(0, secrets.size() - 1)]
			changed = policy.learn(str(pick[0]), str(pick[1]))
			learned += 1 if changed else 0
		else:
			var pool: Array[String] = doors if roll < 0.4 and not doors.is_empty() else unknown
			if pool.is_empty():
				continue
			var at: int = rng.randi_range(0, pool.size() - 1)
			var id: String = pool[at]
			pool.remove_at(at)
			changed = policy.visit(id)
			visited += 1 if changed else 0
		# One at a time mostly, a few together now and then, as the game's frames take them.
		if changed and rng.randf() < 0.8:
			var one: int = Time.get_ticks_usec()
			terrain.update_mask(catalogue, app.window)
			most_usec = maxi(most_usec, Time.get_ticks_usec() - one)
			updates += 1
		# The mipmaps taken up as a frame takes them, mostly before the next discovery, now and then after a few.
		if rng.randf() < 0.7:
			terrain.takeup.jobs.drain()
			var taking: int = Time.get_ticks_usec()
			terrain.takeup.jobs.poll()
			most_takeup = maxi(most_takeup, Time.get_ticks_usec() - taking)
		if step % 100 == 99:
			check_resident(terrain, "after %d steps" % (step + 1))
	terrain.update_mask(catalogue, app.window)
	terrain.settle_ground()
	var made_after: Dictionary = made(terrain)
	var jobs: int = made_after["mip_jobs"] - made_before["mip_jobs"]
	var whole: int = made_after["mip_whole_jobs"] - made_before["mip_whole_jobs"]
	check(made_after["images_made"] == made_before["images_made"] and made_after["textures_made"] == made_before["textures_made"],
		"the discoveries make no Image and no texture: %d images, %d textures" % [made_after["images_made"] - made_before["images_made"],
		made_after["textures_made"] - made_before["textures_made"]])
	check(jobs - whole > 50, "the mask's mipmaps were worked out over the tiles changed: %d jobs, %d whole" % [jobs, whole])
	print("Ground model: %d mipmap jobs (%d whole), %.1f ms on the workers, the most one take-up took %.2f ms; %d grounds' textures handed over (%d whole)" % [
		jobs, whole, (made_after["mip_us"] - made_before["mip_us"]) / 1000.0, most_takeup / 1000.0,
		made_after["grounds_uploads"] - made_before["grounds_uploads"], made_after["grounds_whole"] - made_before["grounds_whole"]])
	var spent: float = (Time.get_ticks_usec() - started) / 1000.0
	var builds_after: int = int(terrain.stats.get("mask_builds", 0))
	check(builds_after == builds, "%d rooms entered and %d secret doors found work the base out %d times, not 0" % [
		visited, learned, builds_after - builds])
	check(visited > 50 and learned > 5, "enough was discovered to try it: %d rooms, %d secret doors" % [visited, learned])
	print("Ground model: %d rooms entered, %d secret doors found, %d spaces' ways in made known, %d mask updates in %.0f ms (the most %.1f ms, the upload included)" % [
		visited, learned, (terrain.takeup.base.drawn_spaces as Dictionary).size() - spaces_before, updates, spent, most_usec / 1000.0])
	compare_fresh(terrain, "after %d discoveries taken in one at a time" % (visited + learned))
	# The profile's knowledge read again, the mode as it was, with more rooms known: taken in, not worked out again.
	# What was discovered above was told the policy alone: the knowledge holds it too, and more.
	for id: String in policy.visited:
		known[id] = {"src": "live"}
	for id: String in unknown.slice(0, 200):
		known[id] = {"src": "live"}
	var found: Dictionary = {}
	for id: String in policy.secrets:
		var ways: Dictionary = {}
		for direction: String in policy.secrets[id]:
			ways[direction] = {"found": "observed-open"}
		found[id] = ways
	app.knowledge.data["rooms"] = known
	app.knowledge.data["exits"] = found
	builds = int(terrain.stats.get("mask_builds", 0))
	app.discovery.refresh_discovery(true)
	await settle()
	check(int(terrain.stats.get("mask_builds", 0)) == builds, "the knowledge read again with more rooms known is taken in, not worked out again")
	compare_fresh(terrain, "after the knowledge was read again")
	# The mode switched off: everything drawn, the base worked out once.
	builds = int(terrain.stats.get("mask_builds", 0))
	app.profile["mode"] = "cartographer"
	app.discovery.refresh_discovery(true)
	await settle()
	check(int(terrain.stats.get("mask_builds", 0)) == builds + 1, "Discovery mode switched off works the base out once: %d" % [
		int(terrain.stats.get("mask_builds", 0)) - builds])
	compare_fresh(terrain, "with Discovery mode off")
	frozen(terrain, catalogue, "with Discovery mode off, worked out afresh")

## The rooms seen from the character's eyes (step 3; WorldTerrain.update_sight()): with Discovery mode on and the rooms
## round a room not known, the view turned into the character's eyes there, round in them and back to the map hands the
## land no mask again (mask_updates and mask_builds stay), only the rooms seen in their own texture. What the land sees --
## the mask with their marks laid over it (sight_bytes' r) -- is byte for byte (md5) the mask they were laid into
## before: a copy of the base with each room seen marked by GroundRaster.Base.add_room_rect(); and their share of the calm, the sight
## texture's mipmaps (g) added to the mask's, is the mipmaps of that mask but for their rounding.
func sight(terrain: Node3D, catalogue: MapCatalogue) -> void:
	var layout: MapLayout = catalogue.layout
	var rooms: Array[String] = []
	for id: String in ["117986", "119546", "1379", "1378"]:
		if catalogue.rooms.has(id):
			rooms.append(id)
	var known: Dictionary = {}
	for id: String in catalogue.rooms:
		var cell: Vector3i = layout.cell_of(id)
		var near: bool = false
		for room: String in rooms:
			var at: Vector3i = layout.cell_of(room)
			near = near or (id != room and cell.z == at.z and Vector2(cell.x - at.x, cell.y - at.y).length() <= 6.0)
		if not near:
			known[id] = {"src": "live"}
	app.knowledge.data["rooms"] = known
	app.knowledge.data["exits"] = {}
	app.profile["mode"] = "explorer"
	# As wide as the eyes see, here alone (SIGHT_RADIUS); each go() below builds the window at it.
	app.window.radius = SIGHT_RADIUS
	app.discovery.refresh_discovery(true)
	await settle()
	var policy: DiscoveryPolicy = catalogue.discovery
	var looked: int = 0
	for room: String in rooms:
		if app.first_person:
			app.camera_controller.set_first_person(false)
		app.body_view.confirm_body(false)
		await go(room)
		app.body_view.confirm_body(true)
		var builds: int = int(terrain.stats.get("mask_builds", 0))
		var updates: int = int(terrain.stats.get("mask_updates", 0))
		var sights: int = int(terrain.stats.get("sight_updates", 0))
		app.camera_controller.set_first_person(true)
		await settle()
		var seen: int = policy.seen.size()
		print("Ground model: in %s's eyes %d rooms seen (%s), %d texels marked apart, level %d, rooms drawn %s" % [room, seen,
			",".join(PackedStringArray(policy.seen.keys())), (terrain.textures.sight_marks as Dictionary).size(), terrain.level,
			terrain.rooms_drawn])
		compare_sight(terrain, catalogue, "in %s's eyes" % room)
		app.fps.yaw += PI * 0.5
		app.fps.orient()
		await settle()
		app.camera_controller.set_first_person(false)
		await settle()
		check(policy.seen.is_empty() and not terrain.textures.sight_on, "back on the map from %s's eyes the rooms seen are gone: %d, on %s" % [
			room, policy.seen.size(), terrain.textures.sight_on])
		compare_sight(terrain, catalogue, "back from %s's eyes" % room)
		check(int(terrain.stats.get("mask_builds", 0)) == builds and int(terrain.stats.get("mask_updates", 0)) == updates,
			"looking out of %s's eyes and back works the base out %d times and hands the land the mask %d times, not 0" % [room,
			int(terrain.stats.get("mask_builds", 0)) - builds, int(terrain.stats.get("mask_updates", 0)) - updates])
		if seen > 0:
			looked += 1
			check(int(terrain.stats.get("sight_updates", 0)) - sights == 2, "the rooms seen from %s's eyes come and go, one update each: %d" % [
				room, int(terrain.stats.get("sight_updates", 0)) - sights])
	check(looked >= 2, "rooms not entered were seen from the eyes of %d rooms of %s" % [looked, rooms])
	app.camera_controller.set_first_person(false)
	app.body_view.confirm_body(false)
	app.window.radius = WINDOW_RADIUS
	app.profile["mode"] = "cartographer"
	app.discovery.refresh_discovery(true)
	await settle()

## What the land sees now (the mask, sight_texture's marks over it) against what it was handed before this step (the
## rooms seen marked into a copy of the mask, update_mask() as it was), and the calm's mipmaps against that mask's.
func compare_sight(terrain: Node3D, catalogue: MapCatalogue, what: String) -> void:
	var layout: MapLayout = catalogue.layout
	var surface: Variant = terrain.surface
	var width: int = surface.width * WorldTerrainScript.MASK_TEXELS
	var height: int = surface.height * WorldTerrainScript.MASK_TEXELS
	var drawn: bool = terrain.rooms_drawn
	# The mask handed the land is the base (update_mask()), and a look hands it nothing (the counters, sight()): headless a
	# texture's image read back is the one it was made with, not the last update.
	var base: PackedByteArray = terrain.takeup.base.mask if drawn else terrain.empty_mask()
	var before: PackedByteArray = base.duplicate()
	# A base of its own over the copy: the mask's copy, the rooms' cover copied, the footprints' read only.
	var laid := GroundRaster.Base.new()
	laid.west = surface.west
	laid.north = surface.north
	laid.width = surface.width
	laid.height = surface.height
	laid.mask = before
	laid.partial = (terrain.takeup.base.partial as Dictionary).duplicate() if drawn else {}
	laid.foot_cover = terrain.takeup.base.foot_cover if drawn else {}
	for id: String in catalogue.discovery.seen:
		if layout.frame_of(id) == MapLayout.WORLD and layout.storey_of(id) == terrain.level:
			laid.add_room_rect(layout.rect_of(id))
	var now: PackedByteArray = base.duplicate()
	var box: Vector4i = terrain.textures.sight_box
	var bytes: PackedByteArray = terrain.textures.sight_bytes
	var block: int = GroundTextures.SIGHT_BLOCK
	var added: bool = true
	var outside: int = 0
	if terrain.textures.sight_on:
		check(box.x % block == 0 and box.y % block == 0 and box.z % block == 0 and box.z == box.w
			and bytes.size() == box.z * box.w * 2, "%s: the sight box lies on the blocks: %s" % [what, box])
		for y: int in range(box.w):
			for x: int in range(box.z):
				var mark: int = bytes[(y * box.z + x) * 2]
				if mark == 0:
					continue
				var i: int = box.x + x
				var j: int = box.y + y
				if i < 0 or j < 0 or i >= width or j >= height:
					outside += 1
					continue
				if x < block or y < block or x >= box.z - block or y >= box.w - block:
					outside += 1
				added = added and bytes[(y * box.z + x) * 2 + 1] == mark - base[j * width + i]
				now[j * width + i] = mark
	var changed: int = 0
	for index: int in range(before.size()):
		if before[index] != base[index]:
			changed += 1
	check(md5(now) == md5(before) and added and outside == 0, "%s: the land sees what it saw with the rooms seen laid into its mask: %s, before %s (%d texels they change), how much right %s, %d marks on the box's rim" % [
		what, md5(now).left(8), md5(before).left(8), changed, added, outside])
	print("Ground model: %s, the land sees %s, before %s, %d texels the rooms seen change" % [what, md5(now).left(8),
		md5(before).left(8), changed])
	if not terrain.textures.sight_on:
		return
	# The calm: the mask's mipmaps at levels 3 and 4, which near_rooms() reads, with the rooms seen marked in, against the
	# mask's own and the sight texture's added.
	var old := Image.create_from_data(width, height, false, Image.FORMAT_R8, before)
	old.generate_mipmaps()
	var kept := Image.create_from_data(width, height, false, Image.FORMAT_R8, base)
	kept.generate_mipmaps()
	var sight_image := Image.create_from_data(box.z, box.w, false, Image.FORMAT_RG8, bytes)
	sight_image.generate_mipmaps()
	var old_data: PackedByteArray = old.get_data()
	var kept_data: PackedByteArray = kept.get_data()
	var sight_data: PackedByteArray = sight_image.get_data()
	var worst: int = 0
	var summed: int = 0
	for level: int in [3, 4]:
		var w: int = width
		var h: int = height
		for step: int in range(level):
			w = maxi(w >> 1, 1)
			h = maxi(h >> 1, 1)
		var side: int = box.z >> level
		for my: int in range(side):
			for mx: int in range(side):
				var kx: int = box.x / (1 << level) + mx
				var ky: int = box.y / (1 << level) + my
				if kx < 0 or ky < 0 or kx >= w or ky >= h:
					continue
				var add: int = sight_data[sight_image.get_mipmap_offset(level) + (my * side + mx) * 2 + 1]
				var had: int = old_data[old.get_mipmap_offset(level) + ky * w + kx]
				var has: int = kept_data[kept.get_mipmap_offset(level) + ky * w + kx] + add
				worst = maxi(worst, absi(had - has))
				summed += add
	check(summed > 0 and worst <= 2, "%s: the calm's mipmaps with the rooms seen apart add up to theirs laid in, within %d of 255 (sight's share %d)" % [
		what, worst, summed])
	print("Ground model: %s, the calm's mipmaps 3 and 4 within %d of 255 of theirs with the rooms seen laid in" % [what, worst])

# --- Step 5: a layout laid out again, taken up a room at a time ------------------------------------------------------

var LAYERED: String = test_path("ground-model-layer.json")

## The level-0 record kept (MapHorizon.kept_level(0)) against one made afresh for the catalogue's layout and the overlay:
## room by room (pose, colour, kind, roads, secret road), rooms_on() in the map's order, the corners and the tiles; and its
## batch drawing each room as the record says (hidden where fogged or drawn in detail). Returns the record's md5.
func compare_horizon(what: String) -> String:
	var horizon: MapHorizon = app.window.horizon
	var catalogue: MapCatalogue = app.catalogue
	var record: Dictionary = horizon.kept_level(0)
	check(not record.is_empty(), "%s: level 0 is kept" % what)
	if record.is_empty():
		return ""
	var kept_list: PackedStringArray = horizon.rooms_on(catalogue, 0)
	horizon._level_rooms_version = -1
	var list: PackedStringArray = horizon.rooms_on(catalogue, 0)
	check(kept_list == list, "%s: rooms_on() kept is the map's order: %d rooms, afresh %d" % [what, kept_list.size(), list.size()])
	var job: Dictionary = horizon.start_level(catalogue, app.overlay, horizon._kept_origin, MapLayout.WORLD, 0)
	horizon.make_rooms(job, -1)
	var indices: Dictionary = record["indices"]
	var poses: Array = record["transforms"]
	var batch: MultiMesh = record["multimesh"]
	var colours: PackedColorArray = record["colours"]
	var kinds: PackedByteArray = record["kinds"]
	var roads: PackedColorArray = record["roads"]
	var secret: Dictionary = record["secret_roads"]
	var kept_lines: PackedStringArray = []
	var fresh_lines: PackedStringArray = []
	var batch_wrong: PackedStringArray = []
	var missing: int = 0
	# The headless renderer keeps no instances to read back: the batch is checked where it does. (It does keep a buffer
	# set whole, as a level 0 made on a worker sets it, so the buffer's size no longer tells.)
	var readable: bool = DisplayServer.get_name() != "headless" and batch.buffer.size() == batch.instance_count * 20
	for i: int in range(list.size()):
		var id: String = list[i]
		fresh_lines.append("%s|%s|%s|%d|%s|%s" % [id, job["transforms"][i], (job["colours"] as PackedColorArray)[i],
			(job["kinds"] as PackedByteArray)[i], (job["roads"] as PackedColorArray)[i], (job["secret_roads"] as Dictionary).get(id)])
		if not indices.has(id):
			missing += 1
			continue
		var slot: int = indices[id]
		kept_lines.append("%s|%s|%s|%d|%s|%s" % [id, poses[slot], colours[slot], kinds[slot], roads[slot], secret.get(id)])
		var hidden: bool = (record["fogged"] as Dictionary).has(id) or (is_same(record, horizon._record) and horizon.hidden_ids.has(id))
		var drawn: Transform3D = batch.get_instance_transform(slot)
		var want: Transform3D = poses[slot]
		var right: bool = batch.get_instance_color(slot).is_equal_approx(colours[slot]) and drawn.origin.is_equal_approx(want.origin) \
			and (drawn.basis.get_scale().x < 0.001 if hidden else drawn.basis.is_equal_approx(want.basis))
		var custom: Color = batch.get_instance_custom_data(slot)
		var widths: Color = roads[slot]
		var road_right: bool = custom.is_equal_approx(MapHorizon.known_roads(catalogue, id, widths)) if secret.has(id) \
			else custom.is_equal_approx(widths)
		if readable and not (right and road_right) and batch_wrong.size() < 5:
			batch_wrong.append("%s (slot %d, hidden %s: %s, colour %s, custom %s)" % [id, slot, hidden, drawn,
				batch.get_instance_color(slot), custom])
	var kept_md5: String = "\n".join(kept_lines).md5_text()
	var fresh_md5: String = "\n".join(fresh_lines).md5_text()
	var differs: PackedStringArray = []
	for i: int in range(mini(kept_lines.size(), fresh_lines.size())):
		if kept_lines[i] != fresh_lines[i] and differs.size() < 3:
			differs.append("%s / afresh %s" % [kept_lines[i], fresh_lines[i]])
	check(missing == 0 and indices.size() == list.size() and kept_md5 == fresh_md5,
		"%s: the level-0 record kept is the one made afresh: %s, afresh %s, %d missing, %d kept of %d; %s" % [what,
		kept_md5.left(8), fresh_md5.left(8), missing, indices.size(), list.size(), "; ".join(differs)])
	# Only where the renderer keeps the batch's instances to read back: headless (every run of the suite) it keeps
	# none, batch_wrong is never filled, and a check counted here would be one that cannot fail. The print below
	# says so each time.
	if readable:
		check(batch_wrong.is_empty(), "%s: the batch draws the record: %s" % [what, ", ".join(batch_wrong)])
	var tiles: Dictionary = horizon.make_tiles(catalogue, horizon._kept_origin, MapLayout.WORLD, 0, Vector3.INF, -Vector3.INF)
	var low: Vector3 = (job["minimum"] as Vector3).min(tiles["minimum"])
	var high: Vector3 = (job["maximum"] as Vector3).max(tiles["maximum"])
	if low == Vector3.INF:
		low = Vector3.ZERO
		high = Vector3.ZERO
	check(record["full_minimum"] == low and record["full_maximum"] == high, "%s: the corners kept are the level's: %s %s, afresh %s %s" % [
		what, record["full_minimum"], record["full_maximum"], low, high])
	check(str(record["tile_transforms"]) == str(tiles["tile_transforms"]) and str(record["tile_indices"]) == str(tiles["tile_indices"]),
		"%s: the spaces' tiles kept are the level's: %d, afresh %d" % [what, (record["tile_transforms"] as Array).size(),
		(tiles["tile_transforms"] as Array).size()])
	var policy: DiscoveryPolicy = catalogue.discovery
	var fog_wrong: int = 0
	for id: String in list:
		if (record["fogged"] as Dictionary).has(id) == policy.mapped(id):
			fog_wrong += 1
	check(fog_wrong == 0, "%s: the fog kept hides the rooms not discovered: %d wrong" % [what, fog_wrong])
	print("Ground model: %s, the level-0 record %s (%d rooms), afresh %s%s" % [what, kept_md5.left(8), indices.size(),
		fresh_md5.left(8), "" if readable else " (SKIPPED, not checked: the batch drawing the record -- the headless renderer keeps no instances to read back)"])
	return kept_md5

## The rooms the edits pick from: of the world on level 0, in no space, and the anchors of spaces among them.
func editable(catalogue: MapCatalogue) -> Array:
	var layout: MapLayout = catalogue.layout
	var plain: Array[String] = []
	var anchors: Array[String] = []
	for id: String in app.window.horizon.rooms_on(catalogue, 0):
		if layout.space_of(id) == MapLayout.WORLD and not layout.realised(id):
			plain.append(id)
			if not SpaceNesting.fronts_from(layout, id).is_empty():
				anchors.append(id)
	return [plain, anchors]

## One edit of a room, as the editor writes it into the overlay (set_room_entry()).
func edit_room(catalogue: MapCatalogue, rng: RandomNumberGenerator, id: String, kind: String) -> void:
	var entry: Dictionary = app.overlay.room_entry(id)
	var rect: Rect2 = catalogue.layout.rect_of(id)
	match kind:
		"move":
			var at: Vector2 = rect.get_center() + Vector2(rng.randi_range(-2, 2), rng.randi_range(-2, 2))
			entry["position"] = {"at": [at.x, at.y, 0.0]}
		"size":
			entry["size"] = {"cells": [[1.0, 1.5, 2.0][rng.randi_range(0, 2)], [0.5, 1.0, 1.5][rng.randi_range(0, 2)]]}
		"colour":
			entry["ground_color"] = "%02x%02x%02x" % [rng.randi_range(0, 255), rng.randi_range(0, 255), rng.randi_range(0, 255)]
		"road":
			entry["road_style"] = ["trail", "dirt", "gravel", "paved"][rng.randi_range(0, 3)]
		"up":
			var middle: Vector2 = rect.get_center()
			entry["position"] = {"at": [middle.x, middle.y, 1.0]}
		"back":
			entry.erase("position")
	app.overlay.set_room_entry(id, entry)

## The overlay as edited laid out again, taken up (commit()), told apart from the layout before and taken up by the
## ground a room at a time, as the take-up sites will (GroundDiff's header). Returns the numbers.
func lay_out_again(catalogue: MapCatalogue, old_overlay: MapOverlay, expect_kept: bool = true) -> Dictionary:
	var horizon: MapHorizon = app.window.horizon
	var terrain: Node3D = app.world_terrain
	var old_layout: MapLayout = catalogue.layout
	var opts := LayoutPipeline.Options.new()
	opts.check_edits = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.relayout(catalogue, app.overlay, opts)
	# The trodden paths carried to the new layout (on by default since the switch; off with --paths=off).
	result.layout.paths_drawn = old_layout.paths_drawn
	LayoutPipeline.commit(result)
	check(is_same(horizon.ground_layout(), old_layout), "the level 0 kept stands for the layout before")
	var started: int = Time.get_ticks_usec()
	var ids: PackedStringArray = GroundDiff.changed_level0(horizon.ground_layout(), catalogue.layout, old_overlay, app.overlay,
		catalogue)
	var diff_us: int = Time.get_ticks_usec() - started
	# The horizon's own snapshot of the overlay the ground was made from (ground_overlay()) tells the same rooms as the
	# test's copy of the whole overlay taken before the edits.
	var own: PackedStringArray = GroundDiff.changed_level0(horizon.ground_layout(), catalogue.layout, horizon.ground_overlay(),
		app.overlay, catalogue)
	check(own == ids, "the horizon's snapshot of the overlay tells the rooms the test's copy tells: %d ids, the copy %d" % [
		own.size(), ids.size()])
	var builds: int = horizon.level0_builds
	var mask_builds: int = int(terrain.stats.get("mask_builds", 0))
	var adopts: int = int(terrain.stats.get("adopts", 0))
	started = Time.get_ticks_usec()
	# As the take-up sites take it (map_explorer's adopt_laid_out(), the editor's take-up).
	var kept: bool = terrain.discovery.take_relayout(catalogue, app.overlay, app.window)
	var adopt_us: int = Time.get_ticks_usec() - started
	check(kept == expect_kept, "the level 0 kept is taken up a room at a time: %s, expected %s (%d ids%s)" % [kept, expect_kept,
		ids.size(), ", the whole level" if GroundDiff.whole(ids) else ""])
	if expect_kept:
		check(int(terrain.stats.get("adopts", 0)) == adopts + 1, "the base is taken up with it")
	app.window.reload_visuals(kept)
	await settle()
	terrain.follow(catalogue, app.window, app.body_view.current)
	await settle()
	if expect_kept:
		check(horizon.level0_builds == builds and int(terrain.stats.get("mask_builds", 0)) == mask_builds,
			"taken up a room at a time, level 0 made %d times and the base worked out %d times, not 0" % [
			horizon.level0_builds - builds, int(terrain.stats.get("mask_builds", 0)) - mask_builds])
	else:
		check(horizon.level0_builds == builds + 1, "the whole level made again once: %d" % [horizon.level0_builds - builds])
	return {"ids": GroundDiff.rooms(ids).size(), "spaces": GroundDiff.spaces_changed(ids), "diff_us": diff_us,
		"adopt_us": adopt_us, "horizon_us": horizon.last_adopt_us, "base_us": int(terrain.stats.get("rooms_changed_us", 0)),
		"cells": int(terrain.stats.get("changed_cells", 0)), "painters": int(terrain.stats.get("changed_painters", 0))}

## Rounds of edits laid out again and taken up a room at a time, each compared with level 0 and the base made afresh;
## then the changes that make the whole level again; then the times of a whole build, for the numbers.
func layout_edits(terrain: Node3D, catalogue: MapCatalogue) -> void:
	await go("1378")
	# The editor's relayouts are made with the paths on: with --paths=off turned off again, and
	# the base worked out so.
	var paths_on: bool = argument("paths", "on") != "off"
	if catalogue.layout.paths_drawn != paths_on:
		catalogue.layout.paths_drawn = paths_on
		terrain.build_mask_base(catalogue, app.window, true)
		await settle()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(argument("seed", "7")) + 55
	var pick: Array = editable(catalogue)
	var plain: Array[String] = pick[0]
	var anchors: Array[String] = pick[1]
	var kinds: Array[String] = ["move", "move", "size", "colour", "road"]
	var up: String = plain[rng.randi_range(0, plain.size() - 1)]
	# [rooms, what, the base compared afresh after, Discovery mode on, the room the body is in]
	var rounds: Array = [[1, "move", false, false, "1378"], [10, "mixed", true, false, "1378"], [100, "mixed", true, false, "1378"],
		[1, "anchor", false, true, "1378"], [1, "up", true, true, "1378"], [10, "back", true, true, "1378"],
		[10, "mixed", false, false, "1379"], [1, "move", true, false, "1378"], [1, "beside", true, false, "1378"]]
	var summary: PackedStringArray = []
	for index: int in range(rounds.size()):
		var round: Array = rounds[index]
		var what: String = "layout round %d (%d rooms, %s%s)" % [index + 1, round[0], round[1],
			", Discovery mode on" if round[3] else ""]
		if bool(round[3]) != catalogue.discovery.enabled:
			await discovery_mode(catalogue, rng, bool(round[3]))
		if str(app.body_view.current) != str(round[4]):
			await go(str(round[4]))
		var old_overlay: MapOverlay = app.overlay.snapshot()
		for k: int in range(int(round[0])):
			match str(round[1]):
				"anchor":
					edit_room(catalogue, rng, anchors[rng.randi_range(0, anchors.size() - 1)], "move")
				"up":
					edit_room(catalogue, rng, up, "up")
				"back":
					if k == 0:
						edit_room(catalogue, rng, up, "back")
					else:
						edit_room(catalogue, rng, plain[rng.randi_range(0, plain.size() - 1)], kinds[rng.randi_range(0, kinds.size() - 1)])
				"move":
					edit_room(catalogue, rng, plain[rng.randi_range(0, plain.size() - 1)], "move")
				"beside":
					# A room moved beside a footprint that does not change gives the footprint's cell its road
					# (GroundEdges.foot_roads()): the Old East Road (2707) beside the Small Lonely House's yard
					# (enclosed:mume:13200751) on adra.xml. Taken up a room at a time, that cell was left without it.
					# Moved there, or back to its own cell where an earlier round moved it there: either way the yard's
					# cell gains or loses the road.
					# On another map than adra.xml, or with 2707 gone from it, this round edits nothing and its compares
					# hold trivially: said, not silent.
					if not catalogue.rooms.has("2707"):
						print("Ground model: SKIPPED, not checked: the room beside a footprint (2707 is not on this map)")
					if catalogue.rooms.has("2707"):
						var entry: Dictionary = app.overlay.room_entry("2707")
						if catalogue.layout.cell_of("2707") == Vector3i(196, -74, 0):
							entry.erase("position")
						else:
							entry["position"] = {"at": [196.0, -74.0, 0.0]}
						app.overlay.set_room_entry("2707", entry)
				_:
					edit_room(catalogue, rng, plain[rng.randi_range(0, plain.size() - 1)], kinds[rng.randi_range(0, kinds.size() - 1)])
		var numbers: Dictionary = await lay_out_again(catalogue, old_overlay)
		# On a storey the batch drawn is the storey's, made again for the new layout, level 0 kept under it.
		var horizon: MapHorizon = app.window.horizon
		check(horizon.level == catalogue.layout.storey_of(str(round[4])) and not horizon._drawn_stale
			and horizon._kept_layout == catalogue.layout, "%s: the level drawn is made for the new layout: level %d, stale %s" % [
			what, horizon.level, horizon._drawn_stale])
		compare_horizon(what)
		if round[2]:
			compare_fresh(terrain, what)
		var line: String = "%s: %d ids%s, diff %.1f ms, taken up %.1f ms (level 0 %.1f ms, the base %.1f ms over %d cells, %d rooms painted)" % [
			what, numbers["ids"], " and the spaces" if numbers["spaces"] else "", numbers["diff_us"] / 1000.0,
			numbers["adopt_us"] / 1000.0, numbers["horizon_us"] / 1000.0, numbers["base_us"] / 1000.0, numbers["cells"],
			numbers["painters"]]
		summary.append(line)
		print("Ground model: " + line)
	# A region's colour: the whole level, made again as before.
	await discovery_mode(catalogue, rng, false)
	var old_overlay: MapOverlay = app.overlay.snapshot()
	var regions: Dictionary = app.overlay.data["regions"]
	var region: String = "lorien" if regions.has("lorien") else str(regions.keys()[0])
	(regions[region] as Dictionary)["ground_color"] = "405060"
	app.overlay.forget_resolved()
	await lay_out_again(catalogue, old_overlay, false)
	compare_horizon("a region's colour")
	compare_fresh(terrain, "a region's colour")
	# A layer added to the overlay's stack: the whole level.
	old_overlay = app.overlay.snapshot()
	AtomicFile.write_text(LAYERED, JSON.stringify({"schema": 3, "world": "mume", "rooms": {plain[0]: {"ground_color": "704030"}}}))
	var layered := MapOverlay.new()
	layered.seeding = RoomSeeding.seeded_items
	var layers: Array[String] = []
	layers.assign(app.overlay.sources)
	layers.append(LAYERED)
	check(OverlayIO.load_files(layered, layers, catalogue), "the overlay with a layer more is read: %s" % layered.error)
	app.overlay = layered
	app.window.overlay = layered
	await lay_out_again(catalogue, old_overlay, false)
	compare_horizon("a layer added")
	compare_fresh(terrain, "a layer added")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(LAYERED))
	# A whole build, for the numbers: level 0 made, and the base worked out afresh with the roads' offsets.
	var horizon: MapHorizon = app.window.horizon
	var started: int = Time.get_ticks_usec()
	var job: Dictionary = horizon.start_level(catalogue, app.overlay, horizon._kept_origin, MapLayout.WORLD, 0)
	horizon.make_rooms(job, -1)
	var level0_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	terrain.ways._offsets_known.clear()
	terrain.ways._sensitive.clear()
	terrain.ways._offsets_key = ""
	# The roads' offsets as the load worked them out (take_ground(), step 6) -- this layout is not the load's any more, so
	# the input is made again for it here, as the load would -- then worked out on the main thread as before.
	var input: GroundModel.GroundInput = GroundModel.prepare_for(catalogue, catalogue.layout)
	terrain.take_ground(input)
	var worked_before: int = int(terrain.stats.get("offsets_worked_out", 0))
	started = Time.get_ticks_usec()
	terrain.build_mask_base(catalogue, app.window, true)
	var base_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	var worked_taken: int = int(terrain.stats.get("offsets_worked_out", 0)) - worked_before
	check(worked_taken == 0, "a base built with the ground's input works no roads' offsets out itself: %d" % worked_taken)
	var taken: Dictionary = snapshot(terrain)
	terrain.take_ground(null)
	terrain.ways._offsets_known.clear()
	terrain.ways._sensitive.clear()
	terrain.ways._offsets_key = ""
	started = Time.get_ticks_usec()
	terrain.build_mask_base(catalogue, app.window, true)
	var live_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	var live: Dictionary = snapshot(terrain)
	check(taken["offsets"] == live["offsets"] and taken["roads"] == live["roads"] and taken["mask"] == live["mask"],
		"the base built with the ground's input is the base with the offsets worked out here: %s" % differences(taken, live))
	print("Ground model: a whole build for comparison: level 0 made in %.0f ms (%d rooms), the base worked out in %.0f ms with the roads' offsets from the ground's input (made in %.0f ms off the main thread in a load: %s), %.0f ms working them out here" % [
		level0_ms, (job["ids"] as PackedStringArray).size(), base_ms, float(input.stats["snapshot_ms"]) + float(input.stats["offsets_ms"]),
		input.stats, live_ms])
	for line: String in summary:
		print("Ground model: summary: " + line)

## Discovery mode on with a random half of level 0 known, or off.
func discovery_mode(catalogue: MapCatalogue, rng: RandomNumberGenerator, on: bool) -> void:
	var known: Dictionary = {"1378": {"src": "live"}}
	if on:
		for id: String in app.window.horizon.rooms_on(catalogue, 0):
			if rng.randf() < 0.5:
				known[id] = {"src": "live"}
	app.knowledge.data["rooms"] = known
	app.knowledge.data["exits"] = {}
	app.profile["mode"] = "explorer" if on else "cartographer"
	app.discovery.refresh_discovery(true)
	await settle()
