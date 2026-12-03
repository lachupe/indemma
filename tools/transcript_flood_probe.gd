# ticket: FEAT.481
extends SceneTree

# Walls of fast text (FEAT.481, the user 2026-12-03: "Are we sure capable of showing walls and walls of quickly flying
# text?"): a PK-like flood through the game's own path -- MMapper's terminal packages on a fake link, the session's
# terminal handler, ConsolePanel.write() -- into the Main transcript, at today's size and stretched over the whole
# window as transcript mode would. Off screen only, through the slots:
#
#   tools/godot_slot.sh tools/headless_gpu_run.sh --out=<storage>/flood/run --gpu=auto --display=xvfb \
#       --size=1920x1080 --done='^FLOOD done' -- --script res://tools/transcript_flood_probe.gd -- \
#       --map=$(tools/store_paths.py map) [--rate=200] [--seconds=60] [--sizes=today,full] [--scrollback=1000] [--json=PATH]
#
# For each size: `idle` (5 s, nothing arriving: the frame's floor) and `flood` (--seconds at --rate lines a second:
# combat rounds ending in a prompt with a go-ahead, a flee and the next room's description, tells and group tells,
# in MUME's ANSI colours). Each prints `FLOOD <size>_<phase>_<key>=value`: the frame time's p50, p95, p99 and max,
# frames over 16.7 ms and over the game's long frame (FrameStats.LONG_MS); feed_ms (a frame's terminal packages
# through the whole handler: the console's write, the collector, the actions' hearing), layout_ms (the transcript's
# lines laid out, which its drawing would do otherwise), the lines fed, the label's paragraphs and memory (static
# and the process's resident set) at the start and end. A timing probe: it reports, it never fails on a number
# (AGENTS.md principle 2). The world is drawn behind the text in both sizes (transcript mode will stop it): an upper
# bound. Xvfb caps the frame near 50 fps on the test machine: compare flood with idle, not with 60 fps.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const BUDGET_MS: float = 1000.0 / 60.0
const ESC: String = "\u001b"

var app: MapExplorer
var link: OfflineLink
var console: ConsolePanel
var rng := RandomNumberGenerator.new()
var results: Dictionary = {}
var round_no: int = 0

func _initialize() -> void:
	call_deferred("run")

func report(key: String, value: Variant) -> void:
	results[key] = value
	print("FLOOD %s=%s" % [key, ("%.3f" % value) if value is float else str(value)])

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "1200"))).timeout.connect(func() -> void:
		push_error("transcript_flood_probe: out of time")
		quit(2))
	OS.low_processor_usage_mode_sleep_usec = 0
	rng.seed = 481
	report("rendering_method", RenderingServer.get_current_rendering_method())
	report("adapter", RenderingServer.get_video_adapter_name().replace(" ", "_"))
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	link = OfflineLink.new()
	app = await HeadlessWorld.boot(self, map_path, OverlaySchema.GAME_OVERLAY, link)
	app.navigator.confirm_room(HeadlessWorld.argument("room", "117089"), true)
	console = app.console
	start_character()
	var window: MapWindow = app.window
	for frame: int in range(4000):
		await process_frame
		if window == null or (window.pending.is_empty() and window.retiring.is_empty()):
			if frame > 120:
				break
	# The Main transcript, as transcript mode shows it, with the shipped scrollback (--scrollback=N for another setting).
	console.scrollback_lines = int(HeadlessWorld.argument("scrollback", str(ConsolePanel.SCROLLBACK_LINES)))
	console.use_log(false)
	console.show_channel("main")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	report("window", str(root.get_visible_rect().size))
	report("scrollback_lines", console.scrollback_lines)
	var rate: float = float(HeadlessWorld.argument("rate", "200"))
	var seconds: float = float(HeadlessWorld.argument("seconds", "60"))
	for size: String in HeadlessWorld.list("sizes", PackedStringArray(["today", "full"])):
		if not size in ["today", "full"]:
			continue
		await phase(size, "idle", 5.0, 0.0)
		await phase(size, "flood", seconds, rate)
	breakdown(int(HeadlessWorld.argument("breakdown", "1500")))
	var out: String = HeadlessWorld.argument("json")
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(results, "\t"))
	print("FLOOD done")
	quit(0)

