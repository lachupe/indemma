## The field the surround is sampled from: the holes, the rooms nearest each tile, the noises, and what
## has been sampled so far on the lattice of FINE-apart points, so that a point shared by tiles is worked
## out once.
class_name SurroundField
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var bounds := Rect2()
var x0 := PackedFloat32Array()
var y0 := PackedFloat32Array()
var x1 := PackedFloat32Array()
var y1 := PackedFloat32Array()
var floors := PackedFloat32Array()
## A hole's relief where its room stands on a slope (a hole's "relief", gather_some(): TerrainFacts.relief_of()),
## by which its floor is read at a point of its edge (GroundHeight.room_lift_at()); an empty one for a level room.
## And whether any hole has one.
var reliefs: Array[PackedFloat32Array] = []
## 1 for a hole whose room's ceiling is out of sight (a hole's "dark"), and whether any is.
var darks := PackedByteArray()
var has_dark: bool = false
## How far past a hole the rock's face stands back (a hole's "reach": a room of a vast place's envelope, TODO
## FEAT.29), 0 for a room's own FACE; and whether any hole has one. Within the reach the surround lies sunk under
## PlaceEnvelope's floor, in the dark, and its rock past it is dimmed (ENVELOPE_DIM).
var reaches := PackedFloat32Array()
var has_reach: bool = false
## Per hole with a reach, its reach by side (west, north, east, south in the window: -x, -y, +x, +y), four a hole; a
## near wall's less than 0 (PlaceEnvelope.WALL_REACH). And its recesses, [middle, outward normal] pairs.
var side_reach := PackedFloat32Array()
var recesses: Array[PackedVector2Array] = []
var has_tilt: bool = false
## 0 a footprint, 1 rock, 2 ground.
var skies := PackedInt32Array()
## 1 for a hole cut out of the surround, 0 for the way out.
var cuts := PackedInt32Array()
## Who owns the rock in a frame the cave shell draws (FEAT.212): the bake's plane of the storey drawn (FrameLandFile.shell_plane(), FIX.652
## option C, by that storey's rooms alone: FIX.974), 1 where
## the shell's rock stands, so the surround draws nothing there, nor past the plane. Window units as the cap's: the first point's corner,
## a point's width, the points across and down. Whether the frame is the shell's, and whether the last sample stood on the shell's rock.
var has_shell_plane: bool = false
var shell_points := PackedByteArray()
var shell_x: float = 0.0
var shell_z: float = 0.0
var shell_step: float = 1.0
var shell_wide: int = 0
var shell_deep: int = 0
var s_shell: bool = false
## The holes of an open shaft (a hole's "void", ChimneyLevels.holes_for()): nothing of the surround is drawn over
## them, not even sunk under a floor, for there is none. Their rectangles, and whether there is any.
var voids: Array[Rect2] = []
var has_rock: bool = false
var has_ground: bool = false
var level_floor: float = 0.0
## The instance sea (FIX.69): 1 for a hole of the sea (open water, or a waterfront's seed); whether there is a sea
## and its level; and the last sample's share of it.
## The frame's baked land under the rooms and water of every storey (FrameLand.cap_of(), FIX.449): the surround's rock never
## stands over it. Window units: the first point's corner (cap_x, cap_z), a point's width, the points across and down, the window's
## lift off the frame's units, and the window rectangle of the points that hold one.
var has_cap: bool = false
var cap := PackedFloat32Array()
var cap_x: float = 0.0
var cap_z: float = 0.0
var cap_step: float = 1.0
var cap_wide: int = 0
var cap_deep: int = 0
var cap_lift: float = 0.0
var cap_box := Rect2()
var has_kinds: bool = false
var kind_rock := PackedByteArray()
var seas := PackedByteArray()
var has_sea: bool = false
var sea_y: float = NAN
var s_sea: float = 0.0
## The floor the last sample stands on: the rooms' round it (base_at()).
var s_base: float = 0.0
var wets := PackedFloat32Array()
var nearest: Dictionary[Vector2i, PackedInt32Array] = {}
var nearest_by_land: Dictionary[int, Dictionary] = {}
var near: Dictionary[Vector2i, PackedInt32Array] = {}
var wander_noise := FastNoiseLite.new()
var rough_noise := FastNoiseLite.new()
var fine_noise := FastNoiseLite.new()
var tone_noise := FastNoiseLite.new()
var rock_colour := InstanceSurround.ROCK_EARTH
var grounds: Array[Color] = []
var seed: int = 0
## The lattice: its corner, its size, and what was sampled at each point.
var start := Vector2.ZERO
var width: int = 0
var heights := PackedFloat32Array()
var tints := PackedColorArray()
var rocky := PackedFloat32Array()
var flags := PackedByteArray()
var sampled: int = 0
var rock_points: int = 0
var ground_points: int = 0
# The last sample.
var s_height: float = 0.0
var s_colour := Color()
var s_rockness: float = 0.0
var s_out: float = 0.0
var s_inside: bool = false
## How much the point last asked its lie (normal_at()) stands in a hollow, for the shading.
var s_cavity: float = 0.0
## How far the last sample stands in the open wedge of a room that looks out, 0 to 1.
var s_open: float = 0.0
## The wedges of the rooms that look out (InstanceSurround.wedge_of()).
var w_apex := PackedVector2Array()
var w_facing := PackedVector2Array()
var w_side := PackedVector2Array()
var w_floor := PackedFloat32Array()
## A round wedge's half size (InstanceSurround.wedge_of(), side "all"), zero for one that faces a side.
var w_half := PackedVector2Array()
var opens := PackedFloat32Array()
## Per point of the lattice, 1 where it stood on the cave shell's rock (s_shell).
var shelled := PackedByteArray()
## A place's earthworks (InstanceSurround.earthworks_of()): its bank's and fosse's lines, the bank's top and the
## fosse's floor, 1 for each hole the fosse is dug under (a bridge), the box past which neither reaches, and how
## much the last sample stood in the fosse.
var has_works: bool = false
var bank_line := PackedVector2Array()
var fosse_line := PackedVector2Array()
var bank_top: float = 0.0
var fosse_bottom: float = 0.0
var spans := PackedByteArray()
var works_box := Rect2()
var s_fosse: float = 0.0

