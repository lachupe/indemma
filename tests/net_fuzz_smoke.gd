# tier: fast own
extends "res://tests/test_support.gd"

# FEAT.470 (ADR 0223, slice 5): a fuzz of the link's one decoder (ProtocolDecoder) and every session reader behind it.
# The user, 2026-12-03: "Network has to run flawlessly. No unknown kind of message should be able to shake and break
# the engine, the game and the renderer".
#
# A fixed seed and a fixed number of rounds: each round sends the link one frame made from the seeds
# (tests/fixtures/net_fuzz_seeds.json: the golden frames and the packages the readers' smokes feed) by one mutation:
# a field (at any depth) given a value of another type (null, a text, a number, 1e300, a list, an object, a long text,
# deep nesting), taken out or added; a list grown, cut or shuffled; the body's top value replaced; the JSON cut short;
# a random known name with a random body; a random unknown name; random bytes through the frame's text check. The
# readers are those of the game's session (SessionReaders and the session controller's other readers, each listening
# to the one link as in the game), and every so often each is asked what it holds.
# Pass: no engine or script error at all, and bounded memory (the decoder's table of unknown names, the router's
# routes, GmcpValues and every reader's own lists and tables).
#
#   ./run.sh --headless --script tests/net_fuzz_smoke.gd        (no map; a few seconds)
#   ./run.sh --headless --script tests/net_fuzz_smoke.gd -- --seed=7 --rounds=50000      (a longer search, by hand)
#
# own: it counts every error of the process.

const DoorStateScript = preload("res://src/runtime/features/door_state.gd")
const SEEDS_FILE: String = "res://tests/fixtures/net_fuzz_seeds.json"
const SEED: int = 470
const ROUNDS: int = 12000
## How often (rounds) the readers are asked what they hold, and their tables measured.
const ASK_EVERY: int = 100
## The most entries any table of a reader may hold after the rounds (the frames' ids are drawn from a small range).
const TABLE_MOST: int = 5000
const UPLOAD_ROUNDS: int = 1500

## Every engine error (not a warning) and the frame that was going in when it came.
class Errors extends Logger:
	var errors: PackedStringArray = []
	var frame: String = ""
	var found: Dictionary[String, String] = {}
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		var text: String = rationale if not rationale.is_empty() else code
		if text.begins_with("FAIL: "):
			return
		var at: String = "%s:%d" % [file, line]
		if not backtraces.is_empty() and backtraces[0].get_frame_count() > 0:
			at = "%s:%d" % [backtraces[0].get_frame_file(0), backtraces[0].get_frame_line(0)]
		errors.append(text)
		var key: String = "%s @ %s" % [text, at]
		if not found.has(key):
			found[key] = frame.left(400)

var failed: bool = false
var errors := Errors.new()
var rng := RandomNumberGenerator.new()
var seeds: Array[Array] = []
var known: PackedStringArray = []
var link: MumeLink
var readers: SessionReaders
var others: Array[Object] = []

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var rounds: int = ROUNDS
	rng.seed = SEED
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			rng.seed = argument.trim_prefix("--seed=").to_int()
		elif argument.begins_with("--rounds="):
			rounds = argument.trim_prefix("--rounds=").to_int()
	load_seeds()
	check(seeds.size() > 100, "the seeds are there: %d" % seeds.size())
	build()
	OS.add_logger(errors)
	var started: int = Time.get_ticks_msec()
	for round: int in rounds:
		send(frame_for(round))
		if round % ASK_EVERY == ASK_EVERY - 1:
			errors.frame = "(asking the readers after round %d)" % round
			ask()
	var uploads: int = upload_rounds(UPLOAD_ROUNDS)
	OS.remove_logger(errors)
	var took: int = Time.get_ticks_msec() - started
	print("net_fuzz_smoke: %d rounds in %d ms; drops %s" % [rounds, took, link.decoder.drops])
	for key: String in errors.found:
		print("net_fuzz_smoke: FOUND %s\n    frame: %s" % [key, errors.found[key]])
	check(errors.errors.is_empty(), "no engine or script error: %d, %d kinds" % [errors.errors.size(), errors.found.size()])
	check(uploads == 0, "no answer of the uploads Worker lost a record it did not name, or left a send with no wait: %d" % uploads)
	bounds()
	end_test(1 if failed else 0)

