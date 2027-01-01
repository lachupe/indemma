# tier: fast
extends "res://tests/hidden_house_side_smoke.gd"

const SIDE_EDGE: String = "home:east|croft:west"
const AT_HOME := Vector2(24.0, 8.0)
const FAR_AWAY := Vector2(9000.0, 9000.0)
const DOWN_THE_LANE := Vector2(150.0, 8.0)
const UPSTAIRS := Vector4i(0, 1, 0, 0)
const TURNS: int = 400

class CornerSides extends PlotSides:
	func _init() -> void:
		super._init()
		edges.append(SIDE_EDGE)
		edge_index[SIDE_EDGE] = 2
		closed.append(1)
		_walls.append(-1)
		room_a.append("home")
		room_b.append("croft")
		_lit.resize(3)
		add_room_tile("croft", HOME_TILE)

func corner_town() -> MapCatalogue:
	var map := town(way_row("covered", "covered"))
	map.index_room({"room_id": "croft", "server_id": "", "name": "croft", "attributes": {}, "map_position_enu": [2, 0, 0], "fields": {"terrain": ["CITY"]}, "exits": {}})
	var courses: Dictionary = BuildingIndex.resolved(map, "courses")
	courses[DOOR_EDGE] = {"spans": spans({-7.5: "gate", 8.0: "wall"}), "way": way_row("covered", "covered")}
	courses[SIDE_EDGE] = {"spans": spans({8.0: "wall"}), "way": {}}
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	policy.visit("yard")
	policy.visit("lane")
	policy.visit("croft")
	return map

func standing(map: MapCatalogue) -> SideDraw:
	var draw := SideDraw.new()
	draw.catalogue = map
	draw.pieces = CornerSides.new()
	draw.fill().posed[HOME_TILE] = SideDraw.EMPTY_POSED.merged({"edges": PackedInt32Array([0, 1, 2])}, true)
	draw.follow_discovery()
	draw.upload(HOME_TILE)
	return draw

func wall_of(draw: SideDraw, edge: String) -> Node:
	for holder: Node in draw.built[HOME_TILE].get_children():
		if holder.get_meta(SideKitDraw.KEY_META) == edge:
			return holder
	return null

func walls(draw: SideDraw) -> Dictionary[String, Array]:
	var found: Dictionary[String, Array] = {}
	var tile := draw.built[HOME_TILE]
	for at: int in tile.get_child_count():
		var holder := tile.get_child(at) as Node3D
		found[holder.name] = [drawn(tile, at), holder.visible, holder.get_children().map(func(part: Node) -> bool: return (part as Node3D).visible)]
	return found

func same_as_new(draw: SideDraw, map: MapCatalogue, said: String) -> void:
	var fresh := standing(map)
	check_eq(walls(draw), walls(fresh), said + ": the tile is the one built new")
	check_eq([draw.instances, draw.layers], [fresh.instances, fresh.layers], said + ": as many pieces are counted")
	check(not SideKitDraw.outdated(draw.built[HOME_TILE], map), said + ": nothing of it is out of date")
	fresh.free()

func find_door(draw: SideDraw, map: MapCatalogue) -> void:
	DiscoveryPolicy.of(map).learn("lane", "south")
	draw.follow_discovery()

func only_the_changed_walls() -> void:
	var map := corner_town()
	var draw := standing(map)
	var tile := draw.built[HOME_TILE]
	var door := wall_of(draw, DOOR_EDGE)
	var plain := wall_of(draw, PLAIN_EDGE)
	var corner := wall_of(draw, SIDE_EDGE)
	check(corner.has_node("CornerPost"), "the door unknown, the wall beside it closes the corner")
	find_door(draw, map)
	check(is_same(draw.built.get(HOME_TILE), tile) and draw.work_waits(), "a find leaves the tile standing, its walls are work to do")
	draw.draw_under_body(AT_HOME, FrameBudget.new())
	check(is_same(draw.built.get(HOME_TILE), tile) and not draw.work_waits(), "under the body it is done in the same frame")
	check(is_same(wall_of(draw, PLAIN_EDGE), plain), "a wall the find does not touch is the same wall")
	check(not is_same(wall_of(draw, DOOR_EDGE), door), "the wall of the door is built again")
	check(not is_same(wall_of(draw, SIDE_EDGE), corner), "and the wall that ended against it")
	check(not wall_of(draw, SIDE_EDGE).has_node("CornerPost"), "which no longer closes the corner")
	same_as_new(draw, map, "found")
	draw.free()