## Where a package's time goes: --breakdown packages of the same mix, each terminal handler the router holds called on
## its own with the package's text and timed (`FLOOD handler <object>.<method>_ms_per_package`), beside the whole
## delivery through the link (`FLOOD breakdown_feed_ms_per_package`: decoding and every handler).
func breakdown(count: int) -> void:
	if count <= 0:
		return
	var handlers: Array = PackageRouter.of(link).get("_events").get(&"terminal_output", [])
	var spent: Dictionary[String, int] = {}
	var whole: int = 0
	for index: int in count:
		var chunk: Array = next_chunk()
		var payload: Dictionary = (chunk[0] as Array)[1]
		var at: int = Time.get_ticks_usec()
		link.feed([chunk[0]])
		whole += Time.get_ticks_usec() - at
		for handler: Callable in handlers:
			var name: String = "%s.%s" % [handler.get_object().get_class() if handler.get_object() != null else "?", handler.get_method()]
			var script: Script = handler.get_object().get_script() if handler.get_object() != null else null
			if script != null and not script.get_global_name().is_empty():
				name = "%s.%s" % [script.get_global_name(), handler.get_method()]
			at = Time.get_ticks_usec()
			handler.call(str(payload["text"]), "mud", bool(payload["goAhead"]))
			spent[name] = spent.get(name, 0) + Time.get_ticks_usec() - at
			# The session's handler is one lambda: its parts, each on its own.
			var owner: Object = handler.get_object()
			if owner != null and owner.has_method("hear_text") and owner.get("console") != null:
				for part: String in parts(owner, str(payload["text"]), bool(payload["goAhead"])):
					spent[part] = spent.get(part, 0) + int(_part_usec[part])
	for lines: String in HeadlessWorld.list("label-lines", PackedStringArray([str(console.scrollback_lines)])):
		label_costs(count, int(lines))
	report("breakdown_packages", count)
	report("breakdown_feed_ms_per_package", whole / 1000.0 / count)
	for name: String in spent:
		report("handler %s_ms_per_package" % name, spent[name] / 1000.0 / count)

var _part_usec: Dictionary[String, int] = {}

## The transcript label's own work, on a label of its own as wide as the window with a full scrollback of the mix:
## each package's lines appended (append_text: the BBCode parsed), the as many oldest taken off (remove_paragraph), and
## the lines laid out again (get_content_height). `FLOOD label_<part>_ms_per_package`.
func label_costs(count: int, keep: int) -> void:
	var label := PassingText.new()
	label.bbcode_enabled = true
	label.scroll_following = true
	label.size = root.get_visible_rect().size
	(console.get_parent() as Node).add_child(label)
	var ansi := AnsiText.new()
	var rows: PackedStringArray = []
	while rows.size() < keep:
		for part: String in str(((next_chunk()[0] as Array)[1] as Dictionary)["text"]).replace("\r", "").split("\n"):
			rows.append(ansi.to_bbcode(part))
	label.text = "\n".join(rows.slice(0, keep))
	label.get_content_height()
	var spent: Dictionary[String, int] = {"append_text": 0, "remove_paragraph": 0, "layout": 0}
	for index: int in count:
		var shown: PackedStringArray = []
		for part: String in str(((next_chunk()[0] as Array)[1] as Dictionary)["text"]).replace("\r", "").split("\n"):
			shown.append(ansi.to_bbcode(part))
		var at: int = Time.get_ticks_usec()
		label.append_text("\n" + "\n".join(shown))
		var appended: int = Time.get_ticks_usec()
		for _drop: int in shown.size():
			label.remove_paragraph(0, true)
		var removed: int = Time.get_ticks_usec()
		label.get_content_height()
		spent["append_text"] += appended - at
		spent["remove_paragraph"] += removed - appended
		spent["layout"] += Time.get_ticks_usec() - removed
	for part: String in spent:
		report("label%d_%s_ms_per_package" % [keep, part], spent[part] / 1000.0 / count)
	report("label%d_paragraphs" % keep, label.get_paragraph_count())
	# Writing the whole scrollback again (ConsolePanel.render_all()), the other way to take old lines off: once.
	var whole: String = "\n".join(rows.slice(0, keep))
	var at: int = Time.get_ticks_usec()
	label.text = ""
	label.text = whole
	label.get_content_height()
	report("label%d_rewrite_ms" % keep, (Time.get_ticks_usec() - at) / 1000.0)
	label.queue_free()

## The session terminal handler's parts on `text`, each timed into _part_usec; returns their names.
func parts(session: Object, text: String, go_ahead: bool) -> PackedStringArray:
	var calls: Dictionary[String, Callable] = {
		"session.console.write": func() -> void: (session.get("console") as ConsolePanel).write(text, go_ahead),
		"ansi.to_bbcode (inside console.write)": func() -> void: AnsiText.new().to_bbcode(text),
		"session.collector.capture.output_received": func() -> void:
			var collector: Object = session.get("collector")
			if collector != null:
				collector.get("capture").output_received(text, "mud", go_ahead),
		"session.hear_text": func() -> void: session.call("hear_text", text),
		"session.commands.engine.hear_output": func() -> void:
			var commands: Object = session.get("commands")
			if commands != null:
				commands.get("engine").hear_output(text, go_ahead),
	}
	for name: String in calls:
		var at: int = Time.get_ticks_usec()
		calls[name].call()
		_part_usec[name] = Time.get_ticks_usec() - at
	return PackedStringArray(calls.keys())

