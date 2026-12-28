# tier: map
extends "res://tests/room_materials_smoke.gd"

const FIVE: Array[String] = ["1699", "1616", "2463", "2432", "2478", "2479", "110637", "110562", "1685", "1686"]

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(argument.trim_prefix("--map="))
			BuildingIndex.new().configure(result.catalogue, HouseKitCrown.wall_plans(result.catalogue), SideKitDraw.site_facts)
			dump(result.catalogue, result.overlay)
	end_test(0)

func dump(map: MapCatalogue, overlay: MapOverlay) -> void:
	var chosen: Dictionary[String, bool] = {}
	var lanes: Array[String] = []
	for id: String in map.room_table.ids():
		if map.layout.room_table.has(id) and HouseKitCrown.street_widths(id).y > 0.0 and BakedRooms.sky(map, id) == BakedRooms.OPEN:
			lanes.append(id)
			chosen[id] = true
			for side: int in range(4):
				for other: String in map.layout.beside(id, side):
					if RoomAttach.open_sky(map, other):
						chosen[other] = true
	for id: String in lanes:
		var lane := HouseKitCrown.street_widths(id)
		for side: int in range(4):
			if side % 2 != int(lane.w):
				continue
			var face := HouseDoor.known_face(map, id, Grid.SIDES[side])
			var far := TypedRead.text(face, "far")
			if far.is_empty() or not StreetDressing.is_street(map, far):
				continue
			print("DUMP flank %s side %d far %s kind %s width %.2f drawn %.2f" % [id, side, far,
				TypedRead.text(WayRecords.side_row(map, id, Grid.SIDES[side]), "kind"), TypedRead.num(TypedRead.dict(face, "window"), "width"),
				TypedRead.num(TypedRead.dict(StreetDressing.way_on(map, id, side), "window"), "width")])
	for id: String in chosen:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		if RoomAttach.open_ground(view, map):
			var site := RoomAttach.frontage(view, RoomAttach.WallSearch.new(map, id))
			var runs := RoomAttach.paved(map, id)
			for side: int in range(4):
				var half := 0.0
				var centre := 0.0
				var foot := 0.0
				if not site.is_empty():
					half = (site["entry_half_widths"] as Vector4)[side]
					centre = (site["entry_centres"] as Vector4)[side]
					foot = (site["wall_feet"] as Vector4)[side]
				print("DUMP side %s %d half %.3f at %.3f foot %.3f paving %s" % [id, side, half, centre, foot, runs[side]])
		view.free()
