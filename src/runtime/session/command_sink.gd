class_name CommandSink
extends RefCounted

const NOT_CONNECTED: String = "Not connected to MMapper."
const OBSERVING: String = "Another client owns the session; this view only observes it."
const RED: String = "#ef2929"
const AMBER: String = "#c4a000"

var link_source: Callable
var echo: Callable
var echo_auto: Callable
var notice: Callable
var remote_echo: Callable
var taps: Array[Callable] = []
var on_unechoed: Callable
var on_private: Callable = Callable()
var auto_commands: AutoCommands
var auto_wait: Callable
var player_sent: Callable
var rule_source: Callable
var world_wait: Callable
var link_wait: Callable
var withheld: Callable
var _sending_auto: bool = false
var _sending_dialog: bool = false
var _sending_origin: DialogQuery.Origin = DialogQuery.Origin.PLAYER_TYPED
var _active_query: DialogQuery = null

static func over(link: MumeLink) -> CommandSink:
	var sink := CommandSink.new()
	sink.link_source = func() -> MumeLink: return link
	return sink

func release() -> void:
	for property: Dictionary in get_property_list():
		if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		match property["type"]:
			TYPE_CALLABLE:
				set(property["name"], Callable())
			TYPE_ARRAY:
				(get(property["name"]) as Array).clear()
			TYPE_OBJECT:
				set(property["name"], null)

func link() -> MumeLink:
	return link_source.call() if link_source.is_valid() else null

func refusal() -> String:
	var current: MumeLink = link()
	var wait: String = str(link_wait.call()) if link_wait.is_valid() else ""
	if current == null or not current.is_open():
		return NOT_CONNECTED if wait.is_empty() else wait
	if not current.is_driving():
		return OBSERVING
	if not wait.is_empty():
		return wait
	return str(withheld.call()) if withheld.is_valid() else ""

func driving() -> bool:
	return refusal().is_empty()

func send(text: String, echo_line: bool = true) -> bool:
	if rule_held(text):
		return false
	var went: bool = _send(text, echo_line)
	if went and player_sent.is_valid() and not _sending_auto and sending_rule().is_empty():
		player_sent.call(text)
	return went

func sending_dialog() -> bool:
	return _sending_dialog or _sending_auto

func sending_origin() -> DialogQuery.Origin:
	return _sending_origin

func sending_query() -> DialogQuery:
	return _active_query

func send_dialog(text: String, echo_line: bool = true) -> bool:
	var outer: bool = _sending_dialog
	var outer_origin: DialogQuery.Origin = _sending_origin
	_sending_dialog = true
	if not outer:
		_sending_origin = DialogQuery.Origin.DIALOG_EXPLICIT
	var went: bool = _send(text, echo_line)
	_sending_dialog = outer
	_sending_origin = outer_origin
	if went and echo_line and player_sent.is_valid() and not _sending_auto and sending_rule().is_empty():
		player_sent.call(text)
	return went

func send_dialog_query(query: DialogQuery, echo_line: bool = true) -> bool:
	if query == null:
		return false
	if query.source.is_empty():
		return _send_query(query, echo_line)
	return send_auto_by(query.command, query.source, _send_query.bind(query, echo_line))

func _send_query(query: DialogQuery, echo_line: bool) -> bool:
	var outer_dialog: bool = _sending_dialog
	var outer_origin: DialogQuery.Origin = _sending_origin
	var outer_query: DialogQuery = _active_query
	_sending_dialog = true
	_sending_origin = query.origin
	_active_query = query
	var went: bool = _send(query.command, echo_line)
	_sending_dialog = outer_dialog
	_sending_origin = outer_origin
	_active_query = outer_query
	if went and echo_line and not query.is_automatic() and player_sent.is_valid() and not _sending_auto and sending_rule().is_empty():
		player_sent.call(query.command)
	return went

func sending_rule() -> String:
	return str(rule_source.call()) if rule_source.is_valid() else ""

