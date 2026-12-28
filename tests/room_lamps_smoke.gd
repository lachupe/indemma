# tier: map
# world: readonly
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const LAMPS_LIT_MOST: int = 24
const TINTS: Dictionary = {"golden": "c8a868", "green": "93aa80", "red": "bd7c62", "silver": "b9bdc0", "white": "d9d7cf",
	"blue": "8f9db0", "grey": "a9a9a5", "pale": "d2cec0"}

var failed: bool = false

func _initialize() -> void: call_deferred("run")

static func luminance(colour: Color) -> float:
	return colour.r * 0.2126 + colour.g * 0.7152 + colour.b * 0.0722

static func chroma(colour: Color) -> Vector3:
	var l: float = maxf(luminance(colour), 0.001)
	return Vector3(colour.r / l, colour.g / l, colour.b / l)

func lamp_settings(sky: String, lamp: Variant) -> Dictionary:
	return RoomLamps.settings(sky, lamp, MapRoomView.LAMPS.get(sky, {}), MapRoomView.LAMP_HEIGHT, MapRoomView.LAMP_RANGE)

func run() -> void:
	var map_path: String = MapSource.require()
	check(not map_path.is_empty(), "A map is given")
	if map_path.is_empty():
		end_test(1)
		return
	var kinds: Array = RoomLamps.KINDS.keys()
	kinds.sort()
	var schema_kinds: Array = Array(OverlaySchema.LAMP_KINDS).duplicate()
	schema_kinds.sort()
	var green: Dictionary = {"kind": "lamp", "tint": "#7fd873", "night": true}
	var night_light := OmniLight3D.new()
	RoomLamps.mark(night_light, lamp_settings(SkyRule.OPEN, green))
	check(OverlaySchema.valid_value("lamp", green) and not OverlaySchema.valid_value("lamp", {"kind": "lamp", "tint": "green"})
			and (lamp_settings(SkyRule.OPEN, green)["color"] as Color).is_equal_approx(Color.html("#7fd873"))
			and bool(night_light.get_meta("night_only", false)), "A lamp may have its own colour and burn at night only")
	night_light.free()
	var fire: Dictionary = {"prop": "campfire:brazier"}
	var torch: Dictionary = {"prop": "torch"}
	check(RoomLamps.from_props([fire]).get("kind") == "campfire", "A room lit by its own hand-placed fire hangs a fire's lamp")
	check(RoomLamps.from_props([fire, torch]).get("kind") == "wall_torches"
			and RoomLamps.from_props([torch, fire]).get("kind") == "wall_torches", "Torches along the walls light the room over its fire")
	check(RoomLamps.from_props([{"prop": "war_drum"}]).is_empty(), "A prop that does not burn gives no lamp")
	check(RoomLamps.from_props([{"prop": "hearth", "state": "out"}, {"prop": "campfire", "state": "out"}]).is_empty(),
			"A fire that is out gives its room no lamp")
	var great: Dictionary = {"kind": "great_fire"}
	var great_lit: Dictionary = lamp_settings(SkyRule.OPEN, great)
	check(OverlaySchema.valid_value("lamp", great) and bool(great_lit["whole_place"])
			and float(great_lit["range"]) > RoomLamps.reach(great_lit["position"]), "A hall's great fire lights past its room, wherever the character is")
	check(kinds == schema_kinds, "RoomLamps draws every kind the schema allows: %s vs %s" % [kinds, schema_kinds])
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		end_test(1)
		return
	var map: MapCatalogue = laid.catalogue
	var overlay: MapOverlay = laid.overlay
	var plain_layers: Array[String] = []
	for path: String in MapOverlay.DEFAULTS:
		if path != OverlaySchema.READINGS_LIGHT_LAYER:
			plain_layers.append(path)
	var plain: MapOverlay = RoomLook.adopt(MapOverlay.new())
	check(OverlayMerge.load_files(plain, plain_layers, map), "The overlay without the readings' light loads: " + plain.error)

	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string(OverlaySchema.READINGS_LIGHT_LAYER))
	check(layer is Dictionary and (layer as Dictionary).get("rooms") is Dictionary, "The readings' light layer reads")
	var said: Dictionary = {}
	for key: String in (layer as Dictionary)["rooms"]:
		var entry: Dictionary = layer["rooms"][key]
		if entry.has("lamp"):
			var id: String = SpaceIds.bound_key(key, map)
			if key.begins_with(OverlayKeys.SERVER_PREFIX):
				id = MapLayout.resolve_key(map.layout, key)
			if not map.room_table.has(id):
				id = ""
			check(not id.is_empty(), "The layer's lamp room %s is in the map" % key)
			if not id.is_empty():
				said[id] = entry["lamp"]

	var lamp_rooms: Array[String] = []
	var by_kind: Dictionary = {}
	var dark_lamps: int = 0
	var tinted: int = 0
	var by_tint: Dictionary = {}
	var tint_pattern := RegEx.create_from_string("a (\\w+) tint")
	var dark_sky_kept: int = 0
	var dark_lit: Array[String] = []
	var dark_unlit: Array[String] = []
	var problems: Array[String] = []
	var samples: Dictionary = {}
	for id: String in map.room_table.ids():
		var patch: Dictionary = overlay.resolve(map, id)
		var before: Dictionary = plain.resolve(map, id)
		var sky: String = SkyRule.on(map, overlay).sky(id)
		var dark: bool = map.field(id, "light") == "DARK"
		var lamp: Variant = patch.get("lamp")
		if not before.has("lamp") and (lamp != null) != said.has(id):
			problems.append("%s: lamp %s, the layer %s" % [id, lamp, said.get(id)])
		var key: String = sky + ("+lamp" if lamp != null else "") + ("+dark" if dark else "")
		if dark:
			if SkyRule.on(map, plain).sky(id) != sky or float(patch.get("gloom", 0.0)) < float(before.get("gloom", 0.0)) - 0.0001:
				problems.append("%s: a DARK room's sky or gloom moved by the light layer" % id)
			else:
				dark_sky_kept += 1
			if sky == SkyRule.UNDERGROUND:
				if lamp != null and dark_lit.size() < 3:
					dark_lit.append(id)
				elif lamp == null and dark_unlit.size() < 3:
					dark_unlit.append(id)
		if (samples.get(key, []) as Array).size() < 3:
			samples[key] = (samples.get(key, []) as Array) + [id]
		var colour: Color = Palette.for_room(patch)[0]
		var colour_before: Color = Palette.for_room(before)[0]
		var saturation: float = float(Palette.for_room(patch)[1])
		var saturation_before: float = float(Palette.for_room(before)[1])
		if not colour.is_equal_approx(colour_before):
			tinted += 1
			if luminance(colour) < luminance(colour_before) - 0.003:
				problems.append("%s: a palette darker than the region's (%s < %s)" % [id, colour.to_html(false),
						colour_before.to_html(false)])
			var found: RegExMatch = tint_pattern.search(str(patch.get("note", "")))
			if found != null and TINTS.has(found.get_string(1)):
				var family: String = found.get_string(1)
				by_tint[family] = int(by_tint.get(family, 0)) + 1
				var target: Vector3 = chroma(Color(str(TINTS[family])))
				if chroma(colour).distance_to(target) > chroma(colour_before).distance_to(target) + 0.01:
					problems.append("%s: a %s tint that does not move the palette toward it (%s from %s)" % [id, family,
							colour.to_html(false), colour_before.to_html(false)])
		if not is_equal_approx(saturation, saturation_before):
			if saturation > saturation_before + 0.0001 or saturation < 0.12 - 0.0001 or saturation > 0.22 + 0.0001:
				problems.append("%s: saturation %.3f against %.3f without the layer" % [id, saturation, saturation_before])
		if lamp != null:
			lamp_rooms.append(id)
			if not OverlaySchema.valid_value("lamp", lamp):
				problems.append("%s: not a valid lamp %s" % [id, lamp])
				continue
			var kind: String = str(lamp["kind"])
			by_kind[kind] = int(by_kind.get(kind, 0)) + 1
			if bool(lamp.get("dark", false)) != dark:
				problems.append("%s: DARK %s but the lamp's dark %s" % [id, dark, lamp.get("dark", false)])
			var now: Dictionary = lamp_settings(sky, lamp)
			var was: Dictionary = lamp_settings(sky, null)
			if dark:
				dark_lamps += 1
			if now.is_empty() or float(now["energy"]) <= 0.0:
				problems.append("%s: a lamp that hangs nothing" % id)
				continue
			if not was.is_empty() and float(now["energy"]) < float(was["energy"]) - 0.0001:
				problems.append("%s: the lamp weaker than the room's own (%.2f < %.2f)" % [id, now["energy"], was["energy"]])
			if not was.is_empty() and (not is_equal_approx(float(now["range"]), float(was["range"]))
					or now["position"] != was["position"]):
				problems.append("%s: a roofed room's lamp moved or shortened" % id)
			var at: Vector3 = now["position"]
			if bool(RoomLamps.KINDS[kind].get("past_neighbours", false)):
				var hall: Dictionary = RoomCeiling.hall_of(map, overlay, id)
				var box: Rect2 = hall.get("box", Rect2())
				if (hall.get("members", []) as Array).size() < 2 or float(now["range"]) > box.size.length() * 0.5 * Grid.SIZE:
					problems.append("%s: a lamp past its room's neighbours hangs in no hall as wide as its light" % id)
			elif float(now["range"]) > RoomLamps.reach(at) + 0.0001 and was.is_empty():
				problems.append("%s: the lamp reaches a diagonal neighbour's floor" % id)
	var unhung: Array = said.keys().filter(func(id: String) -> bool: return not id in lamp_rooms)
	check(unhung.is_empty(), "Every lamp of the layer is a room's: %d of %d unhung %s" % [unhung.size(), said.size(), unhung.slice(0, 5)])
	check(not lamp_rooms.is_empty(), "The readings light rooms: %d" % lamp_rooms.size())
	check(dark_lamps > 0 and tinted > 0, "The layer's DARK rooms are lit by their named lamps (%d), and rooms are tinted (%d)" % [dark_lamps, tinted])
	print("Tint families sampled: ", by_tint)
	check(dark_sky_kept > 0, "DARK rooms keep their sky and gloom under the light layer: %d" % dark_sky_kept)
	check(problems.is_empty(), "%d problems: %s" % [problems.size(), "; ".join(problems.slice(0, 12))])

	var lit: Dictionary = {}
	for id: String in map.room_table.ids():
		if not lamp_settings(SkyRule.on(map, overlay).sky(id), RoomLamps.source(overlay.resolve(map, id))).is_empty():
			lit[map.room_table.coordinate(id)] = int(lit.get(map.room_table.coordinate(id), 0)) + 1
	var cells: float = MapLighting.LAMP_FAR / Grid.SIZE
	var reach: int = ceili(cells)
	var most: int = 0
	var crowded: String = ""
	for id: String in lamp_rooms:
		var at: Vector3i = map.room_table.coordinate(id)
		var near: int = 0
		for dx: int in range(-reach, reach + 1):
			for dy: int in range(-reach, reach + 1):
				if Vector2(dx, dy).length() < cells:
					near += int(lit.get(at + Vector3i(dx, dy, 0), 0))
		if near > most:
			most = near
			crowded = id
	check(most <= LAMPS_LIT_MOST, "At most %d lamps within LAMP_FAR of a lamp room: %d (room %s)" % [LAMPS_LIT_MOST, most, crowded])

	var built: int = 0
	for key: String in samples:
		for id: String in samples[key]:
			var view := MapRoomView.new()
			root.add_child(view)
			view.build_map_room(map, overlay, id)
			await process_frame
			var lamps: Array[Node] = view.find_children("RoomLamp", "OmniLight3D", true, false)
			var wanted: Dictionary = lamp_settings(view.sky, RoomLamps.source(overlay.resolve(map, id)))
			check(lamps.size() == (0 if wanted.is_empty() else 1), "Room %s (%s) hangs %d lamps" % [id, key, lamps.size()])
			for node: Node in lamps:
				var lamp := node as OmniLight3D
				check(is_equal_approx(lamp.omni_range, float(wanted["range"]))
						and lamp.light_color.is_equal_approx(wanted["color"])
						and is_equal_approx(float(lamp.get_meta("energy")), float(wanted["energy"]))
						and is_equal_approx(lamp.position.x, (wanted["position"] as Vector3).x)
						and is_equal_approx(lamp.position.z, (wanted["position"] as Vector3).z)
						and not lamp.shadow_enabled and not lamp.visible,
						"Room %s's lamp is the one its settings give, out until MapLighting lights it" % id)
			built += 1
			view.queue_free()
	check(built >= 6, "Rooms of each sky built: %d (%s)" % [built, samples.keys()])

	check(dark_lit.size() == 3 and dark_unlit.size() == 3, "DARK rooms under rock with and without a lamp: %s, %s" % [dark_lit, dark_unlit])
	for id: String in dark_lit + dark_unlit:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		await process_frame
		var lamps: Array[Node] = view.find_children("RoomLamp", "OmniLight3D", true, false)
		var named: bool = id in dark_lit
		check(view.sky == SkyRule.UNDERGROUND, "DARK room %s stays under rock, no daylight (%s)" % [id, view.sky])
		check(lamps.size() == (1 if named else 0), "DARK room %s (%s) hangs %d lamps" % [id,
				"its words name a lamp" if named else "no named source", lamps.size()])
		if named and lamps.size() == 1:
			var kind: String = str(overlay.resolve(map, id)["lamp"]["kind"])
			check(is_equal_approx(float(lamps[0].get_meta("energy")), float(RoomLamps.KINDS[kind]["energy"]) * RoomLamps.UNDER_ROCK_ENERGY)
					and float(lamps[0].get_meta("energy")) > 0.0,
					"DARK room %s's %s lights it, kept low under rock" % [id, kind])
		view.queue_free()
	print("Room lamps smoke: %d lamp rows %s, %d DARK lit, %d tinted %s, at most %d lamps near one, %d built" % [
		lamp_rooms.size(), by_kind, dark_lamps, tinted, by_tint, most, built])
	print("Room lamps smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
