# tier: fast
extends "res://tests/test_support.gd"

# Three synthetic rooms; request capture and routing to the sender (FindsShare, FEAT.280), and `#createticket TEXT` (FEAT.364) on the
# world scene's session controller. No map file, files or network.
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map := MapCatalogue.new()
	map.source_path = "fixture.xml"
	map.source_hash = "a".repeat(64)
	for id: String in ["1", "2", "3"]:
		map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id,
			"map_position_enu": [int(id), 0, 0], "fields": {"terrain": ["FIELD"]}, "exits": {}})
	bake_made_up(map)
	var chosen := EditSelection.new()
	chosen.looked_at = "1"
	chosen.body = "2"
	var text: String = "Move  this room closer; keep \"the door\".\nMake a miniature?"
	var captured: Dictionary = MapeditRequest.capture(text, map, chosen)
	check(bool(captured["ok"]), "capture viewed room")
	var request: Dictionary = captured["request"]
	check(request["description"] == text and request["rooms"][0]["key"] == "mume:101", "preserve prose and stable key")
	check(MapeditRequest.repo_path(ProjectSettings.globalize_path("res://data/overlays/fixture-overlay.json")) == "data/overlays/fixture-overlay.json"
		and MapeditRequest.repo_path("res://data/x.json") == "data/x.json" and MapeditRequest.repo_path("/somewhere/else/mine.json") == "mine.json"
		and MapeditRequest.repo_path("user://nowhere.json") == "user://nowhere.json", "a request names the project's paths, never a machine's")
	check(request["context"]["selection"] == "viewed" and request["map"]["sha256"] == map.source_hash,
		"capture selection and source identity")
	check(request["rooms"][0]["authored"].has("centre") and request["rooms"][0]["display"].has("position"),
		"capture authored and displayed geometry")
	chosen.rooms.assign(["3", "2", "3"])
	var selected: Dictionary = MapeditRequest.capture(text, map, chosen)["request"]
	check(selected["rooms"].size() == 2 and selected["rooms"][0]["map_id"] == "3", "explicit selection, ordered and deduplicated")
	chosen.rooms.clear()
	chosen.looked_at = "missing"
	check(MapeditRequest.capture(text, map, chosen)["request"]["context"]["selection"] == "current", "fall back to current room")
	check(not MapeditRequest.capture(" ", map, chosen)["ok"] and not MapeditRequest.capture(text, null, chosen)["ok"],
		"refuse empty description or no map")
	check(not MapeditRequest.capture("x".repeat(4097), map, chosen)["ok"], "bound request description")
	DiscoveryPolicy.of(map).enabled = true
	check(not MapeditRequest.capture(text, map, chosen)["ok"], "do not reveal unentered room context")
	DiscoveryPolicy.of(map).visit("2")
	check(MapeditRequest.capture(text, map, chosen)["ok"], "filing works for entered rooms in Discovery")

	var service := MapeditRequest.new()
	check(not service.submit(text, map, chosen)["ok"], "no sender: refused, nothing is written anywhere")
	service.send = func(sent: Dictionary) -> Dictionary: return {"ok": true, "message": "queued " + str(sent["request_id"])}
	var answer: Dictionary = service.submit(text, map, chosen)
	check(answer["ok"] and str(answer["message"]) == "queued " + str(answer["request_id"]), "a request goes to its sender, which answers")

	# `#createticket TEXT` on the command line: the session controller captures the room viewed and the body's, and hands the
	# request to the sender once; the console says what the sender did. "mrequest" is no client word any more.
	var app: Node = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await process_frame
	await process_frame
	app.catalogue = map
	app.body_view.view("2")
	app.body_view.stand("2")
	var session: SessionController = app.session_controller
	var shared: Array[Dictionary] = []
	session.mapedit_requests.send = func(sent: Dictionary) -> Dictionary:
		shared.append(sent)
		return {"ok": true, "message": "mapedit request %s queued." % sent["request_id"]}
	check(app.commands.engine.handlers.has("createticket"), "#createticket is a client command")
	check(session.verbs.find("mrequest move this room") == null, "mrequest is no client word: it goes to MUME like any line")
	app.commands.run_typed("#createticket move  this room")
	check(shared.size() == 1 and str(shared[0]["description"]) == "move  this room", "the request is handed to the sender once (FindsShare): %s %s" % [shared, app.console.lines_of("info").slice(-2)])
	check(shared.size() == 1 and (shared[0]["rooms"] as Array).size() >= 1, "and names the room viewed")
	var said: Array = app.console.lines_of("info")
	check(not said.is_empty() and str(said[-1]).contains("#createticket: mapedit request") and str(said[-1]).contains("queued"), "the console says what the sender did: %s" % [said.slice(-1)])
	app.commands.run_typed("#createticket")
	said = app.console.lines_of("info")
	check(shared.size() == 1 and str(said[-1]).contains("needs a description"), "a bare #createticket is refused, nothing sent: %s" % [said[-1]])
	# FEAT.463: the report flag over the minimap asks what is wrong in the prompt field and runs `#createticket` with it:
	# the same request as the typed line, but for its id and time.
	var flag: Button = app.hud.menu.report_button
	check(flag != null and flag.is_inside_tree() and not flag.tooltip_text.is_empty(), "the report flag stands in the corner row, with a tooltip")
	flag.pressed.emit()
	var prompt: PromptField = app.commands.prompt
	check(prompt.visible and prompt.caption.text.begins_with("map request"), "a press asks what is wrong in the prompt field: %s" % prompt.caption.text)
	prompt.field.text = "move  this room"
	prompt.submit(prompt.field.text)
	check(shared.size() == 2, "the answer hands one request to the sender: %d" % shared.size())
	if shared.size() == 2:
		var typed: Dictionary = shared[0].duplicate(true)
		var pressed: Dictionary = shared[1].duplicate(true)
		for record: Dictionary in [typed, pressed]:
			record.erase("request_id")
			record.erase("created_at")
		check(typed == pressed, "the flag's request is the typed #createticket's, field for field: %s %s" % [typed, pressed])
	said = app.console.lines_of("info")
	check(str(said[-1]).contains("#createticket: mapedit request") and str(said[-1]).contains("queued"), "and the console says the same: %s" % [said.slice(-1)])
	flag.pressed.emit()
	prompt.submit("")
	said = app.console.lines_of("info")
	check(shared.size() == 2 and str(said[-1]).contains("needs a description"), "an empty answer is refused as a bare #createticket is: %s" % [said[-1]])
	app.queue_free()
	await process_frame
	print("mapedit_request_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)