func _init(holes: Array[Dictionary], look: Dictionary, noise_seed: int) -> void:
	seed = noise_seed
	rock_colour = look.get("rock", InstanceSurround.ROCK_EARTH)
	grounds.assign(look.get("grounds", [Color(0.42, 0.45, 0.34)]))
	var total: float = 0.0
	var cut_count: int = 0
	bounds = holes[0]["rect"]
	for hole: Dictionary in holes:
		var rect: Rect2 = hole["rect"]
		bounds = bounds.merge(rect)
		if bool(hole.get("void", false)):
			voids.append(rect)
		x0.append(rect.position.x)
		y0.append(rect.position.y)
		x1.append(rect.end.x)
		y1.append(rect.end.y)
		floors.append(float(hole["floor"]))
		darks.append(1 if bool(hole.get("dark", false)) else 0)
		has_dark = has_dark or bool(hole.get("dark", false))
		reaches.append(maxf(float(hole.get("reach", 0.0)), 0.0))
		has_reach = has_reach or reaches[reaches.size() - 1] > 0.0
		var by_side: Variant = hole.get("side_reach")
		for side: int in range(4):
			side_reach.append(float((by_side as PackedFloat32Array)[side]) if by_side is PackedFloat32Array \
				and (by_side as PackedFloat32Array).size() == 4 else reaches[reaches.size() - 1])
		var pressed := PackedVector2Array()
		for recess: Variant in hole.get("recesses", []):
			pressed.append_array(recess as PackedVector2Array)
		recesses.append(pressed)
		var relief: Variant = hole.get("relief")
		if relief is PackedFloat32Array and (relief as PackedFloat32Array).size() >= ReliefMaths.LIFT_AT + 9:
			reliefs.append(relief as PackedFloat32Array)
			has_tilt = true
		else:
			reliefs.append(PackedFloat32Array())
		var sky: String = hole["sky"]
		skies.append(1 if sky == InstanceSurround.UNDERGROUND else (2 if sky == InstanceSurround.OPEN or sky == InstanceSurround.ROOFED else 0))
		has_rock = has_rock or sky == InstanceSurround.UNDERGROUND
		has_ground = has_ground or sky == InstanceSurround.OPEN or sky == InstanceSurround.ROOFED
		var cut: bool = not bool(hole.get("virtual", false))
		cuts.append(1 if cut else 0)
		seas.append((2 if bool(hole.get("front", false)) else 1) if bool(hole.get("sea", false)) else 0)
		has_sea = has_sea or bool(hole.get("sea", false))
		if cut:
			total += float(hole["floor"])
			cut_count += 1
	level_floor = total / maxi(cut_count, 1)
	var land: Dictionary = look.get("land_cap", {})
	if not land.is_empty():
		var said: Dictionary = (land["file"] as FrameLandFile).cap_of(StringName(str(land["frame"])), int(land.get("storey", 127)))
		if not said.is_empty():
			var origin: Vector3i = land["origin"]
			cap = said["cap"]
			kind_rock = said["rock"]
			cap_step = Grid.SIZE / float(said["per"])
			cap_x = (float(said["west"]) - 0.5 - origin.x) * Grid.SIZE
			cap_z = (-float(said["north"]) - 0.5 + origin.y) * Grid.SIZE
			cap_wide = int(said["wide"])
			cap_deep = int(said["deep"])
			cap_lift = float(origin.z) * float(said["level_height"])
			has_kinds = cap_wide > 0 and cap_deep > 0
			var box: Rect2i = said.get("box", Rect2i())
			if box.has_area():
				cap_box = Rect2(cap_x + box.position.x * cap_step, cap_z + box.position.y * cap_step, box.size.x * cap_step, box.size.y * cap_step)
				has_cap = true
	var shell: Dictionary = look.get("shell_plane", {})
	if not shell.is_empty():
		var file: FrameLandFile = shell["file"]
		var plane: Dictionary = file.shell_plane(StringName(str(shell["frame"])), int(shell["storey"]))
		if not plane.is_empty():
			var origin: Vector3i = shell["origin"]
			shell_points = plane["plane"]
			shell_step = Grid.SIZE / float(plane["per"])
			shell_x = (float(plane["west"]) - 0.5 - origin.x) * Grid.SIZE
			shell_z = (-float(plane["north"]) - 0.5 + origin.y) * Grid.SIZE
			shell_wide = int(plane["wide"])
			shell_deep = int(plane["deep"])
			has_shell_plane = true
			close_cells(TypedRead.arr(shell, "closed"))
	sea_y = float(look.get("sea_y", NAN))
	has_sea = has_sea and not is_nan(sea_y)
	for wedge: Dictionary in look.get("wedges", []):
		w_apex.append(wedge["apex"])
		w_facing.append(wedge["facing"])
		w_side.append(wedge["side"])
		w_floor.append(float(wedge["floor"]))
		w_half.append(wedge.get("half", Vector2.ZERO))
	spans.resize(holes.size())
	var works: Dictionary = look.get("earthworks", {})
	if not works.is_empty():
		has_works = true
		bank_line = works.get("bank", PackedVector2Array())
		fosse_line = works.get("fosse", PackedVector2Array())
		bank_top = float(works.get("top", 0.0))
		fosse_bottom = float(works.get("bottom", 0.0))
		var first: bool = true
		for line: PackedVector2Array in [bank_line, fosse_line]:
			for point: Vector2 in line:
				works_box = Rect2(point, Vector2.ZERO) if first else works_box.expand(point)
				first = false
		works_box = works_box.grow(InstanceSurround.BANK_HALF + InstanceSurround.BANK_SLOPE + InstanceSurround.FOSSE_HALF + InstanceSurround.FOSSE_SLOPE)
		for index: int in range(holes.size()):
			for span: Rect2 in works.get("spans", []):
				if (holes[index]["rect"] as Rect2).is_equal_approx(span):
					spans[index] = 1
	wander_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	wander_noise.seed = seed
	wander_noise.frequency = 1.0 / 44.0
	rough_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rough_noise.seed = seed + 7
	rough_noise.frequency = 1.0 / 13.0
	fine_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fine_noise.seed = seed + 9
	fine_noise.frequency = 1.0 / 4.5
	tone_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	tone_noise.seed = seed + 21
	tone_noise.frequency = 1.0 / 23.0
	for index: int in range(holes.size()):
		var grown: float = reaches[index] + InstanceSurround.FACE if reaches[index] > 0.0 else 0.0
		bounds = bounds.merge(Rect2(x0[index] - grown, y0[index] - grown, x1[index] - x0[index] + grown * 2.0, y1[index] - y0[index] + grown * 2.0))
	var reached: Rect2 = bounds.merge(cap_box) if has_cap else bounds
	var low := Vector2i(floori(reached.position.x / InstanceSurround.TILE) - 6, floori(reached.position.y / InstanceSurround.TILE) - 6)
	var high := Vector2i(floori(reached.end.x / InstanceSurround.TILE) + 6, floori(reached.end.y / InstanceSurround.TILE) + 6)
	flood(nearest, range(holes.size()), low, high)
	var by_land: Dictionary[int, Array] = {}
	for index: int in range(holes.size()):
		var kind: int = land_of(index)
		if not by_land.has(kind):
			by_land[kind] = []
		by_land[kind].append(index)
	for kind: int in by_land:
		var held: Dictionary[Vector2i, PackedInt32Array] = {}
		flood(held, by_land[kind], low, high)
		nearest_by_land[kind] = held

