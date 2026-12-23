class_name FlippedKnowledge
extends WayKnowledge

var flipped_kind: int = 0
var flipped_id: String = ""
var flipped_direction: String = ""
var flipped_to: String = ""
var flipped_answer: bool = false

static func of(ask: Array) -> FlippedKnowledge:
	var made := FlippedKnowledge.new()
	made.flipped_kind = int(ask[0])
	made.flipped_answer = not bool(ask[1])
	made.flipped_direction = str(ask[2])
	made.flipped_id = str(ask[3])
	made.flipped_to = str(ask[4])
	return made

func way_unknown(map: MapCatalogue, id: String, direction: String) -> bool:
	if flipped_kind == RecordingKnowledge.UNKNOWN and id == flipped_id and direction == flipped_direction:
		return flipped_answer
	return super(map, id, direction)

func way_shown(map: MapCatalogue, from: String, to: String, direction: String) -> bool:
	if flipped_kind == RecordingKnowledge.SHOWN and from == flipped_id and to == flipped_to and direction == flipped_direction:
		return flipped_answer
	return super(map, from, to, direction)

func sees_room(map: MapCatalogue, id: String) -> bool:
	if flipped_kind == RecordingKnowledge.SEES and id == flipped_id:
		return flipped_answer
	return super(map, id)
