class_name Inspector
extends Node

signal flowed(entry: Dictionary)
signal wired(entry: Dictionary)

const DEPTH_MOST: int = 4
const ENTRIES_MOST: int = 200
const BRIEF_MOST: int = 160
const PAYLOAD_MOST: int = 4000
const FOUND_MOST: int = 60
const NODES_A_FRAME: int = 2000
const SLOW_NOTED_EVERY_MSEC: int = 1000
const STATE_LOOKED_AT_EVERY_MSEC: int = 250
const ANSWER_MOST: int = 1 << 23
const SPELLED: PackedStringArray = ["story", "wire"]
const PHRASE_LEAST: int = 4
const NAME_LEAST: int = 3
const QUOTED_DEEP: int = 4
const FOLDER: String = "user://inspector"
const NAME_LETTERS: String = "abcdefghijklmnopqrstuvwxyz0123456789_-"
const NAME_MOST: int = 40
const PASS_PHRASE: String = "<pass phrase>"
const ACCOUNT: String = "<account>"
const READ: String = "read"
const REFLECTING: PackedStringArray = ["set", "set_deferred", "set_indexed", "set_script", "call", "callv", "call_deferred", "call_deferred_thread_group",
	"call_thread_safe", "set_thread_safe", "set_deferred_thread_group", "propagate_call", "rpc", "rpc_id"]

var ports: Contexts
var root: Node
var error_ring: ErrorRing
var rules: CommandEngine
var record := InspectorRecord.new()
var followed: PackedStringArray = []
var by_hand: bool = false
var recording: bool = false
var words: Dictionary[String, Callable] = {}
var _wanted_by: Dictionary[StringName, bool] = {}
var _told_to: Dictionary[String, int] = {}
var _before: Dictionary = {}
var _open: Dictionary = {}
var _made: Dictionary = {}
var _last_lines: Dictionary[String, String] = {}
var _heard: Array[Array] = []
var _phrases: Dictionary[String, bool] = {}
var _names: Dictionary[String, bool] = {}
var _letters: int = 0
var _frame_usec: int = 0
var _worst_usec: int = 0
var _all_usec: int = 0
var _all_frames: int = 0
var _slow_frame: int = -1
var _rest: PackedByteArray = []
var _rest_at: int = 0
var _held_frame: Dictionary = {}
var _held_usec: int = 0
var _held_since_msec: int = 0
var _held_lengths: Array[float] = []
var _delivering: bool = false
var _settled: bool = false
var _state_due_msec: int = 0
var looked_at_state: int = 0

func _init(contexts: Contexts) -> void:
	ports = contexts
	name = "Inspector"
	words = {
		"about": func(_args: String) -> Dictionary: return about(),
		"state": func(_args: String) -> Dictionary: return {"state": plain(state(), DEPTH_MOST)},
		"look": look,
		"find": find_named,
		"errors": func(_args: String) -> Dictionary: return {"errors": Array(error_ring.entries()), "older_dropped": error_ring.dropped()},
		"frames": func(_args: String) -> Dictionary: return frames(),
		"dialogs": func(args: String) -> Dictionary: return {"dialogs": open_windows(args)},
		"story": func(args: String) -> Dictionary: return await spelled_out("story", args),
		"wire": wire,
		"trace": trace,
		"moment": keep_moment,
		"save": save,
	}

func _ready() -> void:
	set_process(recording)
	ports.commands.sink.on_private = keep_private
	ports.session.link_now().package_judged.connect(learn_account)

func learn_account(package: String, body: String, _why_dropped: String) -> void:
	if package != Protocol.MMAPPER_ACCOUNT_CHARS:
		return
	var chars: Variant = parsed(body)
	if chars is Dictionary:
		var fields: Dictionary = chars
		keep_private(str(fields.get("account", "")), false)

func keep_private(text: String, secret: bool) -> void:
	if not secret:
		_names[text.strip_edges()] = true
	elif recording:
		_phrases[text] = true

func ask(word: String, args: String = "") -> Dictionary:
	if not words.has(word):
		return failed("nothing called '%s'; there is: %s" % [word, ", ".join(words.keys())])
	if recording:
		settle_between()
	var told: Dictionary = await words[word].call(args)
	return told if word in SPELLED else masked(told)

func unheard(act: Callable) -> void:
	if recording:
		settle()
	act.call()
	if recording:
		shown()

