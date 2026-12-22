# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")

const ROOMS: Array[String] = ["7829", "117078", "38018"]

const WALK_ON_LAND: float = 0.3
var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	# The survey's crowds are fake packages, fed as the wire's frames (ARCH.28): the link is an OfflineLink, as in
	# tools/figures_ground_probe.gd and figures_ground_capture.gd.
	app.link.free()
	app.link = OfflineLink.new()
	app.link.attached = false
	app.link.driving = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var rows: Array[Dictionary] = await Probe.survey(self, app, ROOMS, Probe.CROWD.size())
	var rooms: Dictionary = {}
	var walking: int = 0
	# By room: [rows, rows walking, the furthest off at rest, the furthest off walking].
	var by_room: Dictionary = {}
	for row: Dictionary in rows:
		rooms[row["room"]] = true
		walking += 1 if bool(row.get("walking", false)) else 0
		var off: float = float(row["off"])
		var sum: Array = by_room.get(row["room"], [0, 0, 0.0, 0.0])
		sum[0] += 1
		sum[1] += 1 if bool(row.get("walking", false)) else 0
		if not is_nan(off):
			var at: int = 3 if bool(row.get("walking", false)) else 2
			sum[at] = maxf(float(sum[at]), absf(off))
		by_room[row["room"]] = sum
		for fault: String in row.get("place", PackedStringArray()):
			check(not fault.begins_with("size") and fault != "stairwell", "%s in %s (%s) stands %s%s, at %s" % [row["who"], row["room"],
				row["view"], fault, " walking" if bool(row.get("walking", false)) else " at rest", row.get("feet", row.get("at", "?"))])
		# A figure walking a straight line between two grounded places over the land (R2: a room the surface owns has no flat plate)
		# stands off its curves by up to WALK_ON_LAND; the walk is drawn by the figure's own line, not the land's.
		var limit: float = WALK_ON_LAND if bool(row.get("walking", false)) else Probe.THRESHOLD
		check(not is_nan(off) and absf(off) <= limit, "%s in %s (%s) stands %+.3f off the drawn ground (%s)" % [
			row["who"], row["room"], row["view"], off, Probe.classify(row)])
	for id: String in by_room:
		var sum: Array = by_room[id]
		print("figures ground smoke: %s %s: %d figures (%d walking), the furthest off the drawn ground %.3f at rest, %.3f walking" % [
			id, str(app.catalogue.rooms[id].get("name", "")), sum[0], sum[1], sum[2], sum[3]])
	check(rooms.size() == ROOMS.size(), "Every room was measured: %s" % [rooms.keys()])
	check(walking >= 20, "The walks to the eyes' places were followed: %d" % walking)
	print("figures ground smoke: %d figures in %d rooms (%d walking) %s" % [rows.size(), rooms.size(), walking, "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)
