# tier: fast
extends "res://tests/test_support.gd"

# FEAT.137 P5: the one place-label chooser (PlaceLabels) on made-up maps, spaces and registries; no shipped map or registry.
#   - overlapping candidates: the higher tier is written, whatever the room counts;
#   - a tier shows only from its zoom, tier 1 at every zoom, in both views' scales;
#   - an entry none of whose rooms is discovered is hidden, shown once one is;
#   - which spaces get a tier-5 label (an area name, a hand name that is no room's), one per name, none for a registry's;
#   - the notable rooms (tier 4): a shop, an inn, a guild, a post office, by their flags, never a plain room;
#   - a place the game does not reveal (its rooms all in a part no exit joins to the main world) has no label, nor a way in;
#   - overlap culling: of two overlapping labels the one of higher priority (on the minimap region, town, notable) is kept;
#   - the entrance arrows: an instance's, a cave's, a town's way in, not a house's; drawn once both rooms are discovered;
#   - two views with the same candidates, tier and boxes choose the same names in the same order.
#
#   ./run.sh --headless --script tests/place_labels_smoke.gd

const SpaceFixture = preload("res://tests/space_fixture.gd")
var failed: bool = false

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, name: String = "") -> void:
	map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": name if not name.is_empty() else "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["CITY"]}, "exits": {}})

func entry(id: String, name: String, tier: int, rooms: Array, at: Dictionary) -> Dictionary:
	return {"id": id, "name": name, "tier": tier, "kind": "settlement", "rooms": rooms, "facts": [{"kind": "label", "at": at}]}

func names_of(chosen: Array[Dictionary]) -> Array:
	return chosen.map(func(each: Dictionary) -> String: return each["text"])

func wide(text: String, _style: StringName = &"town") -> Vector2:
	return Vector2(5.0 * text.length(), 12.0)

func pick(cands: Array[Dictionary], top: int, shown: Callable, scale: float = 10.0, space_shown: Callable = Callable()) -> Array[Dictionary]:
	var spaces: Callable = space_shown if space_shown.is_valid() else func(_id: StringName) -> bool: return true
	var project: Callable = func(cand: Dictionary) -> Vector2: return (cand["cell"] as Vector2) * scale + Vector2(100.0, 500.0)
	return PlaceLabels.choose(cands, 0, top, shown, spaces, project, Rect2(0, 0, 1000, 1000), wide, [])

