class_name PackageRouter
extends RefCounted

# The one subscriber to a MumeLink (R7 of docs/tasks/optimize/PLAN.md). Every reader of the link registers here
# instead of connecting to the link's signals: a package handler names the packages it reads (Protocol's constants)
# and is called for those alone, and the link's other signals (its state, MMapper's session state, the position,
# the terminal, errors, channel text, known rooms) have one registration each. The lint
# (tests/architecture_smoke.gd, "link_subscribe") counts a direct connection to the link anywhere else.
#
# Delivery is what the link's signals gave before the router: synchronous, in the same frame and the same call as
# the link's emission, and in registration order. A package handler holds one place in the order, the place of its
# first registration, whichever packages it adds later; for one package the handlers that read it are called in that
# order, the handlers of every package (on_every()) among them in theirs. The link's signals themselves keep their
# order: MumeLink.dispatch() notes the role of a session state, then emits package_received, so a package's handlers run before the
# session state's and read the current role.
#
# A handler stays registered until off() takes it out or its object is freed, as a signal connection does: a freed
# handler is skipped and dropped. What a handler registers while a package is being delivered is called from the
# next package on; the handlers of the package under way are those of its start.

## The router of a link is kept on the link under this name: one per link, made by the first reader.
const META: StringName = &"package_router"
const OTHER_PACKAGE: StringName = &"pkg other"

## Package handlers in registration order: {"handler": Callable, "every": bool, "packages": Dictionary[String, bool]}.
var _entries: Array[Dictionary] = []
## Package -> its handlers in order, made from _entries on first use and dropped on any change; known names only.
var _routes: Dictionary[String, Array] = {}
var _scopes: Dictionary[String, StringName] = {}
var _routing: int = 0
## MMapper.Session.State as the last one said it (SessionState), applied before the package's handlers run: a handler
## of that package, and of any package after it, reads the state it announces. Empty until one has come.
var session := SessionState.new()
## The link's other signals: signal name -> its handlers, in registration order.
var _events: Dictionary[StringName, Array] = {}
## `observer(handler: Callable)`, where valid, is called just before each handler of the link's other signals runs (and
## by SessionLifecycle before each of its listeners): tests record the order of the reactions through it.
var observer := Callable()
## The link's decoder (MumeLink.decoder), which says which names are known; null for a stand-in link.
var decoder: ProtocolDecoder = null

## The link's router, made and subscribed to the link's signals the first time it is asked for. `link` is a
## MumeLink, or a test's stand-in with a package_received signal: the signals it lacks are not subscribed.
static func of(link: Object) -> PackageRouter:
	if link == null:
		return null
	if link.has_meta(META):
		return link.get_meta(META) as PackageRouter
	var router := PackageRouter.new()
	router.decoder = link.get("decoder") as ProtocolDecoder
	link.set_meta(META, router)
	router.subscribe(link)
	return router

func subscribe(link: Object) -> void:
	var relays: Dictionary[StringName, Callable] = {
		&"package_received": route,
		&"link_state_changed": _link_state,
		&"session_state_changed": _session_state,
		&"position_changed": _position,
		&"terminal_output": _terminal,
		&"protocol_error": _error,
		&"channel_text": _channel_text,
		&"rooms_known": _rooms_known,
		&"delivery_began": _delivery_began,
		&"delivery_ended": _delivery_ended,
	}
	for name: StringName in relays:
		if link.has_signal(name):
			link.connect(name, relays[name])

# -- Packages -------------------------------------------------------------------------------------------------------

## `handler(package: String, payload: Variant)` is called for each `package` from now on.
func on(package: String, handler: Callable) -> void:
	on_each([package], handler)

## `handler(package: String, payload: Variant)` is called for each of `packages` from now on. A handler already
## registered keeps its place and reads these packages too.
func on_each(packages: Array, handler: Callable) -> void:
	var entry: Dictionary = _entry(handler)
	for package: Variant in packages:
		(entry["packages"] as Dictionary)[str(package)] = true
	_routes.clear()

## `handler(package: String, payload: Variant)` is called for every package, whatever its name: for a reader that
## keeps what comes (a capture, a recorder), not for one that picks out its own.
func on_every(handler: Callable) -> void:
	_entry(handler)["every"] = true
	_routes.clear()

## Takes `handler` out of every registration, packages and the link's other signals alike.
func off(handler: Callable) -> void:
	for index: int in range(_entries.size() - 1, -1, -1):
		if _entries[index]["handler"] == handler:
			_entries.remove_at(index)
	for event: StringName in _events:
		(_events[event] as Array).erase(handler)
	_routes.clear()

## Whether `handler` is registered for `package` (any package where it is empty).
func reads(handler: Callable, package: String = "") -> bool:
	for entry: Dictionary in _entries:
		if entry["handler"] == handler:
			return package.is_empty() or bool(entry["every"]) or (entry["packages"] as Dictionary).has(package)
	return false

## How many package names have their handlers cached (known names only).
func route_count() -> int:
	return _routes.size()

## How many package handlers are registered.
func handler_count() -> int:
	return _entries.size()

func routing() -> bool:
	return _routing > 0

