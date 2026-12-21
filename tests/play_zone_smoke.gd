# tier: fast
extends "res://tests/test_support.gd"

# The play scale and play zone (FEAT.268, PlayZone, ActiveArea.zoned(), PlayScale), as rules on made-up rooms with a made-up record:
# - the record: a room with one has its scale (never under PlayZone.SMALLEST), a room without one scale 1 and today's area;
# - the area is the zone's outline: it holds the zone and nothing past it, keeps a way to each exit (every exit is reached),
#   and nobody stands on a way (a crowd stays in the zone); a point outside is brought in (the figure walking in);
# - theory mobs (RoomMobs.plan()) in the zone stand inside it at the zone's size, a crowd too big stays in it;
# - the loot's markers lie in the zone (GroundItemsView.keep_in through RoomArea.hold_in());
# - the camera's change into and out of a zone takes PlayZone.CHANGE_SECONDS (PlayScale.ease_seconds(), Walker.eased());
# - the dressing (ZoneDressing, the bake's `dressing`): laid round the zone drawn out to full size (RoomArea.dressing_of()), then drawn
#   at the zone's scale about the stand point, standing on the floor; a prop on a wall at the scale against its own wall; the frame (a
#   deck, a way through) and a room with no record untouched; a bare zone keeps only its deck and lays no dressing.
#
#   ./run.sh --headless --script tests/play_zone_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

const Furniture = preload("res://src/runtime/houses/house_furniture.gd")

