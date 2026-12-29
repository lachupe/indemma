# tier: fast
extends "res://tests/test_support.gd"

# Golden frames (ARCH.4): one frame per MMapper builder, as indemma-libs' TestFrontendFrames makes it today (mumeproto's
# tests/golden/frontend/, copied to tests/fixtures/protocol_frames/ by hand when the builders change), replayed through
# MumeLink and PackageRouter into the readers of this client. Each must arrive without a script error, name a package
# of the vocabulary (data/protocol/protocol_vocab.json), and reach its reader with the fields the reader takes: a field
# a builder drops fails here, not in play. Both MMapper builds send the same packages (FEAT.423 5c); where the host
# fills one differently -- the GUI has a map, the core has none -- there is a case of each, `<package>.gui-host.json`
# and `<package>.core-host.json`, with the same shape, and the client must read both.
#
#   ./run.sh --headless --script tests/protocol_frames_smoke.gd        (no map)

const RoomContentsScript = preload("res://src/runtime/session/room_contents.gd")
const FRAMES_DIR: String = "res://tests/fixtures/protocol_frames"

## The hosts a package may have a case of; a package without one is the same from both builds.
const HOSTS: PackedStringArray = ["gui-host", "core-host"]

var failed: bool = false
## Each case's payload, by the file's name without ".json" ("MMapper.Map.Position.gui-host").
var frames: Dictionary[String, Variant] = {}
## Each case's package.
var package_of: Dictionary[String, String] = {}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	load_frames()
	replay()
	end_test(1 if failed else 0)

func check_failed(condition: bool, message: String) -> void:
	check(condition, message)
	if not condition:
		failed = true

func load_frames() -> void:
	var names: PackedStringArray = DirAccess.get_files_at(FRAMES_DIR)
	var vocab: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/protocol/protocol_vocab.json"))
	var known: Dictionary[String, bool] = {}
	for package: Dictionary in vocab["packages"]:
		known[str(package["name"])] = true
	for name: String in JSON.parse_string(FileAccess.get_file_as_string("res://data/protocol/proposed.json")):
		known[name] = true
	check_failed(names.size() >= 15, "the fixture folder holds the golden frames (%d files)" % names.size())
	for file: String in names:
		if not file.ends_with(".json"):
			continue
		var frame: Variant = JSON.parse_string(FileAccess.get_file_as_string(FRAMES_DIR + "/" + file))
		check_failed(frame is Dictionary and (frame as Dictionary).has("package") and (frame as Dictionary).has("payload"),
			"%s is a frame: {package, payload}" % file)
		if not frame is Dictionary:
			continue
		var package: String = str((frame as Dictionary)["package"])
		var case: String = file.trim_suffix(".json")
		var named: bool = case == package
		for host: String in HOSTS:
			named = named or case == "%s.%s" % [package, host]
		check_failed(named, "%s is named for its package %s" % [file, package])
		check_failed(known.has(package), "%s is a package of the vocabulary" % package)
		frames[case] = (frame as Dictionary)["payload"]
		package_of[case] = package
	shapes()

## A package with a case per host has both, and the same shape: the core-host case's keys are the GUI-host case's,
## less the fields only a host with a map knows, plus the core's position sync.
func shapes() -> void:
	var map_only: PackedStringArray = ["id", "externalId", "ridable", "fingerprint", "layout", "mapLoaded", "mapName", "mapRooms", "mapGeneration"]
	var hosted: int = 0
	for case: String in frames:
		if not case.ends_with(".gui-host"):
			continue
		hosted += 1
		var package: String = package_of[case]
		var core_case: String = package + ".core-host"
		check_failed(frames.has(core_case) and not frames.has(package), "%s has a core-host case and no shared one" % package)
		if not frames.has(core_case):
			continue
		var gui: Dictionary = frames[case]
		var core: Dictionary = frames[core_case]
		var wrong: Array[String] = []
		for key: String in gui:
			if not core.has(key) and not key in map_only:
				wrong.append("core lacks " + key)
		for key: String in core:
			if not gui.has(key) and key != "sync":
				wrong.append("gui lacks " + key)
			elif gui.has(key) and typeof(gui[key]) != typeof(core[key]):
				wrong.append("%s typed differently" % key)
		check_failed(wrong.is_empty(), "%s: one shape for both hosts %s" % [package, str(wrong)])
	check_failed(hosted == 4, "the four packages a host fills differently have a case each (%d)" % hosted)

