class_name DialogQuery
extends RefCounted

## Who originated a command or dialog read, controlling Log/Transcript routing and safety checks.
enum Origin {
	PLAYER_TYPED,
	DIALOG_EXPLICIT,
	DIALOG_AUTO,
	DIALOG_MAINTENANCE,
	BACKGROUND_AUTO,
	PLAYER_ACTION,
}

## Lifecycle state of a dialog query from creation through completion or cancellation.
enum State {
	IDLE,
	DEFERRED,
	PENDING,
	PAGING,
	COMPLETED,
	EXPIRED,
	DISMISSED,
	CANCELLED,
}

## Transport layer carrying the query.
enum Transport {
	TERMINAL,
	QUIET_READ,
	TRADE,
	LOCAL,
}

## Scheduling priority for deferred terminal-captured queries.
enum Priority {
	SPECULATIVE = 0,
	EXPLICIT = 1,
	PAGER = 2,
}

var id: int = 0
var key: String = ""
var kind: String = ""
var command: String = ""
var args: String = ""
var context: String = ""
var session_id: int = 0
var character: String = ""
var origin: Origin = Origin.DIALOG_EXPLICIT
var transport: Transport = Transport.TERMINAL
var priority: Priority = Priority.SPECULATIVE
var reader: String = ""
var scope: String = ""
var subject: String = ""
var window_id: String = ""
var page_id: String = ""
var manual: bool = false
var echo_line: bool = true
var source: String = ""
var state: State = State.IDLE
var queued_press: CommandPress = null
var created_at: float = 0.0
var dispatched_at: float = -1.0
var last_activity_at: float = -1.0
var completed_at: float = -1.0
var timeout_s: float = 8.0
var waited_s: float = 0.0
var defer_reason: String = ""
var error_reason: String = ""
var on_complete: Callable = Callable()
var on_defer: Callable = Callable()
var on_fail: Callable = Callable()

static func make_key(session: int, who: String, query_kind: String, query_args: String = "", query_context: String = "") -> String:
	return "%d|%s|%s|%s|%s" % [
		session,
		who.strip_edges().to_lower(),
		query_kind.strip_edges().to_lower(),
		query_args.strip_edges().to_lower(),
		query_context.strip_edges().to_lower(),
	]

static func is_dialog_origin(value: Origin) -> bool:
	return value == Origin.DIALOG_EXPLICIT or value == Origin.DIALOG_AUTO or value == Origin.DIALOG_MAINTENANCE

static func is_automatic_origin(value: Origin) -> bool:
	return value == Origin.DIALOG_AUTO or value == Origin.DIALOG_MAINTENANCE

func is_dialog() -> bool:
	return is_dialog_origin(origin)

func is_automatic() -> bool:
	return is_automatic_origin(origin)

func is_active() -> bool:
	return state == State.DEFERRED or state == State.PENDING or state == State.PAGING or state == State.DISMISSED

func is_in_flight() -> bool:
	return state == State.PENDING or state == State.PAGING or state == State.DISMISSED

func is_terminal_captured() -> bool:
	return transport == Transport.TERMINAL

func wait_in_queue() -> void:
	if queued_press == null and CommandPress.under_way() != null:
		queued_press = CommandPress.under_way()
		queued_press.stand_in_queue(command)

func send_by(dispatcher: Callable) -> bool:
	if queued_press == null:
		return TypedRead.flag_of(dispatcher.call(self), false)
	var waited: CommandPress = queued_press
	queued_press = null
	return waited.leave_queue(func() -> bool: return TypedRead.flag_of(dispatcher.call(self), false))

func drop_from_queue(to: State, why: String) -> void:
	state = to
	var waited: CommandPress = queued_press
	queued_press = null
	if waited != null:
		waited.drop_queued(why.trim_prefix("Not sent. ").trim_suffix("."))

func touch(now_s: float) -> void:
	last_activity_at = now_s
	waited_s = 0.0

func is_expired(now_s: float) -> bool:
	if (state != State.PENDING and state != State.DISMISSED) or timeout_s <= 0.0 or dispatched_at < 0.0:
		return false
	var since: float = last_activity_at if last_activity_at >= 0.0 else dispatched_at
	return (now_s - since >= timeout_s) or (waited_s >= timeout_s)

func is_defer_expired(now_s: float) -> bool:
	if state != State.DEFERRED or timeout_s <= 0.0:
		return false
	return (now_s - created_at >= timeout_s) or (waited_s >= timeout_s)
