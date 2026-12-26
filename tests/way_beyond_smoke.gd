# tier: map own timeout=2400
# world: readonly
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const MapSource = preload("res://tests/map_source.gd")

const REACH: float = Grid.SIZE
const INSIDE: float = 1.0
const HEIGHTS: Array[float] = [1.0, 1.8]
const ACROSS: Array[float] = [-0.2, 0.0, 0.2]
const PLAIN_WIDTH: float = 3.0
const STEP: float = 1.0
const QUIET_FRAMES: int = 12
const BELOW: float = 4.0
const SHOWN: Array[String] = ["11719", "105440", "13340", "13342", "13347", "13345", "13382", "5820", "797", "116587", "38534"]
const LEVEL: float = 2.0
const FRAMES_LEAST: int = 6
const EXCEPTIONS: Dictionary[String, String] = {}

var _triangles: Dictionary = {}
var _why: String = ""
var _named: String = ""
var _tiles: int = 0

func run() -> void:
	var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(result.error.is_empty(), "the map loads: " + result.error)
	if not result.error.is_empty():
		end_test(0)
		return
	var catalogue: MapCatalogue = result.catalogue
	var tally: Dictionary[String, int] = {}
	var asked: Dictionary = openings(catalogue, tally)
	var bare: Array[String] = []
	var looked: int = 0
	var walked: int = 0
	var rooms: Array = asked.keys()
	rooms.sort_custom(func(one: String, two: String) -> bool: return along_the_map(catalogue, one) < along_the_map(catalogue, two))
	var window := MapWindow.new()
	window.radius = 1
	window.roofing.ceilings = true
	root.add_child(window)
	window.configure(catalogue, result.overlay, rooms[0])
	var began: int = Time.get_ticks_msec()
	for id: String in rooms:
		window.refresh(id)
		window.build_all_pending()
		window.update_boundaries()
		for frame: int in FRAMES_LEAST:
			await process_frame
		var here: Vector3 = window.center(id)
		var pieces: SidePieces = window.sides.pieces
		if pieces != null:
			window.sides.fill_now(Vector2(here.x + window.origin.x * Grid.SIZE, -here.z + window.origin.y * Grid.SIZE), pieces.frames.find(str(window.active_frame)))
		for frame: int in FRAMES_LEAST:
			await process_frame
		await shell_settled(window.sides._shell)
		_tiles = window.sides._shell._built.size()
		var view: MapRoomView = window.views.get(id)
		var drawn: Array = geometry(window, view.global_position) if view != null else []
		for way: Dictionary in asked[id]:
			looked += 1
			if view == null or not stands_beyond(catalogue, view, way, drawn):
				var side: int = way["side"]
				var entry: String = "%s %s>%s %s" % [id, Grid.SIDES[side], way["far"], SidePieces.drawer_of(catalogue, id, side)]
				bare.append(entry)
				print("BARE %s | %s" % [entry, _why])
		walked += 1
		if walked % 10 == 0:
			print("LOOKED %d ways, %d of %d rooms, in %d s, pieces %d" % [looked, walked, rooms.size(), (Time.get_ticks_msec() - began) / 1000, window.sides.built.size()])
	window.free()
	print("underground ways: %s, looked beyond with rays: %d, with nothing beyond: %d" % [tally, looked, bare.size()])
	var unnamed: Array[String] = []
	for entry: String in bare:
		if not EXCEPTIONS.has(entry.get_slice(">", 0)):
			unnamed.append(entry)
	check(looked > 0, "no underground way without a room across was looked at")
	check(unnamed.is_empty(), "something is drawn beyond every underground way: %d without, first %s" % [unnamed.size(), ", ".join(unnamed.slice(0, 12))])
	end_test(0)

func openings(catalogue: MapCatalogue, tally: Dictionary[String, int]) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	var found: Dictionary = {}
	for id: String in layout.room_table.ids():
		if not catalogue.drawn(id) or layout.ground.surfaced(id) or BakedRooms.sky(catalogue, id) != BakedRooms.UNDERGROUND:
			continue
		for pair: Variant in WayRecords.sides_of(catalogue, id):
			var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
			var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
			var side: int = MapLayout.HORIZONTAL.find(str(face.get("dir", "")))
			if side < 0 or not TypedRead.flag(face, "exit") or TypedRead.flag(face, "secret") or WayRecords.shuts(row):
				continue
			var across: bool = false
			for other: String in layout.beside(id, side):
				across = across or (catalogue.drawn(other) and absf(layout.ground.floor_gap(other, id)) < LEVEL)
			if across:
				tally["room across"] = int(tally.get("room across", 0)) + 1
				continue
			tally["no room across"] = int(tally.get("no room across", 0)) + 1
			var far: String = str(face.get("far", ""))
			(found.get_or_add(id, []) as Array).append({"side": side, "far": far, "window": TypedRead.dict(face, "window")})
	return found

func shell_settled(shell: CaveShellDraw) -> void:
	var quiet: int = 0
	var held: int = -1
	var began: int = Time.get_ticks_msec()
	while quiet < QUIET_FRAMES and Time.get_ticks_msec() - began < 20000:
		await process_frame
		quiet = quiet + 1 if shell._asked.is_empty() and shell._built.size() == held else 0
		held = shell._built.size()

