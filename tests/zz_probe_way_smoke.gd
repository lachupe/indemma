# tier: map timeout=900
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var loaded: Dictionary = open_baked_parts(MapSource.require())
	var map: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var pieces: SidePieces = SidePieces.of(BakedEdges.of(map))
	var edges := BakedEdges.of(map)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var sides := WayRecords.sides(map)
	var courses := BuildingIndex.resolved(map, "courses")
	var sockets := BuildingIndex.resolved(map, "sockets")
	var tally: Dictionary = {}
	var rows_seen := 0
	var cells: Array = []
	for key: String in sides:
		var row := TypedRead.dict(sides, key)
		var faces := TypedRead.dict(row, "faces").values()
		var covering: Array = faces.filter(func(face: Dictionary) -> bool: return DiscoveryPolicy.face_conceals(face))
		var showing: Array = faces.filter(func(face: Dictionary) -> bool: return DiscoveryPolicy.face_shows(face))
		if covering.is_empty() or showing.is_empty():
			continue
		rows_seen += 1
		for face: Dictionary in covering:
			var room := TypedRead.text(face, "room")
			var side: int = Grid.SIDES.find(TypedRead.text(face, "dir"))
			var whole := HouseDoor.in_whole_wall(map, row, room)
			var piece: String = pieces.key_of(edges, room, side) if side >= 0 and map.room_table.has(room) else ""
			var kind := "no_edge"
			if not piece.is_empty():
				var planned := courses.has(piece) or (sockets.size() > 0 and pieces.inside_rooms(map, piece).is_empty() and not SideKitDraw.wall_seats(piece, sockets, 0).is_empty() and BuildingIndex.resolved(map, "finishes").keys().any(func(id: Variant) -> bool: return SidePieces.sides_of(piece).any(func(at: Array) -> bool: return str(at[0]) == str(id))))
				var spans := HouseDoor.laid_spans(map, pieces, piece)
				var cut := planned and not spans.is_empty() and not spans.all(func(span: Dictionary) -> bool: return span["kind"] == "wall")
				var entrance := TypedRead.arr(pieces.entrances, piece)
				kind = "planned_cut" if cut else ("planned_whole" if planned and not spans.is_empty() else ("module:" + str(entrance[3 if entrance.size() > 3 else 0]) if not entrance.is_empty() else "no_entrance"))
			var cover := TypedRead.dict(face, "cover")
			var label := "whole=%s %s cover=%s drawer=%s hidden_ways=%d" % [str(whole), kind, str(cover.get("of", "none")), str(row.get("drawer", "")), SideKitDraw.hidden_ways(map, piece).size() if not piece.is_empty() else -1]
			tally[label] = int(tally.get(label, 0)) + 1
			cells.append([room, TypedRead.text(face, "dir"), label])
	print("PROBE rows %d faces %d" % [rows_seen, cells.size()])
	var labels := tally.keys()
	labels.sort()
	for label: String in labels:
		var sample: Array = cells.filter(func(cell: Array) -> bool: return cell[2] == label).slice(0, 4).map(func(cell: Array) -> String: return "%s:%s" % [cell[0], cell[1]])
		print("PROBE %d | %s | %s" % [tally[label], label, ",".join(sample)])
	policy.configure(map, {}, false)
	end_test(0)
