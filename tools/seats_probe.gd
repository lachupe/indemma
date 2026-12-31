extends SceneTree

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const LapSpy = preload("res://tools/lap_spy.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.layers(""))
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var traced: bool = HeadlessWorld.argument("trace") == "1"
	var pictures: Array[Resource] = []
	if HeadlessWorld.argument("pictures") == "1":
		for path: String in CaveWallArt.pictures():
			if ResourceLoader.exists(path):
				pictures.append(load(path))
	print("PICTURES held=%d mode=%s" % [pictures.size(), KitLoad.mode])
	var turns: int = 3 if traced else 4
	for id: String in HeadlessWorld.argument("rooms").split(",", false):
		if not catalogue.drawn(id):
			print("NOT DRAWN %s" % id)
			continue
		for turn: int in range(turns):
			var view := MapRoomView.new()
			view.miniature = catalogue.layout.realised(id)
			root.add_child(view)
			view.build_map_room(catalogue, overlay, id, buildings)
			RoomMaterials.dress(view, catalogue, overlay)
			var laying := PropLaying.new(view, catalogue, overlay)
			view.laying = laying
			var total: float = 0.0
			var longest: float = 0.0
			var steps: int = 0
			var spy: bool = traced and turn == turns - 1
			while laying.phase != PropLaying.Phase.DONE:
				var what: String = PropLaying.Phase.keys()[laying.phase]
				var at: int = laying.reached
				var name: String = ""
				if laying.phase == PropLaying.Phase.ITEMS and at < laying.order.size():
					name = str(laying.items[laying.order[at]]["prop"])
				elif laying.phase == PropLaying.Phase.EXACT and at < laying.exact.size():
					name = str(laying.exact[at]["prop"])
				elif laying.phase == PropLaying.Phase.HANG and at < laying.group.get_child_count():
					name = str(laying.group.get_child(at).name)
				LapSpy.on = spy
				LapSpy.start()
				var from: int = Time.get_ticks_usec()
				laying._step(from + 3000)
				var took: float = (Time.get_ticks_usec() - from) / 1000.0
				var top: String = LapSpy.top(14) if spy else ""
				LapSpy.on = false
				total += took
				steps += 1
				longest = maxf(longest, took)
				if turn > 0 and took > (6.0 if spy else 5.0):
					print("STEP %s turn=%d %s %d %s ms=%.1f %s" % [id, turn, what, at, name, took, top])
			view.laying = null
			print("ROOM %s turn=%d ms=%.1f steps=%d longest=%.1f" % [id, turn, total, steps, longest])
			view.free()
	quit(0)
