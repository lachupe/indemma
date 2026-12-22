# tier: map
extends "res://tests/test_support.gd"

# Lava reads as lava (the user, 2026-10-09: "Pools of lava are dangerous, but not deathtraps. All deathtrap rooms are
# marked by mmapper. That is certain. Btw, lava is not red or glowing, gotta fix that."): LavaPool.
#
#   ./run.sh --headless --script tests/lava_smoke.gd -- --map=$(tools/store_paths.py map)
#
# - Which rooms are lava: by their name (a pool, a lake, a pit of lava or magma), not by a word of lava in their text
#   (the Great Hall "lit by the pools of lava"), nor a cave an old flow left ("Lava River Cave").
# - On the map, laid out as the game lays it: the rooms that are lava are counted; none of them is a deathtrap (only
#   MMapper's DEATHTRAP flag makes one) and every one is drawn.
# - Round a Pool of Lava, built as the window builds it: the pool has its sheet of molten rock over its floor, drawn
#   with the lava shader, unshaded (it glows in the dark), on the rock's layer; molten up to the side another pool
#   lies across and crust at its rim; and a red light low over it, a room lamp (MapLighting fades it by distance),
#   that reaches the rooms beside it. The hall beside it has neither. A bridge over lava has the sheet under its deck.

var failed: bool = false

