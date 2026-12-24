extends "res://tools/perf_tour.gd"

const ARRIVE_S: float = 60.0
const DRAIN_MOST: int = 90
const LOOK_FRAMES: Array[int] = [1, 3]
const FIGURE_SOURCE: String = "figure"

var _warmup: ShaderWarmup = null
var _held: ShaderWarmup = null
var _stop: String = ""
var _frames: int = 0
var _watch: Array[Dictionary] = []
var _met: Dictionary[String, Dictionary] = {}
var _kept_met: Dictionary[String, String] = {}
var _drawn_std: Dictionary[String, bool] = {}
var _kept_size: int = -1
var _looks: int = 0
var _freed_unlooked: int = 0
var _stops_done: int = 0
var _unreached: PackedStringArray = []


func run() -> void:
	label = HeadlessWorld.argument("label", "sweep")
	_limit = float(HeadlessWorld.argument("limit", "21600"))
	arm_limit()
	var stops: PackedStringArray = read_stops(HeadlessWorld.argument("stops", ""))
	if stops.is_empty():
		push_error("warm_sweep: --stops names no file with stops")
		quit(2)
		return
	if not await load_world(stops[0]):
		return
	Engine.max_fps = 0
	_leg = new_stats()
	_warmup = app.startup_watch.warmup
	_held = ShaderWarmup.new()
	_held.read_kinds()
	_held.drawn_kinds()
	for piece: GeometryInstance3D in pieces_under(root):
		look(piece, "")
	node_added.connect(added)
	process_frame.connect(tick)
	for index: int in range(stops.size()):
		await stop_at(stops[index])
		if (index + 1) % 25 == 0:
			print("SWEEP_PROGRESS %s stop=%d/%d kinds=%d" % [label, index + 1, stops.size(), _met.size()])
	node_added.disconnect(added)
	process_frame.disconnect(tick)
	var failed: bool = report(stops.size())
	_held.free()
	quit(1 if failed else 0)


func read_stops(path: String) -> PackedStringArray:
	var found: PackedStringArray = []
	if path.is_empty() or not FileAccess.file_exists(path):
		return found
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		for stop: Variant in (parsed as Dictionary).get("stops", []) as Array:
			found.append(str(stop))
	return found


func pieces_under(node: Node) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	var open: Array[Node] = [node]
	while not open.is_empty():
		var next: Node = open.pop_back()
		if next is GeometryInstance3D:
			found.append(next as GeometryInstance3D)
		open.append_array(next.get_children())
	return found


func stop_at(room: String) -> void:
	_stop = room
	if not app.catalogue.room_table.has(room):
		_unreached.append("%s:no_room" % room)
		return
	if app.body_view.body_room != room:
		go(room, true)
	var there: bool = await until_there(room, ARRIVE_S)
	await until_quiet(ARRIVE_S, "")
	if not there:
		_unreached.append("%s:body_in_%s" % [room, app.body_view.body_room])
	elif not _quiet_reached:
		_unreached.append("%s:not_quiet" % room)
	var waited: int = 0
	while not _watch.is_empty() and waited < DRAIN_MOST:
		await process_frame
		waited += 1
	if not _watch.is_empty():
		_unreached.append("%s:pieces_still_arriving" % room)
	look_at_kept()
	_stops_done += 1


func added(node: Node) -> void:
	if node is GeometryInstance3D:
		var seen: bool = look(node as GeometryInstance3D, _stop)
		_watch.append({"id": node.get_instance_id(), "at": _frames, "seen": seen})


func tick() -> void:
	_frames += 1
	var keep: Array[Dictionary] = []
	for entry: Dictionary in _watch:
		var age: int = _frames - int(entry["at"])
		var piece := instance_from_id(int(entry["id"])) as GeometryInstance3D
		if age in LOOK_FRAMES and piece != null and piece.is_inside_tree():
			entry["seen"] = look(piece, _stop) or bool(entry["seen"])
		if age < LOOK_FRAMES[LOOK_FRAMES.size() - 1]:
			keep.append(entry)
		elif piece == null and not bool(entry["seen"]):
			_freed_unlooked += 1
	_watch = keep