func away_from_the_body() -> void:
	var map := corner_town()
	var draw := standing(map)
	var before := walls(draw)
	find_door(draw, map)
	draw.draw_under_body(FAR_AWAY, FrameBudget.new())
	check(walls(draw) == before and draw.work_waits(), "away from the body the walls wait for their turn as they stand")
	draw.draw_near(AT_HOME)
	check(not draw.work_waits(), "their turn over, nothing waits")
	same_as_new(draw, map, "away")
	find_door(draw, map)
	draw.release(HOME_TILE)
	check(draw.outdated_tiles.is_empty(), "a tile let go has no walls to do")
	draw.free()

func turns_until_done(draw: SideDraw, each := Callable()) -> void:
	for turn: int in TURNS:
		if not draw.work_waits():
			return
		draw.follow_ring(DOWN_THE_LANE, FrameBudget.new())
		if each.is_valid():
			each.call()

func wall_by_wall() -> void:
	var map := corner_town()
	var draw := standing(map)
	turns_until_done(draw)
	var tile := draw.built[HOME_TILE]
	find_door(draw, map)
	var steps := draw.renew_steps(HOME_TILE)
	check(steps.size() > 1, "the walls of a find are done one at a time")
	steps.pop_front().call()
	draw.outdated_tiles.erase(HOME_TILE)
	draw.take_steps(HOME_TILE, steps)
	DiscoveryPolicy.of(map).visit("home")
	draw.follow_discovery()
	check(draw.outdated_tiles.has(HOME_TILE), "a second find while the walls of the first wait is work of its own")
	turns_until_done(draw, func() -> void: check(is_same(draw.built.get(HOME_TILE), tile), "the tile stands while its walls are done"))
	check(not draw.work_waits(), "every wall has had its turn")
	same_as_new(draw, map, "wall by wall")
	draw.free()

func a_storey_not_shown() -> void:
	var map := corner_town()
	var draw := standing(map)
	draw.fill().posed[UPSTAIRS] = draw.fill().posed[HOME_TILE]
	draw.pieces.add_room_tile("home", UPSTAIRS)
	draw.upload(UPSTAIRS)
	turns_until_done(draw)
	find_door(draw, map)
	draw.draw_under_body(AT_HOME, FrameBudget.new())
	check_eq(draw.outdated_tiles, [UPSTAIRS] as Array[Vector4i], "a storey not shown is no work of the body's own frame")
	turns_until_done(draw)
	check(not draw.work_waits() and not SideKitDraw.outdated(draw.built[UPSTAIRS], map), "it has its turn in the slice")
	draw.free()

func whole_look(draw: SideDraw, edge: String) -> Array:
	return wall_of(draw, edge).find_children("WholeWall*", "MeshInstance3D", true, false).map(func(part: Node) -> AABB: return (part as MeshInstance3D).mesh.get_aabb())

func a_whole_house() -> void:
	var map := corner_town()
	var plan: Dictionary = BuildingIndex.resolved(map, "finishes")["home"]["plan"]
	make_whole(plan, "home")
	plan[HouseWays.DOORS] = [doorway_part("home", "north", 8.0)]
	var draw := standing(map)
	var closed := whole_look(draw, DOOR_EDGE)
	var plain := wall_of(draw, PLAIN_EDGE)
	var door := wall_of(draw, DOOR_EDGE)
	check(not closed.is_empty(), "a whole house stands on its side")
	check(not SideKitDraw.outdated(draw.built[HOME_TILE], map), "a whole house just built is not out of date")
	find_door(draw, map)
	check(draw.work_waits(), "a way found in a whole house's wall is work to do")
	draw.draw_under_body(AT_HOME, FrameBudget.new())
	check(not is_same(wall_of(draw, DOOR_EDGE), door), "the whole house's wall is built again")
	check(whole_look(draw, DOOR_EDGE) != closed, "and has the opening")
	check(is_same(wall_of(draw, PLAIN_EDGE), plain), "its other wall is the same wall")
	same_as_new(draw, map, "a whole house, found")
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	for room: String in ["yard", "lane", "croft"]:
		policy.visit(room)
	draw.follow_discovery()
	draw.draw_under_body(AT_HOME, FrameBudget.new())
	check_eq(whole_look(draw, DOOR_EDGE), closed, "the way no longer known, the whole house's wall is closed again")
	same_as_new(draw, map, "a whole house, closed again")
	draw.free()

func run() -> void:
	wall_by_wall()
	a_storey_not_shown()
	only_the_changed_walls()
	away_from_the_body()
	a_whole_house()
	end_test(1 if failed else 0)