## A package's payload: the one both builds send, or the core-host case where the hosts differ.
func frame(package: String) -> Dictionary:
	return frames[package] if frames.has(package) else frames[package + ".core-host"]

## The raw frame MMapper writes on the socket: the package, a space, the payload as JSON.
func raw(case: String) -> String:
	return package_of[case] + " " + JSON.stringify(frames[case])

## The game's reader takes MMapper.Map.Position from either link (FEAT.423 5c): the GUI-host and the core-host case
## place the body in the same room of the game's own map, by MUME's id alone; with the id gone, the GUI's map ids name
## no room, and the core's sync does.
func either_link(positions: Array[Dictionary]) -> void:
	var map := MapCatalogue.new()
	map.index_room({"room_id": "7", "server_id": "812345", "name": "A forest path", "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FOREST"]}, "exits": {}})
	var matcher := MapMatch.new()
	var placed: Array = positions.map(func(payload: Dictionary) -> Dictionary: return matcher.place(map, payload))
	check_failed(placed.size() == 2 and placed.all(func(p: Dictionary) -> bool: return p["how"] == MapMatch.CONFIRMED and p["room"] == "7"),
		"both hosts' Map.Position place the body in the same room by serverId: %s" % str(placed))
	var gui: Dictionary = frames["MMapper.Map.Position.gui-host"].duplicate(true)
	gui.erase("serverId")
	check_failed(matcher.place(map, gui)["room"] == "", "without MUME's id the GUI map's own ids name no room here")
	var core: Dictionary = frames["MMapper.Map.Position.core-host"].duplicate(true)
	core.erase("serverId")
	core["sync"] = {"how": MapMatch.TRACKED, "room": "7", "count": 1}
	check_failed(matcher.place(map, core) == {"how": MapMatch.TRACKED, "room": "7", "count": 1}, "without it the core's sync places the body")