func run() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0))
	add_room(map, "2", Vector3i(1, 0, 0))
	add_room(map, "3", Vector3i(2, 0, 0))
	add_room(map, "10", Vector3i(20, 0, 0), "Tunnel")
	add_room(map, "11", Vector3i(21, 0, 0), "Tunnel")
	add_room(map, "20", Vector3i(40, 0, 0), "Bree Gate")
	add_room(map, "30", Vector3i(60, 0, 0), "A Hut")
	add_room(map, "31", Vector3i(61, 0, 0))
	add_room(map, "40", Vector3i(80, 0, 0), "The Old Tower")
	add_room(map, "50", Vector3i(100, 0, 0))
	add_room(map, "51", Vector3i(120, 0, 0))
	add_room(map, "60", Vector3i(140, 0, 0))
	add_room(map, "61", Vector3i(141, 0, 0))
	add_room(map, "62", Vector3i(142, 0, 0))
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"tunnels": {"name": "Tunnel", "rooms": ["10", "11"], "front": "1 east"},
		"bree": {"name": "Bree", "rooms": ["20"], "front": "2 east"},
		"hut": {"name": "A Hut", "rooms": ["30", "31"], "front": "3 east", "origin": "hand"},
		"tower": {"name": "Tower of the Moon", "rooms": ["40"], "front": "3 north", "origin": "hand"},
		"rivendell": {"name": "Rivendell", "rooms": ["50"], "front": "3 south"},
		"rivendell-2": {"name": "Rivendell", "rooms": ["51", "60", "61", "62"], "front": "3 up"},
		"named": {"name": "Named Hold", "rooms": ["60"], "front": "3 down"},
	}))
	# The layout keeps what the rules said of a space under `found` (name_by) and the hand's entry under `hand`.
	for id: StringName in [&"tunnels", &"bree", &"rivendell", &"rivendell-2", &"named"]:
		map.layout.space(id)["found"] = {"name_by": "its most common room name" if id == &"tunnels" else "its area"}
		map.layout.space(id)["hand"] = {}
	var registry := LandmarkRegistry.new([
		entry("LM.big", "Weathertop", 1, ["1"], {"room": "1"}),
		entry("LM.mid", "Midplace", 3, ["2"], {"room": "2"}),
		entry("LM.far", "Farplace", 2, ["3"], {"cell": [2, 0]}),
		entry("LM.hold", "Holdname", 2, ["60"], {"space": "named"}),
	])
	var cands: Array[Dictionary] = PlaceLabels.candidates(registry, map)
	var all_shown: Callable = func(_room: String) -> bool: return true

	# The tier-5 rule.
	var ids: Array = cands.map(func(each: Dictionary) -> String: return each["id"])
	var texts: Array = names_of(cands)
	check(not "Tunnel" in texts, "a space named by its most common room name has no candidate: %s" % str(texts))
	check("Bree" in texts, "an area's name is a tier-4 candidate: %s" % str(texts))
	check(not "A Hut" in texts, "a hand name equal to a member room's name has none")
	check("Tower of the Moon" in texts, "a hand name no room has is a candidate")
	check(texts.count("Rivendell") == 1 and ids.has("rivendell-2") and not ids.has("rivendell"), "two spaces of one name give one candidate, the larger: %s" % str(ids))
	check(not "Named Hold" in texts and "Holdname" in texts, "a space a registry entry names gets no tier-4 label: %s" % str(texts))
	var tiers: Array = cands.map(func(each: Dictionary) -> int: return each["tier"])
	var sorted: Array = tiers.duplicate()
	sorted.sort()
	check(tiers == sorted and tiers[0] == 1 and tiers[-1] == PlaceLabels.TIER_SPACE, "sorted by tier: %s" % str(tiers))

	# Overlaps go to the higher tier whatever the room counts; zoom shows tiers in order.
	var close: Array[Dictionary] = [
		{"id": "a", "text": "Small tier three", "tier": 3, "rank": 1, "cell": Vector2(0, 0), "level": 0, "rooms": PackedStringArray(["1"]), "space": &""},
		{"id": "b", "text": "Big tier one", "tier": 1, "rank": 9, "cell": Vector2(0.1, 0), "level": 0, "rooms": PackedStringArray(["2"]), "space": &""},
	]
	close.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["tier"]) < int(y["tier"]))
	check(names_of(pick(close, 3, all_shown)) == ["Big tier one"], "of two overlapping labels the tier-1 one is written: %s" % str(names_of(pick(close, 3, all_shown))))
	check(PlaceLabels.visible_tiers(&"minimap", 3.0) == 1 and PlaceLabels.visible_tiers(&"minimap", 5.0) == PlaceLabels.TIER_NOTABLE
		and PlaceLabels.visible_tiers(&"minimap", 30.0) == PlaceLabels.TIER_SPACE, "the minimap shows the notable rooms from 5 px a square, the spaces closer")
	check(PlaceLabels.visible_tiers(&"far", 1.0) == 1 and PlaceLabels.visible_tiers(&"far", 0.7) == 2 and PlaceLabels.visible_tiers(&"far", 0.3) == 3
		and PlaceLabels.visible_tiers(&"far", 0.1) == 3, "the far map shows tier 1 at the whole map, more nearer in, and never a notable room or a space")
	var near: Array = names_of(pick(cands, PlaceLabels.visible_tiers(&"minimap", 20.0), all_shown, 150.0))
	var farther: Array = names_of(pick(cands, PlaceLabels.visible_tiers(&"minimap", 1.0), all_shown, 150.0))
	check("Weathertop" in farther and not "Midplace" in farther and "Midplace" in near and "Weathertop" in near, "tier 3 is hidden at a small cell and shown at a large one, tier 1 at both: %s / %s" % [farther, near])

	# Discovery.
	var none: Callable = func(_room: String) -> bool: return false
	check(pick(cands, 3, none).is_empty(), "nothing is written while no room is discovered")
	var only_two: Callable = func(room: String) -> bool: return room == "2"
	check(names_of(pick(cands, 3, only_two, 150.0)) == ["Midplace"], "an entry is shown once one of its rooms is: %s" % str(names_of(pick(cands, 3, only_two, 150.0))))
	var no_spaces: Callable = func(_id: StringName) -> bool: return false
	check(not "Bree" in names_of(pick(cands, PlaceLabels.TIER_SPACE, all_shown, 150.0, no_spaces)), "a tier-5 space waits for its own test")

	# Both views agree: other projections, the same candidates and boxes, the same names in the same order.
	var one: Array = names_of(pick(cands, PlaceLabels.TIER_SPACE, all_shown, 5.0))
	var shifted: Callable = func(cand: Dictionary) -> Vector2: return (cand["cell"] as Vector2) * 5.0 + Vector2(130.0, 520.0)
	var again: Array = names_of(PlaceLabels.choose(cands, 0, PlaceLabels.TIER_SPACE, all_shown, func(_id: StringName) -> bool: return true, shifted, Rect2(0, 0, 1000, 1000), wide, []))
	check(one == again and not one.is_empty(), "the same inputs choose the same names in the same order: %s" % str(one))
	check(PlaceLabels.NAME_LONGEST == 26, "the cut is the minimap's old one")
	notable_checks()
	hidden_checks()
	culling_checks()
	entrance_checks()
	end_test(1 if failed else 0)

