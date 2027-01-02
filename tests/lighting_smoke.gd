# tier: map
# world: readonly
extends "res://tests/test_support.gd"


var failed: bool = false


func room(id: String, terrain: String, description: String, sundeath: String, position: Array) -> Dictionary:
	return {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": [description], "sundeath": [sundeath]},
		"exits": {}}

func add_sky_rooms(catalogue: MapCatalogue) -> void:
	catalogue.index_room(room("1", "FIELD", "A meadow under the sky.", "SUNDEATH", [0, 0, 0]))
	catalogue.index_room(room("2", "CITY", "Houses line the street.", "SUNDEATH", [2, 0, 0]))
	catalogue.index_room(room("3", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [4, 0, 0]))
	catalogue.index_room(room("4", "TUNNEL", "A narrow way through the earth.", "NO_SUNDEATH", [6, 0, 0]))
	catalogue.index_room(room("5", "CITY", "This hall was hewn from the living rock.", "NO_SUNDEATH", [8, 0, 0]))
	catalogue.index_room(room("6", "INDOORS", "Smoke-blackened beams run along the low ceiling of the kitchen.", "NO_SUNDEATH", [10, 0, 0]))
	catalogue.index_room(room("7", "CITY", "A vaulted ceiling arches over the guild's hall.", "SUNDEATH", [12, 0, 0]))
	catalogue.index_room(room("8", "INDOORS", "This chamber was carved into the rock of the hill.", "NO_SUNDEATH", [14, 0, 0]))
	catalogue.index_room(room("9", "FIELD", "A meadow under the sky.", "SUNDEATH", [16, 0, 0]))
	catalogue.index_room(room("10", "FIELD", "A meadow under the sky.", "SUNDEATH", [18, 0, 0]))
	catalogue.index_room(room("11", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [20, 0, 0]))
	catalogue.index_room(room("12", "HILLS", "A grassy hill.", "SUNDEATH", [22, 0, 1]))
	catalogue.index_room(linked("20", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [40, 0, 0], {"east": "21"}))
	catalogue.index_room(linked("21", "FIELD", "A meadow under the sky.", "SUNDEATH", [41, 0, 0], {"west": "20"}))
	catalogue.index_room(linked("22", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [60, 0, 0], {"east": "23"}))
	catalogue.index_room(linked("23", "FIELD", "A meadow under the sky.", "SUNDEATH", [61, 0, 0], {"west": "22"}))
	catalogue.index_room(linked("24", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [80, 0, 0], {"east": "25"}, ["east"]))
	catalogue.index_room(linked("25", "FIELD", "A meadow under the sky.", "SUNDEATH", [81, 0, 0], {"west": "24"}, ["west"]))
	catalogue.index_room(linked("34", "CAVERN", "A cave.", "", [0, 60, 0], {"east": "35"}, ["east"]))
	catalogue.index_room(linked("35", "CAVERN", "A cave.", "", [1, 60, 0], {"west": "34", "east": "36"}, ["west"]))
	catalogue.index_room(linked("36", "FIELD", "Grass.", "", [2, 60, 0], {"west": "35"}))
	catalogue.index_room(linked("61", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [90, 0, 0], {"east": "62"}, ["east"]))
	catalogue.index_room(linked("62", "FIELD", "A meadow under the sky.", "SUNDEATH", [91, 0, 0], {"west": "61"}, ["west"]))
	catalogue.index_room(room("63", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [100, 0, 0]))
	var black: Dictionary = room("64", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [104, 0, 0])
	black["fields"]["light"] = ["DARK"]
	catalogue.index_room(black)
	catalogue.index_room(room("65", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [108, 0, 0]))


