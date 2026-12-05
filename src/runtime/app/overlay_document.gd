class_name OverlayDocument
extends RefCounted


var ports: Contexts
var editor: OverlayEditor
var discovery: DiscoveryController
var walker: Walker
var navigator: Navigator
var camera_controller: CameraController
var startup_watch: StartupWatch

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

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
		load_overlay(OverlaySchema.GAME_OVERLAY)
		return
	ports.map.set_overlay_path(OverlaySchema.GAME_OVERLAY)
	if FileAccess.file_exists(ports.map.map_path()):
		startup_watch.begin_load(ports.map.map_path(), ports.map.overlay_path())
	else:
		ports.ui.tell("Default overlay selected. Choose a map XML.")
		ports.ui.update_status()

static func save_target(path: String) -> String:
	if not ProjectSettings.localize_path(path).begins_with("res://"):
		return path
	return OverlaySchema.EDITS_DIR.path_join(path.get_file())

func save_overlay(path: String) -> bool:
	if ports.map.catalogue() == null or ports.map.loading(): return false
	path = save_target(path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if busy():
		ports.ui.tell("The overlay is still being laid out; save once it is taken up.")
		ports.ui.update_status()
		return false
	var saved: bool = false
	if not path.to_lower().ends_with(".json") or path == ports.map.map_path():
		ports.ui.tell("Choose a separate .json file for the overlay.")
	elif path == ports.map.overlay_path() and overlay_changed_on_disk():
		save_overlay_beside(path)
	elif OverlayIO.save_file(ports.map.overlay(), path) == OK:
		ports.map.set_overlay_path(path)
		note_overlay_on_disk()
		ports.ui.remember_settings()
		ports.ui.tell("Overlay saved to " + path)
		editor.mark_saved()
		saved = true
	else:
		ports.ui.tell("Could not save overlay.")
	ports.ui.update_status()
	return saved

func overlay_changed_on_disk() -> bool:
	if str(_overlay_on_disk.get("path", "")) != ports.map.overlay_path() or not FileAccess.file_exists(ports.map.overlay_path()):
		return false
	return FileAccess.get_md5(ports.map.overlay_path()) != str(_overlay_on_disk.get("md5", ""))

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


var overlay_watch_seconds: float = 1.0
var overlay_watch_due: float = 0.0
var _overlay_on_disk: Dictionary = {}
var disk_changed: Dictionary = {}
var _overlay_unreadable: String = ""

static func file_stamp(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var size: int = file.get_length()
	file.close()
	return {"time": FileAccess.get_modified_time(path), "size": size}

func note_overlay_on_disk() -> void:
	var stamp: Dictionary = file_stamp(ports.map.overlay_path())
	stamp["path"] = ports.map.overlay_path()
	stamp["md5"] = FileAccess.get_md5(ports.map.overlay_path()) if stamp.has("size") else ""
	_overlay_on_disk = stamp
	disk_changed = {}
	_overlay_unreadable = ""
	editor.refresh()

func watch_overlay(delta: float) -> void:
	if overlay_worker != null and not overlay_worker.is_alive():
		settle()
	overlay_watch_due -= delta
	if overlay_watch_due > 0.0:
		return
	overlay_watch_due = overlay_watch_seconds
	if ports.map.loading() or ports.map.catalogue() == null or ports.map.overlay_path().is_empty() or overlay_worker != null:
		return
	if str(_overlay_on_disk.get("path", "")) != ports.map.overlay_path():
		note_overlay_on_disk()
		return
	var now: Dictionary = file_stamp(ports.map.overlay_path())
	if now.is_empty() or (TypedRead.int_of(now, "time") == TypedRead.int_of(_overlay_on_disk, "time", -1) and TypedRead.int_of(now, "size") == TypedRead.int_of(_overlay_on_disk, "size", -1)):
		return
	_overlay_on_disk["time"] = now["time"]
	_overlay_on_disk["size"] = now["size"]
	var md5: String = FileAccess.get_md5(ports.map.overlay_path())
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

var overlay_worker: Thread = null
var _job: Dictionary = {}

func busy() -> bool:
	return overlay_worker != null

func settle() -> void:
	if overlay_worker == null:
		return
	FrameBudget.begin(&"overlay.wait")
	var result: Dictionary = overlay_worker.wait_to_finish()
	FrameBudget.end()
	overlay_worker = null
	adopt_laid_out(result)

func take_overlay_laid_out() -> void:
	settle()
	_lay_out("disk", null, Callable(), false)

func _lay_out(kind: String, candidate: MapOverlay, then: Callable, wait: bool) -> void:
	var map: MapCatalogue = ports.map.catalogue()
	var path: String = ports.map.overlay_path()
	_job = {"kind": kind, "then": then}
	overlay_worker = Workers.thread(func() -> Dictionary:
		var overlay: MapOverlay = candidate
		if overlay == null:
			overlay = MapOverlay.new()
			overlay.seeding = RoomSeeding.seeded_items
			if not OverlayIO.load_files(overlay, OverlayIO.stack(path), map):
				return {"error": overlay.error, "catalogue": map, "path": path}
		return {"overlay": overlay, "stale": overlay.check_edits(map), "catalogue": map, "path": path})
	if wait or map.rooms.size() < 2000:
		settle()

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
	take_up(loaded)
	editor.forget()
	if kind == "disk":
		note_overlay_on_disk()
		ports.ui.tell("Overlay reloaded from disk." + stale_notice(TypedRead.dict(result, "stale")))
		ports.ui.console.write_notice("Overlay reloaded from disk.")
		ports.ui.update_status()
	elif then.is_valid():
		then.call(true, result.get("stale", {}))

func take_up(overlay: MapOverlay) -> void:
	FrameBudget.begin(&"overlay.take_up")
	take_up_now(overlay)
	FrameBudget.end()

func take_up_now(overlay: MapOverlay) -> void:
	ports.map.set_overlay(overlay)
	ports.map.window().overlay = ports.map.overlay()
	OverlayRelayout.take_up(ports.editor, overlay, true, true)

func reload_overlay_from_disk() -> void:
	editor.confirm_discard(func() -> void: take_overlay_from_disk(), "reload the overlay from disk")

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

func keep_room_props() -> void:
	if ports.map.catalogue() == null or ports.map.loading(): return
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
	var before: Dictionary = ports.map.overlay().room_entry(ports.body_view.current)
	var patch: Dictionary = before.duplicate(true)
	var indoor_now: bool = ports.map.window().views[ports.body_view.current].indoor if ports.map.window().views.has(ports.body_view.current) \
		else MapPresentation.is_indoor(ports.map.catalogue(), ports.map.overlay(), ports.body_view.current)
	patch["environment"] = "outdoor" if indoor_now else "interior"
	var server: String = str(ports.map.catalogue().rooms[ports.body_view.current]["server_id"])
	if not server.is_empty():
		patch["server_id"] = server
	editor.commit(ports.body_view.current, before, patch, "Indoor / outdoor")
	ports.ui.tell("Current room appearance changed. Save overlay to keep it.")
	ports.ui.update_status()

static func stale_notice(report: Dictionary) -> String:
	var count: int = TypedRead.int_of(report, "missing") + TypedRead.int_of(report, "changed")
	if count == 0:
		return ""
	return " %d overlay changes in %d rooms no longer match what they were made to; the editor (Developer › Edit the overlay) shows them." % [
		count, TypedRead.arr(report, "rooms").size()]

func adopt_overlay(candidate: MapOverlay, then: Callable = Callable(), wait: bool = false) -> void:
	settle()
	editor.forget()
	_lay_out("adopt", candidate, then, wait)

func room_changed(id: String) -> void:
	if ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(id):
		return
	ports.ui.hud.minimap.invalidate()
	if id == ports.body_view.body_room:
		if ports.body.actor.motion == null or not ports.body.actor.motion.is_running():
			ports.body.actor.snap(walker.player_spot(id, ports.body.came_from()))
		navigator.place_people(id)
	if id == ports.body_view.current:
		if RoomSky.look_sky_of(ports.map.catalogue(), ports.map.overlay(), id) != ports.ui.lighting.sky:
			ports.ui.lighting.enter(ports.map.catalogue(), ports.map.overlay(), id, true)
		ports.ui.update_room_details()
	ports.ui.update_status()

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

func toggle_editor() -> void:
	if discovery.discovery_enabled():
		ports.ui.flash("Turn off Discovery mode in the Map menu to edit the map.")
		return
	if not editor.enabled:
		camera_controller.set_first_person(false)
	editor.toggle()
