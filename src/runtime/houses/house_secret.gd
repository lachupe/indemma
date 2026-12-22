class_name HouseSecret
extends RefCounted

const SIDES: StringName = &"house_secrets"

static func in_house_wall(catalogue: MapCatalogue, row: Dictionary) -> bool:
	if catalogue == null or not WayObject.in_planned_wall(catalogue, WayObject.face_rooms(row)):
		return false
	var rooms := PackedStringArray(WayObject.face_rooms(row))
	if not SidePieces.shared_viewers(catalogue, rooms, HouseKitCrown.owned_in(rooms)).is_empty():
		return false
	var key := TypedRead.text(row, "key")
	if not TypedRead.arr(TypedRead.dict(BuildingIndex.resolved(catalogue, "courses"), key), "spans").is_empty():
		return true
	var edges := BakedEdges.of(catalogue)
	var pieces := SidePieces.of(edges) if edges != null and edges.loaded() else null
	return pieces != null and not pieces.wall_spans(pieces.wall_layout(key)).is_empty() and pieces.covered_rooms(catalogue, key).is_empty()

static func closes(catalogue: MapCatalogue, row: Dictionary) -> bool:
	return catalogue != null and DiscoveryPolicy.of(catalogue).side_concealed(row) and in_house_wall(catalogue, row)

static func known(catalogue: MapCatalogue, row: Dictionary) -> bool:
	return catalogue != null and DiscoveryPolicy.hidden_side(row) and not DiscoveryPolicy.of(catalogue).side_concealed(row) \
		and in_house_wall(catalogue, row)

static func whole(spans: Array) -> Array:
	var wall := {}
	for span: Dictionary in spans:
		if wall.is_empty() and span["kind"] == "wall":
			wall = span.duplicate()
	if wall.is_empty():
		return spans
	for span: Dictionary in spans:
		wall["from"] = minf(TypedRead.num(wall, "from"), TypedRead.num(span, "from"))
		wall["to"] = maxf(TypedRead.num(wall, "to"), TypedRead.num(span, "to"))
	return [wall]

static func note(holder: Node3D, catalogue: MapCatalogue, rows: Array[Dictionary]) -> void:
	var kept: Array[Array] = []
	for row: Dictionary in rows:
		if DiscoveryPolicy.hidden_side(row):
			kept.append([row, closes(catalogue, row)])
	if not kept.is_empty():
		holder.set_meta(SIDES, kept)

static func turned(tile: Node3D, catalogue: MapCatalogue) -> bool:
	for holder: Node in tile.get_children():
		for kept: Array in TypedRead.arr_of(holder.get_meta(SIDES, [])):
			if closes(catalogue, TypedRead.dict_of(kept[0])) != TypedRead.flag_of(kept[1]):
				return true
	return false