func add_lamp_town(catalogue: MapCatalogue) -> Array[String]:
	var shops: Array[String] = []
	for x: int in range(-5, 6):
		for z: int in range(-5, 6):
			var id: String = str(100 + shops.size())
			catalogue.index_room(room(id, "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [x, -20 - z, 0]))
			shops.append(id)
	return shops


func run() -> void:
	var catalogue := MapCatalogue.new()
	add_sky_rooms(catalogue)
	add_mouth_rooms(catalogue)
	var shops: Array[String] = add_lamp_town(catalogue)
	var overlay := MapOverlay.new()
	overlay.set_room_entry("9", {"sky": "underground"})
	overlay.set_room_entry("10", {"gloom": 0.85})
	overlay.set_room_entry("11", {"gloom": 0.85})
	overlay.set_room_entry("23", {"gloom": 0.55})
	overlay.set_room_entry("25", {"gloom": 0.7})
	overlay.set_room_entry("61", {"daylight": true})
	overlay.set_room_entry("63", {"roof_state": "gone"})
	overlay.set_room_entry("64", {"roof_state": "gone"})
	overlay.set_room_entry("65", {"roof_state": "holed", "daylight": false})
	bake_made_up(catalogue, overlay)
	if failed:
		end_test(1)
		return

	check(BakedRooms.sky(catalogue, "1") == BakedRooms.OPEN, "A field is open sky")
	check(BakedRooms.sky(catalogue, "2") == BakedRooms.OPEN, "A street is open sky")
	check(BakedRooms.sky(catalogue, "3") == BakedRooms.ROOFED, "A shop is under a roof")
	check(BakedRooms.sky(catalogue, "4") == BakedRooms.UNDERGROUND, "A tunnel is under rock")
	check(BakedRooms.sky(catalogue, "5") == BakedRooms.UNDERGROUND, "A hewn city hall is under rock")
	check(BakedRooms.sky(catalogue, "6") == BakedRooms.ROOFED, "A kitchen with a ceiling is under a roof, not rock")
	check(BakedRooms.sky(catalogue, "7") == BakedRooms.OPEN, "A vaulted city hall the map flags SUNDEATH is open sky")
	check(BakedRooms.sky(catalogue, "8") == BakedRooms.UNDERGROUND, "A chamber carved into the rock is under rock")
	check(BakedRooms.flag(catalogue, "7", "roofed_city"), "and still counts as inside for the house fronts")

	check(OverlaySchema.patch_error({"sky": "underground"}).is_empty(), "sky is an overlay field")
	check(not OverlaySchema.patch_error({"sky": "cellar"}).is_empty(), "An unknown sky is rejected")
	check(BakedRooms.sky(catalogue, "9") == BakedRooms.UNDERGROUND, "An authored sky wins")

	GraphicsSettings.set_live_atmosphere("classic")
	var lighting := MapLighting.new()
	root.add_child(lighting)
	await process_frame

	lighting.enter(catalogue, overlay, "4", true)
	check(lighting.sky == BakedRooms.UNDERGROUND, "Relocation enters the room's sky")
	refused_house_checks(catalogue, overlay, lighting)
	check(is_zero_approx(lighting.sun.light_energy) and lighting.sun.shadow_caster_mask == 0, "No sun underground, and no shadow pass for it")
	check(lighting.darkness() == 1.0, "The distant map goes out underground")
	check(lighting.lantern.visible and is_equal_approx(lighting.lantern.light_energy, CaveLight.LANTERN),
		"The carried light underground burns at the cave's strength: %.2f" % lighting.lantern.light_energy)
	check(lighting.lantern.omni_attenuation < MapLighting.LANTERN_FALLOFF_OPEN,
		"and it falls off gently under rock: %.2f" % lighting.lantern.omni_attenuation)
	var under_ambient: float = lighting.environment.ambient_light_energy
	check(under_ambient >= 0.35 and under_ambient < float(MapLighting.SKIES[BakedRooms.OPEN]["ambient"]),
		"Underground the room is lit by a readable fill, darker than outside: %.2f" % under_ambient)
	check(lighting.environment.fog_density <= 0.008, "and the rock's haze is thin enough to read through")
	check(lighting.environment.fog_enabled and lighting.environment.fog_density > 0.0, "Fog closes in underground")

	var cellar_sun: float = lighting.sun.light_energy
	var cellar_ambient: float = lighting.environment.ambient_light_energy
	var cellar_lantern: float = lighting.lantern.light_energy
	var cellar_darkness: float = lighting.darkness()
	var cellar_haze: float = lighting.environment.fog_density * maxf(lighting.eye_distance, MapLighting.FOG_EYE)
	for zoom: float in [61.0, MapLighting.NEAR_ZOOM, MapLighting.FAR_ZOOM * 2.0]:
		lighting.frame(zoom)
		lighting.advance(0.0)
		check(is_equal_approx(lighting.sun.light_energy, cellar_sun) and is_equal_approx(lighting.environment.ambient_light_energy, cellar_ambient)
			and is_equal_approx(lighting.lantern.light_energy, cellar_lantern) and is_equal_approx(lighting.darkness(), cellar_darkness),
			"Zoomed out to %.0f, the light under rock is as it was: sun %.2f, fill %.2f, lantern %.2f, darkness %.2f" % [zoom,
				lighting.sun.light_energy, lighting.environment.ambient_light_energy, lighting.lantern.light_energy, lighting.darkness()])
		check(cellar_haze > 0.0 and absf(lighting.environment.fog_density * lighting.eye_distance - cellar_haze) < 0.002,
			"and the rock's haze is as thick at what the camera looks at: %.4f against %.4f" % [
				lighting.environment.fog_density * lighting.eye_distance, cellar_haze])
	check(lighting.closeness() == 0.0 and lighting.weather_presence() == 0.0, "Far out, only what legibility needs eases off")
	check(is_equal_approx(MapLighting.darkness_reach(21.0), MapLighting.DARK_REACH)
		and is_equal_approx(MapLighting.darkness_reach(68.6), MapLighting.DARK_REACH)
		and MapLighting.darkness_reach(MapLighting.FAR_ZOOM * 2.0) > MapLighting.DARK_REACH * 4.0,
		"The distant map's readable reach is the same at every play zoom and widens only to read the map")
	var eyes_drawn: float = MapWindow.EYES_REACH_INSIDE * Grid.SIZE
	check(MapLighting.darkness_reach(21.0, eyes_drawn) == eyes_drawn * MapLighting.DARK_REACH_PAST,
		"Through the eyes the distant map goes out within DARK_REACH_PAST of the rooms drawn: %.0f units"
			% MapLighting.darkness_reach(21.0, eyes_drawn))
	check(is_equal_approx(MapLighting.darkness_reach(21.0, MapLighting.DARK_REACH * 4.0), MapLighting.DARK_REACH),
		"Where the rooms are drawn further than DARK_REACH the reach is unchanged")
	check(MapLighting.darkness_reach(MapLighting.FAR_ZOOM * 2.0, eyes_drawn) > MapLighting.DARK_REACH * 4.0,
		"Reading the map keeps the whole plan whatever is drawn")
	lighting.frame(20.0)
	lighting.advance(0.0)
	check(lighting.closeness() == 1.0 and is_zero_approx(lighting.sun.light_energy), "Zooming back in changes nothing either")

	lighting.enter(catalogue, overlay, "1")
	lighting.advance(0.016)
	check(lighting.sun.light_energy > 0.0, "Stepping out starts the sun returning")
	check(lighting.sun.light_energy < float(MapLighting.SKIES[BakedRooms.OPEN]["sun"]) * RenderPath.sun_gain() * 0.5,
		"One frame does not finish the change")
	for frame: int in range(240):
		lighting.advance(0.016)
	check(absf(lighting.sun.light_energy - float(MapLighting.SKIES[BakedRooms.OPEN]["sun"]) * RenderPath.sun_gain()) < 0.01,
		"The light arrives at the room's sky")
	check(lighting.darkness() < 0.01 and is_zero_approx(lighting.environment.fog_density), "Above ground the map is clear")

	lighting.carry(Vector3(10.0, 0.0, -4.0))
	check(lighting.lantern.position == Vector3(10.0, 2.0, -4.0), "The carried light hangs above the character")

	for id: String in ["1", "3", "4"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.transform = RectIndex.room_transform(catalogue.layout, id)
		view.build_map_room(catalogue, overlay, id)
		await process_frame
		var lamps: Array[Node] = view.find_children("RoomLamp", "OmniLight3D", true, false)
		check(lamps.size() == (1 if id == "3" else 0), "Room %s lamp count" % id)
		for lamp: Node in lamps:
			check(not (lamp as OmniLight3D).shadow_enabled, "Room lamps cast no shadow")
		view.queue_free()

	await lamp_checks(lighting, catalogue, overlay, shops)
	night_light_checks(lighting, catalogue, overlay)
	steady_checks(lighting, catalogue, overlay)
	await mouth_checks(lighting, catalogue, overlay)
	enclosure_checks()
	pocket_checks()
	water_checks()
	dark_sight_checks(lighting, catalogue, overlay)
	gloom_checks(lighting, catalogue, overlay)
	house_walk_checks(lighting, catalogue, overlay)
	unfound_way_checks(lighting, catalogue, overlay)
	backdrop_checks(lighting, catalogue, overlay)
	await shadow_checks(lighting, catalogue, overlay)
	await atmosphere_checks(lighting, catalogue, overlay)

	var horizon := MapHorizon.new()
	horizon.set_darkness(0.75, Vector3(3.0, 0.0, 5.0), 200.0)
	check(horizon.material.get_shader_parameter("darkness") == 0.75, "Horizon takes its darkness")
	check(horizon.material.get_shader_parameter("focus") == Vector2(3.0, 5.0), "Horizon darkens from the character")
	check(float(horizon.material.get_shader_parameter("reach")) == 200.0, "Horizon reach follows the zoom")
	horizon.set_darkness(1.0, Vector3.ZERO, MapLighting.darkness_reach(21.0, eyes_drawn))
	check(float(horizon.material.get_shader_parameter("reach")) == eyes_drawn * MapLighting.DARK_REACH_PAST,
		"Horizon draws the shorter reach the eyes ask for")
	horizon.free()

	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
		if loaded.error.is_empty():
			world_sky_checks(loaded.catalogue, loaded.overlay)
			await world_floor_checks(loaded.catalogue, loaded.overlay)

	print("Lighting smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func linked(id: String, terrain: String, description: String, sundeath: String, position: Array,
		ways: Dictionary, hidden: Array = []) -> Dictionary:
	var entry: Dictionary = room(id, terrain, description, sundeath, position)
	for direction: String in ways:
		entry["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [ways[direction]]}
		if direction in hidden:
			entry["exits"][direction].merge({"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "door"}, true)
	return entry

func baked_sky_fixture(source: MapCatalogue, overrides: Dictionary = {}) -> MapCatalogue:
	var catalogue: MapCatalogue = source.sibling()
	catalogue.bake_folder = source.bake_folder
	var overlay := MapOverlay.new()
	for id: String in overrides:
		overlay.set_room_entry(id, overrides[id])
	check_eq(BakedFixture.layout(catalogue, overlay), "", "The sky fixture's layout and room rows are baked")
	return catalogue

func lamp_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay, shops: Array[String]) -> void:
	var diagonal: float = sqrt(2.0 * pow(Grid.SIZE / 2.0, 2.0) + pow(MapRoomView.LAMP_HEIGHT, 2.0))
	check(MapRoomView.LAMP_RANGE < diagonal, "A room lamp does not reach the diagonal neighbours' floors")
	var town := Node3D.new()
	root.add_child(town)
	var lamps: Array[OmniLight3D] = []
	for id: String in shops:
		var view := MapRoomView.new()
		town.add_child(view)
		view.transform = RectIndex.room_transform(catalogue.layout, id)
		view.build_map_room(catalogue, overlay, id)
		for lamp: Node in view.find_children("RoomLamp", "OmniLight3D", true, false):
			lamps.append(lamp as OmniLight3D)
			check(not (lamp as OmniLight3D).visible, "A lamp is out when its room is built")
	check(lamps.size() == shops.size(), "Every shop has its lamp")
	var centre: Vector3 = RectIndex.room_transform(catalogue.layout, shops[floori(shops.size() * 0.5)]).origin
	lighting.frame(20.0)
	lighting.carry(centre)
	lighting.snap(BakedRooms.ROOFED)
	var lit: int = 0
	for lamp: OmniLight3D in lamps:
		if lamp.visible: lit += 1
	check(lit > 0 and lit <= 24, "Only the lamps near the character are lit: %d" % lit)
	var before: Dictionary = {}
	for lamp: OmniLight3D in lamps: before[lamp] = lamp.light_energy
	var jumps: int = 0
	var switched: int = 0
	var most: int = 0
	for frame: int in range(180):
		lighting.carry(centre + Vector3.RIGHT * (minf(frame, 150) / 150.0 * 3.0 * Grid.SIZE))
		lighting.advance(0.016)
		var count: int = 0
		for lamp: OmniLight3D in lamps:
			var was: float = float(before[lamp])
			if absf(lamp.light_energy - was) > 0.1: jumps += 1
			if (lamp.visible != (was > 0.01)) and maxf(lamp.light_energy, was) > 0.03: switched += 1
			if lamp.visible: count += 1
			before[lamp] = lamp.light_energy
		most = maxi(most, count)
	check(jumps == 0, "No lamp jumps in strength from one frame to the next: %d" % jumps)
	check(switched == 0, "No lamp is shown or hidden while it gives light: %d" % switched)
	check(most <= 24, "At most %d lamps lit on the walk, under the renderer's 32" % most)
	var near_lit: int = 0
	for lamp: OmniLight3D in lamps:
		if lamp.visible: near_lit += 1
	lighting.frame(MapLighting.FAR_ZOOM * 2.0)
	lighting.advance(1.0)
	lit = 0
	for lamp: OmniLight3D in lamps:
		if lamp.visible: lit += 1
	check(lit == near_lit and lit > 0, "Zoomed out, the same room lamps are lit: %d of %d" % [lit, near_lit])
	lighting.frame(20.0)
	town.queue_free()
	await process_frame
	lighting.enter(catalogue, overlay, "4", true)
	var ambient: float = lighting.environment.ambient_light_energy
	var lantern: float = lighting.lantern.light_energy
	lighting.enter(catalogue, overlay, "5")
	var steady: bool = true
	for frame: int in range(60):
		lighting.carry(Vector3(frame * 0.27, 0.0, 0.0))
		lighting.advance(0.016)
		steady = steady and lighting.lantern.visible and absf(lighting.environment.ambient_light_energy - ambient) < 0.001 \
			and absf(lighting.lantern.light_energy - lantern) < 0.001
	check(steady, "A step between two rooms under rock leaves the light as it was")

func night_light_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	lighting.enter(catalogue, overlay, "1", true)
	lighting.carry(Vector3.ZERO)
	var lamps: Array[OmniLight3D] = [OmniLight3D.new(), OmniLight3D.new()]
	for lamp: OmniLight3D in lamps:
		RoomLamps.mark(lamp, RoomLamps.settings(BakedRooms.OPEN, {"kind": "lamp", "night": lamp == lamps[0]}, {}, MapRoomView.LAMP_HEIGHT, MapRoomView.LAMP_RANGE))
		lamp.add_to_group(RenderLayers.LAMP_GROUP)
		root.add_child(lamp)
	var held_clock: WorldClock = lighting.clock
	var held_hours: Dictionary = lighting.hours.duplicate()
	lighting.clock = WorldClock.new()
	lighting.clock.set_preview(12.5, 0.0)
	lighting.hours["daylight"] = 1.0
	lighting.snap(BakedRooms.OPEN)
	lighting.apply_lamps(1.0)
	check(not lamps[0].visible and is_zero_approx(lamps[0].light_energy) and lamps[1].visible, "A night light is dark by day, where another lamp burns")
	lighting.hours["daylight"] = 0.0
	lighting.hours["moon"] = 0.0
	lighting.snap(BakedRooms.OPEN)
	lighting.apply_lamps(1.0)
	check(lamps[0].visible and lighting.night_glow() > 0.98 and is_equal_approx(lamps[0].light_energy, lamps[1].light_energy * lighting.night_glow()),
		"and at night it burns as any other")
	lighting.carry(Vector3.RIGHT * (MapLighting.LAMP_FAR + 1.0))
	lighting.apply_lamps(1.0)
	check(not lamps[0].visible and not lamps[1].visible, "Walked out of reach, both lamps go out")
	lamps[1].set_meta("whole_place", true)
	lighting.apply_lamps(1.0)
	check(not lamps[0].visible and lamps[1].visible, "and one that lights its whole place burns from any distance")
	lighting.carry(Vector3.ZERO)
	lighting.apply_lamps(1.0)
	check(lamps[0].visible and lamps[1].visible, "Back beside them, a lamp that was out burns again")
	lighting.clock = held_clock
	lighting.hours = held_hours
	lighting.snap(BakedRooms.OPEN)
	lamps[0].free()
	lamps[1].free()

func steady_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	lighting.frame(20.0)
	lighting.carry(Vector3.ZERO)
	lighting.enter(catalogue, overlay, "1", true)
	for frame: int in range(900):
		lighting.advance(1.0 / 60.0)
	var count: int = lighting.applied
	var drift: Vector2 = lighting.dome.values["cloud_offset"]
	for frame: int in range(60):
		lighting.advance(1.0 / 60.0)
	check(lighting.applied - count <= 2, "A steady light is not applied every frame: %d of 60" % (lighting.applied - count))
	check(lighting.dome.values["cloud_offset"] != drift
		and lighting.dome.material.get_shader_parameter("cloud_offset") == lighting.dome.values["cloud_offset"],
		"and the dome's clouds drift on meanwhile")
	var sun: float = lighting.sun.light_energy
	var ambient: float = lighting.environment.ambient_light_energy
	var fog: float = lighting.environment.fog_density
	var background: Color = lighting.environment.background_color
	lighting.apply()
	check(lighting.sun.light_energy == sun and lighting.environment.ambient_light_energy == ambient
		and lighting.environment.fog_density == fog and lighting.environment.background_color.is_equal_approx(background),
		"what the steady frames left is what a full apply gives")
	count = lighting.applied
	lighting.frame(MapLighting.FAR_ZOOM)
	lighting.advance(1.0 / 60.0)
	check(lighting.applied == count and lighting.sun.light_energy == sun and lighting.environment.ambient_light_energy == ambient,
		"a change of zoom under the open sky changes nothing to apply")
	lighting.frame(20.0)
	lighting.advance(1.0 / 60.0)
	count = lighting.applied
	lighting.flash = 1.0
	lighting.advance(1.0 / 60.0)
	check(lighting.applied == count + 1 and lighting.sun.light_color != MapLighting.SKIES[BakedRooms.OPEN]["sun_color"],
		"and so is a flash")
	lighting.flash = 0.0
	count = lighting.applied
	lighting.enter(catalogue, overlay, "3")
	for frame: int in range(10):
		lighting.advance(1.0 / 60.0)
	check(lighting.applied == count + 10, "a step's easing is applied every frame: %d of 10" % (lighting.applied - count))

func refused_house_checks(catalogue: MapCatalogue, overlay: MapOverlay, lighting: MapLighting) -> void:
	var held: Dictionary = catalogue.layout.buildings
	for refused: bool in [false, true]:
		catalogue.layout.buildings = {"keys": {"3": "3"}, "clusters": {"3": {"rooms": ["3"], "roof": {"unwalled": refused}}}}
		var wanted: String = BakedRooms.OPEN if refused else BakedRooms.ROOFED
		lighting.enter(catalogue, overlay, "3", true)
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, "3")
		check(lighting.sky == wanted and view.ceiled != refused and BuildingIndex.unwalled(catalogue, "3") == refused,
			"A house with no walls (%s) is lit, ceiled and lidded by one answer: %s" % [refused, lighting.sky])
		view.free()
	catalogue.derived_set(BuildingIndex.PLANS, &"current", {"owners": {"3": "3"}})
	check(not BuildingIndex.unwalled(catalogue, "3") and BuildingIndex.sky_over(catalogue, "3") == BakedRooms.ROOFED,
		"A house of the kit walls the room its model was refused for")
	catalogue.derived_drop(BuildingIndex.PLANS)
	catalogue.layout.buildings = held
	lighting.enter(catalogue, overlay, "4", true)

func enclosure_checks() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(linked("40", "TUNNEL", "A narrow way.", "", [0, 0, 0], {"east": "41"}))
	catalogue.index_room(linked("41", "CITY", "Busy Dwarves do the work which keeps this city alive.", "", [1, 0, 0], {"west": "40", "east": "42"}))
	catalogue.index_room(linked("42", "CITY", "This hall was hewn from the living rock.", "", [2, 0, 0], {"west": "41", "east": "43"}))
	catalogue.index_room(linked("43", "CITY", "A tavern full of pipe smoke.", "", [3, 0, 0], {"west": "42", "east": "44", "north": "46"}))
	catalogue.index_room(linked("44", "CITY", "The passage goes on.", "", [4, 0, 0], {"west": "43", "east": "45"}))
	catalogue.index_room(linked("45", "TUNNEL", "A narrow way.", "", [5, 0, 0], {"west": "44"}))
	catalogue.index_room(linked("46", "TUNNEL", "A narrow way.", "", [3, 1, 0], {"south": "43"}))
	catalogue.index_room(linked("47", "CITY", "A courtyard.", "SUNDEATH", [0, 2, 0], {"west": "48", "east": "49"}))
	catalogue.index_room(linked("48", "CITY", "A hall hewn from the living rock.", "", [-1, 2, 0], {"east": "47"}))
	catalogue.index_room(linked("49", "CITY", "A hall hewn from the living rock.", "", [1, 2, 0], {"west": "47"}))
	catalogue.index_room(linked("50", "CITY", "A market square.", "", [0, 4, 0], {"west": "51", "east": "52", "north": "53", "south": "54"}))
	catalogue.index_room(linked("51", "CITY", "A hall hewn from the living rock.", "", [-1, 4, 0], {"east": "50"}))
	catalogue.index_room(linked("52", "CITY", "A hall hewn from the living rock.", "", [1, 4, 0], {"west": "50"}))
	catalogue.index_room(linked("53", "FIELD", "Grass.", "", [0, 5, 0], {"south": "50"}))
	catalogue.index_room(linked("54", "FIELD", "Grass.", "", [0, 3, 0], {"north": "50"}))
	var laid: MapCatalogue = baked_sky_fixture(catalogue)
	check(BakedRooms.sky(laid, "41") == BakedRooms.UNDERGROUND, "A city room between a tunnel and a hewn hall is under rock")
	check(BakedRooms.sky(laid, "43") == BakedRooms.UNDERGROUND, "A tavern off a hewn passage is under rock")
	check(BakedRooms.sky(laid, "44") == BakedRooms.UNDERGROUND, "and so is the next stretch, one room further")
	check(BakedRooms.sky(laid, "47") == BakedRooms.OPEN, "The sun reaches the courtyard whatever is beside it")
	check(BakedRooms.sky(laid, "50") in [BakedRooms.OPEN, BakedRooms.ROOFED],
		"A market with as much open ground beside it as rock stays out of the rock")
	var stated: MapCatalogue = baked_sky_fixture(catalogue, {"43": {"sky": "roofed"}})
	check(BakedRooms.sky(stated, "43") == BakedRooms.ROOFED, "An authored sky still wins")

func pocket_checks() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(linked("60", "CITY", "This hall was hewn from the living rock.", "NO_SUNDEATH", [0, 0, 0], {"east": "61"}))
	catalogue.index_room(linked("61", "CITY", "Wool is carded and spun here.", "", [1, 0, 0], {"west": "60", "east": "62", "north": "63"}))
	catalogue.index_room(linked("62", "CITY", "Looms stand along the walls.", "", [2, 0, 0], {"west": "61"}))
	catalogue.index_room(linked("63", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [1, 1, 0], {"south": "61"}))
	catalogue.index_room(linked("64", "TUNNEL", "A narrow way.", "", [0, 4, 0], {"east": "65"}))
	catalogue.index_room(linked("65", "CITY", "A yard.", "", [1, 4, 0], {"west": "64", "east": "66"}))
	catalogue.index_room(linked("66", "FIELD", "Grass.", "", [2, 4, 0], {"west": "65"}))
	catalogue.index_room(linked("67", "TUNNEL", "A narrow way.", "", [0, 8, 0], {"east": "71"}))
	for step: int in range(1, 8):
		var id: int = 70 + step
		var ways: Dictionary = {"west": "67" if step == 1 else str(id - 1)}
		if step < 7:
			ways["east"] = str(id + 1)
		catalogue.index_room(linked(str(id), "CITY", "A plain room.", "", [step, 8, 0], ways))
	catalogue.index_room(linked("68", "TUNNEL", "A narrow way.", "", [0, 12, 0], {"east": "69"}))
	catalogue.index_room(linked("69", "CITY", "A light well.", "SUNDEATH", [1, 12, 0], {"west": "68"}))
	var laid: MapCatalogue = baked_sky_fixture(catalogue)
	check(not SkyRule.on(laid, null).enclosed_by_rock("61"), "sky: the workshop is not walled in by rock by the older rule")
	check(BakedRooms.sky(laid, "61") == BakedRooms.UNDERGROUND, "sky: a workshop sealed in by rock is under rock")
	check(BakedRooms.sky(laid, "62") == BakedRooms.UNDERGROUND, "sky: and so is the dead end behind it")
	check(BakedRooms.sky(laid, "63") == BakedRooms.ROOFED, "sky: a roofed room in the pocket keeps its roof")
	check(BakedRooms.sky(laid, "65") == BakedRooms.OPEN, "sky: a pocket with a way out to open ground is open")
	check(BakedRooms.sky(laid, "71") == BakedRooms.OPEN, "sky: seven rooms are too many for a pocket")
	check(BakedRooms.sky(laid, "69") == BakedRooms.OPEN, "sky: a room the sun reaches is never in a pocket")
	var stated_room: MapCatalogue = baked_sky_fixture(catalogue, {"61": {"sky": "open"}})
	check(BakedRooms.sky(stated_room, "61") == BakedRooms.OPEN, "sky: a room's stated sky wins over its pocket")
	var stated_neighbour: MapCatalogue = baked_sky_fixture(catalogue, {"60": {"sky": "open"}})
	check(BakedRooms.sky(stated_neighbour, "61") == BakedRooms.OPEN, "sky: a neighbour stated open lets the sky into the pocket")
	var restored: MapCatalogue = baked_sky_fixture(catalogue)
	check(BakedRooms.sky(restored, "61") == BakedRooms.UNDERGROUND, "sky: and taking it back closes it again")

func add_mouth_rooms(catalogue: MapCatalogue) -> void:
	catalogue.index_room(linked("30", "CAVERN", "A cave.", "", [0, 40, 0], {"east": "31", "west": "32"}))
	catalogue.index_room(linked("31", "FIELD", "Grass.", "", [1, 40, 0], {"west": "30"}))
	catalogue.index_room(linked("32", "CAVERN", "A cave.", "", [-1, 40, 0], {"east": "30", "west": "33"}))
	catalogue.index_room(linked("33", "CAVERN", "A cave.", "", [-2, 40, 0], {"east": "32"}))


func mouth_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	check(bool(KnownExits.closure_on(catalogue, "30", 2)["mouth"]), "light: the way from a cave to a field is its mouth")
	check(is_equal_approx(MapLighting.mouth_share(catalogue, "30"), MapLighting.MOUTH_SHARE),
		"light: the room at a cave's mouth takes a share of the open sky")
	check(is_equal_approx(MapLighting.mouth_share(catalogue, "32"), MapLighting.NEAR_MOUTH_SHARE),
		"light: the room behind it a smaller one")
	check(is_zero_approx(MapLighting.mouth_share(catalogue, "33")), "light: and the room behind that none")
	var rock: Dictionary = MapLighting.SKIES[BakedRooms.UNDERGROUND]
	var day: Dictionary = MapLighting.through_mouth(MapLighting.SKIES[BakedRooms.OPEN], MapLighting.MOUTH_SHARE)
	check(float(day["ambient"]) > float(rock["ambient"]) + 0.05 and float(day["darkness"]) < 0.5 and float(day["sun"]) == 0.0,
		"light: by day the mouth brightens the cave's fill and shows the world beyond, with no sun inside: %s" % day["ambient"])
	var night: Dictionary = MapLighting.SKIES[BakedRooms.OPEN].duplicate()
	night["sun"] = 0.0
	night["ambient"] = 0.12
	check(is_equal_approx(float(MapLighting.through_mouth(night, MapLighting.MOUTH_SHARE)["ambient"]), float(rock["ambient"])),
		"light: at night the mouth lets in no more than the rock's fill")
	var view := MapRoomView.new()
	root.add_child(view)
	view.transform = RectIndex.room_transform(catalogue.layout, "30")
	view.build_map_room(catalogue, overlay, "30")
	var lights: Array[Node] = view.find_children("MouthLight*", "SpotLight3D", true, false)
	check(lights.size() == 1 and lights[0].name == "MouthLight2", "light: the daylight stands in the cave's mouth, and only there")
	if lights.size() == 1:
		var light := lights[0] as SpotLight3D
		check(not light.visible and not light.shadow_enabled and light.is_in_group(RenderLayers.LAMP_GROUP),
			"light: out when built, with no shadow, managed as a lamp")
		await process_frame
		check((light.global_basis * Vector3.FORWARD).x < -0.5, "light: turned into the cave, away from the field")
		lighting.carry(view.global_position)
		lighting.apply_lamps(1.0)
		check(light.visible and light.light_energy > 0.1, "light: and lit by day with the character beside it: %.2f" % light.light_energy)
	var landing := Node3D.new()
	view.add_child(landing)
	var centre := Vector2(0.0, -Grid.SIZE * 0.5)
	var span := Vector2(Grid.SIZE, Grid.SIZE * 2.0)
	MapRoomView.gallery_daylight(landing, centre, span, Grid.LEVEL_HEIGHT, 0.45, {})
	check(landing.get_child_count() == 0, "A sheltered landing has no borrowed daylight")
	MapRoomView.gallery_daylight(landing, centre, span, Grid.LEVEL_HEIGHT, 0.45, {"stair_daylight": "west"})
	var fill := landing.get_child(0) as SpotLight3D
	check(fill != null and not fill.visible and not fill.shadow_enabled, "An open gallery starts dark and casts no extra shadow")
	if fill != null:
		check(fill.position.x < -span.x * 0.5 and is_equal_approx(fill.position.z, -centre.y)
			and (fill.basis * Vector3.FORWARD).x > 0.99, "Gallery light enters from the exposed edge in land coordinates")
		check(fill.spot_range > -fill.position.x - span.x * 0.5 and fill.spot_range < -fill.position.x + span.x * 0.5,
			"Borrowed light reaches the near arch and fades before the far wall")
		lighting.carry(fill.global_position)
		lighting.apply_lamps(1.0)
		check(fill.visible and fill.light_energy > 0.1 and bool(fill.get_meta("daylight")), "Gallery fill follows daylight near the viewer")
	view.queue_free()
	var field := MapRoomView.new()
	root.add_child(field)
	field.transform = RectIndex.room_transform(catalogue.layout, "31")
	field.build_map_room(catalogue, overlay, "31")
	await process_frame
	check(field.find_children("MouthLight*", "SpotLight3D", true, false).is_empty(), "light: the field across the mouth has none")
	field.mark_rock()
	var cave := MapRoomView.new()
	root.add_child(cave)
	cave.transform = RectIndex.room_transform(catalogue.layout, "30")
	cave.build_map_room(catalogue, overlay, "30")
	cave.mark_rock()
	var rocky: bool = true
	for part: Node in cave.find_children("*", "GeometryInstance3D", true, false):
		rocky = rocky and (part as GeometryInstance3D).layers == RenderLayers.ROCK_LAYER
	var plain: bool = true
	for part: Node in field.find_children("*", "GeometryInstance3D", true, false):
		plain = plain and ((part as GeometryInstance3D).layers & RenderLayers.ROCK_LAYER) == 0
	check(rocky and plain, "light: a room under rock is drawn on the rock's layer, and the field beside it is not")
	cave.queue_free()
	field.queue_free()
	lighting.enter(catalogue, overlay, "30", true)
	for frame: int in range(120):
		lighting.advance(0.05)
	check(lighting.sun.visible and lighting.sun.light_energy > 0.5 and (lighting.sun.light_cull_mask & RenderLayers.ROCK_LAYER) == 0
		and is_zero_approx(lighting.rock_sun.light_energy), "light: at a cave's mouth the sun lights the world outside and not the rock: %.2f" % lighting.sun.light_energy)
	lighting.enter(catalogue, overlay, "33", false)
	for frame: int in range(120):
		lighting.advance(0.05)
	check(is_zero_approx(lighting.sun.light_energy) and lighting.sun.shadow_caster_mask == 0
		and lighting.sun.light_cull_mask == RenderLayers.EVERY_LAYER,
		"light: deep in the cave, with nothing outside in sight, the sun is out on every layer as before")
	lighting.enter(catalogue, overlay, "31", false)
	for frame: int in range(120):
		lighting.advance(0.05)
	check(lighting.sun.light_energy > 0.0 and lighting.sun.light_cull_mask == RenderLayers.EVERY_LAYER
		and is_zero_approx(lighting.rock_sun.light_energy),
		"light: and out under the sky it is one light again")

func water_checks() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(linked("80", "CAVERN", "A cave.", "", [0, 20, 0], {"east": "81"}))
	catalogue.index_room(linked("81", "WATER", "Dark water laps at the rocks.", "", [1, 20, 0], {"west": "80", "east": "82"}))
	catalogue.index_room(linked("82", "WATER", "More of the same black water.", "", [2, 20, 0], {"west": "81", "east": "83"}))
	catalogue.index_room(linked("83", "TUNNEL", "A tunnel.", "", [3, 20, 0], {"west": "82"}))
	catalogue.index_room(linked("84", "WATER", "The river spews to the surface from underground here.", "", [0, 24, 0], {"east": "85"}))
	catalogue.index_room(linked("85", "FIELD", "Grass.", "", [1, 24, 0], {"west": "84"}))
	catalogue.index_room(linked("86", "WATER", "A subterranean pool.", "", [0, 28, 0], {"east": "87"}))
	catalogue.index_room(linked("87", "CAVERN", "A cave.", "", [1, 28, 0], {"west": "86"}))
	catalogue.index_room(linked("88", "WATER", "Bright water.", "SUNDEATH", [0, 32, 0], {"east": "89"}))
	catalogue.index_room(linked("89", "CAVERN", "A cave.", "", [1, 32, 0], {"west": "88"}))
	catalogue.index_room(linked("90", "WATER", "A river.", "", [0, 36, 0], {"east": "91", "west": "92"}))
	catalogue.index_room(linked("91", "CAVERN", "A cave.", "", [1, 36, 0], {"west": "90"}))
	catalogue.index_room(linked("92", "FIELD", "Grass.", "", [-1, 36, 0], {"east": "90"}))
	var laid: MapCatalogue = baked_sky_fixture(catalogue)
	check(BakedRooms.sky(laid, "81") == BakedRooms.UNDERGROUND
		and BakedRooms.sky(laid, "82") == BakedRooms.UNDERGROUND, "sky: a lake between caves is under rock")
	check(BakedRooms.sky(laid, "84") == BakedRooms.OPEN, "sky: a river on the plains is open, whatever it says")
	check(BakedRooms.sky(laid, "86") == BakedRooms.UNDERGROUND, "sky: a pool off a cave that says it is subterranean is under rock")
	check(BakedRooms.sky(laid, "88") == BakedRooms.OPEN, "sky: water the sun reaches is open")
	check(BakedRooms.sky(laid, "90") == BakedRooms.OPEN, "sky: a river past a cave's mouth is open")
	var stated: MapCatalogue = baked_sky_fixture(catalogue, {"81": {"sky": "open"}})
	check(BakedRooms.sky(stated, "82") == BakedRooms.OPEN, "sky: water beside water stated open is open")
	var restored: MapCatalogue = baked_sky_fixture(catalogue)
	check(BakedRooms.sky(restored, "82") == BakedRooms.UNDERGROUND, "sky: and under rock again without it")

func world_sky_checks(world: MapCatalogue, overlay: MapOverlay) -> void:
	var rule := SkyRule.on(world, overlay)
	var counts: Dictionary[String, int] = {}
	var invalid: PackedStringArray = []
	var contradicted: PackedStringArray = []
	var enclosed: PackedStringArray = []
	var pocketed: PackedStringArray = []
	for id: String in world.room_table.ids():
		var sky: String = BakedRooms.sky(world, id)
		var look: String = BakedRooms.look_sky(world, id)
		counts[sky] = counts.get(sky, 0) + 1
		if not (sky in SkyRule.SKIES and look in SkyRule.SKIES):
			invalid.append(id)
		var stated: String = SkyRule.OPEN if rule.open_by_hand(id) else rule.sky_said(id)
		if stated in SkyRule.SKIES:
			if sky != stated:
				contradicted.append(id)
			continue
		if rule.sunlit(id) or rule.deathtrap(id) or not Vocab.has_terrain("town", rule.terrain(id)):
			continue
		if sky != BakedRooms.UNDERGROUND and rule.enclosed_by_rock(id):
			enclosed.append(id)
		if sky == BakedRooms.OPEN and rule.sealed_by_rock(id):
			pocketed.append(id)
	print("Skies over %d rooms: %s" % [world.room_table.size(), counts])
	check(invalid.is_empty(), "Every room has a valid baked sky and look sky: %s" % [invalid])
	check(contradicted.is_empty(), "The baked sky follows room and region overrides: %s" % [contradicted])
	check(enclosed.is_empty(), "City or indoor rooms enclosed by rock are under rock: %s" % [enclosed])
	check(pocketed.is_empty(), "A town pocket sealed by rock does not have open sky: %s" % [pocketed])


func shadow_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	lighting.enter(catalogue, overlay, "1", true)
	var sun: DirectionalLight3D = lighting.sun
	check(sun.shadow_enabled, "perf: the sun still casts shadows")
	lighting.frame(21.0, 28.8)
	check(is_equal_approx(sun.directional_shadow_max_distance, MapLighting.SHADOW_NEAREST),
		"perf: at room framing the shadow reaches %.1f, not 180" % sun.directional_shadow_max_distance)
	lighting.frame(12.0, 4.0)
	check(is_equal_approx(sun.directional_shadow_max_distance, MapLighting.SHADOW_NEAREST),
		"perf: in first person it is the nearest reach: %.1f" % sun.directional_shadow_max_distance)
	lighting.frame(60.0, 82.2)
	check(82.2 * 1.41 <= sun.directional_shadow_max_distance * sun.directional_shadow_fade_start + 0.5,
		"perf: the shadow still reaches the top of the screen at zoom 60: %.1f" % sun.directional_shadow_max_distance)
	check(absf(sun.directional_shadow_max_distance - 82.2 * MapLighting.SHADOW_PER_EYE) < 0.6,
		"perf: pulled back it follows the camera: %.1f" % sun.directional_shadow_max_distance)
	lighting.frame(150.0)
	check(is_equal_approx(sun.directional_shadow_max_distance, MapLighting.SHADOW_FARTHEST),
		"perf: and stops at the old reach far out: %.1f" % sun.directional_shadow_max_distance)
	var last: float = 0.0
	var rising: bool = true
	for step: int in range(0, 320, 4):
		var reach: float = MapLighting.shadow_reach(float(step))
		rising = rising and reach >= last
		last = reach
	check(rising, "perf: the reach never shrinks as the camera pulls back")
	lighting.frame(20.0)
	check(not catalogue.layout.ground.relief("12").is_empty(), "perf: the fixture hill has baked relief")
	var seen: int = 0
	for id: String in ["1", "2", "3", "4", "12"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.transform = RectIndex.room_transform(catalogue.layout, id)
		view.build_map_room(catalogue, overlay, id)
		var floors: Array[Node] = view.find_children("TerrainSurface", "GeometryInstance3D", true, false)
		check(floors.is_empty() == view.floor_undrawn and view.floor_laid, "perf: room %s has a floor node exactly when its floor is drawn" % id)
		seen += floors.size()
		for ground: Node in floors:
			check((ground as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				"perf: the floor of room %s casts no shadow" % id)
		view.queue_free()
	check(seen > 0, "perf: at least one floor was seen (%d)" % seen)
	await process_frame

func world_floor_checks(world: MapCatalogue, world_overlay: MapOverlay) -> void:
	var hills: Array[String] = []
	var flat: Array[String] = []
	for id: String in world.room_table.ids():
		if world.layout.ground.surfaced(id) or BakedRooms.flag(world, id, "bridge"):
			continue
		var terrain: String = world.field(id, "terrain", "")
		if terrain == "HILLS" and hills.size() < 3 and not world.layout.ground.relief(id).is_empty():
			hills.append(id)
		elif terrain in ["FIELD", "CITY", "ROAD", "FOREST"] and flat.size() < 4:
			flat.append(id)
		if hills.size() >= 3 and flat.size() >= 4: break
	var seen: int = 0
	for id: String in hills + flat:
		var view := MapRoomView.new()
		root.add_child(view)
		view.transform = RectIndex.room_transform(world.layout, id)
		view.build_map_room(world, world_overlay, id)
		var floors: Array[Node] = view.find_children("TerrainSurface", "GeometryInstance3D", true, false)
		check(floors.is_empty() == view.floor_undrawn and view.floor_laid, "perf: room %s has a floor node exactly when its floor is drawn" % id)
		seen += floors.size()
		for ground: Node in floors:
			check((ground as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				"perf: the floor of room %s (%s) casts no shadow" % [id, world.field(id, "terrain", "")])
		view.queue_free()
	check(seen > 0, "perf: at least one world floor was seen (%d)" % seen)
	await process_frame

func gloom_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	lighting.frame(20.0)
	lighting.enter(catalogue, overlay, "1", true)
	var sun: float = lighting.sun.light_energy
	var ambient: float = lighting.environment.ambient_light_energy
	check(is_equal_approx(MapLighting.gloom_of(catalogue, overlay, "10"), 0.85) and MapLighting.gloom_of(catalogue, overlay, "11") == 0.0,
		"A dark wood's open ground is gloomy, a house in it is not")
	lighting.enter(catalogue, overlay, "10", true)
	var kept: Vector2 = DarkWood.BY_VIEW[lighting.first_person] as Vector2
	check(lighting.sun.light_energy <= sun * (1.0 - kept.x * 0.85) * 1.01 and lighting.sun.light_energy < sun * 0.8
			and lighting.environment.ambient_light_energy <= ambient * (1.0 - kept.y * 0.85) * 1.01 and lighting.environment.ambient_light_energy < ambient * 0.95,
		"Under the trees the sun and the fill are dim: %.2f of %.2f, %.2f of %.2f" % [lighting.sun.light_energy, sun,
			lighting.environment.ambient_light_energy, ambient])
	check(lighting.environment.fog_enabled and lighting.environment.fog_density > 0.01, "and the far trunks fade into a murk")
	var gloom_sun: float = lighting.sun.light_energy
	lighting.frame(MapLighting.FAR_ZOOM + 10.0)
	lighting.advance(0.0)
	check(is_equal_approx(lighting.sun.light_energy, gloom_sun), "Pulled back, the gloom stays: %.2f" % lighting.sun.light_energy)
	lighting.frame(20.0)
	lighting.frame(20.0, -1.0, true)
	lighting.advance(0.0)
	for step: int in range(400):
		lighting.advance(0.1)
	var eye_sun: float = lighting.sun.light_energy
	lighting.frame(20.0)
	for step: int in range(400):
		lighting.advance(0.1)
	check(eye_sun < gloom_sun - 0.001 or gloom_sun <= 0.0001, "In first person the gloom is darker than seen from above: %.3f against %.3f" % [eye_sun, lighting.sun.light_energy])
	check(DarkWood.BY_VIEW[true].x > DarkWood.BY_VIEW[false].x and DarkWood.BY_VIEW[true].y > DarkWood.BY_VIEW[false].y, "the eye's gloom is the darker pair")
	var dim: Dictionary = DarkWood.under_trees({"sun": 1.0, "ambient": 1.0, "ambient_color": Color.WHITE, "fog": 0.0, "fog_color": Color.WHITE}, 1.0, true)
	var lit: Dictionary = DarkWood.under_trees({"sun": 1.0, "ambient": 1.0, "ambient_color": Color.WHITE, "fog": 0.0, "fog_color": Color.WHITE}, 1.0, false)
	check(float(dim["sun"]) < float(lit["sun"]) and float(dim["ambient"]) < float(lit["ambient"]), "under_trees: first person darker than from above")
	lighting.enter(catalogue, overlay, "1", true)

func house_look(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	lighting.enter(catalogue, overlay, "1", true)
	lighting.in_instance = false
	settle_light(lighting)
	lighting.enter(catalogue, overlay, id, true)
	lighting.in_instance = true
	settle_light(lighting)
	return house_state(lighting)

func house_state(lighting: MapLighting) -> Dictionary:
	var state: Dictionary = {}
	for key: String in ["background", "horizon", "exposure", "fog", "fog_color"]:
		state[key] = lighting.current[key]
	state["environment_background"] = lighting.environment.background_color
	state["environment_fog"] = lighting.environment.fog_light_color
	state["environment_density"] = lighting.environment.fog_density
	return state

func unfound_way_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var was: bool = policy.enabled
	check(KnownWays.secret_of(catalogue, "24", "east") and KnownWays.secret_of(catalogue, "34", "east")
		and not KnownWays.secret_of(catalogue, "22", "east"), "unfound: the fixture's ways are baked hidden and plain")
	policy.enabled = false
	lighting.enter(catalogue, overlay, "24", true)
	check(lighting.outside_seen and is_equal_approx(MapLighting.mouth_share(catalogue, "34"), MapLighting.NEAR_MOUTH_SHARE),
		"unfound: with nothing to find, both are lit by what lies beyond")
	policy.enabled = true
	lighting.enter(catalogue, overlay, "24", true)
	check(not lighting.outside_seen and is_zero_approx(lighting.outside_gloom),
		"unfound: a roofed room is not lit by the open sky beyond a way not found: %s %.2f" % [lighting.outside_seen, lighting.outside_gloom])
	check(is_zero_approx(MapLighting.mouth_share(catalogue, "34")), "unfound: nor a cave by the mouth beyond one")
	own_daylight_checks(lighting, catalogue, overlay, policy)
	var unfound_window: Array = window_fill(lighting, catalogue, overlay, "24")
	policy.learn("24", "east")
	var found_window: Array = window_fill(lighting, catalogue, overlay, "24")
	check(unfound_window == found_window, "window light: a way not found changes nothing: %s then %s" % [unfound_window, found_window])
	lighting.enter(catalogue, overlay, "24", true)
	check(lighting.outside_seen and is_equal_approx(lighting.outside_gloom, 0.7),
		"unfound: found where one stands, the room is lit as it is: %s %.2f" % [lighting.outside_seen, lighting.outside_gloom])
	policy.learn("34", "east")
	check(is_equal_approx(MapLighting.mouth_share(catalogue, "34"), MapLighting.NEAR_MOUTH_SHARE), "unfound: and the cave")
	lighting.enter(catalogue, overlay, "22", true)
	check(lighting.outside_seen and is_equal_approx(lighting.outside_gloom, 0.55),
		"unfound: a way that was never hidden lights the room while discovering: %s %.2f" % [lighting.outside_seen, lighting.outside_gloom])
	policy.enabled = was


func own_daylight_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay, policy: DiscoveryPolicy) -> void:
	for told: Array in [["61", true, "words that tell of daylight"], ["63", true, "no roof"],
			["64", false, "no roof but the game's DARK"], ["65", false, "a holed roof but words that call it dim"]]:
		lighting.enter(catalogue, overlay, told[0], true)
		check(lighting.outside_seen == told[1], "own light: a roofed room with %s has daylight of its own: %s" % [told[2], lighting.outside_seen])
	lighting.enter(catalogue, overlay, "61", true)
	var before: Array = [lighting.outside_seen, lighting.outside_gloom]
	policy.learn("61", "east")
	check(before == [lighting.outside_seen, lighting.outside_gloom],
		"own light: finding a way changes nothing in a room lit by its own words: %s then %s" % [before,
			[lighting.outside_seen, lighting.outside_gloom]])
	window_light_checks(lighting, catalogue, overlay)
	lighting.enter(catalogue, overlay, "24", true)


func window_light(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay, id: String, instanced: bool = true, seen: bool = true) -> Dictionary:
	if seen:
		lighting.set("window_seen", func(_map: MapCatalogue, _said: MapOverlay, _id: String) -> bool: return true)
	lighting.enter(catalogue, overlay, id, true)
	lighting.in_instance = instanced
	lighting.snap(lighting.sky)
	var lit: Dictionary = {"ambient": lighting.current["ambient"], "colour": lighting.current["ambient_color"],
		"sun": lighting.current["sun"], "backdrop": lighting.current["background"], "seen": lighting.outside_seen}
	lighting.set("window_seen", Callable())
	return lit

func window_fill(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Array:
	var lit: Dictionary = window_light(lighting, catalogue, overlay, id)
	return [lit["ambient"], lit["colour"]]

func window_light_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var day: float = lighting.hours["daylight"]
	lighting.hours["daylight"] = 1.0
	var bare: Dictionary = window_light(lighting, catalogue, overlay, "3", true, false)
	var windowed: Dictionary = window_light(lighting, catalogue, overlay, "3")
	var open_ambient: float = MapLighting.SKIES[BakedRooms.OPEN]["ambient"]
	check(float(windowed["ambient"]) > float(bare["ambient"]) + 0.01 and float(windowed["ambient"]) < open_ambient,
		"window light: a silent roofed room with a window is lit softly by day: %s against %s" % [windowed["ambient"], bare["ambient"]])
	check(windowed["sun"] == bare["sun"] and windowed["backdrop"] == bare["backdrop"] and windowed["seen"] == bare["seen"],
		"window light: it is not a sight of the outside: %s against %s" % [windowed, bare])
	for said: Array in [["64", "the game's DARK"], ["65", "words that call it dim"]]:
		var lit: Dictionary = window_light(lighting, catalogue, overlay, said[0])
		var without: Dictionary = window_light(lighting, catalogue, overlay, said[0], true, false)
		check(is_equal_approx(float(lit["ambient"]), float(without["ambient"])),
			"window light: none in a room with %s: %s against %s" % [said[1], lit["ambient"], without["ambient"]])
	for instanced: bool in [false, true]:
		var closed: Dictionary = window_light(lighting, catalogue, overlay, "3", instanced, false)
		var soft: Dictionary = window_light(lighting, catalogue, overlay, "3", instanced)
		var sunlit: Dictionary = window_light(lighting, catalogue, overlay, "61", instanced, false)
		var sky: float = maxf(float(lighting.outdoor()["ambient"]), float(closed["ambient"]))
		var expected: float = lerpf(float(closed["ambient"]), sky, MapLighting.WINDOW_SHARE) if instanced else float(closed["ambient"])
		check(is_equal_approx(float(soft["ambient"]), expected),
			"window light: its share of the way from the roofed fill to the open sky's, instanced frames alone (instanced %s): %s against %s" % [
				instanced, soft["ambient"], expected])
		check(float(soft["sun"]) <= float(sunlit["sun"]) and bool(sunlit["seen"]) and not bool(soft["seen"]),
			"window light: no more sun than a sunlit room, and the sight of the outside stays the sunlit room's (instanced %s): %s against %s" % [
				instanced, soft, sunlit])
	stated_daylight_checks(lighting, catalogue, overlay, windowed)
	lighting.hours["daylight"] = 0.0
	var night: Dictionary = window_light(lighting, catalogue, overlay, "3")
	var dusk: Dictionary = window_light(lighting, catalogue, overlay, "3", true, false)
	check(is_equal_approx(float(night["ambient"]), float(dusk["ambient"])) and night["colour"] == dusk["colour"],
		"window light: none by night: %s against %s" % [night["ambient"], dusk["ambient"]])
	for room: String in ["61", "63"]:
		var stated: Dictionary = window_light(lighting, catalogue, overlay, room)
		check(is_equal_approx(float(stated["ambient"]), float(dusk["ambient"])) and stated["colour"] == dusk["colour"],
			"stated daylight: nothing by night in room %s: %s against %s" % [room, stated["ambient"], dusk["ambient"]])
	lighting.hours["daylight"] = day


func stated_daylight_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay, windowed: Dictionary) -> void:
	var shared_closed: Dictionary = window_light(lighting, catalogue, overlay, "3", false, false)
	for stated_by: Array in [["61", "words that tell of daylight"], ["63", "no roof"]]:
		for seen: bool in [false, true]:
			var stated: Dictionary = window_light(lighting, catalogue, overlay, stated_by[0], true, seen)
			check(float(stated["ambient"]) >= float(windowed["ambient"]) - 0.0001,
				"stated daylight: a room with %s is no darker than a silent room with a window (window %s): %s against %s" % [
					stated_by[1], seen, stated["ambient"], windowed["ambient"]])
		var shared: Dictionary = window_light(lighting, catalogue, overlay, stated_by[0], false, false)
		check(is_equal_approx(float(shared["ambient"]), float(shared_closed["ambient"])),
			"stated daylight: the shared world keeps the roofed fill in a room with %s: %s against %s" % [
				stated_by[1], shared["ambient"], shared_closed["ambient"]])


func house_walk_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var door: String = "20"
	var closed: String = "3"
	check(MapLighting.sees_outside(BakedRooms.ROOFED, 0.0, false, catalogue, door)
		and not MapLighting.sees_outside(BakedRooms.ROOFED, 0.0, false, catalogue, closed),
		"house: one roofed room has a door to the open and the other has none")
	for room: String in [door, closed]:
		lighting.enter(catalogue, overlay, room, true)
		lighting.in_instance = false
		lighting.snap(lighting.sky)
		var open_sky: Dictionary = lighting.outdoor()
		var shows_sky: bool = true
		for key: String in ["background", "zenith", "horizon"]:
			shows_sky = shows_sky and (lighting.current[key] as Color).is_equal_approx(open_sky[key])
		check(shows_sky == (room == door), "house: standing in the world, room %s shows the open sky only if a door leads out to it" % room)
	var direct: Dictionary = {door: house_look(lighting, catalogue, overlay, door), closed: house_look(lighting, catalogue, overlay, closed)}
	check(differs_in_look(direct[door], direct[closed]), "house: the two rooms are lit differently when entered directly")
	for way: Array in [[door, closed], [closed, door]]:
		house_look(lighting, catalogue, overlay, way[0])
		check(lighting.sky == BakedRooms.ROOFED, "house: room %s is roofed after entering it" % way[0])
		lighting.enter(catalogue, overlay, way[1])
		lighting.in_instance = true
		check(lighting.sky == BakedRooms.ROOFED, "house: room %s is roofed after entering it" % way[1])
		settle_light(lighting)
		var walked: Dictionary = house_state(lighting)
		for key: String in walked:
			var same: bool = walked[key].is_equal_approx(direct[way[1]][key]) if walked[key] is Color \
				else is_equal_approx(float(walked[key]), float(direct[way[1]][key]))
			check(same, "house: walking from room %s to room %s leaves its own %s: %s of %s" % [way[0], way[1], key, walked[key], direct[way[1]][key]])
	lighting.in_instance = false

func differs_in_look(a: Dictionary, b: Dictionary) -> bool:
	for key: String in ["background", "horizon", "exposure", "fog", "fog_color"]:
		if a[key] is Color:
			if not (a[key] as Color).is_equal_approx(b[key]):
				return true
		elif not is_equal_approx(float(a[key]), float(b[key])):
			return true
	return false

func dark_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	for written: Array in [[CaveLight.BACKDROP, CaveLight.BACKDROP_SHARE, "backdrop"],
			[CaveLight.VOID, CaveLight.BACKDROP_SHARE * CaveLight.VOID_SHARE, "void"],
			[CaveLight.UNSEEN, CaveLight.BACKDROP_SHARE * CaveLight.UNSEEN_SHARE, "unseen ceiling"]]:
		var want: Color = CaveLight.derived(float(written[1]))
		var got: Color = written[0]
		check(absf(got.r - want.r) < 0.001 and absf(got.g - want.g) < 0.001 and absf(got.b - want.b) < 0.001,
			"dark: the %s is its derivation from the darkest rock under the fill: %s, derived %s" % [written[2], got, want])
	check(CaveLight.VOID.get_luminance() < CaveLight.BACKDROP.get_luminance() and CaveLight.UNSEEN.get_luminance() < CaveLight.VOID.get_luminance(),
		"dark: the void is darker than the backdrop, an unseen ceiling darker still")
	for sky: String in [BakedRooms.ROOFED, BakedRooms.UNDERGROUND]:
		var made: Dictionary = MapLighting.SKIES[sky]
		var rock: float = CaveLight.lit(CaveLight.DARKEST_ROCK, made["ambient_color"], float(made["ambient"])).get_luminance()
		for key: String in ["background", "fog_color", "zenith", "horizon"]:
			check((made[key] as Color).get_luminance() <= rock + 0.0001,
				"dark: %s's %s is no lighter than its darkest rock under its fill: %.3f against %.3f" % [sky, key, (made[key] as Color).get_luminance(), rock])
	var deep: float = CaveLight.lit(CaveLight.DARKEST_ROCK, CaveLight.FILL_COLOR, CaveLight.FILL).get_luminance()
	for id: String in ["4", "3"]:
		for instance: bool in [false, true]:
			for void_under: bool in [false, true]:
				lighting.enter(catalogue, overlay, id, true)
				lighting.in_instance = instance
				lighting.over_void = void_under and instance
				lighting.snap(lighting.sky)
				var said: String = "%s %s%s" % [lighting.sky, "in an instance" if instance else "in the world", " over a void" if lighting.over_void else ""]
				check(not lighting.outside_seen, "dark: %s the outside is not seen" % said)
				var rock: float = CaveLight.lit(CaveLight.DARKEST_ROCK, lighting.environment.ambient_light_color,
					lighting.environment.ambient_light_energy).get_luminance()
				check(lighting.environment.background_color.get_luminance() <= minf(deep, rock) + 0.0001
					and lighting.environment.fog_light_color.get_luminance() <= minf(deep, rock) + 0.0001,
					"dark: %s the backdrop and the haze are no lighter than the rock under its fill (%.3f): %s, %s" % [said, minf(deep, rock),
						lighting.environment.background_color, lighting.environment.fog_light_color])
				if id != "4":
					continue
				var lit_outside: Array[String] = []
				for found: Node in lighting.find_children("*", "DirectionalLight3D", true, false):
					var light := found as DirectionalLight3D
					if light.light_cull_mask & RenderLayers.OUTSIDE_LAYER and light.light_energy > 0.0:
						lit_outside.append("%s %.2f" % [light.name, light.light_energy])
				check(lit_outside.is_empty(), "dark: %s with no mouth nothing lights the outside: %s" % [said, lit_outside])
	lighting.over_void = false
	check(CaveLight.lit(CaveLight.OPENING_DEEP, CaveLight.FILL_COLOR, CaveLight.FILL).get_luminance() <= CaveLight.BACKDROP.get_luminance(),
		"dark: an opening's deep under the fill is no lighter than the backdrop")
	var deep_material: ShaderMaterial = OpeningDark.flat()
	check(deep_material.get_shader_parameter("deep") == CaveLight.OPENING_DEEP and deep_material.get_shader_parameter("haze") == CaveLight.OPENING_HAZE,
		"dark: every opening's dark reads its colours from CaveLight")
	var open: Dictionary = MapLighting.SKIES[BakedRooms.OPEN]
	var under: Dictionary = MapLighting.SKIES[BakedRooms.UNDERGROUND]
	check(is_equal_approx(CaveLight.light_share(float(open["sun"]), open["sun_color"], float(open["ambient"]), open["ambient_color"], open), 1.0),
		"dark: the light's share is whole under the open sky at noon")
	var rock_share: float = CaveLight.light_share(float(under["sun"]), under["sun_color"], float(under["ambient"]), under["ambient_color"], open)
	check(rock_share > 0.0 and rock_share < 0.3, "dark: and a small share under rock: %.2f" % rock_share)
	lantern_pool_checks(lighting, catalogue, overlay)
	check(not MapLighting.sees_outside(BakedRooms.UNDERGROUND, 0.0, false, catalogue, "4"), "dark: deep under rock the outside is not seen")
	check(MapLighting.sees_outside(BakedRooms.UNDERGROUND, MapLighting.MOUTH_SHARE, false, catalogue, "4"), "dark: at a cave's mouth it is")
	check(not MapLighting.sees_outside(BakedRooms.ROOFED, 0.0, false, catalogue, "3"), "dark: nor from a shop with no way out to the open sky")
	check(MapLighting.sees_outside(BakedRooms.ROOFED, 0.0, false, catalogue, "20"), "dark: but from a house with a door out to it")
	lighting.in_instance = false

const JUDGED_TOO_DIM := Vector2(1.8, 0.31)
const CLEARLY_BRIGHTER: float = 2.0
const HOUSE_LANTERN := Vector2(1.6, 0.9325)

func lantern_on_floor(lighting: MapLighting, light: Vector2, bodies: float) -> float:
	var hang: float = lighting.lantern.position.y
	var reach: float = Vector2(bodies * EntityView.MANNEQUIN_HEIGHT, hang).length()
	return light.x * pow(1.0 - pow(reach / lighting.lantern.omni_range, 4.0), 2.0) * pow(reach, -light.y) * hang / reach

func carried(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Vector2:
	lighting.enter(catalogue, overlay, id, true)
	lighting.snap(lighting.sky)
	return Vector2(lighting.lantern.light_energy, lighting.lantern.omni_attenuation)

func lantern_pool_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var bearer: Vector3 = lighting.lantern.position
	lighting.carry(Vector3.ZERO)
	var cave: Vector2 = carried(lighting, catalogue, overlay, "4")
	for bodies: float in [0.0, 3.0, 7.0]:
		var now: float = lantern_on_floor(lighting, cave, bodies)
		var before: float = lantern_on_floor(lighting, JUDGED_TOO_DIM, bodies)
		check(now > before * CLEARLY_BRIGHTER, "lantern: under rock the floor %.0f body lengths away is clearly lighter than it was: %.3f, was %.3f" % [bodies, now, before])
	var rock: float = CaveLight.darkest_lit().get_luminance()
	check(lighting.environment.background_color.get_luminance() < rock, "lantern: and what is behind the rooms stays darker than the darkest rock")
	for id: String in ["3", "6"]:
		var house: Vector2 = carried(lighting, catalogue, overlay, id)
		check(house.is_equal_approx(HOUSE_LANTERN), "lantern: under a roof it is untouched by the cave's: %s" % house)
	var open: Vector2 = carried(lighting, catalogue, overlay, "1")
	check(is_equal_approx(open.y, MapLighting.LANTERN_FALLOFF_OPEN) and open.x < 0.01, "lantern: and under the open sky by day: %s" % open)
	lighting.carry(bearer - Vector3.UP * lighting.lantern.position.y)
	carried(lighting, catalogue, overlay, "4")

func dark_sight_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	lighting.enter(catalogue, overlay, "4", true)
	var ambient: float = lighting.environment.ambient_light_energy
	var lantern: float = lighting.lantern.light_energy
	lighting.set_dark_sight("troll")
	check(lighting.dark_sight == 1.0, "A troll sees in the dark")
	lighting.set_dark_sight("orc")
	check(lighting.dark_sight == 1.0, "and an orc")
	lighting.advance(0.5)
	check(absf(lighting.environment.ambient_light_energy - ambient) < 0.0001 and absf(lighting.lantern.light_energy - lantern) < 0.0001,
		"but the stub changes nothing on screen yet")
	lighting.set_dark_sight("dwarf")
	check(lighting.dark_sight == 0.0, "MUME's help gives dwarves no sight in the dark")
	lighting.set_dark_sight("")
	check(lighting.dark_sight == 0.0, "and no race none")

func backdrop_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	lighting.frame(20.0)
	lighting.enter(catalogue, overlay, "4", true)
	var backdrop: Color = lighting.dome.values["ground_color"]
	check(float(lighting.dome.values["presence"]) == 0.0, "sky: no dome under rock")
	check(backdrop.get_luminance() > 0.0, "sky: the backdrop under rock is not a flat black: %s" % backdrop)
	check(maxf(backdrop.r, maxf(backdrop.g, backdrop.b)) - minf(backdrop.r, minf(backdrop.g, backdrop.b)) < 0.05,
		"sky: and muted, not coloured: %s" % backdrop)
	dark_checks(lighting, catalogue, overlay)
	lighting.enter(catalogue, overlay, "4", true)
	for key: String in ["zenith", "horizon", "fog_color"]:
		var other: Color = MapLighting.SKIES[BakedRooms.UNDERGROUND][key]
		check(absf(other.get_luminance() - backdrop.get_luminance()) < 0.03, "sky: the underground %s matches the backdrop" % key)
	lighting.frame(MapLighting.FAR_ZOOM * 2.0)
	lighting.advance(0.0)
	var pulled: Color = lighting.dome.values["ground_color"]
	check(pulled.is_equal_approx(backdrop), "sky: the view pulled back from under rock keeps the rock's backdrop: %s" % pulled)
	lighting.frame(20.0)
	lighting.advance(0.0)
	var open_ground: Color = MapLighting.SKIES[BakedRooms.OPEN]["background"]
	var start: Color = lighting.dome.values["ground_color"]
	var whole: float = Vector3(open_ground.r - start.r, open_ground.g - start.g, open_ground.b - start.b).length()
	check(whole > 0.0, "sky: rock and open sky have different backdrops")
	if whole <= 0.0:
		return
	lighting.enter(catalogue, overlay, "1")
	var travelled: Array[float] = []
	var presence: Array[float] = []
	var halfway: int = -1
	for frame: int in range(120):
		lighting.advance(1.0 / 60.0)
		var now: Color = lighting.dome.values["ground_color"]
		travelled.append(1.0 - Vector3(open_ground.r - now.r, open_ground.g - now.g, open_ground.b - now.b).length() / whole)
		presence.append(float(lighting.dome.values["presence"]))
		if halfway < 0 and travelled[frame] >= 0.5:
			halfway = frame
	var biggest: float = 0.0
	var steady: bool = true
	for frame: int in range(1, travelled.size()):
		biggest = maxf(biggest, travelled[frame] - travelled[frame - 1])
		steady = steady and travelled[frame] >= travelled[frame - 1] - 0.0001 and presence[frame] >= presence[frame - 1] - 0.0001
	check(travelled[0] < 0.1, "sky: one frame does not carry the backdrop out from under rock: %.2f" % travelled[0])
	check(halfway >= 6, "sky: the backdrop is halfway to the open sky's only after %d frames" % halfway)
	check(biggest < 0.08, "sky: and no frame moves it by more than a little: %.3f" % biggest)
	check(steady, "sky: the backdrop and the dome only ever move towards the open sky")
	check(travelled[travelled.size() - 1] > 0.95 and presence[presence.size() - 1] > 0.95,
		"sky: within two seconds the open sky is there: %.2f, dome %.2f" % [travelled[travelled.size() - 1], presence[presence.size() - 1]])

func contact_profile(environment: Environment) -> Vector4:
	return Vector4(environment.ssao_radius, environment.ssao_intensity, environment.ssao_power, environment.ssao_light_affect)

func atmosphere_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	lighting.feature_warm.see(FeatureGroups.scope_groups("full") + FeatureGroups.choice_features())
	GraphicsSettings.set_live_atmosphere("enhanced")
	lighting.refresh_lighting()
	lighting.enter(catalogue, overlay, "1", true)
	lighting.frame(20.0)
	lighting.advance(0.0)
	var enhanced_contact := contact_profile(lighting.environment)
	check((lighting.environment.ssao_light_affect > 0.0) == lighting.environment.ssao_enabled, "enhanced contact shadows reach lit surfaces only when active")
	check(is_zero_approx(lighting.sun.light_angular_distance) and lighting.sun.shadow_blur <= 1.0,
		"enhanced atmosphere keeps directional sun shadows on clean PCF without PCSS stippling")
	check(lighting.atmosphere_enhanced and lighting.land_natural, "enhanced atmosphere enables natural sky-lit ground")
	check(lighting.environment.tonemap_mode == Environment.TONE_MAPPER_AGX and lighting.environment.glow_enabled,
		"enhanced atmosphere runs AgX and subtle HDR glow")
	check(lighting.environment.ambient_light_source == Environment.AMBIENT_SOURCE_BG
		and lighting.environment.ambient_light_sky_contribution > MapLighting.NATURAL_SKY_SHARE,
		"enhanced atmosphere raises sky ambient contribution outdoors")
	check(lighting.environment.fog_mode == Environment.FOG_MODE_DEPTH
		and lighting.environment.fog_aerial_perspective > 0.0 and lighting.environment.fog_density > 0.0,
		"enhanced atmosphere adds subtle aerial depth haze outdoors")
	GraphicsSettings.set_live_lighting("ssao", false)
	GraphicsSettings.set_live_lighting("ssr", false)
	GraphicsSettings.set_live_land_light("map")
	lighting.refresh_lighting()
	lighting.advance(0.0)
	check(lighting.environment.glow_enabled and not lighting.environment.ssao_enabled and not lighting.environment.ssr_enabled
		and is_zero_approx(lighting.environment.ssao_light_affect)
		and lighting.environment.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR and not lighting.flat_light()["natural"]
		and GraphicsSettings.effective_land_light() == "map", "the runtime, land shader and ambient source respect Enhanced overrides")
	for key: String in ["light_ssao", "light_ssr", "land_light"]:
		ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, key], null)
	lighting.feature_warm.seen.clear()
	lighting.refresh_lighting()
	var pending: bool = lighting.feature_warm.running()
	var compiling: bool = RenderPath.method() != "forward_plus" or pending
	check(compiling and not lighting.environment.ssao_enabled and not lighting.environment.ssr_enabled
		and lighting.environment.glow_enabled, "PERF.132: a feature not compiled yet stays off while FeatureWarm compiles it, the rest applies at once")
	check(RenderPath.method() != "forward_plus" or str(lighting.feature_notes().get("ssao", "")).begins_with("Compiling"),
		"PERF.132: the Graphics dialog's SSAO row says it is compiling")
	var waited: int = 0
	while lighting.feature_warm.running() and waited < 600:
		await process_frame
		waited += 1
	lighting.advance(0.0)
	check(lighting.land_natural and lighting.environment.ambient_light_source == Environment.AMBIENT_SOURCE_BG
		and lighting.environment.ssr_enabled == (RenderPath.method() == "forward_plus")
		and lighting.environment.ssao_enabled == (RenderPath.method() == "forward_plus"), "removing overrides restores renderer defaults")
	check(contact_profile(lighting.environment).is_equal_approx(enhanced_contact),
		"removing the contact shadow override restores Enhanced shading on this renderer")
	var near_zoom: float = lighting.zoom
	lighting.frame(MapLighting.FAR_ZOOM)
	lighting.apply()
	check(lighting.environment.fog_mode == Environment.FOG_MODE_DEPTH and lighting.environment.fog_aerial_perspective > 0.0
		and is_zero_approx(lighting.environment.fog_density),
		"PERF.18: zoomed out past the haze the fog is the same kind, with nothing to be seen of it")
	lighting.frame(near_zoom)
	lighting.enter(catalogue, overlay, "4", true)
	check(lighting.environment.fog_aerial_perspective == 0.0 and lighting.environment.fog_density > 0.0,
		"underground keeps rock haze rules under enhanced atmosphere")
	lighting.feature_warm.seen.erase(FeatureGroups.ATMOSPHERE_CLASSIC)
	GraphicsSettings.set_live_atmosphere("classic")
	lighting.refresh_lighting()
	check(lighting.feature_warm.running() and lighting.atmosphere_enhanced and GraphicsSettings.live(GraphicsSettings.ATMOSPHERE_KEY, "") == "enhanced",
		"PERF.133: a row's choice not compiled yet keeps the old look shown while FeatureWarm compiles it")
	check(str(lighting.feature_notes().get("atmosphere", "")).begins_with("Compiling"),
		"PERF.133: the Graphics dialog's row says it is compiling")
	waited = 0
	while lighting.feature_warm.running() and waited < 600:
		await process_frame
		waited += 1
	check(not GraphicsSettings.is_held(GraphicsSettings.ATMOSPHERE_KEY), "PERF.133: once compiled the chosen look shows")
	lighting.enter(catalogue, overlay, "1", true)
	check(is_zero_approx(lighting.environment.ssao_light_affect), "classic clears enhanced contact shading")
	check(not lighting.atmosphere_enhanced and lighting.environment.tonemap_mode == Environment.TONE_MAPPER_LINEAR
		and is_zero_approx(lighting.environment.fog_density),
		"switching back to classic restores linear tone mapping and clear open fog")
	check(lighting.environment.fog_mode == Environment.FOG_MODE_DEPTH and is_zero_approx(lighting.environment.fog_aerial_perspective),
		"PERF.18: clear classic fog is depth fog, not a second kind")
	check(lighting.lantern_spot.visible == RenderPath.srgb_output(),
		"PERF.18: the lantern's spot, which lights nothing, is there only on Compatibility")
	await choice_hold_checks(lighting)
	await land_hold_checks()
	await warm_lights_checks(lighting, catalogue)
	day_strength_checks(lighting, catalogue, overlay)

func choice_hold_checks(lighting: MapLighting) -> void:
	var dialog := GraphicsDialog.new()
	dialog.path = test_path("lighting-smoke-graphics.cfg")
	dialog.feature_notes = lighting.feature_notes
	root.add_child(dialog)
	dialog.fill_lighting()
	var method: String = RenderPath.method()
	lighting.feature_warm.seen.erase(FeatureGroups.ATMOSPHERE_ENHANCED)
	GraphicsSettings.set_live_atmosphere("enhanced")
	lighting.refresh_lighting()
	var shown: Dictionary = FeatureGroups.live_words(false)
	var switched: Dictionary = {}
	for key: String in [GraphicsSettings.WATER_KEY, GraphicsSettings.LAND_LIGHT_KEY]:
		for word: String in FeatureGroups.CHOICES[key]:
			var feature: String = FeatureGroups.feature_of(key, word, method)
			if not switched.has(key) and feature != FeatureGroups.feature_of(key, str(shown[key]), method):
				switched[key] = word
				lighting.feature_warm.seen.erase(feature)
				ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, key], word)
	check(not switched.is_empty() or method == "gl_compatibility",
		"PERF.133: the water and terrain lighting rows switch to a feature not yet compiled, so the checks below run (Compatibility draws one water and one land)")
	lighting.refresh_lighting()
	dialog.show_feature_notes()
	for key: String in switched:
		var row: String = FeatureGroups.CHOICE_ROWS[key]
		check(GraphicsSettings.live(key, "") == str(shown[key]),
			"PERF.133: %s switched while another compile runs keeps its old look until compiled" % row)
		check(dialog.notes[row].text.begins_with("Compiling"),
			"PERF.133: the Graphics dialog's %s row says it is compiling, also when another compile already runs" % row)
	check(lighting.land_natural == (GraphicsSettings.live_land_light() == "natural"),
		"PERF.190: the land drawn follows the held terrain lighting while its other land compiles")
	var waited: int = 0
	while (lighting.feature_warm.running() or FeatureGroups.CHOICES.keys().any(GraphicsSettings.is_held)) and waited < 1200:
		await process_frame
		waited += 1
	dialog.show_feature_notes()
	for key: String in switched:
		var row: String = FeatureGroups.CHOICE_ROWS[key]
		check(GraphicsSettings.live(key, "") == str(switched[key]), "PERF.133: once compiled the chosen %s shows" % row)
		check(not dialog.notes[row].text.begins_with("Compiling"),
			"PERF.133: the Graphics dialog's %s row stops saying it is compiling once compiled" % row)
	check(lighting.land_natural == (GraphicsSettings.live_land_light() == "natural")
		and (not switched.has(GraphicsSettings.LAND_LIGHT_KEY) or GraphicsSettings.live_land_light() == str(switched[GraphicsSettings.LAND_LIGHT_KEY])),
		"PERF.190: once the other land is compiled the chosen terrain lighting draws")
	for key: String in switched:
		ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, key], null)
	GraphicsSettings.set_live_atmosphere("classic")
	lighting.refresh_lighting()
	dialog.queue_free()

func set_lit(atmosphere: String, land: Variant) -> void:
	GraphicsSettings.set_live_atmosphere(atmosphere)
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.LAND_LIGHT_KEY], land)