func run() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "200", Vector3i(0, 0, 0), "CAVERN", {"west": "201", "east": "202"})
	LayoutOrder.add_room(map, "201", Vector3i(-1, 0, 0), "CAVERN", {"east": "200"})
	LayoutOrder.add_room(map, "202", Vector3i(1, 0, 0), "CAVERN", {"west": "200"})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	BakedFixture.land(map.layout, func(_x: int, _y: int) -> float: return 3.0)
	var overlay := LayoutOrder.empty_overlay()
	check_eq(BakedFixture.layout(map, overlay), "", "Zone rooms have floors and looks")
	check_eq(BakedFixture.ways(map, overlay), "", "Zone rooms have measured exits")
	var strip: Array = [[-2.5, 0.4], [2.5, 0.4], [2.5, -0.4], [-2.5, -0.4]]
	var folder: String = ProjectSettings.globalize_path(test_path("play_zone_smoke"))
	DirAccess.make_dir_recursive_absolute(folder)
	var record := FileAccess.open(folder.path_join(PlayZone.FILE), FileAccess.WRITE)
	record.store_string(JSON.stringify({"rooms": {"200": {"scale": 0.4, "zone": strip, "stand": [0.0, 0.0]}, "202": {"scale": 0.1, "zone": strip, "stand": [0.0, 0.0], "dressing": PlayZone.BARE}}}))
	record.close()
	BakedFixture.twin(folder.path_join(PlayZone.FILE))
	var files: Array[String] = []
	for name: String in [BakedEdges.NAME, WayRecords.NAME]:
		for source: String in [map.bake_folder.path_join(name), WorldPack.twin_of(map.bake_folder.path_join(name))]:
			var target := folder.path_join(source.get_file())
			check_eq(DirAccess.copy_absolute(source, target), OK, "Stage zone data " + name)
			files.append(target)
	map.bake_folder = folder
	await BakedFixture.within(folder, zoned.bind(map, overlay))
	for path: String in files:
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(folder.path_join(PlayZone.FILE))
	DirAccess.remove_absolute(WorldPack.twin_of(folder.path_join(PlayZone.FILE)))
	print("Play zone smoke: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func zoned(map: MapCatalogue, overlay: MapOverlay) -> void:
	check(is_equal_approx(PlayZone.scale_of(map, "200"), 0.4) and is_equal_approx(PlayZone.scale_of(map, "201"), 1.0),
		"the zoned room's scale is its record's, another's 1")
	check(is_equal_approx(PlayZone.scale_of(map, "202"), PlayZone.SMALLEST), "no figure is drawn under %.1f" % PlayZone.SMALLEST)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "200")
	var plain := MapRoomView.new()
	root.add_child(plain)
	plain.build_map_room(map, overlay, "201")
	var area: ActiveArea = RoomArea.of(view)
	check(not area.zone.is_empty() and is_equal_approx(area.play_scale, 0.4), "the zoned room's area is its zone")
	check(RoomArea.of(plain).zone.is_empty() and RoomArea.of(plain).reach == ActiveArea.RADIUS, "a room with no record keeps the disc")
	check(area.holds(Vector3(2.0, 0, 0.2)) and not area.holds(Vector3(0, 0, 1.0)) and not area.holds(Vector3(3.0, 0, 0)),
		"the area holds the strip and nothing past it")
	check(area.ways.size() == 2, "a way to each of the two exits: %d" % area.ways.size())
	check(not area.takes(Vector3(5.0, 0, 0)) and not area.on_way_wholly(Vector3(5.0, 0, 0)), "nobody stands on a way out of a zone")
	check(area.on_way(Vector3(5.0, 0, 0)) and not area.on_way(Vector3(5.0, 0, ActiveArea.WAY_HALF * 0.6)),
		"the ways are kept clear at the zone's size")
	var held: Vector3 = area.clamp_in(Vector3(6.0, 0, 3.0), 0.1)
	check(area.holds(held), "a point outside is brought into the zone: %s" % held)
	var fight: Array = [{"name": "an orc", "n": 4, "kind": "orc", "role": "person"}]
	var placed: Array[Dictionary] = RoomMobs.plan(view, fight, FigureFloor.taken(view, view), [])
	var full: float = RoomMobs.radius_of(null, fight[0])
	check(placed.size() == 4, "the four of a fight find a place on the strip: %d" % placed.size())
	for spot: Dictionary in placed:
		check(area.holds(spot["position"], float(spot["radius"])) and is_equal_approx(float(spot["radius"]), full * 0.4),
			"each stands in the zone at its size: %s, %.2f" % [spot["position"], float(spot["radius"])])
	var crowd: Array = [{"name": "a guard", "n": 40, "kind": "human", "role": "person"}]
	for spot: Dictionary in RoomMobs.plan(view, crowd, FigureFloor.taken(view, view), []):
		check(area.holds(spot["position"], float(spot["radius"])), "a crowd too big stays in the zone: %s" % spot["position"])
	var items := GroundItemsView.new()
	items.keep_in = func(at: Vector3) -> Vector3: return RoomArea.hold_in(view, at)
	root.add_child(items)
	items.set_anchor(view.to_global(area.stand), 0.4)
	for marker: Node3D in [items.pile, items.herbs]:
		check(area.holds(view.to_local(marker.global_position)), "the loot lies in the zone: %s" % view.to_local(marker.global_position))
	var holder := Node.new()
	check(is_equal_approx(PlayScale.ease_seconds(map, holder, "201", 0.35), 0.35), "elsewhere the camera changes as before")
	check(is_equal_approx(PlayScale.ease_seconds(map, holder, "200", 0.35), PlayZone.CHANGE_SECONDS) and is_equal_approx(PlayScale.ease_seconds(map, holder, "201", 0.35), PlayZone.CHANGE_SECONDS),
		"into a zone and just out of it the camera changes over %.1f s" % PlayZone.CHANGE_SECONDS)
	var size: float = 1.0
	for frame: int in range(30):
		size = load("res://src/runtime/app/walker.gd").eased(size, 0.4, 1.0 / 60.0, PlayZone.CHANGE_SECONDS)
	check(size > 0.4 + 0.02 and size < 0.4 + 0.2, "half way through the change the camera is still closing in: %.3f" % size)
	for frame: int in range(30):
		size = load("res://src/runtime/app/walker.gd").eased(size, 0.4, 1.0 / 60.0, PlayZone.CHANGE_SECONDS)
	check(absf(size - 0.4) < 0.04, "after %.1f s it is there: %.3f" % [PlayZone.CHANGE_SECONDS, size])
	var props := Node3D.new()
	view.add_child(props)
	var occupied: Array[Vector3] = []
	Furniture.build(view, props, "dining", occupied, map, overlay)
	var furniture := view.get_node_or_null("HouseFurniture") as Furniture.Layout
	check(furniture != null and not occupied.is_empty(), "Dining groups fit beside the protected strip")
	if furniture != null:
		check(furniture.footprints.size() == occupied.size(), "Later props and the visible room reserve matching places")
		for at: Vector3 in furniture.footprints:
			if not area.keeps_clear(Vector3(at.x, 0, at.y), at.z):
				check(false, "Furniture encroaches on a scaled path")
				break
		for group: Node3D in furniture.get_children():
			check(is_equal_approx(group.scale.y, area.play_scale), "Seats follow the figure scale")
			check(is_equal_approx(group.position.y, DrawnGround.in_room(view, group.position)), "Seats stand on the rendered floor")
		furniture.free()
	props.free()
	check_dressing(map, view, plain)
	holder.free()
	items.free()
	view.free()
	plain.free()

