extends RefCounted

const CLOSED: int = 1
const KIT: int = 4
const DRAWN_KINDS: PackedStringArray = [EdgeWay.CLOSED, EdgeWay.VOID, EdgeWay.OPENING, EdgeWay.DRAWN]

static func header(path: String) -> Dictionary:
	var packed: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if packed.size() < 9:
		return {}
	var raw: PackedByteArray = packed.slice(1)
	match char(packed[0]):
		"Z":
			raw = raw.decompress(FrameLandFile.zstd_size(raw), FileAccess.COMPRESSION_ZSTD)
		"D":
			raw = raw.decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() < 8 or raw.slice(0, 4).get_string_from_ascii() != "SIDP":
		return {}
	return TypedRead.dict_of(JSON.parse_string(raw.slice(8, 8 + raw.decode_u32(4)).get_string_from_utf8()))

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
		if not key.ends_with("|") or key.count(":") != 1 or entrances.has(key) or int(flags[at]) & CLOSED == 0 \
				or wall < 0 or TypedRead.arr_of(layouts[wall]).is_empty():
			continue
		var id: String = key.get_slice(":", 0)
		var side: int = Grid.SIDES.find(key.get_slice(":", 1).trim_suffix("|"))
		if side < 0 or not catalogue.room_table.has(id) or not ArrivalWalls.arrives(catalogue, id, side):
			continue
		if int(flags[at]) & KIT != 0 or ways.kind_of(id, Grid.SIDES[side]) in DRAWN_KINDS:
			found.append(key)
	return found
