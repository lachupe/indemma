class_name CharStatRequest
extends Node

const CharItemsScript = preload("res://src/runtime/session/char_items.gd")
const REQUEST: String = "stat"
const CARRIED_READS: Array[String] = ["equipment", "inventory"]

var reader: QuietRead
var playing: bool = false
var due: bool = false
var room_seen: bool = false
var sent: int = 0
var carried: CharItemsScript
var carried_due: Array[String] = []

func _init() -> void:
	name = "CharStatRequest"

func listen(link: MumeLink) -> void:
	var router: PackageRouter = PackageRouter.of(link)
	router.on(Protocol.ROOM_INFO, receive)
	router.on_session_state(on_session_state)

func receive(package: String, _payload: Variant) -> void:
	if package == Protocol.ROOM_INFO:
		room_seen = true
		ask_if_due()

func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	var now_playing: bool = state.playing
	if now_playing and not playing:
		playing = true
		due = true
		carried_due.assign(CARRIED_READS)
	if now_playing:
		ask_if_due()
	elif state.gone() or (not now_playing and not state.game.is_empty()):
		playing = false
		due = false
		carried_due.clear()
		room_seen = false

func ask_if_due() -> void:
	if not playing or not room_seen or reader == null:
		return
	if due and reader.ask(REQUEST, Callable(), AutoCommands.SOURCE_CHARACTER_SHEET) != QuietRead.Way.NONE:
		due = false
		sent += 1
	for command: String in carried_due.duplicate():
		if carried == null or carried_known(command) or reader.waiting_for(command) \
				or reader.ask(command, Callable(), AutoCommands.SOURCE_CARRIED, "", false, null, Callable(), true) != QuietRead.Way.NONE:
			carried_due.erase(command)

func carried_known(command: String) -> bool:
	return carried.equipment_known if command == "equipment" else carried.inventory_known
