class_name ChimneyLevels
extends RefCounted


const LEVELS: Array[Dictionary] = [
	{"name": "east road", "room": "14295948", "middle": Vector2(-0.5, 1.4)},
	{"name": "Hwain's Way", "room": "7810462", "middle": Vector2(0.5, -1.3)},
	{"name": "the stub", "room": "8281575", "middle": Vector2(-2.4, 0.0), "tower": false},
	{"name": "Durin's Way", "room": "11013865", "middle": Vector2(0.5, -1.3)},
	{"name": "Mahal's Way", "room": "4251580", "middle": Vector2(0.5, 0.8)},
	{"name": "the planks", "room": "6868746", "middle": Vector2(0.5, 0.0), "core": "6868746"},
	{"name": "the remnant", "room": "9631024", "middle": Vector2(0.5, 0.0), "core": "6868746"},
	{"name": "the arch", "room": "4419893", "middle": Vector2(0.5, 0.0), "core": "6868746", "splits": true},
	{"name": "Azaghal's Way", "room": "12293280", "middle": Vector2(0.5, -1.6)},
]
const SPANS: Array[String] = ["7810462", "4206837", "4251580", "5670298", "8649321", "4419893", "9886591", "6868746",
	"12293280", "7983605", "11013865", "8281575"]
const AXIS_ROOM: String = "16154360"
const AXIS_FROM := Vector2(0.0, -3.0)
const REACH: float = 2.4

static func drop_shown(catalogue: MapCatalogue, id: String) -> bool:
	var frame: StringName = catalogue.layout.frame_of(id)
	return frame != MapLayout.WORLD and (StoreyRead.below_shown(catalogue.layout, frame)
		or not on_storey(catalogue, frame, catalogue.layout.storey_of(id)).is_empty())