func along_the_map(catalogue: MapCatalogue, id: String) -> String:
	var at: Vector2 = catalogue.layout.rect_of(id).get_center()
	return "%s|%06d|%06d" % [catalogue.layout.frame_of(id), int(at.x / 8.0) + 100000, int(at.y) + 100000]

func geometry(window: MapWindow, here: Vector3) -> Array:
	var found: Array = []
	var held: Dictionary = {}
	for tile: Vector4i in window.sides.built:
		var node: Node3D = window.sides.built[tile]
		for child: Node in node.find_children("Side_*", "MultiMeshInstance3D", true, false):
			var layer := child as MultiMeshInstance3D
			if not layer.has_meta(SideDraw.META_ROW):
				continue
			held[layer] = true
			if not layer.is_visible_in_tree():
				continue
			var row: Array = layer.get_meta(SideDraw.META_ROW)
			var stride: int = layer.get_meta(SideDraw.META_STRIDE)
			var shown: PackedFloat32Array = SideDraw.masked(row[0], row[4], window.sides.masks[tile], stride)
			for start: int in range(0, shown.size(), stride):
				var place: Transform3D = BatchPoses.from_rows(shown, start)
				if absf(place.basis.determinant()) > 0.000001:
					keep(found, layer.multimesh.mesh, layer.global_transform * place, str(window.get_path_to(layer)))
	for node: Node in window.find_children("*", "GeometryInstance3D", true, false):
		var item := node as GeometryInstance3D
		if held.has(item) or not item.is_visible_in_tree() or not (item is MeshInstance3D or item is MultiMeshInstance3D):
			continue
		for part: Array in SightLand.parts_of(item):
			keep(found, part[0], item.global_transform * (part[1] as Transform3D), str(window.get_path_to(item)))
	var near: AABB = AABB(here, Vector3.ZERO).grow(REACH * 3.0)
	return found.filter(func(entry: Array) -> bool: return near.intersects(entry[2] as AABB))

func keep(found: Array, mesh: Mesh, place: Transform3D, named: String) -> void:
	if mesh == null or mesh.get_surface_count() == 0:
		return
	found.append([mesh, place.affine_inverse(), place * mesh.get_aabb().grow(0.01), named])

func stands_beyond(catalogue: MapCatalogue, view: MapRoomView, way: Dictionary, drawn: Array) -> bool:
	var layout: MapLayout = catalogue.layout
	var side: int = way["side"]
	var window: Dictionary = way["window"]
	var normal: Vector3 = view.normals[side]
	var along: Vector3 = Vector3(0.0, 0.0, 1.0) if side % 2 == 0 else Vector3(1.0, 0.0, 0.0)
	var half: float = (layout.rect_of(view.id).size.x if side % 2 == 0 else layout.rect_of(view.id).size.y) * Grid.SIZE * 0.5
	var centre: float = 0.0
	var width: float = PLAIN_WIDTH
	if window.has("at") and window.has("width"):
		var ways: BakedEdges = BakedEdges.of(catalogue)
		centre = MapRoomView.opening_centre(layout, SidePieces.of(ways), ways, view.id, view.id, side, window)
		width = float(window["width"])
	var held: bool = true
	_why = ""
	for height: float in HEIGHTS:
		for share: float in ACROSS:
			var wall: Vector3 = view.global_position + normal * half + along * (centre + share * width) + Vector3.UP * height
			var reach: float = minf(distance(drawn, wall - normal * INSIDE, wall + normal * REACH) - INSIDE, REACH)
			var named: String = _named
			var gap: float = -1.0
			var past: float = STEP * 0.5
			while past < reach and gap < 0.0:
				var at: Vector3 = wall + normal * past
				if is_inf(distance(drawn, at, at + Vector3.DOWN * (height + BELOW))):
					gap = past
					if _why.is_empty():
						_why = "nofloor at %.1f, hit %.1f, shell tiles %d" % [past, reach, _tiles]
				past += STEP
			if view.id in SHOWN:
				print("SEEN %s %s height %.1f across %.1f: first hit %.2f past the wall, floor missing at %.2f, hit %s" % [view.id, Grid.SIDES[side], height, share, reach, gap, named])
			var dark: bool = named.get_file().begins_with("Blind")
			if catalogue.deathtrap(str(way["far"])) and not dark:
				gap = 0.0
				if _why.is_empty():
					_why = "deadly without dark, hit %.1f" % reach
			held = held and gap < 0.0
	return held

func distance(drawn: Array, from: Vector3, to: Vector3) -> float:
	var nearest: float = INF
	_named = ""
	for entry: Array in drawn:
		if not (entry[2] as AABB).intersects_segment(from, to):
			continue
		var mesh: Mesh = entry[0]
		var key: int = mesh.get_instance_id()
		if not _triangles.has(key):
			_triangles[key] = mesh.generate_triangle_mesh()
		if _triangles[key] == null:
			continue
		var into: Transform3D = entry[1]
		var found: Dictionary = (_triangles[key] as TriangleMesh).intersect_segment(into * from, into * to)
		if not found.is_empty():
			var away: float = from.distance_to(into.affine_inverse() * (found["position"] as Vector3))
			if away < nearest:
				nearest = away
				_named = entry[3]
	return nearest
