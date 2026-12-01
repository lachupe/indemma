extends RefCounted
## The bake's pieces on one room's side (SidePieces, data/world/side_pieces.bin), for the smokes that check what stands on a side SideDraw
## draws (SidePieces.drawer_of() "bake": the room's own builders hang only the leaf there, FEAT.67 P2.2 S2). Read from the file as SideDraw
## reads it, so a smoke checks the pieces the player sees, not a builder's nodes.

## Every piece of the edge on room `id`'s side `side`, as SidePieces.piece() gives it; empty where the bake has no record for the side.
static func pieces_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.baked_loaded() else null
	# The face's own key where the bake keyed it alone (a way between two frames, FEAT.67 S4c C1), else the edge's: as SideDraw reads it
	# (SidePieces.key_of()). Read by the edge's key alone, the growth of a way into another frame (1552 east) was not found (FIX.424).
	var edge_key: String = pieces.key_of(ways, id, side) if pieces != null else ""
	if edge_key.is_empty() or not pieces.edge_index.has(edge_key):
		return found
	var wanted: int = pieces.edge_index[edge_key]
	for tile: Vector2i in pieces.tiles:
		var span: Vector2i = pieces.tiles[tile]
		for at: int in range(span.x, span.x + span.y):
			if pieces.data.decode_u32(at * SidePieces.RECORD + 17) == wanted:
				found.append(pieces.piece(tile, at))
	for key: Vector4i in pieces.frame_tiles:
		var span: Vector2i = pieces.frame_tiles[key]
		for at: int in range(span.x, span.x + span.y):
			if pieces.data.decode_u32(at * SidePieces.RECORD + 17) == wanted:
				found.append(pieces.piece(Vector2i(key.z, key.w), at))
	return found

## Where piece `one` stands in the scene `window` draws (SideDraw.tile_position(): world x east, y north; the window's z south).
static func in_scene(window: MapWindow, one: Dictionary) -> Vector3:
	var origin: Vector3i = window.origin
	var local := Vector3(float(one["x"]) - origin.x * Grid.SIZE, float(one["z"]) - origin.z * Grid.LEVEL_HEIGHT, -(float(one["y"]) - origin.y * Grid.SIZE))
	return window.global_transform * local
