# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")

const IMPORTED: PackedStringArray = [
	"#include extra",
	"#alias mylook=look",
	"#bind F8=mylook",
	"#list pace=slow,fast",
	"#button -icon flee Run={flee}",
	"#button Rest={rest}",
	"#action >glued ^The door is closed.={say glued}",
]

var ROOT: String = "user://rules_roundtrip_smoke-%d" % OS.get_process_id()
var app: Node3D
var link: OfflineLink
var commands: CommandRunner
var engine: CommandEngine
var seconds: float = 100.0

func _initialize() -> void:
	call_deferred("run")

func state(game: String) -> void:
	link.driving = true
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": game, "echo": true}]])

func play() -> void:
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	current_scene = app
	await settle(4)
	commands = app.commands
	engine = commands.engine
	engine.clock = func() -> float: return seconds
	await connect_and_play()

func connect_and_play() -> void:
	link.attached = true
	link.set_state("connected")
	state("playing")
	link.feed([[Protocol.CHAR_NAME, {"name": "Tester"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "position": "standing"}]])
	await settle(3)
	check(engine.listening.call(), "playing and driving, rules run")

func typed(line: String) -> void:
	seconds += 20.0
	link.sent.clear()
	commands.run_typed(line)

func write_rules(file: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ConfigTree.folder(ROOT))
	AtomicFile.write_text(ConfigTree.folder(ROOT).path_join(file), text)

func read_rules(file: String) -> String:
	return FileAccess.get_file_as_string(ConfigTree.folder(ROOT).path_join(file))

func saved() -> void:
	await await_until(func() -> bool: return not engine.tree.saving(), 5.0, "the rules saved")
	await settle()

func round_trip() -> void:
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.profiles_controller.apply_profile(app.profiles.create({"name": "Tester", "side": "free", "race": "man", "class": "mage"}))
	await settle()
	DirAccess.make_dir_recursive_absolute(ConfigTree.own_include_path(ROOT, "extra").get_base_dir())
	AtomicFile.write_text(ConfigTree.own_include_path(ROOT, "extra"), "#alias fromextra=look\n")
	write_rules("import.txt", "\n".join(IMPORTED) + "\n")
	typed("#import -char import.txt")
	typed("#export first.txt")
	var first: PackedStringArray = read_rules("first.txt").split("\n")
	for line: String in IMPORTED:
		check(first.has(line), "#export holds what #import read: %s" % line)
	await saved()
	typed("#reload")
	await saved()
	typed("#export second.txt")
	check_eq(read_rules("second.txt"), read_rules("first.txt"), "and the same text again after the rules are read again")

func echo_like_line() -> void:
	typed("#action >echo ^open door=say heard it")
	typed("open door")
	link.sent.clear()
	engine.hear_output("open door\n")
	check(link.sent == ["say heard it"], "a line equal to a command just sent reaches the actions: %s" % [link.sent])

func half_line() -> void:
	link.sent.clear()
	engine.hear_output("The door is clo")
	engine.hear_output("sed.\n")
	check(link.sent == ["say glued"], "a half line is finished by the next chunk: %s" % [link.sent])
	link.sent.clear()
	engine.hear_output("The door is clo")
	link.close()
	await connect_and_play()
	link.sent.clear()
	engine.hear_output("sed.\n")
	check(link.sent.is_empty(), "a half line does not outlive the link: %s" % [link.sent])
	engine.hear_output("The door is closed.\n")
	check(link.sent == ["say glued"], "and the first whole line after it is heard as it is: %s" % [link.sent])
	engine.hear_output("The door is clo")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "disconnected", "game": "playing", "echo": true}]])
	state("playing")
	link.feed([[Protocol.CHAR_NAME, {"name": "Tester"}]])
	link.feed([[Protocol.CHAR_VITALS, {"hp": 90, "maxhp": 100, "position": "standing"}]])
	await settle(3)
	check(engine.listening.call(), "playing again, rules run")
	link.sent.clear()
	engine.hear_output("sed.\n")
	check(link.sent.is_empty(), "a half line does not outlive MUME's side of the session: %s" % [link.sent])
	engine.hear_output("The door is closed.\n")
	check(link.sent == ["say glued"], "and a whole line after it is heard: %s" % [link.sent])

func capped() -> void:
	seconds += 20.0
	link.sent.clear()
	engine.run_rule("action probe", ";".join(range(40).map(func(_n: int) -> String: return "look")), {})
	check(not link.sent.is_empty() and link.sent.size() <= SendCap.A_SECOND, "a rule's sends are capped: %d" % link.sent.size())

func run() -> void:
	await play()
	await round_trip()
	echo_like_line()
	await half_line()
	capped()
	app.queue_free()
	await process_frame
	end_test()
