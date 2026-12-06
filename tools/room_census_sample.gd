extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var held: Dictionary[String, bool] = {}
var found: Dictionary[String, String] = {}
var shader_files: Dictionary[String, bool] = {}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.argument("map")
	var most: int = int(HeadlessWorld.argument("rooms", "500"))
	var app: MapExplorer = await HeadlessWorld.boot(self, map_path) as MapExplorer
	await HeadlessWorld.settle_quiet(self, app, 1200)
	for kind: Dictionary in ShaderWarmup.read_file(ShaderWarmup.SHIPPED):
		held[ShaderWarmup.kind_id(kind)] = true
	var ids: Array[String] = spread(app.catalogue, most)
	var warm := ShaderWarmup.new()
	var window: MapWindow = app.window
	var times: Array[float] = []
	var memory_before: Dictionary = ProcessMemory.read()
	var began: int = Time.get_ticks_usec()
	for id: String in ids:
		var at: int = Time.get_ticks_usec()
		var view: MapRoomView = window.make_room(id, {}, window.active_frame, false, false)
		for piece: Node in view.find_children("*", "GeometryInstance3D", true, false):
			for kind: Dictionary in warm.kinds_of(piece as GeometryInstance3D):
				var kind_id: String = ShaderWarmup.kind_id(kind)
				if not found.has(kind_id):
					found[kind_id] = id
				var material: String = str(kind["m"])
				if material.begins_with("res://"):
					shader_files[material] = true
		view.get_parent().remove_child(view)
		view.free()
		times.append((Time.get_ticks_usec() - at) / 1000.0)
		if times.size() % 50 == 0:
			var memory: Dictionary = ProcessMemory.read()
			print("ROOMS %d of %d mean_ms=%.1f rss_mb=%.0f peak_mb=%.0f kinds=%d" % [times.size(), ids.size(),
				(Time.get_ticks_usec() - began) / 1000.0 / times.size(), float(memory["rss_mb"]), float(memory["peak_mb"]), found.size()])
	warm.free()
	report(app, ids, times, memory_before, (Time.get_ticks_usec() - began) / 1000000.0)
	quit(0)

func spread(catalogue: MapCatalogue, most: int) -> Array[String]:
	var by_terrain: Dictionary[String, Array] = {}
	var all: Array = catalogue.rooms.keys()
	all.sort()
	for id: Variant in all:
		var room: String = str(id)
		if not catalogue.drawn(room):
			continue
		var terrain: String = str(catalogue.field(room, "terrain", ""))
		if not by_terrain.has(terrain):
			by_terrain[terrain] = []
		by_terrain[terrain].append(room)
	var picked: Array[String] = []
	var terrains: Array = by_terrain.keys()
	terrains.sort()
	var round_number: int = 0
	while picked.size() < most:
		var added: bool = false
		for terrain: String in terrains:
			var rooms: Array = by_terrain[terrain]
			var step: int = maxi(1, rooms.size() / maxi(1, most / terrains.size()))
			var at: int = round_number * step
			if at < rooms.size() and picked.size() < most:
				picked.append(str(rooms[at]))
				added = true
		if not added:
			break
		round_number += 1
	return picked

func report(app: MapExplorer, ids: Array[String], times: Array[float], memory_before: Dictionary, seconds: float) -> void:
	var sorted: Array[float] = times.duplicate()
	sorted.sort()
	var memory: Dictionary = ProcessMemory.read()
	var drawn: int = 0
	for id: Variant in app.catalogue.rooms:
		if app.catalogue.drawn(str(id)):
			drawn += 1
	var mean: float = seconds * 1000.0 / maxi(1, times.size())
	var new_kinds: PackedStringArray = []
	for kind_id: String in found:
		if not held.has(kind_id):
			new_kinds.append("%s (room %s)" % [kind_id, found[kind_id]])
	print("SAMPLE rooms=%d seconds=%.1f mean_ms=%.1f median_ms=%.1f p90_ms=%.1f max_ms=%.1f rss_before_mb=%.0f rss_mb=%.0f peak_mb=%.0f drawn_rooms=%d full_estimate_min=%.0f kinds=%d not_held=%d shader_files=%d" % [
		times.size(), seconds, mean, sorted[sorted.size() / 2], sorted[int(sorted.size() * 0.9)], sorted[-1],
		float(memory_before["rss_mb"]), float(memory["rss_mb"]), float(memory["peak_mb"]), drawn, drawn * mean / 60000.0,
		found.size(), new_kinds.size(), shader_files.size()])
	for line: String in new_kinds:
		print("NOT HELD ", line)
	for file: String in shader_files:
		print("SHADER FILE ", file)
