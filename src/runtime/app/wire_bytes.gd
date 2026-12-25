class_name WireBytes
extends RefCounted

const LOGIN: String = Protocol.CHAR_LOGIN + " "
const CODE_MOST: int = 128
const BEFORE_MOST: int = CODE_MOST + 8
const CHAIN_SPELLINGS: int = 2
const ESCAPED: String = "u001b"
const VERBS: Dictionary[int, String] = {TelnetLines.DO: "DO", TelnetLines.DONT: "DONT", TelnetLines.WILL: "WILL", TelnetLines.WONT: "WONT"}
const OPTIONS: Dictionary[int, String] = {TelnetLines.ECHO: "ECHO", 24: "TTYPE", 31: "NAWS", 39: "NEW-ENVIRON", TelnetLines.CHARSET: "CHARSET",
	70: "MSSP", 86: "MCCP2", TelnetLines.GMCP: "GMCP"}

static func cleaned(bytes: PackedByteArray, secrets: Array[PackedStringArray]) -> PackedByteArray:
	var clean: PackedByteArray = bytes
	for pair: PackedStringArray in secrets:
		for spelling: PackedByteArray in spellings(pair):
			clean = without(clean, spelling, pair[1])
	return clean

static func spellings(pair: PackedStringArray) -> Array[PackedByteArray]:
	var words: PackedStringArray = [pair[0]]
	if pair[1] == Inspector.PASS_PHRASE:
		words.append(pair[0].xml_escape())
	var found: Array[PackedByteArray] = []
	for word: String in words:
		var written: String = word
		for depth: int in Inspector.QUOTED_DEEP + 1:
			var spelling: PackedByteArray = written.to_utf8_buffer()
			for at: int in spelling.size():
				spelling[at] = folded(spelling[at])
			if found.has(spelling):
				break
			found.append(spelling)
			var quoted: String = JSON.stringify(written)
			written = quoted.substr(1, quoted.length() - 2)
	return found

static func folded(byte: int) -> int:
	return byte + 32 if byte >= 65 and byte <= 90 else byte

static func same(bytes: PackedByteArray, at: int, wanted: PackedByteArray, from: int, count: int) -> bool:
	for index: int in count:
		if folded(bytes[at + index]) != wanted[from + index]:
			return false
	return true

static func without(bytes: PackedByteArray, secret: PackedByteArray, instead: String) -> PackedByteArray:
	var clean: PackedByteArray = []
	var from: int = 0
	var at: int = place_of(bytes, secret, 0)
	while at >= 0:
		var end: int = at + secret.size()
		if instead == Inspector.ACCOUNT and not stands_alone(bytes, at, end):
			at = place_of(bytes, secret, at + 1)
			continue
		clean.append_array(bytes.slice(from, at))
		clean.append_array(instead.to_utf8_buffer())
		from = end
		at = place_of(bytes, secret, end)
	return clean + bytes.slice(from) if from > 0 else bytes

static func place_of(bytes: PackedByteArray, wanted: PackedByteArray, from: int) -> int:
	var small: int = next_of(bytes, wanted[0], from)
	var capital: int = next_of(bytes, wanted[0] - 32, from) if wanted[0] >= 97 and wanted[0] <= 122 else bytes.size()
	while mini(small, capital) + wanted.size() <= bytes.size():
		var at: int = mini(small, capital)
		if same(bytes, at, wanted, 0, wanted.size()):
			return at
		if at == small:
			small = next_of(bytes, wanted[0], at + 1)
		else:
			capital = next_of(bytes, bytes[at], at + 1)
	return -1

static func next_of(bytes: PackedByteArray, letter: int, from: int) -> int:
	var at: int = bytes.find(letter, from) if from < bytes.size() else -1
	return at if at >= 0 else bytes.size()

static func stands_alone(bytes: PackedByteArray, at: int, end: int) -> bool:
	var before: String = ""
	for byte: int in bytes.slice(maxi(0, at - BEFORE_MOST), at):
		before += String.chr(maxi(byte, 1))
	return Inspector.starts_word(before, before.length()) and (end >= bytes.size() or not Inspector.in_word(String.chr(maxi(bytes[end], 1))))

