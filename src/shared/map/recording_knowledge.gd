class_name RecordingKnowledge
extends WayKnowledge

const UNKNOWN: int = 1
const SHOWN: int = 2
const SEES: int = 3
const HIDDEN: int = 4

var asks: Dictionary[String, Array] = {}

func way_unknown(map: MapCatalogue, id: String, direction: String) -> bool:
	var answer: bool = super(map, id, direction)
	note([UNKNOWN, answer, direction, id, ""])
	return answer

func vertical_way_hidden(map: MapCatalogue, id: String, direction: String) -> bool:
	var answer: bool = super(map, id, direction)
	note([HIDDEN, answer, direction, id, ""])
	return answer

func way_shown(map: MapCatalogue, from: String, to: String, direction: String) -> bool:
	var answer: bool = super(map, from, to, direction)
	note([SHOWN, answer, direction, from, to])
	return answer

func sees_room(map: MapCatalogue, id: String) -> bool:
	var answer: bool = super(map, id)
	note([SEES, answer, "", id, ""])
	return answer

func note(ask: Array) -> void:
	asks[key_of(ask)] = ask

static func key_of(ask: Array) -> String:
	match int(ask[0]):
		UNKNOWN, HIDDEN:
			return "%d|%s|%s" % [ask[0], ask[3], ask[2]]
		SHOWN:
			return "%d|%s|%s|%s" % [SHOWN, ask[3], ask[4], ask[2]]
	return "%d|%s" % [SEES, ask[3]]

func peek() -> Array:
	var keys: Array = asks.keys()
	keys.sort()
	var out: Array = []
	for key: String in keys:
		out.append(asks[key])
	return out

func take() -> Array:
	var out: Array = peek()
	asks.clear()
	return out

static func same(known: WayKnowledge, map: MapCatalogue, kind: int, answer: bool, direction: String, id: String, to: String) -> bool:
	match kind:
		UNKNOWN:
			return known.way_unknown(map, id, direction) == answer
		HIDDEN:
			return known.vertical_way_hidden(map, id, direction) == answer
		SHOWN:
			return known.way_shown(map, id, to, direction) == answer
		SEES:
			return known.sees_room(map, id) == answer
	return false