func start_recording(wanted: bool, by: StringName) -> void:
	if wanted:
		_wanted_by[by] = true
	else:
		_wanted_by.erase(by)
	var on: bool = not _wanted_by.is_empty()
	if recording == on:
		return
	recording = on
	set_process(on)
	if on:
		_heard = listened_to()
	for pair: Array in _heard:
		var told: Signal = pair[0]
		var heard: Callable = pair[1]
		if on:
			told.connect(heard)
		else:
			told.disconnect(heard)
	ports.session.link_now().keep_wire(on)
	_delivering = false
	_settled = false
	_rest.clear()
	_frame_usec = 0
	_worst_usec = 0
	_all_usec = 0
	_all_frames = 0
	_open = {}
	_made = {}
	forget_slow_frame()
	if on:
		_before = state().duplicate(true)
		shown()
	else:
		_before = {}
		_phrases.clear()
		record.clear()

func listened_to() -> Array[Array]:
	var link: MumeLink = ports.session.link_now()
	var hud: Hud = ports.ui.hud
	return [[link.delivery_began, delivery_began], [link.delivery_ended, delivery_ended],
		[link.package_judged, judged], [link.package_read, read_through], [link.package_sent, sent],
		[link.wire_read, pass_read], [link.wire_passed, pass_wire],
		[ports.session.readers.important_log.judged, line_judged],
		[rules.action_matched, func(rule: String, line: String, captures: Dictionary) -> void: note("matched", {"rule": rule, "line": line, "captures": captures})],
		[rules.rule_ran, func(rule: String, commands: String) -> void: note("ran", {"rule": rule, "commands": commands})],
		[hud.highlight_notice.told, said_in("a notice beside the player frame")],
		[hud.group_calls().told, said_in("a banner over the fight")],
		[hud.messages.told, said_in("a floating message")],
		[hud.notices.told, said_in("an effect notice")],
		[ports.ui.status.told, said_in("the status line")],
		[hud.reactions.rang, func(sound: String) -> void: note("sound", {"sound": sound})]]

func said_in(place: String) -> Callable:
	return func(words_shown: String, colour: String) -> void: note(place, {"words": words_shown, "colour": colour})

func note(what: String, fields: Dictionary) -> void:
	var done: Dictionary = {"did": what, "t": snappedf(Time.get_unix_time_from_system(), 0.001)}
	done.merge(fields)
	var steps: Array = _open.get_or_add("did", [])
	steps.append(done)

func line_judged(fields: Dictionary, verdict: Dictionary) -> void:
	var decided: Array[Dictionary] = []
	for decision: Dictionary in verdict.get("decisions", []):
		decided.append({"field": decision["field"], "source": TypedRead.text(decision, "source"), "rule": TypedRead.text(decision, "rule_id")})
	var told: Dictionary = {"line": TypedRead.text(fields, "plain"), "kind": TypedRead.text(verdict, "kind_id"), "level": TypedRead.int_of(verdict, "level"),
		"route": TypedRead.text(fields, "route", "log"), "zone": TypedRead.text(verdict, "zone"), "rules": decided}
	var style: Dictionary = TypedRead.dict(verdict, "style")
	if not style.is_empty():
		told["mark"] = style
	note("judged", told)

func _process(_delta: float) -> void:
	FrameBudget.begin(&"session.inspector")
	var from: int = Time.get_ticks_usec()
	settle(state_is_due())
	if not _rest.is_empty() and not ports.session.link_now().is_open():
		tell_rest()
	note_slow_frame()
	_frame_usec += Time.get_ticks_usec() - from
	_worst_usec = maxi(_worst_usec, _frame_usec)
	_all_usec += _frame_usec
	_all_frames += 1
	_frame_usec = 0
	FrameBudget.end(&"session.inspector")

func delivery_began() -> void:
	_delivering = true
	_settled = false

func delivery_ended() -> void:
	_delivering = false

func settle_between() -> void:
	if not (_delivering and _settled):
		settle()

func judged(package: String, body: String, why_dropped: String) -> void:
	FrameBudget.begin(&"session.inspector")
	var from: int = Time.get_ticks_usec()
	settle_between()
	_settled = false
	_made = ports.session.link_now().origin
	_open = {"package": package, "payload": cut(body, PAYLOAD_MOST), "kept": why_dropped.is_empty()}
	if body.length() > PAYLOAD_MOST:
		_open["cut_from"] = body.length()
	if not why_dropped.is_empty():
		_open["why"] = why_dropped
	if by_hand:
		_open["by_hand"] = true
	_frame_usec += Time.get_ticks_usec() - from
	FrameBudget.end(&"session.inspector")

func read_through(_package: String) -> void:
	FrameBudget.begin(&"session.inspector")
	var from: int = Time.get_ticks_usec()
	settle()
	_settled = true
	_made = {}
	_frame_usec += Time.get_ticks_usec() - from
	FrameBudget.end(&"session.inspector")