## A character in a fight, as hud_probe has one: named, vitals, a group of three, an opponent.
func start_character() -> void:
	link.feed([ProtocolFrames.session_state({"upstream": "connected", "role": "driving", "echo": true})])
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "race": "Man", "subrace": "Eriadorian", "level": 20})])
	var members: Array = []
	for index: int in range(3):
		members.append({"id": 10 + index, "name": "Member%d" % index, "hp": 80, "maxhp": 100, "mp": 50, "maxmp": 90,
			"mana": 30, "maxmana": 40, "race": "man", "position": "standing", "mapid": 117089})
	link.feed([ProtocolFrames.group_set(members)])
	link.feed([ProtocolFrames.room_chars_set([ProtocolFrames.room_char_fighting(7, "a black-haired Orc", "you")]),
		ProtocolFrames.char_vitals({"opponent": "a black-haired Orc", "opponent-hits": "hurt", "position": "fighting"})])

## The window's size for the transcript: today's (the HUD's own layout) or the whole window (transcript mode).
func place(size: String) -> void:
	if size == "full":
		console.position = Vector2.ZERO
		console.size = root.get_visible_rect().size

func phase(size: String, tag: String, seconds: float, rate: float) -> void:
	var key: String = "%s_%s" % [size, tag]
	place(size)
	for frame: int in range(30):
		await process_frame
		place(size)
	report(key + "_transcript_size", str(console.transcript.size))
	var times: Array[float] = []
	var feeds: Array[float] = []
	var layouts: Array[float] = []
	var fed: int = 0
	var packages: int = 0
	var static_start: int = OS.get_static_memory_usage()
	var rss_start: int = rss_kb()
	var rss_peak: int = rss_start
	var began: int = Time.get_ticks_usec()
	var last: int = began
	while Time.get_ticks_usec() - began < int(seconds * 1000000.0):
		var feed_at: int = Time.get_ticks_usec()
		var due: int = int(rate * float(feed_at - began) / 1000000.0)
		while fed < due:
			var chunk: Array = next_chunk()
			link.feed([chunk[0]])
			fed += int(chunk[1])
			packages += 1
		var layout_at: int = Time.get_ticks_usec()
		console.transcript.get_content_height()
		var laid: int = Time.get_ticks_usec()
		feeds.append((layout_at - feed_at) / 1000.0)
		layouts.append((laid - layout_at) / 1000.0)
		await process_frame
		place(size)
		var now: int = Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
		if times.size() % 60 == 0:
			rss_peak = maxi(rss_peak, rss_kb())
	var elapsed: float = (Time.get_ticks_usec() - began) / 1000000.0
	report(key + "_frames", times.size())
	report(key + "_fps", times.size() / elapsed)
	report(key + "_frame_ms_p50", percentile(times, 0.5))
	report(key + "_frame_ms_p95", percentile(times, 0.95))
	report(key + "_frame_ms_p99", percentile(times, 0.99))
	report(key + "_frame_ms_max", percentile(times, 1.0))
	report(key + "_frames_over_budget", times.filter(func(ms: float) -> bool: return ms > BUDGET_MS).size())
	report(key + "_frames_over_long", times.filter(func(ms: float) -> bool: return ms > FrameStats.LONG_MS).size())
	report(key + "_feed_ms_p50", percentile(feeds, 0.5))
	report(key + "_feed_ms_p95", percentile(feeds, 0.95))
	report(key + "_feed_ms_max", percentile(feeds, 1.0))
	report(key + "_layout_ms_p50", percentile(layouts, 0.5))
	report(key + "_layout_ms_p95", percentile(layouts, 0.95))
	report(key + "_layout_ms_max", percentile(layouts, 1.0))
	report(key + "_lines_fed", fed)
	report(key + "_lines_per_s", fed / elapsed)
	report(key + "_packages", packages)
	report(key + "_main_lines", console.all_lines().size())
	report(key + "_label_paragraphs", console.transcript.get_paragraph_count())
	report(key + "_label_lines", console.transcript.get_line_count())
	report(key + "_static_mb_start", static_start / 1048576.0)
	report(key + "_static_mb_end", OS.get_static_memory_usage() / 1048576.0)
	report(key + "_rss_mb_start", rss_start / 1024.0)
	report(key + "_rss_mb_end", rss_kb() / 1024.0)
	report(key + "_rss_mb_peak", maxi(rss_peak, rss_kb()) / 1024.0)

