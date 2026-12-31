# tier: fast
extends "res://tests/test_support.gd"

# Protocol (src/runtime/session/protocol.gd, package 1.5): every name is written once and no two constants share a value;
# room_id_of reads a Room.Info's id as DoorState and MapExplorer have read it; and MumeLink, which now takes its
# names from Protocol, still subscribes to the same modules in the same order and still dispatches by name; and
# PackageRouter (R7), the link's one subscriber, delivers as the link's signals did: in registration order, synchronously.
# And (ARCH.4) every name Protocol holds is in MMapper's vocabulary file (data/protocol/protocol_vocab.json, written by
# MMapper's tools/protocol_vocab.py), or listed in data/protocol/proposed.json with the reason it is not there yet;
# the wire words (COMBAT_KIND_*, XML_TAG_*) are in the file's enum tables; and, where a sibling MMapper checkout is
# found, the file is the one its X-macros make.
#
#   ./run.sh --headless --script tests/protocol_smoke.gd        (no map)

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_unique()
	check_room_id_of()
	check_cut_short()
	check_modules()
	check_dispatch()
	check_router()
	check_vocabulary()
	check_sibling()
	end_test(1 if failed else 0)

## No two constants name the same package or subscription, and each is a non-empty String.
func check_unique() -> void:
	var constants: Dictionary = (Protocol as Script).get_script_constant_map()
	var seen: Dictionary[String, String] = {}
	var duplicates: PackedStringArray = []
	var untyped: PackedStringArray = []
	for name: String in constants:
		var value: Variant = constants[name]
		if not value is String or (value as String).is_empty():
			untyped.append(name)
			continue
		if seen.has(value):
			duplicates.append("%s and %s are both \"%s\"" % [seen[value], name, value])
		seen[value] = name
	check(constants.size() >= 70, "Protocol holds its names (%d constants)" % constants.size())
	check(untyped.is_empty(), "every constant is a non-empty String %s" % str(untyped))
	check(duplicates.is_empty(), "every constant is unique %s" % str(duplicates))

const VOCAB_FILE: String = "res://data/protocol/protocol_vocab.json"
const PROPOSED_FILE: String = "res://data/protocol/proposed.json"

func read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}

func names_of(entries: Array, key: String = "name") -> Dictionary[String, bool]:
	var names: Dictionary[String, bool] = {}
	for entry: Dictionary in entries:
		names[str(entry[key])] = true
	return names

## Every package and subscription Protocol names is one MMapper has (or is listed `proposed`, with its reason), and
## every wire word is in the vocabulary's enum tables.
func check_vocabulary() -> void:
	var vocab: Dictionary = read_json(VOCAB_FILE)
	var proposed: Dictionary = read_json(PROPOSED_FILE)
	check(not vocab.is_empty(), "the vocabulary file is read")
	var packages: Dictionary[String, bool] = names_of(vocab.get("packages", []))
	var modules: Dictionary[String, bool] = names_of(vocab.get("modules", []))
	for pkg: String in packages:
		var dot: int = pkg.rfind(".")
		if dot > 0:
			modules[pkg.left(dot)] = true
	var kinds: Dictionary[String, bool] = names_of((vocab.get("enums", {}) as Dictionary).get("CombatKindEnum", []), "wire")
	var tags: Dictionary[String, bool] = names_of(vocab.get("xml_tags", []), "wire")
	var room_kinds: Dictionary[String, bool] = names_of((vocab.get("enums", {}) as Dictionary).get("RoomEventKindEnum", []), "wire")
	var constants: Dictionary = (Protocol as Script).get_script_constant_map()
	var missing: PackedStringArray = []
	var kind_constants: Dictionary[String, bool] = {}
	for name: String in constants:
		var value: Variant = constants[name]
		if not value is String:
			continue
		var word: String = value
		if name.begins_with("SUBSCRIBE_"):
			if not modules.has(word.get_slice(" ", 0)) or word.get_slice(" ", 1) != "1":
				missing.append("%s (module \"%s\")" % [name, word])
		elif name.begins_with("COMBAT_KIND_"):
			kind_constants[word] = true
			if not kinds.has(word):
				missing.append("%s (CombatKindEnum \"%s\")" % [name, word])
		elif name.begins_with("ROOM_EVENT_"):
			if not room_kinds.has(word):
				missing.append("%s (RoomEventKindEnum \"%s\")" % [name, word])
		elif name.begins_with("XML_TAG_"):
			if not tags.has(word):
				missing.append("%s (xml tag \"%s\")" % [name, word])
		elif not packages.has(word) and not proposed.has(word):
			missing.append("%s (package \"%s\")" % [name, word])
	check(missing.is_empty(), "every Protocol name is MMapper's, or proposed with a reason: %s" % str(missing))
	for word: String in kinds:
		check(kind_constants.has(word), "CombatKindEnum \"%s\" has a Protocol.COMBAT_KIND_ constant" % word)
	for word: String in proposed:
		check(not packages.has(word), "%s is listed proposed but MMapper has it now: delete the line" % word)
		check(not str(proposed[word]).is_empty(), "%s is proposed with a reason" % word)