func sent(package: String, payload: Variant) -> void:
	var from: int = Time.get_ticks_usec()
	if package == Protocol.MMAPPER_INPUT_COMMAND:
		var command: Dictionary = payload
		var line: String = str(command.get("text", ""))
		if not ports.session.remote_echo():
			keep_private(line, true)
		elif ports.ui.login_dialog() != null and ports.ui.login_dialog().kind == LoginDialog.KIND_NAME:
			keep_private(line, false)
	settle()
	if not recording:
		return
	tell("client", with_origin({"package": package, "payload": cut(JSON.stringify(payload), PAYLOAD_MOST)}))
	_frame_usec += Time.get_ticks_usec() - from

func with_origin(told: Dictionary) -> Dictionary:
	if not _made.is_empty():
		told["made"] = _made
	return told

func pass_read(at: int, size: int, on_the_socket: int, came: float) -> void:
	FrameBudget.begin(&"session.inspector")
	var from: int = Time.get_ticks_usec()
	settle_between()
	if at == 0:
		tell_rest()
	var told: Dictionary = {"at": at, "size": size, "raw": on_the_socket, "came": snappedf(came, 0.0001)}
	wired.emit(record.add(READ, told, JSON.stringify(told).length()))
	_frame_usec += Time.get_ticks_usec() - from
	FrameBudget.end(&"session.inspector")

func pass_wire(way: String, at: int, bytes: PackedByteArray) -> void:
	FrameBudget.begin(&"session.inspector")
	var from: int = Time.get_ticks_usec()
	settle_between()
	if way == MumeLink.FROM_MUME:
		if not _rest.is_empty() and _rest_at + _rest.size() == at:
			at = _rest_at
			bytes = _rest + bytes
			_rest.clear()
		tell_rest()
		var held: int = WireBytes.begun(bytes, hidden())
		_rest = bytes.slice(bytes.size() - held)
		_rest_at = at + bytes.size() - held
		bytes = bytes.slice(0, bytes.size() - held)
	tell_wire(way, at, bytes)
	_frame_usec += Time.get_ticks_usec() - from
	FrameBudget.end(&"session.inspector")

func tell_rest() -> void:
	var rest: PackedByteArray = _rest.duplicate()
	_rest.clear()
	tell_wire(MumeLink.FROM_MUME, _rest_at, rest)

func tell_wire(way: String, at: int, bytes: PackedByteArray) -> void:
	if bytes.is_empty():
		return
	var clean: PackedByteArray = WireBytes.cleaned(bytes, hidden())
	if way == MumeLink.TO_MUME:
		clean = WireBytes.without_login(clean)
		if not ports.session.remote_echo():
			clean = WireBytes.without_typed(clean)
	var told: Dictionary = {"at": at, "bytes": Marshalls.raw_to_base64(clean)}
	if clean != bytes:
		told["masked"] = true
		told["size"] = bytes.size()
	wired.emit(record.add(way, told, str(told["bytes"]).length()))

static func seconds_of(args: String) -> float:
	return args.to_float() if args.is_valid_float() else 60.0

func wire(args: String) -> Dictionary:
	var why: String = ports.session.link_now().no_wire()
	if not why.is_empty():
		return failed(why)
	return await spelled_out("wire", args)

func spelled_out(word: String, args: String) -> Dictionary:
	var now: float = Time.get_unix_time_from_system()
	var from: float = now - seconds_of(args)
	var entries: Array[Dictionary] = record.entries.duplicate()
	var secrets: Array[PackedStringArray] = hidden()
	var told: Dictionary = {}
	await aside(func() -> void: told.merge(newest_that_fit(entries, from, word == "wire", secrets, ANSWER_MOST)))
	var rows: Array = told["rows"]
	var answer: Dictionary = {word: rows, "recording": recording}
	var left_out: int = told["left_out"]
	if left_out > 0:
		var oldest: Dictionary = rows[0] if not rows.is_empty() else {}
		var fits: float = snappedf(now - TypedRead.num(oldest, "t", now), 0.1)
		answer["left_out"] = left_out
		answer["fits_s"] = fits
		answer["note"] = "too large to send whole: the last %.1f s fit, %d earlier entries are left out" % [fits, left_out]
	return answer

static func newest_that_fit(entries: Array[Dictionary], from: float, bytes_only: bool, secrets: Array[PackedStringArray], most: int) -> Dictionary:
	var rows: Array[Dictionary] = []
	var size: int = 0
	var left_out: int = 0
	for at: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[at]
		if InspectorRecord.told_at(entry) < from or (bytes_only and not entry.has("bytes")):
			continue
		if left_out == 0:
			var row: Dictionary = WireBytes.readable(entry)
			var text: String = JSON.stringify(row)
			var clean_text: String = without(text, secrets)
			size += clean_text.to_utf8_buffer().size() + 1
			if size <= most:
				rows.append(taken_clean(row, text, clean_text))
				continue
		left_out += 1
	rows.reverse()
	return {"rows": rows, "left_out": left_out}

