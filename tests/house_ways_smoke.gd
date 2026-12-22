# tier: fast
extends "res://tests/hidden_house_side_smoke.gd"

const DESIGN_ROOMS: Array[String] = ["0.0", "1.0"]

func run() -> void:
	rooms_of_the_design()
	part_of_a_wall()
	drawn_only_when_known()
	windows_of_the_part()
	print("house_ways_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func box_row(part: String, at: Array, size: Array, material: String) -> Dictionary:
	return {"key": part, "part": part, "shape": "box", "role": "detail", "layer": "wall", "origin": at, "size": size, "yaw": 180.0, "pitch": 0.0, "material": material}

func door_part(ways: Array, frame_way: Array) -> Dictionary:
	return {"side": "north", "ways": ways, "out": 0.0, "front": ways[0], "ground": [box_row("sill_beam", [4.0, 1.0, -8.0], [6.0, 0.3, 0.3], "timber"),
		box_row("blind_glass", [5.0, 2.1, -7.6], [1.2, 1.4, 0.1], "glass")], "frames": {ways[0]: {"way": frame_way, "out": 0.0, "rows": [0]}},
		"hung": [box_row("trade_counter", [5.0, 1.2, -8.6], [1.4, 0.07, 0.6], "shutter")]}

func rooms_of_the_design() -> void:
	var design := {"rooms": DESIGN_ROOMS, "frames": {}, "doors": [door_part(["1.0"], [])]}
	var plan := HouseKitCrown.stood_on(["home", "annex"], design)
	var part: Dictionary = TypedRead.arr(plan, HouseWays.DOORS)[0]
	check_eq(part["ways"], ["annex"], "a door part names the room whose way it opens")
	check_eq(part["front"], "annex", "and the room its sign hangs on")
	check(TypedRead.dict(part, "frames").has("annex"), "its frames go to their rooms")
	check_eq(TypedRead.arr(design, "doors")[0]["ways"], ["1.0"], "the design keeps its own cells")
	check(not HouseKitCrown.stood_on(["home", "annex"], {"rooms": DESIGN_ROOMS, "frames": {}}).has(HouseWays.DOORS), "a house without hidden ways has no parts")

func part_of_a_wall() -> void:
	var map := town(way_row("covered", "covered"))
	var row := way_row("covered", "covered")
	row["key"] = "annex:north|alley:south"
	row["faces"]["a"].merge({"room": "annex", "far": "alley"}, true)
	row["faces"]["b"].merge({"room": "alley", "far": "annex"}, true)
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {DOOR: WayRecords.sides(map)[DOOR], "annex:north|alley:south": row}
	map.set_meta(&"way_records", file)
	var plan := {"rooms": ["home", "annex"], "doors": [door_part(["home"], []), door_part(["annex"], []), door_part(["home", "annex"], [])]}
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	check_eq(HouseWays.part_on(map, plan, "north").get("ways"), ["home", "annex"], "with Discovery off all hidden ways of the wall are open")
	check(HouseWays.part_on(map, plan, "south").is_empty(), "another wall has no part")
	policy.configure(map, {}, true)
	check(HouseWays.part_on(map, plan, "north").is_empty(), "none found, none drawn")
	policy.learn("annex", "north")
	check_eq(HouseWays.part_on(map, plan, "north").get("ways"), ["annex"], "one found, its part stands")
	policy.learn("lane", "south")
	check_eq(HouseWays.part_on(map, plan, "north").get("ways"), ["home", "annex"], "both found, the part of both")

func planned_town() -> MapCatalogue:
	var map := town(way_row("covered", "covered"))
	var current: Dictionary = map.derived_get(BuildingIndex.PLANS, &"current")
	var plan: Dictionary = current["finishes"]["home"]["plan"]
	plan["doors"] = [door_part(["home"], [0.0, 8.0, 1.4, 2.4])]
	plan["offsets"] = [[0.0, 0.0]]
	plan["size"] = [1.0, 1.0]
	return map

func names_of(pieces: Array) -> Array:
	return pieces.map(func(piece: Array) -> String: return str(piece[0]))

func drawn_only_when_known() -> void:
	var plain := side_of(town({}))
	var map := planned_town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, false)
	var off := side_of(map)
	check(names_of(off).has("GroundFrame"), "with Discovery off the hidden door's side has the house's frame")
	check(names_of(off).has("HouseTrade"), "and its counter and sign")
	policy.configure(map, {}, true)
	check_eq(side_of(map), plain, "not found, the side is that of a house without the way")
	var tile := built(map)
	policy.visit("yard")
	check(not SideKitDraw.outdated(tile, map), "a visit elsewhere builds nothing again")
	policy.learn("lane", "south")
	check(SideKitDraw.outdated(tile, map), "the find builds the wall again")
	tile.free()
	check_eq(side_of(map), off, "found, it is drawn as with Discovery off")

func windows_of_the_part() -> void:
	var map := planned_town()
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var finishes := BuildingIndex.resolved(map, "finishes")
	var north := Grid.SIDES.find("north")
	check(is_same(HouseWays.finishes_on(map, DOOR, finishes), finishes), "not found, the finishes are the base's own")
	policy.learn("home", "north")
	var opened := TypedRead.dict(HouseWays.finishes_on(map, DOOR, finishes), "home")
	check_eq(TypedRead.arr(TypedRead.dict(opened, "windows"), north).size(), 1, "found, the wall has the windows of its part")
	check(not TypedRead.dict(finishes, "home").has("part"), "the plan in use is untouched")
	check(is_same(HouseWays.finishes_on(map, PLAIN, finishes), finishes), "the other walls keep the base")