func fresh_lighting(atmosphere: String, land: Variant, unseen: PackedStringArray) -> MapLighting:
	set_lit(atmosphere, land)
	var lighting := MapLighting.new()
	root.add_child(lighting)
	for feature: String in unseen:
		lighting.feature_warm.seen.erase(feature)
	return lighting

func settle_lighting(lighting: MapLighting) -> void:
	var waited: int = 0
	while (lighting.feature_warm.running() or FeatureGroups.CHOICES.keys().any(GraphicsSettings.is_held)) and waited < 1200:
		await process_frame
		waited += 1

func land_hold_checks() -> void:
	if RenderPath.method() == "gl_compatibility":
		return
	var first: MapLighting = fresh_lighting("classic", null, PackedStringArray([FeatureGroups.LAND_NATURAL]))
	await process_frame
	GraphicsSettings.set_live_land_light("natural")
	first.refresh_lighting()
	check(GraphicsSettings.is_held(GraphicsSettings.LAND_LIGHT_KEY) and not first.land_natural and first.feature_warm.running(),
		"PERF.190: the first terrain lighting change after a start keeps the old land until FeatureWarm compiled the new one")
	await settle_lighting(first)
	check(first.land_natural, "PERF.190: once compiled the first change of the terrain lighting draws")
	first.queue_free()
	for case: Array in [["enhanced", "map", "classic", FeatureGroups.LAND_NATURAL, false],
			["classic", "natural", "enhanced", FeatureGroups.LAND_MAP, true]]:
		var unseen: PackedStringArray = [FeatureGroups.feature_of(GraphicsSettings.ATMOSPHERE_KEY, str(case[2]), RenderPath.method()), str(case[3])]
		var held: MapLighting = fresh_lighting(str(case[0]), case[1], unseen)
		await process_frame
		set_lit(str(case[2]), null)
		held.refresh_lighting()
		check(GraphicsSettings.is_held(GraphicsSettings.ATMOSPHERE_KEY) and held.land_natural == bool(case[4])
			and not held.feature_warm.unseen(PackedStringArray([str(case[3])])).is_empty(),
			"PERF.190: the terrain lighting cleared while the %s atmosphere is held keeps the land drawn, the other land not compiled" % case[0])
		await settle_lighting(held)
		held.queue_free()
	set_lit("classic", null)
	await process_frame

