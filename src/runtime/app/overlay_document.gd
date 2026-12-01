class_name OverlayDocument
extends RefCounted

# The overlay the explorer (src/runtime/app/map_explorer.gd) has open, as a document: loaded, saved -- beside the file when
# the file changed on disk since it was read --, watched on disk and taken up again when it changes there, adopted in
# place of the one in use, and the overlay's menu actions (the editor, the props, indoor or outdoor). Moved out of the
# explorer as it was (docs/current/architecture.md, "Split files"), with the state only it keeps: the watch's stamps and the
# thread that lays a changed file out. The overlay, the catalogue and the window stay the explorer's, which the rest of
# the game reads.

## The explorer's ports (Contexts, ARCH.17): the map, the body, the HUD and the editors' context.
var ports: Contexts
## The peers it calls, set once by ExplorerRoot.wire_controllers().
var editor: OverlayEditor
var discovery: DiscoveryController
var walker: Walker
var navigator: Navigator
var camera_controller: CameraController
var startup_watch: StartupWatch
## The door re-bake of a hand door edit (FEAT.207 step 3).
var door_rebake := DoorRebake.new()

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

## Lets go of the peers and the ports, which hold the lifecycle that holds this (a cycle otherwise).
func release() -> void:
	editor = null
	discovery = null
	walker = null
	navigator = null
	camera_controller = null
	startup_watch = null
	ports = null

func load_overlay(path: String) -> void:
	if ports.map.catalogue() == null or ports.map.loading(): return
	var candidate := MapOverlay.new()
	candidate.seeding = RoomSeeding.seeded_items
	if not OverlayIO.load_files(candidate, OverlayIO.stack(path), ports.map.catalogue()):
		ports.ui.tell(candidate.error)
		ports.ui.update_status()
		return
	# Laid out on a thread (adopt_overlay()): the file becomes the one open once it is taken up, so that the watch and
	# a save meanwhile still mean the file in use.
	adopt_overlay(candidate, func(done: bool, stale: Dictionary) -> void:
		if not done:
			ports.ui.tell("The overlay was not loaded: a map load came first.")
			ports.ui.update_status()
			return
		ports.map.set_overlay_path(path)
		note_overlay_on_disk()
		ports.ui.remember_settings()
		editor.offer_recovery()
		ports.ui.tell("Overlay loaded. %d unresolved room references." % candidate.warnings.size())
		ports.ui.tell(ports.ui.notice() + (stale_notice(stale)))
		ports.ui.update_status())
	if busy():
		ports.ui.tell("Laying the map out for the overlay...")
		ports.ui.update_status()

func reset_overlay() -> void:
	if ports.map.loading(): return
	if ports.map.catalogue() != null:
		# The path becomes the open one once the overlay is taken up (load_overlay()).
		load_overlay(OverlaySchema.GAME_OVERLAY)
		return
	# The game's own overlay, read from res:// (a save goes to the user folder: save_target()).
	ports.map.set_overlay_path(OverlaySchema.GAME_OVERLAY)
	if FileAccess.file_exists(ports.map.map_path()):
		startup_watch.begin_load(ports.map.map_path(), ports.map.overlay_path())
	else:
		ports.ui.tell("Default overlay selected. Choose a map XML.")
		ports.ui.update_status()

## Where a save of `path` is written: the user folder (OverlaySchema.EDITS_DIR) for a file of the project (res://, also
## by its absolute path in a checkout), else the path itself. No build writes the checkout (ADR 0183): the game's own
## overlay ships read-only, and the props editor's changes to it are this machine's own file.
static func save_target(path: String) -> String:
	if not ProjectSettings.localize_path(path).begins_with("res://"):
		return path
	return OverlaySchema.EDITS_DIR.path_join(path.get_file())