## Fills `into` with, for each tile within low..high, the holes of `indices` of the first tile that reached it from
## the tiles they overlap, outward tile by tile.
func flood(into: Dictionary[Vector2i, PackedInt32Array], indices: Array, low: Vector2i, high: Vector2i) -> void:
	var front: Array[Vector2i] = []
	for index: int in indices:
		# A hole with a reach is the nearest as far as its reach and its face go (TODO FEAT.29).
		var grown: float = reaches[index] + InstanceSurround.FACE if reaches[index] > 0.0 else 0.0
		for by: int in range(floori((y0[index] - grown) / InstanceSurround.TILE), floori((y1[index] + grown - 0.001) / InstanceSurround.TILE) + 1):
			for bx: int in range(floori((x0[index] - grown) / InstanceSurround.TILE), floori((x1[index] + grown - 0.001) / InstanceSurround.TILE) + 1):
				var bucket := Vector2i(bx, by)
				if not into.has(bucket):
					front.append(bucket)
				var held: PackedInt32Array = into.get(bucket, PackedInt32Array())
				held.append(index)
				into[bucket] = held
	var ways: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var head: int = 0
	while head < front.size():
		var bucket: Vector2i = front[head]
		head += 1
		for way: Vector2i in ways:
			var next: Vector2i = bucket + way
			if into.has(next) or next.x < low.x or next.y < low.y or next.x > high.x or next.y > high.y:
				continue
			into[next] = into[bucket]
			front.append(next)

func candidates(bucket: Vector2i) -> PackedInt32Array:
	var found: PackedInt32Array = near.get(bucket, PackedInt32Array())
	if not found.is_empty() or near.has(bucket):
		return found
	var gathered := PackedInt32Array()
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			for index: int in nearest.get(bucket + Vector2i(dx, dy), PackedInt32Array()):
				if not gathered.has(index):
					gathered.append(index)
			for land: int in nearest_by_land:
				var held: Dictionary[Vector2i, PackedInt32Array] = nearest_by_land[land]
				for index: int in held.get(bucket + Vector2i(dx, dy), PackedInt32Array()):
					if not gathered.has(index):
						gathered.append(index)
	var box := Rect2(Vector2(bucket) * InstanceSurround.TILE, Vector2(InstanceSurround.TILE, InstanceSurround.TILE))
	var corners: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	var best: Dictionary[int, float] = {}
	var nearest_of := PackedFloat32Array()
	for index: int in gathered:
		var kind: int = kind_of(index)
		var furthest: float = 0.0
		for corner: Vector2 in corners:
			furthest = maxf(furthest, hole_distance(index, corner))
		best[kind] = minf(best.get(kind, INF), furthest)
		var rect := Rect2(x0[index], y0[index], x1[index] - x0[index], y1[index] - y0[index])
		var gap_x: float = maxf(maxf(rect.position.x - box.end.x, box.position.x - rect.end.x), 0.0)
		var gap_y: float = maxf(maxf(rect.position.y - box.end.y, box.position.y - rect.end.y), 0.0)
		nearest_of.append(sqrt(gap_x * gap_x + gap_y * gap_y) - reaches[index])
	for k: int in range(gathered.size()):
		var index: int = gathered[k]
		if nearest_of[k] <= best[kind_of(index)] + 0.01:
			found.append(index)
	near[bucket] = found
	return found

func lattice(corner: Vector2, columns: int, rows: int) -> void:
	start = corner
	width = columns * 4 + 1
	var size: int = width * (rows * 4 + 1)
	heights.resize(size)
	tints.resize(size)
	rocky.resize(size)
	flags.resize(size)
	opens.resize(size)
	shelled.resize(size)
	wets.resize(size)
	flags.fill(0)

## How far a point is from the nearest hole cut out, from the holes near it.
func distance(at: Vector2) -> float:
	var best: float = INF
	for index: int in candidates(Vector2i(floori(at.x / InstanceSurround.TILE), floori(at.y / InstanceSurround.TILE))):
		if cuts[index] == 1:
			best = minf(best, hole_distance(index, at))
	return best

## How far a point is from a hole, less its reach (a vast place's envelope): its rock's face stands that far back.
func hole_distance(index: int, at: Vector2) -> float:
	var dx: float = maxf(x0[index] - at.x, at.x - x1[index])
	var dy: float = maxf(y0[index] - at.y, at.y - y1[index])
	if dx <= 0.0 and dy <= 0.0:
		return maxf(dx, dy) - reaches[index]
	dx = maxf(dx, 0.0)
	dy = maxf(dy, 0.0)
	return sqrt(dx * dx + dy * dy) - reaches[index]

## How far a hole of a vast place pushes its rock back at a point (TODO FEAT.29): its reach toward the point, blended
## between its sides' (PlaceEnvelope.directional_reach()); a far side's wandering by a share of it, a near wall's
## by WALL_WANDER units either way, so neither stands in a straight line; deeper by a recess's depth in a blocked
## passage mouth.
func envelope_reach(index: int, at: Vector2) -> float:
	var rect := Rect2(x0[index], y0[index], x1[index] - x0[index], y1[index] - y0[index])
	var reach: float = PlaceEnvelope.directional_reach(rect, side_reach.slice(index * 4, index * 4 + 4), at)
	if reach > 0.0:
		reach *= 1.0 + InstanceSurround.ENVELOPE_WANDER * wander_noise.get_noise_2d(at.x * 2.3 + 57.0, at.y * 2.3)
	else:
		reach += PlaceEnvelope.WALL_WANDER * rough_noise.get_noise_2d(at.x * 1.7 + 11.0, at.y * 1.7 - 5.0)
	var pressed: PackedVector2Array = recesses[index]
	for k: int in range(0, pressed.size(), 2):
		reach += PlaceEnvelope.recess_depth(pressed[k], pressed[k + 1], at)
	return reach

