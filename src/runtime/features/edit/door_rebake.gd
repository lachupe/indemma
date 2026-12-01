class_name DoorRebake
extends RefCounted
## The door re-bake of a hand edit (FEAT.207 step 3; the user, 2026-11-09): saving an overlay that changed a room's door fields
## (door_looks, door_leaves, door_sizes, wall_kit) runs tools/door_rebake.sh for those rooms in the background; when it ends the
## patch it wrote (EdgeWays.PATCH_PATH) is laid over the baked edges table and only those rooms' views are built again. The
## door's look is the bake's, never a guess of the client's: the old look stays until the patch arrives. Where the tool cannot run
## (an exported build, no checkout), a status line says so and nothing else changes.

## The overlay fields a door edit moves.
const FIELDS: Array[String] = ["door_looks", "door_leaves", "door_sizes", "wall_kit"]
const TOOL: String = "door_rebake.sh"

var _snapshot: Dictionary = {}
var _pid: int = -1
var _rooms: Array[String] = []
var _started: int = 0
var _map: MapCatalogue = null

## The door fields of each room of `overlay` as text, {room id: text}: what a later look is held against.
static func snapshot_of(overlay: MapOverlay) -> Dictionary:
	var held: Dictionary = {}
	var rooms: Dictionary = overlay.rooms()
	for id: Variant in rooms:
		var entry: Dictionary = rooms[id]
		var kept: Dictionary = {}
		for field: String in FIELDS:
			if entry.has(field):
				kept[field] = entry[field]
		if not kept.is_empty():
			held[str(id)] = JSON.stringify(kept, "", true)
	return held

## The rooms whose door fields differ between two snapshots, sorted. Pure.
static func touched(before: Dictionary, after: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for id: Variant in after:
		if str(before.get(id, "")) != str(after[id]):
			found.append(str(id))
	for id: Variant in before:
		if not after.has(id):
			found.append(str(id))
	found.sort()
	return found

## The arguments of the tool for `rooms` (tools/door_rebake.sh). Pure.
static func arguments(script: String, rooms: Array[String], map_path: String, overlay_path: String) -> PackedStringArray:
	var made := PackedStringArray([script, "--rooms=" + ",".join(PackedStringArray(rooms))])
	if not map_path.is_empty():
		made.append("--map=" + map_path)
	if not overlay_path.is_empty():
		made.append("--overlay=" + overlay_path)
	return made

## Takes the overlay as the rooms' held state (after a load or a save).
func rebase(overlay: MapOverlay) -> void:
	if overlay == null:
		return
	_snapshot = snapshot_of(overlay)

## Called as the overlay is saved: starts the tool for the rooms whose door fields changed since the last load or save. `tell`
## gets the status line. Does nothing where no door changed.
func on_saved(overlay: MapOverlay, catalogue: MapCatalogue, map_path: String, overlay_path: String, tell: Callable) -> void:
	if overlay == null:
		return
	var fresh: Dictionary = snapshot_of(overlay)
	var rooms: Array[String] = touched(_snapshot, fresh)
	_snapshot = fresh
	if rooms.is_empty():
		return
	if _pid > 0 and OS.is_process_running(_pid):
		tell.call("A door re-bake is still running; save again when it has ended to re-bake these doors.")
		return
	var script: String = ProjectSettings.globalize_path("res://").path_join("tools").path_join(TOOL)
	if not FileAccess.file_exists(script) or OS.get_name() == "Windows":
		tell.call("Doors of %d rooms changed; the door re-bake needs the checkout's tools, so their baked look stays." % rooms.size())
		return
	_pid = OS.create_process("bash", arguments(script, rooms, map_path, overlay_path))
	if _pid <= 0:
		tell.call("The door re-bake could not be started.")
		return
	_rooms = rooms
	_map = catalogue
	_started = int(Time.get_unix_time_from_system())
	tell.call("Re-baking the doors of %d rooms in the background..." % rooms.size())

## Called each frame: when the tool has ended, lays its patch and builds those rooms again. `tell` gets the status line.
func poll(overlay: MapOverlay, window: MapWindow, tell: Callable) -> void:
	if _pid <= 0 or OS.is_process_running(_pid):
		return
	_pid = -1
	var rooms: Array[String] = _rooms
	_rooms = []
	var path: String = EdgeWays.PATCH_PATH
	if not FileAccess.file_exists(path) or FileAccess.get_modified_time(path) < _started:
		tell.call("The door re-bake did not write a patch; the doors keep their baked look.")
		return
	var patch: Variant = JsonFile.read(path)
	var owner: EdgeWays = EdgeWays.of(_map, overlay)
	if not patch is Dictionary or owner == null or not owner.lay_patch(patch as Dictionary):
		tell.call("The door re-bake's patch does not fit the loaded edges; a newer bake supersedes it.")
		return
	# The entrances' refit the tool laid beside the patch (records only: the frames' pieces stand as the last full bake laid them).
	var refit_file: String = EdgeWays.refit_path(path)
	if FileAccess.file_exists(refit_file) and FileAccess.get_modified_time(refit_file) >= _started:
		var refit: Variant = JsonFile.read(refit_file)
		if refit is Dictionary:
			owner.lay_refit(refit as Dictionary)
	if window != null:
		window.rebuild_rooms(rooms)
	tell.call("Doors re-baked for %d rooms." % rooms.size())
