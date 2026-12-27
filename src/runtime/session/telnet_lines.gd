class_name TelnetLines
extends RefCounted

const LINE_MOST: int = 65536
const IAC: int = 255
const DONT: int = 254
const DO: int = 253
const WONT: int = 252
const WILL: int = 251
const SB: int = 250
const GA: int = 249
const SE: int = 240
const ECHO: int = 1
const CHARSET: int = 42
const GMCP: int = 201
const CHARSET_REQUEST: int = 1
const CHARSET_ACCEPTED: int = 2
const OPTION_MOST: int = 256
const MESSAGE_MOST: int = 1 << 20
const OFFERED: PackedInt32Array = [ECHO, CHARSET, GMCP]

enum Step { TEXT, COMMAND, OPTION, SUB, SUB_COMMAND }

var invalid: bool = false
var utf8: bool = false
var gmcp: bool = false
var messages: Array[PackedStringArray] = []
var replies: PackedByteArray = []
var pending: PackedByteArray = []
var _step: Step = Step.TEXT
var _verb: int = 0
var _sub: PackedByteArray = []
var _after_return: bool = false

func feed(bytes: PackedByteArray) -> PackedStringArray:
	var lines: PackedStringArray = []
	for byte: int in bytes:
		match _step:
			Step.TEXT:
				if byte == IAC:
					_step = Step.COMMAND
				else:
					_take(byte, lines)
			Step.COMMAND:
				_command(byte)
			Step.OPTION:
				_answer(_verb, byte)
				_step = Step.TEXT
			Step.SUB:
				if byte == IAC:
					_step = Step.SUB_COMMAND
				elif _sub.size() < _sub_most():
					_sub.append(byte)
			Step.SUB_COMMAND:
				if byte == IAC:
					_sub.append(byte)
					_step = Step.SUB
				elif byte == SE:
					_suboption()
					_step = Step.TEXT
				else:
					invalid = true
		if invalid or pending.size() > LINE_MOST or _sub.size() >= _sub_most():
			invalid = true
			return PackedStringArray()
	return lines

func _take(byte: int, lines: PackedStringArray) -> void:
	var follows: bool = _after_return
	_after_return = byte == 13
	if byte == 0 or (byte == 10 and follows):
		return
	if byte == 13 or byte == 10:
		if utf8 and not is_utf8(pending):
			invalid = true
			return
		lines.append(read(pending))
		pending.clear()
	else:
		pending.append(byte)

func _command(byte: int) -> void:
	_step = Step.TEXT
	if byte == IAC:
		pending.append(byte)
	elif byte in [DO, DONT, WILL, WONT]:
		_verb = byte
		_step = Step.OPTION
	elif byte == SB:
		_sub.clear()
		_step = Step.SUB

func _answer(verb: int, option: int) -> void:
	if option == GMCP and verb in [DO, DONT]:
		gmcp = verb == DO
	elif verb == DO and option == CHARSET:
		replies.append_array(PackedByteArray([IAC, SB, CHARSET, CHARSET_REQUEST]) + ";UTF-8".to_ascii_buffer() + PackedByteArray([IAC, SE]))
	elif verb == DO and option not in OFFERED:
		replies.append_array([IAC, WONT, option])
	elif verb == WILL:
		replies.append_array([IAC, DONT, option])

func _sub_most() -> int:
	return MESSAGE_MOST if gmcp and not _sub.is_empty() and _sub[0] == GMCP else OPTION_MOST

func _suboption() -> void:
	if _sub.size() >= 2 and _sub[0] == CHARSET and _sub[1] == CHARSET_ACCEPTED:
		utf8 = _sub.slice(2).get_string_from_ascii().to_upper() == "UTF-8"
	elif gmcp and _sub.size() >= 2 and _sub[0] == GMCP and _sub.size() < MESSAGE_MOST:
		var packet: PackedByteArray = _sub.slice(1)
		if not is_utf8(packet):
			invalid = true
			return
		var words: String = packet.get_string_from_utf8()
		var space: int = words.find(" ")
		messages.append(PackedStringArray([words, ""] if space < 0 else [words.left(space), words.substr(space + 1)]))

static func offer() -> PackedByteArray:
	return PackedByteArray([IAC, WILL, CHARSET, IAC, WILL, GMCP])

static func strict_json(words: String) -> String:
	var pieces: PackedStringArray = words.split("\\\\")
	for at: int in pieces.size():
		pieces[at] = pieces[at].replace("\\v", "\\u000b")
	var told: String = "\\\\".join(pieces)
	for code: int in range(1, 32):
		told = told.replace(char(code), "\\u%04x" % code)
	return told

static func message(package: String, payload: Variant) -> PackedByteArray:
	return PackedByteArray([IAC, SB, GMCP]) + (package + " " + strict_json(JSON.stringify(payload))).to_utf8_buffer() + PackedByteArray([IAC, SE])

static func hides(on: bool) -> PackedByteArray:
	return PackedByteArray([IAC, WILL if on else WONT, ECHO])

func read(bytes: PackedByteArray) -> String:
	if is_utf8(bytes):
		return bytes.get_string_from_utf8()
	var text: String = ""
	for byte: int in bytes:
		text += String.chr(byte)
	return text

static func is_utf8(bytes: PackedByteArray) -> bool:
	return ProtocolDecoder.valid_utf8(bytes)

func written(text: String) -> PackedByteArray:
	var lines: String = text.replace("\r", "").replace("\n", "\r\n")
	if utf8:
		return lines.to_utf8_buffer()
	var bytes: PackedByteArray = []
	for at: int in lines.length():
		var letter: int = lines.unicode_at(at)
		if letter == IAC:
			bytes.append(IAC)
		bytes.append(letter if letter < 256 else plain(letter))
	return bytes

static func plain(letter: int) -> int:
	match String.chr(letter):
		"’", "‘":
			return 39
		"“", "”":
			return 34
		"–", "—", "─":
			return 45
		"›":
			return 62
		"…":
			return 46
	return 63
