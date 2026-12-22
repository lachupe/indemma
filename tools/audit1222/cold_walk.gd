extends SceneTree
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const WALK: int = 400

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for switch: Dictionary in PerformanceSwitches.SWITCHES:
		OS.set_environment(str(switch["env"]), "1")
	var loaded: BakedMapLoad.Loaded = HeadlessWorld.load(HeadlessWorld.require(), HeadlessWorld.layers())
	if not loaded.error.is_empty():
		print(loaded.error); quit(1); return
	var map: MapCatalogue = loaded.catalogue
	var home: String = HeadlessWorld.argument("room", "6321")
	var fill: RoomFill = RoomFill.of(map)
	fill.start(map, loaded.overlay, home)
	fill.fill_now()
	var walk: Array[String] = [home]
	var seen: Dictionary = {home: true}
	var at: int = 0
	while at < walk.size() and walk.size() < WALK:
		for direction: Variant in map.exits_of(walk[at]):
			for to: Variant in (map.exits_of(walk[at])[direction] as Dictionary).get("outgoing", []):
				if walk.size() < WALK and not seen.has(str(to)) and map.drawn(str(to)):
					seen[str(to)] = true
					walk.append(str(to))
		at += 1
	for pass_at: int in 3:
		var phases := RoomPhases.new()
		var took: Array[float] = []
		for id: String in walk:
			var from: int = Time.get_ticks_usec()
			var view := MapRoomView.new()
			root.add_child(view)
			view.phases = phases
			phases.begin()
			view.build_map_room(map, loaded.overlay, id, null)
			view.free()
			took.append((Time.get_ticks_usec() - from) / 1000.0)
		var sum: float = 0.0
		for each: float in took: sum += each
		took.sort()
		print("COLD pass %d: mean %.3f median %.3f p95 %.3f worst %.3f ms a room | %s" % [pass_at, sum / walk.size(), took[walk.size() / 2],
			took[walk.size() * 95 / 100], took[-1], phases.mean_words()])
	print("COLD done")
	quit(0)