func rule_held(text: String) -> bool:
	var rule: String = sending_rule()
	if rule.is_empty() or auto_refusal() != SessionGate.QUESTION:
		return false
	if notice.is_valid():
		notice.call("Not sent while MUME asks its question: %s (%s)" % [one_line(text), rule], AMBER)
	return true

static func one_line(text: String) -> String:
	return text.replace("\r\n", " ").replace("\n", " ").replace("\r", " ")

func _send(given: String, echo_line: bool) -> bool:
	if not guard():
		return false
	var text: String = one_line(given)
	var states: CommandStates = CommandStates.of(link())
	var id: String = states.enrol(text)
	if not link().send_command(text, {"id": id, "sender": sender_of_line(), "source": source_of_line()}):
		states.withdraw(id)
		return false
	var echoing: bool = remote_echo.is_valid() and bool(remote_echo.call())
	var shower: Callable = echo_auto if (_sending_auto or _sending_dialog) else echo
	if echoing and echo_line and shower.is_valid():
		var source: String = sending_rule()
		shower.call("> " + text + (" (%s)" % source if not source.is_empty() else ""))
	if echoing:
		for tap: Callable in taps:
			tap.call(text)
	elif on_unechoed.is_valid():
		on_unechoed.call("")
	DelayMeter.note_sent()
	return true

func sender_of_line() -> String:
	if not sending_rule().is_empty():
		return "action"
	if _sending_auto or (_active_query != null and _active_query.is_automatic()):
		return "read"
	if _sending_dialog:
		return "dialog"
	return "button" if CommandPress.under_way() != null else "typed"

func source_of_line() -> String:
	if not sending_rule().is_empty():
		return sending_rule()
	if _active_query != null and not _active_query.source.is_empty():
		return _active_query.source
	return CommandPress.under_way().source if CommandPress.under_way() != null else ""

func entry_refusal() -> String:
	return str(world_wait.call()) if world_wait.is_valid() else ""

func send_entry(text: String) -> bool:
	if not entry_refusal().is_empty():
		return false
	return send(text)

func send_login(text: String, secret: bool) -> bool:
	if secret and not entry_refusal().is_empty():
		return false
	return _send_login(text, secret)

func send_typed_login(text: String) -> bool:
	return _send_login(text, true)

func _send_login(text: String, secret: bool) -> bool:
	if text != one_line(text) or not guard():
		return false
	if on_private.is_valid():
		on_private.call(text, secret)
	if not link().send_command(text):
		return false
	if not secret and echo.is_valid():
		echo.call("> " + text)
	if on_unechoed.is_valid():
		on_unechoed.call("" if secret else text)
	DelayMeter.note_sent()
	if player_sent.is_valid():
		player_sent.call("")
	return true

func send_auto(text: String, source: String, said: String = "", echo_line: bool = false) -> bool:
	return send_auto_by(said if not said.is_empty() else text, source, func() -> bool: return _send(text, echo_line))

func send_auto_by(said: String, source: String, sender: Callable) -> bool:
	if not auto_refusal().is_empty():
		return false
	return send_pressed_by(said, source, sender)

func send_pressed_by(said: String, source: String, sender: Callable) -> bool:
	var outer: bool = _sending_auto
	_sending_auto = true
	var went: bool = bool(sender.call())
	_sending_auto = outer
	if went:
		note_auto(said, source)
	return went

func auto_refusal() -> String:
	return str(auto_wait.call()) if auto_wait.is_valid() else ""

func note_auto(said: String, source: String) -> bool:
	return auto_commands != null and auto_commands.note(said, source)

func send_package(package: String, payload: Variant = null) -> bool:
	var current: MumeLink = link()
	if current == null or not current.is_open() or not current.send_package(package, payload):
		return false
	DelayMeter.note_sent()
	return true

func guard() -> bool:
	var why: String = refusal()
	if why.is_empty():
		return true
	if notice.is_valid():
		notice.call(why, RED if why == NOT_CONNECTED else AMBER)
	return false
