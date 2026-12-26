# tier: map
extends "res://tests/test_support.gd"

const NAMED: String = "116587"
const ALONG: Array[float] = [-6.0, -3.0, 0.0, 3.0, 6.0]

var sides_held: int = 0
var banked: Array[String] = []
var moved: Array[String] = []
var unclimbed: Array[String] = []

func run() -> void:
	var loaded: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	var map: MapCatalogue = loaded.catalogue
	var ground: GroundHeight = map.layout.ground
	ground.floor_levels = {}
	var named: PackedFloat32Array = raw_relief(ground, NAMED)
	print("  %s as the bake emits it without the rule: highest floor at each side %s" % [NAMED, side_heights(map, loaded.overlay, NAMED, named)])
	var levels: Dictionary[String, PackedFloat32Array] = RoomEmit.level_floors(map)
	print("  %s as the bake emits it with the rule: highest floor at each side %s; %d rooms' floors are levelled" % [NAMED, side_heights(map, loaded.overlay, NAMED, named), levels.size()])
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, loaded.overlay, "117616")
	window.settle_now()
	var build := RoomBuild.new(map, null)
	var approaches: Array[String] = []
	var unlaid: int = 0
	for id: String in map.room_table.ids():
		if not ground.built(id) or build.in_shell(id):
			continue
		var baked: PackedFloat32Array = raw_relief(ground, id)
		if baked.size() < ReliefMaths.LIFT_AT + 9 or not ReliefMaths.built_floor(baked):
			continue
		var held: Array[int] = RoomEmit.walled_drops(build, id, baked)
		var risen: bool = range(4).any(func(side: int) -> bool: return ReliefMaths.side_rise(baked, side) > SidePieces.STANDS_FROM)
		if not risen:
			continue
		var meshes: Array = drawn_floor(map, loaded.overlay, id)
		if meshes.is_empty():
			unlaid += 1
			continue
		if not held.is_empty() and ground.building_approaches.has(id):
			approaches.append(id)
		judge(id, baked, held, meshes)
	window.queue_free()
	await process_frame
	print("  %d sides of built floors where the room's own wall holds the rise, %d of their rooms stand by a building %s, %d risen rooms lay no floor" % [
		sides_held, approaches.size(), approaches, unlaid])
	check(sides_held > 0, "some built floor has a rise its own wall holds")
	check(banked.is_empty(), "the drawn floor runs level to a wall that holds the rise, no bank before it: %d banked %s" % [banked.size(), banked.slice(0, 40)])
	check(moved.is_empty(), "a drawn floor with no wall holding the rise keeps its bank: %d moved %s" % [moved.size(), moved.slice(0, 12)])
	check(unclimbed.is_empty(), "a way's ramp still climbs to its doorway: %d do not %s" % [unclimbed.size(), unclimbed.slice(0, 12)])
	end_test(0)

func raw_relief(ground: GroundHeight, id: String) -> PackedFloat32Array:
	var levels: Dictionary[String, PackedFloat32Array] = ground.floor_levels
	ground.floor_levels = {}
	var raw: PackedFloat32Array = ground.baked_relief(id)
	ground.floor_levels = levels
	return raw

func drawn_floor(map: MapCatalogue, overlay: MapOverlay, id: String) -> Array:
	var made: RoomFloor = RoomFloor.of(map, overlay, id, RecordingKnowledge.new())
	var meshes: Array = []
	if not made.laid:
		return meshes
	for batch: Dictionary in made.produce().batches:
		if batch.has(GroundProducer.INPUTS):
			GroundProducer.complete(batch)
			meshes.append(batch["arrays"])
	return meshes

func side_heights(map: MapCatalogue, overlay: MapOverlay, id: String, baked: PackedFloat32Array) -> String:
	var meshes: Array = drawn_floor(map, overlay, id)
	var found: PackedStringArray = []
	for side: int in range(4):
		var on_ramp: float = 0.0
		var beside_ramp: float = 0.0
		for along: float in ALONG:
			var at: Vector2 = beside(side, along)
			var height: float = height_in(meshes, at)
			if is_nan(height):
				continue
			if ramp_lift(baked, at) > 0.0:
				on_ramp = maxf(on_ramp, height)
			else:
				beside_ramp = maxf(beside_ramp, height)
		found.append("%s %.2f (on a ramp %.2f)" % [Grid.SIDES[side], beside_ramp, on_ramp])
	return ", ".join(found)

func height_in(meshes: Array, at: Vector2) -> float:
	var found: float = NAN
	for arrays: Array in meshes:
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for k: int in range(0, indices.size(), 3):
			var a: Vector3 = vertices[indices[k]]
			var b: Vector3 = vertices[indices[k + 1]]
			var c: Vector3 = vertices[indices[k + 2]]
			var area: float = (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
			if absf(area) < 0.000001:
				continue
			var u: float = ((at.x - a.x) * (c.z - a.z) - (c.x - a.x) * (at.y - a.z)) / area
			var v: float = ((b.x - a.x) * (at.y - a.z) - (at.x - a.x) * (b.z - a.z)) / area
			if u >= -0.0001 and v >= -0.0001 and u + v <= 1.0001:
				var height: float = a.y + u * (b.y - a.y) + v * (c.y - a.y)
				found = height if is_nan(found) else maxf(found, height)
	return found

func judge(id: String, baked: PackedFloat32Array, held: Array[int], meshes: Array) -> void:
	for side: int in range(4):
		if ReliefMaths.side_rise(baked, side) <= SidePieces.STANDS_FROM:
			continue
		var worst: float = 0.0
		var lost: float = 0.0
		for along: float in ALONG:
			var at: Vector2 = beside(side, along)
			var height: float = height_in(meshes, at)
			if is_nan(height):
				continue
			worst = maxf(worst, height - ramp_lift(baked, at))
			lost = maxf(lost, ReliefMaths.built_lift(baked, ReliefMaths.LIFT_AT, at) - height)
		if held.has(side):
			sides_held += 1
			if worst > SidePieces.STANDS_FROM:
				banked.append("%s:%s %.1f" % [id, Grid.SIDES[side], worst])
		elif lost > SidePieces.STANDS_FROM:
			moved.append("%s:%s %.1f" % [id, Grid.SIDES[side], lost])
		for k: int in ramp_rows(baked, side):
			var top: float = height_in(meshes, beside(side, (baked[k + 1] + baked[k + 2]) * 0.5))
			if top < baked[k + 3] - SidePieces.STANDS_FROM:
				unclimbed.append("%s:%s" % [id, Grid.SIDES[side]])

func beside(side: int, along: float) -> Vector2:
	var out: Vector2 = Vector2(FaceInput.NORMALS[side].x, FaceInput.NORMALS[side].z) * (Grid.SIZE * 0.5 - 0.01)
	return out + Vector2(0.0, along) if side % 2 == 0 else out + Vector2(along, 0.0)

func ramp_rows(relief: PackedFloat32Array, side: int) -> Array[int]:
	var found: Array[int] = []
	for k: int in range(ReliefMaths.LIFT_AT + 10, relief.size() - 5, 6):
		var coded: int = int(relief[k])
		if coded >= ReliefMaths.RAMP_CODE and coded % ReliefMaths.ABUTMENT_CODE == side:
			found.append(k)
	return found

func ramp_lift(relief: PackedFloat32Array, at: Vector2) -> float:
	var most: float = 0.0
	for way: int in range(4):
		for k: int in ramp_rows(relief, way):
			most = maxf(most, ReliefMaths.ramp_height(relief, k, at))
	return most