func blue_bowl_check() -> void:
	var holder := Node3D.new()
	var table: Array[String] = ["rivendell_blue_room_table"]
	var bounds := AABB(Vector3(-1.02, 0.0, -1.02), Vector3(2.04, 1.16, 2.04))
	PropLights.attach(holder, table, bounds, null, "")
	var lamp := holder.get_node_or_null("PropLamp") as OmniLight3D
	check(lamp != null, "the Blue Room bowl casts light")
	if lamp != null:
		check(lamp.light_color.b > lamp.light_color.g and lamp.light_color.g > lamp.light_color.r,
			"the bowl lights the room blue")
		check(absf(lamp.position.y - 1.07) < 0.05, "light comes from the shimmering stone")
		check(lamp.omni_range >= 8.0 and not bool(lamp.get_meta("night_only", false)),
			"the light reaches the oak walls in daylight")
	holder.free()


func warm_lights_checks(lighting: MapLighting, catalogue: MapCatalogue) -> void:
	blue_bowl_check()
	for sample: Array in [
		[["rustic_lamp_post"], "street"],
		[["bmh_wall_lantern"], "wall_lantern"],
		[["bmh_stone_bowl_lamp"], "stone_bowl"],
		[["bmh_gem_chandelier"], "chandelier"],
		[["rivendell_grand_chandelier"], "chandelier"],
		[["rivendell_blue_room_table"], "blue_bowl"],
		[["bmh_dwarven_torch_bracket"], "torch"],
		[["made_torch_sconce"], "torch"],
		[["night_brazier"], "brazier"],
		[["rustic_campfire"], "campfire"],
		[["single_hearth_stone"], "hearth"],
		[["decor_candlestick_brass_tall"], "candle"],
	]:
		var pieces: Array[String] = []
		pieces.assign(sample[0])
		check(PropLights.kind_of(pieces) == str(sample[1]), "PropLights maps %s to %s" % [sample[0], sample[1]])
	check(RoomWindows.inhabited(catalogue, "3"), "an inhabited roofed shop gets night windows")
	check(not RoomWindows.inhabited(catalogue, "4"), "an underground tunnel never gets night windows")
	check(not RoomWindows.inhabited(catalogue, "1"), "an open meadow never gets night windows")
	check(ModelWindows.specs_for("res://assets/town/meshy-mannish/Prancing_Pony_Inn.glb").size() >= 17,
		"Prancing Pony Inn registers glowing window panes across storeys and dormers")
	check(ModelWindows.specs_for("res://assets/props/meshy-houses/House_Ruined.glb").is_empty(),
		"ruined house models receive no glowing window panes")
	var prop_holder := Node3D.new()
	root.add_child(prop_holder)
	PropLights.attach_porch(prop_holder, Vector3.ZERO)
	var porch_lamp: OmniLight3D = prop_holder.get_node("PropLamp") as OmniLight3D
	check(porch_lamp != null and bool(porch_lamp.get_meta("prop_lamp", false)) and bool(porch_lamp.get_meta("night_only", false)),
		"porch light registers as a night-only prop lamp")
	var clock := WorldClock.new()
	clock.set_preview(22.0, 0.5)
	lighting.bind(clock, null)
	lighting.carry(Vector3.ZERO)
	GraphicsSettings.set_live_atmosphere("enhanced")
	lighting.refresh_lighting()
	for step: int in range(20):
		lighting.advance(0.5)
	check(porch_lamp.light_energy > 0.5 and porch_lamp.visible, "enhanced forward+ lights night-only prop lamps at night")
	clock.set_preview(12.5, 0.0)
	for step: int in range(20):
		lighting.advance(0.5)
	check(is_zero_approx(porch_lamp.light_energy) and not porch_lamp.visible, "night-only prop lamps turn off at midday")
	clock.set_preview(22.0, 0.5)
	GraphicsSettings.set_live_atmosphere("classic")
	lighting.refresh_lighting()
	for step: int in range(20):
		lighting.advance(0.5)
	check(is_zero_approx(porch_lamp.light_energy) and not porch_lamp.visible, "classic atmosphere keeps prop lamps off")
	lighting.bind(null, null)
	clock.free()
	prop_holder.free()
	await porch_lantern_checks()