static func begun(bytes: PackedByteArray, secrets: Array[PackedStringArray]) -> int:
	var from: int = open_colour(bytes)
	var written: Array[PackedByteArray] = []
	for pair: PackedStringArray in secrets:
		written.append_array(spellings(pair))
	for spelling: PackedByteArray in written:
		for length: int in range(mini(spelling.size() - 1, bytes.size()), 0, -1):
			if same(bytes, bytes.size() - length, spelling, 0, length):
				from = mini(from, bytes.size() - length)
				break
	var longest: int = 0
	for spelling: PackedByteArray in written:
		longest = maxi(longest, spelling.size())
	var limit: int = maxi(0, bytes.size() - longest * CHAIN_SPELLINGS - BEFORE_MOST)
	var moved: bool = from < bytes.size()
	while moved:
		moved = false
		for spelling: PackedByteArray in written:
			var at: int = place_of(bytes, spelling, maxi(0, from - spelling.size() + 1))
			if at >= limit and at < from:
				from = at
				moved = true
	return bytes.size() - escape_start(bytes, from)

static func escape_start(bytes: PackedByteArray, from: int) -> int:
	if from <= 0 or from >= bytes.size():
		return from
	if bytes[from - 1] == 92 and bytes[from] in [98, 102, 110, 114, 116, 118]:
		return from - 1
	if bytes[from] != 0x6D and not in_code(bytes[from]):
		return from
	var at: int = from
	while at > 0 and from - at < BEFORE_MOST and in_code(bytes[at - 1]):
		at -= 1
	if at == 0 or bytes[at - 1] != 0x5B:
		return from
	if at >= 2 and bytes[at - 2] == 27:
		return at - 2
	var opening: PackedByteArray = ("\\" + ESCAPED).to_utf8_buffer()
	if at > opening.size() and same(bytes, at - 1 - opening.size(), opening, 0, opening.size()):
		return at - 1 - opening.size()
	return from

static func in_code(letter: int) -> bool:
	return letter == 0x3B or (letter >= 48 and letter <= 57)

static func open_colour(bytes: PackedByteArray) -> int:
	return mini(open_code(bytes, bytes.rfind(27), 1), open_code(bytes, bytes.rfind(92), 1 + ESCAPED.length()))

static func open_code(bytes: PackedByteArray, from: int, opening: int) -> int:
	if from < 0 or bytes.size() - from > BEFORE_MOST:
		return bytes.size()
	for at: int in range(from + 1, bytes.size()):
		var letter: int = bytes[at]
		if at < from + opening:
			if folded(letter) != ESCAPED.unicode_at(at - from - 1):
				return bytes.size()
		elif letter != 0x3B and letter != 0x5B and (letter < 48 or letter > 57):
			return bytes.size()
	return from

static func cleaned_entries(entries: Array, secrets: Array[PackedStringArray]) -> Array:
	var clean: Array = entries.duplicate()
	for way: String in [MumeLink.FROM_MUME, MumeLink.TO_MUME]:
		var run: PackedInt32Array = []
		var end: int = 0
		for index: int in entries.size():
			var entry: Dictionary = entries[index]
			if not entry.has("bytes") or entry["from"] != way:
				continue
			var at: int = entry["at"]
			if at != end:
				clean_run(clean, run, secrets)
				run.clear()
			run.append(index)
			var size: int = entry.get("size", Marshalls.base64_to_raw(str(entry["bytes"])).size())
			end = at + size
		clean_run(clean, run, secrets)
	return clean

static func clean_run(entries: Array, run: PackedInt32Array, secrets: Array[PackedStringArray]) -> void:
	var pieces: Array[PackedByteArray] = []
	for index: int in run:
		var entry: Dictionary = entries[index]
		pieces.append(Marshalls.base64_to_raw(str(entry["bytes"])))
	for pair: PackedStringArray in secrets:
		for spelling: PackedByteArray in spellings(pair):
			pieces = pieces_without(pieces, spelling, pair[1])
	for number: int in run.size():
		var entry: Dictionary = entries[run[number]]
		entries[run[number]] = masked_entry(entry, pieces[number])

static func pieces_without(pieces: Array[PackedByteArray], secret: PackedByteArray, instead: String) -> Array[PackedByteArray]:
	var joined: PackedByteArray = []
	for piece: PackedByteArray in pieces:
		joined.append_array(piece)
	var found: PackedInt32Array = []
	var at: int = place_of(joined, secret, 0)
	while at >= 0:
		var alone: bool = instead != Inspector.ACCOUNT or stands_alone(joined, at, at + secret.size())
		if alone:
			found.append(at)
		at = place_of(joined, secret, at + (secret.size() if alone else 1))
	if found.is_empty():
		return pieces
	var clean: Array[PackedByteArray] = []
	var start: int = 0
	var next: int = 0
	for piece: PackedByteArray in pieces:
		var end: int = start + piece.size()
		var from: int = start
		var kept: PackedByteArray = []
		while next < found.size() and found[next] < end:
			if found[next] >= start:
				kept.append_array(joined.slice(from, found[next]))
				kept.append_array(instead.to_utf8_buffer())
			from = mini(end, found[next] + secret.size())
			if found[next] + secret.size() > end:
				break
			next += 1
		kept.append_array(joined.slice(from, end))
		clean.append(kept)
		start = end
	return clean

