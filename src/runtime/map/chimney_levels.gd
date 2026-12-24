class_name ChimneyLevels
extends RefCounted

# Durin's Chimney's levels round its one open shaft (MAPEDIT.22; docs/current/map-layout.md, "Named places"): which storeys of
# Moria's frame are the Chimney's, where on each the shaft's middle and its tower stand, and which cells of the storey
# are its open pocket. Data and questions of the layout only: ChimneyShaft (src/runtime/world/chimney_shaft.gd) draws it, the
# instance's surround cuts the pocket out of its rock (InstanceSurround.gather_end()), and the light is the void's over
# it (MapLighting.enter()). Each storey has its own middle (the rooms stand where Pandora's map stands them, and no one
# column of the frame is free on every level; the window draws one storey at a time), a function of the storey alone.

## The Chimney's levels: the room whose cell the level's point is measured from (its MUME server id), and the shaft's
## middle from that room's cell, in cells east and north, where the tower stands unless `tower` says false (the stub,
## which names none and shares its storey with the east road's). The storey is the room's own.
const LEVELS: Array[Dictionary] = [
	# The east road (37958-37960): north of the platform, west of the road along the east wall.
	{"name": "east road", "room": "14295948", "middle": Vector2(-0.5, 1.4)},
	# Hwain's Way (37894-37896, 94997): south of the bridge, the ledges north of it.
	{"name": "Hwain's Way", "room": "7810462", "middle": Vector2(0.5, -1.3)},
	# The stub (37835): out in the void west of it, where the span "leads only to oblivion".
	{"name": "the stub", "room": "8281575", "middle": Vector2(-2.4, 0.0), "tower": false},
	# Durin's Way (34314-34316): south of the orcs' span.
	{"name": "Durin's Way", "room": "11013865", "middle": Vector2(0.5, -1.3)},
	# Mahal's Way (37452, 37453): beside the bridge's east end, "possible to proceed past the central tower".
	{"name": "Mahal's Way", "room": "4251580", "middle": Vector2(0.5, 0.8)},
	# The planks (37520, 37521): where the planks from each edge meet the column.
	{"name": "the planks", "room": "6868746", "middle": Vector2(0.5, 0.0)},
	# Remnant of Central Stair (37813): the stair round the column, between the planks and the arch.
	{"name": "the remnant", "room": "9631024", "middle": Vector2(0.5, 0.0)},
	# The arch (37770, 37771): the column splits the bridge at its middle.
	{"name": "the arch", "room": "4419893", "middle": Vector2(0.5, 0.0)},
	{"name": "the broken stair", "room": "5576825", "middle": Vector2(3.0, -2.0)},
	# Azaghal's Way (37216, 37217): south of the one narrow bridge, out of reach.
	{"name": "Azaghal's Way", "room": "12293280", "middle": Vector2(0.5, -1.6)},
]
## The Chimney's spans (their MUME server ids): rooms the shaft's outline takes in with the pocket, so that its walls
## fall from the bridges' ends and not under their decks. The ledges, the road and the platforms stay out: the walls
## fall from their lips.
const SPANS: Array[String] = ["7810462", "4206837", "4251580", "5670298", "8649321", "4419893", "9886591", "6868746",
	"12293280", "7983605", "11013865", "8281575"]
## The tower's one point, the same on every level (MAPEDIT.17/22, the user 2026-10-25: Durin's Chimney "is present like 5
## times"; each level had its own point, so the column stood somewhere else on every storey and through other levels'
## rooms): measured from the Endless Stair's first flight (38922, its MUME server id), whose shaft flanks the Chimney's,
## in cells east and north. The cell (118, -209) of Moria's frame: the one point near the levels' own that stands half a
## cell clear of every room of every level (probed 2026-10-25 on the shipped layers).
const AXIS_ROOM: String = "16154360"
const AXIS_FROM := Vector2(0.0, -3.0)
## How far from the tower's point a free cell's middle may lie and be of the pocket, in cells.
const REACH: float = 2.4

