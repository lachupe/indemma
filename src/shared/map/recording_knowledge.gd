class_name RecordingKnowledge
extends WayKnowledge
const LapSpy_recording_knowledge = preload("res://tools/lap_spy.gd")

const UNKNOWN: int = 1
const SHOWN: int = 2
const SEES: int = 3
const HIDDEN: int = 4

var asks: Dictionary[String, Array] = {}

func way_unknown(map: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_recording_knowledge.lap("recording_knowledge:12")
	var answer: bool = super(map, id, direction)
	LapSpy_recording_knowledge.lap("recording_knowledge:13")
	note([UNKNOWN, answer, direction, id, ""])
	LapSpy_recording_knowledge.lap("recording_knowledge:14")
	return answer

func vertical_way_hidden(map: MapCatalogue, id: String, direction: String) -> bool:
	LapSpy_recording_knowledge.lap("recording_knowledge:17")
	var answer: bool = super(map, id, direction)
	LapSpy_recording_knowledge.lap("recording_knowledge:18")
	note([HIDDEN, answer, direction, id, ""])
	LapSpy_recording_knowledge.lap("recording_knowledge:19")
	return answer

func way_shown(map: MapCatalogue, from: String, to: String, direction: String) -> bool:
	LapSpy_recording_knowledge.lap("recording_knowledge:22")
	var answer: bool = super(map, from, to, direction)
	LapSpy_recording_knowledge.lap("recording_knowledge:23")
	note([SHOWN, answer, direction, from, to])
	LapSpy_recording_knowledge.lap("recording_knowledge:24")
	return answer

func sees_room(map: MapCatalogue, id: String) -> bool:
	LapSpy_recording_knowledge.lap("recording_knowledge:27")
	var answer: bool = super(map, id)
	LapSpy_recording_knowledge.lap("recording_knowledge:28")
	note([SEES, answer, "", id, ""])
	LapSpy_recording_knowledge.lap("recording_knowledge:29")
	return answer

func note(ask: Array) -> void:
	LapSpy_recording_knowledge.lap("recording_knowledge:32")
	asks[key_of(ask)] = ask

static func key_of(ask: Array) -> String:
	LapSpy_recording_knowledge.lap("recording_knowledge:35")
	match int(ask[0]):
		UNKNOWN, HIDDEN:
			LapSpy_recording_knowledge.lap("recording_knowledge:37")
			return "%d|%s|%s" % [ask[0], ask[3], ask[2]]
		SHOWN:
			LapSpy_recording_knowledge.lap("recording_knowledge:39")
			return "%d|%s|%s|%s" % [SHOWN, ask[3], ask[4], ask[2]]
	LapSpy_recording_knowledge.lap("recording_knowledge:40")
	return "%d|%s" % [SEES, ask[3]]

func peek() -> Array:
	LapSpy_recording_knowledge.lap("recording_knowledge:43")
	var keys: Array = asks.keys()
	LapSpy_recording_knowledge.lap("recording_knowledge:44")
	keys.sort()
	LapSpy_recording_knowledge.lap("recording_knowledge:45")
	var out: Array = []
	LapSpy_recording_knowledge.lap("recording_knowledge:46")
	for key: String in keys:
		LapSpy_recording_knowledge.lap("recording_knowledge:47")
		out.append(asks[key])
	LapSpy_recording_knowledge.lap("recording_knowledge:48")
	return out

func take() -> Array:
	LapSpy_recording_knowledge.lap("recording_knowledge:51")
	var out: Array = peek()
	LapSpy_recording_knowledge.lap("recording_knowledge:52")
	asks.clear()
	LapSpy_recording_knowledge.lap("recording_knowledge:53")
	return out

static func same(known: WayKnowledge, map: MapCatalogue, kind: int, answer: bool, direction: String, id: String, to: String) -> bool:
	LapSpy_recording_knowledge.lap("recording_knowledge:56")
	match kind:
		UNKNOWN:
			LapSpy_recording_knowledge.lap("recording_knowledge:58")
			return known.way_unknown(map, id, direction) == answer
		HIDDEN:
			LapSpy_recording_knowledge.lap("recording_knowledge:60")
			return known.vertical_way_hidden(map, id, direction) == answer
		SHOWN:
			LapSpy_recording_knowledge.lap("recording_knowledge:62")
			return known.way_shown(map, id, to, direction) == answer
		SEES:
			LapSpy_recording_knowledge.lap("recording_knowledge:64")
			return known.sees_room(map, id) == answer
	LapSpy_recording_knowledge.lap("recording_knowledge:65")
	return false