func land_of(index: int) -> int:
	return 3 if seas[index] > 0 else skies[index]

func kind_of(index: int) -> int:
	return skies[index] * 2 + cuts[index] + mini(seas[index], 1) * 8 + (16 if reaches[index] > 0.0 else 0)

## Whether a tile lies wholly inside one hole cut out.
func swallowed(box: Rect2) -> bool:
	for index: int in nearest.get(Vector2i(floori(box.get_center().x / InstanceSurround.TILE), floori(box.get_center().y / InstanceSurround.TILE)), PackedInt32Array()):
		if cuts[index] == 1 and x0[index] <= box.position.x and y0[index] <= box.position.y \
				and x1[index] >= box.end.x and y1[index] >= box.end.y:
			return true
	return false

## Whether a point of the mesh (x, z of the window) stands over an open shaft's void (`voids`).
func in_void(at: Vector3) -> bool:
	for rect: Rect2 in voids:
		if at.x >= rect.position.x and at.x <= rect.end.x and at.z >= rect.position.y and at.z <= rect.end.y:
			return true
	return false

func close_cells(cells: Array) -> void:
	shell_points = shell_points.duplicate()
	for cell: Rect2 in cells:
		var first := Vector2i(((cell.position - Vector2(shell_x, shell_z)) / shell_step).floor()).max(Vector2i.ZERO)
		var last := Vector2i(((cell.end - Vector2(shell_x, shell_z)) / shell_step).floor()).min(Vector2i(shell_wide, shell_deep) - Vector2i.ONE)
		for j: int in range(first.y, last.y + 1):
			for i: int in range(first.x, last.x + 1):
				shell_points[j * shell_wide + i] = 1

## Whether the cave shell's rock owns window point `at` (FrameLandFile.shell_plane()): its plane says so, and in a frame the shell draws
## every point past the plane is the shell's too (the bake's plane holds the whole surround where kept rooms share the frame). False
## in a frame the shell does not draw.
func shell_at(at: Vector2) -> bool:
	if not has_shell_plane:
		return false
	var i: int = floori((at.x - shell_x) / shell_step)
	var j: int = floori((at.y - shell_z) / shell_step)
	if i < 0 or j < 0 or i >= shell_wide or j >= shell_deep:
		return true
	return shell_points[j * shell_wide + i] == 1

func rock_stands(at: Vector2) -> bool:
	if not has_shell_plane:
		return false
	var i: int = floori((at.x - shell_x) / shell_step)
	var j: int = floori((at.y - shell_z) / shell_step)
	return i >= 0 and j >= 0 and i < shell_wide and j < shell_deep and shell_points[j * shell_wide + i] == 1

## Whether a point stands inside a hole cut out.
func covered(at: Vector2) -> bool:
	for index: int in nearest.get(Vector2i(floori(at.x / InstanceSurround.TILE), floori(at.y / InstanceSurround.TILE)), PackedInt32Array()):
		if cuts[index] == 1 and at.x > x0[index] and at.x < x1[index] and at.y > y0[index] and at.y < y1[index]:
			return true
	return false

## Whether a point of the lattice may wander: not on a room's edge, nor inside one.
func wanders(point: Vector2i) -> bool:
	sample_lattice(point)
	return s_out > 0.5

func sample_lattice(point: Vector2i) -> void:
	var index: int = point.y * width + point.x
	if flags[index] == 0:
		sample(start + Vector2(point) * InstanceSurround.FINE)
		heights[index] = s_height
		tints[index] = s_colour
		rocky[index] = s_rockness
		flags[index] = 1 if s_out > 0.5 else 2
		opens[index] = s_open
		shelled[index] = 1 if s_shell else 0
		wets[index] = s_sea
		if s_rockness >= 0.5:
			rock_points += 1
		else:
			ground_points += 1
		return
	s_height = heights[index]
	s_colour = tints[index]
	s_rockness = rocky[index]
	s_out = 1.0 if flags[index] == 1 else 0.0
	s_open = opens[index]
	s_shell = shelled[index] == 1
	s_sea = wets[index]

## A point of the lattice, where it stands.
func point(lattice_point: Vector2i) -> Vector3:
	sample_lattice(lattice_point)
	var at: Vector2 = start + Vector2(lattice_point) * InstanceSurround.FINE
	return Vector3(at.x, s_height, at.y)

## The lie of the surround at a point of the lattice, from the points `span` away on either side.
func normal_at(lattice_point: Vector2i, span: int) -> Vector3:
	var last: int = heights.size() / width - 1
	var west: float = point(Vector2i(maxi(lattice_point.x - span, 0), lattice_point.y)).y
	var east: float = point(Vector2i(mini(lattice_point.x + span, width - 1), lattice_point.y)).y
	var north: float = point(Vector2i(lattice_point.x, maxi(lattice_point.y - span, 0))).y
	var south: float = point(Vector2i(lattice_point.x, mini(lattice_point.y + span, last))).y
	# A hollow -- the foot of a face, the inside corner of a ledge -- stands under its neighbours: darker.
	var own: float = point(lattice_point).y
	s_cavity = clampf(((west + east + north + south) * 0.25 - own) * 0.35, 0.0, 0.3)
	return Vector3(west - east, 2.0 * span * InstanceSurround.FINE, north - south).normalized()

## How far a point stands inside a wedge by its angle, 0 outside to 1 well inside.
func wedge_share(at: Vector2, index: int) -> float:
	if w_half[index].x > 0.0:
		return 1.0
	var from: Vector2 = at - w_apex[index]
	var length: float = from.length()
	if length < 0.001:
		return 0.0
	return smoothstep(InstanceSurround.WEDGE_COS - 0.06, InstanceSurround.WEDGE_COS + 0.01, from.dot(w_facing[index]) / length)