func porch_icon(marked: bool, has_lamp: bool) -> PortalIcon:
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.extent = AABB(Vector3(-4.0, 0.0, -4.0), Vector3(8.0, 6.0, 8.0))
	if marked:
		icon.set_meta(PorchLantern.SPOT, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.55), Vector3(1.2, 1.65, 4.0)))
	if not has_lamp:
		icon.set_meta(HouseKitCrown.NO_LAMP_META, true)
	icon.light_home("house", {"id": "space:made-up"})
	return icon


func porch_glow(icon: PortalIcon) -> MeshInstance3D:
	for part: Node in icon.find_children("*", "MeshInstance3D", true, false):
		if part.has_meta(PropLights.PORCH_LAMP):
			return part as MeshInstance3D
	return null


func porch_lantern_checks() -> void:
	var bare := porch_icon(false, true)
	var bare_glow := porch_glow(bare)
	check(bare_glow != null and bare_glow.mesh.get_surface_count() == 0, "a door with no place for a lantern shows no globe")
	check(bare.find_children("PropLamp*", "OmniLight3D", true, false).size() == 1, "a door with no place for a lantern keeps its light")
	bare.free()
	var dark := porch_icon(true, false)
	check(porch_glow(dark) == null, "a place without a lamp hangs no lantern")
	dark.free()
	var icon := porch_icon(true, true)
	var glow := porch_glow(icon)
	check(glow != null, "a marked wall has a lamp")
	for step: int in range(600):
		if glow.has_meta(PropLights.PORCH_FITTING):
			break
		check(glow.mesh.get_surface_count() == 0, "no globe shows while the lantern loads")
		await process_frame
	check(glow.has_meta(PropLights.PORCH_FITTING), "the lantern comes to its wall")
	if glow.has_meta(PropLights.PORCH_FITTING):
		var fitting: MeshInstance3D = glow.get_meta(PropLights.PORCH_FITTING)
		var inside: AABB = glow.transform * glow.mesh.get_aabb()
		check(fitting.mesh.get_aabb().grow(0.02).encloses(inside), "the glow sits inside the lantern")
		check(fitting.position.is_equal_approx(Vector3(1.2, 1.65, 4.0)), "the lantern hangs at its place")
		check(icon.find_children("PropLamp*", "OmniLight3D", true, false).size() == 1, "a lantern has one light")
		PropLights.put_porch_out(glow, true)
		check(not fitting.visible and PropLights.porch_is_out(glow), "a lamp put out takes its lantern along")
		PropLights.put_porch_out(glow, false)
		check(fitting.visible and not PropLights.porch_is_out(glow), "a lamp lit again shows its lantern")
	icon.free()