func trace(args: String) -> Dictionary:
	var entries: Array[Dictionary] = record.entries.duplicate()
	var secrets: Array[PackedStringArray] = hidden()
	var told: Dictionary = {}
	await aside(func() -> void: told.merge(LineTrace.of(entries, args, secrets)))
	return told

func aside(work: Callable) -> void:
	var task: int = Workers.start(work, null, false, "Inspector answer")
	Workers.owe(task)
	while not Workers.is_done(task):
		await root.get_tree().process_frame
	Workers.wait(task)
	Workers.forget(task)

func state_is_due() -> bool:
	return not followed.is_empty() or not _open.is_empty() or Time.get_ticks_msec() >= _state_due_msec

func settle(state_too: bool = true) -> void:
	var numbers: Dictionary = {}
	var fresh: Dictionary = shown(numbers)
	var changed: Dictionary = {}
	if state_too or not fresh.is_empty():
		_state_due_msec = Time.get_ticks_msec() + STATE_LOOKED_AT_EVERY_MSEC
		looked_at_state += 1
		changed = InspectorRecord.catch_up(_before, state())
	if _open.is_empty() and changed.is_empty() and fresh.is_empty():
		return
	var told: Dictionary = _open
	_open = {}
	if not changed.is_empty():
		told["changed"] = changed
	if not fresh.is_empty():
		told["shown"] = fresh
		told["lines"] = numbers
	tell("core" if told.has("package") else "engine", with_origin(told))

func note_slow_frame() -> void:
	var now: int = Time.get_ticks_msec()
	var budget: FrameBudget = FrameBudget.shared()
	if budget != null and not budget.last_frame.is_empty():
		var frame: int = Engine.get_process_frames()
		var usec: int = budget.last_frame.get("frame_usec", 0)
		if usec > budget.long_frame_usec() and frame != _slow_frame:
			_slow_frame = frame
			keep_slow_frame(usec, budget.last_frame, now)
	tell_slow_frame(now)

func keep_slow_frame(usec: int, frame: Dictionary, now_msec: int) -> void:
	if _held_frame.is_empty():
		_held_since_msec = now_msec
	_held_lengths.append(snappedf(usec / 1000.0, 0.1))
	if usec > _held_usec:
		_held_usec = usec
		_held_frame = frame

func tell_slow_frame(now_msec: int) -> void:
	if _held_frame.is_empty() or now_msec - _held_since_msec < SLOW_NOTED_EVERY_MSEC:
		return
	var told: Dictionary = {"ms": snappedf(_held_usec / 1000.0, 0.1), "frame": plain(_held_frame, 3)}
	if _held_lengths.size() > 1:
		told["left_out"] = _held_lengths.size() - 1
		told["all_ms"] = _held_lengths.duplicate()
	forget_slow_frame()
	tell("frame", told)

func forget_slow_frame() -> void:
	_held_frame = {}
	_held_usec = 0
	_held_lengths.clear()

func tell(who: String, what: Dictionary) -> void:
	var clean: Dictionary = masked(what)
	flowed.emit(record.add(who, clean, _letters))

func phrases_kept() -> int:
	return _phrases.size()

func hidden() -> Array[PackedStringArray]:
	var phrases: Dictionary[String, bool] = _phrases.duplicate()
	var names: Dictionary[String, bool] = _names.duplicate()
	if ports.ui.login_dialog() != null:
		phrases[ports.ui.login_dialog().password_field.text] = true
		if ports.ui.login_dialog().kind == LoginDialog.KIND_NAME:
			names[ports.ui.login_dialog().name_field.text.strip_edges()] = true
	if ports.ui.console.input.secret:
		phrases[ports.ui.console.input.text] = true
	var pairs: Array[PackedStringArray] = []
	for text: String in longest_first(phrases):
		if text.length() >= PHRASE_LEAST:
			pairs.append(PackedStringArray([text, PASS_PHRASE]))
	for text: String in longest_first(names):
		if text.length() >= NAME_LEAST and not text.is_valid_float():
			pairs.append(PackedStringArray([text, ACCOUNT]))
	return pairs

static func longest_first(texts: Dictionary[String, bool]) -> Array[String]:
	var sorted: Array[String] = []
	sorted.assign(texts.keys())
	sorted.sort_custom(func(one: String, other: String) -> bool: return one.length() > other.length())
	return sorted

func cut(text: String, most: int) -> String:
	if text.length() <= most:
		return text
	var kept: String = text.left(most)
	for pair: PackedStringArray in hidden():
		for length: int in range(pair[0].length() - 1, 0, -1):
			if kept.to_lower().ends_with(pair[0].left(length).to_lower()):
				kept = kept.left(kept.length() - length)
				break
	return kept

func masked(told: Dictionary) -> Dictionary:
	var text: String = JSON.stringify(told)
	var clean_text: String = without(text, hidden())
	_letters = clean_text.length()
	return taken_clean(told, text, clean_text)