func run() -> void:
	var names := MapCatalogue.new()
	var given: Dictionary[String, Dictionary] = {
		"1": {"name": "Pool of Lava"}, "2": {"name": "A Lake of Magma"}, "3": {"name": "Lava River Cave"},
		"4": {"name": "Great Hall"}, "5": {"name": "The Lava Pit"}, "6": {"name": "Pit of Molten Rock"}, "7": {"name": "Extinct Volcanic Vent"},
	}
	for id: String in given:
		names.room_table.add(room_record(id, given[id]))
	for id: String in ["1", "2", "5", "6"]:
		check(LavaPool.named(names, id), "%s is lava by its name" % names.rooms[id]["name"])
	for id: String in ["3", "4", "7"]:
		check(not LavaPool.named(names, id), "%s is not lava by its name" % names.rooms[id]["name"])
	var shader: Shader = LavaPool.LavaShader
	check(shader != null, "The lava has a shader")
	# Drawn while the map loads with every other shader of the folder (WarmMaterials.all()), so its first
	# sight in the game compiles nothing.
	var warmed: bool = false
	for material: Material in WarmMaterials.all():
		warmed = warmed or (material is ShaderMaterial and (material as ShaderMaterial).shader == shader)
	check(warmed, "The lava's shader is among those the load warms up")
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		print("lava_smoke: no --map, the names alone")
		end_test(1 if failed else 0)
		return
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		end_test(1)
		return
	var world: MapCatalogue = laid.catalogue
	var visuals: MapOverlay = laid.overlay
	var pools: Array[String] = []
	var said: Array[String] = []
	var traps: Array[String] = []
	var hidden: Array[String] = []
	for id: String in world.room_table.ids():
		if LavaPool.named(world, id):
			pools.append(id)
			if MapPresentation.is_deathtrap(world, id):
				traps.append(id)
			if not world.drawn(id):
				hidden.append(id)
		elif MapPresentation.over_lava(world, id):
			said.append(id)
	pools.sort()
	print("lava_smoke: %d rooms are lava by their name %s; %d more name lava in their text and are not lava" % [pools.size(), pools, said.size()])
	check(pools.size() >= 8 and "116600" in pools and "96690" in pools, "The Pools of Lava are lava: %s" % [pools])
	check(not "115691" in pools, "Lava River Cave, a tunnel an old flow left, is not")
	check(traps.is_empty(), "No room of lava is a deathtrap (only MMapper's flag makes one): %s" % [traps])
	check(hidden.is_empty(), "Every room of lava is drawn: %s" % [hidden])
	if not world.room_table.has("116600"):
		end_test(1 if failed else 0)
		return
	var near := MapWindow.new()
	near.radius = 2
	root.add_child(near)
	near.configure(world, visuals, "116600")
	near.build_all_pending()
	near.update_boundaries()
	var drawn_pools: int = 0
	var spanning: int = 0
	for id: String in near.views:
		var view: MapRoomView = near.views[id]
		var sheet := RoomGroundFrame.ground_node(view).get_node_or_null(LavaPool.SHEET) as MeshInstance3D
		var light := view.get_node_or_null(LavaPool.GLOW) as OmniLight3D
		if not LavaPool.named(world, id):
			# A bridge over lava (the Great Hall's platforms, the Hall of Flame) has it under its deck: looked at below.
			if view.bridge and MapPresentation.over_lava(world, id):
				spanning += 1
				check(sheet != null and sheet.mesh.get_aabb().position.y < -1.0 and light != null,
					"%s %s, a bridge over lava, has the lava under its deck and its glow" % [id, world.room_table.name_of(id)])
				continue
			check(sheet == null and light == null, "%s %s, which is not lava, has no lava and no glow" % [id, world.room_table.name_of(id)])
			continue
		drawn_pools += 1
		check(sheet != null and sheet.mesh != null and (sheet.material_override as ShaderMaterial) != null
			and (sheet.material_override as ShaderMaterial).shader == LavaPool.LavaShader,
			"%s has its sheet of molten rock in the lava's shader" % id)
		check(light != null and light.is_in_group(RenderLayers.LAMP_GROUP) and float(light.get_meta("energy", 0.0)) > 1.0
			and light.light_color.r > light.light_color.g * 2.0 and light.light_color.r > light.light_color.b * 4.0
			and light.omni_range > Grid.SIZE and not light.shadow_enabled,
			"%s has a red light over it, a room lamp that reaches the rooms beside it: %s" % [id, light])
		if sheet == null:
			continue
		check(sheet.layers == (RenderLayers.ROCK_LAYER if view.sky == SkyRule.UNDERGROUND else 1), "%s's lava is on its room's layer: %d" % [id, sheet.layers])
		var box: AABB = sheet.mesh.get_aabb()
		check(box.size.x > Grid.SIZE - 0.1 and box.size.z > Grid.SIZE - 0.1, "%s's lava covers its floor: %s" % [id, box])
		# Just over the floor as it is drawn, wherever that stands (a pool between rooms on other heights).
		var under: int = 0
		for probe: Vector3 in [Vector3.ZERO, Vector3(-6, 0, -6), Vector3(6, 0, 6), Vector3(-6, 0, 6), Vector3(6, 0, -6), Vector3(0, 0, 7), Vector3(7, 0, 0)]:
			var lowest: float = INF
			var faces: PackedVector3Array = sheet.mesh.get_faces()
			for t: int in range(0, faces.size(), 3):
				var hit: Variant = Geometry3D.segment_intersects_triangle(Vector3(probe.x, -60.0, probe.z), Vector3(probe.x, 60.0, probe.z), faces[t], faces[t + 1], faces[t + 2])
				if hit != null:
					lowest = minf(lowest, (hit as Vector3).y)
			var floor_there: float = DrawnGround.in_room(view, probe)
			under += int(lowest == INF or lowest < floor_there + 0.02 or lowest > floor_there + 0.6)
		# Facing up: a sheet wound the other way is not drawn from above (it was not, at first).
		var up_faces: PackedVector3Array = sheet.mesh.get_faces()
		check((up_faces[2] - up_faces[0]).cross(up_faces[1] - up_faces[0]).y > 0.0, "%s's lava faces up" % id)
		check(under == 0, "%s's lava lies just over its floor everywhere: %d of 7 places do not" % [id, under])
		# Molten in the middle; crust at a side nobody of lava lies across, molten up to one where a pool does.
		var colours: PackedColorArray = sheet.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var points: PackedVector3Array = sheet.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var middle: float = 0.0
		var at_side: Array[float] = [1.0, 1.0, 1.0, 1.0]
		for k: int in range(points.size()):
			if points[k].length() < 3.0:
				middle = maxf(middle, colours[k].r)
			var sides: Array[bool] = [points[k].x < -7.9, points[k].z < -7.9, points[k].x > 7.9, points[k].z > 7.9]
			for side: int in range(4):
				if sides[side] and absf(points[k].z if side % 2 == 0 else points[k].x) < 2.5:
					at_side[side] = minf(at_side[side], colours[k].r)
		check(middle > 0.99, "%s's lava is molten in its middle: %.2f" % [id, middle])
		for side: int in range(4):
			var joins: bool = false
			for other: Variant in world.layout.beside(id, side):
				joins = joins or LavaPool.named(world, str(other))
			check((at_side[side] > 0.99) == joins, "%s's lava is %s at its %s side: %.2f" % [id, "molten" if joins else "crust", Grid.SIDES[side], at_side[side]])
	check(drawn_pools >= 2, "Round 116600 the pools are built: %d" % drawn_pools)
	print("lava_smoke: round 116600 %d pools and %d bridges over lava" % [drawn_pools, spanning])
	near.queue_free()
	await process_frame
	var decks: Array[String] = []
	for id: String in world.room_table.ids():
		if not MapPresentation.over_lava(world, id) or LavaPool.named(world, id):
			continue
		for prop: String in visuals.room_props(world, id):
			if MapOverlay.is_span(PropNames.kind_of(prop)):
				decks.append(id)
				break
	decks.sort()
	print("lava_smoke: %d rooms the words make a deck over lava %s" % [decks.size(), decks])
	for deck: String in decks:
		var over := MapWindow.new()
		over.radius = 1
		root.add_child(over)
		over.configure(world, visuals, deck)
		over.build_all_pending()
		var view: MapRoomView = over.views.get(deck)
		var sheet: MeshInstance3D = null if view == null else RoomGroundFrame.ground_node(view).get_node_or_null(LavaPool.SHEET) as MeshInstance3D
		check(view != null and view.bridge and sheet != null and sheet.mesh.get_aabb().position.y < -1.0 and view.has_node(LavaPool.GLOW),
			"%s %s, a deck over lava by its words, is built as a bridge with the lava under its deck and its glow (bridge %s; a new span reading: NEEDS BAKE)"
			% [deck, world.room_table.name_of(deck), view.bridge if view != null else false])
		over.queue_free()
		await process_frame
	print("lava_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