func add_flagged(map: MapCatalogue, id: String, cell: Vector3i, name: String, mobflags: Array, loadflags: Array = []) -> void:
	map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": name, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["INDOORS"], "mobflag": mobflags, "loadflag": loadflags}, "exits": {}})

## Tier 4: the rooms a service mob or a post office makes notable, by their own names; a plain room never.
func notable_checks() -> void:
	var map := MapCatalogue.new()
	add_flagged(map, "1", Vector3i(0, 0, 0), "Weapon Shop", ["WEAPON_SHOP"])
	add_flagged(map, "2", Vector3i(5, 0, 0), "Lodging Foyer", ["RENT"])
	add_flagged(map, "3", Vector3i(10, 0, 0), "The Guild of Mages", ["MAGE_GUILD"])
	add_flagged(map, "4", Vector3i(15, 0, 0), "Post Office", [], ["MAIL"])
	add_flagged(map, "5", Vector3i(20, 0, 0), "Quarters", [], ["MAIL"])
	add_flagged(map, "6", Vector3i(25, 0, 0), "Small Cave", ["AGGRESSIVE_MOB"], ["HERB"])
	add_flagged(map, "7", Vector3i(30, 0, 0), "The Bree Smithy", ["ARMOUR_SHOP"])
	var registry := LandmarkRegistry.new([entry("LM.smithy", "Smithy", 2, ["7"], {"room": "7"})])
	var cands: Array[Dictionary] = PlaceLabels.candidates(registry, map)
	var notable: Array = cands.filter(func(c: Dictionary) -> bool: return int(c["tier"]) == PlaceLabels.TIER_NOTABLE)
	var texts: Array = names_of(notable)
	check(texts == ["Weapon Shop", "Lodging Foyer", "The Guild of Mages", "Post Office"],
		"a shop, an inn, a guild and a post office are notable, by their own names: %s" % str(texts))
	check(notable.map(func(c: Dictionary) -> String: return c["kind"]) == ["shop", "inn", "guild", "post"], "each with its service")
	check(not "Quarters" in texts and not "Small Cave" in texts, "a mailbox in a plain room and a plain room are not: %s" % str(texts))
	check(not "The Bree Smithy" in texts and "Smithy" in names_of(cands), "a room a registry entry names is left to the entry")
	check(notable.all(func(c: Dictionary) -> bool: return PlaceLabels.style_of(c) == &"notable"), "written in the notable style")
	var hidden: Callable = func(room: String) -> bool: return room != "1"
	check(not "Weapon Shop" in names_of(pick(cands, PlaceLabels.TIER_NOTABLE, hidden, 30.0)), "an undiscovered notable room is not written")