func replay() -> void:
	var link := MumeLink.new()
	var feed := CombatFeed.new()
	feed.listen(link)
	var xml := XmlStream.new()
	xml.listen(link)
	var vitals := CharVitals.new()
	vitals.listen(link)
	var weather := WeatherState.new()
	weather.listen(link, xml)
	var contents: Node = RoomContentsScript.new()
	contents.listen(link)
	var sheet := CharSheet.new()
	sheet.listen(link)
	vitals.sheet = sheet
	# ARCH.8: the package path alone covers what the client's text and event fallbacks once did.
	var effects := CharAffects.new()
	effects.listen(link)

	var blows: Array[Dictionary] = []
	feed.blow.connect(func(event: Dictionary) -> void: blows.append(event))
	var elements: Array[Dictionary] = []
	xml.element_received.connect(func(element: Dictionary) -> void: elements.append(element))
	var positions: Array[Dictionary] = []
	link.position_changed.connect(func(payload: Dictionary) -> void: positions.append(payload))
	var errors: Array[String] = []
	link.protocol_error.connect(func(code: String, _message: String) -> void: errors.append(code))
	var rooms: Array = []
	contents.contents_changed.connect(func(server_id: int, objects: Array) -> void: rooms.append([server_id, objects.size()]))
	var seen: Dictionary[String, int] = {}
	var cases: Dictionary[String, int] = {}
	for case: String in frames:
		cases[package_of[case]] = int(cases.get(package_of[case], 0)) + 1
	var router: PackageRouter = PackageRouter.of(link)
	for package: String in cases:
		router.on(package, func(name: String, _payload: Variant) -> void: seen[name] = int(seen.get(name, 0)) + 1)

	var before: int = _script_errors.count
	for case: String in frames:
		link.receive(raw(case))
	check_failed(_script_errors.count == before, "no frame raises a script error in its readers (%d new)" % (_script_errors.count - before))
	for package: String in cases:
		check_failed(int(seen.get(package, 0)) == cases[package], "%s reaches the router once per case" % package)

	check_failed(errors == ["read-only"], "Session.Error reaches protocol_error with its code: %s" % str(errors))
	check_failed(positions.size() == 2 and int(positions[0].get("serverId", -1)) == 812345 and int(positions[1].get("serverId", -1)) == 812345,
		"Map.Position reaches position_changed with its serverId, from either host: %s" % str(positions))
	either_link(positions)
	check_failed(blows.size() == 1 and str(blows[0].get("effect", "")) == "shatter" and str(blows[0].get("part", "")) == "left arm",
		"Combat.Event reaches CombatFeed.blow with its part and effect: %s" % str(blows))
	check_failed(elements.size() == 1 and str(elements[0].get("category", "")) == "combat" and int(xml.seen.get("combat", 0)) == 1,
		"Xml.Element reaches XmlStream, counted under its category: %s" % str(xml.seen))
	check_failed(is_equal_approx(vitals.wimpy(), 120.0), "Char.Wimpy reaches CharVitals: wimpy %s" % str(vitals.wimpy()))
	check_failed(sheet.needs.state("hungry") == 1 and sheet.needs.state("thirsty") == 0,
		"Char.Needs reaches CharSheet.needs: hungry %d, thirsty %d" % [sheet.needs.state("hungry"), sheet.needs.state("thirsty")])
	var consider: Array = ProtocolFrames.char_consider("some-luck", 5, "You would need some luck!", {"target": "orc"})
	check_failed(consider[1] == frame("MMapper.Char.Consider") and SessionState.of(frame("MMapper.Session.State")).mapper_sends("Char.Consider"),
		"the fake-frame builder makes the golden Char.Consider payload, and the golden Session.State lists it: %s" % str(consider[1]))
	var built_group: Array = ProtocolFrames.comm_group("Gandalf", "all west")
	check_failed(built_group[1] == frame("MMapper.Comm.Group") and SessionState.of(frame("MMapper.Session.State")).mapper_sends("Comm.Group"),
		"the fake-frame builder makes the golden Comm.Group payload, and the golden Session.State lists it: %s" % str(built_group[1]))
	var built: Array = ProtocolFrames.char_needs({"hungry": true, "thirsty": false})
	check_failed(built[1] == frame("MMapper.Char.Needs"), "the fake-frame builder makes the golden Char.Needs payload: %s" % str(built[1]))
	var built_social: Array = ProtocolFrames.room_social("The cityguard", "agree", "you", "you")
	check_failed(built_social[1]["actor"] == frame("MMapper.Room.Social")["actor"] and built_social[1]["social"] == "agree"
		and built_social[1]["target"] == "you" and built_social[1]["form"] == "you" and built_social[1].keys().size() == frame("MMapper.Room.Social").keys().size(),
		"the fake-frame builder makes the golden Room.Social key set: %s" % str(built_social[1]))
	var built_prompt: Array = ProtocolFrames.account_reply("prompt", "Account>")
	check_failed(built_prompt[1] == frame("MMapper.Account.Reply"), "the fake-frame builder makes the golden Account.Reply prompt: %s" % str(built_prompt[1]))
	check_failed(SessionState.of(frame("MMapper.Session.State")).mapper_sends("Account.Reply.prompt"), "the golden Session.State lists Account.Reply.prompt")
	check_failed(SessionState.of(frame("MMapper.Session.State")).mapper_sends("Room.Social"), "the golden Session.State lists Room.Social")
	check_failed(sheet.sections.has("level"), "Char.Level reaches CharSheet: %s" % str(sheet.sections.keys()))
	check_failed(str(weather.last_event.get("kind", "")) == "fog", "Weather.Event reaches WeatherState: %s" % str(weather.last_event))
	check_failed(str(weather.ground.get("snow", "")) == "lot", "Weather.Ground reaches WeatherState: %s" % str(weather.ground))
	check_failed(rooms.size() == 2 and rooms[0] == [812345, 1] and rooms[1] == [812345, 1],
		"Room.Contents reaches RoomContents with its room and object, from either host: %s" % str(rooms))
	# Session.State: the golden frame offers the client's minimum MMapper (quiet, hidden), so today's MMapper never falls below it.
	var state: SessionState = SessionState.of(frame("MMapper.Session.State"))
	check_failed(state.missing().is_empty() and state.capability("quiet") >= 1 and state.capability("hidden") >= 1,
		"the golden Session.State offers the minimum MMapper: %s" % str(state.missing()))
	check_failed(SessionState.of({"upstream": "connected", "game": "playing"}).missing().size() == SessionState.MINIMUM.size()
		and SessionState.of({"game": "playing"}).missing().is_empty(), "a state of an MMapper without them names what is short")
	# The list of packages MMapper sends (ARCH.8): the golden frame names every one this client knows; a state with no list is an
	# old MMapper that sends none; the fake frame has the list unless a test erases it.
	var sends_all: bool = not SessionState.sent_packages().is_empty()
	for sent: String in SessionState.sent_packages():
		sends_all = sends_all and state.mapper_sends(sent)
	check_failed(sends_all and not state.mapper_sends("Char.Nothing"), "the golden Session.State lists the packages MMapper sends: %s" % str(state.packages))
	var listed: SessionState = SessionState.of(ProtocolFrames.session_state()[1])
	var unlisted: SessionState = SessionState.of(ProtocolFrames.session_state({"packages": null})[1])
	check_failed(listed.mapper_sends(SessionState.sent_packages()[0]) and listed.mapper_sends(SessionState.sent_packages()[1]) and not listed.mapper_sends("Char.Nothing"),
		"a fake Session.State with the list: the client reads what it names, and not what it does not")
	check_failed(not unlisted.mapper_sends(SessionState.sent_packages()[0]) and not unlisted.mapper_sends(SessionState.sent_packages()[1]) and unlisted.packages.is_empty()
		and unlisted.missing().is_empty(), "a fake Session.State without the list: an old MMapper sends none")
	# Char.Affects, built as makeCharAffects() writes it, is the whole of CharAffects' list: the lines and the stats that the
	# client once tracked itself arrive in it.
	check_failed(effects.list().is_empty() and not effects.known, "before the package nothing is known of the effects")
	var told: Array = ProtocolFrames.char_affects([{"name": "armour", "since": 1790842000.0, "source": "line"},
		{"name": "noquit", "source": "stat"}, {"name": "Poison (type: venom)", "since": 1790842300, "refreshed": 1790842400, "source": "line"}])
	link.receive(str(told[0]) + " " + JSON.stringify(told[1]))
	check_failed(effects.known and effects.from_package and Array(effects.list().map(func(entry: Dictionary) -> String: return str(entry["name"]))) == ["armour", "noquit", "poison"],
		"Char.Affects reaches CharAffects whole, names normalised: %s" % str(effects.list()))
	link.receive(Protocol.MMAPPER_COMBAT_EVENT + " " + JSON.stringify({"kind": "affect", "phase": "down", "actor": "you", "detail": "armour", "text": "x"}))
	check_failed(effects.has("armour"), "an affect line's event does not change the list: MMapper sends the list after it")
	for reader: Object in [feed, xml, vitals, weather, contents, sheet, effects]:
		if reader is Node:
			(reader as Node).free()
	link.free()
