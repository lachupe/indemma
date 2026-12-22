extends ProtocolDecoder

const PAYLOAD_MOST: int = 4000
const VALUE_MOST: int = 300
const ROWS_MOST: int = 60

var read_state: Callable
var read_shown: Callable
var tell: Callable
var by_hand: bool = false
var _open: Dictionary = {}
var _before: Dictionary = {}
var _why: String = ""
var _decoding: bool = false

class Settler extends Node:
	var settle: Callable

	func _process(_delta: float) -> void:
		settle.call()

func tap(link: MumeLink) -> void:
	_before = (read_state.call() as Dictionary).duplicate(true)
	link.decoder = self
	var settler := Settler.new()
	settler.name = "PlayFlowSettler"
	settler.settle = settle
	settler.process_priority = link.process_priority + 1
	link.add_sibling(settler)

func decode(package: String, body: String) -> bool:
	settle()
	_why = ""
	_decoding = true
	var kept: bool = super.decode(package, body)
	_decoding = false
	_open = {"package": package, "payload": body.left(PAYLOAD_MOST), "kept": kept}
	if body.length() > PAYLOAD_MOST:
		_open["cut_from"] = body.length()
	if not kept:
		_open["why"] = _why
	if by_hand:
		_open["by_hand"] = true
	return kept

func drop(kind: String, detail: String, count: int = 1) -> void:
	_why = "%s: %s" % [kind, detail.left(VALUE_MOST)]
	super.drop(kind, detail, count)
	if not _decoding:
		tell.call({"package": "", "kept": false, "why": _why})

func settle() -> void:
	var now: Dictionary = read_state.call()
	var changed: Dictionary = {}
	if now != _before:
		compare("", _before, now, changed)
		_before = now.duplicate(true)
	var shown_now: Dictionary = read_shown.call()
	if _open.is_empty() and changed.is_empty() and shown_now.is_empty():
		return
	var told: Dictionary = _open
	_open = {}
	if not changed.is_empty():
		told["changed"] = changed
	if not shown_now.is_empty():
		told["shown"] = shown_now
	tell.call(told)

static func compare(path: String, was: Dictionary, now: Dictionary, changed: Dictionary) -> void:
	for key: Variant in now:
		var at: String = named(path, key)
		if not was.has(key):
			note(changed, at, null, now[key])
		elif was[key] is Dictionary and now[key] is Dictionary:
			compare(at, was[key], now[key], changed)
		elif typeof(was[key]) != typeof(now[key]) or was[key] != now[key]:
			note(changed, at, was[key], now[key])
	for key: Variant in was:
		if not now.has(key):
			note(changed, named(path, key), was[key], null)

static func named(path: String, key: Variant) -> String:
	return str(key) if path.is_empty() else "%s.%s" % [path, key]

static func note(changed: Dictionary, at: String, was: Variant, now: Variant) -> void:
	if changed.size() < ROWS_MOST:
		changed[at] = [shown(was), shown(now)]
	else:
		changed["(more)"] = [null, "over %d values changed at once" % ROWS_MOST]

static func shown(value: Variant) -> Variant:
	if value is Dictionary or value is Array:
		return JSON.stringify(value).left(VALUE_MOST)
	if value is String:
		return (value as String).left(VALUE_MOST)
	return value