# -- The seeds --------------------------------------------------------------------------------------------------------

func load_seeds() -> void:
	var file: Variant = JsonFile.read_if_exists(SEEDS_FILE)
	var table: Dictionary = (file as Dictionary).get("seeds", {}) if file is Dictionary else {}
	for package: String in table:
		for body: Variant in table[package]:
			seeds.append([package, body])
	for name: String in ProtocolDecoder.known_names():
		known.append(name)
	known.sort()

# -- The readers, as the game's session wires them --------------------------------------------------------------------

func build() -> void:
	link = MumeLink.new()
	root.add_child(link)
	link.set_process(false)
	readers = SessionReaders.build(ReactionRules.shipped())
	var quiet: QuietRead = readers.quiet
	quiet.may_send = func() -> bool: return false
	quiet.send_package = func(_package: String, _payload: Variant) -> void: pass
	quiet.note = func(_text: String) -> void: pass
	readers.transcript.send_package = quiet.send_package
	readers.transcript.write = func(_text: String, _color: String) -> void: pass
	readers.skills.reader = quiet
	readers.stat_request.reader = quiet
	var xml := XmlStream.new()
	var social := SocialFeed.new()
	var gate := SessionGate.new()
	gate.answered_source = func() -> bool: return true
	var trade := TradeState.new()
	var scout := ZoneScout.new()
	var doors: Node = DoorStateScript.new()
	others = [xml, social, gate, trade, scout, doors]
	for node: Variant in readers.members() + others:
		if node is Node and (node as Node).get_parent() == null:
			root.add_child(node)
			(node as Node).set_process(false)
	readers.room_chars.listen(link)
	readers.mob_db.listen(readers.room_chars)
	scout.listen(link)
	readers.vitals.listen(link)
	readers.gmcp.listen(link)
	readers.char_sheet.listen(link)
	readers.group.listen(link)
	quiet.listen(link)
	readers.transcript.listen(link, quiet)
	readers.important_log.listen(link)
	gate.listen(link)
	readers.skills.listen(link)
	readers.stat_request.listen(link)
	xml.listen(link)
	readers.world_clock.listen(link)
	readers.weather.listen(link, xml)
	readers.room_objects.listen(xml)
	readers.combat_feed.listen(link)
	social.listen(link)
	readers.char_modes.listen(link)
	readers.char_items.listen(link)
	readers.room_contents.listen(link)
	readers.skill_intel.listen(link)
	trade.listen(link)
	var router: PackageRouter = PackageRouter.of(link)
	router.on_each([Protocol.ROOM_INFO, Protocol.ROOM_UPDATE_EXITS, Protocol.MMAPPER_ROOM_DOOR], doors.on_package)
	router.on_session_state(doors.on_session_state)

## Every reader asked what it holds, as the HUD and the game ask between packages.
func ask() -> void:
	var vitals: CharVitals = readers.vitals
	vitals.hit_points()
	for pool: String in CharVitals.POOLS:
		vitals.fraction(pool)
		vitals.word(pool)
		vitals.figures(pool)
		vitals.describe(pool)
	vitals.level()
	vitals.xp_to_level()
	vitals.engaged()
	var chars: RoomChars = readers.room_chars
	for id: int in chars.order:
		var mob: Dictionary = chars.occupants.get(id, {})
		RoomChars.title(mob)
		RoomChars.plate_title(mob)
		RoomChars.keyword(mob)
		RoomChars.labels_of(mob)
		RoomChars.in_combat(mob)
		RoomChars.fights_you(mob)
		RoomChars.mount_link(mob)
		chars.target_for(id)
		chars.exact_for(id)
		chars.mount_of(id)
	chars.mount_pairs()
	var group: GroupState = readers.group
	for id: int in group.members:
		var member: Dictionary = group.members[id]
		GroupState.label_of(member)
		GroupState.is_npc(member)
		for pool: String in GroupState.POOLS:
			GroupState.pool_word(member, pool)
	group.figures(chars)
	readers.world_clock.describe()
	readers.world_clock.daylight()
	readers.world_clock.moon_arc()
	readers.char_items.inventory.size()
	readers.room_contents.objects.size()