static func taken_clean(told: Dictionary, text: String, clean_text: String) -> Dictionary:
	if clean_text == text:
		return told
	var clean: Variant = parsed(clean_text)
	return clean if clean is Dictionary else failed("the answer held a secret and could not be cleaned")

static func without(json_text: String, secrets: Array[PackedStringArray]) -> String:
	var text: String = json_text
	for pair: PackedStringArray in secrets:
		var written: String = pair[0]
		for depth: int in QUOTED_DEEP:
			var quoted: String = JSON.stringify(written)
			quoted = quoted.substr(1, quoted.length() - 2)
			if depth > 0 and quoted == written:
				break
			written = quoted
			if text.containsn(written):
				text = replaced(text, written, pair[1])
	return text

static func parsed(text: String) -> Variant:
	var json := JSON.new()
	return json.data if json.parse(text) == OK else null

static func replaced(text: String, secret: String, instead: String) -> String:
	if instead == PASS_PHRASE:
		return text.replacen(secret, instead)
	var clean: String = ""
	var from: int = 0
	var at: int = text.findn(secret)
	while at >= 0:
		var end: int = at + secret.length()
		if starts_word(text, at) and (end >= text.length() or not in_word(text[end])):
			clean += text.substr(from, at - from) + instead
			from = end
			at = text.findn(secret, end)
		else:
			at = text.findn(secret, at + 1)
	return clean + text.substr(from)

static func in_word(letter: String) -> bool:
	return letter == "_" or letter.is_valid_int() or letter.to_lower() != letter.to_upper()

static func starts_word(text: String, at: int) -> bool:
	if at == 0 or not in_word(text[at - 1]) or (at >= 2 and text[at - 2] == "\\" and text[at - 1] in "bfnrtv"):
		return true
	if text[at - 1] != "m":
		return false
	var code: int = at - 2
	while code >= 0 and text[code] in "0123456789;":
		code -= 1
	return code >= 0 and text[code] == "["

func about() -> Dictionary:
	return {
		"version": str(ProjectSettings.get_setting("application/config/version", "")),
		"godot": str(Engine.get_version_info()["string"]),
		"build": "release" if OS.has_feature("template") else "source",
		"system": OS.get_name(),
		"renderer": str(RenderingServer.get_current_rendering_method()),
		"gpu": RenderingServer.get_video_adapter_name(),
		"window": str(root.get_window().size),
		"up_s": Time.get_ticks_msec() / 1000,
		"developer": ports.ui.hud.menu.registry.developer,
		"recording": recording,
		"link": {"state": ports.session.link_now().state, "to": ports.session.link_now().target(), "last_error": ports.session.link_now().last_error},
	}

func frames() -> Dictionary:
	var budget: FrameBudget = FrameBudget.shared()
	var told: Dictionary = {"now": engine(), "memory": plain(ProcessMemory.read(), 2)}
	if budget != null:
		told["last_frame"] = plain(budget.last_frame, 3)
		told["long_from_ms"] = budget.long_frame_usec() / 1000.0
	if _all_frames > 0:
		told["recording_costs"] = {"ms_a_frame": snappedf(_all_usec / 1000.0 / _all_frames, 0.001), "worst_ms": snappedf(_worst_usec / 1000.0, 0.01),
			"frames": _all_frames, "entries": record.entries.size(), "letters": record.letters}
	told["slow"] = record.entries.filter(func(entry: Dictionary) -> bool: return entry["from"] == "frame").slice(-20)
	return told

func find_named(wanted: String) -> Dictionary:
	if wanted.is_empty():
		return failed("find WORD: part of a node's name or kind")
	var found: Array[String] = []
	var waiting: Array[Node] = [root]
	var seen: int = 0
	while not waiting.is_empty() and found.size() < FOUND_MOST:
		var next: Variant = waiting.pop_back()
		if not is_instance_valid(next):
			continue
		var node: Node = next
		seen += 1
		if str(node.name).containsn(wanted) or kind_of(node).containsn(wanted):
			found.append("%s (%s)" % [root.get_path_to(node), kind_of(node)])
		waiting.append_array(node.get_children())
		if seen % NODES_A_FRAME == 0:
			await root.get_tree().process_frame
	return {"found": found, "nodes_seen": seen, "all_seen": waiting.is_empty()}

static func is_bare(label: String) -> bool:
	return not label.is_empty() and label.length() <= NAME_MOST and Array(label.split("")).all(func(letter: String) -> bool: return letter in NAME_LETTERS)

func keep_moment(label: String) -> Dictionary:
	if not is_bare(label):
		return failed("moment NAME: small letters, digits, - and _")
	return {"moment": label, "entries": record.keep(label), "recording": recording}

