# tier: map
extends "res://tests/test_support.gd"

# The light a room's words name (TODO Y.5, second step): tools/readings_light.py's `lamp` and `palette` in
# data/overlays/readings_light.json, hung by MapRoomView.build_lamp() through RoomLamps. Over every room of the map
# with the shipped layers, and against the same layers without the readings' light layer:
#   - a room has a lamp from the readings exactly where the layer gives it one, and each is a valid lamp;
#   - the DARK flag stands: a lamp is written `dark` exactly in the rooms MMapper flags DARK; since Y.5's third step
#     such a room hangs its named lamp as any room does (the user: "if the description says lamp or lantern or
#     fireplace - add them, with light source"), and still has no daylight: the light layer leaves its sky and gloom
#     as they are without it. Built, a DARK room under rock with a lamp hangs it, one with no named source none;
#   - a tinted room's palette moves toward its tint's colour (the note's "a <family> tint") and is never darker;
#   - the light is never lower than without the readings: no lamp weaker, a roofed room's lamp still at the middle
#     with its full reach, no palette darker, no saturation raised or out of 0.12 to 0.22;
#   - the lamp budget: no lamp reaches a diagonal neighbour's floor, a room has one lamp at most, and no room has more
#     lamps within MapLighting.LAMP_FAR of it than the 24 lighting_smoke allows a town of shops;
#   - built rooms (a few of each sky, with and without a lamp) hang exactly the RoomLamp the settings say.
#
#   ./run.sh --headless --script tests/room_lamps_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const LAMPS_LIT_MOST: int = 24
## The muted colours tools/readings_light.py's TINTS nudges a palette toward (keep the two in step).
const TINTS: Dictionary = {"golden": "c8a868", "green": "93aa80", "red": "bd7c62", "silver": "b9bdc0", "white": "d9d7cf",
	"blue": "8f9db0", "grey": "a9a9a5", "pale": "d2cec0"}

var failed: bool = false

func _initialize() -> void: call_deferred("run")

static func luminance(colour: Color) -> float:
	return colour.r * 0.2126 + colour.g * 0.7152 + colour.b * 0.0722