## The X-macro tables of a sibling MMapper checkout (read only), found by walking up from the project; the vocabulary
## file must be the one they make. Skipped, with a note, where there is none.
func check_sibling() -> void:
	var header: String = ""
	var dir: String = ProjectSettings.globalize_path("res://").trim_suffix("/")
	for _up: int in 7:
		dir = dir.get_base_dir()
		if FileAccess.file_exists(dir + "/MMapper/src/proxy/GmcpMessage.h"):
			header = dir + "/MMapper/src/proxy"
			break
	if header.is_empty():
		print("protocol_smoke: no sibling MMapper checkout found, X-macro comparison skipped")
		return
	var vocab: Dictionary = read_json(VOCAB_FILE)
	var message_names: Dictionary[String, bool] = x_macro_names(header + "/GmcpMessage.h", "XFOREACH_GMCP_MESSAGE_TYPE")
	var module_names: Dictionary[String, bool] = x_macro_names(header + "/GmcpModule.h", "XFOREACH_GMCP_MODULE_TYPE")
	check(message_names.size() > 50, "the sibling GmcpMessage.h table is read (%d names)" % message_names.size())
	check(message_names == names_of(vocab.get("packages", [])),
		"data/protocol/protocol_vocab.json holds the packages of the sibling MMapper's GmcpMessage.h (rerun tools/protocol_vocab.py there and copy the file)")
	check(module_names == names_of(vocab.get("modules", [])),
		"data/protocol/protocol_vocab.json holds the modules of the sibling MMapper's GmcpModule.h")

## The friendly (last) name of each X(...) entry of one XFOREACH_ table.
func x_macro_names(path: String, table: String) -> Dictionary[String, bool]:
	var text: String = FileAccess.get_file_as_string(path)
	var start: int = text.find("#define " + table)
	var end: int = text.find("/* define", start)
	var body: String = text.substr(start, end - start).replace("\\\n", " ")
	var comments := RegEx.create_from_string("/\\*[\\s\\S]*?\\*/")
	body = comments.sub(body, "", true)
	var names: Dictionary[String, bool] = {}
	var entry := RegEx.create_from_string("X\\(\\s*\\w+,\\s*\\w+,\\s*\"[^\"]*\",\\s*\"([^\"]*)\"\\s*\\)")
	for found: RegExMatch in entry.search_all(body):
		names[found.get_string(1)] = true
	return names

## The reference is the parse DoorState.read_room_info and MapExplorer.note_room_info write out, copied here.
func reference(fields: Dictionary) -> String:
	var raw: Variant = fields.get("id")
	return str(int(raw)) if raw is float or raw is int else str(raw) if raw is String else ""