## How far a point stands past a wedge's side: along its facing, or for a round wedge out from its rectangle.
func ahead_of(at: Vector2, index: int) -> float:
	var half: Vector2 = w_half[index]
	if half.x > 0.0:
		var d: Vector2 = ((at - w_apex[index]).abs() - half).max(Vector2.ZERO)
		return d.length()
	return (at - w_side[index]).dot(w_facing[index])

## How much nearer the side a round wedge's fall begins than a facing one's (LIP - ROUND_LIP), else 0.
func lip_of(index: int) -> float:
	return InstanceSurround.LIP - InstanceSurround.ROUND_LIP if w_half[index].x > 0.0 else 0.0

## How far a point off the lattice stands in the open past an opening, for the skirt.
func open_at(at: Vector2) -> float:
	var open: float = 0.0
	for index: int in range(w_apex.size()):
		var ahead: float = ahead_of(at, index) + lip_of(index)
		if ahead > InstanceSurround.LIP + 3.0:
			open = maxf(open, wedge_share(at, index))
	return open

## A point moved off the lattice, sampled where it went.
func point_at(at: Vector2, _lattice_point: Vector2i) -> Vector3:
	sample(at)
	return Vector3(at.x, s_height, at.y)

func colour_at(lattice_point: Vector2i) -> Color:
	sample_lattice(lattice_point)
	return s_colour

func sea_at(lattice_point: Vector2i) -> float:
	sample_lattice(lattice_point)
	return s_sea

func rockness_at(lattice_point: Vector2i) -> float:
	sample_lattice(lattice_point)
	return s_rockness

## The surround at a point: its height, its colour and how much it is rock. The work a point costs is
## most of the surround's, so it does only what the point needs: inside a room nothing but its depth, and
## the colours of rock or ground only where there is some.
## The baked land's ceiling at a window point (has_cap), INF where no room or water of the frame holds it.
func rock_at(at: Vector2) -> float:
	var u: float = (at.x - cap_x) / cap_step - 0.5
	var v: float = (at.y - cap_z) / cap_step - 0.5
	var i: int = floori(u)
	var j: int = floori(v)
	var fu: float = u - i
	var fv: float = v - j
	return lerpf(lerpf(kind_rock_of(i, j), kind_rock_of(i + 1, j), fu), lerpf(kind_rock_of(i, j + 1), kind_rock_of(i + 1, j + 1), fu), fv)

func kind_rock_of(i: int, j: int) -> float:
	return float(kind_rock[clampi(j, 0, cap_deep - 1) * cap_wide + clampi(i, 0, cap_wide - 1)])

func cap_at(at: Vector2) -> float:
	var i: int = floori((at.x - cap_x) / cap_step)
	var j: int = floori((at.y - cap_z) / cap_step)
	if i < 0 or j < 0 or i >= cap_wide or j >= cap_deep:
		return INF
	return cap[j * cap_wide + i] - cap_lift

## Whether any point of a window rectangle has the baked land's ceiling (has_cap).
func capped(box: Rect2) -> bool:
	if not has_cap or not cap_box.intersects(box):
		return false
	var part: Rect2 = cap_box.intersection(box)
	for j: int in range(maxi(floori((part.position.y - cap_z) / cap_step), 0), mini(ceili((part.end.y - cap_z) / cap_step), cap_deep)):
		for i: int in range(maxi(floori((part.position.x - cap_x) / cap_step), 0), mini(ceili((part.end.x - cap_x) / cap_step), cap_wide)):
			if cap[j * cap_wide + i] < INF:
				return true
	return false

func over_land_gap(a: Vector3, b: Vector3, c: Vector3) -> bool:
	if not has_kinds:
		return false
	var corners: Array[Vector2] = [Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)]
	var low: Vector2 = corners[0].min(corners[1]).min(corners[2])
	var high: Vector2 = corners[0].max(corners[1]).max(corners[2])
	for j: int in range(maxi(floori((low.y - cap_z) / cap_step), 0), mini(ceili((high.y - cap_z) / cap_step), cap_deep)):
		for i: int in range(maxi(floori((low.x - cap_x) / cap_step), 0), mini(ceili((high.x - cap_x) / cap_step), cap_wide)):
			if kind_rock[j * cap_wide + i] == 1 and reaches_into(corners, Rect2(cap_x + i * cap_step, cap_z + j * cap_step, cap_step, cap_step)):
				return true
	return false

static func reaches_into(corners: Array[Vector2], square: Rect2) -> bool:
	for k: int in range(3):
		var from: Vector2 = corners[k]
		var inward: Vector2 = (corners[(k + 1) % 3] - from).orthogonal()
		if inward.dot(corners[(k + 2) % 3] - from) < 0.0:
			inward = -inward
		var furthest := Vector2(square.end.x if inward.x > 0.0 else square.position.x, square.end.y if inward.y > 0.0 else square.position.y)
		if inward.dot(furthest - from) <= 0.0:
			return false
	return true

