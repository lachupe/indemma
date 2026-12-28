extends "res://tools/hud_capture.gd"

const PROMPT: String = "\no HP:Fine>"
const WHO: String = "Players\n-------\n      Alder the Wanderer\n      Birch, the Black Smith of the Long Road\n      Tester\n [Va] Rowan Reedhand (Linkless)\n  <W> Hazel the Philosopher Paladin\n      Cedar the Broadbeam (Idle)\n      Maple the Patient\n      Aspen\n      Willow the Weaver of very long made-up titles that go on\n\n8 allies and visible Ainur on."
const WHERE: String = "Player               Distance    Direction  Room\n───────────────────────────────────────────────────────────────\nAlder                Very near              A Made-up Road\nBirch                Near        North      A Made-up Hall"
const NEWS: String = "News of Arda\n403 : Made-up roads (Elrond)\n402 : Made-up bridges and a rather long title (Manwe)\n401 : Made-up rivers (Varda)"
const WHOIS: Dictionary[String, Variant] = {"asked": "alder", "name": "Alder", "fullname": "Alder the Wanderer", "title": "the Wanderer", "sex": "male", "about": "Beorning",
	"level": 43, "seen": "He last logged in 2 days ago.", "age": {"years": 812, "months": 1, "days": 40}, "height": "nineteen feet one",
	"weight": "twenty-two stone", "fellowship": "Alder walks the road alone.", "text": ["He knits socks for crows."], "complete": true}

func answer(words: String) -> void:
	link.feed([ProtocolFrames.terminal_output(words + PROMPT, "mud", true)])

func press(world: MapExplorer, id: StringName) -> void:
	world.hud.toolbox.button_of(id).pressed.emit()
	for i: int in range(6): await process_frame

func shoot(label: String) -> void:
	for i: int in range(12): await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(label + ".png"))
	print("CORNER %s sent %s" % [label, link.sent])
	link.sent.clear()

func take_toolbox(world: MapExplorer) -> bool:
	link.feed([ProtocolFrames.session_state()])
	link.feed([ProtocolFrames.char_name("Tester"), ProtocolFrames.char_status_vars({"name": "Tester", "level": 10}),
		ProtocolFrames.char_vitals({"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44, "position": "standing"})])
	await wait_for_loading()
	link.feed([ProtocolFrames.group_set([{"id": 1, "name": "Tester", "type": "you", "mapid": 100},
		{"id": 2, "name": "Alder", "type": "ally", "mapid": 100, "hp": 80, "maxhp": 100, "mana": 50, "maxmana": 80, "mp": 90, "maxmp": 100}])])
	var dialogs: TextDialogs = null
	for node: Node in world.features:
		if node is TextDialogs:
			dialogs = node
	for size: Vector2i in [Vector2i(1920, 1163), Vector2i(1280, 800)]:
		root.size = size
		var tag: String = "%d-" % size.x
		await shoot(tag + "00-plain")
		for id: StringName in [&"toolbox.who", &"toolbox.where", &"toolbox.quests", &"toolbox.achievements", &"toolbox.track", &"toolbox.locate", &"toolbox.scout"]:
			await press(world, id)
			await shoot(tag + str(id).get_slice(".", 1) + "-1-pressed")
			match id:
				&"toolbox.who": answer(WHO)
				&"toolbox.where": answer(WHERE)
				&"toolbox.quests": answer("Quests:\n\n  Return the key.\n  Find the lost traveller.")
				&"toolbox.achievements": answer("Achievements:\n\n  Walker of made-up roads\n  Finder of a made-up key")
				&"toolbox.track": answer("You see some tracks of an Orc leading east (fresh).\nTracks of a wild boar leading west.")
				_: pass
			await shoot(tag + str(id).get_slice(".", 1) + "-2-answered")
			if id == &"toolbox.who":
				dialogs.skill_intel.command_requested.emit("whois Alder")
				link.receive_package(Protocol.MMAPPER_CHAR_WHOIS, JSON.stringify(WHOIS))
				answer("Alder is a male Beorning.")
				await shoot(tag + "who-3-whois")
			dialogs.skill_intel.close()
		await press(world, &"toolbox.whois")
		await shoot(tag + "whois-1-pressed")
		await press(world, &"toolbox.whois")
		link.feed([ProtocolFrames.terminal_output("Unread messages:\n  News of Arda (3)\n", "mud", true)])
		await shoot(tag + "news-0-banner")
		await press(world, &"game.news")
		await shoot(tag + "news-1-pressed")
		answer(NEWS)
		await shoot(tag + "news-2-listed")
		dialogs.global_reader.command_requested.emit("news 402")
		answer("Message 402 : Made-up bridges and a rather long title (Manwe)\nEdited on a made-up day\n\nThe bridge is made up. It stands over a made-up river.")
		await shoot(tag + "news-3-read")
		dialogs.global_reader.close()
		await press(world, &"toolbox.maps")
		await shoot(tag + "maps-1-pressed")
		dialogs.global_reader.close()
		await press(world, &"toolbox.weather")
		await shoot(tag + "weather-1-pressed")
		answer("The sky is cloudy over a made-up land.\nIt will rain by the evening.")
		await shoot(tag + "weather-2-answered")
		dialogs.global_reader.close()
		await press(world, &"game.comms")
		await shoot(tag + "comms")
		dialogs.close_comms()
		await press(world, &"toolbox.group")
		await shoot(tag + "group")
		await press(world, &"toolbox.group")
	return true
