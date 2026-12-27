class_name TeleportLook
extends Node

const REQUEST: String = "look"
const SETTLE_SECONDS: float = 1.0

var reader: QuietRead
var wait: float = -1.0

func _init() -> void:
	name = "TeleportLook"

func listen(link: MumeLink) -> void:
	var router: PackageRouter = PackageRouter.of(link)
	router.on_each([Protocol.EVENT_MOVED, Protocol.ROOM_INFO], receive)
	router.on_session_state(on_session_state)
	router.on_link_state(func(state: String) -> void:
		if state == "disconnected":
			wait = -1.0)

func receive(package: String, payload: Variant) -> void:
	if reader != null:
		reader.withdraw(AutoCommands.SOURCE_TELEPORT)
	var walked: bool = payload is Dictionary and (payload as Dictionary).has("dir")
	wait = SETTLE_SECONDS if package == Protocol.EVENT_MOVED and not walked else -1.0

func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	if state.gone() or (not state.playing and not state.game.is_empty()):
		wait = -1.0

func forget() -> void:
	wait = -1.0

func _process(delta: float) -> void:
	FrameBudget.begin(&"session.teleport_look")
	tick(delta)
	FrameBudget.end(&"session.teleport_look")

func tick(delta: float) -> void:
	if wait < 0.0 or reader == null:
		return
	wait = maxf(wait - delta, 0.0)
	if wait > 0.0:
		return
	if reader.ask(REQUEST, Callable(), AutoCommands.SOURCE_TELEPORT) == QuietRead.Way.NONE:
		wait = SETTLE_SECONDS
		return
	wait = -1.0