static func masked_entry(entry: Dictionary, bytes: PackedByteArray) -> Dictionary:
	var was: PackedByteArray = Marshalls.base64_to_raw(str(entry["bytes"]))
	if bytes == was:
		return entry
	var told: Dictionary = {"size": was.size()}
	told.merge(entry, true)
	told["bytes"] = Marshalls.raw_to_base64(bytes) if not bytes.is_empty() else ""
	told["masked"] = true
	return told

static func without_login(bytes: PackedByteArray) -> PackedByteArray:
	var opening: PackedByteArray = PackedByteArray([TelnetLines.IAC, TelnetLines.SB, TelnetLines.GMCP]) + LOGIN.to_utf8_buffer()
	var clean: PackedByteArray = []
	for part: PackedByteArray in parts(bytes):
		if part.slice(0, opening.size()) == opening:
			clean.append_array(opening + Inspector.PASS_PHRASE.to_utf8_buffer() + PackedByteArray([TelnetLines.IAC, TelnetLines.SE]))
		else:
			clean.append_array(part)
	return clean

static func without_typed(bytes: PackedByteArray) -> PackedByteArray:
	var clean: PackedByteArray = []
	for part: PackedByteArray in parts(bytes):
		clean.append_array(part if part[0] == TelnetLines.IAC else (Inspector.PASS_PHRASE + "\r\n").to_utf8_buffer())
	return clean

static func parts(bytes: PackedByteArray) -> Array[PackedByteArray]:
	var found: Array[PackedByteArray] = []
	var at: int = 0
	while at < bytes.size():
		var end: int = end_of_command(bytes, at) if bytes[at] == TelnetLines.IAC else bytes.find(TelnetLines.IAC, at)
		if end < 0:
			end = bytes.size()
		found.append(bytes.slice(at, end))
		at = end
	return found

static func end_of_command(bytes: PackedByteArray, at: int) -> int:
	if at + 1 >= bytes.size():
		return bytes.size()
	if VERBS.has(bytes[at + 1]):
		return mini(at + 3, bytes.size())
	if bytes[at + 1] != TelnetLines.SB:
		return at + 2
	var end: int = at + 2
	while end < bytes.size():
		end = bytes.find(TelnetLines.IAC, end)
		if end < 0 or end + 1 >= bytes.size():
			break
		if bytes[end + 1] == TelnetLines.SE:
			return end + 2
		end += 2
	return bytes.size()

static func readable(entry: Dictionary) -> Dictionary:
	if not entry.has("bytes"):
		return entry
	var told: Dictionary = entry.duplicate()
	told.erase("bytes")
	told["text"] = spelled(Marshalls.base64_to_raw(str(entry["bytes"])))
	return told

static func spelled(bytes: PackedByteArray) -> String:
	var words: PackedStringArray = []
	for part: PackedByteArray in parts(bytes):
		words.append(command_words(part) if part[0] == TelnetLines.IAC else text_words(part))
	return "".join(words)

static func command_words(part: PackedByteArray) -> String:
	if part.size() == 1:
		return "[IAC]"
	if VERBS.has(part[1]) and part.size() == 3:
		return "[%s %s]" % [VERBS[part[1]], option_name(part[2])]
	if part[1] == TelnetLines.SB and part.size() > 4:
		return "[SB %s %s]" % [option_name(part[2]), text_words(part.slice(3, -2))]
	if part[1] == TelnetLines.GA:
		return "[GA]"
	return "[IAC %d]" % part[1]

static func option_name(option: int) -> String:
	return OPTIONS[option] if OPTIONS.has(option) else str(option)

static func text_words(bytes: PackedByteArray) -> String:
	var words: String = ""
	if not bytes.has(0) and TelnetLines.is_utf8(bytes):
		words = bytes.get_string_from_utf8()
	else:
		for byte: int in bytes:
			words += String.chr(byte) if byte >= 1 and byte < 128 else "\\x%02x" % byte
	words = words.replace("\r", "\\r").replace("\n", "\\n").replace(String.chr(27), "\\e")
	var plain: String = ""
	for letter: String in words:
		plain += letter if letter.unicode_at(0) >= 32 else "\\x%02x" % letter.unicode_at(0)
	return plain