func settle_light(lighting: MapLighting) -> void:
	for step: int in range(20):
		lighting.advance(0.5)


func rock_light(lighting: MapLighting) -> float:
	return lighting.sun.light_energy if lighting.sun.light_cull_mask & RenderLayers.ROCK_LAYER else lighting.rock_sun.light_energy


func outside_light(lighting: MapLighting) -> float:
	return lighting.sun.light_energy + lighting.open_sun_light.light_energy


func house_day_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var house: String = "20"
	var clear_hours: Dictionary = lighting.hours.duplicate()
	var clear_mix: Dictionary = lighting.mix.duplicate()
	for state: Array in [["a clear noon", 1.0, 0.0, 0.0], ["a full moon", 0.0, 1.0, 0.0], ["dusk", 0.5, 0.0, 0.0], ["rain at noon", 1.0, 0.0, 0.8]]:
		lighting.hours["daylight"] = state[1]
		lighting.hours["moon"] = state[2]
		lighting.mix["cloud"] = state[3]
		lighting.enter(catalogue, overlay, "31", true)
		var open_air: float = lighting.sun.light_energy
		lighting.enter(catalogue, overlay, house, true)
		var own_sun: float = lighting.sun.light_energy
		var own_fill: float = lighting.environment.ambient_light_energy
		lighting.in_instance = true
		lighting.snap(lighting.sky)
		check(open_air > 0.1 and absf(outside_light(lighting) - open_air) < open_air * 0.05,
			"house: at %s the land outside is as bright as standing in it: %.2f of %.2f" % [state[0], outside_light(lighting), open_air])
		check(is_equal_approx(lighting.sun.light_energy, own_sun) and is_equal_approx(lighting.environment.ambient_light_energy, own_fill)
			and own_sun < open_air * 0.5 and lighting.open_sun_light.light_cull_mask == RenderLayers.OUTSIDE_LAYER,
			"house: at %s the room keeps its own light: %.2f of %.2f" % [state[0], lighting.sun.light_energy, own_sun])
		lighting.in_instance = false
	lighting.hours = clear_hours
	lighting.mix = clear_mix
	settle_light(lighting)
	lighting.enter(catalogue, overlay, "31", true)
	var day: float = lighting.sun.light_energy
	for way: Array in [["31", house, true], [house, "31", false]]:
		lighting.enter(catalogue, overlay, str(way[0]), true)
		lighting.in_instance = not bool(way[2])
		lighting.snap(lighting.sky)
		var seen: float = outside_light(lighting)
		var step: float = 0.0
		lighting.enter(catalogue, overlay, str(way[1]))
		lighting.in_instance = bool(way[2])
		for frame: int in range(120):
			lighting.advance(1.0 / 60.0)
			step = maxf(step, absf(outside_light(lighting) - seen))
			seen = outside_light(lighting)
		check(step < day * 0.1 and absf(seen - day) < day * 0.05,
			"house: walking %s the land outside never jumps: %.3f of %.2f, and ends at %.2f" % ["in" if bool(way[2]) else "out", step, day, seen])
	lighting.in_instance = false


