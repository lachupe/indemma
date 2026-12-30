class_name WayLookSide
extends RefCounted

const META := &"look_side"

var room: String = ""
var side: int = 0
var edge: String = ""
var normal := Vector3.ZERO
var cell := Vector3i.ZERO
var kit: String = ""
var family: String = ""
var faces: int = 3
var terrain: String = ""
var entry: Dictionary = {}

static func of(view: MapRoomView, holder: Node, standing_side: int) -> WayLookSide:
	var at: Node = holder
	while at != null:
		if at.has_meta(META):
			return at.get_meta(META) as WayLookSide
		at = at.get_parent()
	var made := WayLookSide.new()
	made.room = view.id
	made.side = standing_side
	made.edge = view.edge_key(standing_side)
	made.cell = view.piece_cell()
	made.terrain = view.terrain
	if standing_side < 0:
		return made
	if standing_side < view.normals.size():
		made.normal = view.normals[standing_side]
	if standing_side < view.side_kits.size():
		made.kit = view.side_kits[standing_side]
	if standing_side < view.door_faces.size():
		made.faces = view.door_faces[standing_side]
	if standing_side < view.door_entries.size():
		made.entry = view.door_entries[standing_side]
	return made

static func across(overlay: MapOverlay, catalogue: MapCatalogue, id: String, direction: String, walled: bool) -> WayLookSide:
	var made := WayLookSide.new()
	made.room = id
	made.side = Grid.SIDES.find(direction)
	var walls: RoomWalls = RoomFill.of(catalogue).shell_facts(catalogue, overlay, id, null)
	var closed: Dictionary = ShellFacts.whole_side(walls.sides[made.side])
	made.cell = catalogue.layout.cell_of(id)
	made.edge = MapRoomView.cell_edge_key(made.cell, made.side)
	made.normal = RectIndex.side_normal(made.side)
	made.terrain = BakedRooms.word(catalogue, id, "floor_terrain")
	made.kit = str(closed[ShellFacts.KIT])
	made.faces = int(closed[ShellFacts.FACES])
	made.entry = closed[ShellFacts.ENTRY] as Dictionary
	if not walled:
		return made
	var family_of_side: String = str(closed[ShellFacts.CAVE])
	if family_of_side.is_empty() or not WallKits.available(family_of_side):
		var masonry: String = BakedRooms.word(catalogue, id, "masonry")
		family_of_side = masonry if WallKits.available(masonry) else ""
	made.family = family_of_side
	return made