# -- The frames -------------------------------------------------------------------------------------------------------

func send(frame: Variant) -> void:
	if frame is PackedByteArray:
		errors.frame = "bytes %s" % (frame as PackedByteArray).slice(0, 60)
		if link.decoder.frame_text(frame):
			link.receive(link.decoder.text)
		return
	errors.frame = frame
	link.receive(frame)

func frame_for(round: int) -> Variant:
	var roll: float = rng.randf()
	if roll < 0.70:
		var picked: Array = seeds[rng.randi_range(0, seeds.size() - 1)]
		var body: Variant = mutate(picked[1], 0) if rng.randf() < 0.9 else picked[1]
		return "%s %s" % [picked[0], JSON.stringify(body)]
	if roll < 0.80:
		return "%s %s" % [known[rng.randi_range(0, known.size() - 1)], JSON.stringify(odd_value(0))]
	if roll < 0.85:
		return "%s %s" % [random_text(rng.randi_range(0, 80)), JSON.stringify(odd_value(1))]
	if roll < 0.90:
		var picked: Array = seeds[rng.randi_range(0, seeds.size() - 1)]
		var text: String = "%s %s" % [picked[0], JSON.stringify(picked[1])]
		return text.left(rng.randi_range(0, text.length()))
	if roll < 0.93:
		return known[rng.randi_range(0, known.size() - 1)]
	if roll < 0.97:
		var bytes := PackedByteArray()
		for i: int in rng.randi_range(0, 64):
			bytes.append(rng.randi_range(0, 255))
		return bytes
	# A flood of one whole-state package: a long list of entries, ids from a small range, any order.
	var package: String = [Protocol.ROOM_CHARS_SET, Protocol.GROUP_SET][round % 2]
	var list: Array = []
	for i: int in rng.randi_range(0, LinkLimits.PEOPLE_MOST + 8):
		list.append({"id": rng.randi_range(-3, 60), "name": random_text(rng.randi_range(0, 20)),
			"type": ["npc", "ally", "enemy", "neutral", "you", 7][rng.randi_range(0, 5)]})
	return "%s %s" % [package, JSON.stringify(list)]

## A value of any JSON type, now and then a big or deep one.
func odd_value(depth: int) -> Variant:
	match rng.randi_range(0, 15 if depth < 3 else 11):
		0: return null
		1: return ""
		2: return random_text(rng.randi_range(1, 12))
		3: return rng.randi_range(-5, 5)
		4: return [1e300, -1e300, 0.5, -0.0, 9007199254740993.0, 2147483648.0][rng.randi_range(0, 5)]
		5: return rng.randf() < 0.5
		6: return []
		7: return {}
		8: return "x".repeat(rng.randi_range(1000, 20000))
		9: return [null, "a", 1, true, {}]
		10: return {"id": rng.randi_range(-1, 40), "name": random_text(5)}
		11: return "you"
		12: return [odd_value(depth + 1), odd_value(depth + 1)]
		13: return {random_text(4): odd_value(depth + 1)}
		14: return deep(rng.randi_range(5, 40))
	var many: Array = []
	for i: int in rng.randi_range(10, 400):
		many.append(odd_value(3))
	return many

func deep(levels: int) -> Variant:
	var value: Variant = 1
	for i: int in levels:
		value = [value] if i % 2 == 0 else {"children": [value], "tag": "x"}
	return value

