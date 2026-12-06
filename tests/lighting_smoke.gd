# tier: map
extends "res://tests/test_support.gd"

# What a room stands under, and what that does to the light.
#
#   ./run.sh --headless --script tests/lighting_smoke.gd
#   ./run.sh --headless --script tests/lighting_smoke.gd -- --map=/path/to/arda.xml
#
# The fixture rooms are enough for every rule; a real map, when one is supplied, is only
# checked for the counts -- that the three skies all occur and that a city is not uniformly
# one of them.

const MapSource = preload("res://tests/map_source.gd")
var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room(id: String, terrain: String, description: String = "", sundeath: String = "",
		position: Array = [0, 0, 0]) -> Dictionary:
	return {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": [description], "sundeath": [sundeath]},
		"exits": {}}

func run() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("1", "FIELD", "A meadow under the sky.", "SUNDEATH", [0, 0, 0]))
	catalogue.index_room(room("2", "CITY", "Houses line the street.", "SUNDEATH", [2, 0, 0]))
	catalogue.index_room(room("3", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [4, 0, 0]))
	catalogue.index_room(room("4", "TUNNEL", "A narrow way through the earth.", "NO_SUNDEATH", [6, 0, 0]))
	# The case the terrain cannot answer: the dwarves' cities are CITY on the map and
	# tunnels in the text.
	catalogue.index_room(room("5", "CITY", "This hall was hewn from the living rock.", "NO_SUNDEATH", [8, 0, 0]))
	# A ceiling is a roof, not rock: a third of the map's indoor rooms mention one.
	catalogue.index_room(room("6", "INDOORS", "Smoke-blackened beams run along the low ceiling of the kitchen.", "NO_SUNDEATH", [10, 0, 0]))
	catalogue.index_room(room("7", "CITY", "A vaulted ceiling arches over the guild's hall.", "SUNDEATH", [12, 0, 0]))
	catalogue.index_room(room("8", "INDOORS", "This chamber was carved into the rock of the hill.", "NO_SUNDEATH", [14, 0, 0]))
	var overlay := MapOverlay.new()

	check(SkyRule.on(catalogue, overlay).sky("1") == SkyRule.OPEN, "A field is open sky")
	check(SkyRule.on(catalogue, overlay).sky("2") == SkyRule.OPEN, "A street is open sky")
	check(SkyRule.on(catalogue, overlay).sky("3") == SkyRule.ROOFED, "A shop is under a roof")
	check(SkyRule.on(catalogue, overlay).sky("4") == SkyRule.UNDERGROUND, "A tunnel is under rock")
	check(SkyRule.on(catalogue, overlay).sky("5") == SkyRule.UNDERGROUND, "A hewn city hall is under rock")
	check(SkyRule.on(catalogue, overlay).sky("6") == SkyRule.ROOFED, "A kitchen with a ceiling is under a roof, not rock")
	# Since the proofreading's B1 (2026-10-03) the sun flag is a fact: a vaulted hall the map flags SUNDEATH is open.
	check(SkyRule.on(catalogue, overlay).sky("7") == SkyRule.OPEN, "A vaulted city hall the map flags SUNDEATH is open sky")
	check(SkyRule.on(catalogue, overlay).sky("8") == SkyRule.UNDERGROUND, "A chamber carved into the rock is under rock")
	check(MapPresentation.roofed_city(catalogue, "7"), "and still counts as inside for the house fronts")

	# A reader's correction outranks every rule, and a typo is refused rather than ignored.
	check(OverlaySchema.patch_error({"sky": "underground"}).is_empty(), "sky is an overlay field")
	check(not OverlaySchema.patch_error({"sky": "cellar"}).is_empty(), "An unknown sky is rejected")
	overlay.data["rooms"]["1"] = {"sky": "underground"}
	check(SkyRule.on(catalogue, overlay).sky("1") == SkyRule.UNDERGROUND, "An authored sky wins")
	overlay.data["rooms"].erase("1")

	var lighting := MapLighting.new()
	root.add_child(lighting)
	await process_frame

	lighting.enter(catalogue, overlay, "4", true)
	check(lighting.sky == SkyRule.UNDERGROUND, "Relocation enters the room's sky")
	check(is_zero_approx(lighting.sun.light_energy) and lighting.sun.shadow_caster_mask == 0, "No sun underground, and no shadow pass for it")
	check(lighting.darkness() == 1.0, "The distant map goes out underground")
	# light: the carried light under rock is a soft warmth now, not a hot spot, and the room
	# is lit by its fill instead.
	check(lighting.lantern.visible and lighting.lantern.light_energy > 0.3 and lighting.lantern.light_energy < 1.2,
		"A soft carried light underground: %.2f" % lighting.lantern.light_energy)
	check(lighting.lantern.omni_attenuation < MapLighting.LANTERN_FALLOFF_OPEN,
		"and it falls off gently under rock: %.2f" % lighting.lantern.omni_attenuation)
	# light: the underground fill is what keeps the room readable.
	var under_ambient: float = lighting.environment.ambient_light_energy
	check(under_ambient >= 0.35 and under_ambient < float(MapLighting.SKIES[SkyRule.OPEN]["ambient"]),
		"Underground the room is lit by a readable fill, darker than outside: %.2f" % under_ambient)
	check(lighting.environment.fog_density <= 0.008, "and the rock's haze is thin enough to read through")
	check(lighting.environment.fog_enabled and lighting.environment.fog_density > 0.0, "Fog closes in underground")

	# The zoom has no say in the light (the user, 2026-10-02: "The lighting shouldn't change when you zoom out"):
	# the travel zoom's 61, a far wheel and the map-reading zoom all keep the cellar's light.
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
	# Underground the tiles go out into the rock just past the rooms drawn in detail (FIX.150):
	# through the eyes those stop after EYES_REACH_INSIDE cells, and a lit plan seven rooms past
	# the end of what is drawn reads as a hall's far end opening onto a big space.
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

	# A step through a door blends: the same frame must not arrive, and a second of them must.
	lighting.enter(catalogue, overlay, "1")
	lighting.advance(0.016)
	check(lighting.sun.light_energy > 0.0, "Stepping out starts the sun returning")
	check(lighting.sun.light_energy < float(MapLighting.SKIES[SkyRule.OPEN]["sun"]) * RenderPath.sun_gain() * 0.5,
		"One frame does not finish the change")
	for frame: int in range(240):
		lighting.advance(0.016)
	check(absf(lighting.sun.light_energy - float(MapLighting.SKIES[SkyRule.OPEN]["sun"]) * RenderPath.sun_gain()) < 0.01,
		"The light arrives at the room's sky")
	check(lighting.darkness() < 0.01 and is_zero_approx(lighting.environment.fog_density), "Above ground the map is clear")

	lighting.carry(Vector3(10.0, 0.0, -4.0))
	check(lighting.lantern.position == Vector3(10.0, 2.0, -4.0), "The carried light hangs above the character")

	# A room lights itself where the sun does not reach it, and does not where it does.
	for id: String in ["1", "3", "4"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		await process_frame
		var lamps: Array[Node] = view.find_children("RoomLamp", "OmniLight3D", true, false)
		# light: only a roofed room hangs a lamp; open sky and rock have none.
		check(lamps.size() == (1 if id == "3" else 0), "Room %s lamp count" % id)
		for lamp: Node in lamps:
			check(not (lamp as OmniLight3D).shadow_enabled, "Room lamps cast no shadow")
		view.queue_free()

	await lamp_checks(lighting, catalogue, overlay)
	steady_checks(lighting, catalogue, overlay)
	await mouth_checks(lighting)
	enclosure_checks()
	pocket_checks()
	water_checks()
	dark_sight_checks(lighting, catalogue, overlay)
	gloom_checks(lighting, catalogue, overlay)
	backdrop_checks(lighting, catalogue, overlay)
	await shadow_checks(lighting, catalogue, overlay)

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
		var world := MapCatalogue.new()
		check(world.load_map(map_path), world.error)
		if world.error.is_empty():
			var world_overlay := MapOverlay.new()
			check(OverlayMerge.load_files(world_overlay, MapOverlay.DEFAULTS, world), world_overlay.error)
			var counts: Dictionary[String, int] = {}
			for id: String in world.rooms:
				var found: String = SkyRule.on(world, world_overlay).sky(id)
				counts[found] = int(counts.get(found, 0)) + 1
			print("Skies over %d rooms: %s" % [world.rooms.size(), counts])
			for name: String in MapLighting.SKIES:
				check(int(counts.get(name, 0)) > 0, "The map contains rooms with the %s sky" % name)
			check(int(counts[SkyRule.OPEN]) > world.rooms.size() / 2, "Most of the world is still outdoors")
			# A region wholly under the ground says so in regions.json, or its halls come out
			# lit like shops: Moria's rooms are INDOORS on the map, their prose does not always
			# mention rock, and nothing beside them is cave terrain either.
			# light: a city or indoor room walled in by rock is under rock too, so a dwarven
			# city's passage no longer swings between darkness and daylight at every step.
			var islands: int = 0
			for id: String in world.rooms:
				if not world.field(id, "terrain", "") in ["CITY", "INDOORS"]: continue
				if world.field(id, "sundeath", "") == "SUNDEATH": continue
				if SkyRule.on(world, world_overlay).sky(id) == SkyRule.UNDERGROUND: continue
				if not str(world_overlay.resolve(world, id).get("sky", "")).is_empty(): continue
				var rock: int = 0
				var ground: int = 0
				var seen: Dictionary[String, bool] = {id: true}
				for direction: String in ["north", "east", "south", "west", "up", "down"]:
					for other: String in ExitRule.of_room(world.rooms, id, direction):
						if seen.has(other): continue
						seen[other] = true
						if SkyRule.on(world, world_overlay).rock_of(other): rock += 1
						elif not world.field(other, "terrain", "") in ["CITY", "INDOORS"]: ground += 1
				if rock >= 2 and rock > ground:
					islands += 1
					print("  still between rock: %s %s" % [id, world.rooms[id].get("name", "")])
			print("City or indoor rooms left between rock rooms: %d" % islands)
			check(islands == 0, "%d city or indoor rooms stand between rock rooms under another sky" % islands)
			for region: String in ["moria", "goblin_caves"]:
				var lit: int = 0
				var stated: Array[String] = []
				for id: String in world.rooms:
					if world_overlay.region_of(world, id) != region: continue
					# A room the map flags SUNDEATH is open whatever its region states (B1: Zirakzigil's peak).
					if world.field(id, "sundeath", "") == "SUNDEATH": continue
					# A room the hand states a sky for is drawn as it says, not as its region does
					# (SkyRule.sky(): "A room's own `sky` in the overlay has the last word"). 5e6241b2b
					# (2026-10-10, "Place readings P3: the room-moving lines ... applied", the user's
					# answer 1 of 2026-10-10, "Apply them") read the Forest Clearing of goblin-town
					# (9340, mume:4299876) -- a barren spot whose words give "the lack of trees" --
					# as the clearing its place's line says and wrote `sky: open` for it
					# (archive: tasks/place-readings/APPLY-2026-10-10.md (git tag docs-archive-2026-10-21), "goblin-town-15758418 |
					# Forest Clearing | ... | underground -> open | applied (P3-moves)"). Its
					# region's `underground` no longer holds that one room; every other room of
					# both regions still has to stand under rock.
					var own: Dictionary = world_overlay.data["rooms"].get(id, {})
					if own.has("sky"):
						stated.append("%s %s (%s)" % [id, world.rooms[id].get("name", ""), str(own["sky"])])
						continue
					if SkyRule.on(world, world_overlay).sky(id) != SkyRule.UNDERGROUND: lit += 1
				check(lit == 0, "%s has %d rooms that are not under rock" % [region, lit])
				if not stated.is_empty():
					print("  %s: %d room%s the hand states a sky for: %s" % [region, stated.size(),
						"" if stated.size() == 1 else "s", ", ".join(stated)])
			world_pocket_checks(world, world_overlay)
			await world_floor_checks(world, world_overlay)

	print("Lighting smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func linked(id: String, terrain: String, description: String, sundeath: String, position: Array,
		ways: Dictionary) -> Dictionary:
	var entry: Dictionary = room(id, terrain, description, sundeath, position)
	for direction: String in ways:
		entry["exits"][direction] = {"flags": ["EXIT"], "outgoing": [ways[direction]]}
	return entry

## light: the room lamps stay under the renderer's limits and never switch. A town of shops,
## eleven by eleven, every room with a lamp: however the character walks, few lamps are lit,
## none reaches past its side neighbours, and each one's strength moves smoothly.
func lamp_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var diagonal: float = sqrt(2.0 * pow(Grid.SIZE / 2.0, 2.0) + pow(MapRoomView.LAMP_HEIGHT, 2.0))
	check(MapRoomView.LAMP_RANGE < diagonal, "A room lamp does not reach the diagonal neighbours' floors")
	var town := Node3D.new()
	root.add_child(town)
	var lamps: Array[OmniLight3D] = []
	for x: int in range(-5, 6):
		for z: int in range(-5, 6):
			var view := MapRoomView.new()
			town.add_child(view)
			view.position = Vector3(x * Grid.SIZE, 0.0, z * Grid.SIZE)
			view.build_map_room(catalogue, overlay, "3")
			for lamp: Node in view.find_children("RoomLamp", "OmniLight3D", true, false):
				lamps.append(lamp as OmniLight3D)
				check(not (lamp as OmniLight3D).visible, "A lamp is out when its room is built")
	check(lamps.size() == 121, "Every shop has its lamp")
	lighting.frame(20.0)
	lighting.carry(Vector3.ZERO)
	lighting.snap(SkyRule.ROOFED)
	var lit: int = 0
	for lamp: OmniLight3D in lamps:
		if lamp.visible: lit += 1
	check(lit > 0 and lit <= 24, "Only the lamps near the character are lit: %d" % lit)
	# A walk three rooms east, a frame at a time: nothing jumps and nothing is switched on or
	# off at strength.
	var before: Dictionary = {}
	for lamp: OmniLight3D in lamps: before[lamp] = lamp.light_energy
	var jumps: int = 0
	var switched: int = 0
	var most: int = 0
	for frame: int in range(180):
		lighting.carry(Vector3(minf(frame, 150) / 150.0 * 3.0 * Grid.SIZE, 0.0, 0.0))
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
	# Pulled back, the lamps stay as they were: the zoom has no say in the light.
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
	# A step from one room under rock to the next changes nothing: no switch, no dip.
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

## A light that has arrived is not applied again every frame (MapLighting, "Applying only what changed"): a
## counter of apply() stays nearly still, what the frames leave is what a full apply() gives, the dome drifts on,
## and a change -- the zoom, a flash, a step -- is applied in its own frame.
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
	check(lighting.applied == count + 1 and lighting.sun.light_color != MapLighting.SKIES[SkyRule.OPEN]["sun_color"],
		"and so is a flash")
	lighting.flash = 0.0
	count = lighting.applied
	lighting.enter(catalogue, overlay, "3")
	for frame: int in range(10):
		lighting.advance(1.0 / 60.0)
	check(lighting.applied == count + 10, "a step's easing is applied every frame: %d of 10" % (lighting.applied - count))

## light: a city room between rock rooms is under rock, unless the sun is known to reach it
## or open ground is as near.
func enclosure_checks() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(linked("a", "TUNNEL", "A narrow way.", "", [0, 0, 0], {"east": "b"}))
	catalogue.index_room(linked("b", "CITY", "Busy Dwarves do the work which keeps this city alive.", "", [1, 0, 0], {"west": "a", "east": "c"}))
	catalogue.index_room(linked("c", "CITY", "This hall was hewn from the living rock.", "", [2, 0, 0], {"west": "b", "east": "d"}))
	catalogue.index_room(linked("d", "CITY", "A tavern full of pipe smoke.", "", [3, 0, 0], {"west": "c", "east": "e", "north": "g"}))
	catalogue.index_room(linked("e", "CITY", "The passage goes on.", "", [4, 0, 0], {"west": "d", "east": "f"}))
	catalogue.index_room(linked("f", "TUNNEL", "A narrow way.", "", [5, 0, 0], {"west": "e"}))
	catalogue.index_room(linked("g", "TUNNEL", "A narrow way.", "", [3, 1, 0], {"south": "d"}))
	catalogue.index_room(linked("s", "CITY", "A courtyard.", "SUNDEATH", [0, 2, 0], {"west": "t1", "east": "t2"}))
	catalogue.index_room(linked("t1", "CITY", "A hall hewn from the living rock.", "", [-1, 2, 0], {"east": "s"}))
	catalogue.index_room(linked("t2", "CITY", "A hall hewn from the living rock.", "", [1, 2, 0], {"west": "s"}))
	catalogue.index_room(linked("m", "CITY", "A market square.", "", [0, 4, 0], {"west": "u1", "east": "u2", "north": "f1", "south": "f2"}))
	catalogue.index_room(linked("u1", "CITY", "A hall hewn from the living rock.", "", [-1, 4, 0], {"east": "m"}))
	catalogue.index_room(linked("u2", "CITY", "A hall hewn from the living rock.", "", [1, 4, 0], {"west": "m"}))
	catalogue.index_room(linked("f1", "FIELD", "Grass.", "", [0, 5, 0], {"south": "m"}))
	catalogue.index_room(linked("f2", "FIELD", "Grass.", "", [0, 3, 0], {"north": "m"}))
	var overlay := MapOverlay.new()
	check(SkyRule.on(catalogue, overlay).sky("b") == SkyRule.UNDERGROUND, "A city room between a tunnel and a hewn hall is under rock")
	check(SkyRule.on(catalogue, overlay).sky("d") == SkyRule.UNDERGROUND, "A tavern off a hewn passage is under rock")
	check(SkyRule.on(catalogue, overlay).sky("e") == SkyRule.UNDERGROUND, "and so is the next stretch, one room further")
	check(SkyRule.on(catalogue, overlay).sky("s") != SkyRule.UNDERGROUND, "A room the sun reaches is not, whatever is beside it")
	check(SkyRule.on(catalogue, overlay).sky("m") != SkyRule.UNDERGROUND, "Nor one with as much open ground beside it as rock")
	overlay.data["rooms"]["d"] = {"sky": "roofed"}
	check(SkyRule.on(catalogue, overlay).sky("d") == SkyRule.ROOFED, "An authored sky still wins")

## sky: a small pocket of city or indoor rooms whose every way out leads to rock, or back into
## the pocket, is under rock too, where it would otherwise be open ground: the Wool-Workers
## off Kizdin Crafts. A roofed room in one keeps its roof, a pocket with a way out to open
## ground or grown past POCKET_ROOMS is left alone, and a stated sky still has the last word,
## its own or a neighbour's.
func pocket_checks() -> void:
	var catalogue := MapCatalogue.new()
	# A hewn hall, a workshop off it with nothing about rock in its words, and a dead end
	# behind the workshop: the workshop has one rock neighbour, which enclosed_by_rock()
	# does not count as walled in.
	catalogue.index_room(linked("k", "CITY", "This hall was hewn from the living rock.", "NO_SUNDEATH", [0, 0, 0], {"east": "w"}))
	catalogue.index_room(linked("w", "CITY", "Wool is carded and spun here.", "", [1, 0, 0], {"west": "k", "east": "v", "north": "r"}))
	catalogue.index_room(linked("v", "CITY", "Looms stand along the walls.", "", [2, 0, 0], {"west": "w"}))
	catalogue.index_room(linked("r", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [1, 1, 0], {"south": "w"}))
	# The same off a tunnel, but with a way out to a field.
	catalogue.index_room(linked("k2", "TUNNEL", "A narrow way.", "", [0, 4, 0], {"east": "x"}))
	catalogue.index_room(linked("x", "CITY", "A yard.", "", [1, 4, 0], {"west": "k2", "east": "g"}))
	catalogue.index_room(linked("g", "FIELD", "Grass.", "", [2, 4, 0], {"west": "x"}))
	# A string of seven plain city rooms off a tunnel: too many to be a corner of anything.
	catalogue.index_room(linked("k3", "TUNNEL", "A narrow way.", "", [0, 8, 0], {"east": "p1"}))
	for step: int in range(1, 8):
		var ways: Dictionary = {"west": "k3" if step == 1 else "p%d" % (step - 1)}
		if step < 7: ways["east"] = "p%d" % (step + 1)
		catalogue.index_room(linked("p%d" % step, "CITY", "A plain room.", "", [step, 8, 0], ways))
	# A room the sun reaches, off a tunnel.
	catalogue.index_room(linked("k4", "TUNNEL", "A narrow way.", "", [0, 12, 0], {"east": "y"}))
	catalogue.index_room(linked("y", "CITY", "A light well.", "SUNDEATH", [1, 12, 0], {"west": "k4"}))
	var overlay := MapOverlay.new()
	check(not SkyRule.on(catalogue, overlay).enclosed_by_rock("w"), "sky: the workshop is not walled in by rock by the older rule")
	check(SkyRule.on(catalogue, overlay).sky("w") == SkyRule.UNDERGROUND, "sky: a workshop sealed in by rock is under rock")
	check(SkyRule.on(catalogue, overlay).sky("v") == SkyRule.UNDERGROUND, "sky: and so is the dead end behind it")
	check(SkyRule.on(catalogue, overlay).sky("r") == SkyRule.ROOFED, "sky: a roofed room in the pocket keeps its roof")
	check(SkyRule.on(catalogue, overlay).sky("x") == SkyRule.OPEN, "sky: a pocket with a way out to open ground is open")
	check(SkyRule.on(catalogue, overlay).sky("p1") == SkyRule.OPEN, "sky: seven rooms are too many for a pocket")
	check(SkyRule.on(catalogue, overlay).sky("y") == SkyRule.OPEN, "sky: a room the sun reaches is never in a pocket")
	overlay.data["rooms"]["w"] = {"sky": "open"}
	check(SkyRule.on(catalogue, overlay).sky("w") == SkyRule.OPEN, "sky: a room's stated sky wins over its pocket")
	# A stated sky beside the pocket opens it. The window configures its buildings again after
	# every such edit, which is what forgets the pockets remembered so far.
	overlay.data["rooms"].erase("w")
	overlay.data["rooms"]["k"] = {"sky": "open"}
	MapBuildings.new().configure(catalogue, overlay)
	check(SkyRule.on(catalogue, overlay).sky("w") == SkyRule.OPEN, "sky: a neighbour stated open lets the sky into the pocket")
	overlay.data["rooms"].erase("k")
	MapBuildings.new().configure(catalogue, overlay)
	check(SkyRule.on(catalogue, overlay).sky("w") == SkyRule.UNDERGROUND, "sky: and taking it back closes it again")

## light: a cave's mouth lets the day in. The room at the mouth takes a share of the open sky, the
## room behind it less and the rooms further in none; the daylight standing in the mouth follows the
## day outside; and at night the mouth lets in no more than the rock's own fill.
func mouth_checks(lighting: MapLighting) -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(linked("m1", "CAVERN", "A cave.", "", [0, 40, 0], {"east": "mf", "west": "m2"}))
	catalogue.index_room(linked("mf", "FIELD", "Grass.", "", [1, 40, 0], {"west": "m1"}))
	catalogue.index_room(linked("m2", "CAVERN", "A cave.", "", [-1, 40, 0], {"east": "m1", "west": "m3"}))
	catalogue.index_room(linked("m3", "CAVERN", "A cave.", "", [-2, 40, 0], {"east": "m2"}))
	var overlay := MapOverlay.new()
	check(bool(MapPresentation.boundary(catalogue, overlay, "m1", 2)["mouth"]), "light: the way from a cave to a field is its mouth")
	check(is_equal_approx(MapLighting.mouth_share(catalogue, overlay, "m1"), MapLighting.MOUTH_SHARE),
		"light: the room at a cave's mouth takes a share of the open sky")
	check(is_equal_approx(MapLighting.mouth_share(catalogue, overlay, "m2"), MapLighting.NEAR_MOUTH_SHARE),
		"light: the room behind it a smaller one")
	check(is_zero_approx(MapLighting.mouth_share(catalogue, overlay, "m3")), "light: and the room behind that none")
	var rock: Dictionary = MapLighting.SKIES[SkyRule.UNDERGROUND]
	var day: Dictionary = MapLighting.through_mouth(MapLighting.SKIES[SkyRule.OPEN], MapLighting.MOUTH_SHARE)
	check(float(day["ambient"]) > float(rock["ambient"]) + 0.05 and float(day["darkness"]) < 0.5 and float(day["sun"]) == 0.0,
		"light: by day the mouth brightens the cave's fill and shows the world beyond, with no sun inside: %s" % day["ambient"])
	var night: Dictionary = MapLighting.SKIES[SkyRule.OPEN].duplicate()
	night["sun"] = 0.0
	night["ambient"] = 0.12
	check(is_equal_approx(float(MapLighting.through_mouth(night, MapLighting.MOUTH_SHARE)["ambient"]), float(rock["ambient"])),
		"light: at night the mouth lets in no more than the rock's fill")
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, "m1")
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
	view.queue_free()
	var field := MapRoomView.new()
	root.add_child(field)
	field.build_map_room(catalogue, overlay, "mf")
	await process_frame
	check(field.find_children("MouthLight*", "SpotLight3D", true, false).is_empty(), "light: the field across the mouth has none")
	field.mark_rock()
	var cave := MapRoomView.new()
	root.add_child(cave)
	cave.build_map_room(catalogue, overlay, "m1")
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
	# At the mouth the sun keeps its strength for the world outside and leaves the cave to the rock's own
	# light, which is out there; deep in the cave the sun is out, as it always was; outside it is one light.
	lighting.enter(catalogue, overlay, "m1", true)
	for frame: int in range(120):
		lighting.advance(0.05)
	check(lighting.sun.visible and lighting.sun.light_energy > 0.5 and (lighting.sun.light_cull_mask & RenderLayers.ROCK_LAYER) == 0
		and is_zero_approx(lighting.rock_sun.light_energy), "light: at a cave's mouth the sun lights the world outside and not the rock: %.2f" % lighting.sun.light_energy)
	lighting.enter(catalogue, overlay, "m3", false)
	for frame: int in range(120):
		lighting.advance(0.05)
	check(is_zero_approx(lighting.sun.light_energy) and lighting.sun.shadow_caster_mask == 0
		and lighting.sun.light_cull_mask == RenderLayers.EVERY_LAYER,
		"light: deep in the cave, with nothing outside in sight, the sun is out on every layer as before")
	lighting.enter(catalogue, overlay, "mf", false)
	for frame: int in range(120):
		lighting.advance(0.05)
	check(lighting.sun.light_energy > 0.0 and lighting.sun.light_cull_mask == RenderLayers.EVERY_LAYER
		and is_zero_approx(lighting.rock_sun.light_energy),
		"light: and out under the sky it is one light again")

