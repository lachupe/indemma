class_name GroundHeight
extends RefCounted


const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

enum Source { NONE, SAMPLER, FINE }

const DECK_WATER_REACH: float = 4.0

var source: Source = Source.NONE
var surface: WorldSurfaceScript = null
var _sampler: Callable = Callable()
var _layout: WeakRef = null
var _image: Image = null
var _per: int = 1
var _west: int = 0
var _north: int = 0
var _wide: int = 0
var _deep: int = 0
var near := NearWindow.new()
var _cuts: Image = null
var ring0_tiled: bool = false

func _init(layout: MapLayout = null) -> void:
	_layout = weakref(layout) if layout != null else null

func attach(loaded: WorldSurfaceScript) -> void:
	_forget()
	surface = loaded
	if loaded == null or not loaded.loaded or loaded.fine == null:
		return
	_west = loaded.west
	_north = loaded.north
	source = Source.FINE
	_image = loaded.fine
	_per = WorldSurfaceScript.FINE_PER_CELL
	_cuts = loaded.cuts
	_wide = loaded.width
	_deep = loaded.height
	near.feed(_image, _cuts, _per, _west, _north, _wide, _deep)

func attach_sampler(sampler: Callable) -> void:
	_forget()
	if sampler.is_valid():
		source = Source.SAMPLER
		_sampler = sampler

func _forget() -> void:
	_land_rooms_of = null
	source = Source.NONE
	surface = null
	_sampler = Callable()
	_image = null
	_cuts = null
	near.reset()

func frozen() -> GroundHeight:
	var copy := GroundHeight.new()
	copy.source = source
	copy._sampler = _sampler
	copy._image = _image
	copy._cuts = _cuts
	copy._per = _per
	copy._west = _west
	copy._north = _north
	copy._wide = _wide
	copy._deep = _deep
	copy._land_rooms = land_room_ids()
	return copy

func has_land() -> bool:
	return source != Source.NONE

func has_fine() -> bool:
	return source == Source.FINE

func owns(cell: Vector2i) -> bool:
	return source == Source.FINE and surface != null and surface.owns(cell)

func massif_style(room_id: String) -> String:
	return str(surface.massif_rooms.get(room_id, "")) if surface != null else ""

const PLATE_TERRAINS: Array[String] = ["INDOORS", "TUNNEL", "CAVERN", "UNDERWATER"]

static func built_floor(map: MapLayout, id: String) -> bool:
	return map.ground.built(id)

func built(id: String) -> bool:
	return bool(_record(id).get("w", false))

static func building(map: MapLayout, id: String) -> bool:
	return built_floor(map, id) or map.house_floor(id)

func land_holds(id: String) -> bool:
	return bool(_record(id).get("h", false))

const LIFT_OFF_LAND: float = 0.25

static func lifted_off_land(map: MapLayout, id: String) -> bool:
	return map.ground.off_land(id)

func off_land(id: String) -> bool:
	return bool(_record(id).get("x", false))

func baked_land_room(id: String) -> bool:
	if surface == null or source != Source.FINE:
		return _land_rooms.has(id)
	var entry: Variant = surface.room_heights.get(id)
	return entry is Dictionary and bool((entry as Dictionary).get("land", false))

var _land_rooms: Dictionary = {}
var _land_rooms_of: Object = null
func land_room_ids() -> Dictionary:
	if surface == null or source != Source.FINE:
		return _land_rooms
	if _land_rooms_of != surface:
		_land_rooms = {}
		for id: Variant in surface.room_heights:
			var entry: Variant = surface.room_heights[id]
			if entry is Dictionary and bool((entry as Dictionary).get("land", false)):
				_land_rooms[str(id)] = true
		_land_rooms_of = surface
	return _land_rooms

func land_under_lift(id: String) -> bool:
	var map: MapLayout = layout()
	if map == null or not owns_any() or not map.rooms.has(id) or map.frame_of(id) != MapLayout.WORLD or map.storey_of(id) != 0:
		return false
	return surface_answer(map.version, "l" + id, func() -> bool:
		var cell: Vector3i = map.cell_of(id)
		return lifted_off_land(map, id) and owns(Vector2i(cell.x, cell.y)))

func land_under_deck(id: String) -> bool:
	var map: MapLayout = layout()
	if map == null or not owns_any() or not map.rooms.has(id) or map.frame_of(id) != MapLayout.WORLD or map.storey_of(id) != 0:
		return false
	return surface_answer(map.version, "d" + id, func() -> bool:
		var cell: Vector3i = map.cell_of(id)
		return is_fixed(id) and owns(Vector2i(cell.x, cell.y)))

func land_draws(id: String) -> bool:
	return land_holds(id) or land_under_deck(id) or land_under_lift(id)

func plate_rect(id: String) -> Rect2:
	var map: MapLayout = layout()
	if map == null or not map.rooms.has(id):
		return Rect2()
	if map.frame_of(id) == MapLayout.WORLD and (map.storey_of(id) != 0 or land_draws(id)):
		return Rect2()
	return map.rect_of(id)

func plate_rects(frame: StringName = MapLayout.WORLD, storey: int = 0) -> Dictionary[String, Rect2]:
	var result: Dictionary[String, Rect2] = {}
	var map: MapLayout = layout()
	if map == null:
		return result
	for key: Variant in map.rooms:
		var id: String = str(key)
		if map.frame_of(id) != frame or map.storey_of(id) != storey:
			continue
		var rect: Rect2 = plate_rect(id)
		if rect.has_area():
			result[id] = rect
	return result

func owns_any() -> bool:
	return source == Source.FINE and surface != null and surface.owned_cells > 0

var _surface_mutex := Mutex.new()
var _surface_known: Dictionary = {}
var _surface_version: int = -1

func surface_answer(version: int, key: String, compute: Callable) -> bool:
	_surface_mutex.lock()
	if version != _surface_version:
		_surface_known = {}
		_surface_version = version
	var known: Variant = _surface_known.get(key)
	_surface_mutex.unlock()
	if known != null:
		return bool(known)
	var answer: bool = bool(compute.call())
	_surface_mutex.lock()
	if version == _surface_version:
		_surface_known[key] = answer
	_surface_mutex.unlock()
	return answer

func has_grid() -> bool:
	return source == Source.FINE

func layout() -> MapLayout:
	return _layout.get_ref() as MapLayout if _layout != null else null


