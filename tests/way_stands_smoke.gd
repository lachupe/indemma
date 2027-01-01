# tier: fast
extends "res://tests/unknown_house_smoke.gd"

const HOUSE_SPACE_ROOM: String = "20"
const BEFORE: String = "4"
const SIDE: String = "north"
const HOLLOW: String = "res://assets/props/meshy-mapedits-b/Tree_Trunk_Giant_Chamber.glb"

func run() -> void:
	stands_by_the_word()
	stands_when_described_openly()
	opening_until_found()
	print("way_stands_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func worded(word: String, whole_model: bool) -> MapCatalogue:
	var map := baked_street(MapOverlay.new())
	map.layout.buildings = {"keys": {HOUSE_SPACE_ROOM: HOUSE_SPACE_ROOM}, "clusters": {}}
	for held: Dictionary in TypedRead.dict(WayRecords.side_row(map, BEFORE, SIDE), "faces").values():
		held["secret"] = true
	var record: Dictionary = map.layout.frames.spaces[map.layout.space_of(HOUSE_SPACE_ROOM)]
	record["entry"] = TypedRead.dict(record, "entry").merged({"house_model": whole_model}, true)
	var door: Dictionary = {} if word.is_empty() else {"unfound": word}
	BakedEdges.of(map).doors = EdgeDoors.of_table({EdgeDoors.SECTION: {BEFORE + ":" + SIDE: door}})
	return map

func stands_by_the_word() -> void:
	for whole_model: bool in [false, true]:
		for asked: Array in [["", whole_model], [BakedEdges.UNFOUND_OPEN, true], [BakedEdges.UNFOUND_CLOSED, true], [BakedEdges.UNFOUND_UNNAMED, false]]:
			var word := str(asked[0])
			var said := "%s, the word '%s'" % ["a whole model" if whole_model else "a house", word]
			var map := worded(word, whole_model)
			var space := map.layout.space_of(HOUSE_SPACE_ROOM)
			var policy := DiscoveryPolicy.of(map)
			policy.configure(map, {}, true)
			check(not policy.space_drawn(map, space), said + ": nothing stands before its room is known")
			policy.visit(BEFORE)
			check_eq(policy.space_drawn(map, space), bool(asked[1]), said + ": whether it stands before the way is found")
			check(not map.drawn(HOUSE_SPACE_ROOM), said + ": its room stays unknown")
			policy.learn(BEFORE, SIDE)
			check(policy.space_drawn(map, space), said + ": found, it stands")

func stands_when_described_openly() -> void:
	for covered: bool in [false, true]:
		for described: bool in [false, true]:
			var said := "a door %s by the room's words, its face %s" % ["described" if described else "not described", "covered" if covered else "bare"]
			var map := worded("", false)
			for held: Dictionary in TypedRead.dict(WayRecords.side_row(map, BEFORE, SIDE), "faces").values():
				held["covered"] = covered
			BakedEdges.of(map).doors = EdgeDoors.of_table({EdgeDoors.SECTION: {BEFORE + ":" + SIDE: {"described": described}}})
			var space := map.layout.space_of(HOUSE_SPACE_ROOM)
			var policy := DiscoveryPolicy.of(map)
			policy.configure(map, {}, true)
			check(not policy.space_drawn(map, space), said + ": nothing stands before its room is known")
			policy.visit(BEFORE)
			check_eq(policy.space_drawn(map, space), described and not covered, said + ": whether it stands before the way is found")
			check(policy.way_unknown(map, BEFORE, SIDE) and not map.drawn(HOUSE_SPACE_ROOM), said + ": the way and the room stay unknown")
			policy.learn(BEFORE, SIDE)
			check(policy.space_drawn(map, space), said + ": found, it stands")

func opening_until_found() -> void:
	for word: String in [BakedEdges.UNFOUND_CLOSED, BakedEdges.UNFOUND_OPEN, BakedEdges.UNFOUND_UNNAMED, ""]:
		var said := "the word '%s'" % word
		var map := worded(word, true)
		var policy := DiscoveryPolicy.of(map)
		policy.configure(map, {}, true)
		policy.visit(BEFORE)
		var icon := PortalIcon.new()
		root.add_child(icon)
		check(icon.place_model(HOLLOW, 4.0, 4.0, INF, 0.0, false, "Shell"), said + ": the hollow tree stands")
		var cover := WayCover.hang(icon, map, BEFORE, SIDE)
		check_eq(cover != null, word in [BakedEdges.UNFOUND_CLOSED, BakedEdges.UNFOUND_OPEN], said + ": whether the model is watched")
		if cover != null:
			check_eq(cover.parts.size(), int(word == BakedEdges.UNFOUND_CLOSED), said + ": whether its hollow is grown over")
			check(cover.parts.all(func(part: MeshInstance3D) -> bool: return part.material_override == icon.pieces[0].material_override),
				said + ": in the trunk's own bark")
			check(cover.parts.all(func(part: MeshInstance3D) -> bool: return part.visible), said + ": covered while the way is not found")
			check(icon.unlit, said + ": no lamp at a hollow tree not found")
			policy.learn(BEFORE, SIDE)
			check(cover.parts.all(func(part: MeshInstance3D) -> bool: return not part.visible), said + ": found, the opening is open")
			check(not icon.unlit, said + ": found, its lamp burns")
		icon.free()
