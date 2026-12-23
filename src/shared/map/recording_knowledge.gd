class_name RecordingKnowledge
extends WayKnowledge

const UNKNOWN: int = 1
const SHOWN: int = 2
const SEES: int = 3

var asks: Dictionary[String, Array] = {}

func way_unknown(map: MapCatalogue, id: String, direction: String) -> bool:
	var answer: bool = super(map, id, direction)
	asks["%d|%s|%s" % [UNKNOWN, id, direction]] = [UNKNOWN, answer, direction, id, ""]
	return answer

func way_shown(map: MapCatalogue, from: String, to: String, direction: String) -> bool:
	var answer: bool = super(map, from, to, direction)
	asks["%d|%s|%s|%s" % [SHOWN, from, to, direction]] = [SHOWN, answer, direction, from, to]
	return answer

func sees_room(map: MapCatalogue, id: String) -> bool:
	var answer: bool = super(map, id)
	asks["%d|%s" % [SEES, id]] = [SEES, answer, "", id, ""]
	return answer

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
		SHOWN:
			return known.way_shown(map, id, to, direction) == answer
		SEES:
			return known.sees_room(map, id) == answer
	return false