func save(label: String) -> Dictionary:
	if not is_bare(label):
		return failed("save NAME: small letters, digits, - and _")
	var folder: String = FOLDER.path_join(label)
	if DirAccess.dir_exists_absolute(folder):
		return failed("%s is taken" % label)
	DirAccess.make_dir_recursive_absolute(folder)
	var moment: Array = record.moments.get(label, record.entries)
	var kept: Array = moment.duplicate()
	var told: Dictionary[String, Dictionary] = {}
	for word: String in ["about", "state", "errors", "frames", "dialogs"]:
		told[word] = await ask(word)
	var writing: IoJob = IoQueue.run(write_moment.bind(folder, kept, told, hidden()), folder)
	while writing.is_alive():
		await root.get_tree().process_frame
	var written: bool = writing.wait_to_finish()
	if not written:
		return failed("the moment cannot be written to %s" % folder)
	return {"saved": ProjectSettings.globalize_path(folder), "entries": kept.size()}

static func write_moment(folder: String, kept: Array, told: Dictionary[String, Dictionary], secrets: Array[PackedStringArray]) -> bool:
	var lines: PackedStringArray = []
	for entry: Dictionary in WireBytes.cleaned_entries(kept, secrets):
		lines.append(TelnetLines.strict_json(JSON.stringify(entry) if entry.has("bytes") else without(JSON.stringify(entry), secrets)))
	var written: bool = IoQueue.write_replace(folder.path_join("wire.jsonl"), "\n".join(lines) + "\n")
	for word: String in told:
		written = written and IoQueue.write_replace(folder.path_join(word + ".json"), JsonFile.text(told[word], JsonFile.Style.TAB, false))
	return written

func state() -> Dictionary:
	var readers: SessionReaders = ports.session.readers
	var room: String = str(ports.body_view.current)
	var named: String = ports.map.catalogue().room_table.name_of(room) if ports.map.catalogue() != null else ""
	var told: Dictionary = {
		"link": {"state": ports.session.link_now().state, "role": ports.session.link_now().role, "dropped": ports.session.link_now().decoder.dropped()},
		"session": {"login_prompt": ports.ui.login_dialog().kind if ports.ui.login_dialog() != null else "",
			"playing": ports.session.lifecycle.phase == SessionLifecycle.Phase.IN_GAME},
		"character": readers.vitals.character,
		"vitals": readers.vitals.vitals,
		"status": readers.vitals.status,
		"room": {"id": room, "name": named},
		"people": readers.room_chars.occupants,
		"things": readers.room_contents.objects,
		"inventory": readers.char_items.inventory,
		"equipment": readers.char_items.equipment,
		"modes": readers.char_modes.values,
		"group": readers.group.members,
		"weather": {"sky": readers.weather.sky, "fog": readers.weather.fog, "light": readers.weather.light,
			"darkness": readers.weather.darkness, "ground": readers.weather.ground},
		"clock": {"hour": int(readers.world_clock.hour), "season": readers.world_clock.season, "month": readers.world_clock.month_name,
			"source": readers.world_clock.source},
	}
	if not followed.is_empty():
		var values: Dictionary = {}
		for path: String in followed:
			var found: Dictionary = reach(path)
			values[path] = str(found["error"]) if found.has("error") else plain(found["value"], 2)
		told["followed"] = values
	return told

func reach(path: String) -> Dictionary:
	var at: Variant = root
	var holder: Variant = null
	var last: String = ""
	var barred: String = ""
	for part: String in path.trim_prefix("app.").split(".", false):
		if part == "app" and holder == null:
			continue
		var found: Array = inside(at, part)
		if found.is_empty():
			return {"error": "%s holds no '%s'" % [last if not last.is_empty() else "app", part]}
		holder = at
		last = part
		at = found[0]
		if barred.is_empty():
			barred = barred_by(holder)
	return {"value": at, "holder": holder, "last": last, "barred": barred}

static func barred_by(at: Variant) -> String:
	if not is_object(at):
		return ""
	var object: Object = at
	if object is Inspector or object is GameHands or object is ClientPort or object is InspectorRecord:
		return "the inspector itself cannot be changed from inside"
	if object is ClientScripts:
		return "Player scripts are switched by the player alone"
	if object is LineEdit and (object as LineEdit).secret:
		return "the field is for a pass phrase"
	return ""

func shown(numbers: Dictionary = {}) -> Dictionary:
	var fresh: Dictionary = {}
	for tab: String in ports.ui.console.tab_names():
		var lines: ConsoleLines = ports.ui.console.store_of(tab)
		var end: int = lines.dropped + lines.size()
		var from: int = maxi(TypedRead.int_of(_told_to, tab), lines.dropped)
		_told_to[tab] = end
		var last: String = lines.line_at(lines.size() - 1) if lines.size() > 0 else ""
		if end <= from and last != _last_lines.get(tab, "") and not last.is_empty():
			from = end - 1
		_last_lines[tab] = last
		if end <= from:
			continue
		var words: Array[String] = []
		var places: Array[int] = []
		for at: int in range(from - lines.dropped, lines.size()):
			var line: String = ports.ui.console.strip_bbcode(lines.line_at(at)).strip_edges()
			if not line.is_empty():
				words.append(line)
				places.append(lines.dropped + at)
		if not words.is_empty():
			fresh[tab] = words
			numbers[tab] = places
	return fresh

