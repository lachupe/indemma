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
	OverlayEdits.revert(ports.map.overlay())
	editor.forget()
	ports.map.set_overlay_path(path)
	note_overlay_on_disk()
	ports.ui.remember_settings()
	editor.offer_recovery()
	ports.ui.tell("Edits go to %s; the map shows that layer after the next bake." % path)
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
	var saved: bool = false
	if not path.to_lower().ends_with(".json") or path == ports.map.map_path():
		ports.ui.tell("Choose a separate .json file for the overlay.")
	elif path == ports.map.overlay_path() and overlay_changed_on_disk():
		save_overlay_beside(path)
	elif OverlayEdits.save(ports.map.overlay(), path) == OK:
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
	var wrote: bool = OverlayEdits.save(ports.map.overlay(), beside) == OK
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
	overlay_watch_due -= delta
	if overlay_watch_due > 0.0:
		return
	overlay_watch_due = overlay_watch_seconds
	if ports.map.loading() or ports.map.catalogue() == null or ports.map.overlay_path().is_empty():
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
		note_overlay_on_disk()
		ports.ui.tell("The overlay file changed on disk; the map shows it after the next bake.")
		ports.ui.update_status()
		return
	disk_changed = {"time": now["time"], "size": now["size"], "md5": md5}
	ports.ui.tell("The overlay file changed on disk, and there are unsaved changes here: the editor's File section offers Reload from disk and Keep mine.")
	ports.ui.console.write_notice(ports.ui.notice(), "#c4a000")
	editor.refresh()
	ports.ui.update_status()

func take_overlay_from_disk() -> bool:
	OverlayEdits.revert(ports.map.overlay())
	editor.forget()
	note_overlay_on_disk()
	ports.ui.tell("The changes here were dropped; the map shows the file on disk after the next bake.")
	ports.ui.console.write_notice(ports.ui.notice())
	ports.ui.update_status()
	return true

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
		else BakedRooms.indoor(ports.map.catalogue(), ports.body_view.current)
	patch["environment"] = "outdoor" if indoor_now else "interior"
	var server: String = str(ports.map.catalogue().rooms[ports.body_view.current]["server_id"])
	if not server.is_empty():
		patch["server_id"] = server
	editor.commit(ports.body_view.current, before, patch, "Indoor / outdoor")
	ports.ui.tell("Current room appearance changed. Save overlay to keep it.")
	ports.ui.update_status()

func room_changed(id: String) -> void:
	if ports.map.catalogue() == null or not ports.map.catalogue().rooms.has(id):
		return
	ports.ui.hud.minimap.invalidate()
	if id == ports.body_view.body_room:
		if ports.body.actor.motion == null or not ports.body.actor.motion.is_running():
			ports.body.actor.snap(walker.player_spot(id, ports.body.came_from()))
		navigator.place_people(id)
	if id == ports.body_view.current:
		if BakedRooms.look_sky(ports.map.catalogue(), id) != ports.ui.lighting.sky:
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
