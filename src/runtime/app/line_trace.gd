class_name LineTrace
extends RefCounted

const ENTRY: String = "#"
const BYTE: String = "byte "
const PLACED: PackedStringArray = ["line", "telnet"]
const MADE_MOST: int = 60
const OTHERS_MOST: int = 10
const SECRET_MOST: int = 256
const WORDS_MOST: int = 400
const ENDINGS: Array[Array] = [["\r\n", "\\r\\n"], ["\n", "\\n"], ["\b", "\\b, a turn of the spinner"]]

static func of(entries: Array, wanted: String, secrets: Array[PackedStringArray] = []) -> Dictionary:
	var spans: PackedInt32Array = connections(entries)
	var matches: PackedInt32Array = found_in(entries, wanted.strip_edges())
	if matches.is_empty():
		return Inspector.failed("nothing in the record says '%s'; it holds %d entries" % [wanted, entries.size()])
	var chosen: Dictionary = entries[matches[0]]
	var span: int = spans[matches[0]]
	var told: Dictionary = {"found": chosen["n"]}
	if matches.size() > 1:
		told["also"] = Array(matches.slice(1, OTHERS_MOST + 1)).map(func(index: int) -> Variant: return entries[index]["n"])
	var made: Dictionary = chosen.get("made", {})
	var from: int = number_of(made, "from")
	var to: int = number_of(made, "to")
	if not str(made.get("cause", "")) in PLACED or from < 0 or to < from:
		told["cause"] = cause_of(chosen, made)
		told["made"] = [step_of(chosen)]
		told["way"] = way_of(told)
		return told
	var here: Array[Dictionary] = []
	for index: int in entries.size():
		var entry: Dictionary = entries[index]
		if spans[index] == span and (not entry.has("bytes") or near(entry, from, to)):
			here.append(entry)
	here.assign(WireBytes.cleaned_entries(here, secrets))
	told["cause"] = str(made["cause"])
	told["line"] = original(here, from, to)
	told["reads"] = reads_of(here, from, to)
	told["made"] = made_from(here, from, to)
	told["way"] = way_of(told)
	return told

static func number_of(fields: Dictionary, key: String) -> int:
	return TypedRead.int_of(fields, key, -1)

static func near(entry: Dictionary, from: int, to: int) -> bool:
	return entry["from"] == MumeLink.FROM_MUME and number_of(entry, "at") < to + SECRET_MOST and number_of(entry, "at") + size_of(entry) > from - SECRET_MOST

static func size_of(entry: Dictionary) -> int:
	return number_of(entry, "size") if entry.has("size") else Marshalls.base64_to_raw(str(entry["bytes"])).size()

static func connections(entries: Array) -> PackedInt32Array:
	var spans: PackedInt32Array = []
	var span: int = 0
	var end: int = 0
	for entry: Dictionary in entries:
		if entry["from"] == Inspector.READ:
			var at: int = number_of(entry, "at")
			if at < end:
				span += 1
			end = at + number_of(entry, "size")
		spans.append(span)
	return spans

static func found_in(entries: Array, wanted: String) -> PackedInt32Array:
	var numbered: bool = wanted.begins_with(ENTRY) and wanted.substr(1).is_valid_int()
	var placed: bool = wanted.begins_with(BYTE) and wanted.substr(BYTE.length()).is_valid_int()
	var on_screen: PackedInt32Array = []
	for index: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[index]
		if numbered:
			if number_of(entry, "n") == wanted.substr(1).to_int():
				on_screen.append(index)
		elif placed:
			var made: Dictionary = entry.get("made", {})
			var place: int = wanted.substr(BYTE.length()).to_int()
			if str(made.get("cause", "")) in PLACED and number_of(made, "from") >= 0 and number_of(made, "from") <= place and place < number_of(made, "to"):
				on_screen.append(index)
		elif not wanted.is_empty() and says(screen_words(entry), wanted):
			on_screen.append(index)
	return on_screen if numbered or placed or wanted.is_empty() or not on_screen.is_empty() else in_packages(entries, wanted)

static func in_packages(entries: Array, wanted: String) -> PackedInt32Array:
	var found: PackedInt32Array = []
	for index: int in range(entries.size() - 1, -1, -1):
		var entry: Dictionary = entries[index]
		if says(package_words(entry), wanted):
			found.append(index)
	return found

