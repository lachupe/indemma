class_name SideFalloff
extends RefCounted
const LapSpy_side_falloff = preload("res://tools/lap_spy.gd")

class Room:
	extends RefCounted
	var field: GroundFieldFile
	var middle: Vector2
	var west: int = 0
	var north: int = 0
	var band: bool = false
	var facing: int = 0

	func texture_point(local: Vector3) -> Vector2:
		return middle + Vector2(local.x, local.z) / Grid.SIZE

	func edge_at(local: Vector3) -> Array:
		return field.pull_at(absolute(texture_point(local)))

	func absolute(r: Vector2) -> Vector2:
		return Vector2((r.x + west - 0.5) * Grid.SIZE, (r.y - north - 0.5) * Grid.SIZE)

const FINE_PER_CELL: int = 8
const FIELD: StringName = &"side_falloff_field"
const STEPS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]

static func crop_cell(tx: PackedByteArray) -> bool:
	LapSpy_side_falloff.lap("side_falloff:27")
	var variant: int = (tx[3] >> CoverCodecs.VARIANT_SHIFT) & CoverCodecs.VARIANT_MASK
	LapSpy_side_falloff.lap("side_falloff:28")
	return CoverCodecs.is_crop(tx[0] & CoverCodecs.KIND_MASK) and variant != CoverCodecs.VARIANT_WILD

static func edges_of(tx: PackedByteArray) -> int:
	LapSpy_side_falloff.lap("side_falloff:31")
	if tx.size() < 4 or crop_cell(tx):
		LapSpy_side_falloff.lap("side_falloff:32")
		return 0
	LapSpy_side_falloff.lap("side_falloff:33")
	return ((tx[0] >> CoverCodecs.EDGE_SHIFT) & 7) | (((tx[1] >> CoverCodecs.EDGE_SHIFT) & 1) << 3)

static func kind_of(tx: PackedByteArray) -> int:
	LapSpy_side_falloff.lap("side_falloff:36")
	if tx.size() < 4 or crop_cell(tx):
		LapSpy_side_falloff.lap("side_falloff:37")
		return CoverCodecs.EDGE_OPEN
	LapSpy_side_falloff.lap("side_falloff:38")
	return (tx[1] >> CoverCodecs.EDGE_KIND_SHIFT) & CoverCodecs.EDGE_KIND_MASK

static func row(kind: int) -> Array:
	LapSpy_side_falloff.lap("side_falloff:41")
	return CoverCodecs.EDGE_TABLE[clampi(kind, 0, CoverCodecs.EDGE_TABLE.size() - 1)]

static func keep(p: float, kind: int = CoverCodecs.EDGE_OPEN, tree: bool = true) -> float:
	LapSpy_side_falloff.lap("side_falloff:44")
	return 1.0 - float(row(kind)[1 if tree else 2]) * p

static func room_of(catalogue: MapCatalogue, id: String) -> Room:
	LapSpy_side_falloff.lap("side_falloff:47")
	if catalogue == null or catalogue.layout == null or catalogue.layout.ground == null:
		LapSpy_side_falloff.lap("side_falloff:48")
		return null
	LapSpy_side_falloff.lap("side_falloff:49")
	var surface: Variant = catalogue.layout.ground.land.surface
	LapSpy_side_falloff.lap("side_falloff:50")
	if surface == null or (surface.get("cover_cells") as Array).is_empty():
		LapSpy_side_falloff.lap("side_falloff:51")
		return null
	LapSpy_side_falloff.lap("side_falloff:52")
	var field: GroundFieldFile = field_of(catalogue, str(surface.get("bake_dir")), (surface.get("surface_info") as Dictionary).get("ground_field"))
	LapSpy_side_falloff.lap("side_falloff:53")
	if field == null:
		LapSpy_side_falloff.lap("side_falloff:54")
		return null
	LapSpy_side_falloff.lap("side_falloff:55")
	var image: Image = (surface.get("cover_cells") as Array)[CoverCells.BASE]
	LapSpy_side_falloff.lap("side_falloff:56")
	var core: Variant = (surface.get("room_heights") as Dictionary).get(id, {}).get("core") if surface.get("room_heights") is Dictionary else null
	LapSpy_side_falloff.lap("side_falloff:57")
	if not (core is Array) or (core as Array).size() < 4:
		LapSpy_side_falloff.lap("side_falloff:58")
		return null
	LapSpy_side_falloff.lap("side_falloff:59")
	var fine: float = float(FINE_PER_CELL)
	LapSpy_side_falloff.lap("side_falloff:60")
	var room := Room.new()
	LapSpy_side_falloff.lap("side_falloff:61")
	room.field = field
	LapSpy_side_falloff.lap("side_falloff:62")
	room.middle = Vector2((float(core[0]) + float(core[1]) + 1.0) * 0.5 / fine, (float(core[2]) + float(core[3]) + 1.0) * 0.5 / fine)
	LapSpy_side_falloff.lap("side_falloff:63")
	room.west = int(surface.get("west"))
	LapSpy_side_falloff.lap("side_falloff:64")
	room.north = int(surface.get("north"))
	LapSpy_side_falloff.lap("side_falloff:65")
	var base := func(c: Vector2i) -> PackedByteArray:
		LapSpy_side_falloff.lap("side_falloff:66")
		if c.x < 0 or c.y < 0 or c.x >= image.get_width() or c.y >= image.get_height():
			LapSpy_side_falloff.lap("side_falloff:67")
			return PackedByteArray([0, 0, 0, 0])
		LapSpy_side_falloff.lap("side_falloff:68")
		var px: Color = image.get_pixel(c.x, c.y)
		LapSpy_side_falloff.lap("side_falloff:69")
		return PackedByteArray([px.r8, px.g8, px.b8, px.a8])
	LapSpy_side_falloff.lap("side_falloff:70")
	var home := Vector2i(floori(room.middle.x), floori(room.middle.y))
	LapSpy_side_falloff.lap("side_falloff:71")
	room.band = edges_of(base.call(home)) != 0
	LapSpy_side_falloff.lap("side_falloff:72")
	for s: int in range(4):
		LapSpy_side_falloff.lap("side_falloff:73")
		if ((edges_of(base.call(home + STEPS[s])) >> ((s + 2) & 3)) & 1) != 0:
			LapSpy_side_falloff.lap("side_falloff:74")
			room.facing |= 1 << s
	LapSpy_side_falloff.lap("side_falloff:75")
	return room if room.band or room.facing != 0 else null

static func field_of(catalogue: MapCatalogue, folder: String, spec: Variant) -> GroundFieldFile:
	LapSpy_side_falloff.lap("side_falloff:78")
	var kept: Variant = catalogue.derived_get(FIELD, folder)
	LapSpy_side_falloff.lap("side_falloff:79")
	if kept is GroundFieldFile:
		LapSpy_side_falloff.lap("side_falloff:80")
		return kept
	LapSpy_side_falloff.lap("side_falloff:81")
	if not spec is Dictionary:
		LapSpy_side_falloff.lap("side_falloff:82")
		return null
	LapSpy_side_falloff.lap("side_falloff:83")
	var opened: GroundFieldFile = GroundFieldFile.open(folder, spec)
	LapSpy_side_falloff.lap("side_falloff:84")
	return catalogue.derived_keep(FIELD, folder, opened) if opened != null else null
