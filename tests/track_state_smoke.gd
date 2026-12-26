# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

class StubErrors extends Logger:
	var drops: int = 0
	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING and (rationale + code).contains("MumeLink: dropped"):
			drops += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	await test_decoder_and_state()
	test_minimap_marks()
	await test_ground_marks()
	await test_pill_dialogs_and_pk()
	await test_skill_intel_window()
	test_verbs_info_and_room_menu()
	print("track state smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func test_decoder_and_state() -> void:
	var errors := StubErrors.new()
	OS.add_logger(errors)
	var link := MumeLink.new()
	var clock := SessionClock.frozen_at(100.0)
	var state := TrackState.new()
	state.clock = clock.seconds
	root.add_child(state)
	state.listen(link)
	state.note_room("100")

	var room_payload: Dictionary = {
		"kind": "room",
		"tracks": [
			{"who": "a big orc", "enemy": false, "count": 2, "quality": "plain", "bloody": true, "dir": "east", "from": false, "age": "less than 1 hour"},
			{"who": "*Elrond*", "enemy": true, "count": 0, "quality": "vague", "bloody": false, "dir": "west", "from": true, "age": "less than 2 hours"},
		],
	}
	link.receive_package(Protocol.MMAPPER_CHAR_TRACK, JSON.stringify(room_payload))
	check(state.room_tracks.size() == 2, "room tracks decoded through MumeLink")
	check(int(state.room_tracks[1]["count"]) == 0 and bool(state.room_tracks[1]["enemy"]), "plural blank count and enemy preserved")
	check(bool(state.room_tracks[0]["bloody"]) and str(state.room_tracks[0]["dir"]) == "east", "leading bloody track decoded")

	link.receive_package(Protocol.MMAPPER_CHAR_TRACK, '{"kind":"room","tracks":"nope"}')
	check(link.decoder.drops.get(ProtocolDecoder.DROP_BAD_SHAPE, 0) >= 1 and errors.drops >= 1 and state.room_tracks.size() == 2,
		"bad tracks shape dropped and logged before reaching TrackState")

	link.receive_package(Protocol.MMAPPER_CHAR_TRACK, '{"kind":"none"}')
	check(state.room_tracks.is_empty(), "none clears room tracks")

	var trail_payload: Dictionary = {
		"kind": "trail",
		"who": "a wounded orc",
		"enemy": false,
		"quality": "apparent",
		"bloody": true,
		"dir": "east",
		"from": false,
		"age": "less than 1 hour",
	}
	link.receive_package(Protocol.MMAPPER_CHAR_TRACK, JSON.stringify(trail_payload))
	check(state.tracking and state.direction == "east" and state.bloody and state.quality == "apparent",
		"trail updates active hunting state")
	check(is_equal_approx(state.quality_strength(), 1.0), "apparent quality strength is 1.0")
	check(state.active_followed().size() == 1 and str(state.active_followed()[0]["room"]) == "100",
		"trail anchors current room in history")

	link.receive_package(Protocol.MMAPPER_CHAR_TRACK, '{"kind":"follow","dir":"east","pursued":true}')
	clock.advance(10.0)
	state.note_room("101")
	check(state.direction == "east" and state.active_followed().size() == 2,
		"pending follow keeps direction on arrival and appends room")
	state.note_room("102")
	check(state.direction.is_empty() and state.active_followed().size() == 3,
		"unfollowed move clears direction while keeping history")

	clock.advance(150.0)
	var mid: Array[Dictionary] = state.active_followed()
	check(mid.size() == 3 and float(mid[0]["fade"]) > 0.4 and float(mid[0]["fade"]) < 0.6,
		"followed history fades over TTL: %s" % str(mid))
	clock.advance(200.0)
	check(state.active_followed().is_empty(), "followed history prunes past TTL")

	link.receive_package(Protocol.MMAPPER_CHAR_TRACK, JSON.stringify(room_payload))
	link.receive_package(Protocol.MMAPPER_CHAR_TRACK, JSON.stringify(trail_payload))
	state.forget(SessionReaders.IN_VOID)
	check(state.room_tracks.is_empty() and state.tracking, "IN_VOID clears room tracks only")

	state.note_room("103")
	check(state.room_tracks.is_empty(), "room change clears stale room tracks")

	link.receive_package(Protocol.MMAPPER_CHAR_TRACK, '{"kind":"end","why":"found","who":"*Elrond*","enemy":true}')
	check(not state.tracking and state.direction.is_empty() and state.followed_rooms.is_empty()
		and state.end_reason == "found" and state.target == "*Elrond*" and state.target_enemy and state.pill_visible(),
		"end clears trail and sets end notice")
	state.note_room("104")
	check(state.end_reason.is_empty() and not state.pill_visible(), "leaving room clears end notice")

	link.receive_package(Protocol.MMAPPER_CHAR_TRACK, JSON.stringify(trail_payload))
	state.forget(SessionReaders.LINK_DOWN)
	check(not state.tracking and state.target.is_empty() and state.room_tracks.is_empty() and state.followed_rooms.is_empty(),
		"LINK_DOWN resets entire TrackState")

	OS.remove_logger(errors)
	state.queue_free()
	link.free()
	await settle(1)

func test_minimap_marks() -> void:
	var cells: Dictionary = {
		"100": Vector3i(0, 0, 0),
		"101": Vector3i(1, 0, 0),
		"102": Vector3i(2, 0, 0),
		"200": Vector3i(3, 0, 1),
	}
	var cell_of: Callable = func(id: String) -> Vector3i: return cells[id]
	var shown: Callable = func(id: String) -> bool: return cells.has(id)
	var base_data: Dictionary = {
		"tracking": true,
		"current_room": "102",
		"direction": "east",
		"strength": 1.0,
		"bloody": true,
		"followed": [
			{"room": "100", "fade": 0.4, "bloody": false},
			{"room": "101", "fade": 0.7, "bloody": true},
			{"room": "102", "fade": 1.0, "bloody": true},
			{"room": "200", "fade": 1.0, "bloody": true},
		],
		"room_tracks": [
			{"dir": "north", "from": false, "strength": 0.82, "bloody": false},
			{"dir": "north", "from": true, "strength": 0.44, "bloody": true},
			{"dir": "up", "from": false, "strength": 0.64, "bloody": false},
			{"dir": "down", "from": true, "strength": 0.28, "bloody": false},
		],
	}
	var faint_data: Dictionary = base_data.duplicate(true)
	faint_data["strength"] = 0.28
	faint_data["bloody"] = false

	for view: Dictionary in [
		{"size": Vector2(240.0, 240.0), "step": 14.0, "middle": Vector2(2.0, 0.0), "level": 0},
		{"size": Vector2(900.0, 600.0), "step": 28.0, "middle": Vector2(2.0, 0.0), "level": 0},
	]:
		var marks: Dictionary = Minimap.track_marks_for(base_data, view, cell_of, shown)
		var faint: Dictionary = Minimap.track_marks_for(faint_data, view, cell_of, shown)
		var dots: Array = marks["trail_dots"]
		check(dots.size() == 2, "two consecutive same-level followed segments produce trail dots: %d" % dots.size())
		check((dots[0]["colour"] as Color).a < (dots[1]["colour"] as Color).a, "followed trail dots fade with age")
		var arrows: Array = marks["room_arrows"]
		check(arrows.size() == 4, "all four grouped room arrows produced (n out/in, up, down): %d" % arrows.size())
		var n_out := Vector2.ZERO
		var n_in := Vector2.ZERO
		var saw_up: bool = false
		var saw_down: bool = false
		for entry: Dictionary in arrows:
			if entry["dir"] == "north" and not bool(entry["from"]):
				n_out = (entry["points"] as PackedVector2Array)[0]
				check(bool(entry["filled"]), "leading arrow is filled")
			elif entry["dir"] == "north" and bool(entry["from"]):
				n_in = (entry["points"] as PackedVector2Array)[0]
				check(not bool(entry["filled"]), "coming arrow is hollow")
			elif entry["dir"] == "up":
				saw_up = true
			elif entry["dir"] == "down":
				saw_down = true
		check(absf(n_out.x - n_in.x) > 1.0, "paired leading and coming arrows offset laterally")
		check(saw_up and saw_down, "vertical up and down room arrows generated")
		var strong_active: Dictionary = marks["active_arrow"]
		var weak_active: Dictionary = faint["active_arrow"]
		check(not strong_active.is_empty() and float(strong_active["width"]) > float(weak_active["width"]),
			"active arrow stroke scales with quality strength")
		check((strong_active["colour"] as Color).r > (strong_active["colour"] as Color).g * 2.0,
			"bloody active arrow is crimson")
		check((weak_active["colour"] as Color).g > (weak_active["colour"] as Color).b * 1.5,
			"plain active arrow is amber/gold")

	var up_data: Dictionary = base_data.duplicate(true)
	up_data["direction"] = "up"
	var up_marks: Dictionary = Minimap.track_marks_for(up_data,
		{"size": Vector2(240.0, 240.0), "step": 18.0, "middle": Vector2(2.0, 0.0), "level": 0}, cell_of, shown)
	check(str((up_marks["active_arrow"] as Dictionary).get("dir", "")) == "up", "active vertical trail arrow generated")

	var other_level: Dictionary = Minimap.track_marks_for(base_data,
		{"size": Vector2(240.0, 240.0), "step": 18.0, "middle": Vector2(2.0, 0.0), "level": 1}, cell_of, shown)
	check((other_level["room_arrows"] as Array).is_empty() and (other_level["active_arrow"] as Dictionary).is_empty(),
		"different z-level hides current-room arrows")
	var level_zero_other_cur: Dictionary = base_data.duplicate(true)
	level_zero_other_cur["current_room"] = "200"
	var kept_dots: Dictionary = Minimap.track_marks_for(level_zero_other_cur,
		{"size": Vector2(240.0, 240.0), "step": 18.0, "middle": Vector2(2.0, 0.0), "level": 0}, cell_of, shown)
	check((kept_dots["trail_dots"] as Array).size() == 2 and (kept_dots["active_arrow"] as Dictionary).is_empty(),
		"followed trail dots stay visible on viewed level when current room is on another level")

	var minimap := Minimap.new()
	check(minimap.show_tracks(base_data) and minimap.track_data.size() == base_data.size(),
		"Minimap.show_tracks stores track data and returns true on change")
	check(not minimap.show_tracks(base_data), "Minimap.show_tracks returns false when unchanged")
	check(minimap.show_tracks({}) and minimap.track_data.is_empty(), "Minimap.show_tracks clears track data")
	minimap.free()

func test_ground_marks() -> void:
	var state := TrackState.new()
	var marks := TrackMarks.new()
	root.add_child(state)
	root.add_child(marks)
	var room_ref: Array[String] = ["100"]
	var center := Vector3(10.0, 2.0, 5.0)
	var doors: Dictionary = {
		"east": center + Vector3(6.0, 0.0, 0.0),
		"north": center + Vector3(0.0, 0.0, -6.0),
		"up": center + Vector3(0.0, 0.0, 0.0),
	}
	var floor_view := Node3D.new()
	floor_view.position = center
	floor_view.set_meta(DrawnGround.WALKED_FLOOR, func(_local: Vector3) -> float: return 1.25)
	root.add_child(floor_view)
	marks.bind(state,
		func() -> String: return room_ref[0],
		func(_id: String) -> Node: return floor_view,
		func(_id: String) -> Vector3: return center,
		func(dir: String) -> Vector3: return doors.get(dir, center))
	state.note_room("100")
	state.apply_track({
		"kind": "trail",
		"who": "a wounded orc",
		"enemy": false,
		"quality": "clear",
		"bloody": true,
		"dir": "east",
		"from": false,
		"age": "less than 1 hour",
	})
	var expected_y: float = center.y + 1.25 + TrackMarks.FLOOR_LIFT
	var trail_prints: int = 0
	var chevrons: int = 0
	for child: Node in marks.get_children():
		if str(child.get_meta("track_kind", "")) == "trail":
			trail_prints += 1
			check(bool(child.get_meta("track_bloody", false)), "trail footprint tagged bloody")
			check(is_equal_approx((child as Node3D).position.y, expected_y),
				"trail footprint settles via DrawnGround.in_room: %.3f vs %.3f" % [(child as Node3D).position.y, expected_y])
		elif str(child.get_meta("track_kind", "")) == "chevron":
			chevrons += 1
	check(trail_prints == 5 and chevrons == 1, "active trail spawns 5 prints and 1 chevron: %d, %d" % [trail_prints, chevrons])
	floor_view.queue_free()

	state.apply_track({"kind": "end", "why": "stopped"})
	state.apply_track({
		"kind": "room",
		"tracks": [
			{"who": "an elf", "enemy": false, "count": 1, "quality": "plain", "bloody": false, "dir": "north", "from": false, "age": "less than 1 hour"},
			{"who": "a goblin", "enemy": false, "count": 2, "quality": "vague", "bloody": true, "dir": "north", "from": true, "age": "less than 1 hour"},
			{"who": "a bat", "enemy": false, "count": 1, "quality": "faint", "bloody": false, "dir": "up", "from": false, "age": "less than 1 hour"},
		],
	})
	var leading: int = 0
	var coming: int = 0
	var verts: int = 0
	for child: Node in marks.get_children():
		var kind: String = str(child.get_meta("track_kind", ""))
		if kind == "leading" and not bool(child.get_meta("track_vertical", false)):
			leading += 1
			check(not bool(child.get_meta("track_hollow", true)), "leading footprint is solid")
		elif kind == "coming":
			coming += 1
			check(bool(child.get_meta("track_hollow", false)), "coming footprint is hollow")
		if bool(child.get_meta("track_vertical", false)):
			verts += 1
	check(leading == 3 and coming == 2 and verts == 1,
		"room marks spawn 3 solid leading, 2 hollow coming, and 1 vertical billboard: %d, %d, %d" % [leading, coming, verts])

	room_ref[0] = "999"
	marks.refresh()
	check(marks.get_child_count() == 0, "room mismatch clears ground marks")
	marks.queue_free()
	state.queue_free()
	await settle(1)

func test_pill_dialogs_and_pk() -> void:
	var sent: Array[String] = []
	var link := OfflineLink.new()
	var hud := Hud.new()
	root.add_child(hud)
	var readers: SessionReaders = SessionReaders.build(ReactionRules.shipped())
	var contexts := Contexts.new()
	contexts.ui.hud = hud
	contexts.session.link = link
	contexts.session.readers = readers
	contexts.session.gate.playing_source = func() -> bool: return true
	contexts.commands.send_through(func(cmd: String, _echo: bool = true) -> bool:
		sent.append(cmd)
		return true)
	var dialogs := TextDialogs.new()
	dialogs.bind_contexts(contexts)
	hud.add_child(dialogs)
	await settle(2)

	readers.track.note_room("100")
	readers.track.apply_track({
		"kind": "trail",
		"who": "a wounded orc",
		"enemy": false,
		"quality": "clear",
		"bloody": true,
		"dir": "east",
		"from": false,
		"age": "less than 1 hour",
	})
	await settle(1)
	check(dialogs.track_pill.visible and dialogs.track_pill.status_label.text.contains("U: Pursue")
		and dialogs.track_pill.status_label.text.contains("bloody") and not dialogs.track_pill.pursue_button.disabled,
		"TrackPill shows active bloody trail with U: Pursue: %s" % dialogs.track_pill.status_label.text)
	dialogs.track_pill.fit_width(390.0)
	check(dialogs.track_pill.get_combined_minimum_size().x <= 390.5 and dialogs.track_pill.status_label.clip_text,
		"TrackPill clamps and clips cleanly at narrow 390 px cap: %.1f" % dialogs.track_pill.get_combined_minimum_size().x)
	dialogs.track_pill.fit_width(620.0)
	check(dialogs.track_pill.get_combined_minimum_size().x <= 620.5 and not dialogs.track_pill.status_label.clip_text,
		"TrackPill shows full status label unclipped at 620 px cap: %.1f" % dialogs.track_pill.get_combined_minimum_size().x)
	check(sent.is_empty(), "receiving trail sends zero automatic commands")

	dialogs.track_pill.pursue_button.pressed.emit()
	check(sent == ["pursue"], "Pursue button sends exactly one pursue: %s" % str(sent))
	sent.clear()

	readers.skill_intel.hunting["active"] = true
	readers.skill_intel.hunting_changed.emit(true, {"target": "legacy rat", "direction": "south"})
	check(dialogs.track_pill.status_label.text.contains("east") and not dialogs.track_pill.status_label.text.contains("legacy rat"),
		"legacy hunting_changed ignored once TrackState received data")

	readers.skill_intel.note_command("track")
	link.driving = false
	dialogs.track_pill.dismiss_button.pressed.emit()
	check(sent.is_empty() and bool(readers.skill_intel.hunting["active"]),
		"refused dismiss send does not clear legacy hunting state")
	link.driving = true
	readers.track.apply_track({
		"kind": "trail",
		"who": "a wounded orc",
		"enemy": false,
		"quality": "clear",
		"bloody": true,
		"dir": "east",
		"from": false,
		"age": "less than 1 hour",
	})
	dialogs.track_pill.dismiss_button.pressed.emit()
	check(sent == ["track"], "dismiss while tracking sends bare track even if intel awaiting reply: %s" % str(sent))
	sent.clear()

	readers.track.apply_track({"kind": "end", "why": "lost", "who": "a wounded orc", "enemy": false})
	await settle(1)
	check(dialogs.track_pill.visible and dialogs.track_pill.status_label.text.contains("Lost trail")
		and dialogs.track_pill.pursue_button.disabled,
		"end lost shows notice with pursue disabled: %s" % dialogs.track_pill.status_label.text)
	dialogs.track_pill.dismiss_button.pressed.emit()
	check(sent.is_empty() and not dialogs.track_pill.visible and readers.track.end_reason.is_empty(),
		"dismiss on end notice sends nothing and clears notice")

	readers.track.apply_track({"kind": "end", "why": "cannot"})
	check(dialogs.track_pill.status_label.text == "Cannot track here", "cannot end text matches")
	readers.track.apply_track({"kind": "end", "why": "stopped"})
	check(dialogs.track_pill.status_label.text == "Stopped tracking", "stopped end text matches")
	readers.track.apply_track({"kind": "end", "why": "no-trail"})
	check(dialogs.track_pill.status_label.text == "No active trail", "no-trail end text matches")

	readers.track.apply_track({
		"kind": "trail", "who": "an elf", "enemy": true, "quality": "plain", "bloody": false, "dir": "north", "from": false, "age": "less than 1 hour",
	})
	check(dialogs.track_pill.visible, "pill restores when tracking starts again")
	readers.pk_switch.run_command("on")
	check(not dialogs.track_pill.visible, "PK on suppresses TrackPill")
	readers.pk_switch.run_command("off")
	check(dialogs.track_pill.visible, "PK off restores TrackPill")

	hud.queue_free()
	link.free()
	await settle(2)

func test_skill_intel_window() -> void:
	var emitted: Array[String] = []
	var win := SkillIntelWindow.new()
	var intel := SkillIntelState.new()
	var track := TrackState.new()
	root.add_child(win)
	root.add_child(intel)
	root.add_child(track)
	win.command_requested.connect(func(cmd: String) -> void: emitted.append(cmd))
	intel.room_tracks = [{"target": "stale rat", "direction": "south", "keyword": "rat", "freshness": "old"}]
	intel.hunting["active"] = true
	win.bind(intel)
	win.bind_track(track)
	await settle(1)
	check(not win.track_empty.visible and not win.pursue_button.disabled,
		"before track package, SkillIntelWindow falls back to legacy rows")

	track.note_room("100")
	track.apply_track({
		"kind": "room",
		"tracks": [
			{"who": "a big orc", "enemy": false, "count": 2, "quality": "plain", "bloody": true, "dir": "east", "from": false, "age": "less than 1 hour"},
		],
	})
	await settle(1)
	var track_btn: Button = null
	var saw_orc: bool = false
	var saw_stale: bool = false
	for child: Node in win.track_rows_box.get_children():
		if child is HBoxContainer:
			for part: Node in child.get_children():
				if part is Label:
					var text: String = (part as Label).text
					if text.contains("a big orc"):
						saw_orc = true
					if text.contains("stale rat"):
						saw_stale = true
				elif part is Button:
					track_btn = part as Button
	check(saw_orc and not saw_stale and track_btn != null, "SkillIntelWindow displays TrackState room tracks exclusively")
	if track_btn != null:
		track_btn.pressed.emit()
	check(emitted == ["track orc"], "row Track button emits track orc: %s" % str(emitted))

	track.apply_track({"kind": "none"})
	await settle(1)
	check(win.track_empty.visible and win.track_rows_box.get_child_count() == 1,
		"kind none clears TrackState rows without falling back to stale legacy rows")

	track.apply_track({"kind": "end", "why": "stopped"})
	await settle(1)
	check(win.pursue_button.disabled, "end disables pursue button even when legacy hunting active is true")

	win.queue_free()
	intel.queue_free()
	track.queue_free()
	await settle(1)

func test_verbs_info_and_room_menu() -> void:
	var none: Array[Dictionary] = []
	check(SubjectVerbs.track_target("2.orc") == "orc", "track_target strips leading count dot")
	check(SubjectVerbs.track_target("gandalf") == "gandalf", "track_target leaves plain name")
	check(SubjectVerbs.track_target("") == "", "track_target leaves empty string")
	var orc_verbs: Array[Dictionary] = SubjectVerbs.figure({"name": "a big orc", "type": "npc"}, "2.orc", none, "", "")
	var track_verb: Dictionary = {}
	for entry: Dictionary in orc_verbs:
		if entry["id"] == &"track":
			track_verb = entry
	check(not track_verb.is_empty() and str(track_verb["text"]) == "Track" and str(track_verb["command"]) == "track orc"
		and bool(track_verb["enabled"]), "SubjectVerbs.figure includes enabled Track verb for 2.orc")
	var nameless: Array[Dictionary] = SubjectVerbs.figure({"name": "a shadow", "type": "npc"}, "", none, "", "")
	for entry: Dictionary in nameless:
		if entry["id"] == &"track":
			check(not bool(entry["enabled"]) and str(entry["hint"]) == SubjectVerbs.NO_WORD, "nameless Track verb disabled")

	var info := InfoBar.new()
	root.add_child(info)
	info.set_can_track(true)
	info.show_present_entries([] as Array[Dictionary], [] as Array[Dictionary], true)
	check(info.track_button.visible, "InfoBar shows Look for tracks in empty observed room")
	info.show_present_entries([{"id": 1, "name": "a rat"}] as Array[Dictionary], [] as Array[Dictionary], true)
	check(not info.track_button.visible, "InfoBar hides Look for tracks when someone is present")
	info.show_present_entries([] as Array[Dictionary], [] as Array[Dictionary], false)
	check(not info.track_button.visible, "InfoBar hides Look for tracks when unobserved")
	info.set_can_track(false)
	info.show_present_entries([] as Array[Dictionary], [] as Array[Dictionary], true)
	check(not info.track_button.visible, "InfoBar hides Look for tracks when cannot track")
	info.queue_free()

	var catalogue := MapCatalogue.new()
	catalogue.index_room({"room_id": "100", "server_id": "100", "name": "Square", "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["CITY"], "description": ["A square."]}, "exits": {}})
	catalogue.index_room({"room_id": "101", "server_id": "101", "name": "Lane", "map_position_enu": [1, 0, 0],
		"fields": {"terrain": ["CITY"], "description": ["A lane."]}, "exits": {}})
	BakedFixture.room_rows(catalogue, {"100": {}, "101": {}})
	var link := OfflineLink.new()
	var contexts := Contexts.new()
	contexts.session.link = link
	contexts.map.bind_ports(func() -> MapCatalogue: return catalogue, func() -> MapOverlay: return null, func() -> MapWindow: return null)
	contexts.body_view.stand("100")
	var popup := PopupMenu.new()
	var search := LineEdit.new()
	root.add_child(popup)
	root.add_child(search)
	var menu := RoomMenu.new(contexts, popup)
	menu.search = search
	menu.start_room_menu("100")
	var has_look: bool = false
	for i: int in range(popup.item_count):
		if popup.get_item_id(i) == RoomMenu.LOOK_FOR_TRACKS and popup.get_item_text(i) == "Look for tracks":
			has_look = true
	check(has_look, "RoomMenu offers Look for tracks on body room while driving")
	menu.start_room_menu("101")
	var other_has: bool = false
	for i: int in range(popup.item_count):
		if popup.get_item_id(i) == RoomMenu.LOOK_FOR_TRACKS:
			other_has = true
	check(not other_has, "RoomMenu omits Look for tracks on another room")
	link.driving = false
	menu.start_room_menu("100")
	var obs_has: bool = false
	for i: int in range(popup.item_count):
		if popup.get_item_id(i) == RoomMenu.LOOK_FOR_TRACKS:
			obs_has = true
	check(not obs_has, "RoomMenu omits Look for tracks while observing")
	popup.queue_free()
	search.queue_free()
	link.free()
