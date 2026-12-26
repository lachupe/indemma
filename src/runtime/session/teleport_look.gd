class_name TeleportLook
extends Node

const REQUEST: String = "look"
const SETTLE_SECONDS: float = 1.0

var reader: QuietRead
var clock: Callable
var due_at: float = -1.0
var sent: int = 0

func _init() -> void:
	name = "TeleportLook"

func listen(link: MumeLink) -> void:
	var router: PackageRouter = PackageRouter.of(link)
	router.on_each([Protocol.EVENT_MOVED, Protocol.ROOM_INFO], receive)
	router.on_session_state(on_session_state)
	router.on_link_state(func(state: String) -> void:
		if state == "disconnected":
			due_at = -1.0)

func receive(package: String, payload: Variant) -> void:
	var walked: bool = payload is Dictionary and (payload as Dictionary).has("dir")
	due_at = now() + SETTLE_SECONDS if package == Protocol.EVENT_MOVED and not walked else -1.0

func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	if state.gone() or (not state.playing and not state.game.is_empty()):
		due_at = -1.0

func forget() -> void:
	due_at = -1.0

func now() -> float:
	return float(clock.call()) if clock.is_valid() else Time.get_ticks_msec() / 1000.0

func _process(_delta: float) -> void:
	FrameBudget.begin(&"session.teleport_look")
	tick()
	FrameBudget.end(&"session.teleport_look")

func tick() -> void:
	if due_at < 0.0 or now() < due_at or reader == null:
		return
	if reader.ask(REQUEST, Callable(), AutoCommands.SOURCE_TELEPORT) == QuietRead.Way.NONE:
		due_at = now() + SETTLE_SECONDS
		return
	due_at = -1.0
	sent += 1
