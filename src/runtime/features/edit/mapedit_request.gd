class_name MapeditRequest
extends RefCounted

# #createticket: a map request goes only to the Indemma project's Worker (FEAT.280); nothing is written on this machine but
# FindsShare's outbox, which holds it until the upload succeeds. Filing does not edit the overlay: capture() snapshots the
# room context, then `send` (FindsShare.queue_request(), wired in explorer_root.gd) queues it, or offers the data collection
# program to a player not in it (FEAT.281), and says what became of it.
# Two kinds (FEAT.505 slice 5b; the user, 2026-12-04: "different types of tickets - bugticket, which collects all this
# info and changerequest, which may be good off with just software version"): a change request (#createticket today)
# carries the request and, in FindsShare's record, the client's version; a bug ticket also carries `system`
# (SystemReport: versions, system, graphics, screen) and `engine_errors` (ErrorRing), both redacted. Only a bug ticket
# carries them (carries_bug_report()); its own button is the next slice.
const DESCRIPTION_LIMIT: int = 4096
## The most bytes a request may reach with its engine errors: under the Worker's 16 KiB a record's payload
## (services/requests-worker MAX_PAYLOAD), so the errors never get a player's request refused.
const REQUEST_BUDGET: int = 12 * 1024
## A request's `kind`: a change request (the default, #createticket) or a bug ticket.
const KIND_CHANGE: String = "change"
const KIND_BUG: String = "bug"
## The bytes the `engine_errors` key and its frame take around the entries (its name, braces, older_dropped's digits).
const ERRORS_FRAME: int = 64
## Takes one captured request; answers {ok, message}: FindsShare.queue_request() in the game, a stand-in in tests.
var send: Callable = Callable()
## The engine's errors of this run (FEAT.505 slice 5b), wired by ExplorerRoot; null leaves requests without them.
var errors: ErrorRing = null

static func capture(description: String, catalogue: MapCatalogue, selected: GeometryOps.Selection,
		overlay_path: String = "", kind: String = KIND_CHANGE) -> Dictionary:
	if kind not in [KIND_CHANGE, KIND_BUG]:
		return {"ok": false, "message": "a request is a change request or a bug ticket, not %s." % kind}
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
	return {"ok": true, "request": {"schema_version": 1, "kind": kind, "request_id": random.hex_encode(),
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

## Whether a request of `kind` carries the system report and the engine's errors: a bug ticket only.
static func carries_bug_report(kind: String) -> bool:
	return kind == KIND_BUG

## A bug ticket's extras, in `request` (nothing for a change request): `system` (SystemReport.collect(versions)) when it
## fits, then `engine_errors` {kept, older_dropped} (ErrorRing.report()), as many of the newest as fit under
## REQUEST_BUDGET: the errors are what is trimmed. Nothing of either when the request alone is over the budget.
static func attach_bug_report(request: Dictionary, ring: ErrorRing, versions: Dictionary) -> void:
	if not carries_bug_report(str(request.get("kind", ""))):
		return
	var system: Dictionary = SystemReport.collect(versions)
	if REQUEST_BUDGET - JSON.stringify(request).to_utf8_buffer().size() - JSON.stringify(system).to_utf8_buffer().size() > ERRORS_FRAME:
		request["system"] = system
	attach_errors(request, ring)

## The engine's errors of this run, redacted (ErrorRing), in a bug ticket as `engine_errors` {kept, older_dropped}, as
## many of the newest as fit under REQUEST_BUDGET; nothing for a change request, without a ring, when the request alone
## is over the budget or no entry fits.
static func attach_errors(request: Dictionary, ring: ErrorRing) -> void:
	if ring == null or not carries_bug_report(str(request.get("kind", ""))):
		return
	var budget: int = REQUEST_BUDGET - JSON.stringify(request).to_utf8_buffer().size() - ERRORS_FRAME
	if budget <= 0:
		return
	var report: Dictionary = ring.report(budget)
	if not report.is_empty():
		request["engine_errors"] = report

func submit(description: String, catalogue: MapCatalogue, selected: GeometryOps.Selection,
		overlay_path: String = "", kind: String = KIND_CHANGE) -> Dictionary:
	var captured: Dictionary = capture(description, catalogue, selected, overlay_path, kind)
	if not bool(captured["ok"]):
		return captured
	if not send.is_valid():
		return {"ok": false, "message": "map requests go to the Indemma project, and this client cannot send them."}
	var request: Dictionary = captured["request"]
	attach_bug_report(request, errors, {"client": FindsShare.client_version(), "world_pack": FindsShare.world_key()})
	var answer: Dictionary = send.call(request)
	answer["request_id"] = str(captured["request"]["request_id"])
	return answer