func day_strength_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var plain: float = float(MapLighting.SKIES[BakedRooms.OPEN]["sun"]) * RenderPath.sun_gain()
	GraphicsSettings.set_live_atmosphere("enhanced")
	lighting.refresh_lighting()
	var clock := WorldClock.new()
	lighting.bind(clock, null)
	clock.set_preview(0.0, 1.0)
	lighting.enter(catalogue, overlay, "31", true)
	settle_light(lighting)
	var night: float = lighting.sun.light_energy
	var night_hours: Dictionary = lighting.hours.duplicate()
	clock.set_preview(12.5, 0.0)
	settle_light(lighting)
	var day: float = lighting.sun.light_energy
	var fill: float = lighting.environment.ambient_light_energy
	check(day > plain * 1.2, "day: the enhanced sun at noon is stronger than the plain one: %.2f of %.2f" % [day, plain])
	lighting.hours = night_hours
	lighting.enter(catalogue, overlay, "31", true)
	check(absf(lighting.sun.light_energy - night) < 0.01,
		"day: a relocation shows the hour's own strength in its first frame: %.3f of %.3f" % [lighting.sun.light_energy, night])
	var noon: Dictionary = MapLighting.SKIES[BakedRooms.OPEN]
	var clear_sky: Dictionary = lighting.mix.duplicate()
	for dim: Array in [["a full moon", 0.0, 1.0, 0.0], ["dusk", 0.5, 0.0, 0.0], ["rain at noon", 1.0, 0.0, 0.8]]:
		lighting.hours["daylight"] = dim[1]
		lighting.hours["moon"] = dim[2]
		lighting.mix["cloud"] = dim[3]
		lighting.enter(catalogue, overlay, "31", true)
		var own: float = float(lighting.current["sun"]) * RenderPath.sun_gain()
		var share: float = (float(lighting.current["sun"]) + float(lighting.current["ambient"]) * 0.5) / (float(noon["sun"]) + float(noon["ambient"]) * 0.5)
		var own_fill: float = float(lighting.current["ambient"]) * fill / (float(noon["ambient"]) * MapLighting.ENHANCED_AMBIENT_CLEAR) \
			* lerpf(MapLighting.ENHANCED_AMBIENT_DUSK, MapLighting.ENHANCED_AMBIENT_DAY, share)
		check(own > 0.1 and absf(lighting.sun.light_energy - own) < 0.01 and absf(lighting.environment.ambient_light_energy - own_fill) < 0.01,
			"day: %s takes nothing of the clear day's strength: %.2f of %.2f, fill %.2f of %.2f" % [dim[0], lighting.sun.light_energy, own,
				lighting.environment.ambient_light_energy, own_fill])
	lighting.mix = clear_sky
	settle_light(lighting)
	lighting.enter(catalogue, overlay, "30", true)
	check(absf(lighting.sun.light_energy - day) < 0.01,
		"day: from a cave's mouth the world outside is as bright as standing in it: %.2f of %.2f" % [lighting.sun.light_energy, day])
	for way: Array in [["31", "33"], ["33", "31"], ["31", "3"], ["3", "31"],
			["31", "30"], ["30", "31"], ["30", "3"], ["3", "30"]]:
		lighting.enter(catalogue, overlay, str(way[0]), true)
		lighting.enter(catalogue, overlay, str(way[1]))
		var sun: float = lighting.sun.light_energy
		var ambient: float = lighting.environment.ambient_light_energy
		var rock: float = rock_light(lighting)
		var sun_step: float = 0.0
		var rock_step: float = 0.0
		var fill_step: float = 0.0
		for frame: int in range(120):
			lighting.advance(1.0 / 60.0)
			sun_step = maxf(sun_step, absf(lighting.sun.light_energy - sun))
			rock_step = maxf(rock_step, absf(rock_light(lighting) - rock))
			fill_step = maxf(fill_step, absf(lighting.environment.ambient_light_energy - ambient))
			sun = lighting.sun.light_energy
			rock = rock_light(lighting)
			ambient = lighting.environment.ambient_light_energy
		check(sun_step < day * 0.1 and rock_step < day * 0.1 and fill_step < fill * 0.1,
			"day: walking from %s to %s the light eases and never jumps: sun %.3f and rock %.3f of %.2f, fill %.3f of %.2f" % [way[0], way[1], sun_step, rock_step, day, fill_step, fill])
	house_day_checks(lighting, catalogue, overlay)
	wood_house_checks(lighting, catalogue, overlay)
	lighting.bind(null, null)
	clock.free()
	GraphicsSettings.set_live_atmosphere("classic")
	lighting.refresh_lighting()