func look(piece: GeometryInstance3D, stop: String) -> bool:
	_looks += 1
	var found: bool = false
	for kind: Dictionary in _warmup.kinds_of(piece):
		found = true
		var id: String = ShaderWarmup.kind_id(kind)
		var material: String = str(kind["m"])
		if material.begins_with(ShaderWarmup.STD):
			_drawn_std[material] = true
		var row: Dictionary = _met.get(id, {})
		if row.is_empty():
			row = {"kind": kind, "by": drawer(piece), "room": stop, "stops": {}}
			_met[id] = row
		(row["stops"] as Dictionary)[stop] = true
	return found


static func drawer(piece: Node) -> String:
	var owner_node: Node = piece
	while owner_node != null:
		var script: Script = owner_node.get_script()
		if script != null and script.resource_path.begins_with("res://src/"):
			var parent: Node = piece.get_parent()
			return "%s %s/%s" % [script.resource_path.get_file(), parent.name if parent != null else "-", piece.name]
		owner_node = owner_node.get_parent()
	return "- %s" % piece.name


func look_at_kept() -> void:
	var kept: Array[BaseMaterial3D] = MaterialLibrary.kept_materials()
	if kept.size() == _kept_size:
		return
	_kept_size = kept.size()
	for material: BaseMaterial3D in kept:
		var id: String = _warmup.material_id(material)
		if not id.is_empty() and not _kept_met.has(id):
			_kept_met[id] = _stop


func held_materials() -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	for id: String in _held.known:
		found[id.rsplit("#", true, 3)[0]] = true
	return found


func report(stops: int) -> bool:
	var held_std: Dictionary[String, bool] = held_materials()
	var ids: Array = _met.keys()
	ids.sort()
	var missing: Array[Dictionary] = []
	for id: String in ids:
		var row: Dictionary = _met[id]
		var kind: Dictionary = row["kind"]
		if _held.known.has(id) or str(kind["m"]).begins_with(ShaderWarmup.CODE):
			continue
		missing.append({"id": id, "m": kind["m"], "f": int(kind["f"]), "p": int(kind["p"]), "i": bool(kind["i"]), "by": row["by"],
			"room": row["room"], "stops": (row["stops"] as Dictionary).size()})
		var line: Dictionary = missing[missing.size() - 1]
		print("SWEEP_MISSING %s f=%d p=%d i=%d stops=%d room=%s by=%s m=%s" % [label, line["f"], line["p"], int(line["i"]), line["stops"],
			line["room"], str(line["by"]).replace(" ", "_"), line["m"]])
	var kept_only: Array[Dictionary] = []
	var kept_ids: Array = _kept_met.keys()
	kept_ids.sort()
	for id: String in kept_ids:
		if _drawn_std.has(id) or held_std.has(id):
			continue
		kept_only.append({"m": id, "room": _kept_met[id]})
		print("SWEEP_KEPT_NOT_DRAWN %s first_room=%s m=%s" % [label, _kept_met[id], id])
	var unmet: Array[Dictionary] = []
	var figure_unmet: int = 0
	var rows: Variant = JSON.parse_string(FileAccess.get_file_as_string(ShaderWarmup.SHIPPED))
	for entry: Variant in (rows as Dictionary).get("kinds", []) as Array:
		var held_row: Dictionary = entry
		var held_id: String = ShaderWarmup.kind_id(held_row)
		var meets: bool = _met.has(held_id) or (int(held_row.get("f", 0)) == 0 and _drawn_std.has(str(held_row["m"])))
		if meets:
			continue
		var source: String = str(held_row.get("s", ""))
		unmet.append({"id": held_id, "s": source})
		if source == FIGURE_SOURCE:
			figure_unmet += 1
		else:
			print("SWEEP_UNMET %s source=%s id=%s" % [label, source, held_id])
	print("SWEEP_TOTAL %s stops=%d visited=%d unreached=%d kinds=%d missing=%d kept_not_drawn=%d held_unmet=%d (figure %d) looks=%d freed_unlooked=%d" % [
		label, stops, _stops_done, _unreached.size(), _met.size(), missing.size(), kept_only.size(), unmet.size(), figure_unmet, _looks,
		_freed_unlooked])
	for line: String in _unreached:
		print("SWEEP_UNREACHED %s %s" % [label, line])
	var out: String = HeadlessWorld.argument("out", "")
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify({"stops": stops, "visited": _stops_done, "unreached": Array(_unreached), "missing": missing,
			"kept_not_drawn": kept_only, "held_unmet": unmet, "looks": _looks, "freed_unlooked": _freed_unlooked}, "\t", true))
		file.close()
	return not missing.is_empty() or not _unreached.is_empty()