static func on_storey(catalogue: MapCatalogue, frame: StringName, storey: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if frame == MapLayout.WORLD:
		return found
	for entry: Dictionary in levels(catalogue):
		if entry["frame"] == frame and TypedRead.int_of(entry, "storey") == storey:
			found.append(entry)
	return found

static func levels(catalogue: MapCatalogue) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if catalogue == null or catalogue.layout == null:
		return found
	var layout: MapLayout = catalogue.layout
	var axis: Variant = axis_of(catalogue)
	for entry: Dictionary in LEVELS:
		var id: String = catalogue.room_table.by_server(str(entry["room"]))
		if id.is_empty() or not catalogue.room_table.has(id):
			continue
		var cell: Vector3i = layout.cell_of(id)
		var tower: bool = TypedRead.flag(entry, "tower", true)
		var offset: Vector2 = entry["middle"]
		var middle: Vector2 = Vector2(cell.x, cell.y) + offset
		var splits: bool = TypedRead.flag(entry, "splits")
		var around: bool = not splits or layout.model_floor(id)
		var core: Dictionary = core_of(catalogue, TypedRead.text(entry, "core"), layout.frame_of(id)) if around else {}
		if not core.is_empty():
			middle = core["middle"]
		elif tower and axis != null and layout.frame_of(id) == layout.frame_of(catalogue.room_table.by_server(AXIS_ROOM)):
			middle = axis
		var level: Dictionary = {"name": entry["name"], "storey": cell.z, "frame": layout.frame_of(id), "room": id,
			"middle": middle, "tower": tower,
			"floor": layout.ground.stand_height(id)}
		if not core.is_empty():
			level["core"] = core
			level["splits"] = splits
		found.append(level)
	return found

static func core_of(catalogue: MapCatalogue, server: String, frame: StringName) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var id: String = "" if server.is_empty() else catalogue.room_table.by_server(server)
	if id.is_empty() or not catalogue.room_table.has(id) or layout.frame_of(id) != frame or layout.ground == null or layout.ground.land.surface == null:
		return {}
	for row: Dictionary in layout.ground.land.surface.floor_gems_of(id):
		var pillar: Dictionary = TypedRead.dict(TypedRead.dict(ImportedPieces.row(TypedRead.text(row, "piece")), "gem"), "pillar")
		if pillar.is_empty():
			continue
		var core: Dictionary = core_from(row, pillar, layout.cell_of(id), layout.ground.stand_height(id))
		core["room"] = id
		return core
	return {}

static func core_from(row: Dictionary, pillar: Dictionary, cell: Vector3i, floor_y: float) -> Dictionary:
	var scale: float = TypedRead.num(row, "scale", 1.0)
	return {"pillar": pillar, "storey": cell.z, "turn": TypedRead.num(row, "turn"), "scale": scale,
		"base": floor_y - TypedRead.num(row, "sink") * scale, "middle": Vector2(cell.x, cell.y) + pillar_from_cell(row, pillar) / Grid.SIZE}

static func pillar_from_cell(row: Dictionary, pillar: Dictionary) -> Vector2:
	var at: Array = row["at"]
	var inside: Array = pillar["at"]
	var from_model := Vector2(-TypedRead.num_of(inside[0]), TypedRead.num_of(inside[1])) * TypedRead.num(row, "scale", 1.0)
	return Vector2(TypedRead.num_of(at[0]), TypedRead.num_of(at[1])) + from_model.rotated(deg_to_rad(TypedRead.num(row, "turn")))

static func storeys_of(found: Dictionary) -> Array[int]:
	var storeys: Array[int] = [TypedRead.int_of(found, "storey")]
	var core: int = TypedRead.int_of(TypedRead.dict(found, "core"), "storey", storeys[0])
	if core != storeys[0]:
		storeys.append(core)
	return storeys

static func axis_of(catalogue: MapCatalogue) -> Variant:
	var id: String = catalogue.room_table.by_server(AXIS_ROOM)
	if id.is_empty() or not catalogue.room_table.has(id):
		return null
	var cell: Vector3i = catalogue.layout.cell_of(id)
	return Vector2(cell.x, cell.y) + AXIS_FROM

static func pocket(catalogue: MapCatalogue, found: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if found.is_empty():
		return cells
	var layout: MapLayout = catalogue.layout
	var frame: StringName = found["frame"]
	var storey: int = TypedRead.int_of(found, "storey")
	var at: Vector2 = found["middle"]
	var claims: Dictionary = SpaceRead.footprints(layout, frame)
	var reach: int = ceili(REACH)
	for y: int in range(floori(at.y) - reach, ceili(at.y) + reach + 1):
		for x: int in range(floori(at.x) - reach, ceili(at.x) + reach + 1):
			if Vector2(x, y).distance_to(at) > REACH:
				continue
			var cell := Vector3i(x, y, storey)
			if not layout.rooms_at(frame, cell).is_empty() or claims.has(cell):
				continue
			cells.append(Vector2i(x, y))
	return cells

static func openings(catalogue: MapCatalogue, found: Dictionary) -> Array[Rect2]:
	var open: Array[Rect2] = []
	for cell: Vector2i in pocket(catalogue, found):
		open.append(RectIndex.cell_rect(Vector3i(cell.x, cell.y, 0)))
	if TypedRead.flag(found, "splits"):
		open.append_array(beside_road(catalogue, found))
	return open

static func beside_road(catalogue: MapCatalogue, found: Dictionary) -> Array[Rect2]:
	var open: Array[Rect2] = []
	var layout: MapLayout = catalogue.layout
	var frame: StringName = found["frame"]
	var storey: int = TypedRead.int_of(found, "storey")
	var at: Vector2 = found["middle"]
	var claims: Dictionary = SpaceRead.footprints(layout, frame)
	var reach: int = ceili(REACH)
	for y: int in range(floori(at.y) - reach, ceili(at.y) + reach + 1):
		for x: int in range(floori(at.x) - reach, ceili(at.x) + reach + 1):
			var cell := Vector3i(x, y, storey)
			var rooms: Array = layout.rooms_at(frame, cell)
			if Vector2(x, y).distance_to(at) > REACH or rooms.is_empty() or claims.has(cell):
				continue
			if rooms.all(func(id: Variant) -> bool: return layout.model_floor(str(id))):
				var decks: Array[Rect2] = []
				for id: Variant in rooms:
					decks.append(layout.rect_of(str(id)))
				open.append_array(left_of(RectIndex.cell_rect(cell), decks))
	return open

static func left_of(square: Rect2, decks: Array[Rect2]) -> Array[Rect2]:
	var left: Array[Rect2] = [square]
	for deck: Rect2 in decks:
		var next: Array[Rect2] = []
		for part: Rect2 in left:
			var shared: Rect2 = part.intersection(deck)
			if not shared.has_area():
				next.append(part)
				continue
			for strip: Rect2 in [Rect2(part.position, Vector2(part.size.x, shared.position.y - part.position.y)),
					Rect2(part.position.x, shared.end.y, part.size.x, part.end.y - shared.end.y),
					Rect2(part.position.x, shared.position.y, shared.position.x - part.position.x, shared.size.y),
					Rect2(shared.end.x, shared.position.y, part.end.x - shared.end.x, shared.size.y)] as Array[Rect2]:
				if minf(strip.size.x, strip.size.y) > MapLayout.RECT_EPSILON:
					next.append(strip)
		left = next
	return left

static func outline_cells(catalogue: MapCatalogue, found: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = pocket(catalogue, found)
	var layout: MapLayout = catalogue.layout
	var storey: int = TypedRead.int_of(found, "storey")
	var middle: Vector2 = found.get("middle", Vector2.ZERO)
	if found.has("core"):
		for cell: Vector3i in layout.cells_under(TypedRead.text(found, "room")):
			if not Vector2i(cell.x, cell.y) in cells:
				cells.append(Vector2i(cell.x, cell.y))
	for server: String in SPANS:
		var id: String = catalogue.room_table.by_server(server)
		if id.is_empty() or not catalogue.room_table.has(id) or layout.frame_of(id) != found["frame"] \
				or layout.storey_of(id) != storey or layout.centre_of(id).distance_to(middle) > REACH + 2.0:
			continue
		for cell: Vector3i in layout.cells_under(id):
			if not Vector2i(cell.x, cell.y) in cells:
				cells.append(Vector2i(cell.x, cell.y))
	return cells

static func holes_for(catalogue: MapCatalogue, space: StringName, storey: int, origin: Vector3i) -> Array[Dictionary]:
	var open: Dictionary[Rect2, bool] = {}
	for found: Dictionary in on_storey(catalogue, space, storey):
		for rect: Rect2 in openings(catalogue, found):
			open[rect] = true
	for cell: Vector2i in StoreyRead.shaft_cells(catalogue.layout, space, storey):
		open[RectIndex.cell_rect(Vector3i(cell.x, cell.y, storey))] = true
	var holes: Array[Dictionary] = []
	for rect: Rect2 in open:
		holes.append({"rect": Rect2((rect.position.x - origin.x) * Grid.SIZE, -(rect.end.y - origin.y) * Grid.SIZE, rect.size.x * Grid.SIZE, rect.size.y * Grid.SIZE),
			"floor": RectIndex.units(Vector3i(0, 0, storey) - origin).y, "sky": BakedRooms.UNDERGROUND, "dark": true, "void": true})
	return holes