## sky: water under the rock is under rock. MUME gives an underground lake the terrain of any water,
## so it is told by the body of water it lies in: rock round it and no open country, or its own words
## where no open country lies beside it.
func water_checks() -> void:
	var catalogue := MapCatalogue.new()
	# A lake of two rooms between caves.
	catalogue.index_room(linked("c1", "CAVERN", "A cave.", "", [0, 20, 0], {"east": "l1"}))
	catalogue.index_room(linked("l1", "WATER", "Dark water laps at the rocks.", "", [1, 20, 0], {"west": "c1", "east": "l2"}))
	catalogue.index_room(linked("l2", "WATER", "More of the same black water.", "", [2, 20, 0], {"west": "l1", "east": "c2"}))
	catalogue.index_room(linked("c2", "TUNNEL", "A tunnel.", "", [3, 20, 0], {"west": "l2"}))
	# A river on the plains that says it comes from underground.
	catalogue.index_room(linked("u1", "WATER", "The river spews to the surface from underground here.", "", [0, 24, 0], {"east": "f1"}))
	catalogue.index_room(linked("f1", "FIELD", "Grass.", "", [1, 24, 0], {"west": "u1"}))
	# A pool that says it is subterranean, off a cave.
	catalogue.index_room(linked("u2", "WATER", "A subterranean pool.", "", [0, 28, 0], {"east": "c3"}))
	catalogue.index_room(linked("c3", "CAVERN", "A cave.", "", [1, 28, 0], {"west": "u2"}))
	# Water the map says the sun reaches, off a cave; and a river running past a cave's mouth.
	catalogue.index_room(linked("s1", "WATER", "Bright water.", "SUNDEATH", [0, 32, 0], {"east": "c4"}))
	catalogue.index_room(linked("c4", "CAVERN", "A cave.", "", [1, 32, 0], {"west": "s1"}))
	catalogue.index_room(linked("r1", "WATER", "A river.", "", [0, 36, 0], {"east": "c5", "west": "f2"}))
	catalogue.index_room(linked("c5", "CAVERN", "A cave.", "", [1, 36, 0], {"west": "r1"}))
	catalogue.index_room(linked("f2", "FIELD", "Grass.", "", [-1, 36, 0], {"east": "r1"}))
	var overlay := MapOverlay.new()
	check(SkyRule.on(catalogue, overlay).sky("l1") == SkyRule.UNDERGROUND
		and SkyRule.on(catalogue, overlay).sky("l2") == SkyRule.UNDERGROUND, "sky: a lake between caves is under rock")
	check(SkyRule.on(catalogue, overlay).sky("u1") == SkyRule.OPEN, "sky: a river on the plains is open, whatever it says")
	check(SkyRule.on(catalogue, overlay).sky("u2") == SkyRule.UNDERGROUND, "sky: a pool off a cave that says it is subterranean is under rock")
	check(SkyRule.on(catalogue, overlay).sky("s1") == SkyRule.OPEN, "sky: water the sun reaches is open")
	check(SkyRule.on(catalogue, overlay).sky("r1") == SkyRule.OPEN, "sky: a river past a cave's mouth is open")
	# A stated sky in the lake lets the sky into the rest of it, once the answers are forgotten.
	overlay.data["rooms"]["l1"] = {"sky": "open"}
	MapBuildings.new().configure(catalogue, overlay)
	check(SkyRule.on(catalogue, overlay).sky("l2") == SkyRule.OPEN, "sky: water beside water stated open is open")
	overlay.data["rooms"].erase("l1")
	MapBuildings.new().configure(catalogue, overlay)
	check(SkyRule.on(catalogue, overlay).sky("l2") == SkyRule.UNDERGROUND, "sky: and under rock again without it")