## Writes the overlay being edited -- only the edited file's own layer, never the regions and
## readings under it -- to save_target(), and says whether it could.
func save_overlay(path: String) -> bool:
	if ports.map.catalogue() == null or ports.map.loading(): return false
	path = save_target(path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if busy():
		# The overlay in use is about to give way to the one being laid out (adopt_overlay()): written now, it would
		# be the old one, under the file the new one may take.
		ports.ui.tell("The overlay is still being laid out; save once it is taken up.")
		ports.ui.update_status()
		return false
	var saved: bool = false
	if not path.to_lower().ends_with(".json") or path == ports.map.map_path():
		ports.ui.tell("Choose a separate .json file for the overlay.")
	elif path == ports.map.overlay_path() and overlay_changed_on_disk():
		# Changed since the game read or wrote it, and the watch has not taken it up yet: the user plays from
		# the checkout other sessions land in, and a newer file is never written over (the user, 2026-09-30).
		save_overlay_beside(path)
	elif OverlayIO.save_file(ports.map.overlay(), path) == OK:
		ports.map.set_overlay_path(path)
		door_rebake.on_saved(ports.map.overlay(), ports.map.catalogue(), ports.map.map_path(), path, ports.ui.tell)
		# The game's own save, which the file watch must not take for a change made elsewhere.
		note_overlay_on_disk()
		ports.ui.remember_settings()
		ports.ui.tell("Overlay saved to " + path)
		editor.mark_saved()
		saved = true
	else:
		ports.ui.tell("Could not save overlay.")
	ports.ui.update_status()
	return saved

## Whether the open overlay file holds something else than the game last read or wrote (or kept, by Keep mine).
func overlay_changed_on_disk() -> bool:
	if str(_overlay_on_disk.get("path", "")) != ports.map.overlay_path() or not FileAccess.file_exists(ports.map.overlay_path()):
		return false
	return FileAccess.get_md5(ports.map.overlay_path()) != str(_overlay_on_disk.get("md5", ""))

## A save that found the file changed on disk: the file stays as it is, the game's version is written beside it
## (`<name>.game-<time>.json`), the change is told of as the watch tells of one, and the editor keeps its changes
## unsaved, so Reload from disk or Keep mine (then a save) decides.
func save_overlay_beside(path: String) -> void:
	var beside: String = "%s.game-%s.json" % [path.get_basename(), Time.get_datetime_string_from_system().replace(":", "-")]
	var wrote: bool = OverlayIO.save_file(ports.map.overlay(), beside) == OK
	var stamp: Dictionary = file_stamp(path)
	disk_changed = {"time": stamp.get("time", 0), "size": stamp.get("size", 0), "md5": FileAccess.get_md5(path)}
	ports.ui.tell("The overlay file changed on disk since the game read it, so it was not written over. %s The editor's File section offers Reload from disk and Keep mine." % (
		("The game's version is in " + beside + ".") if wrote else "The game's version could not be written beside it either."))
	ports.ui.console.write_notice(ports.ui.notice(), "#c4a000")
	push_warning(ports.ui.notice())
	editor.refresh()

# -- The overlay file on disk ------------------------------------------------------------------
#
# The explorer keeps the overlay in memory and writes it only when saved, while a tool, a text editor or
# the AI may change the file meanwhile, and the next save wrote over what they did. So the open overlay
# file is looked at about once a second. Changed on disk with nothing unsaved here, it is taken up at once,
# through adopt_overlay() as any overlay loaded is; with unsaved changes the command line says so once,
# and the editor's File section offers Reload from disk and Keep mine. A change is told by the file's
# modified time and size and confirmed by an md5 of what it holds, so that the game's own save, noted as
# it is written, is never taken for one.

## How often the open overlay file is looked at, in seconds.
var overlay_watch_seconds: float = 1.0
var overlay_watch_due: float = 0.0
## The open overlay file as the game last read or wrote it: {"path", "time", "size", "md5"}.
var _overlay_on_disk: Dictionary = {}
## A change on disk seen while there were unsaved changes here, {"time", "size", "md5"}, until Reload from
## disk or Keep mine answers it; empty while there is none.
var disk_changed: Dictionary = {}
## The md5 of a file on disk that could not be read, so that a broken file is said once.
var _overlay_unreadable: String = ""

## A file's modified time and size, without reading it; {} where it cannot be opened.
static func file_stamp(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var size: int = file.get_length()
	file.close()
	return {"time": FileAccess.get_modified_time(path), "size": size}

## Notes the open overlay file as it is on disk now, as the game has just read or written it: what the
## watch compares with.
func note_overlay_on_disk() -> void:
	var stamp: Dictionary = file_stamp(ports.map.overlay_path())
	door_rebake.rebase(ports.map.overlay())
	stamp["path"] = ports.map.overlay_path()
	stamp["md5"] = FileAccess.get_md5(ports.map.overlay_path()) if stamp.has("size") else ""
	_overlay_on_disk = stamp
	disk_changed = {}
	_overlay_unreadable = ""
	editor.refresh()

## Looks at the open overlay file, every overlay_watch_seconds: see the section's head.
func watch_overlay(delta: float) -> void:
	door_rebake.poll(ports.map.overlay(), ports.map.window(), ports.ui.tell)
	# The file taken up on a thread (take_overlay_laid_out()) is swapped in once laid out.
	if overlay_worker != null and not overlay_worker.is_alive():
		settle()
	overlay_watch_due -= delta
	if overlay_watch_due > 0.0:
		return
	overlay_watch_due = overlay_watch_seconds
	if ports.map.loading() or ports.map.catalogue() == null or ports.map.overlay_path().is_empty() or overlay_worker != null:
		return
	# Another file opened since -- a map loaded with its overlay -- is noted as it is, not taken for a change.
	if str(_overlay_on_disk.get("path", "")) != ports.map.overlay_path():
		note_overlay_on_disk()
		return
	var now: Dictionary = file_stamp(ports.map.overlay_path())
	if now.is_empty() or (TypedRead.int_of(now, "time") == TypedRead.int_of(_overlay_on_disk, "time", -1) and TypedRead.int_of(now, "size") == TypedRead.int_of(_overlay_on_disk, "size", -1)):
		return
	_overlay_on_disk["time"] = now["time"]
	_overlay_on_disk["size"] = now["size"]
	var md5: String = FileAccess.get_md5(ports.map.overlay_path())
	# Touched but holding what it held, a change told of already, or one that could not be read: nothing new.
	if md5 == str(_overlay_on_disk.get("md5", "")) or md5 == str(disk_changed.get("md5", "")) or md5 == _overlay_unreadable:
		return
	if not editor.dirty:
		take_overlay_laid_out()
		return
	disk_changed = {"time": now["time"], "size": now["size"], "md5": md5}
	ports.ui.tell("The overlay file changed on disk, and there are unsaved changes here: the editor's File section offers Reload from disk and Keep mine.")
	ports.ui.console.write_notice(ports.ui.notice(), "#c4a000")
	editor.refresh()
	ports.ui.update_status()

## Takes the open overlay file up as it is on disk, through adopt_overlay(), in place of what the editor
## held, and says so. False, said once, where the file cannot be read: caught half written, or broken by
## hand.
func take_overlay_from_disk() -> bool:
	var candidate := MapOverlay.new()
	candidate.seeding = RoomSeeding.seeded_items
	if not OverlayIO.load_files(candidate, OverlayIO.stack(ports.map.overlay_path()), ports.map.catalogue()):
		_overlay_unreadable = FileAccess.get_md5(ports.map.overlay_path())
		ports.ui.tell("The overlay file changed on disk and could not be read: " + candidate.error)
		ports.ui.console.write_notice(ports.ui.notice(), "#c4a000")
		ports.ui.update_status()
		return false
	adopt_overlay(candidate, func(done: bool, stale: Dictionary) -> void:
		if not done:
			return
		note_overlay_on_disk()
		ports.ui.tell("Overlay reloaded from disk." + stale_notice(stale))
		ports.ui.console.write_notice("Overlay reloaded from disk.")
		ports.ui.update_status())
	return true

## The thread laying the map out again for an overlay -- the file changed on disk (take_overlay_laid_out()) or one
## adopted in place of the one in use (adopt_overlay()) --, or null. One at a time: a new one waits for the one running.
var overlay_worker: Thread = null
## What the running thread was started for, read when its result is taken up (adopt_laid_out()): "kind" ("disk" or
## "adopt"), "from" (the catalogue's layout it was laid out from) and "then" (the adopt's caller's continuation).
var _job: Dictionary = {}

## Whether an overlay is being laid out on its thread, the one in use still drawn meanwhile: the editor does not edit
## and a save does not write until it is taken up.
func busy() -> bool:
	return overlay_worker != null

## Waits for the overlay being laid out, if any, and takes it up now: before another is started, before Discovery mode
## is configured (its policy is read on the thread), and where a caller -- a test, a tool -- needs it in place.
func settle() -> void:
	if overlay_worker == null:
		return
	# A wait where the thread still works: the layout laid out, on the main thread's time.
	FrameBudget.begin(&"overlay.wait")
	var result: Dictionary = overlay_worker.wait_to_finish()
	FrameBudget.end()
	overlay_worker = null
	adopt_laid_out(result)

## take_overlay_from_disk() for a change on disk the watch found with nothing unsaved here, with its data half on a
## thread, as a load's is (begin_load()): the file read, the decks, the spaces and the raised rooms laid out on a
## layout of their own and the water's way worked out, while the game goes on; taken up in the frame it is done
## (adopt_laid_out()). Done on the main thread, every merge that touched the overlay froze a running game for
## 1.3-2.1 s (the review, 2026-09-30: apply_spaces 705-739 ms, the distant map 611-629, SpaceElevation.solve 398-406).
## A small map -- the tests' -- is laid out at once.
func take_overlay_laid_out() -> void:
	settle()
	_lay_out("disk", null, Callable(), false)

## Starts the thread that lays the catalogue out again for `candidate`, or for the open file read on the thread where it
## is null (a change on disk), and takes the result up at once on a small map or where `wait` asks.
func _lay_out(kind: String, candidate: MapOverlay, then: Callable, wait: bool) -> void:
	var map: MapCatalogue = ports.map.catalogue()
	var path: String = ports.map.overlay_path()
	# Laid out again on a layout of its own (OverlayRelayout.options()); the hand's changes are checked below as they
	# always were here. The ways into the spaces entered by a way up or down are worked out on the thread for the new
	# layout as a load's are (begin_load()), not with Discovery mode on. The rules they read are made here first.
	var opts: LayoutPipeline.Options = OverlayRelayout.options(map, ports.map.window(),
		not discovery.discovery_enabled() and not map.discovery.enabled)
	LayoutPipeline.warm()
	_job = {"kind": kind, "from": map.layout, "then": then}
	overlay_worker = Workers.thread(func() -> Dictionary:
		var overlay: MapOverlay = candidate
		if overlay == null:
			overlay = MapOverlay.new()
			overlay.seeding = RoomSeeding.seeded_items
			if not OverlayIO.load_files(overlay, OverlayIO.stack(path), map):
				return {"error": overlay.error, "catalogue": map, "path": path}
		var laid: LayoutPipeline.LayoutResult = LayoutPipeline.relayout(map, overlay, opts)
		return {"overlay": overlay, "stale": overlay.check_edits(map), "catalogue": map, "path": path, "laid": laid})
	if wait or map.rooms.size() < 2000:
		settle()

## Takes up what _lay_out() laid out (settle()). For another map since, or a map being loaded, nothing (the adopt's
## caller told so). A change on disk ("disk") is taken up only for the file still open, and, changed here meanwhile,
## is told of instead, as the watch tells of one found with changes unsaved; an overlay adopted is taken up whatever
## the editor holds, its caller having asked. Where the catalogue's layout moved on meanwhile (a geometry edit taken
## up), the overlay is laid out again from that one, at once, never committed over it.
func adopt_laid_out(result: Dictionary) -> void:
	var job: Dictionary = _job
	_job = {}
	var kind: String = str(job.get("kind", "disk"))
	var then: Callable = job.get("then", Callable())
	if not is_same(result.get("catalogue"), ports.map.catalogue()) or ports.map.loading():
		if then.is_valid():
			then.call(false, {})
		return
	if kind == "disk":
		if str(result.get("path", "")) != ports.map.overlay_path():
			return
		if result.has("error"):
			_overlay_unreadable = FileAccess.get_md5(ports.map.overlay_path())
			ports.ui.tell("The overlay file changed on disk and could not be read: " + str(result["error"]))
			ports.ui.console.write_notice(ports.ui.notice(), "#c4a000")
			ports.ui.update_status()
			return
		if editor.dirty:
			var stamp: Dictionary = file_stamp(ports.map.overlay_path())
			disk_changed = {"time": stamp.get("time", 0), "size": stamp.get("size", 0), "md5": FileAccess.get_md5(ports.map.overlay_path())}
			ports.ui.tell("The overlay file changed on disk, and there are unsaved changes here: the editor's File section offers Reload from disk and Keep mine.")
			ports.ui.console.write_notice(ports.ui.notice(), "#c4a000")
			editor.refresh()
			ports.ui.update_status()
			return
	var loaded: MapOverlay = result["overlay"]
	if job.has("from") and not is_same(ports.map.catalogue().layout, job["from"]):
		# Its layout shares the old one's counts of changes (MapLayout.share_caches()), so committed now it could pass
		# for the newer one: laid out again from the layout in use, waited for (rare).
		_lay_out(kind, loaded, then, true)
		return
	var laid: LayoutPipeline.LayoutResult = result["laid"]
	take_up(loaded, laid)
	editor.forget()
	if kind == "disk":
		note_overlay_on_disk()
		ports.ui.tell("Overlay reloaded from disk." + stale_notice(TypedRead.dict(result, "stale")))
		ports.ui.console.write_notice("Overlay reloaded from disk.")
		ports.ui.update_status()
	elif then.is_valid():
		then.call(true, result.get("stale", {}))

## The overlay and its layout made the explorer's in place of the ones in use, as a fresh load of it would draw them.
func take_up(overlay: MapOverlay, laid: LayoutPipeline.LayoutResult) -> void:
	FrameBudget.begin(&"overlay.take_up") # Named in the long-frame log, with the layout's commit inside it.
	take_up_now(overlay, laid)
	FrameBudget.end()

func take_up_now(overlay: MapOverlay, laid: LayoutPipeline.LayoutResult) -> void:
	ports.map.set_overlay(overlay)
	ports.map.window().overlay = ports.map.overlay()
	# The rest is the editor's step's take-up too (OverlayRelayout.take_up()), here with the minimap drawn again and the
	# distant map made over frames.
	OverlayRelayout.take_up(ports.editor, laid, true, true)

## Reload from disk, in the editor's File section: the file as it is on disk, in place of the unsaved
## changes here, after the usual question.
func reload_overlay_from_disk() -> void:
	editor.confirm_discard(func() -> void: take_overlay_from_disk(), "reload the overlay from disk")

## Keep mine, in the editor's File section: the change on disk is seen, the unsaved changes here stay,
## and the next save writes over the file.
func keep_unsaved_overlay() -> void:
	var stamp: Dictionary = file_stamp(ports.map.overlay_path())
	stamp["path"] = ports.map.overlay_path()
	stamp["md5"] = FileAccess.get_md5(ports.map.overlay_path()) if stamp.has("size") else ""
	_overlay_on_disk = stamp
	disk_changed = {}
	ports.ui.tell("Kept the changes here; the next save writes over the overlay file on disk.")
	ports.ui.console.write_notice(ports.ui.notice())
	editor.refresh()
	ports.ui.update_status()

## Writes what the props layer holds for the current room into the overlay as the room's own entry,
## where it can be edited by hand and saved.
func keep_room_props() -> void:
	if ports.map.catalogue() == null or ports.map.loading(): return
	# Baked into a copy and put back, so that the change is made through the editor's history
	# and can be undone like any other.
	var before: Dictionary = ports.map.overlay().room_entry(ports.body_view.current)
	var counts: Dictionary = ports.map.overlay().bake_rooms(ports.map.catalogue(), [ports.body_view.current], true)
	var after: Dictionary = ports.map.overlay().room_entry(ports.body_view.current)
	ports.map.overlay().set_room_entry(ports.body_view.current, before)
	editor.commit(ports.body_view.current, before, after, "Keep room props")
	if TypedRead.int_of(counts, "written") > 0:
		ports.ui.tell("Room props written to the overlay entry. Save overlay to keep them.")
	elif TypedRead.int_of(counts, "cleared") > 0:
		ports.ui.tell("The props layer holds no props for the room; its kept entry was cleared. Save overlay to keep that.")
	else:
		ports.ui.tell("The props layer holds no props for the room; nothing to write.")
	ports.ui.update_room_details()

func cycle_environment() -> void:
	if ports.map.catalogue() == null or ports.map.loading(): return
	# Authored overrides are keyed by the map file's own room id, which is what an author
	# reads off a room. The server id is recorded alongside so that a later reimport can
	# tell whether that id still means this room.
	var before: Dictionary = ports.map.overlay().room_entry(ports.body_view.current)
	var patch: Dictionary = before.duplicate(true)
	# A room of an open space (a perch) has no view of its own in the window: its miniature draws it.
	var indoor_now: bool = ports.map.window().views[ports.body_view.current].indoor if ports.map.window().views.has(ports.body_view.current) \
		else MapPresentation.is_indoor(ports.map.catalogue(), ports.map.overlay(), ports.body_view.current)
	patch["environment"] = "outdoor" if indoor_now else "interior"
	var server: String = str(ports.map.catalogue().rooms[ports.body_view.current]["server_id"])
	if not server.is_empty():
		patch["server_id"] = server
	editor.commit(ports.body_view.current, before, patch, "Indoor / outdoor")
	ports.ui.tell("Current room appearance changed. Save overlay to keep it.")
	ports.ui.update_status()

## What the load's check of the hand's changes found, as a sentence for the notice, or nothing.
static func stale_notice(report: Dictionary) -> String:
	var count: int = TypedRead.int_of(report, "missing") + TypedRead.int_of(report, "changed")
	if count == 0:
		return ""
	return " %d overlay changes in %d rooms no longer match what they were made to; the editor (Developer › Edit the overlay) shows them." % [
		count, TypedRead.arr(report, "rooms").size()]

## Takes an overlay in place of the one in use: what loading another overlay, going back to the default one and
## restoring unsaved changes after a crash all do. Laid out as a fresh load of it lays it out (LayoutPipeline.relayout(),
## package D6), on a thread while the game goes on, and taken up in place in the frame it is done (adopt_laid_out()):
## the ground floor kept where the overlay leaves it, the rooms built again over frames nearest first, the minimap
## started over from it, and the rooms stood in and looked at put through room_changed like any edited room, for the
## light, the spots and the room panel. Until then the one in use stays drawn; the editor's steps of it are forgotten
## now, and it neither edits nor saves meanwhile (busy()). Whatever file it is saved to is the caller's to say, in
## `then`: func(done: bool, stale: Dictionary), called once taken up (done, with MapOverlay.check_edits()' report) or
## given way to a map load (not done). A small map, or `wait`, takes it up before this returns.
func adopt_overlay(candidate: MapOverlay, then: Callable = Callable(), wait: bool = false) -> void:
	settle()
	editor.forget()
	_lay_out("adopt", candidate, then, wait)

## Called by the editor once one of a room's entries has changed, and the room rebuilt, and by
## adopt_overlay once every room has. Everything outside the room's own build that reads the
## overlay is brought up to date here: the minimap's squares, where the player and the crowd
## stand, and the light, which follows whether the room is indoors or out and its own sky.
func room_changed(id: String) -> void:
	if ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(id):
		return
	ports.ui.hud.minimap.invalidate()
	if id == ports.body_view.body_room:
		# The spots may have moved: the player stands on theirs, the crowd around theirs.
		if ports.body.actor.motion == null or not ports.body.actor.motion.is_running():
			ports.body.actor.snap(walker.player_spot(id, ports.body.came_from()))
		navigator.place_people(id)
	if id == ports.body_view.current:
		# At once, as for a relocation: nothing walked anywhere, the room only became another. Only
		# when its sky did, though: an edit that leaves it under the same sky -- a prop nudged, a
		# word changed -- leaves the light alone, and a blend under way, through a door or into
		# the weather, runs on.
		if RoomSky.look_sky_of(ports.map.catalogue(), ports.map.overlay(), id) != ports.ui.lighting.sky:
			ports.ui.lighting.enter(ports.map.catalogue(), ports.map.overlay(), id, true)
		ports.ui.update_room_details()
	ports.ui.update_status()

## What the props layer holds for the room, and what put each prop there, so the layer can be judged against the prose.
func props_text() -> String:
	if ports.map.catalogue() == null or ports.body_view.current.is_empty():
		return "No room."
	var items: Array[Dictionary] = ports.map.overlay().baked_items(ports.map.catalogue(), ports.body_view.current,
		ports.map.overlay().resolve(ports.map.catalogue(), ports.body_view.current))
	if items.is_empty():
		return "The props layer holds no props for this room."
	var lines: PackedStringArray = []
	for item: Dictionary in items:
		lines.append("%s · %s (%s): %s" % [item["prop"], item.get("builder", ""), item.get("origin", ""), item.get("evidence", "")])
	return "Props from the props layer:\n" + "\n".join(lines)

func show_props_report() -> void:
	ports.ui.props_report.dialog_text = props_text()
	ports.ui.props_report.popup_centered(Vector2i(560, 360))

## The overlay editor picks with the map camera, so it takes the view back to the map.
func toggle_editor() -> void:
	if discovery.discovery_enabled():
		ports.ui.flash("Turn off Discovery mode in the Map menu to edit the map.")
		return
	if not editor.enabled:
		camera_controller.set_first_person(false)
	editor.toggle()
