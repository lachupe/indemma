class_name SideFalloff
extends RefCounted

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
	var variant: int = (tx[3] >> CoverCodecs.VARIANT_SHIFT) & CoverCodecs.VARIANT_MASK
	return CoverCodecs.is_crop(tx[0] & CoverCodecs.KIND_MASK) and variant != CoverCodecs.VARIANT_WILD

static func edges_of(tx: PackedByteArray) -> int:
	if tx.size() < 4 or crop_cell(tx):
		return 0
	return ((tx[0] >> CoverCodecs.EDGE_SHIFT) & 7) | (((tx[1] >> CoverCodecs.EDGE_SHIFT) & 1) << 3)

static func kind_of(tx: PackedByteArray) -> int:
	if tx.size() < 4 or crop_cell(tx):
		return CoverCodecs.EDGE_OPEN
	return (tx[1] >> CoverCodecs.EDGE_KIND_SHIFT) & CoverCodecs.EDGE_KIND_MASK

static func row(kind: int) -> Array:
	return CoverCodecs.EDGE_TABLE[clampi(kind, 0, CoverCodecs.EDGE_TABLE.size() - 1)]

static func keep(p: float, kind: int = CoverCodecs.EDGE_OPEN, tree: bool = true) -> float:
	return 1.0 - float(row(kind)[1 if tree else 2]) * p

static func room_of(catalogue: MapCatalogue, id: String) -> Room:
	if catalogue == null or catalogue.layout == null or catalogue.layout.ground == null:
		return null
	var surface: Variant = catalogue.layout.ground.land.surface
	if surface == null or (surface.get("cover_cells") as Array).is_empty():
		return null
	var field: GroundFieldFile = field_of(catalogue, str(surface.get("bake_dir")), (surface.get("surface_info") as Dictionary).get("ground_field"))
	if field == null:
		return null
	var image: Image = (surface.get("cover_cells") as Array)[CoverCells.BASE]
	var core: Variant = (surface.get("room_heights") as Dictionary).get(id, {}).get("core") if surface.get("room_heights") is Dictionary else null
	if not (core is Array) or (core as Array).size() < 4:
		return null
	var fine: float = float(FINE_PER_CELL)
	var room := Room.new()
	room.field = field
	room.middle = Vector2((float(core[0]) + float(core[1]) + 1.0) * 0.5 / fine, (float(core[2]) + float(core[3]) + 1.0) * 0.5 / fine)
	room.west = int(surface.get("west"))
	room.north = int(surface.get("north"))
	var base := func(c: Vector2i) -> PackedByteArray:
		if c.x < 0 or c.y < 0 or c.x >= image.get_width() or c.y >= image.get_height():
			return PackedByteArray([0, 0, 0, 0])
		var px: Color = image.get_pixel(c.x, c.y)
		return PackedByteArray([px.r8, px.g8, px.b8, px.a8])
	var home := Vector2i(floori(room.middle.x), floori(room.middle.y))
	room.band = edges_of(base.call(home)) != 0
	for s: int in range(4):
		if ((edges_of(base.call(home + STEPS[s])) >> ((s + 2) & 3)) & 1) != 0:
			room.facing |= 1 << s
	return room if room.band or room.facing != 0 else null

static func field_of(catalogue: MapCatalogue, folder: String, spec: Variant) -> GroundFieldFile:
	var kept: Variant = catalogue.derived_get(FIELD, folder)
	if kept is GroundFieldFile:
		return kept
	if not spec is Dictionary:
		return null
	var opened: GroundFieldFile = GroundFieldFile.open(folder, spec)
	return catalogue.derived_keep(FIELD, folder, opened) if opened != null else null
