# ticket: FEAT.67
class_name KitCensus
extends RefCounted

# Kit walls on the world's land (FEAT.67 P2.2, S3.3 step A: counting only, nothing drawn). For every room of the land (SidePieces.place_of()
# "land": the world's frame at its cell's full size) and every compass side, this asks the deciders RoomSides.build_side() asks, from the map
# alone: is the side walled by a kit (a cave kit, a building's dressed stone, a stone side), and which drawer does SidePieces.drawer_of() give
# it. Called by tools/side_drawer_census.gd, which prints and writes the block as `kit_walls`.
#
#   cause   cave      MapPresentation.cave_masonry() names a family (rock a cave kit builds, a town's natural ground)
#           building  dressed stone (kind "stone", or "rock" in an indoor room with no face) of a room that is indoors (MapPresentation.is_indoor)
#           stone     the same of a room that is not indoors (a field's stone side, a ruin, a garden wall)
#   doubles    closed kit-walled sides the bake draws (drawer `bake`) with a course of the land: the bake's course and the kit wall both stand;
#              not one whose walls are the bake's kit modules (SidePieces.kit_drawn(), S3.3 B1: the room's kit stands down), counted `by_bake_kit`
#   plate_bare closed sides of a plate room (INDOORS, BUILDING, TUNNEL, CAVERN) whose edge has no bake record and whose room across is also a
#              plate room, or nobody (the bake lays nothing on a plate-to-plate edge; the kit wall draws it alone)
#   ways_kit   sides with an exit in a kit wall whose wall the bake does not draw (drawer not `bake`, `city` or `open`: an open floor builds nothing, 257 west): the room's kit arch or gap
#              (the `kit` drawer until S3.3 C, which gave these to the bake)
#   after      the client-drawn share of the closed sides once B1 (cave sides whose drawer is no_record go to the bake), B2 (building and stone
#              ones) and C (the closed kit-walled sides with an opening or a door, drawer `opening` or `door`) have moved. An estimate from the same deciders; `face` (a raised neighbour) is not
#              asked, so a side the view would give a face stays counted as the kit wall.

const EXAMPLES: int = 4
const PLATE: PackedStringArray = ["INDOORS", "BUILDING", "TUNNEL", "CAVERN"]

## The block for `catalogue` and `overlay`; `report` is SideDrawerCensus.census()'s, for the shares.
static func kit_walls(catalogue: MapCatalogue, overlay: MapOverlay, report: Dictionary) -> Dictionary:
	var causes: Dictionary = {}   # cause -> {count, by_drawer, by_family terrain, examples}
	var doubles: Dictionary = {"count": 0, "edges": 0, "by_cause": {}, "examples": []}
	var bare: Dictionary = {"count": 0, "edges": 0, "by_terrain": {}, "examples": []}
	var ways_kit: Dictionary = {"count": 0, "by_cause": {}, "examples": []}
	var move: Dictionary = {"B1": 0, "B2": 0, "C": 0}
	var ways_table: EdgeWays = EdgeWays.owner_for(catalogue, overlay)
	var pieces: SidePieces = SidePieces.of(ways_table) if ways_table != null and ways_table.baked_loaded() else null
	var by_bake_kit: Dictionary = {"count": 0, "by_cause": {}, "examples": []}
	var seen_edges: Dictionary = {}
	var seen_doubles: Dictionary = {}
	for id: String in catalogue.rooms:
		if SidePieces.place_of(catalogue, id) != "land":
			continue
		var exits: Dictionary = catalogue.exits_of(id)
		var terrain: String = str(catalogue.field(id, "terrain", ""))
		for side: int in range(Grid.SIDES.size()):
			var label: String = "%s:%s" % [id, Grid.SIDES[side]]
			var has_exit: bool = exits.has(Grid.SIDES[side])
			var drawer: String = SidePieces.drawer_of(catalogue, overlay, id, side)
			var cause: String = FrameGeometry.cause_of(catalogue, overlay, id, side)
			if has_exit:
				if not cause.is_empty() and not drawer in ["bake", "city", "open"]:
					_add(ways_kit, cause, label)
				continue
			if not cause.is_empty():
				if not causes.has(cause):
					causes[cause] = {"count": 0, "by_drawer": {}, "by_terrain": {}, "examples": []}
				var row: Dictionary = causes[cause]
				row["count"] = int(row["count"]) + 1
				_bump(row["by_drawer"], drawer)
				_bump(row["by_terrain"], terrain)
				_example(row, label)
				if drawer == "bake" and pieces != null and pieces.kit_drawn(ways_table, id, side):
					_add(by_bake_kit, cause, label)
				elif drawer == "bake":
					_add(doubles, cause, label)
					doubles["edges"] = int(doubles["edges"]) + _fresh(seen_doubles, catalogue, id, side)
				if drawer == "no_record":
					move["B1" if cause == "cave" else "B2"] += 1
			if not cause.is_empty() and drawer in ["opening", "door"]:
				move["C"] += 1
			if drawer == "no_record" and terrain in PLATE:
				var across: Array = catalogue.layout.beside(id, side)
				var alone: bool = true
				for other: Variant in across:
					alone = alone and str(catalogue.field(str(other), "terrain", "")) in PLATE
				if alone:
					bare["count"] = int(bare["count"]) + 1
					_bump(bare["by_terrain"], terrain)
					_example(bare, label)
					bare["edges"] = int(bare["edges"]) + _fresh(seen_edges, catalogue, id, side)
	var closed: int = int(report["closed_sides"])
	var client: int = int(report["client_drawn_sides"])
	var after: Dictionary = {"now": client, "closed": closed, "share_now": float(client) / maxf(closed, 1.0)}
	var running: int = client
	for step: String in ["B1", "B2", "C"]:
		running -= int(move[step])
		after[step] = {"moves": int(move[step]), "client_drawn": running, "share": float(running) / maxf(closed, 1.0)}
	return {"causes": causes, "doubles": doubles, "by_bake_kit": by_bake_kit, "plate_bare": bare, "ways_kit": ways_kit, "after": after}