func route(package: String, payload: Variant) -> void:
	if package == Protocol.MMAPPER_SESSION_STATE:
		session = SessionState.of(payload)
	var handlers: Array = _routes.get(package, [])
	if not _routes.has(package):
		for entry: Dictionary in _entries:
			if bool(entry["every"]) or (entry["packages"] as Dictionary).has(package):
				handlers.append(entry["handler"])
		if decoder != null and decoder.knows(package):
			_routes[package] = handlers
			if not _scopes.has(package):
				_scopes[package] = StringName("pkg " + package)
	if handlers.is_empty():
		return
	var scope: StringName = _scopes.get(package, OTHER_PACKAGE)
	var freed: bool = false
	_routing += 1
	var telling: bool = FrameBudget.telling()
	FrameBudget.begin(scope)
	for handler: Callable in handlers:
		if not handler.is_valid():
			freed = true
		elif telling:
			var owner: StringName = named(handler, package)
			FrameBudget.begin(owner)
			handler.call(package, payload)
			FrameBudget.end(owner)
		else:
			handler.call(package, payload)
	FrameBudget.end(scope)
	_routing -= 1
	if freed:
		for index: int in range(_entries.size() - 1, -1, -1):
			if not (_entries[index]["handler"] as Callable).is_valid():
				_entries.remove_at(index)
		_routes.clear()

func _entry(handler: Callable) -> Dictionary:
	for entry: Dictionary in _entries:
		if entry["handler"] == handler:
			return entry
	var entry: Dictionary = {"handler": handler, "every": false, "packages": {}}
	_entries.append(entry)
	return entry

# -- The link's other signals ---------------------------------------------------------------------------------------

## `handler(state: String)`: MumeLink.link_state_changed, the WebSocket's "connecting", "connected", "disconnected".
func on_link_state(handler: Callable) -> void:
	_listen(&"link_state_changed", handler)

## `handler(payload: Dictionary)`: MumeLink.session_state_changed, MMapper.Session.State once the link has noted it.
func on_session_state(handler: Callable) -> void:
	_listen(&"session_state_changed", handler)

## `handler(payload: Dictionary)`: MumeLink.position_changed, MMapper.Map.Position.
func on_position(handler: Callable) -> void:
	_listen(&"position_changed", handler)

## `handler(text: String, source: String, go_ahead: bool)`: MumeLink.terminal_output.
func on_terminal(handler: Callable) -> void:
	_listen(&"terminal_output", handler)

## `handler(code: String, message: String)`: MumeLink.protocol_error, MMapper.Session.Error.
func on_error(handler: Callable) -> void:
	_listen(&"protocol_error", handler)

## `handler(payload: Dictionary)`: MumeLink.channel_text, Comm.Channel.Text.
func on_channel_text(handler: Callable) -> void:
	_listen(&"channel_text", handler)

## `handler(package: String, payload: Variant)`: MumeLink.rooms_known, Room.Known.List, .Add and .Updated.
func on_rooms_known(handler: Callable) -> void:
	_listen(&"rooms_known", handler)

func on_delivery(began: Callable, ended: Callable) -> void:
	_listen(&"delivery_began", began)
	_listen(&"delivery_ended", ended)

func _listen(event: StringName, handler: Callable) -> void:
	if not _events.has(event):
		_events[event] = []
	if not (_events[event] as Array).has(handler):
		(_events[event] as Array).append(handler)

## Tells the observer, if any, that `handler` is about to run.
func observe(handler: Callable) -> void:
	if observer.is_valid():
		observer.call(handler)

static func named(handler: Callable, heard: String) -> StringName:
	var owner: Object = handler.get_object()
	var script: Script = owner.get_script() as Script if owner != null else null
	var file: String = script.resource_path.get_file().get_basename() if script != null else ""
	return StringName("reader %s.%s %s" % [file, handler.get_method(), heard])

func _relay(event: StringName, scope: StringName, arguments: Array) -> void:
	var handlers: Array = _events.get(event, [])
	if handlers.is_empty():
		return
	var freed: bool = false
	var telling: bool = FrameBudget.telling()
	FrameBudget.begin(scope)
	for handler: Callable in handlers.duplicate():
		if not handler.is_valid():
			freed = true
			continue
		observe(handler)
		if telling:
			var owner: StringName = named(handler, event)
			FrameBudget.begin(owner)
			handler.callv(arguments)
			FrameBudget.end(owner)
		else:
			handler.callv(arguments)
	FrameBudget.end(scope)
	if freed:
		_events[event] = (_events[event] as Array).filter(func(handler: Callable) -> bool: return handler.is_valid())

func _link_state(state: String) -> void:
	_relay(&"link_state_changed", &"evt link_state_changed", [state])

func _session_state(payload: Dictionary) -> void:
	_relay(&"session_state_changed", &"evt session_state_changed", [payload])

func _position(payload: Dictionary) -> void:
	_relay(&"position_changed", &"evt position_changed", [payload])

func _terminal(text: String, source: String, go_ahead: bool) -> void:
	_relay(&"terminal_output", &"evt terminal_output", [text, source, go_ahead])

func _error(code: String, message: String) -> void:
	_relay(&"protocol_error", &"evt protocol_error", [code, message])

func _channel_text(payload: Dictionary) -> void:
	_relay(&"channel_text", &"evt channel_text", [payload])

func _rooms_known(package: String, payload: Variant) -> void:
	_relay(&"rooms_known", &"evt rooms_known", [package, payload])

func _delivery_began() -> void:
	_relay(&"delivery_began", &"evt delivery_began", [])

func _delivery_ended() -> void:
	_relay(&"delivery_ended", &"evt delivery_ended", [])
