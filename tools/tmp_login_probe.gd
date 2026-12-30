extends "res://tools/long_frames_probe.gd"

func counts() -> Array[int]:
	return [app.window.created_count, app.window.local_spaces.spaces_built]

func watch(name: String, frames: int) -> void:
	var before := counts()
	for n: int in frames:
		await process_frame
		var last: Dictionary = app.window.budget.last_frame
		var ms := int(last.get("frame_usec", 0)) / 1000
		var now := counts()
		if ms < 40:
			before = now
			continue
		var noted: Dictionary = last.get("noted", {})
		var names: Array = noted.keys()
		names.sort_custom(func(a: Variant, b: Variant) -> bool: return int(noted[a]) > int(noted[b]))
		print("LONG %s n=%d ms=%d rooms=%d spaces=%d :: %s" % [name, n, ms, now[0] - before[0], now[1] - before[1],
			", ".join(names.slice(0, 22).map(func(part: Variant) -> String: return "%s %.0f" % [part, int(noted[part]) / 1000.0]))])
		before = now

func settled() -> void:
	var quiet := 0
	var frames := 0
	while quiet < 120 and frames < 20000:
		await process_frame
		frames += 1
		quiet = 0 if not app.window.settled() or app.window.scene_waiting() or app.hud.minimap.preparing() or not app.window.pending.is_empty() else quiet + 1
	print("QUIET frames=%d" % frames)

func write_drawn(name: String) -> void:
	var file := FileAccess.open(HeadlessWorld.argument("drawn", "") + "-" + name, FileAccess.WRITE)
	var out := PackedStringArray()
	for id: String in app.window.views:
		var lines := PackedStringArray()
		digest_node(app.window.views[id], app.window.views[id], "", lines)
		for line: String in lines:
			out.append("room %s %s" % [id, line])
	for space: StringName in app.window.local_spaces.space_roots:
		var root: Node3D = app.window.local_spaces.space_roots[space]
		var lines := PackedStringArray()
		digest_node(app.window, root, "", lines)
		for line: String in lines:
			out.append("space %s %s" % [space, line])
	var walls: SideDraw = app.window.sides
	for tile: Vector4i in walls.built:
		var lines := PackedStringArray()
		digest_node(app.window, walls.built[tile], "", lines)
		for line: String in lines:
			out.append("wall %s %s" % [tile, line])
	var ground := app.catalogue.layout.ground
	for id: String in ground.building_approaches:
		out.append("approach %s %s" % [id, ground.building_approaches[id]])
	for id: String in ground.building_sockets:
		out.append("socket %s %s" % [id, ground.building_sockets[id]])
	for id: Variant in app.catalogue.room_table.ids().slice(0, 6000):
		out.append("minimap %s %s" % [id, str(Minimap.room_look(app.hud.minimap.source, str(id), false))])
	out.sort()
	file.store_string("\n".join(out))
	print("DRAWN %s lines=%d" % [name, out.size()])

func signatures() -> Dictionary:
	var found := {}
	for space: StringName in app.window.local_spaces.space_roots:
		found[space] = app.window.local_spaces.space_roots[space].drawn_signature
	return found

func timed(name: String, work: Callable) -> void:
	var before := counts()
	var from := Time.get_ticks_usec()
	work.call()
	var now := counts()
	print("CALL %s ms=%d rooms=%d spaces=%d" % [name, (Time.get_ticks_usec() - from) / 1000, now[0] - before[0], now[1] - before[1]])

func take_profile() -> void:
	app.profile = app.profile.merged({"mode": "explorer"}, true)
	app.discovery.refresh_discovery(true)

func run() -> void:
	create_timer(1200.0).timeout.connect(func() -> void: quit(2))
	InstanceSurround.threaded = true
	if not await load_world(local_reference("1")):
		return
	begin_stats()
	var order := HeadlessWorld.argument("order", "position")
	var fill := RoomFill.kept_on(app.catalogue)
	var waited := 0
	while waited < 20000 and ((fill != null and fill.filling()) or app.hud.minimap.preparing() or waited < 200):
		await process_frame
		waited += 1
	print("SETTLED frames=%d filling=%s minimap=%s" % [waited, fill != null and fill.filling(), app.hud.minimap.preparing()])
	var home := app.catalogue.layout.centre_of("117080")
	var near: Array = []
	for id: String in app.catalogue.room_table.ids():
		if app.catalogue.layout.frame_of(id) == app.catalogue.layout.frame_of("117080"):
			near.append([app.catalogue.layout.centre_of(id).distance_squared_to(home), id])
	near.sort()
	var count := 0
	for row: Array in near.slice(0, int(HeadlessWorld.argument("known", "500"))):
		app.knowledge.record_visit(app.catalogue, str(row[1]), "live")
		count += 1
	print("KNOWN ", count, " mode ", app.profile.get("mode"), " enabled ", DiscoveryPolicy.of(app.catalogue).enabled, " at ", app.window.current)
	if order == "position":
		timed("position", go.bind("117080"))
		timed("profile", take_profile)
	else:
		timed("profile", take_profile)
		timed("position", go.bind("117080"))
	await watch("login", 400)
	print("AFTER enabled ", DiscoveryPolicy.of(app.catalogue).enabled, " at ", app.window.current, " views ", app.window.views.size(), " roots ", app.window.local_spaces.space_roots.size())
	await settled()
	write_drawn("login")
	var was := signatures()
	timed("same", take_profile)
	await watch("same", 400)
	var now := signatures()
	var changed := 0
	for space: StringName in now:
		changed += int(was.get(space) != now[space])
	await settled()
	write_drawn("same")
	print("SIGNATURES same: roots %d changed %d" % [now.size(), changed])
	quit(0)