func at(x: float, z: float, frame: StringName = MapLayout.WORLD, storey: int = 0) -> float:
	if frame != MapLayout.WORLD:
		return _floor_at(x, z, frame, storey)
	return land_at_point(x, z)

func at_local(xz: Vector2, origin: Vector3i, frame: StringName = MapLayout.WORLD, storey: int = 0) -> float:
	return at(xz.x + origin.x * Grid.SIZE, xz.y - origin.y * Grid.SIZE, frame, storey)

func at_cell(cell: Vector3i) -> float:
	return at(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)

func cell_middle(cell: Vector2i, fallback: WorldSurfaceScript = null) -> float:
	return fallback.height_at(cell.x, cell.y) if fallback != null and not has_land() else at_cell(Vector3i(cell.x, cell.y, 0))

const DECK_ARCH: StringName = &"deck_arch"

static func deck_profile(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	var s: float = sin(PI * t)
	return s * s

static func deck_lift(view: Node3D, point: Vector3) -> float:
	if view == null or not view.has_meta(DECK_ARCH):
		return 0.0
	var record: Dictionary = view.get_meta(DECK_ARCH)
	var length: float = float(record.get("length", 0.0))
	if length <= 0.0:
		return 0.0
	var from: Vector3 = view.global_transform.affine_inverse() * point - Vector3(record.get("origin", Vector3.ZERO))
	return float(record.get("rise", 0.0)) * deck_profile(from.dot(record.get("along", Vector3.RIGHT)) / length + 0.5)

static func room_ground_at(relief: PackedFloat32Array, edge: PackedFloat32Array, local: Vector2) -> float: return ReliefHeight.ground_height(relief, edge, local)
static func room_drawn_at(relief: PackedFloat32Array, edge: PackedFloat32Array, at: Vector2) -> float: return ReliefHeight.drawn_height(relief, edge, at)
static func room_relief_at(relief: PackedFloat32Array, local: Vector2) -> float: return ReliefHeight.relief_height(relief, local)
static func room_lift_at(relief: PackedFloat32Array, local: Vector2) -> float: return ReliefHeight.lift_height(relief, local)
static func room_hills_at(relief: PackedFloat32Array, local: Vector2) -> float: return ReliefHeight.hill_height(relief, local)
static func room_deferred_at(inputs: Array, at: Vector2) -> float: return RoomRelief.deferred_height(inputs, at)
static func room_on_grid(layout: MapLayout, id: String) -> bool:
	return layout.ground.on_grid(id)

func on_grid(id: String) -> bool:
	return bool(_record(id).get("q", false))
static func grid_edge_at(edge: PackedFloat32Array, at: Vector2) -> float: return ReliefMaths.grid_height(edge, at)
static func raised_lift_at(raises: PackedFloat32Array, local: Vector2) -> float: return ReliefMaths.lift_at(raises, 0, local)
static func surface_cell(surface: WorldSurfaceScript, x: int, y: int) -> float: return surface.height_at(x, y)
static func surface_stamp(surface: WorldSurfaceScript) -> int: return surface.baked_heights().get_instance_id()

static func triangle_height(h00: float, h10: float, h01: float, h11: float, f: Vector2, even: bool) -> float:
	if even:
		if f.x >= f.y:
			return h00 + f.x * (h10 - h00) + f.y * (h11 - h10)
		return h00 + f.y * (h01 - h00) + f.x * (h11 - h01)
	if f.x + f.y <= 1.0:
		return h00 + f.x * (h10 - h00) + f.y * (h01 - h00)
	return h11 + (1.0 - f.x) * (h01 - h11) + (1.0 - f.y) * (h10 - h11)

func land_at_point(x: float, z: float) -> float:
	match source:
		Source.NONE:
			return 0.0
		Source.SAMPLER:
			var cell_x: float = x / Grid.SIZE
			var cell_y: float = -z / Grid.SIZE
			var i0: int = floori(cell_x)
			var j0: int = floori(cell_y)
			var fx: float = cell_x - i0
			var fy: float = cell_y - j0
			if fx < 0.0001 and fy < 0.0001:
				return float(_sampler.call(i0, j0))
			if fx > 0.9999 and fy > 0.9999:
				return float(_sampler.call(i0 + 1, j0 + 1))
			var low: float = lerpf(float(_sampler.call(i0, j0)), float(_sampler.call(i0 + 1, j0)), fx)
			var high: float = lerpf(float(_sampler.call(i0, j0 + 1)), float(_sampler.call(i0 + 1, j0 + 1)), fx)
			return lerpf(low, high, fy)
	var east: float = x / Grid.SIZE
	var north: float = -z / Grid.SIZE
	var half: float = 0.5
	if east < _west - half or east > _west + _wide - half or north > _north + half or north < _north - _deep + 1 - half:
		return 0.0
	var per: float = float(_per)
	var p := Vector2((east - (_west - half)) * per - 0.5, ((_north + half) - north) * per - 0.5)
	var corner: Vector2 = p.floor()
	var f: Vector2 = p - corner
	var x0: int = clampi(int(corner.x), 0, _wide * _per - 1)
	var y0: int = clampi(int(corner.y), 0, _deep * _per - 1)
	var x1: int = clampi(int(corner.x) + 1, 0, _wide * _per - 1)
	var y1: int = clampi(int(corner.y) + 1, 0, _deep * _per - 1)
	var h := PackedFloat32Array([_image.get_pixel(x0, y0).r, _image.get_pixel(x1, y0).r, _image.get_pixel(x0, y1).r, _image.get_pixel(x1, y1).r])
	var even: bool = ((int(corner.x) + int(corner.y)) & 1) == 0
	if _cuts != null:
		return split_height(h, cut_bits(x0, y0), cut_bits(x1, y0), cut_bits(x0, y1), f, even)
	return triangle_height(h[0], h[1], h[2], h[3], f, even)

func cut_bits(i: int, j: int) -> int:
	if _cuts == null or i < 0 or j < 0 or i >= _cuts.get_width() or j >= _cuts.get_height():
		return 0
	return int(roundf(_cuts.get_pixel(i, j).r * 255.0))

static func split_height(h: PackedFloat32Array, b00: int, b10: int, b01: int, f: Vector2, even: bool) -> float:
	var top: bool = (b00 & LandCodecs.CUT_EAST) != 0
	var bottom: bool = (b01 & LandCodecs.CUT_EAST) != 0
	var left: bool = (b00 & LandCodecs.CUT_SOUTH) != 0
	var right: bool = (b10 & LandCodecs.CUT_SOUTH) != 0
	if not (top or bottom or left or right):
		return triangle_height(h[0], h[1], h[2], h[3], f, even)
	var group := PackedInt32Array([0, 1, 2, 3])
	for _pass: int in range(2):
		if not top:
			var g: int = mini(group[0], group[1]); group[0] = g; group[1] = g
		if not bottom:
			var g: int = mini(group[2], group[3]); group[2] = g; group[3] = g
		if not left:
			var g: int = mini(group[0], group[2]); group[0] = g; group[2] = g
		if not right:
			var g: int = mini(group[1], group[3]); group[1] = g; group[3] = g
	if group[0] == group[1] and group[1] == group[2] and group[2] == group[3]:
		return triangle_height(h[0], h[1], h[2], h[3], f, even)
	var ct := Vector2(LandCodecs.east_crossing(b00), 0.0)
	var cb := Vector2(LandCodecs.east_crossing(b01), 1.0)
	var cl := Vector2(0.0, LandCodecs.south_crossing(b00))
	var cr := Vector2(1.0, LandCodecs.south_crossing(b10))
	var region: int = -1
	if top and left and same_side(f, ct, cl, Vector2(0.0, 0.0)):
		region = group[0]
	elif top and right and same_side(f, ct, cr, Vector2(1.0, 0.0)):
		region = group[1]
	elif left and bottom and same_side(f, cl, cb, Vector2(0.0, 1.0)):
		region = group[2]
	elif right and bottom and same_side(f, cr, cb, Vector2(1.0, 1.0)):
		region = group[3]
	elif top and bottom and not left and not right:
		region = group[0] if same_side(f, ct, cb, Vector2(0.0, 0.0)) else group[1]
	elif left and right and not top and not bottom:
		region = group[0] if same_side(f, cl, cr, Vector2(0.0, 0.0)) else group[2]
	else:
		var iso: Array[bool] = [top and left, top and right, left and bottom, right and bottom]
		for c: int in range(4):
			if not iso[c]:
				region = group[c]
		if region < 0:
			var lowest: float = INF
			for c: int in range(4):
				if h[c] < lowest:
					lowest = h[c]
					region = group[c]
	var w: Array[float] = [(1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y]
	var total: float = 0.0
	var sum: float = 0.0
	for c: int in range(4):
		if group[c] == region:
			total += w[c]
			sum += w[c] * h[c]
	if total < 1e-6:
		for c: int in range(4):
			if group[c] == region:
				return h[c]
	return sum / total

static func same_side(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d: Vector2 = b - a
	return (d.x * (p.y - a.y) - d.y * (p.x - a.x)) * (d.x * (c.y - a.y) - d.y * (c.x - a.x)) >= 0.0


const RING0_STEP: float = 0.5
const RING0_REACH: float = 0.7072
const SIDE_READ: float = 0.005

func quad_index(x: float, z: float) -> Vector2:
	var per: float = float(_per)
	return Vector2((x / Grid.SIZE - (_west - 0.5)) * per - 0.5, ((_north + 0.5) + z / Grid.SIZE) * per - 0.5)

func texel_xz(i: int, j: int) -> Vector2:
	var per: float = float(_per)
	return Vector2(((i + 0.5) / per + _west - 0.5) * Grid.SIZE, -((_north + 0.5) - (j + 0.5) / per) * Grid.SIZE)

func quad_cut_lines(i: int, j: int) -> Array:
	var b00: int = cut_bits(i, j)
	var b10: int = cut_bits(i + 1, j)
	var b01: int = cut_bits(i, j + 1)
	var top: bool = (b00 & LandCodecs.CUT_EAST) != 0
	var bottom: bool = (b01 & LandCodecs.CUT_EAST) != 0
	var left: bool = (b00 & LandCodecs.CUT_SOUTH) != 0
	var right: bool = (b10 & LandCodecs.CUT_SOUTH) != 0
	if not (top or bottom or left or right):
		return []
	var ct := Vector2(LandCodecs.east_crossing(b00), 0.0)
	var cb := Vector2(LandCodecs.east_crossing(b01), 1.0)
	var cl := Vector2(0.0, LandCodecs.south_crossing(b00))
	var cr := Vector2(1.0, LandCodecs.south_crossing(b10))
	var lines: Array = []
	if top and left: lines.append([ct, cl])
	if top and right: lines.append([ct, cr])
	if left and bottom: lines.append([cl, cb])
	if right and bottom: lines.append([cr, cb])
	if lines.is_empty() and top and bottom: lines.append([ct, cb])
	if lines.is_empty() and left and right: lines.append([cl, cr])
	var w: int = _image.get_width()
	var d: int = _image.get_height()
	var h := PackedFloat32Array([_image.get_pixel(clampi(i, 0, w - 1), clampi(j, 0, d - 1)).r, _image.get_pixel(clampi(i + 1, 0, w - 1), clampi(j, 0, d - 1)).r,
		_image.get_pixel(clampi(i, 0, w - 1), clampi(j + 1, 0, d - 1)).r, _image.get_pixel(clampi(i + 1, 0, w - 1), clampi(j + 1, 0, d - 1)).r])
	var even: bool = ((i + j) & 1) == 0
	var corner: Vector2 = texel_xz(i, j)
	var size: float = Grid.SIZE / float(_per)
	var result: Array = []
	for line: Array in lines:
		var a: Vector2 = line[0]
		var b: Vector2 = line[1]
		var mid: Vector2 = (a + b) * 0.5
		var n: Vector2 = (b - a).orthogonal().normalized() * SIDE_READ
		var one: float = split_height(h, b00, b10, b01, (mid + n).clamp(Vector2.ZERO, Vector2.ONE), even)
		var other: float = split_height(h, b00, b10, b01, (mid - n).clamp(Vector2.ZERO, Vector2.ONE), even)
		if absf(one - other) > 0.01:
			result.append([corner + a * size, corner + b * size])
	return result

func ring0_vertex(x: float, z: float, snap: bool = true) -> Vector3:
	if not snap:
		return Vector3(x, land_at_point(x, z), z)
	var q: Vector2 = quad_index(x, z)
	var xs: Array[int] = [floori(q.x + 1e-4)]
	var zs: Array[int] = [floori(q.y + 1e-4)]
	if absf(q.x - roundf(q.x)) < 1e-4:
		xs.append(xs[0] - 1)
	if absf(q.y - roundf(q.y)) < 1e-4:
		zs.append(zs[0] - 1)
	var v := Vector2(x, z)
	var size: float = Grid.SIZE / float(_per)
	var count: int = 0
	var ends: Array[Vector2] = []
	var keep: Array[bool] = [true, true]
	var best: float = INF
	var nearest := v
	for i: int in xs:
		for j: int in zs:
			var corner: Vector2 = texel_xz(i, j)
			var low := Vector2(maxf(v.x - RING0_STEP, corner.x), maxf(v.y - RING0_STEP, corner.y))
			var high := Vector2(minf(v.x + RING0_STEP, corner.x + size), minf(v.y + RING0_STEP, corner.y + size))
			for line: Array in quad_cut_lines(i, j):
				var a: Vector2 = line[0]
				var b: Vector2 = line[1]
				if not segment_meets_rect(a, b, low, high):
					continue
				if count == 0:
					ends = [a, b]
				else:
					for e: int in range(2):
						keep[e] = keep[e] and (ends[e].distance_to(a) < 1e-3 or ends[e].distance_to(b) < 1e-3)
				count += 1
				var p: Vector2 = Geometry2D.get_closest_point_to_segment(v, a, b)
				if v.distance_to(p) < best:
					best = v.distance_to(p)
					nearest = p
	if count == 0:
		return Vector3(x, land_at_point(x, z), z)
	var on: Vector2 = nearest
	if count > 1 and keep[0] and v.distance_to(ends[0]) <= RING0_REACH:
		on = ends[0]
	elif count > 1 and keep[1] and v.distance_to(ends[1]) <= RING0_REACH:
		on = ends[1]
	var read: Vector2 = on + (v - on).normalized() * 1e-3 if v.distance_to(on) > 1e-5 else v
	return Vector3(on.x, land_at_point(read.x, read.y), on.y)

static func segment_meets_rect(a: Vector2, b: Vector2, low: Vector2, high: Vector2) -> bool:
	var t0: float = 0.0
	var t1: float = 1.0
	var d: Vector2 = b - a
	for axis: int in range(2):
		var start: float = a[axis]
		var step: float = d[axis]
		if absf(step) < 1e-9:
			if start < low[axis] - 1e-6 or start > high[axis] + 1e-6:
				return false
			continue
		var ta: float = (low[axis] - 1e-6 - start) / step
		var tb: float = (high[axis] + 1e-6 - start) / step
		t0 = maxf(t0, minf(ta, tb))
		t1 = minf(t1, maxf(ta, tb))
		if t0 > t1:
			return false
	return true

func drawn_ring0(x: float, z: float, snap: bool = true) -> float:
	if ring0_tiled:
		return drawn_tiled(x, z, snap)
	var g := Vector2(floorf((x - 1.0) / RING0_STEP), floorf((z - 1.0) / RING0_STEP))
	var best: float = NAN
	var target: float = land_at_point(x, z)
	var cache: Dictionary = {}
	for dj: int in range(-2, 3):
		for di: int in range(-2, 3):
			var c := Vector2(g.x + di, g.y + dj)
			var corners: Array[Vector3] = []
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var key: Vector2 = c + k
				if not cache.has(key):
					cache[key] = ring0_vertex(1.0 + key.x * RING0_STEP, 1.0 + key.y * RING0_STEP, snap)
				corners.append(cache[key])
			var centre := Vector2(1.0 + (c.x + 0.5) * RING0_STEP, 1.0 + (c.y + 0.5) * RING0_STEP)
			var lq: Vector2 = quad_index(centre.x, centre.y).floor()
			var tris: Array = [[0, 1, 3], [0, 3, 2]] if ((int(lq.x) + int(lq.y)) & 1) == 0 else [[0, 1, 2], [1, 3, 2]]
			for tri: Array in tris:
				var h: float = _in_triangle(corners[tri[0]], corners[tri[1]], corners[tri[2]], Vector2(x, z))
				if not is_nan(h) and (is_nan(best) or absf(h - target) < absf(best - target)):
					best = h
	return best

func quad_cut(i: int, j: int) -> bool:
	return (cut_bits(i, j) & 3) != 0 or (cut_bits(i, j + 1) & 1) != 0 or (cut_bits(i + 1, j) & 2) != 0

func quad_refined(i: int, j: int) -> bool:
	for dj: int in range(-1, 2):
		for di: int in range(-1, 2):
			if quad_cut(i + di, j + dj):
				return true
	return false

func drawn_tiled(x: float, z: float, snap: bool = true) -> float:
	var best: float = NAN
	var target: float = land_at_point(x, z)
	var size: float = Grid.SIZE / float(_per)
	var step: float = size / 4.0
	var here: Vector2 = quad_index(x, z).floor()
	var cache: Dictionary = {}
	var own := PackedByteArray()
	own.resize(49)
	for oj: int in range(7):
		for oi: int in range(7):
			own[oj * 7 + oi] = 1 if quad_cut(int(here.x) + oi - 3, int(here.y) + oj - 3) else 0
	var refined := PackedByteArray()
	refined.resize(25)
	for rj: int in range(5):
		for ri: int in range(5):
			var any: int = 0
			for dj: int in range(3):
				for di: int in range(3):
					any |= own[(rj + dj) * 7 + ri + di]
			refined[rj * 5 + ri] = any
	for dj: int in range(-1, 2):
		for di: int in range(-1, 2):
			var i: int = int(here.x) + di
			var j: int = int(here.y) + dj
			var corner: Vector2 = texel_xz(i, j)
			var even: bool = ((i + j) & 1) == 0
			var tris: Array = []
			var at: int = (dj + 2) * 5 + di + 2
			if refined[at] == 0:
				var points: Array[Vector2] = [corner, corner + Vector2(size, 0.0), corner + Vector2(0.0, size), corner + Vector2(size, size)]
				tris = [[points[0], points[1], points[3]], [points[0], points[3], points[2]]] if even \
					else [[points[0], points[1], points[2]], [points[1], points[3], points[2]]]
			else:
				var open := [refined[at - 5] == 0, refined[at + 5] == 0, refined[at - 1] == 0, refined[at + 1] == 0]
				for sj: int in range(4):
					for si: int in range(4):
						var a: Vector2i = _tile_folded(si, sj, even, open)
						var b: Vector2i = _tile_folded(si + 1, sj, even, open)
						var c: Vector2i = _tile_folded(si, sj + 1, even, open)
						var d: Vector2i = _tile_folded(si + 1, sj + 1, even, open)
						for tri: Array in ([[a, b, d], [a, d, c]] if even else [[a, b, c], [b, d, c]]):
							if tri[0] != tri[1] and tri[1] != tri[2] and tri[0] != tri[2]:
								tris.append([corner + Vector2(tri[0]) * step, corner + Vector2(tri[1]) * step, corner + Vector2(tri[2]) * step])
			for tri: Array in tris:
				var made: Array[Vector3] = []
				for p: Vector2 in tri:
					if not cache.has(p):
						cache[p] = ring0_vertex(p.x, p.y, snap)
					made.append(cache[p])
				var h: float = _in_triangle(made[0], made[1], made[2], Vector2(x, z))
				if not is_nan(h) and (is_nan(best) or absf(h - target) < absf(best - target)):
					best = h
	return best

static func _tile_folded(si: int, sj: int, even: bool, open: Array) -> Vector2i:
	if ((si == 0 or si == 4) and (sj == 0 or sj == 4)) or (si > 0 and si < 4 and sj > 0 and sj < 4):
		return Vector2i(si, sj)
	if sj == 0:
		return Vector2i(0 if even else 4, 0) if open[0] else Vector2i(si, sj)
	if sj == 4:
		return Vector2i(0 if even else 4, 4) if open[1] else Vector2i(si, sj)
	if si == 0:
		return Vector2i(0, 0) if open[2] else Vector2i(si, sj)
	return Vector2i(4, 0) if open[3] else Vector2i(si, sj)

func ring0_at(x: float, z: float) -> float:
	if _cuts != null:
		var reach: float = RING0_STEP + RING0_REACH
		var low: Vector2 = quad_index(x - reach, z - reach).floor()
		var high: Vector2 = quad_index(x + reach, z + reach).floor()
		for j: int in range(int(low.y), int(high.y) + 2):
			for i: int in range(int(low.x), int(high.x) + 2):
				if cut_bits(i, j) & 3 != 0:
					var drawn: float = drawn_ring0(x, z)
					return drawn if not is_nan(drawn) else land_at_point(x, z)
	return land_at_point(x, z)

static func _in_triangle(a: Vector3, b: Vector3, c: Vector3, at: Vector2) -> float:
	var v0 := Vector2(b.x - a.x, b.z - a.z)
	var v1 := Vector2(c.x - a.x, c.z - a.z)
	var v2 := Vector2(at.x - a.x, at.y - a.z)
	var den: float = v0.x * v1.y - v1.x * v0.y
	if absf(den) < 1e-6:
		return NAN
	var u: float = (v2.x * v1.y - v1.x * v2.y) / den
	var w: float = (v0.x * v2.y - v2.x * v0.y) / den
	if u < -1e-5 or w < -1e-5 or u + w > 1.0 + 1e-5:
		return NAN
	return a.y + u * (b.y - a.y) + w * (c.y - a.y)

func lattice(origin: Vector2, step: float, count: int) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	result.resize(count * count)
	if source != Source.FINE:
		for j: int in range(count):
			for i: int in range(count):
				result[j * count + i] = land_at_point(origin.x + i * step, origin.y + j * step)
		return result
	var per: float = float(_per)
	var last_x: int = _wide * _per - 1
	var last_y: int = _deep * _per - 1
	var cx0 := PackedInt32Array()
	var cxf := PackedFloat32Array()
	var ry0 := PackedInt32Array()
	var ryf := PackedFloat32Array()
	var inside_x := PackedByteArray()
	var inside_y := PackedByteArray()
	for k: int in range(count):
		var east: float = (origin.x + k * step) / Grid.SIZE
		var px: float = (east - (_west - 0.5)) * per - 0.5
		cx0.append(floori(px))
		cxf.append(px - floorf(px))
		inside_x.append(1 if east >= _west - 0.5 and east <= _west + _wide - 0.5 else 0)
		var north: float = -(origin.y + k * step) / Grid.SIZE
		var py: float = ((_north + 0.5) - north) * per - 0.5
		ry0.append(floori(py))
		ryf.append(py - floorf(py))
		inside_y.append(1 if north <= _north + 0.5 and north >= _north - _deep + 0.5 else 0)
	var min_x: int = clampi(cx0[0], 0, last_x)
	var max_x: int = clampi(cx0[count - 1] + 1, 0, last_x)
	var min_y: int = clampi(ry0[0], 0, last_y)
	var max_y: int = clampi(ry0[count - 1] + 1, 0, last_y)
	var patch_w: int = max_x - min_x + 1
	var patch := PackedFloat32Array()
	patch.resize(patch_w * (max_y - min_y + 1))
	for y: int in range(min_y, max_y + 1):
		for x: int in range(min_x, max_x + 1):
			patch[(y - min_y) * patch_w + (x - min_x)] = _image.get_pixel(x, y).r
	for j: int in range(count):
		var y0: int = clampi(ry0[j], 0, last_y) - min_y
		var y1: int = clampi(ry0[j] + 1, 0, last_y) - min_y
		for i: int in range(count):
			if inside_x[i] == 0 or inside_y[j] == 0:
				result[j * count + i] = 0.0
				continue
			var x0: int = clampi(cx0[i], 0, last_x) - min_x
			var x1: int = clampi(cx0[i] + 1, 0, last_x) - min_x
			var q := PackedFloat32Array([patch[y0 * patch_w + x0], patch[y0 * patch_w + x1], patch[y1 * patch_w + x0], patch[y1 * patch_w + x1]])
			var even_q: bool = ((cx0[i] + ry0[j]) & 1) == 0
			if _cuts != null:
				var gx: int = x0 + min_x
				var gy: int = y0 + min_y
				result[j * count + i] = split_height(q, cut_bits(gx, gy), cut_bits(x1 + min_x, gy), cut_bits(gx, y1 + min_y), Vector2(cxf[i], ryf[j]), even_q)
				continue
			result[j * count + i] = triangle_height(q[0], q[1], q[2], q[3], Vector2(cxf[i], ryf[j]), even_q)
	return result

func _floor_at(x: float, z: float, frame: StringName, storey: int) -> float:
	var map: MapLayout = layout()
	if map == null:
		return NAN
	var point := Vector2(x / Grid.SIZE, -z / Grid.SIZE)
	for id: Variant in map.space(frame).get("members", []):
		if map.frame_of(str(id)) == frame and map.storey_of(str(id)) == storey and map.rect_of(str(id)).has_point(point):
			return room_floor(str(id))
	return NAN


func baked_floor(id: String) -> float:
	if source != Source.FINE:
		return NAN
	var map: MapLayout = layout()
	if map == null or map.frame_of(id) != MapLayout.WORLD:
		return NAN
	var fixed: Variant = surface.room_fixed.get(id) if surface != null else null
	if fixed is Dictionary and (fixed as Dictionary).has("floor"):
		return float((fixed as Dictionary)["floor"])
	if surface != null and not is_nan(surface.atop_floor(id)):
		return surface.atop_floor(id)
	if surface != null and surface.water_decks.has(id):
		return float(surface.water_decks[id])
	if map.storey_of(id) == 0:
		var level: float = reach_level(id)
		if not is_nan(level):
			return level
		var middle: Vector2 = map.rect_of(id).get_center()
		return at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)
	var entry: Variant = surface.room_heights.get(id) if surface != null else null
	if entry is Dictionary and (entry as Dictionary).has("floor") and int((entry as Dictionary).get("storey", 0)) == map.storey_of(id):
		return float((entry as Dictionary)["floor"])
	return NAN

func waded(id: String) -> bool:
	return surface != null and source == Source.FINE and surface.water_waded.has(id)

func reach_level(id: String) -> float:
	if surface == null or source != Source.FINE:
		return NAN
	return surface.water_level_of(id)

func reach_of(id: String) -> int:
	if surface == null or source != Source.FINE:
		return 0
	return int(surface.water_rooms.get(id, 0))

func fine_floor(id: String) -> float:
	if source != Source.FINE:
		return NAN
	var map: MapLayout = layout()
	if map == null or (map.realised(id) and not baked_land_room(id)):
		return NAN
	var drawn: float = baked_floor(id)
	if is_nan(drawn):
		return NAN
	var storey: int = map.storey_of(id)
	return drawn - storey * Grid.LEVEL_HEIGHT if storey != 0 else drawn

func land_under(id: String) -> float:
	var map: MapLayout = layout()
	if map == null or not has_land() or map.frame_of(id) != MapLayout.WORLD:
		return 0.0
	var middle: Vector2 = map.rect_of(id).get_center()
	return at(middle.x * Grid.SIZE, -middle.y * Grid.SIZE)



func stand_height(id: String) -> float:
	var map: MapLayout = layout()
	return room_floor(id) + (map.storey_of(id) * Grid.LEVEL_HEIGHT if map != null else 0.0)

func ground_under(id: String) -> float:
	return float(_record(id).get("g", 0.0))

func room_floor(id: String) -> float:
	return float(_record(id).get("f", 0.0))

func floor_gap(a: String, b: String) -> float:
	return room_floor(a) - room_floor(b)

func raise_of(id: String) -> float:
	if not is_nan(fine_floor(id)):
		return 0.0
	var map: MapLayout = layout()
	if map == null:
		return 0.0
	if not map.lifted.lifts.is_empty() and map.lifted.lifts.has(id):
		return map.lifted.lifts[id]
	if map.land.elevation.is_empty():
		return 0.0
	return map.land.elevation.get(id, 0.0)

func band_lift(id: String) -> float:
	var map: MapLayout = layout()
	return map.lifted.lifts.get(id, 0.0) if map != null and not map.lifted.lifts.is_empty() else 0.0

func same_band(a: String, b: String) -> bool:
	var map: MapLayout = layout()
	if map == null or map.lifted.lifts.is_empty():
		return true
	var la: float = map.lifted.lifts.get(a, 0.0)
	var lb: float = map.lifted.lifts.get(b, 0.0)
	if la == lb:
		return true
	return absf(la - lb) < Grid.LEVEL_HEIGHT * 0.5 * minf(map.scale_of(a), map.scale_of(b))

func open_lift(id: String) -> float:
	var map: MapLayout = layout()
	if map == null or not map.in_open_space(id):
		return 0.0
	return band_lift(id)


func relative_elevation(map: MapLayout, id: String, in_town: bool) -> float:
	if in_town and str(map.elevation_record(id).get("origin", "")) == "hand":
		return 0.0
	return float(map.land.elevation.get(id, 0.0))

func entrance_lift(id: String) -> float:
	return float(_record(id).get("e", 0.0))

const EDGE_INSET: float = 3.0
const RIM_INSET: float = 0.3

func edge_point(id: String, side: int, target: String = "") -> Vector3:
	var map: MapLayout = layout()
	if map == null:
		return Vector3.ZERO
	var rect: Rect2 = map.rect_of(id)
	var middle: Vector2 = rect.get_center()
	var offset := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y) if side >= 0 and side < 4 else Vector2.ZERO
	var toward: Vector2 = map.rect_of(target).get_center() - middle if not target.is_empty() and map.rooms.has(target) else offset
	if toward.length() < 0.0001:
		toward = offset if offset != Vector2.ZERO else Vector2.RIGHT
	var heading: Vector2 = toward.normalized()
	var reach: float = INF
	if absf(heading.x) > 0.0001:
		reach = minf(reach, rect.size.x * 0.5 / absf(heading.x))
	if absf(heading.y) > 0.0001:
		reach = minf(reach, rect.size.y * 0.5 / absf(heading.y))
	reach *= Grid.SIZE
	var land: bool = land_holds(id)
	var from: Vector2 = middle * Grid.SIZE
	if land:
		var plate: Variant = surface.plates.get(id) if surface != null else null
		if plate is Dictionary and (plate as Dictionary).has("rim") and (plate as Dictionary).has("c") and ((plate as Dictionary)["rim"] as Array).size() == PlateRim.BEARINGS:
			var radii: Array = (plate as Dictionary)["rim"]
			var centre: Array = (plate as Dictionary)["c"]
			from = Vector2(float(centre[0]), float(centre[1])) * Grid.SIZE
			var rim: float = PlateRim.radius_toward(PackedFloat32Array(radii), heading.angle())
			reach = minf(reach - RIM_INSET, rim - RIM_INSET)
		else:
			reach -= EDGE_INSET
	else:
		reach -= EDGE_INSET
	var point: Vector2 = from + heading * maxf(reach, 0.0)
	var x: float = point.x
	var z: float = -point.y
	return Vector3(x, at(x, z) if land else stand_height(id), z)

func is_fixed(id: String) -> bool:
	return surface != null and surface.room_fixed.has(id)

func deck_arch(id: String) -> float:
	var fixed: Variant = surface.room_fixed.get(id) if surface != null else null
	return float((fixed as Dictionary).get("arch", 0.0)) if fixed is Dictionary else 0.0

func water_near(x: float, z: float, reach: float) -> float:
	if surface == null or source != Source.FINE or surface.water_chunks.is_empty():
		return NAN
	var per: float = float(_per)
	var ci: int = roundi((x / Grid.SIZE - (_west - 0.5)) * per - 0.5)
	var cj: int = roundi(((_north + 0.5) + z / Grid.SIZE) * per - 0.5)
	var r: int = ceili(reach / (Grid.SIZE / per))
	return surface.water_level_in(ci - r, ci + r, cj - r, cj + r)

func deck_water_of(id: String) -> float:
	var map: MapLayout = layout()
	if map == null or map.frame_of(id) != MapLayout.WORLD:
		return NAN
	var middle: Vector2 = map.rect_of(id).get_center()
	return water_near(middle.x * Grid.SIZE, -middle.y * Grid.SIZE, DECK_WATER_REACH)


const SWUM_TERRAINS: Array[String] = ["WATER", "RAPIDS"]

static func in_room(room: Node, local: Vector3) -> float:
	var field: CaveRoomField = CaveRoomField.of(room)
	if field != null:
		return field.floor_at(local.x, local.z)
	var drawn: float = drawn_in_room(room, local)
	var swum: float = swum_level(room, local)
	return maxf(drawn, swum) if not is_nan(swum) else drawn

static func drawn_in_room(room: Node, local: Vector3) -> float:
	if room == null:
		return 0.0
	if room.get("surfaced") == true and room.get("_catalogue") != null:
		var layout: MapLayout = (room.get("_catalogue") as MapCatalogue).layout
		var placed: Transform3D = RectIndex.room_transform(layout, str(room.get("id")))
		var world: Vector3 = placed * Vector3(local.x, 0.0, local.z)
		return layout.ground.at(world.x, world.z) - placed.origin.y
	if room.get("surfaced") == true and room.has_meta(KEPT_LAND):
		var kept: Dictionary = room.get_meta(KEPT_LAND)
		var land: GroundHeight = kept.get("ground") as GroundHeight
		var at_placed: Transform3D = kept.get("placed", Transform3D.IDENTITY)
		var point: Vector3 = at_placed * Vector3(local.x, 0.0, local.z)
		return land.at(point.x, point.z) - at_placed.origin.y
	if not RoomGroundFacts.of(room).has_relief():
		return 0.0
	var at := Vector2(local.x, local.z) * RoomGroundFacts.of(room).relief_scale
	var mesh: Variant = room.get_meta("floor_mesh") if room.has_meta("floor_mesh") else null
	if mesh is ArrayMesh and (mesh as ArrayMesh).has_meta("floor_grid"):
		return RoomRelief.grid_height((mesh as ArrayMesh).get_meta("floor_grid"), at)
	if mesh is ArrayMesh and (mesh as ArrayMesh).has_meta(RoomRelief.FLOOR_INPUTS):
		return RoomRelief.deferred_height((mesh as ArrayMesh).get_meta(RoomRelief.FLOOR_INPUTS), at)
	return ReliefHeight.drawn_height(RoomGroundFacts.of(room).relief, RoomGroundFacts.of(room).land_edge, at)

const KEPT_LAND: StringName = &"placement_land"

static func swum_level(room: Node, local: Vector3 = Vector3.ZERO) -> float:
	if room == null or room.get("surfaced") != true:
		return NAN
	var ground: GroundHeight = null
	var placed := Transform3D.IDENTITY
	var id: String = str(room.get("id"))
	if room.get("_catalogue") != null:
		var layout: MapLayout = (room.get("_catalogue") as MapCatalogue).layout
		ground = layout.ground
		placed = RectIndex.room_transform(layout, id)
	elif room.has_meta(KEPT_LAND):
		var kept: Dictionary = room.get_meta(KEPT_LAND)
		ground = kept.get("ground") as GroundHeight
		placed = kept.get("placed", Transform3D.IDENTITY)
	var map: MapLayout = ground.layout() if ground != null else null
	if map == null or not map.rooms.has(id) or not map.terrain_of(id) in SWUM_TERRAINS:
		return NAN
	if ground.waded(id):
		return NAN
	var level: float = ground.reach_level(id)
	if is_nan(level):
		return NAN
	var world: Vector3 = placed * Vector3(local.x, 0.0, local.z)
	var drawn: float = ground.water_sheet(world.x, world.z, id)
	return (drawn if not is_nan(drawn) else level) - placed.origin.y

func water_sheet(x: float, z: float, id: String) -> float:
	var reach: int = reach_of(id)
	if reach <= 0:
		return NAN
	var at: Vector2 = quad_index(x, z)
	return surface.water_sheet_at(at.x, at.y, reach)

func relief_scale(id: String) -> float:
	return float(_record(id).get("s", 1.0))

func holes_in(frame: StringName) -> Array[Vector3i]:
	var kept: Array[Vector3i] = []
	var map: MapLayout = layout()
	if map != null:
		kept.assign(map.claimed.holes.get(frame, []))
	return kept

func relief(id: String) -> PackedFloat32Array:
	return _floats(id, "rl")

func edge(id: String) -> PackedFloat32Array:
	return _floats(id, "ed")

func plain_relief(id: String) -> PackedFloat32Array:
	return _floats(id, "rf") if _record(id).has("rf") else relief(id)

func _floats(id: String, key: String) -> PackedFloat32Array:
	var found: Variant = _record(id).get(key)
	if found is PackedFloat32Array or found is PackedFloat64Array or found is Array:
		return PackedFloat32Array(found)
	return PackedFloat32Array()

func land_cell(id: String) -> bool:
	var map: MapLayout = layout()
	if map == null or not map.rect_of(id).size.is_equal_approx(Vector2.ONE):
		return false
	var relief: float = relief_scale(id)
	return is_equal_approx(MapLayout.room_scale(map, id), 1.0 if relief >= 1.0 - ReliefMaths.NONE_EPSILON else relief)

func ground_colour(id: String) -> Color:
	return _record(id).get("gc", Color(GroundKinds.COLOUR_NONE))

func ground_type(id: String) -> int:
	return int(_record(id).get("gt", 0))

func marshiness(id: String) -> float:
	return float(_record(id).get("mh", 0.0))

func lies_open(id: String) -> bool:
	return bool(_record(id).get("lo", false))

func across(id: String, side: int) -> Dictionary:
	var steps: Array = _record(id).get("ac", [])
	return steps[side] if side >= 0 and side < steps.size() and steps[side] is Dictionary else {}

func controls(id: String) -> PackedFloat32Array:
	return _floats(id, "ct")

func abutting(id: String, side: int) -> Array:
	var banks: Array = _record(id).get("ab", [])
	return banks[side] if side >= 0 and side < banks.size() else []

func ground_way_side(id: String, direction: String) -> int:
	return int((_record(id).get("gw", {}) as Dictionary).get(direction, -1))

func path_climbs(id: String) -> Array:
	return _record(id).get("pc", [])

func settled(id: String) -> bool:
	return bool(_record(id).get("st", false))

func faces_ring(id: String, side: int) -> bool:
	var sides: Array = _record(id).get("rg", [])
	return side >= 0 and side < sides.size() and bool(sides[side])

func deck_over(id: String) -> String:
	return str(_record(id).get("dk", ""))

func world_grid(id: String) -> bool:
	return bool(_record(id).get("wg", false))

func cell_grounds(id: String) -> PackedColorArray:
	var found: Variant = _record(id).get("cg")
	return found if found is PackedColorArray else PackedColorArray()

func land_spans(id: String) -> Array:
	var found: Variant = _record(id).get("sp")
	return found if found is Array else [[], [], [], []]

func floor_spans(id: String) -> Array:
	var spans: Array = land_spans(id).duplicate()
	for _side: int in range(4):
		spans.append([])
	return spans

func ground_rects(id: String) -> Dictionary:
	var found: Variant = _record(id).get("gr")
	if not found is Dictionary:
		return {}
	var rects: Array[Vector4] = []
	rects.assign((found as Dictionary).get("rects", []))
	return {"rects": rects, "grounds": (found as Dictionary).get("grounds", PackedColorArray())}

func blend_ground(id: String) -> Array:
	var found: Variant = _record(id).get("bg")
	return found if found is Array else []

func cell_room(id: String, east: int, south: int) -> String:
	var found: Variant = _record(id).get("cr")
	if not found is PackedStringArray or (found as PackedStringArray).size() != 9:
		return ""
	return (found as PackedStringArray)[(south + 1) * 3 + east + 1]

func tile_ground(id: String) -> Array:
	var record: Dictionary = _record(id)
	return [record.get("tt", Color(GroundKinds.COLOUR_NONE)), int(record.get("tk", 0)), record.get("tw", Color(0, 0, 0, 0)), record.has("ts")]

func secret_sides(id: String) -> int:
	return int(_record(id).get("ts", 0))

func road_offsets(id: String) -> PackedByteArray:
	var found: Variant = _record(id).get("ro")
	return found if found is PackedByteArray else PackedByteArray()

func road_cell(id: String) -> Variant:
	return _record(id).get("rc")

func road_snapshot(id: String) -> Dictionary:
	var found: Variant = _record(id).get("rs")
	return found if found is Dictionary else {}

static func open_cell(layout: MapLayout, cell: Vector3i) -> bool:
	return layout.rooms_at(MapLayout.WORLD, cell).is_empty() and not layout.covered(MapLayout.WORLD, cell) \
		and is_nan(layout.footprint_level(cell)) and layout.ground.at_cell(cell) > 0.5

func land_side(id: String, side: int) -> int:
	var sides: Variant = _record(id).get("ls")
	return int((sides as Array)[side]) if sides is Array and side >= 0 and side < (sides as Array).size() else ReliefMaths.NONE

func house(id: String) -> bool:
	return bool(_record(id).get("H", false))

func own_ground(id: String) -> bool:
	return bool(_record(id).get("O", false))

func surfaced(id: String) -> bool:
	return bool(_record(id).get("S", false))

var _unbaked_told: bool = false

func _record(id: String) -> Dictionary:
	var map: MapLayout = layout()
	if map == null:
		return {}
	var record: Variant = map.grounds.get(id)
	if record is Dictionary:
		return record
	if map.grounds.is_empty() and not _unbaked_told and not map.rooms.is_empty():
		_unbaked_told = true
		push_error("GroundHeight: the layout holds no baked ground records (layout.json `grounds`): run the bake")
	return {}

static func floor_ray(layout: MapLayout, active: StringName, start: Vector3, direction: Vector3, origin: Vector3i, room: String) -> Vector3:
	if absf(direction.y) < 0.00001 or not layout.rooms.has(room):
		return Vector3.INF
	var on_land: bool = layout.has_land() and active == MapLayout.WORLD
	var ground: String = room
	var level: float = RectIndex.room_transform(layout, ground, active, origin).origin.y
	var raised: float = layout.ground.raise_of(ground)
	var offset: float = level - (layout.ground.at_cell(layout.cell_of(ground)) + raised if on_land else 0.0)
	var hit := Vector3.INF
	for attempt: int in range(6 if on_land else 1):
		var distance: float = (level - start.y) / direction.y
		if distance < 0.0:
			return hit
		hit = start + direction * distance
		if not on_land:
			break
		var next: float = offset + layout.ground.at_local(Vector2(hit.x, hit.z), origin)
		if absf(next - level) < 0.05:
			break
		level = next
	return hit

static func land_between(layout: MapLayout, point: Vector2) -> float:
	return lands_between(layout, PackedVector2Array([point]))[0]

static func lands_between(layout: MapLayout, points: PackedVector2Array) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for point: Vector2 in points:
		result.append(layout.ground.at(point.x * Grid.SIZE, -point.y * Grid.SIZE))
	return result

static func land_drawn(layout: MapLayout, point: Vector2) -> float:
	if layout.ground != null and layout.ground.has_fine():
		return layout.ground.at(point.x * Grid.SIZE, -point.y * Grid.SIZE)
	var per_cell: float = Grid.SIZE / ReliefMaths.EDGE_STEP
	var x: float = point.x * per_cell
	var z: float = -point.y * per_cell
	var x0: float = floorf(x)
	var z0: float = floorf(z)
	var u: float = x - x0
	var v: float = z - z0
	var heights: PackedFloat32Array = lands_between(layout, PackedVector2Array([Vector2(x0, -z0) / per_cell, Vector2(x0 + 1.0, -z0) / per_cell,
		Vector2(x0, -(z0 + 1.0)) / per_cell, Vector2(x0 + 1.0, -(z0 + 1.0)) / per_cell]))
	if u + v <= 1.0:
		return heights[0] + u * (heights[1] - heights[0]) + v * (heights[2] - heights[0])
	return heights[3] + (1.0 - u) * (heights[2] - heights[3]) + (1.0 - v) * (heights[1] - heights[3])
