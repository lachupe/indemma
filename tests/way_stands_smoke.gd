# tier: fast
extends "res://tests/unknown_house_smoke.gd"

const HOUSE_SPACE_ROOM: String = "20"
const BEFORE: String = "4"
const SIDE: String = "north"
const HOLLOW: String = "res://assets/props/meshy-mapedits-b/Tree_Trunk_Giant_Chamber.glb"
const LIT: String = "res://assets/town/meshy-mannish/Prancing_Pony_Inn.glb"

func run() -> void:
	stands_by_the_word()
	opening_until_found()
	await porch_until_found()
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

func porch_until_found() -> void:
	for discovery: bool in [false, true]:
		for covered: bool in [false, true]:
			var said := "%s way, discovery %s" % ["a covered" if covered else "an openly described", "on" if discovery else "off"]
			var map := porched(covered, covered)
			var policy := DiscoveryPolicy.of(map)
			policy.configure(map, {}, discovery)
			var place := lived_in(map)
			var hidden: bool = discovery and covered
			porch_shows(place, not hidden, said)
			if hidden:
				policy.learn(BEFORE, SIDE)
				porch_shows(place, true, said + ", then found")
				policy.configure(map, {}, true)
				porch_shows(place, false, said + ", forgotten")
				policy.configure(map, {}, false)
				porch_shows(place, true, said + ", then switched off")
			place.free()
	var seen_from_inside := porched(true, false)
	DiscoveryPolicy.of(seen_from_inside).configure(seen_from_inside, {}, true)
	var place := lived_in(seen_from_inside)
	porch_shows(place, false, "a way covered from the street, its inside not seen")
	DiscoveryPolicy.of(seen_from_inside).visit(HOUSE_SPACE_ROOM)
	await process_frame
	porch_shows(place, true, "a way covered from the street, seen open from inside")
	place.free()

func porched(covered: bool, covered_within: bool) -> MapCatalogue:
	var map := baked_street(MapOverlay.new())
	for held: Dictionary in TypedRead.dict(WayRecords.side_row(map, BEFORE, SIDE), "faces").values():
		var own: bool = covered if str(held.get("room", "")) == BEFORE else covered_within
		held["secret"] = true
		held["covered"] = own
		held["exit"] = true
	return map

func lived_in(map: MapCatalogue) -> LocalSpaceRoot:
	var place := LocalSpaceRoot.new()
	place.catalogue = map
	place.overlay = MapOverlay.new()
	place.entry = {"room": BEFORE, "dir": SIDE}
	place.record = {"id": &"house:lit", "icon": "house", "name": "A Lit House", "model": LIT,
		"front_fit": SpaceSchema.spot_fit(Vector2.ZERO, Vector2.ONE * 16.0, 180.0)}
	root.add_child(place)
	place.add_icon(place.record)
	return place

func porch_shows(place: LocalSpaceRoot, shown: bool, said: String) -> void:
	var lamps: Array[Node] = place.icon.find_children("PropLamp*", "OmniLight3D", true, false)
	var orbs: Array[Node] = place.icon.find_children("LampGlow*", "MeshInstance3D", true, false)
	var panes: Array[Node] = place.icon.find_children("*", "MultiMeshInstance3D", true, false)
	check(not lamps.is_empty() and not orbs.is_empty() and not panes.is_empty(), said + ": the house has its lantern and windows")
	check(lamps.all(func(lamp: Node) -> bool: return (lamp.get_parent() as Node3D).is_visible_in_tree() == shown), said + ": whether the porch lamp can burn")
	check(orbs.all(func(orb: Node) -> bool: return (orb as Node3D).is_visible_in_tree() == shown), said + ": whether the lantern shows")
	check(panes.all(func(pane: Node) -> bool: return (pane as Node3D).is_visible_in_tree() == shown), said + ": whether its windows are lit")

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