func open_windows(wanted: String, skip_console: bool = false) -> Dictionary:
	var found: Dictionary = {}
	for node: Node in root.find_children("*", "Window", true, false) + ports.ui.hud.find_children("*", "PanelContainer", true, false):
		if skip_console and ports.ui.console != null and (node == ports.ui.console or ports.ui.console.is_ancestor_of(node)):
			continue
		var visible_now: bool = (node as Window).visible if node is Window else (node as Control).is_visible_in_tree()
		var title: String = (node as Window).title if node is Window else ""
		if not visible_now or not (wanted.is_empty() or ("%s %s %s" % [node.name, title, kind_of(node)]).containsn(wanted)):
			continue
		var words: Array[String] = []
		words_in(node, words)
		if not words.is_empty():
			found[title if not title.is_empty() else "%s (%s)" % [node.name, kind_of(node)]] = words
	return found

static func words_in(node: Node, words: Array[String]) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	var said: String = ""
	if node is LineEdit and (node as LineEdit).secret:
		said = PASS_PHRASE
	elif node is RichTextLabel:
		said = (node as RichTextLabel).get_parsed_text()
	elif node is Label or node is Button or node is LineEdit:
		said = str(node.get("text"))
	elif node is Tree:
		var tree: Tree = node as Tree
		tree_words_in(tree.get_root(), tree.columns, words)
	if not said.strip_edges().is_empty():
		words.append(said.strip_edges())
	for child: Node in node.get_children():
		words_in(child, words)

static func tree_words_in(item: TreeItem, columns: int, words: Array[String]) -> void:
	if item == null or not item.visible:
		return
	for col: int in range(columns):
		var cell: String = item.get_text(col).strip_edges()
		if not cell.is_empty():
			words.append(cell)
	if item.collapsed:
		return
	var child: TreeItem = item.get_first_child()
	while child != null:
		tree_words_in(child, columns, words)
		child = child.get_next()

static func inside(at: Variant, part: String) -> Array:
	if at is Dictionary:
		for key: Variant in at:
			if str(key) == part:
				return [at[key]]
	elif at is Array or typeof(at) >= TYPE_PACKED_BYTE_ARRAY:
		if part.is_valid_int() and int(part) >= 0 and int(part) < len(at):
			return [at[int(part)]]
	elif is_instance_valid(at):
		var object: Object = at
		if (part == "text" and object is LineEdit and (object as LineEdit).secret) or (object is Inspector and part.begins_with("_")):
			return [PASS_PHRASE]
		if part in object:
			return [object.get(part)]
		if object is Node and (object as Node).has_node(NodePath(part)):
			return [(object as Node).get_node(NodePath(part))]
	return []

func look(path: String) -> Dictionary:
	var found: Dictionary = reach(path)
	if found.has("error"):
		return failed(str(found["error"]))
	if not is_object(found["value"]):
		return {"value": plain(found["value"], DEPTH_MOST)}
	var object: Object = found["value"]
	var values: Dictionary = {}
	for property: Dictionary in object.get_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			values[str(property["name"])] = brief(inside(object, str(property["name"]))[0])
	var told: Dictionary = {"object": kind_of(object), "values": values}
	var script: Script = object.get_script()
	if script != null:
		var methods: Dictionary = {}
		for method: Dictionary in script.get_script_method_list():
			if not str(method["name"]).begins_with("_") and not str(method["name"]).begins_with("@"):
				var arguments: Array = method["args"]
				methods[str(method["name"])] = arguments.size()
		told["methods"] = methods
	if object is Node:
		told["node"] = str((object as Node).get_path()) if (object as Node).is_inside_tree() else "not in the tree"
		told["children"] = (object as Node).get_children().slice(0, ENTRIES_MOST).map(func(child: Node) -> String: return str(child.name))
	return told