## `value` changed in one place: a field or entry at some depth given another value, taken out, or one added.
func mutate(value: Variant, depth: int) -> Variant:
	if value is Dictionary and not (value as Dictionary).is_empty() and depth < 6:
		var copy: Dictionary = (value as Dictionary).duplicate()
		var keys: Array = copy.keys()
		var key: Variant = keys[rng.randi_range(0, keys.size() - 1)]
		match rng.randi_range(0, 5):
			0, 1: copy[key] = odd_value(depth)
			2, 3: copy[key] = mutate(copy[key], depth + 1)
			4: copy.erase(key)
			5: copy[random_text(rng.randi_range(1, 10))] = odd_value(depth)
		return copy
	if value is Array and not (value as Array).is_empty() and depth < 6:
		var copy: Array = (value as Array).duplicate()
		var at: int = rng.randi_range(0, copy.size() - 1)
		match rng.randi_range(0, 5):
			0: copy[at] = odd_value(depth)
			1, 2: copy[at] = mutate(copy[at], depth + 1)
			3: copy.remove_at(at)
			4: copy.shuffle()
			5:
				for i: int in rng.randi_range(1, 50):
					copy.append(mutate(copy[rng.randi_range(0, copy.size() - 1)], depth + 1))
		return copy
	return odd_value(depth)

func random_text(length: int) -> String:
	const LETTERS: String = "abcXYZ.. _-*0123456789éß♥\"\\{[\n\t"
	var text: String = ""
	for i: int in length:
		text += LETTERS[rng.randi_range(0, LETTERS.length() - 1)]
	return text

# -- Bounded memory ---------------------------------------------------------------------------------------------------

func bounds() -> void:
	var decoder: ProtocolDecoder = link.decoder
	check(decoder.unknown_names.size() <= LinkLimits.UNKNOWN_NAMES_KEPT + 1,
		"the decoder's unknown names are bounded: %d" % decoder.unknown_names.size())
	var router: PackageRouter = PackageRouter.of(link)
	check(router.route_count() <= known.size(), "the router keeps routes of known names only: %d" % router.route_count())
	check(readers.gmcp.last.size() <= known.size(), "GmcpValues keeps known names only: %d" % readers.gmcp.last.size())
	var largest: String = ""
	var most: int = 0
	for node: Variant in readers.members() + others + [readers.gmcp]:
		if not node is Object:
			continue
		for property: Dictionary in (node as Object).get_property_list():
			var value: Variant = (node as Object).get(property["name"])
			var size: int = (value as Dictionary).size() if value is Dictionary else (value as Array).size() if value is Array else 0
			if size > most:
				most = size
				largest = "%s.%s" % [(node as Object).get_script().get_global_name(), property["name"]]
	print("net_fuzz_smoke: the largest table of a reader: %s, %d entries" % [largest, most])
	check(most <= TABLE_MOST, "every reader's tables stay bounded: %s holds %d" % [largest, most])

# -- The uploads channel: FindsShare's one reader of the Worker's answers (FIX.840) ----------------------------------------