## The Chimney's levels on `storey` of `frame` (levels()); none for any other storey, nor in the world.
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
		if tower and axis != null and layout.frame_of(id) == layout.frame_of(catalogue.room_table.by_server(AXIS_ROOM)):
			middle = axis
		found.append({"name": entry["name"], "storey": cell.z, "frame": layout.frame_of(id), "room": id,
			"middle": middle, "tower": tower,
			"floor": layout.ground.stand_height(id)})
	return found

static func axis_of(catalogue: MapCatalogue) -> Variant:
	var id: String = catalogue.room_table.by_server(AXIS_ROOM)
	if id.is_empty() or not catalogue.room_table.has(id):
		return null
	var cell: Vector3i = catalogue.layout.cell_of(id)
	return Vector2(cell.x, cell.y) + AXIS_FROM

static func brink(catalogue: MapCatalogue, id: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var stands: bool = PieceFloor.stands(catalogue, id)
	if not stands and not PieceFloor.hangs(catalogue, id):
		return cells
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var claims: Dictionary = SpaceRead.footprints(layout, frame)
	for own: Vector3i in layout.cells_under(id):
		if stands:
			cells.append(Vector2i(own.x, own.y))
		for y: int in range(-1, 2):
			for x: int in range(-1, 2):
				var cell := Vector3i(own.x + x, own.y + y, own.z)
				if layout.rooms_at(frame, cell).is_empty() and not claims.has(cell) and not Vector2i(cell.x, cell.y) in cells:
					cells.append(Vector2i(cell.x, cell.y))
	return cells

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
	var rooms: Array[String] = spans(catalogue, found)
	rooms.append(TypedRead.text(found, "room"))
	for id: String in rooms:
		for cell: Vector2i in brink(catalogue, id):
			if not cell in cells:
				cells.append(cell)
	return cells

static func spans(catalogue: MapCatalogue, found: Dictionary) -> Array[String]:
	var rooms: Array[String] = []
	var layout: MapLayout = catalogue.layout
	var middle: Vector2 = found.get("middle", Vector2.ZERO)
	for server: String in SPANS:
		var id: String = catalogue.room_table.by_server(server)
		if id.is_empty() or not catalogue.room_table.has(id) or layout.frame_of(id) != found["frame"] \
				or layout.storey_of(id) != TypedRead.int_of(found, "storey") or layout.centre_of(id).distance_to(middle) > REACH + 2.0:
			continue
		rooms.append(id)
	return rooms

static func outline_cells(catalogue: MapCatalogue, found: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = pocket(catalogue, found)
	for id: String in spans(catalogue, found):
		for cell: Vector3i in catalogue.layout.cells_under(id):
			if not Vector2i(cell.x, cell.y) in cells:
				cells.append(Vector2i(cell.x, cell.y))
	return cells

## The holes the instance's surround cuts for the shaft on `storey` of `space` (InstanceSurround.gather_end()), one a
## cell of its levels' pockets, in the window's units from `origin` (SurroundMesh.window_rect()): rock round it as
## round a room underground, dark as round a room whose ceiling is out of sight, and nothing of the surround drawn over
## it (`void`: InstanceSurround's Field.in_void()). Nothing for any other storey or frame.
static func holes_for(catalogue: MapCatalogue, space: StringName, storey: int, origin: Vector3i) -> Array[Dictionary]:
	var holes: Array[Dictionary] = []
	var seen: Dictionary[Vector2i, bool] = {}
	for found: Dictionary in on_storey(catalogue, space, storey):
		for cell: Vector2i in pocket(catalogue, found):
			if seen.has(cell):
				continue
			seen[cell] = true
			var at := Vector3i(cell.x, cell.y, storey)
			holes.append({"rect": Rect2((cell.x - 0.5 - origin.x) * Grid.SIZE, -(cell.y + 0.5 - origin.y) * Grid.SIZE, Grid.SIZE, Grid.SIZE),
				"floor": RectIndex.units(at - origin).y, "sky": BakedRooms.UNDERGROUND, "dark": true, "void": true})
	return holes