func check_cut_short() -> void:
	check(Protocol.cut_short({"complete": false}), "a list that says complete: false is cut short")
	for whole: Variant in [true, 0.0, 1.0, 0, "no", null, [], {}]:
		check(not Protocol.cut_short({"complete": whole}), "complete: %s is not cut short" % [whole])
	check(not Protocol.cut_short({}), "nor is a list without the word")

func check_room_id_of() -> void:
	# The shapes a Room.Info arrives in: JSON's numbers are floats; a room in the dark or fog has no id; the
	# others are what a hand-made frame (a test, the demo studio) may carry.
	var cases: Array = [
		[{"id": 12345.0, "name": "A Road", "exits": {}}, "12345"],
		[{"id": 12345}, "12345"],
		[{"id": 0.0}, "0"],
		[{"id": 7.9}, "7"],
		[{"id": -3.0}, "-3"],
		[{"id": "4242"}, "4242"],
		[{"id": "north gate"}, "north gate"],
		[{"id": ""}, ""],
		[{"id": null}, ""],
		[{"id": true}, ""],
		[{"id": [1]}, ""],
		[{"name": "Somewhere dark"}, ""],
		[{}, ""],
	]
	for case: Array in cases:
		var fields: Dictionary = case[0]
		var got: String = Protocol.room_id_of(fields)
		check(got == str(case[1]) and got == reference(fields),
			"room_id_of(%s) is \"%s\" (\"%s\" expected, the old parse \"%s\")" % [str(fields), got, case[1], reference(fields)])

func check_modules() -> void:
	var before: PackedStringArray = ["Char 1", "Comm.Channel 1", "Event 1", "Group 1", "Room 1", "Room.Chars 1",
		"Room.Known 1", "MMapper.Map 1", "MMapper.Session 1", "MMapper.Terminal 1", "MMapper.Time 1",
		"MMapper.Weather 1", "MMapper.Combat 1", "MMapper.Room 1", "MMapper.Char 1", "MMapper.Xml 1",
		"MMapper.Shop 1", "MMapper.Guild 1", "MMapper.Inn 1", "MMapper.Trade 1", "MMapper.View 1",
		"MMapper.Account 1", "MMapper.Input 1", "MMapper.Log 1", "MMapper.Command 1", "MMapper.Comm 1", "MMapper.Question 1"]
	check(MumeLink.MODULES == before, "MumeLink subscribes to the same %d modules in the same order" % before.size())

## A package name that arrives as a String still reaches its signal through the constants.
func check_dispatch() -> void:
	var link := MumeLink.new()
	var heard: Array[String] = []
	link.terminal_output.connect(func(text: String, _source: String, _go_ahead: bool) -> void: heard.append("terminal " + text))
	link.position_changed.connect(func(_payload: Dictionary) -> void: heard.append("position"))
	link.protocol_error.connect(func(code: String, _message: String) -> void: heard.append("error " + code))
	link.channel_text.connect(func(_payload: Dictionary) -> void: heard.append("channel"))
	link.rooms_known.connect(func(package: String, _payload: Variant) -> void: heard.append(package))
	var incoming: String = "MMapper.Terminal.Output"
	link.dispatch(incoming, {"text": "hi"})
	link.dispatch("MMapper.Map.Position", {"serverId": 1.0})
	link.dispatch("MMapper.Session.Error", {"code": "busy"})
	link.dispatch("MMapper.Session.State", {"role": "driving"})
	link.dispatch("Comm.Channel.Text", {"channel": "tells"})
	link.dispatch("Room.Known.List", [])
	link.dispatch("Room.Known.Add", {})
	link.dispatch("Room.Known.Updated", {})
	link.dispatch("Room.Info", {"id": 1.0})
	check(heard == ["terminal hi", "position", "error busy", "channel", "Room.Known.List", "Room.Known.Add",
		"Room.Known.Updated"], "MumeLink.dispatch routes each package by name: %s" % str(heard))
	check(link.role == "driving", "MMapper.Session.State sets the role")
	link.free()