static func entries_in(path: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for line: String in FileAccess.get_file_as_string(path).split("\n", false):
		var entry: Variant = Inspector.parsed(line)
		if entry is Dictionary:
			entries.append(entry)
	return entries

static func says(words: PackedStringArray, wanted: String) -> bool:
	for word: String in words:
		if word.containsn(wanted) and not word.containsn("trace " + wanted):
			return true
	return false

static func screen_words(entry: Dictionary) -> PackedStringArray:
	var words: PackedStringArray = []
	var shown: Dictionary = entry.get("shown", {})
	for tab: String in shown:
		var lines: Array = shown[tab]
		words.append_array(PackedStringArray(lines))
	for step: Dictionary in entry.get("did", []):
		if step.has("words"):
			words.append(str(step["words"]))
	return words

static func package_words(entry: Dictionary) -> PackedStringArray:
	if not entry.has("payload"):
		return []
	var payload: String = str(entry["payload"])
	var words: PackedStringArray = [payload]
	var fields: Variant = Inspector.parsed(payload) if payload.contains("\"text\"") or payload.contains("\"plain\"") else null
	if fields is Dictionary:
		var read: Dictionary = fields
		for key: String in ["text", "plain"]:
			words.append(AnsiText.plain(str(read.get(key, ""))))
	return words

static func cause_of(entry: Dictionary, made: Dictionary) -> String:
	match str(made.get("cause", "")):
		"timer":
			return "a timer of the core's, no byte of MUME's"
		"frontend":
			return "what the client sent the core, no byte of MUME's"
		"link":
			return "the connection opening or closing, no byte of MUME's"
		"line", "telnet":
			return "bytes that came before the record began"
	if entry.get("by_hand", false):
		return "fed by hand"
	return "the client itself, while it handled no package" if not entry.has("package") else "the core did not say: it is older than the game, or the record began later"

static func bytes_between(entries: Array[Dictionary], from: int, to: int) -> Dictionary:
	var joined: PackedByteArray = []
	var known: int = 0
	var masked: bool = false
	for entry: Dictionary in entries:
		if entry["from"] != MumeLink.FROM_MUME or not entry.has("bytes"):
			continue
		var bytes: PackedByteArray = Marshalls.base64_to_raw(str(entry["bytes"]))
		var at: int = number_of(entry, "at")
		var size: int = size_of(entry)
		if at >= to or at + size <= from:
			continue
		var start: int = maxi(0, from - at)
		var end: int = mini(size, to - at)
		known += end - start
		if entry.get("masked", false):
			var part: PackedByteArray = around_secrets(bytes, size, start, end)
			masked = masked or part != bytes.slice(start, end)
			joined.append_array(part)
		else:
			joined.append_array(bytes.slice(start, end))
	return {"text": WireBytes.spelled(joined), "last": joined.slice(-2), "masked": masked, "missing": to - from - known}

static func around_secrets(bytes: PackedByteArray, size: int, start: int, end: int) -> PackedByteArray:
	var first: int = bytes.size()
	var last: int = 0
	for instead: String in [Inspector.PASS_PHRASE, Inspector.ACCOUNT]:
		var placeholder: PackedByteArray = instead.to_utf8_buffer()
		var at: int = WireBytes.place_of(bytes, placeholder, 0)
		while at >= 0:
			first = mini(first, at)
			last = maxi(last, at + placeholder.size())
			at = WireBytes.place_of(bytes, placeholder, at + placeholder.size())
	var moved: int = bytes.size() - size
	if last == 0:
		first = 0
	var from: int = start if start <= first else start + moved if start + moved >= last else first
	var to: int = end if end <= first else end + moved if end + moved >= last else last
	return bytes.slice(from, to)

static func original(entries: Array[Dictionary], from: int, to: int) -> Dictionary:
	var bytes: Dictionary = bytes_between(entries, from, to)
	var last: PackedByteArray = bytes["last"]
	var told: Dictionary = {"from": from, "to": to, "original": bytes["text"], "ending": ending_of(last)}
	if bytes["masked"]:
		told["masked"] = true
	if int(str(bytes["missing"])) > 0:
		told["missing"] = bytes["missing"]
	return told

static func ending_of(last: PackedByteArray) -> String:
	if last == PackedByteArray([TelnetLines.IAC, TelnetLines.GA]):
		return "[GA], a prompt"
	if last == PackedByteArray([TelnetLines.IAC, TelnetLines.SE]):
		return "[SE], a GMCP message"
	for ending: Array in ENDINGS:
		var wanted: PackedByteArray = str(ending[0]).to_ascii_buffer()
		if last.slice(-wanted.size()) == wanted:
			return str(ending[1])
	return "none"

static func reads_of(entries: Array[Dictionary], from: int, to: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in entries:
		var at: int = number_of(entry, "at")
		var end: int = at + number_of(entry, "size")
		if entry["from"] != Inspector.READ or at >= to or end <= from:
			continue
		var part: Dictionary = bytes_between(entries, maxi(from, at), mini(to, end))
		found.append({"came": entry["came"], "from": at, "to": end, "on_the_socket": entry["raw"], "part": part["text"]})
	return found

static func made_from(entries: Array[Dictionary], from: int, to: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in entries:
		var made: Dictionary = entry.get("made", {})
		if str(made.get("cause", "")) in PLACED and number_of(made, "from") < to and number_of(made, "to") > from and found.size() < MADE_MOST:
			found.append(step_of(entry))
	return found

static func step_of(entry: Dictionary) -> Dictionary:
	var told: Dictionary = {"n": entry["n"], "handled": entry["t"], "by": entry["from"]}
	var made: Dictionary = entry.get("made", {})
	if made.has("t"):
		told["made_at"] = made["t"]
	for key: String in ["from", "to", "since"]:
		if number_of(made, key) >= 0:
			told[key] = number_of(made, key)
	for key: String in ["package", "payload", "kept", "why", "did", "shown", "lines", "changed"]:
		if entry.has(key):
			told[key] = entry[key]
	return told

static func way_of(told: Dictionary) -> Array[String]:
	var way: Array[String] = []
	var reads: Array = told.get("reads", [])
	for number: int in reads.size():
		var read: Dictionary = reads[number]
		way.append("%s  read %d of %d, %d bytes on the socket: %s" % [clock_words(read["came"]), number + 1, reads.size(), read["on_the_socket"], read["part"]])
	if told.has("line"):
		var line: Dictionary = told["line"]
		var joints: PackedStringArray = []
		for read: Dictionary in reads.slice(0, -1):
			joints.append(str(read["to"]))
		var how: String = "no read is in the record any more" if reads.is_empty() else "in one read" if reads.size() == 1 else "joined after byte %s" % ", ".join(joints)
		way.append("%s  the original, bytes %d to %d, %s, ending %s: %s" % [" ".repeat(12), line["from"], line["to"], how, line["ending"], line["original"]])
		if line.has("missing"):
			way.append("%s  %d of its bytes are not in the record any more" % [" ".repeat(12), line["missing"]])
	else:
		way.append("%s  caused by %s" % [" ".repeat(12), told["cause"]])
	for step: Dictionary in told["made"]:
		way.append_array(step_words(step))
	return way

static func step_words(step: Dictionary) -> Array[String]:
	var way: Array[String] = []
	if step.has("package"):
		var sent: bool = step["by"] == "client"
		way.append("%s  %s %s: %s" % [clock_words(step["handled"] if sent else step.get("made_at", step["handled"])), "the client sent the core" if sent else "the core made",
			step["package"], str(step.get("payload", "")).left(WORDS_MOST)])
		if not step.get("kept", true):
			way.append("%s  the client dropped it: %s" % [clock_words(step["handled"]), step.get("why", "")])
	for done: Dictionary in step.get("did", []):
		way.append("%s  %s" % [clock_words(done["t"]), deed_words(done)])
	var shown: Dictionary = step.get("shown", {})
	var lines: Dictionary = step.get("lines", {})
	for tab: String in shown:
		var words: Array = shown[tab]
		var numbers: Array = lines.get(tab, [])
		for index: int in words.size():
			way.append("%s  on screen, tab %s, line %s: %s" % [clock_words(step["handled"]), tab, str(int(str(numbers[index]).to_float())) if index < numbers.size() else "?", words[index]])
	return way

static func deed_words(done: Dictionary) -> String:
	match str(done["did"]):
		"judged":
			var rules: Array[String] = []
			for rule: Dictionary in done.get("rules", []):
				var by: String = str(rule["source"]) if not str(rule["source"]).is_empty() else str(rule["rule"])
				rules.append("%s by %s" % [rule["field"], by if not by.is_empty() else "MMapper's ranking, no rule"])
			var style: Dictionary = done.get("mark", {})
			var mark: String = "" if style.is_empty() else ", marked %s%s" % [style.get("colour", ""), " bold" if style.get("bold", false) else ""]
			var place: String = "the Log leaves it out" if number_of(done, "level") == 0 else "to %s" % (done["zone"] if not str(done["zone"]).is_empty() else done["route"])
			return "judged%s: level %d, %s%s (%s)" % ["" if str(done["kind"]).is_empty() else " as %s" % done["kind"], number_of(done, "level"), place, mark, ", ".join(rules)]
		"matched":
			var captures: Dictionary = done["captures"]
			var found: Array = captures.keys().filter(func(key: Variant) -> bool: return not str(captures[key]).is_empty())
			return "matched the %s: %s" % [done["rule"], ", ".join(PackedStringArray(found.map(func(key: Variant) -> String: return "$%s = %s" % [key, captures[key]])))]
		"ran":
			return "ran %s: %s" % [done["rule"], done["commands"]]
		"sound":
			return "rang %s" % done["sound"]
	return "said as %s%s: %s" % [done["did"], " in %s" % done["colour"] if not str(done.get("colour", "")).is_empty() else "", done["words"]]

static func clock_words(at: Variant) -> String:
	var seconds: float = at
	var zone: int = Time.get_time_zone_from_system()["bias"]
	var whole: int = floori(seconds)
	return "%s.%03d" % [Time.get_time_string_from_unix_time(whole + zone * 60), mini(999, roundi((seconds - whole) * 1000.0))]
