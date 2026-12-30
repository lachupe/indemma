class_name CommandLine
extends RefCounted

const ASKED: String = "asked"
const UNLISTED: String = "unlisted"
const WAITING: String = "waiting"
const SENT: String = "sent"
const DONE: String = "done"
const REFUSED: String = "refused"
const DROPPED: String = "dropped"
const UNCLEAR: String = "unclear"
const BY_ORDER: String = "order"
const ASKS_TO_REPEAT: String = "asks to repeat"
const OPEN: PackedStringArray = [ASKED, WAITING, SENT]
const FINAL: PackedStringArray = [UNLISTED, DONE, REFUSED, DROPPED]

var id: String = ""
var serial: int = 0
var text: String = ""
var state: String = ASKED
var reason: String = ""
var ground: String = ""
var costs: bool = false
var answer: PackedStringArray = []

static func of(line_id: String, words: String, number: int = 0) -> CommandLine:
	var line := CommandLine.new()
	line.id = line_id
	line.text = words
	line.serial = number
	return line

func take(fields: Dictionary) -> void:
	if state in FINAL:
		return
	text = str(fields.get("text", text))
	state = str(fields.get("state", state))
	reason = str(fields.get("reason", ""))
	ground = str(fields.get("ground", ""))
	costs = TypedRead.flag(fields, "costs")
	answer.clear()
	for said: Variant in TypedRead.arr(fields, "answer"):
		answer.append(str(said))

func end(to: String, why: String) -> void:
	if state in OPEN:
		state = to
		reason = why

func turned_down() -> bool:
	return state == REFUSED and reason != ASKS_TO_REPEAT

func asks_to_repeat() -> bool:
	return state == REFUSED and reason == ASKS_TO_REPEAT

func open() -> bool:
	return state in OPEN