func sample(at: Vector2) -> void:
	sampled += 1
	var near_any: float = INF
	var near_cut: float = INF
	var near_rock: float = INF
	var near_ground: float = INF
	var near_sea: float = INF
	var near_foot: float = INF
	var in_front: bool = false
	var floor_y: float = level_floor
	var base_sum: float = 0.0
	var base_weight: float = 0.0
	var near_dark: float = INF
	var dark_floor: float = 0.0
	var near_envelope: float = INF
	var near_plain: float = INF
	var near_rect: float = INF
	var bucket_now := Vector2i(floori(at.x / InstanceSurround.TILE), floori(at.y / InstanceSurround.TILE))
	# A vast place reaches only round its own rooms (TODO FEAT.29): where a room not of it is as near, its rock stands
	# round that room as ever, the place's reach giving way over BLEND.
	var plain_raw: float = INF
	# The place's reach here: its rooms' reaches toward the point, eased along the outline from one room's to the
	# next (PlaceEnvelope.say_of()), so that a near wall curves back out where it meets a far side.
	var place_reach: float = 0.0
	var place_near: float = INF
	if has_reach:
		var place_rects: Array[Rect2] = []
		var place_holes := PackedInt32Array()
		for index: int in candidates(bucket_now):
			if reaches[index] <= 0.0 and cuts[index] == 1 and seas[index] == 0:
				plain_raw = minf(plain_raw, hole_distance(index, at))
			elif reaches[index] > 0.0:
				place_rects.append(Rect2(x0[index], y0[index], x1[index] - x0[index], y1[index] - y0[index]))
				place_holes.append(index)
				place_near = minf(place_near, hole_distance(index, at) + reaches[index])
		if not place_holes.is_empty():
			var say: PackedFloat32Array = PlaceEnvelope.say_of(place_rects, at)
			for k: int in range(place_holes.size()):
				if say[k] > 0.001:
					place_reach += say[k] * envelope_reach(place_holes[k], at)
	for index: int in candidates(bucket_now):
		# hole_distance(), written out: this loop is the surround's hottest.
		var dx: float = maxf(x0[index] - at.x, at.x - x1[index])
		var dy: float = maxf(y0[index] - at.y, at.y - y1[index])
		var distance: float
		if dx <= 0.0 and dy <= 0.0:
			distance = maxf(dx, dy)
		else:
			dx = maxf(dx, 0.0)
			dy = maxf(dy, 0.0)
			distance = sqrt(dx * dx + dy * dy)
		if has_reach:
			# A vast place's envelope: the point is that much nearer, and inside the hole within its reach.
			if cuts[index] == 1:
				near_rect = minf(near_rect, distance)
			if reaches[index] > 0.0:
				distance -= place_reach * smoothstep(0.0, InstanceSurround.BLEND, plain_raw - place_near)
				near_envelope = minf(near_envelope, distance)
			else:
				near_plain = minf(near_plain, distance)
		# The floor the point stands on: the floors of the holes round it, each at its nearest point, weighed by
		# how near it is (BASE_NEAR, BASE_POWER) -- one slope between rooms on different heights, where the nearest
		# hole's floor alone stood the rock in a jump along the line the nearest hole changes at ("dark pointed
		# wedges" beside Azaghal's Way, sunk nine under the rooms south of it; 2026-10-09). Inside a hole, its own.
		var own: float = floors[index]
		if has_tilt and distance < InstanceSurround.TILT_REACH and not reliefs[index].is_empty():
			# A room on a slope: its floor at the point of it nearest this one (a room of one cell: Grid.SIZE across).
			own += GroundHeight.room_lift_at(reliefs[index], Vector2(
				clampf(at.x - (x0[index] + x1[index]) * 0.5, -InstanceSurround.TILT_HALF, InstanceSurround.TILT_HALF),
				clampf(at.y - (y0[index] + y1[index]) * 0.5, -InstanceSurround.TILT_HALF, InstanceSurround.TILT_HALF)))
		if distance < near_any:
			near_any = distance
			floor_y = own
		if has_dark and darks[index] == 1 and distance < near_dark:
			near_dark = distance
			dark_floor = own
		var reach: float = maxf(distance, 0.0) + InstanceSurround.BASE_NEAR
		var weight: float = 1.0 / (reach * sqrt(reach))
		base_sum += own * weight
		base_weight += weight
		var cut: bool = cuts[index] == 1
		if cut and distance < near_cut:
			near_cut = distance
		if seas[index] > 0:
			# The sea's own: neither rock nor ground (FIX.69); in a waterfront's seed, sea whatever the shore's line.
			near_sea = minf(near_sea, distance)
			in_front = in_front or (seas[index] == 2 and distance <= 0.0)
			continue
		var sky: int = skies[index]
		if sky == 0:
			# A nested space's footprint (gather_end()), with a ground of its own: dry land to the sea, which stops
			# at it as at a room (the cave drawn in place behind the Watery Cave's dock, FIX.70).
			near_foot = minf(near_foot, distance)
		elif sky == 1:
			near_rock = minf(near_rock, distance)
		elif sky == 2:
			# The way out's ground reaches a little way from the mouth, and the hillside's rock closes
			# round it further off.
			if not cut:
				distance += maxf(distance - InstanceSurround.WAY_REACH, 0.0) * 3.0
			near_ground = minf(near_ground, distance)
	var rockness: float = 1.0
	if has_kinds:
		rockness = rock_at(at)
	elif not has_ground:
		rockness = 1.0
	elif not has_rock:
		rockness = 0.0
	else:
		rockness = smoothstep(-InstanceSurround.BLEND, InstanceSurround.BLEND, (near_ground + wander_noise.get_noise_2d(at.x, at.y) * InstanceSurround.WANDER) - near_rock)
	var sea_share: float = 0.0
	if has_sea and near_sea < INF:
		var dry: float = minf(minf(near_ground, near_rock), near_foot)
		sea_share = 1.0 if dry == INF or in_front else smoothstep(-InstanceSurround.BLEND, InstanceSurround.BLEND,
			(dry + wander_noise.get_noise_2d(at.x + 401.0, at.y - 173.0) * InstanceSurround.WANDER) - near_sea)
		rockness *= 1.0 - sea_share
	s_sea = sea_share
	var inside: bool = near_cut < -0.01
	if near_any > 0.0 and base_weight > 0.0:
		# Hard by a room its own floor, the blend taking over within EDGE_HOLD of it: weighed alone, a room far above
		# or below a unit or two off still pulled the rock at this room's edge up to 1.9 off its floor (38162, 37334,
		# 37895, once Moria's grouped fixes set more rooms apart).
		floor_y = lerpf(floor_y, base_sum / base_weight, smoothstep(0.0, InstanceSurround.EDGE_HOLD, near_any))
	s_base = floor_y
	s_rockness = rockness
	s_inside = inside
	s_open = 0.0
	# On the cave shell's rock, as the bake decided (shell_at()): SurroundMesh draws no face with a corner there.
	s_shell = shell_at(at)
	if inside:
		# Under a room's floor, which hides it: only its depth matters, and a colour for the faces that
		# reach out from under the floor to the rock or ground beyond.
		s_height = floor_y - InstanceSurround.FOOT + SurfaceRank.offset(SurfaceRank.Layer.SURROUND_GROUND) * (1.0 - rockness)
		s_out = 0.0
		s_colour = grounds[0].lerp(rock_colour, rockness)
		if has_reach and near_rect > 0.0:
			s_colour = CaveLight.FADE
		s_fosse = 0.0
		if has_works and works_box.has_point(at):
			# Under a bridge's deck the fosse runs on (its own drop into shadow, MapTerrain.build(), meets it there).
			earthworks(at, true)
		return
	var out: float = maxf(minf(near_any, near_cut), 0.0) if near_any < INF else 200.0
	s_out = out
	var grain: float = fine_noise.get_noise_2d(at.x, at.y)
	var tone: float = tone_noise.get_noise_2d(at.x, at.y)
	var broad: float = wander_noise.get_noise_2d(at.x * 0.8 + 90.0, at.y * 0.8)
	var stone: float = 0.0
	var earth: float = 0.0
	var rock_tint := Color()
	var soil := Color()
	if rockness > 0.0:
		# The rock: a face up to the walls' height a step out, then rising in bumps and ledges; in patches
		# warmer and cooler, and darker deeper in, further from the rooms, whose own light is on the rock
		# round them, so that the mass beyond sinks into the dark rather than standing as a lighter haze.
		var bump: float = rough_noise.get_noise_2d(at.x, at.y)
		if out < InstanceSurround.FACE:
			var rise: float = smoothstep(0.0, InstanceSurround.FACE, out)
			stone = lerpf(-InstanceSurround.FOOT, InstanceSurround.ROCK_EDGE, rise) + grain * InstanceSurround.ROCK_FINE * 0.4 * rise
		else:
			stone = InstanceSurround.ROCK_EDGE + minf((out - InstanceSurround.FACE) * InstanceSurround.ROCK_RISE, InstanceSurround.ROCK_RISE_MOST) \
				+ bump * InstanceSurround.ROCK_ROUGH * smoothstep(InstanceSurround.FACE, InstanceSurround.FACE + 12.0, out) + absf(grain) * InstanceSurround.ROCK_FINE
			# Ledges: the rock steps up in shelves a little more than a man's height apart.
			var shelf: float = stone / InstanceSurround.LEDGE
			var stepped: float = (floorf(shelf) + smoothstep(0.35, 0.75, shelf - floorf(shelf))) * InstanceSurround.LEDGE
			stone = maxf(lerpf(stone, stepped, 0.55 * smoothstep(InstanceSurround.FACE, InstanceSurround.FACE + 6.0, out)), InstanceSurround.ROCK_EDGE - 0.3)
		rock_tint = rock_colour * (0.84 + 0.18 * broad + 0.07 * bump)
		rock_tint = rock_tint * Color(1.0 + 0.07 * tone, 1.0, 1.0 - 0.07 * tone) * lerpf(1.0, 0.78, smoothstep(12.0, 120.0, out)) \
			* lerpf(0.82, 1.0, smoothstep(0.0, InstanceSurround.FACE * 0.6, out))
	if rockness < 1.0:
		# The ground: level near the rooms and rolling further out; in patches of the land's grounds, with
		# dry earth here and there and trodden round the rooms.
		var roll: float = 0.0
		if out > InstanceSurround.GROUND_FLAT:
			roll = wander_noise.get_noise_2d(at.y * 1.7, at.x * 1.7) * InstanceSurround.GROUND_ROLL * smoothstep(InstanceSurround.GROUND_FLAT, InstanceSurround.GROUND_FLAT * 4.0, out)
		earth = SurfaceRank.offset(SurfaceRank.Layer.SURROUND_GROUND) + roll + grain * 0.05 * smoothstep(8.0, InstanceSurround.GROUND_FLAT, out)
		soil = grounds[0]
		if grounds.size() > 1:
			soil = soil.lerp(grounds[1], smoothstep(0.1, 0.5, broad) * 0.7)
		if grounds.size() > 2:
			soil = soil.lerp(grounds[2], smoothstep(0.15, 0.5, -tone) * 0.5)
		soil = soil.lerp(InstanceSurround.DRY_EARTH, smoothstep(0.35, 0.65, rough_noise.get_noise_2d(at.x * 0.45 + 300.0, at.y * 0.45)) * 0.45)
		soil = soil.lerp(InstanceSurround.DRY_EARTH, (1.0 - smoothstep(0.0, 5.0, out)) * 0.3)
		soil = soil * Color(1.0 - 0.04 * broad, 1.0 + 0.03 * broad, 1.0 - 0.05 * broad) * (0.9 + 0.1 * tone + 0.05 * grain)
	s_height = floor_y + lerpf(earth, stone, rockness)
	if has_cap:
		# FIX.449: never over a room or the water of another storey of the frame (its baked land's floor there).
		s_height = minf(s_height, cap_at(at) - InstanceSurround.FOOT)
	s_colour = soil.lerp(rock_tint, rockness)
	if has_reach and near_envelope < INF:
		# The rock round a vast place stands in the dark beyond sight (TODO FEAT.29): dimmed where the place's reach is
		# nearer than any plain room's.
		var dim: float = lerpf(1.0, InstanceSurround.ENVELOPE_DIM, smoothstep(-InstanceSurround.BLEND, InstanceSurround.BLEND, near_plain - near_envelope))
		s_colour = Color(s_colour.r * dim, s_colour.g * dim, s_colour.b * dim)
	s_fosse = 0.0
	if has_works and works_box.has_point(at):
		earthworks(at, false)
	if near_dark < InstanceSurround.DARK_REACH.y:
		# By a room whose ceiling is out of sight: dark from above that room's head, as the room's own walls go.
		var up: float = smoothstep(InstanceSurround.DARK_FROM.x, InstanceSurround.DARK_FROM.y, s_height - dark_floor)
		var shade: float = lerpf(1.0, InstanceSurround.DARK_LEFT, up * (1.0 - smoothstep(InstanceSurround.DARK_REACH.x, InstanceSurround.DARK_REACH.y, near_dark)))
		s_colour = Color(s_colour.r * shade, s_colour.g * shade, s_colour.b * shade)
	if sea_share > 0.0:
		# Under the sea its bed, sunk SEA_FLOOR under the water's sheet.
		s_height = lerpf(s_height, minf(s_height, sea_y - GroundKinds.SEA_FLOOR), sea_share)
		s_colour = s_colour.lerp(SurroundSea.SEA_BED, sea_share)
	s_colour.a = 1.0
	# Past a room's opening that looks out, rock and ground fall away over a wedge: a ledge a lip wide,
	# then a drop whose sides are the rock's, and nothing below it but the world seen from the anchor.
	for index: int in range(w_apex.size()):
		# Measured from the lip's start: the room's side, or a round wedge's ROUND_LIP short of LIP.
		var ahead: float = ahead_of(at, index) + lip_of(index)
		if ahead < -0.5:
			continue
		var within: float = wedge_share(at, index)
		if within <= 0.0:
			continue
		var fall: float = w_floor[index] + lerpf(-0.3, -InstanceSurround.WEDGE_DROP, smoothstep(InstanceSurround.LIP, InstanceSurround.LIP + 3.0, ahead))
		s_height = lerpf(s_height, minf(s_height, fall), within)
		s_open = maxf(s_open, within * smoothstep(InstanceSurround.LIP + 3.0, InstanceSurround.LIP + 6.0, ahead))