static func lines(block: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	var causes: Dictionary = block["causes"]
	for cause: String in causes:
		var row: Dictionary = causes[cause]
		out.append("kit wall %-9s %d  by drawer %s  by terrain %s  %s" % [cause, row["count"], row["by_drawer"], row["by_terrain"], " ".join(PackedStringArray(row["examples"]))])
	var doubles: Dictionary = block["doubles"]
	out.append("doubles (kit wall and the bake) %d sides, %d edges  by cause %s  %s" % [doubles["count"], doubles["edges"], doubles["by_cause"], " ".join(PackedStringArray(doubles["examples"]))])
	var kits: Dictionary = block.get("by_bake_kit", {"count": 0, "by_cause": {}, "examples": []})
	out.append("kit walls the bake lays (the room's kit stands down) %d sides  by cause %s  %s" % [kits["count"], kits["by_cause"], " ".join(PackedStringArray(kits["examples"]))])
	var bare: Dictionary = block["plate_bare"]
	out.append("plate_bare (no bake record, plate both faces) %d sides, %d edges  by terrain %s  %s" % [bare["count"], bare["edges"], bare["by_terrain"], " ".join(PackedStringArray(bare["examples"]))])
	var ways: Dictionary = block["ways_kit"]
	out.append("ways kit on the land %d  by cause %s  %s" % [ways["count"], ways["by_cause"], " ".join(PackedStringArray(ways["examples"]))])
	var after: Dictionary = block["after"]
	out.append("client_drawn share now %.4f (%d of %d); after B1 %.4f, B2 %.4f, C %.4f" % [after["share_now"], after["now"], after["closed"],
		(after["B1"] as Dictionary)["share"], (after["B2"] as Dictionary)["share"], (after["C"] as Dictionary)["share"]])
	return out

## 1 the first time the edge of room `id`'s side `side` (the pair of "room:side" halves) is asked of `seen`, else 0.
static func _fresh(seen: Dictionary, catalogue: MapCatalogue, id: String, side: int) -> int:
	var pair: PackedStringArray = ["%s:%s" % [id, Grid.SIDES[side]]]
	for other: Variant in catalogue.layout.beside(id, side):
		pair.append("%s:%s" % [str(other), Grid.SIDES[(side + 2) % 4]])
	pair.sort()
	var key: String = "|".join(pair)
	if seen.has(key):
		return 0
	seen[key] = true
	return 1

static func _bump(counts: Dictionary, key: String) -> void:
	counts[key] = int(counts.get(key, 0)) + 1

static func _example(row: Dictionary, label: String) -> void:
	if (row["examples"] as Array).size() < EXAMPLES:
		(row["examples"] as Array).append(label)

static func _add(row: Dictionary, cause: String, label: String) -> void:
	row["count"] = int(row["count"]) + 1
	_bump(row["by_cause"], cause)
	_example(row, label)
