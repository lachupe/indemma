class_name WireBytes
extends RefCounted

const LOGIN: String = Protocol.CHAR_LOGIN + " "
const BEFORE_MOST: int = 24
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
	if pair[1] == Inspector.ACCOUNT:
		words.append_array([pair[0].to_lower(), pair[0].to_upper(), pair[0].left(1).to_upper() + pair[0].substr(1).to_lower()])
	else:
		var quoted: String = JSON.stringify(pair[0])
		words.append(quoted.substr(1, quoted.length() - 2))
	var found: Array[PackedByteArray] = []
	for word: String in words:
		var spelling: PackedByteArray = word.to_utf8_buffer()
		if not found.has(spelling):
			found.append(spelling)
	return found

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
	var at: int = bytes.find(wanted[0], from) if from < bytes.size() else -1
	while at >= 0 and at + wanted.size() <= bytes.size():
		if bytes.slice(at, at + wanted.size()) == wanted:
			return at
		at = bytes.find(wanted[0], at + 1) if at + 1 < bytes.size() else -1
	return -1

static func stands_alone(bytes: PackedByteArray, at: int, end: int) -> bool:
	var before: String = ""
	for byte: int in bytes.slice(maxi(0, at - BEFORE_MOST), at):
		before += String.chr(maxi(byte, 1))
	return Inspector.starts_word(before, before.length()) and (end >= bytes.size() or not Inspector.in_word(String.chr(maxi(bytes[end], 1))))

static func begun(bytes: PackedByteArray, secrets: Array[PackedStringArray]) -> int:
	var most: int = 0
	for pair: PackedStringArray in secrets:
		for spelling: PackedByteArray in spellings(pair):
			for length: int in range(mini(spelling.size() - 1, bytes.size()), most, -1):
				if bytes.slice(bytes.size() - length) == spelling.slice(0, length):
					most = length
					break
	return most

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