## The bank and the fosse at a point (InstanceSurround.earthworks_of()) over the sample's height and colour: the bank
## rises to its top within BANK_HALF of its line, sloping off over BANK_SLOPE; the fosse falls to its floor within
## FOSSE_HALF of its line, its sides over FOSSE_SLOPE, grass on the brink and dark earth at the bottom. Both fall back
## to the ground's own over the EDGE_REACH by any room but one the fosse is dug under (`spans`), so that no room
## stands in either and every room's edge meets its ground as before. `inside`: the point is under a room's floor,
## where only a span's fosse goes on.
func earthworks(at: Vector2, inside: bool) -> void:
	var clear: float = INF
	var in_span: bool = false
	for index: int in candidates(Vector2i(floori(at.x / InstanceSurround.TILE), floori(at.y / InstanceSurround.TILE))):
		var gap: float = hole_distance(index, at)
		if spans[index] == 1:
			in_span = in_span or gap <= 0.0
			continue
		clear = minf(clear, gap)
	if inside and not in_span:
		return
	var room_share: float = 1.0 if in_span and clear > InstanceSurround.EDGE_REACH else smoothstep(0.0, InstanceSurround.EDGE_REACH, clear)
	if not inside and bank_line.size() >= 2:
		var bank: float = (1.0 - smoothstep(InstanceSurround.BANK_HALF, InstanceSurround.BANK_HALF + InstanceSurround.BANK_SLOPE, line_distance(bank_line, at))) * room_share
		if bank > 0.0:
			s_height = lerpf(s_height, maxf(s_height, bank_top), bank)
			s_colour = s_colour.lerp(InstanceSurround.BANK_TURF * (0.94 + 0.06 * fine_noise.get_noise_2d(at.x, at.y)), bank)
	if fosse_line.size() >= 2:
		var fosse: float = (1.0 - smoothstep(InstanceSurround.FOSSE_HALF, InstanceSurround.FOSSE_HALF + InstanceSurround.FOSSE_SLOPE, line_distance(fosse_line, at))) * room_share
		if fosse > 0.0:
			s_fosse = fosse
			s_height = lerpf(s_height, minf(s_height, fosse_bottom), fosse)
			if not inside:
				var brink: Color = s_colour.lerp(InstanceSurround.FOSSE_BRINK, smoothstep(0.0, 0.3, fosse))
				s_colour = brink.lerp(InstanceSurround.FOSSE_FLOOR, smoothstep(0.35, 0.95, fosse))
	s_colour.a = 1.0

