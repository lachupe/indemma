# tier: map
extends "res://tests/room_materials_smoke.gd"

const FIVE: Array[String] = ["1699", "1616", "2463", "2432", "2478", "2479", "110637", "110562", "1685", "1686"]

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(argument.trim_prefix("--map="))
			BuildingIndex.new().configure(result.catalogue, HouseKitCrown.wall_plans(result.catalogue), SideKitDraw.site_facts)
			report(result.catalogue, result.overlay, "after")
			var profiles: Dictionary = JsonFile.fixed(HouseKitCrown.STREETS_PATH)
			profiles.erase("1616")
			profiles.erase("1685")
			report(result.catalogue, result.overlay, "before")
	end_test(0)

func report(map: MapCatalogue, overlay: MapOverlay, when: String) -> void:
	var secret: Array[String] = []
	var far: Array[String] = []
	var plain: Array[String] = []
	var owned: Array[String] = []
	var small: Array[String] = []
	var lanes: Array[String] = []
	var city: Array[String] = []
	var owners := BuildingIndex.resolved(map, "owners")
	var planned := func(other: String) -> bool: return owners.has(other)
	for id: String in map.room_table.ids():
		if not map.layout.room_table.has(id):
			continue
		var hides := false
		for side: int in range(4):
			if not KnownWays.secret_of(map, id, Grid.SIDES[side]):
				continue
			hides = true
			var back := (side + 2) % 4
			for other: String in map.layout.beside(id, side):
				if BakedRooms.sky(map, other) == BakedRooms.OPEN and not KnownWays.secret_of(map, other, Grid.SIDES[back]) \
						and KnownExits.closure_on(map, other, back)["kind"] != "none" and not far.has(other):
					far.append(other)
		if map.field(id, "terrain", "") == "CITY" and BakedRooms.sky(map, id) == BakedRooms.OPEN:
			city.append(id)
			(secret if hides else plain).append(id)
			if range(4).any(func(side: int) -> bool: return map.layout.beside(id, side).any(planned)):
				owned.append(id)
			if HouseKitCrown.street_widths(id).y > 0.0:
				lanes.append(id)
			elif map.layout.scale_of(id) < 1.0:
				small.append(id)
	var groups := {"secret": secret.slice(0, 12), "far": far.slice(0, 24), "owned": owned.slice(0, 24), "small": small, "lanes": lanes, "plain": plain.slice(0, 60)}
	for id: String in FIVE:
		var in_groups: Array = groups.keys().filter(func(name: String) -> bool: return (groups[name] as Array).has(id))
		print("PROBE %s room %s sampled %s rect %s scale %.3f lane %s" % [when, id, in_groups, map.layout.rect_of(id), MapLayout.room_scale(map.layout, id), HouseKitCrown.street_widths(id)])
	var sampled: Dictionary[String, bool] = {}
	for name: String in groups:
		for id: String in groups[name]:
			sampled[id] = true
	for id: String in city:
		for side: int in range(4):
			var face := HouseDoor.known_face(map, id, Grid.SIDES[side])
			var other := TypedRead.text(face, "far")
			if not map.layout.beside(id, side).has(other) or not RoomAttach.open_sky(map, other) or RoomAttach.unframed(map, id, side):
				continue
			var row := WayRecords.side_row(map, id, Grid.SIDES[side])
			print("PROBE %s way %s-%s side %d sampled %s %s %s/%s | %s | %s" % [when, id, other, side, sampled.has(id), row.get("kind"),
				TypedRead.dict(row, "frame").get("kind"), TypedRead.dict(row, "frame").get("piece"),
				end_of(map, overlay, id, side), end_of(map, overlay, other, (side + 2) % 4)])

func end_of(map: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> String:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	var search := RoomAttach.WallSearch.new(map, id)
	var lane := HouseKitCrown.street_widths(id)
	var walls := RoomAttach.wall_pieces(view.shell_facts.sides[side], search.rect, side)
	var site := RoomAttach.frontage(view, search)
	var raw := RoomAttach.way_opening(map, id, side, lane)
	var text := "walls %d houses %d meets %s open %s raw %s" % [walls.size(), search.houses[side].size(), search.meets_lane(side), RoomAttach.open_ground(view, map), raw]
	if not site.is_empty():
		var half: float = (site["entry_half_widths"] as Vector4)[side]
		text += " half %.3f at %.3f foot %.3f runs %s" % [half, on_map(map, id, side, (site["entry_centres"] as Vector4)[side]),
			(site["wall_feet"] as Vector4)[side], (site["wall_runs"] as PackedVector4Array)[side] if site["wall_runs"] is PackedVector4Array else site["wall_runs"][side]]
	view.free()
	return text