## A place in a part of the map no exit joins to the main world (the "special" rule: Carn Dum) is not written in any view,
## whatever is discovered; a place in the world beside it is.
func hidden_checks() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0))
	add_room(map, "2", Vector3i(1, 0, 0))
	add_room(map, "10", Vector3i(50, 0, 0), "Black Square")
	add_room(map, "11", Vector3i(51, 0, 0), "Black Square")
	add_flagged(map, "12", Vector3i(52, 0, 0), "Forge of Angmar", ["WEAPON_SHOP"])
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"angmar": {"name": "Angmar", "rooms": ["10", "11", "12"], "front": ""},
		"keep": {"name": "Keep", "rooms": ["2"], "front": "1 east"},
	}))
	map.layout.space(&"angmar")["found"] = {"name_by": "its area", "rule": "special", "family": "special"}
	map.layout.space(&"keep")["found"] = {"name_by": "its area", "rule": "displaced", "family": "displaced"}
	check(PlaceLabels.special_frame(map.layout, map.layout.frame_of("10")) and not PlaceLabels.special_frame(map.layout, map.layout.frame_of("2"))
		and not PlaceLabels.special_frame(map.layout, MapLayout.WORLD), "the special part's frame is special, a displaced one's and the world's are not")
	var registry := LandmarkRegistry.new([
		entry("LM.carn-dum", "Carn Dum", 1, ["10", "11"], {"room": "10"}),
		entry("LM.home", "Home", 1, ["1", "10"], {"room": "1"}),
	])
	var texts: Array = names_of(PlaceLabels.candidates(registry, map))
	check(not "Carn Dum" in texts and not "Angmar" in texts and not "Forge of Angmar" in texts,
		"no label for a place, a space or a notable room the game does not reveal: %s" % str(texts))
	check("Home" in texts and "Keep" in texts, "a place with one room in the world is written, and a displaced space: %s" % str(texts))
	check(PlaceLabels.hidden_place(map, PackedStringArray(["10", "11"])) and not PlaceLabels.hidden_place(map, PackedStringArray(["1", "10"]))
		and not PlaceLabels.hidden_place(map, PackedStringArray()), "hidden: every room of it in a special part, and some room on the map")

## Overlap culling by priority: a region before a town before a notable room, whatever their ranks; a label clear of the
## others is kept; the boxes are measured in each style's own size.
func culling_checks() -> void:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0))
	add_room(map, "2", Vector3i(0, 1, 0))
	add_flagged(map, "3", Vector3i(1, 0, 0), "Weapon Shop", ["WEAPON_SHOP"])
	add_flagged(map, "4", Vector3i(40, 0, 0), "Far Inn", ["RENT"])
	var town: Dictionary = entry("LM.town", "Townish", 1, ["1"], {"room": "1"})
	var region: Dictionary = entry("LM.range", "The Long Range", 1, ["2"], {"room": "2"})
	region["kind"] = "range"
	var listed: Array[Dictionary] = PlaceLabels.candidates(LandmarkRegistry.new([town, region]), map)
	check(names_of(listed).slice(0, 2) == ["Townish", "The Long Range"], "the far map's order is the registry's: %s" % str(names_of(listed)))
	var cands: Array[Dictionary] = PlaceLabels.regions_first(listed)
	check(names_of(cands).slice(0, 2) == ["The Long Range", "Townish"], "the minimap's puts a region before a town of its tier: %s" % str(names_of(cands)))
	check(names_of(cands).slice(2) == names_of(listed).slice(2), "and leaves the rest in their order")
	var all_shown: Callable = func(_room: String) -> bool: return true
	var styles: Array = []
	var measure: Callable = func(text: String, style: StringName) -> Vector2:
		styles.append(style)
		return Vector2(text.length() * (8.0 if style == &"region" else 5.0), 16.0 if style == &"region" else 12.0)
	var project: Callable = func(cand: Dictionary) -> Vector2: return (cand["cell"] as Vector2) * 10.0 + Vector2(100.0, 500.0)
	var chosen: Array[Dictionary] = PlaceLabels.choose(cands, 0, PlaceLabels.TIER_SPACE, all_shown, func(_id: StringName) -> bool: return true,
		project, Rect2(0, 0, 1000, 1000), measure, [])
	check(names_of(chosen) == ["The Long Range", "Far Inn"], "the town and the shop under the region are skipped, the far inn kept: %s" % str(names_of(chosen)))
	check(&"region" in styles and &"town" in styles and &"notable" in styles, "each measured in its own style: %s" % str(styles))
	for i: int in chosen.size():
		for j: int in range(i + 1, chosen.size()):
			check(not (chosen[i]["box"] as Rect2).intersects(chosen[j]["box"]), "no two chosen boxes overlap")
	check(chosen[0]["style"] == &"region" and (chosen[0]["box"] as Rect2).size == Vector2(14 * 8.0, 16.0), "the region's box is its style's size: %s" % chosen[0]["box"])
	var taken: Array[Rect2] = [Rect2(Vector2(80, 480), Vector2(200, 40))]
	var under_taken: Array = names_of(PlaceLabels.choose(cands, 0, PlaceLabels.TIER_SPACE, all_shown, func(_id: StringName) -> bool: return true,
		project, Rect2(0, 0, 1000, 1000), measure, taken))
	check(under_taken == ["Far Inn"], "nothing is written over a box the view keeps (the N): %s" % str(under_taken))
	var long: Array[Dictionary] = [{"id": "l", "text": "The Long Gallery of the Very Far North", "tier": 1, "rank": 1, "kind": "", "cell": Vector2.ZERO,
		"level": 0, "rooms": PackedStringArray(["1"]), "space": &""}]
	var cut: Array = names_of(PlaceLabels.choose(long, 0, 1, all_shown, func(_id: StringName) -> bool: return true, project, Rect2(0, 0, 1000, 1000), measure, []))
	check(cut.size() == 1 and str(cut[0]).length() == PlaceLabels.NAME_LONGEST and str(cut[0]).ends_with("…"), "a long name is cut: %s" % str(cut))

