class_name RuleExpression
extends RefCounted

enum Kind { NUMBER, TEXT, NAME, SIGN }

const MOST_PIECES: int = 200
const LARGEST: float = 1.0e15
const LONGEST_NUMBER: int = 32
const WHOLE_DIGITS: int = 16
const ORDERS: Array[String] = ["<", "<=", ">", ">="]
const FINEST: float = 0.000001
const DECIMALS: int = 6
const SHOWN: int = 40
const QUOTES: Array[String] = ["\"", "'"]
const SIGNS: Array[String] = ["==", "!=", "<=", ">=", "&&", "||", "+", "-", "*", "/", "%", "<", ">", "!", "(", ")"]
const STRENGTH: Dictionary[String, int] = {"||": 1, "&&": 2, "==": 3, "!=": 3, "<": 4, "<=": 4, ">": 4, ">=": 4,
	"+": 5, "-": 5, "*": 6, "/": 6, "%": 6}
const BEFORE_ONE: Array[String] = ["-", "+", "!"]

class Piece:
	var kind: Kind = Kind.SIGN
	var text: String = ""
	var left: Piece = null
	var right: Piece = null

	func _init(of_kind: Kind, of_text: String) -> void:
		kind = of_kind
		text = of_text

var error: String = ""
var _foreign: bool = false
var _pieces: Array[Piece] = []
var _at: int = 0
var _root: Piece = null

static func close_of(text: String, from: int) -> int:
	var depth: int = 0
	var at: int = from
	while at < text.length():
		var c: String = text[at]
		if c in QUOTES:
			at = text.find(c, at + 1)
			if at < 0:
				return -1
		elif c == "$":
			var found: Array = CommandEngine.variable_at(text, at)
			var end: int = found[1]
			at = end
			continue
		elif c == "(":
			depth += 1
		elif c == ")":
			depth -= 1
			if depth <= 0:
				return at
		at += 1
	return -1

static func split(text: String) -> PackedStringArray:
	var whole: String = text.strip_edges()
	var close: int = close_of(whole, 0) if whole.begins_with("(") else -1
	if close < 0:
		return PackedStringArray()
	return PackedStringArray([whole.substr(1, close - 1).strip_edges(), whole.substr(close + 1).strip_edges()])

static func read(text: String) -> RuleExpression:
	var made := RuleExpression.new()
	made._take_apart(text)
	if made.error.is_empty() and made._pieces.is_empty():
		made.error = "there is nothing in the brackets"
	if made.error.is_empty() and made._pieces.size() > MOST_PIECES:
		made.error = "it is too long"
	if not made.error.is_empty():
		return made
	made._root = made._level(1)
	if made.error.is_empty() and made._at < made._pieces.size():
		made.error = "a sign is missing before %s" % made._pieces[made._at].text
	return made

func is_sum() -> bool:
	return not _foreign and _pieces.any(func(piece: Piece) -> bool: return piece.kind != Kind.SIGN)

func answer(value_of: Callable) -> Variant:
	if not error.is_empty():
		return null
	var out: Variant = _work(_root, value_of)
	return out if error.is_empty() else null

static func written(value: Variant) -> String:
	if not value is float:
		return str(value)
	var number: float = value
	var short: float = snappedf(number, FINEST) if not _whole(number) else number
	return "%d" % int(short) if _whole(short) else String.num(short, DECIMALS)

static func truth(value: Variant) -> bool:
	var number: Variant = number_of(value)
	if is_number(number):
		var held: float = number
		return held != 0.0
	return not str(value).is_empty()

static func is_number(value: Variant) -> bool:
	return value is int or value is float

static func is_blank(value: Variant) -> bool:
	return value is String and str(value).strip_edges().is_empty()

static func number_of(value: Variant) -> Variant:
	if is_number(value):
		return value
	var text: String = str(value).strip_edges()
	if text.length() > LONGEST_NUMBER or not text.is_valid_float():
		return null
	if text.is_valid_int() and text.length() <= WHOLE_DIGITS:
		return text.to_int()
	var number: float = text.to_float()
	if not is_finite(number):
		return null
	return number

static func same(first: Variant, second: Variant) -> bool:
	var one: Variant = number_of(first)
	var other: Variant = number_of(second)
	if is_number(one) and is_number(other):
		var a: float = one
		var b: float = other
		return absf(a - b) < FINEST * FINEST or a == b
	return written(first) == written(second)

static func _whole(number: float) -> bool:
	return number == floorf(number)

static func _digit(c: String) -> bool:
	return c >= "0" and c <= "9"

func _take_apart(text: String) -> void:
	var at: int = 0
	while at < text.length():
		var c: String = text[at]
		if c in [" ", "\t", "\n", "\r"]:
			at += 1
			continue
		if c == "$":
			var found: Array = CommandEngine.variable_at(text, at)
			var named: String = found[0]
			if named.is_empty():
				_stray(text, at)
				return
			_pieces.append(Piece.new(Kind.NAME, named))
			at = found[1]
			continue
		if c in QUOTES:
			var close: int = text.find(c, at + 1)
			if close < 0:
				_foreign = true
				error = "a %s is never closed" % c
				return
			_pieces.append(Piece.new(Kind.TEXT, text.substr(at + 1, close - at - 1)))
			at = close + 1
			continue
		if _digit(c):
			var end: int = at
			while end < text.length() and _digit(text[end]):
				end += 1
			if end + 1 < text.length() and text[end] == "." and _digit(text[end + 1]):
				end += 1
				while end < text.length() and _digit(text[end]):
					end += 1
			if end - at > LONGEST_NUMBER or text.substr(at, end - at).to_float() > LARGEST:
				error = "a number is too large"
				return
			_pieces.append(Piece.new(Kind.NUMBER, text.substr(at, end - at)))
			at = end
			continue
		var sign_here: String = text.substr(at, 2)
		if sign_here not in SIGNS:
			sign_here = c
		if sign_here not in SIGNS:
			_stray(text, at)
			return
		_pieces.append(Piece.new(Kind.SIGN, sign_here))
		at += sign_here.length()