## The dressing at the zone's scale (ZoneDressing): `view` the zoned room (0.4, the strip), `plain` one with no record.
func check_dressing(map: MapCatalogue, view: MapRoomView, plain: MapRoomView) -> void:
	var area: ActiveArea = RoomArea.of(view)
	var laid: ActiveArea = RoomArea.dressing_of(view)
	check(laid.holds(Vector3(2.0 / 0.4, 0, 0.2 / 0.4)) and not laid.holds(Vector3(0, 0, 1.0 / 0.4 + 0.1)) and laid.ways.size() == area.ways.size(),
		"the dressing keeps off the zone drawn out to full size, a way to each exit")
	check(RoomArea.dressing_of(plain) == RoomArea.of(plain), "a room with no record lays its dressing round its own area")
	check(ZoneDressing.dressed(map, "200") and ZoneDressing.dressed(map, "201") and not ZoneDressing.dressed(map, "202"), "only a bare zone has no dressing")
	var items: Array[Dictionary] = [{"id": "a", "prop": "bridge"}, {"id": "b", "prop": "barrel"}]
	var fates: Dictionary = {}
	var left: Array[Dictionary] = ZoneDressing.kept(map, "202", items, fates)
	check(left.size() == 1 and str(left[0]["prop"]) == "bridge" and fates.has("b"), "a bare zone keeps its deck alone: %s" % [left])
	check(ZoneDressing.kept(map, "200", items, {}).size() == 2, "a scaled zone keeps all its props")
	var ground: Callable = Placement.view_ground(view)
	var props := Node3D.new()
	props.name = "Props"
	view.add_child(props)
	var floor_at := Vector3(-6.0, 0.0, 3.0)
	var barrel: Node3D = holder(props, floor_at + Vector3.UP * float(ground.call(floor_at)), true)
	var wall_at := Vector3(7.8, 0.0, -2.0)
	var torch: Node3D = holder(props, wall_at + Vector3.UP * (float(ground.call(wall_at)) + 1.8), true)
	torch.set_meta("hung", true)
	var deck: Node3D = holder(props, Vector3(0.0, float(ground.call(Vector3.ZERO)), 0.0), false)
	var mural_at := Vector3(-2.0, 0.0, -7.9)
	var mural: Node3D = holder(props, mural_at + Vector3.UP * (float(ground.call(mural_at)) + 2.0), false)
	mural.set_meta(ZoneDressing.ART, {})
	var plain_props := Node3D.new()
	plain_props.name = "Props"
	plain.add_child(plain_props)
	var other: Node3D = holder(plain_props, floor_at, true)
	var rock_at := Vector3(5.0, float(ground.call(Vector3(5.0, 0.0, 5.0))) + 0.1, 5.0)
	var batch := MultiMeshInstance3D.new()
	batch.name = "Terrain_rock"
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.instance_count = 1
	batch.multimesh.set_instance_transform(0, Transform3D(Basis(), rock_at))
	BatchPoses.keep(batch, [Transform3D(Basis(), rock_at)])
	view.add_child(batch)
	ZoneDressing.lay(view)
	ZoneDressing.lay(plain)
	var s: float = 0.4
	var want := Vector3(floor_at.x * s, 0.0, floor_at.z * s)
	check(Vector2(barrel.position.x - want.x, barrel.position.z - want.z).length() < 0.001 and is_equal_approx(barrel.scale.x, s),
		"a prop on the floor is drawn at %.1f, %.1f of the way from the stand point: %s, %.2f" % [s, s, barrel.position, barrel.scale.x])
	check(absf(barrel.position.y - float(ground.call(Vector3(barrel.position.x, 0.0, barrel.position.z)))) < 0.001,
		"it stands on the floor where it now stands: %.3f" % barrel.position.y)
	check(is_equal_approx(torch.position.x, wall_at.x) and is_equal_approx(torch.position.z, wall_at.z) and is_equal_approx(torch.scale.x, s)
		and absf(torch.position.y - float(ground.call(wall_at)) - 1.8 * s) < 0.001,
		"a prop on a wall stays at its wall at %.1f, its height over the floor too: %s" % [s, torch.position])
	check(is_equal_approx(mural.position.z, mural_at.z) and is_equal_approx(mural.scale.x, s), "wall art is drawn at %.1f on its wall: %s" % [s, mural.position])
	check(deck.scale.is_equal_approx(Vector3.ONE) and is_equal_approx(deck.position.x, 0.0), "the frame (a deck) stays full size")
	check(other.scale.is_equal_approx(Vector3.ONE) and other.position.is_equal_approx(floor_at), "a room with no record keeps its props as laid")
	var rock: Transform3D = BatchPoses.of(batch)[0]
	check(Vector2(rock.origin.x - 5.0 * s, rock.origin.z - 5.0 * s).length() < 0.001 and is_equal_approx(rock.basis.get_scale().x, s)
		and absf(rock.origin.y - float(ground.call(rock.origin)) - 0.1 * s) < 0.001,
		"the terrain's dressing is drawn so too: %s" % rock)

func holder(parent: Node3D, at: Vector3, movable: bool) -> Node3D:
	var node := Node3D.new()
	node.position = at
	node.set_meta("movable", movable)
	parent.add_child(node)
	return node