## A reader of the router's: what it heard, by name, into a shared list; dropped to show a freed reader is dropped.
class Listener:
	var said: String
	var heard: Array[String]
	func _init(name: String, into: Array[String]) -> void:
		said = name
		heard = into
	func hear(package: String, _payload: Variant) -> void:
		heard.append("%s %s" % [said, package])

## PackageRouter: one per link and one connection per signal; a package to its readers alone, in the order they
## registered (a reader keeps its first place, the readers of every package among them); the package's readers before
## the link's own signal of it, which comes after the link has noted it, as before the router; a reader registered on
## the way hears the next package; off() and a freed reader are gone.
func check_router() -> void:
	var link := MumeLink.new()
	var router: PackageRouter = PackageRouter.of(link)
	check(router != null and PackageRouter.of(link) == router, "a link has one router")
	check(link.package_received.get_connections().size() == 1 and link.session_state_changed.get_connections().size() == 1
		and link.link_state_changed.get_connections().size() == 1 and link.terminal_output.get_connections().size() == 1,
		"the router subscribes to each of the link's signals once")
	var heard: Array[String] = []
	var first := Listener.new("first", heard)
	var every := Listener.new("every", heard)
	var third := Listener.new("third", heard)
	router.on(Protocol.ROOM_INFO, first.hear)
	router.on_every(every.hear)
	router.on(Protocol.CHAR_NAME, third.hear)
	router.on(Protocol.CHAR_NAME, first.hear)
	link.dispatch(Protocol.CHAR_NAME, {"name": "Brog"})
	link.dispatch(Protocol.ROOM_INFO, {"id": 1.0})
	link.dispatch(Protocol.GROUP_SET, [])
	check(heard == ["first Char.Name", "every Char.Name", "third Char.Name", "first Room.Info", "every Room.Info",
		"every Group.Set"], "each package to its readers in registration order, a reader keeping its first place: %s" % str(heard))
	check(router.reads(first.hear, Protocol.CHAR_NAME) and not router.reads(third.hear, Protocol.ROOM_INFO)
		and router.reads(every.hear, Protocol.GROUP_SET), "reads() says who reads what")

	heard.clear()
	router.on(Protocol.MMAPPER_SESSION_STATE, func(_package: String, _payload: Variant) -> void: heard.append("package " + link.role))
	router.on_session_state(func(_payload: Dictionary) -> void: heard.append("state " + link.role))
	router.off(every.hear)
	link.dispatch(Protocol.MMAPPER_SESSION_STATE, {"role": "driving"})
	check(heard == ["package driving", "state driving"],
		"the link notes its role first, then the package's readers hear it, then the session state's: %s" % str(heard))

	heard.clear()
	var late := Listener.new("late", heard)
	var adds: Callable = func(package: String, _payload: Variant) -> void:
		heard.append("adds " + package)
		PackageRouter.of(link).on(Protocol.EVENT_SUN, late.hear)
	router.on(Protocol.EVENT_SUN, adds)
	link.dispatch(Protocol.EVENT_SUN, {"what": "rise"})
	link.dispatch(Protocol.EVENT_SUN, {"what": "set"})
	check(heard == ["adds Event.Sun", "adds Event.Sun", "late Event.Sun"],
		"a reader registered while a package is delivered hears the next one: %s" % str(heard))

	heard.clear()
	var count: int = router.handler_count()
	third = null
	router.off(first.hear)
	link.dispatch(Protocol.CHAR_NAME, {})
	link.dispatch(Protocol.ROOM_INFO, {})
	check(heard.is_empty() and router.handler_count() == count - 2,
		"off() and a freed reader: neither hears, and both are gone (%d of %d left)" % [router.handler_count(), count])
	link.free()