## sky: over the real map, no city or indoor room lit as open ground has only rock beyond it,
## directly or through a small pocket of rooms like it, and the overlay still overrides the
## rule where a reader says otherwise.
func world_pocket_checks(world: MapCatalogue, world_overlay: MapOverlay) -> void:
	var sky: Dictionary[String, String] = {}
	for id: String in world.rooms:
		sky[id] = SkyRule.on(world, world_overlay).sky(id)
	var walled: Array[String] = []
	var pocketed: Array[String] = []
	for id: String in world.rooms:
		if sky[id] != SkyRule.OPEN or not world.field(id, "terrain", "") in ["CITY", "INDOORS"]: continue
		var ways: int = 0
		var to_rock: int = 0
		for direction: String in ["north", "east", "south", "west", "up", "down"]:
			for other: String in ExitRule.of_room(world.rooms, id, direction):
				if not world.rooms.has(other): continue
				ways += 1
				if sky[other] == SkyRule.UNDERGROUND: to_rock += 1
		# A room the map flags SUNDEATH is open whatever is round it (B1: An Opening, the Watchroom off Moria's peak).
		if ways > 0 and ways == to_rock and world.field(id, "sundeath", "") != "SUNDEATH":
			walled.append("%s %s" % [id, world.rooms[id].get("name", "")])
		if world.field(id, "sundeath", "") == "SUNDEATH": continue
		# The same pocket search, by the skies as they came out.
		var group: Array[String] = [id]
		var queue: Array[String] = [id]
		var seen: Dictionary[String, bool] = {id: true}
		var sealed: bool = true
		var rock: int = 0
		while sealed and not queue.is_empty():
			var at: String = queue.pop_front()
			for direction: String in ["north", "east", "south", "west", "up", "down"]:
				for other: String in ExitRule.of_room(world.rooms, at, direction):
					if not world.rooms.has(other) or seen.has(other): continue
					seen[other] = true
					if sky[other] == SkyRule.UNDERGROUND:
						rock += 1
					elif world.field(other, "terrain", "") in ["CITY", "INDOORS"] and world.field(other, "sundeath", "") != "SUNDEATH":
						group.append(other)
						queue.append(other)
					else:
						sealed = false
			sealed = sealed and group.size() <= SkyRule.POCKET_ROOMS
		if sealed and rock > 0:
			pocketed.append("%s %s" % [id, world.rooms[id].get("name", "")])
	print("City or indoor rooms lit open with only rock beyond them: %d, in sealed pockets: %d" % [walled.size(), pocketed.size()])
	check(walled.is_empty(), "sky: city or indoor rooms lit open whose every way out leads to rock: %s" % [walled])
	check(pocketed.is_empty(), "sky: city or indoor rooms lit open in a pocket sealed by rock: %s" % [pocketed])
	# The Wool-Workers, where it was found: under rock now, unless the overlay says open.
	if world.rooms.has("3") and str(world.rooms["3"].get("name", "")) == "Wool-Workers":
		check(sky["3"] == SkyRule.UNDERGROUND, "sky: the Wool-Workers off Kizdin Crafts is under rock")
		world_overlay.data["rooms"]["3"] = {"sky": "open"}
		check(SkyRule.on(world, world_overlay).sky("3") == SkyRule.OPEN, "sky: an overlay sky still overrides the pocket")
		world_overlay.data["rooms"].erase("3")
	else:
		print("  (no Wool-Workers at room 3 in this map; its own check skipped)")