## The process's resident set in kB (Linux), 0 where it cannot be read.
func rss_kb() -> int:
	var file := FileAccess.open("/proc/self/status", FileAccess.READ)
	if file == null:
		return 0
	# A /proc file says its length is 0: read it a line at a time.
	while not file.eof_reached():
		var row: String = file.get_line()
		if row.begins_with("VmRSS:"):
			return int(row.split(":")[1].strip_edges().split(" ")[0])
	return 0

func percentile(values: Array[float], share: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	return sorted[mini(sorted.size() - 1, int(sorted.size() * share))]

# -- The flood: what MUME sends in a fight, as MMapper relays it -----------------------------------------------------

func c(code: String, text: String) -> String:
	return "%s[%sm%s%s[0m" % [ESC, code, text, ESC]

const FOES: PackedStringArray = ["the black-haired Orc", "Gorbag", "a tall Easterling", "Idrinor the Elf", "a cave troll"]
const VERBS: PackedStringArray = ["slash", "pierce", "crush", "cleave", "stab", "hit", "smite"]
const HOW: PackedStringArray = ["very hard", "extremely hard", "hard", "", "barely"]
const PARTS: PackedStringArray = ["body", "head", "left arm", "right leg", "chest", "left hand", "neck"]
const DESC: PackedStringArray = [
	"The narrow path winds between towering grey rocks, and the wind howls through the cracks above. Loose stones",
	"litter the ground, making every step treacherous. To the north the path climbs towards a dark pass, while to",
	"the south it falls away into a valley shrouded in mist. Bones lie scattered among the rocks, picked clean.",
]

## The next package's text and how many lines it holds: [frame, lines].
func next_chunk() -> Array:
	round_no += 1
	var pick: int = rng.randi_range(0, 99)
	var text: String
	var go_ahead: bool = true
	if pick < 60:
		text = combat_round()
	elif pick < 75:
		text = room_flash()
	elif pick < 90:
		text = tells()
		go_ahead = false
	else:
		text = "%s\r\n%s\r\n" % [c("1;31", "You are hit by a poisoned arrow!"), c("33", "You feel very sick.")] + prompt()
	return [ProtocolFrames.terminal_output(text, "mud", go_ahead), text.count("\n") + (1 if go_ahead else 0)]

func foe() -> String:
	return FOES[rng.randi_range(0, FOES.size() - 1)]

func blow(mine: bool) -> String:
	var verb: String = VERBS[rng.randi_range(0, VERBS.size() - 1)]
	var how: String = HOW[rng.randi_range(0, HOW.size() - 1)]
	var part: String = PARTS[rng.randi_range(0, PARTS.size() - 1)]
	if mine:
		return c("1;32", "You %s %s %sin the %s." % [verb, foe(), (how + " ") if not how.is_empty() else "", part])
	var who: String = foe()
	return c("1;31", "%s%s %ses you %sin your %s." % [who.left(1).to_upper(), who.substr(1), verb,
		(how + " ") if not how.is_empty() else "", part])

func prompt() -> String:
	var hp: PackedStringArray = ["Fine", "Hurt", "Wounded", "Bad", "Awful"]
	return "%s HP:%s MV:Tired S:%s>" % [c("1;37", "*"), c("33" if rng.randi() % 2 == 0 else "1;31", hp[rng.randi_range(0, 4)]),
		c("38;5;208", "Bad")]

func combat_round() -> String:
	var lines: PackedStringArray = []
	for index: int in rng.randi_range(2, 5):
		lines.append(blow(rng.randi() % 2 == 0))
	if rng.randi() % 4 == 0:
		lines.append(c("1;33", "%s is dead! R.I.P." % foe().capitalize()))
	lines.append("")
	return "\r\n".join(lines) + prompt()

func room_flash() -> String:
	var lines: PackedStringArray = ["You flee head over heels.", c("32", "A Narrow Mountain Path %d" % (round_no % 97))]
	for row: String in DESC:
		lines.append(row)
	lines.append(c("1;36", "Exits: north, south, [west]."))
	for index: int in rng.randi_range(1, 3):
		lines.append(c("1;33", "%s is standing here, fighting you." % foe().capitalize()))
	lines.append("")
	return "\r\n".join(lines) + prompt()

func tells() -> String:
	var who: String = ["Arandil", "Morgoth", "Thoron", "Eldarin"][rng.randi_range(0, 3)]
	var long: String = "orcs at the ford, three of them, one shaman casting, we hold the bridge and you come from the north side NOW"
	return "%s\r\n%s\r\n" % [c("1;35", "%s tells you '%s'" % [who, long.left(rng.randi_range(20, long.length()))]),
		c("36", "%s narrates 'pk at weathertop, come help'" % who)]