## Whether a point stands within `reach` of the bank or the fosse (their slopes and all).
func on_works(at: Vector2, reach: float) -> bool:
	var bank: float = line_distance(bank_line, at) if bank_line.size() >= 2 else INF
	var fosse: float = line_distance(fosse_line, at) if fosse_line.size() >= 2 else INF
	return bank < InstanceSurround.BANK_HALF + InstanceSurround.BANK_SLOPE + reach or fosse < InstanceSurround.FOSSE_HALF + InstanceSurround.FOSSE_SLOPE + reach

## How far a point is from a line of points (a polyline), in the window's units.
static func line_distance(line: PackedVector2Array, at: Vector2) -> float:
	var best: float = INF
	for k: int in range(line.size() - 1):
		var a: Vector2 = line[k]
		var b: Vector2 = line[k + 1]
		var along: Vector2 = b - a
		var t: float = clampf((at - a).dot(along) / maxf(along.length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, at.distance_to(a + along * t))
	return best

## The tufts' places near the rooms of the ground's sky, or stones where the country round the anchor is
## streets and roads: {piece: [Transform3D]}, each of unit size, turned and a little larger or smaller.
func cover(look: Dictionary) -> Dictionary:
	var places: Dictionary = {}
	if not has_ground:
		return places
	var green: float = float(look.get("green", 0.5))
	var pieces: Array[String] = SurroundCover.TUFTS if green >= 0.25 else SurroundCover.STONES
	var share: float = SurroundCover.COVER_SHARE * (green if green >= 0.25 else 0.4)
	var reach: Rect2 = Rect2()
	var first: bool = true
	for index: int in range(skies.size()):
		if skies[index] != 2:
			continue
		var rect := Rect2(x0[index], y0[index], x1[index] - x0[index], y1[index] - y0[index]).grow(SurroundCover.COVER_REACH)
		reach = rect if first else reach.merge(rect)
		first = false
	if first:
		return places
	var columns: int = ceili(reach.size.x / SurroundCover.COVER_STEP)
	var rows: int = ceili(reach.size.y / SurroundCover.COVER_STEP)
	for row: int in range(rows):
		for column: int in range(columns):
			var chance: float = RoomCeiling.lattice(seed + 31, column, row) * 0.5 + 0.5
			if chance > share:
				continue
			var at: Vector2 = reach.position + Vector2(column + 0.5, row + 0.5) * SurroundCover.COVER_STEP \
				+ Vector2(RoomCeiling.lattice(seed + 33, column, row), RoomCeiling.lattice(seed + 35, column, row)) * SurroundCover.COVER_STEP * 0.45
			if covered(at):
				continue
			sample(at)
			if s_inside or s_shell or s_rockness > 0.3 or s_sea > 0.2 or s_open > 0.05 or s_fosse > 0.02 or s_out < 0.8 or s_out > SurroundCover.COVER_REACH * (0.5 + 0.5 * (1.0 - chance / share)):
				continue
			var piece: String = pieces[posmod(hash(Vector2i(column, row)), pieces.size())]
			var size: float = 0.75 + 0.5 * (RoomCeiling.lattice(seed + 37, column, row) * 0.5 + 0.5)
			var basis := Basis(Vector3.UP, (RoomCeiling.lattice(seed + 39, column, row) + 1.0) * PI).scaled(Vector3.ONE * size)
			if not places.has(piece):
				places[piece] = []
			(places[piece] as Array).append(Transform3D(basis, Vector3(at.x, s_height - 0.02, at.y)))
	return places
