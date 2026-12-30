extends RefCounted

static func keys(catalogue: MapCatalogue, head: Dictionary) -> PackedStringArray:
	var index: Dictionary = TypedRead.dict(head, "side_index")
	var flags: Array = TypedRead.arr(index, "flags")
	var walls: Array = TypedRead.arr(index, "walls")
	var layouts: Array = TypedRead.arr(index, "layouts")
	var entrances: Dictionary = TypedRead.dict(head, "entrances")
	var edges: Array = TypedRead.arr(head, "edges")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var found := PackedStringArray()
	for at: int in edges.size():
		var key: String = str(edges[at])
		var wall: int = int(walls[at])
		if not key.ends_with("|") or key.count(":") != 1 or entrances.has(key) or int(flags[at]) & SidePiecesFile.CLOSED == 0 \
				or wall < 0 or TypedRead.arr_of(layouts[wall]).is_empty():
			continue
		var id: String = key.get_slice(":", 0)
		var side: int = Grid.SIDES.find(key.get_slice(":", 1).trim_suffix("|"))
		if side < 0 or not catalogue.room_table.has(id) or not ArrivalWalls.arrives(catalogue, id, side):
			continue
		if int(flags[at]) & SidePiecesFile.KIT != 0 or ways.kind_of(id, Grid.SIDES[side]) in SidePiecesFile.DRAWN_KINDS:
			found.append(key)
	return found