## perf: the sun's shadow reaches only a little past what the camera looks at, and grows as it
## pulls back, up to the old reach; and the ground casts no shadow, only receives one.
func shadow_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	lighting.enter(catalogue, overlay, "1", true)
	var sun: DirectionalLight3D = lighting.sun
	check(sun.shadow_enabled, "perf: the sun still casts shadows")
	lighting.frame(21.0, 28.8)
	check(is_equal_approx(sun.directional_shadow_max_distance, MapLighting.SHADOW_NEAREST),
		"perf: at room framing the shadow reaches %.1f, not 180" % sun.directional_shadow_max_distance)
	# First person: the playground's framing there, with the eye four from what it looks at.
	lighting.frame(12.0, 4.0)
	check(is_equal_approx(sun.directional_shadow_max_distance, MapLighting.SHADOW_NEAREST),
		"perf: in first person it is the nearest reach: %.1f" % sun.directional_shadow_max_distance)
	lighting.frame(60.0, 82.2)
	# The ground at the top of the screen, 1.41 times the eye's distance deep, is still inside
	# the part of the reach where shadows have not begun to fade.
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
	for id: String in ["1", "2", "3", "4"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		var floors: Array[Node] = view.find_children("TerrainSurface", "GeometryInstance3D", true, false)
		check(not floors.is_empty(), "perf: room %s has a floor" % id)
		for ground: Node in floors:
			check((ground as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				"perf: the floor of room %s casts no shadow" % id)
		view.queue_free()
	await process_frame

## perf: no floor of a real room casts a shadow, shaped hills included.
func world_floor_checks(world: MapCatalogue, world_overlay: MapOverlay) -> void:
	var hills: Array[String] = []
	var flat: Array[String] = []
	for id: String in world.rooms:
		var terrain: String = world.field(id, "terrain", "")
		if terrain == "HILLS" and hills.size() < 3 and not TerrainFacts.relief_of(world, id).is_empty():
			hills.append(id)
		elif terrain in ["FIELD", "CITY", "ROAD", "FOREST"] and flat.size() < 4:
			flat.append(id)
		if hills.size() >= 3 and flat.size() >= 4: break
	check(not hills.is_empty(), "perf: the map has shaped hills to look at")
	for id: String in hills + flat:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(world, world_overlay, id)
		var floors: Array[Node] = view.find_children("TerrainSurface", "GeometryInstance3D", true, false)
		check(not floors.is_empty(), "perf: room %s has a floor" % id)
		for ground: Node in floors:
			check((ground as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
				"perf: the floor of room %s (%s) casts no shadow" % [id, world.field(id, "terrain", "")])
		view.queue_free()
	await process_frame

## light: STUB. Sight in the dark is set from the race and changes nothing yet.
## Under a dark wood's roof (a room's `gloom`, Mirkwood's) the open sky's light is dim, green and
## murky at room framing, and back to the survey light once the camera is reading the map; a house in
## the wood is lit as its own sky says.
func gloom_checks(lighting: MapLighting, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	lighting.frame(20.0)
	lighting.enter(catalogue, overlay, "1", true)
	var sun: float = lighting.sun.light_energy
	var ambient: float = lighting.environment.ambient_light_energy
	overlay.data["rooms"]["1"] = {"gloom": 0.85}
	overlay.data["rooms"]["3"] = {"gloom": 0.85}
	check(is_equal_approx(MapLighting.gloom_of(catalogue, overlay, "1"), 0.85) and MapLighting.gloom_of(catalogue, overlay, "3") == 0.0,
		"A dark wood's open ground is gloomy, a house in it is not")
	lighting.enter(catalogue, overlay, "1", true)
	var kept: Vector2 = DarkWood.BY_VIEW[lighting.first_person] as Vector2   # from above lighter (the user, 2026-11-05), still clearly dim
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
	# By view: first person keeps the old darker gloom, orbit and top the lighter; the light eases between them.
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
	overlay.data["rooms"].erase("1")
	overlay.data["rooms"].erase("3")
	lighting.enter(catalogue, overlay, "1", true)

## dark: the rule of the dark (FIX.796 step 1), on every sky and in and out of an instance. Under a roof and under rock the
## background and the haze are not above the luminance of the place's darkest rock under that sky's own fill: what is behind a
## room or at the end of a hall is never lighter than the rock in front of it (MAPEDIT.1251, REQ-64, the grey of MAPEDIT.1257,
## REQ-33). Under rock with no cave's mouth every light from the sky that lights the outside (OUTSIDE_LAYER) is at nothing:
## the surround's ground and the frame's land were sunlit past a hall's end. Under a roof the outside is lit where a way leads out
## to the open sky, and deep under rock it is not.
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
	for sky: String in [SkyRule.ROOFED, SkyRule.UNDERGROUND]:
		var made: Dictionary = MapLighting.SKIES[sky]
		var rock: float = CaveLight.lit(CaveLight.DARKEST_ROCK, made["ambient_color"], float(made["ambient"])).get_luminance()
		for key: String in ["background", "fog_color", "zenith", "horizon"]:
			check((made[key] as Color).get_luminance() <= rock + 0.0001,
				"dark: %s's %s is no lighter than its darkest rock under its fill: %.3f against %.3f" % [sky, key, (made[key] as Color).get_luminance(), rock])
	var deep: float = CaveLight.lit(CaveLight.DARKEST_ROCK, CaveLight.FILL_COLOR, CaveLight.FILL).get_luminance()
	# Every state the light can stand in where the outside is not seen (a sky of SKIES with rock or a roof over it: the open sky
	# has no rock to be held under): in and out of an instance, over a shaft's void and not, under rock and in a shop with no way out.
	for id: String in ["4", "3"]:
		for instance: bool in [false, true]:
			for void_under: bool in [false, true]:
				lighting.enter(catalogue, overlay, id, true)
				lighting.in_instance = instance
				lighting.over_void = void_under and instance
				lighting.snap(lighting.sky)
				var said: String = "%s %s%s" % [lighting.sky, "in an instance" if instance else "in the world", " over a void" if lighting.over_void else ""]
				check(not lighting.outside_seen, "dark: %s the outside is not seen" % said)
				# the place's rock under its fill as it stands now (the environment's own, what flat_light() reads)
				var rock: float = CaveLight.lit(CaveLight.DARKEST_ROCK, lighting.environment.ambient_light_color,
					lighting.environment.ambient_light_energy).get_luminance()
				check(lighting.environment.background_color.get_luminance() <= minf(deep, rock) + 0.0001
					and lighting.environment.fog_light_color.get_luminance() <= minf(deep, rock) + 0.0001,
					"dark: %s the backdrop and the haze are no lighter than the rock under its fill (%.3f): %s, %s" % [said, minf(deep, rock),
						lighting.environment.background_color, lighting.environment.fog_light_color])
				if id != "4":
					continue   # under a roof the room's own window light (the sun's share) lights what it stands on, by design
				# under rock with no mouth no sky's light reaches anything (the carried light is the lantern, an omni: not the sky's)
				var lit_outside: Array[String] = []
				for found: Node in lighting.find_children("*", "DirectionalLight3D", true, false):
					var light := found as DirectionalLight3D
					if light.light_cull_mask & RenderLayers.OUTSIDE_LAYER and light.light_energy > 0.0:
						lit_outside.append("%s %.2f" % [light.name, light.light_energy])
				check(lit_outside.is_empty(), "dark: %s with no mouth nothing lights the outside: %s" % [said, lit_outside])
	lighting.over_void = false
	# The dark of a way in (OpeningDark) is the dark's own: its deep under the fill no lighter than what is behind the rooms.
	check(CaveLight.lit(CaveLight.OPENING_DEEP, CaveLight.FILL_COLOR, CaveLight.FILL).get_luminance() <= CaveLight.BACKDROP.get_luminance(),
		"dark: an opening's deep under the fill is no lighter than the backdrop")
	var deep_material: ShaderMaterial = OpeningDark.flat()
	check(deep_material.get_shader_parameter("deep") == CaveLight.OPENING_DEEP and deep_material.get_shader_parameter("haze") == CaveLight.OPENING_HAZE,
		"dark: every opening's dark reads its colours from CaveLight")
	# The water's own bright terms go with the light: whole at the open sky's noon, a small share under rock.
	var open: Dictionary = MapLighting.SKIES[SkyRule.OPEN]
	var under: Dictionary = MapLighting.SKIES[SkyRule.UNDERGROUND]
	check(is_equal_approx(CaveLight.light_share(float(open["sun"]), open["sun_color"], float(open["ambient"]), open["ambient_color"], open), 1.0),
		"dark: the light's share is whole under the open sky at noon")
	var rock_share: float = CaveLight.light_share(float(under["sun"]), under["sun_color"], float(under["ambient"]), under["ambient_color"], open)
	check(rock_share > 0.0 and rock_share < 0.3, "dark: and a small share under rock: %.2f" % rock_share)
	check(not MapLighting.sees_outside(SkyRule.UNDERGROUND, 0.0, false, catalogue, overlay, "4"), "dark: deep under rock the outside is not seen")
	check(MapLighting.sees_outside(SkyRule.UNDERGROUND, MapLighting.MOUTH_SHARE, false, catalogue, overlay, "4"), "dark: at a cave's mouth it is")
	check(not MapLighting.sees_outside(SkyRule.ROOFED, 0.0, false, catalogue, overlay, "3"), "dark: nor from a shop with no way out to the open sky")
	catalogue.index_room(linked("20", "INDOORS", "A counter and shelves of goods.", "NO_SUNDEATH", [40, 0, 0], {"east": "21"}))
	catalogue.index_room(room("21", "FIELD", "A meadow under the sky.", "SUNDEATH", [42, 0, 0]))
	check(MapLighting.sees_outside(SkyRule.ROOFED, 0.0, false, catalogue, overlay, "20"), "dark: but from a house with a door out to it")
	lighting.in_instance = false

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

## sky: under rock the backdrop and the haze are the dark's own (CaveLight, FIX.796): never lighter than the darkest rock as
## the fill shows it, so far rock only ever goes darker, yet not a flat black; the view pulled back still returns to the
## open-sky look, and a step from rock to the open sky eases over many frames instead of arriving at once.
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
		var other: Color = MapLighting.SKIES[SkyRule.UNDERGROUND][key]
		check(absf(other.get_luminance() - backdrop.get_luminance()) < 0.03, "sky: the underground %s matches the backdrop" % key)
	# Pulled back, the backdrop is the rock's still: the zoom has no say in the light.
	lighting.frame(MapLighting.FAR_ZOOM * 2.0)
	lighting.advance(0.0)
	var pulled: Color = lighting.dome.values["ground_color"]
	check(pulled.is_equal_approx(backdrop), "sky: the view pulled back from under rock keeps the rock's backdrop: %s" % pulled)
	lighting.frame(20.0)
	lighting.advance(0.0)
	# The step out, a 60th of a second at a time.
	var open_ground: Color = MapLighting.SKIES[SkyRule.OPEN]["background"]
	var start: Color = lighting.dome.values["ground_color"]
	var whole: float = Vector3(open_ground.r - start.r, open_ground.g - start.g, open_ground.b - start.b).length()
	lighting.enter(catalogue, overlay, "1")
	var travelled: Array[float] = []
	var presence: Array[float] = []
	for frame: int in range(120):
		lighting.advance(1.0 / 60.0)
		var now: Color = lighting.dome.values["ground_color"]
		travelled.append(1.0 - Vector3(open_ground.r - now.r, open_ground.g - now.g, open_ground.b - now.b).length() / whole)
		presence.append(float(lighting.dome.values["presence"]))
	var halfway: int = travelled.find(travelled.filter(func(t: float) -> bool: return t >= 0.5).front())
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
