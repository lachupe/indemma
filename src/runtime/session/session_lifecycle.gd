class_name SessionLifecycle
extends RefCounted

# The session's life, one owner (ARCH.5 part 3). The link's state ("connecting", "connected", "disconnected") and
# MMapper's session state are heard here once for the controllers: each subscribes to a Stage, and the stages run in the
# order below on every notification, whichever file subscribed first. (Before this, eleven listeners in four controllers
# held that order by the sequence of their setup calls and by comments.) Readers that hear the link from their own file
# (QuietRead, TranscriptFilter, the HUD's screens ...) keep their own place on the router, so a stage is one router entry,
# made when its first controller subscribes: what runs between two stages is whatever registered on the router between them.
#
# The phase is the session's life as one typed value, worked out from the same notifications: transitioned(from, to) is
# announced as the lifecycle hears the state, before the stages of that state run. forget(reason) is the one way what the
# session observed is let go (the readers, the group's calls, the ground cover, the features' own hooks).

## The order the controllers react in, link or session state alike.
enum Stage {
	## The client's own requests (the level request) stop or follow the state before anything draws it.
	REQUESTS,
	## MUME's login window, ahead of the character select, which reads the same state after it and finds itself gated.
	LOGIN,
	## The session controller proper: the status line, the body, leaving and returning to the game.
	CONTROL,
	## What watches the whole session and acts last: the profiles, the start window, the log-off dialog.
	WATCHERS,
}

## Where the session stands. DISCONNECTED: no link; CONNECTED: attached, MUME's state not known to be driven;
## DRIVING: this client drives MMapper; IN_GAME: a character is in the game; LEFT_GAME: out of it with the link up
## (the menu, rented, quit, or MUME gone).
enum Phase { DISCONNECTED, CONNECTED, DRIVING, IN_GAME, LEFT_GAME }

## The phase changed (Phase values).
signal transitioned(from: int, to: int)

var phase: Phase = Phase.DISCONNECTED
## The link the stages hear; set by the session controller before the first subscription.
var link: Object = null
## The explorer's readers and what else forgets with them (bind_forget()).
var readers: SessionReaders = null
var _forget_extra: Callable = Callable()
## Stage -> its handlers in subscription order.
var _link_handlers: Dictionary[int, Array] = {}
var _session_handlers: Dictionary[int, Array] = {}
var _tracking: bool = false
## MUME has been up under MMapper since the link came: its going is then the character's leaving.
var _mume_up: bool = false

var _link_order: Array[int] = []
var _session_order: Array[int] = []

func on_link_state(stage: Stage, handler: Callable) -> void:
	_track()
	if not _link_handlers.has(stage):
		_link_handlers[stage] = []
		var slot: int = _link_handlers.size() - 1
		PackageRouter.of(link).on_link_state(_run_link.bind(slot))
	(_link_handlers[stage] as Array).append(handler)

func on_session_state(stage: Stage, handler: Callable) -> void:
	_track()
	if not _session_handlers.has(stage):
		_session_handlers[stage] = []
		var slot: int = _session_handlers.size() - 1
		PackageRouter.of(link).on_session_state(_run_session.bind(slot))
	(_session_handlers[stage] as Array).append(handler)

func _run_link(state: String, slot: int) -> void:
	_run(_link_handlers, _link_order, slot, state)

func _run_session(payload: Dictionary, slot: int) -> void:
	_run(_session_handlers, _session_order, slot, payload)

func _run(groups: Dictionary[int, Array], order: Array[int], slot: int, argument: Variant) -> void:
	if slot == 0:
		order.assign(groups.keys())
		order.sort()
	var handlers: Array = groups[order[slot]]
	var router: PackageRouter = PackageRouter.of(link)
	for handler: Callable in handlers.duplicate():
		if handler.is_valid():
			router.observe(handler)
			handler.call(argument)

## The phase follows the notifications from the first subscription on.
func _track() -> void:
	if _tracking:
		return
	_tracking = true
	var router: PackageRouter = PackageRouter.of(link)
	router.on_link_state(note_link)
	router.on_session_state(note_session)

func note_link(state: String) -> void:
	if state == "disconnected":
		_mume_up = false
		_enter(Phase.DISCONNECTED)
	elif state == "connected" and phase == Phase.DISCONNECTED:
		_enter(Phase.CONNECTED)

func note_session(payload: Dictionary) -> void:
	var state := SessionState.of(payload)
	if phase == Phase.DISCONNECTED:
		return
	if state.upstream == "connected":
		_mume_up = true
	if state.playing:
		_enter(Phase.IN_GAME)
	elif state.away():
		_enter(Phase.LEFT_GAME)
	elif state.gone() and _mume_up:
		# MMapper never having been attached to MUME is not a departure.
		_mume_up = false
		_enter(Phase.LEFT_GAME)
	elif state.role == "driving" and phase == Phase.CONNECTED:
		_enter(Phase.DRIVING)

func _enter(next: Phase) -> void:
	if next == phase:
		return
	var was: Phase = phase
	phase = next
	transitioned.emit(was, next)

## What the session observed is let go, for `reason` (SessionReaders.LINK_DOWN or LEFT_GAME): the readers, then what `extra`
## (bind_forget()) lets go in the higher layers.
func forget(reason: String) -> void:
	if readers != null:
		readers.forget(reason)
	if _forget_extra.is_valid():
		_forget_extra.call()

## `extra()` lets go what the readers do not hold (the HUD's and the world layer's observers); it runs after them.
func bind_forget(registry: SessionReaders, extra: Callable) -> void:
	readers = registry
	_forget_extra = extra
