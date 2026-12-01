class_name MapeditRequest
extends RefCounted

# #createticket: a map request goes only to the Indemma project's Worker (FEAT.280); nothing is written on this machine but
# FindsShare's outbox, which holds it until the upload succeeds. Filing does not edit the overlay: capture() snapshots the
# room context, then `send` (FindsShare.queue_request(), wired in explorer_root.gd) queues it, or offers the data collection
# program to a player not in it (FEAT.281), and says what became of it.
const DESCRIPTION_LIMIT: int = 4096
## Takes one captured request; answers {ok, message}: FindsShare.queue_request() in the game, a stand-in in tests.
var send: Callable = Callable()

static func capture(description: String, catalogue: MapCatalogue, selected: GeometryOps.Selection,
		overlay_path: String = "") -> Dictionary:
	if description.strip_edges().is_empty():
		return {"ok": false, "message": "#createticket needs a description of the bug or request."}
	if description.length() > DESCRIPTION_LIMIT:
		return {"ok": false, "message": "keep the mapedit description under %d characters." % DESCRIPTION_LIMIT}
	if catalogue == null or catalogue.layout == null:
		return {"ok": false, "message": "no map is loaded for a mapedit request."}
	var chosen: GeometryOps.Selection = selected if selected != null else GeometryOps.Selection.new()
	var ids: Array[String] = chosen.rooms.duplicate()
	var selection_kind: String = "selected"
	if ids.is_empty():
		if catalogue.rooms.has(chosen.looked_at):
			ids.append(chosen.looked_at)
			selection_kind = "viewed"
		elif catalogue.rooms.has(chosen.body):
			ids.append(chosen.body)
			selection_kind = "current"
		else:
			return {"ok": false, "message": "no selected, viewed or current room is available for a mapedit request."}
	var captured: Array[Dictionary] = []
	var seen: Dictionary[String, bool] = {}
	var layout: MapLayout = catalogue.layout
	for id: String in ids:
		if not catalogue.rooms.has(id):
			return {"ok": false, "message": "selected room %s is no longer in the loaded map." % id}
		if not catalogue.mapped(id):
			return {"ok": false, "message": "file requests only for rooms entered while Discovery mode is on."}
		if seen.has(id):
			continue
		seen[id] = true
		var cell: Vector3i = catalogue.coordinate(id)
		var centre: Vector2 = RectIndex.authored_centre(layout, id)
		var dims: Vector2 = RectIndex.authored_dims(layout, id)
		var position: Vector3 = layout.local_position(id)
		captured.append({"key": OverlayKeys.stable_key(catalogue, id), "map_id": id,
			"name": str(catalogue.rooms[id].get("name", "")), "mmapper_cell": [cell.x, cell.y, cell.z],
			"authored": {"frame": str(layout.space_of(id)), "centre": [centre.x, centre.y],
				"storey": RectIndex.authored_storey(layout, id), "size": [dims.x, dims.y]},
			"display": {"frame": str(layout.frame_of(id)), "position": [position.x, position.y, position.z]}})
	var random: PackedByteArray = Crypto.new().generate_random_bytes(16)
	if random.size() != 16:
		return {"ok": false, "message": "could not create a unique mapedit request identity."}
	return {"ok": true, "request": {"schema_version": 1, "request_id": random.hex_encode(),
		"created_at": Time.get_datetime_string_from_system(true) + "Z", "description": description,
		"map": {"source": catalogue.source_path.get_file(), "name": catalogue.source_path.get_file(), "sha256": catalogue.source_hash},
		"rooms": captured, "context": {"selection": selection_kind, "viewed_room": chosen.looked_at,
			"current_room": chosen.body, "selected_space": str(chosen.space), "overlay_path": repo_path(overlay_path)}}}

## `path` as the project names it, never one machine's: data/... for the project's files (in the checkout), user://...
## as it is, and only the file's name for anything else. A request is committed as a ticket.
static func repo_path(path: String) -> String:
	var named: String = path
	var project: String = ProjectSettings.globalize_path("res://")
	if named.begins_with(project):
		named = "res://" + named.trim_prefix(project)
	if named.begins_with("res://"):
		return named.trim_prefix("res://")
	return named if named.is_empty() or named.begins_with("user://") else named.get_file()

func submit(description: String, catalogue: MapCatalogue, selected: GeometryOps.Selection,
		overlay_path: String = "") -> Dictionary:
	var captured: Dictionary = capture(description, catalogue, selected, overlay_path)
	if not bool(captured["ok"]):
		return captured
	if not send.is_valid():
		return {"ok": false, "message": "map requests go to the Indemma project, and this client cannot send them."}
	var answer: Dictionary = send.call(captured["request"])
	answer["request_id"] = str(captured["request"]["request_id"])
	return answer