## A colour's hue and saturation apart from its brightness: its channels over its luminance.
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
	check(kinds == schema_kinds, "RoomLamps draws every kind the schema allows: %s vs %s" % [kinds, schema_kinds])
	var map := MapCatalogue.new()
	check(map.load_map(map_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, MapOverlay.DEFAULTS, map), "The overlay loads: " + overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	var plain_layers: Array[String] = []
	for path: String in MapOverlay.DEFAULTS:
		if path != OverlaySchema.READINGS_LIGHT_LAYER:
			plain_layers.append(path)
	var plain := MapOverlay.new()
	check(OverlayIO.load_files(plain, plain_layers, map), "The overlay without the readings' light loads: " + plain.error)

	# What the layer itself says, by room.
	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string(OverlaySchema.READINGS_LIGHT_LAYER))
	check(layer is Dictionary and (layer as Dictionary).get("rooms") is Dictionary, "The readings' light layer reads")
	var said: Dictionary = {}
	for key: String in (layer as Dictionary)["rooms"]:
		var entry: Dictionary = layer["rooms"][key]
		if entry.has("lamp"):
			var id: String = SpaceIds.bound_key(key, map)
			if key.begins_with(OverlayKeys.SERVER_PREFIX):
				id = SpaceNesting.resolve_key(map.layout, key)
			if not map.rooms.has(id):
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
	for id: String in map.rooms:
		var patch: Dictionary = overlay.resolve(map, id)
		var before: Dictionary = plain.resolve(map, id)
		var sky: String = RoomSky.sky_of(map, overlay, id)
		var dark: bool = map.field(id, "light") == "DARK"
		var lamp: Variant = patch.get("lamp")
		# A hand layer's lamp wins over the readings' (MapOverlay's order): a room lit by a hand (the Chasm of Unqalome's glow,
		# 60220) is no problem; any other lamp is the layer's own.
		if not before.has("lamp") and (lamp != null) != said.has(id):
			problems.append("%s: lamp %s, the layer %s" % [id, lamp, said.get(id)])
		var key: String = sky + ("+lamp" if lamp != null else "") + ("+dark" if dark else "")
		if dark:
			# No daylight comes with the readings' light: the room's sky and gloom are what they are without the layer.
			if RoomSky.sky_of(map, plain, id) != sky or float(patch.get("gloom", 0.0)) < float(before.get("gloom", 0.0)) - 0.0001:
				problems.append("%s: a DARK room's sky or gloom moved by the light layer" % id)
			else:
				dark_sky_kept += 1
			if sky == RoomSky.UNDERGROUND:
				if lamp != null and dark_lit.size() < 3:
					dark_lit.append(id)
				elif lamp == null and dark_unlit.size() < 3:
					dark_unlit.append(id)
		if (samples.get(key, []) as Array).size() < 3:
			samples[key] = (samples.get(key, []) as Array) + [id]
		# Tints and lifts: never darker, the saturation not raised and within the regions' range.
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
				# Toward it, or already as near as 8-bit colour can say (a region's palette near the tint's own hue).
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
			if float(now["range"]) > RoomLamps.reach(at) + 0.0001 and was.is_empty():
				problems.append("%s: the lamp reaches a diagonal neighbour's floor" % id)
	var unhung: Array = said.keys().filter(func(id: String) -> bool: return not id in lamp_rooms)
	check(unhung.is_empty(), "Every lamp of the layer is a room's: %d of %d unhung %s" % [unhung.size(), said.size(), unhung.slice(0, 5)])
	check(lamp_rooms.size() > 200, "The readings light rooms: %d" % lamp_rooms.size())
	check(dark_lamps > 150 and tinted > 400, "The layer's DARK rooms are lit by their named lamps (%d), and rooms are tinted (%d)" % [dark_lamps, tinted])
	check(by_tint.size() == TINTS.size(), "Every tint family nudges some room: %s" % by_tint)
	check(dark_sky_kept > 1000, "DARK rooms keep their sky and gloom under the light layer: %d" % dark_sky_kept)
	check(problems.is_empty(), "%d problems: %s" % [problems.size(), "; ".join(problems.slice(0, 12))])

	# The budget across rooms: lamps (the readings' and the roofed rooms' own) within LAMP_FAR of a lamp room.
	var lit: Dictionary = {}
	for id: String in map.rooms:
		if not lamp_settings(RoomSky.sky_of(map, overlay, id), RoomLamps.source(overlay.resolve(map, id))).is_empty():
			lit[map.coordinate(id)] = int(lit.get(map.coordinate(id), 0)) + 1
	var cells: float = MapLighting.LAMP_FAR / Grid.SIZE
	var reach: int = ceili(cells)
	var most: int = 0
	var crowded: String = ""
	for id: String in lamp_rooms:
		var at: Vector3i = map.coordinate(id)
		var near: int = 0
		for dx: int in range(-reach, reach + 1):
			for dy: int in range(-reach, reach + 1):
				if Vector2(dx, dy).length() < cells:
					near += int(lit.get(at + Vector3i(dx, dy, 0), 0))
		if near > most:
			most = near
			crowded = id
	check(most <= LAMPS_LIT_MOST, "At most %d lamps within LAMP_FAR of a lamp room: %d (room %s)" % [LAMPS_LIT_MOST, most, crowded])

	# Built rooms hang what the settings say.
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

	# A DARK room under rock: with a named lamp it hangs that lamp and light, without one nothing; under rock either
	# way (no daylight: MapLighting lets none in there, and the lamp moves no room's sky).
	check(dark_lit.size() == 3 and dark_unlit.size() == 3, "DARK rooms under rock with and without a lamp: %s, %s" % [dark_lit, dark_unlit])
	for id: String in dark_lit + dark_unlit:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		await process_frame
		var lamps: Array[Node] = view.find_children("RoomLamp", "OmniLight3D", true, false)
		var named: bool = id in dark_lit
		check(view.sky == RoomSky.UNDERGROUND, "DARK room %s stays under rock, no daylight (%s)" % [id, view.sky])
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