func change(path: String, said: String) -> Dictionary:
	var found: Dictionary = reach(path)
	if found.has("error"):
		return failed(str(found["error"]))
	if not str(found["barred"]).is_empty():
		return failed(str(found["barred"]))
	var value: Variant = read_value(said)
	if value is String and str(value).begins_with("!"):
		return failed(str(value).substr(1))
	var before: Variant = found["value"]
	if before != null and typeof(before) != typeof(value):
		if not type_can_become(typeof(value), typeof(before)):
			return failed("%s is %s; %s is given" % [path, type_string(typeof(before)), type_string(typeof(value))])
		value = type_convert(value, typeof(before))
	var holder: Variant = found["holder"]
	if holder is Dictionary:
		for key: Variant in holder:
			if str(key) == str(found["last"]):
				holder[key] = value
				break
	elif holder is Array:
		holder[int(str(found["last"]))] = value
	else:
		var object: Object = holder if is_object(holder) else null
		if object == null or not str(found["last"]) in object:
			return failed("%s cannot be set" % path)
		object.set(str(found["last"]), value)
	return {"was": plain(before, 2), "is": plain(reach(path).get("value"), 2)}

func run_method(path: String, said: String) -> Dictionary:
	var dot: int = path.rfind(".")
	var found: Dictionary = reach(path.left(maxi(dot, 0)))
	var method: String = path.substr(dot + 1)
	if found.has("error"):
		return failed(str(found["error"]))
	var object: Object = found["value"] if is_object(found["value"]) else null
	if object == null or not object.has_method(method):
		return failed("%s has no method %s" % [path.left(maxi(dot, 0)), method])
	var barred: String = str(found["barred"]) if not str(found["barred"]).is_empty() else barred_by(object)
	if not barred.is_empty():
		return failed(barred)
	if method in REFLECTING:
		return failed("%s is not called by name: use `set PATH VALUE` or `call PATH`" % method)
	var read: Variant = [] if said.is_empty() else read_value(said)
	if not read is Array:
		return failed("give the arguments as a list: call %s [1, \"two\"]" % path)
	var given: Array = read
	var wanted: int = object.get_method_argument_count(method)
	if given.size() > wanted:
		return failed("%s takes at most %d arguments" % [method, wanted])
	var answer: Variant = await object.callv(method, given)
	return {"answer": plain(answer, DEPTH_MOST)}

static func read_value(words: String) -> Variant:
	if words.contains("Object(") or words.contains("Resource("):
		return "!objects cannot be given, only values"
	var reader := JSON.new()
	if reader.parse(words) == OK:
		return reader.data
	var value: Variant = str_to_var(words)
	return words if value == null else value

static func type_can_become(from: int, to: int) -> bool:
	return [from, to].all(func(one: int) -> bool: return one in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT]) \
		or [from, to].all(func(one: int) -> bool: return one in [TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH]) \
		or (from == TYPE_ARRAY and to >= TYPE_PACKED_BYTE_ARRAY)

func engine() -> Dictionary:
	return {
		"fps": Performance.get_monitor(Performance.TIME_FPS),
		"frame_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"memory_mb": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"video_mb": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		"packages_waiting": (ports.session.link_now().transport as CoreTransport).waiting() if ports.session.link_now().transport is CoreTransport else 0,
		"readers_of_the_link": PackageRouter.of(ports.session.link_now()).handler_count(),
	}

static func failed(why: String) -> Dictionary:
	return {"ok": false, "error": why}

static func is_number(value: Variant) -> bool:
	return value is float or value is int

static func is_object(value: Variant) -> bool:
	return typeof(value) == TYPE_OBJECT and is_instance_valid(value)

static func kind_of(object: Object) -> String:
	var script: Script = object.get_script()
	if script == null:
		return object.get_class()
	return str(script.get_global_name()) if not str(script.get_global_name()).is_empty() else script.resource_path.get_file()

static func brief(value: Variant) -> Variant:
	if value is Dictionary or value is Array or typeof(value) >= TYPE_PACKED_BYTE_ARRAY:
		var words: String = JSON.stringify(plain(value, 2)) if len(value) <= 8 else ""
		return words if not words.is_empty() and words.length() <= BRIEF_MOST else "%s of %d" % [type_string(typeof(value)), len(value)]
	return plain(value, 0)

static func plain(value: Variant, depth: int) -> Variant:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return value
		TYPE_OBJECT:
			if not is_instance_valid(value):
				return "<freed>"
			var object: Object = value
			return "<%s>" % kind_of(object)
		TYPE_DICTIONARY:
			if depth <= 0:
				return "Dictionary of %d" % len(value)
			var told: Dictionary = {}
			for key: Variant in value:
				if told.size() >= ENTRIES_MOST:
					told["(more)"] = len(value) - ENTRIES_MOST
					break
				told[str(key)] = plain(value[key], depth - 1)
			return told
	if value is Array or typeof(value) >= TYPE_PACKED_BYTE_ARRAY:
		if depth <= 0:
			return "%s of %d" % [type_string(typeof(value)), len(value)]
		var rows: Array = []
		for at: int in mini(len(value), ENTRIES_MOST):
			rows.append(plain(value[at], depth - 1))
		if len(value) > ENTRIES_MOST:
			rows.append("(%d more)" % (len(value) - ENTRIES_MOST))
		return rows
	return str(value)
