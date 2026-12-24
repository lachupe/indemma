class_name FrameBand
extends ForestBand


const FIELD: String = "wood_round"
const STEPS: Dictionary[String, Vector2i] = {
	"west": Vector2i(-1, 0), "north": Vector2i(0, 1), "east": Vector2i(1, 0), "south": Vector2i(0, -1),
}

static func stated(overlay: MapOverlay, frame: StringName) -> Dictionary:
	if overlay == null or frame == MapLayout.WORLD:
		return {}
	var said: Dictionary = TypedRead.dict(TypedRead.dict(overlay.spaces(), str(frame)), FIELD)
	return said if OverlaySchema.valid_wood_round(said) else {}

static func for_frame(catalogue: MapCatalogue, overlay: MapOverlay, frame: StringName) -> FrameBand:
	var band := FrameBand.new()
	var said: Dictionary = stated(overlay, frame)
	if said.is_empty():
		return band
	var clear: int = TypedRead.int_of(said, "clear")
	var reach: int = TypedRead.int_of(said, "band")
	var regions: Dictionary = ForestBand.specs_of(overlay)
	var layout: MapLayout = catalogue.layout
	var kept: Dictionary[Vector2i, bool] = {}
	for id: String in SpaceRead.members_of(layout, frame):
		var storey: int = layout.cell_of(id).z
		if storey < 0:
			continue
		var rect: Rect2 = layout.rect_in(id, frame)
		take_cells(kept, rect.grow(clear))
		var region: String = overlay.region_of(catalogue, id)
		if storey > 0 or not regions.has(region):
			continue
		if not band.specs.has(region):
			band.specs[region] = spec_round(TypedRead.dict(regions, region), clear, reach)
		for cell: Vector2i in cells_of(rect):
			if not band.seeds.has(cell):
				band.seeds[cell] = [region, 0, []]
			(band.seeds[cell][2] as Array).append(id)
	take_cells(kept, way_in(layout, frame, clear + reach))
	var land: Dictionary[Vector2i, bool] = wet_or_rock(FrameLandFile.of(catalogue), frame)
	band.open = func(cell: Vector3i) -> bool:
		var at := Vector2i(cell.x, cell.y)
		return not kept.has(at) and not land.has(at)
	return band

static func spec_round(wood: Dictionary, clear: int, reach: int) -> Dictionary:
	var made: Dictionary = wood.duplicate(true)
	var keep: Array = []
	keep.resize(mini(clear + reach, REACH_MOST))
	keep.fill(1.0)
	made["band"] = keep.size()
	made["keep"] = keep
	return made

static func cells_of(rect: Rect2) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y: int in range(ceili(rect.position.y - 0.001), floori(rect.end.y + 0.001) + 1):
		for x: int in range(ceili(rect.position.x - 0.001), floori(rect.end.x + 0.001) + 1):
			found.append(Vector2i(x, y))
	return found

static func take_cells(kept: Dictionary[Vector2i, bool], rect: Rect2) -> void:
	for cell: Vector2i in cells_of(rect):
		kept[cell] = true

static func way_in(layout: MapLayout, frame: StringName, reach: int) -> Rect2:
	var front: Dictionary = layout.front_way(frame)
	var step: Vector2i = STEPS.get(TypedRead.text(front, "dir"), Vector2i.ZERO)
	var inner: String = TypedRead.text(front, "to")
	if step == Vector2i.ZERO or not layout.room_table.has(inner):
		return Rect2()
	var room: Rect2 = layout.rect_in(inner, frame)
	return room.merge(Rect2(room.position - Vector2(step * reach), room.size))

static func wet_or_rock(land: FrameLandFile, frame: StringName) -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	if not land.has_frame(frame):
		return found
	var entry: Dictionary = land.entry(frame)
	var per: int = TypedRead.int_of(land.header, "per", 8)
	var wide: int = TypedRead.int_of(entry, "wide")
	var west: int = TypedRead.int_of(entry, "west")
	var north: int = TypedRead.int_of(entry, "north")
	var kinds: PackedByteArray = land.kinds_on(frame, 0)
	for k: int in kinds.size():
		if kinds[k] != FrameLandFile.OPEN and kinds[k] != FrameLandFile.ROOM:
			found[Vector2i(west + (k % (wide * per)) / per, north - k / (wide * per) / per)] = true
	return found