func _stray(text: String, at: int) -> void:
	_foreign = true
	var word: String = text.substr(at).get_slice(" ", 0).get_slice(")", 0).left(SHOWN)
	error = "= sets nothing here, == compares" if text[at] == "=" else "%s is no number, $name or sign (text goes in quotes: \"orc\")" % word

func _level(least: int) -> Piece:
	var left: Piece = _single()
	while error.is_empty() and _at < _pieces.size():
		var piece: Piece = _pieces[_at]
		if piece.kind != Kind.SIGN or int(STRENGTH.get(piece.text, 0)) < least:
			break
		_at += 1
		piece.left = left
		piece.right = _level(STRENGTH[piece.text] + 1)
		left = piece
	return left

func _single() -> Piece:
	if _at >= _pieces.size():
		error = "a value is missing at the end"
		return null
	var piece: Piece = _pieces[_at]
	_at += 1
	if piece.kind != Kind.SIGN:
		return piece
	if piece.text == "(":
		var inner: Piece = _level(1)
		if not error.is_empty():
			return null
		if _at >= _pieces.size() or _pieces[_at].kind != Kind.SIGN or _pieces[_at].text != ")":
			error = "a ( is never closed"
			return null
		_at += 1
		return inner
	if piece.text in BEFORE_ONE:
		piece.right = _single()
		return piece
	error = "a value is missing before %s" % piece.text
	return null

func _work(piece: Piece, value_of: Callable) -> Variant:
	match piece.kind:
		Kind.NUMBER:
			return number_of(piece.text)
		Kind.TEXT:
			return _filled(piece.text, value_of)
		Kind.NAME:
			return _named(piece.text, value_of)
	if piece.text in ["&&", "||"]:
		return _both(piece, value_of)
	var second: Variant = _work(piece.right, value_of)
	if not error.is_empty():
		return null
	if piece.left == null:
		if piece.text == "!":
			return 0 if truth(second) else 1
		return _reckon(piece.text, 0, second)
	var first: Variant = _work(piece.left, value_of)
	if not error.is_empty():
		return null
	match piece.text:
		"==":
			return 1 if same(first, second) else 0
		"!=":
			return 0 if same(first, second) else 1
	return _reckon(piece.text, first, second)

func _both(piece: Piece, value_of: Callable) -> Variant:
	var first: Variant = _work(piece.left, value_of)
	if not error.is_empty():
		return null
	if truth(first) == (piece.text == "||"):
		return 1 if piece.text == "||" else 0
	var second: Variant = _work(piece.right, value_of)
	if not error.is_empty():
		return null
	return 1 if truth(second) else 0

func _reckon(sign_text: String, first: Variant, second: Variant) -> Variant:
	if is_blank(first) or is_blank(second):
		return 0 if sign_text in ORDERS else ""
	for value: Variant in [first, second]:
		if not is_number(number_of(value)):
			error = "%s needs numbers, and \"%s\" is none" % [sign_text, str(value).left(SHOWN)]
			return null
	var whole: bool = number_of(first) is int and number_of(second) is int
	var a: float = number_of(first)
	var b: float = number_of(second)
	var out: float = 0.0
	match sign_text:
		"<": return 1 if a < b else 0
		"<=": return 1 if a <= b else 0
		">": return 1 if a > b else 0
		">=": return 1 if a >= b else 0
		"+": out = a + b
		"-": out = a - b
		"*": out = a * b
		"/", "%":
			if b == 0.0:
				error = "nothing can be divided by zero"
				return null
			if sign_text == "%":
				out = fmod(a, b)
			else:
				out = (a - fmod(a, b)) / b if whole else a / b
	if not is_finite(out) or absf(out) > LARGEST:
		error = "the number grows too large"
		return null
	if whole:
		return int(out)
	return out

func _named(named: String, value_of: Callable) -> Variant:
	var full: String = _filled(named, value_of) if "$" in named else named
	if not error.is_empty():
		return null
	var value: Variant = value_of.call(full)
	if value == null:
		error = "$%s is not set" % full
		return null
	return str(value)

func _filled(text: String, value_of: Callable) -> String:
	var out: String = ""
	var at: int = 0
	while at < text.length():
		if text[at] != "$":
			out += text[at]
			at += 1
			continue
		if text.substr(at, 2) == "$$":
			out += "$"
			at += 2
			continue
		var found: Array = CommandEngine.variable_at(text, at)
		var named: String = found[0]
		if named.is_empty():
			out += "$"
			at += 1
			continue
		var value: Variant = _named(named, value_of)
		if not error.is_empty():
			return ""
		out += str(value)
		at = found[1]
	return out
