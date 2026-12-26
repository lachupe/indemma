# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const WEB_KINDS: Array[String] = ["cobweb", "cocoon"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
	var ids: Array[String] = []
	for id: String in loaded.catalogue.room_table.ids():
		if loaded.overlay.room_props(loaded.catalogue, id).any(func(name: String) -> bool: return PropNames.kind_of(name) in WEB_KINDS):
			ids.append(id)
	RockHeld.warm_drawn()
	if "--only" != "":
		ids.assign(["108068", "109697", "107038", "112322"])
	var kept: Dictionary = census(loaded.catalogue, loaded.overlay, ids, true)
	PropSlots.ways_off = true
	var freed: Dictionary = census(loaded.catalogue, loaded.overlay, ids, false)
	var bare_now: Array[String] = []
	var bare_before: Array[String] = []
	var lost: Array[String] = []
	var pieces := Vector2i.ZERO
	for id: String in kept:
		pieces += Vector2i(freed[id], kept[id])
		if kept[id] == 0:
			bare_now.append(id)
		if freed[id] == 0:
			bare_before.append(id)
		elif kept[id] == 0:
			lost.append(id)
	print("tmp1787 shell web rooms %d, pieces without the rule %d, with it %d, bare without %d, bare with %d, lost %d: %s" % [
		kept.size(), pieces.x, pieces.y, bare_before.size(), bare_now.size(), lost.size(), str(lost)])
	end_test(0)

func census(catalogue: MapCatalogue, overlay: MapOverlay, ids: Array[String], timed: bool) -> Dictionary:
	var found: Dictionary = {}
	var costs: Array[Array] = []
	for id: String in ids:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		if view.has_meta(CaveRoomField.SHELL):
			RockHeld.spent = 0
			RockHeld.made_usec = 0
			RockHeld.made.clear()
			MapProps.build(view, catalogue, overlay)
			var dressed: int = RockHeld.spent
			var begun: int = Time.get_ticks_usec()
			RockHeld.hold_room(view)
			var held: int = Time.get_ticks_usec() - begun
			costs.append([dressed + held, dressed, held, id])
			if timed and dressed + held > 3000:
				print("tmp1787 slow room %s: dress %d, room %d, making twins %d: %s" % [id, dressed, held, RockHeld.made_usec, str(RockHeld.made)])
			var count: int = 0
			if view.has_node("Props"):
				for child: Node in view.get_node("Props").get_children():
					count += int(str(child.get_meta("kind", "")) in WEB_KINDS)
			found[id] = count
			if timed and count == 0:
				var job: CaveWebSeats = CaveWebSeats.of(view)
				print("tmp1787 bare %s: ways %d, open %s, found %s, seats %s, why %s" % [id, job.ways, str(view.open_sides), str(job.tmp_seen),
					str(job.seats.map(func(s: Dictionary) -> Array: return [s["crossed"], snappedf(s["position"].x, 0.1), snappedf(s["position"].z, 0.1), snappedf(s["behind"], 0.1),
						RoomArea.dressing_of(view).clears_swing(s["position"], 0.6), PropSlots.in_stairwell(view, s["position"], 0.6)])), CaveWebSeats.why_none(view)])
		view.free()
	if timed:
		var first: Array = costs[0]
		costs.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
		var worst: Array = costs.back()
		print("tmp1787 cost us over %d rooms: median %d, p95 %d, worst %d (room %s, dress %d, room %d), second %d, first run %d (room %s)" % [costs.size(),
			costs[costs.size() >> 1][0], costs[costs.size() * 95 / 100][0], worst[0], worst[3], worst[1], worst[2], costs[costs.size() - 2][0], first[0], first[3]])
	return found