## Answers of every shape to a batch of records, a picture or a registration (made up, never the real server). Returns how
## many broke the rule: a record or picture left the outbox without a well-formed answer naming it, or a send that settled
## nothing set no wait.
func upload_rounds(rounds: int) -> int:
	var folder: String = OS.get_user_data_dir().path_join("net_fuzz_uploads_%d" % Time.get_ticks_usec())
	var share := FindsShare.new()
	share.root = folder
	share.shares = DataProgramDialog.all_of(true)
	share.install_id = "e".repeat(32)
	share.token = "t"
	var broken: int = 0
	for round: int in rounds:
		var kind: String = ["records", "records", "picture", "register"][round % 4]
		var ids: Array[String] = []
		var picture: String = ""
		share.wait = 0.0
		share.batch = []
		if kind == "records":
			for number: int in 3:
				share.queue_update("mobs", "orc %d %d" % [round, number], {"text": "x"}, "")
			for path: String in share.outbox():
				ids.append(path.get_file().get_basename())
			share.batch = share.outbox()
		elif kind == "picture":
			picture = folder.path_join("outbox").path_join("%032x%s" % [round, FindsShare.PICTURE_SUFFIX])
			AtomicFile.write_text(picture, "UklGRg==")
			share.batch = [picture]
		else:
			share.install_id = ""
			share.token = ""
		share.busy = kind
		var code: int = [200, 200, 200, 429, 401, 404, 413, 500, 502][rng.randi_range(0, 8)]
		var answer: Dictionary = upload_answer(kind, ids)
		var value: Variant = mutate(answer, 0) if rng.randf() < 0.85 else answer
		var json: bool = rng.randf() < 0.9
		var body: PackedByteArray = JSON.stringify(value).to_utf8_buffer()
		var whole: bool = json
		match rng.randi_range(0, 19):
			0:
				body = body.slice(0, rng.randi_range(0, body.size() - 1))
				whole = false
			1:
				body = random_bytes(rng.randi_range(0, 64))
				whole = false
			2:
				body = ("x".repeat(FindsShare.ANSWER_LIMIT + 1)).to_utf8_buffer()
				whole = false
			3:
				body = PackedByteArray()
				whole = false
		var headers: PackedStringArray = ["Content-Type: application/json"] if json else ["content-type: text/html"]
		var result: int = HTTPRequest.RESULT_SUCCESS if rng.randf() < 0.95 else HTTPRequest.RESULT_TIMEOUT
		whole = whole and result == HTTPRequest.RESULT_SUCCESS
		errors.frame = "uploads %s %d %s %s" % [kind, code, headers, body.get_string_from_utf8().left(300)]
		share.took_answer(result, code, headers, body)
		var parsed: Dictionary = {}
		if whole and value is Dictionary:
			parsed = value
		if not upload_kept(kind, code, parsed, share, ids, picture):
			broken += 1
			print("net_fuzz_smoke: UPLOAD BROKEN %s" % errors.frame)
		for path: String in share.outbox():
			DirAccess.remove_absolute(path)
	share.free()
	return broken

func upload_answer(kind: String, ids: Array[String]) -> Dictionary:
	if kind == "picture":
		return {"ok": true, "bytes": 12}
	if kind == "register":
		return {"ok": true, "install_id": "a".repeat(32), "token": "t"}
	return {"ok": true, "accepted": [ids[0]], "duplicate": [ids[1]], "rejected": [{"id": ids[2], "reason": "no", "retry": false}]}

func random_bytes(count: int) -> PackedByteArray:
	var bytes := PackedByteArray()
	for i: int in count:
		bytes.append(rng.randi_range(0, 255))
	return bytes

## Whether the answer left the outbox as the rule says: a record goes only when a whole JSON answer, ok when it is a 2xx,
## names it; a picture only on the Worker's ok or a JSON refusal; and a send that settled nothing waits.
func upload_kept(kind: String, code: int, parsed: Dictionary, share: FindsShare, ids: Array[String], picture: String) -> bool:
	var ok: bool = not parsed.is_empty() and (code < 200 or code >= 300 or is_true(parsed.get("ok", false)))
	var settled: bool = false
	if kind == "records":
		var left: Array[String] = []
		for path: String in share.outbox():
			left.append(path.get_file().get_basename())
		for id: String in ids:
			if id in left:
				continue
			settled = true
			var named: bool = false
			if ok and (code == 200 or code == 429):
				for list: String in ["accepted", "duplicate", "rejected"]:
					var entries: Variant = parsed.get(list, [])
					if entries is Array:
						for entry: Variant in entries:
							var given: Variant = (entry as Dictionary).get("id", null) if entry is Dictionary else entry
							if given is String and given == id:
								named = true
			if not named:
				return false
	elif kind == "picture":
		settled = not share.pictures().has(picture)
		if settled and not (ok and (code == 404 or code == 413 or (code == 200 and is_true(parsed.get("ok", false))))):
			return false
	else:
		settled = not share.install_id.is_empty()
	return settled or share.wait >= FindsShare.BACKOFF[0]

func is_true(value: Variant) -> bool:
	return value is bool and value