func way(map: MapCatalogue, from: String, direction: String, to: String) -> void:
	map.room_table.set_exit(from, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [to]})

func entrance_checks() -> void:
	var map := MapCatalogue.new()
	for id: String in ["1", "2", "3", "4", "5", "10", "20", "30", "40"]:
		add_room(map, id, Vector3i(int(id), 0, 0))
	way(map, "1", "east", "10")
	way(map, "10", "west", "1")
	way(map, "2", "north", "20")
	way(map, "20", "south", "2")
	way(map, "3", "south", "30")
	way(map, "30", "north", "3")
	way(map, "4", "north", "5")
	way(map, "5", "south", "4")
	way(map, "40", "south", "4")
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"cave": {"name": "A Cave", "rooms": ["10"], "front": "1 east"},
		"house": {"name": "A House", "rooms": ["20"], "front": "2 north"},
		"lost": {"name": "Lost", "rooms": ["30"], "front": "3 south"},
		"valley": {"name": "Valley", "rooms": ["40"], "front": "4 north", "into": "40"},
	}))
	map.layout.space(&"cave")["icon"] = "cave"
	map.layout.space(&"house")["icon"] = "house"
	map.layout.space(&"lost")["icon"] = "gate"
	map.layout.space(&"lost")["found"] = {"rule": "special", "family": "special"}
	map.layout.space(&"valley")["icon"] = "town"
	check(map.layout.front_way(&"valley").get("to") == "40" and map.layout.front_portal(&"valley").is_empty()
		and map.room_table.leads("4", "north") == ["5"], "north stays outside the valley even though its front faces the moors")
	var found: Array[Dictionary] = PlaceLabels.entrances(map)
	var said: Array = found.map(func(e: Dictionary) -> String: return "%s %s %s" % [e["room"], e["dir"], e["to"]])
	check(said == ["1 east 10"], "only the cave has an arrow, excluding the house, hidden place and outbound valley front: %s" % str(said))
	var known: Callable = func(_id: StringName) -> bool: return true
	if not found.is_empty():
		check(PlaceLabels.entrance_shown(found[0], func(_room: String) -> bool: return true, known), "shown with both rooms discovered")
		check(not PlaceLabels.entrance_shown(found[0], func(room: String) -> bool: return room == "1", known),
			"not while the room inside is undiscovered: no trace of an unentered room")
		check(not PlaceLabels.entrance_shown(found[0], func(_room: String) -> bool: return true, func(_id: StringName) -> bool: return false),
			"nor while the way in is not known")
	check(PlaceLabels.ENTRANCE_LEAST_CELL > PlaceLabels.MINIMAP_LEAST_CELL[PlaceLabels.TIER_NOTABLE], "the arrows only close up")