func wood_house_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	check(is_equal_approx(MapLighting.gloom_beyond(BakedRooms.ROOFED, catalogue, overlay, "22"), 0.55)
			and MapLighting.gloom_beyond(BakedRooms.ROOFED, catalogue, overlay, "20") == 0.0,
		"only a house whose door leads into a gloomy wood has gloom beyond it")
	for eye: bool in [false, true]:
		lighting.first_person = eye
		lighting.enter(catalogue, overlay, "23", true)
		lighting.in_instance = false
		lighting.snap(lighting.sky)
		var standing: float = lighting.sun.light_energy
		lighting.enter(catalogue, overlay, "21", true)
		lighting.in_instance = false
		lighting.snap(lighting.sky)
		var plain: float = lighting.sun.light_energy
		lighting.enter(catalogue, overlay, "22", true)
		lighting.in_instance = true
		lighting.snap(lighting.sky)
		var seen: float = outside_light(lighting)
		check(standing > 0.05 and standing < plain * 0.95, "wood: the gloom darkens the land you stand in: %.2f of %.2f" % [standing, plain])
		check(absf(seen - standing) < standing * 0.05, "wood: the land seen from the house has the gloom of standing in it, eye %s: %.2f of %.2f" % [eye, seen, standing])
		lighting.enter(catalogue, overlay, "20", true)
		lighting.in_instance = true
		lighting.snap(lighting.sky)
		check(absf(outside_light(lighting) - plain) < plain * 0.05, "wood: an ordinary house keeps its land as bright as ever: %.2f of %.2f" % [outside_light(lighting), plain])
	for eye: bool in [false, true]:
		lighting.first_person = eye
		for pair: Array in [["22", "23"], ["20", "21"]]:
			var inside: String = pair[0]
			var land: String = pair[1]
			lighting.enter(catalogue, overlay, land, true)
			lighting.in_instance = false
			lighting.snap(lighting.sky)
			var out_value: float = outside_light(lighting)
			lighting.enter(catalogue, overlay, inside, true)
			lighting.in_instance = true
			lighting.snap(lighting.sky)
			var in_value: float = outside_light(lighting)
			var low: float = minf(in_value, out_value) * 0.95
			var high: float = maxf(in_value, out_value) * 1.05
			for way: Array in [[inside, land, false], [land, inside, true]]:
				lighting.enter(catalogue, overlay, str(way[0]), true)
				lighting.in_instance = not bool(way[2])
				lighting.snap(lighting.sky)
				lighting.enter(catalogue, overlay, str(way[1]))
				lighting.in_instance = bool(way[2])
				for frame: int in range(120):
					lighting.advance(1.0 / 60.0)
					var now: float = outside_light(lighting)
					check(now >= low and now <= high, "wood: walking %s to %s the land's light stays between the two rooms, eye %s: %.3f of %.3f to %.3f" % [way[0], way[1], eye, now, low, high])
	lighting.first_person = false
	lighting.in_instance = false
