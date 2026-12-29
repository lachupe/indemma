class_name FlippedKnowledge
extends RecordingKnowledge

var flipped: Dictionary[String, bool] = {}

static func of(ask: Array) -> FlippedKnowledge:
	return of_all([ask])

static func of_all(flips: Array) -> FlippedKnowledge:
	var made := FlippedKnowledge.new()
	for ask: Array in flips:
		made.flipped[RecordingKnowledge.key_of(ask)] = true
	return made

func answered(ask: Array, answer: bool) -> bool:
	return not answer if flipped.has(RecordingKnowledge.key_of(ask)) else answer

func way_unknown(map: MapCatalogue, id: String, direction: String) -> bool:
	var answer: bool = super(map, id, direction)
	return answered([UNKNOWN, answer, direction, id, ""], answer)

func vertical_way_hidden(map: MapCatalogue, id: String, direction: String) -> bool:
	var answer: bool = super(map, id, direction)
	return answered([HIDDEN, answer, direction, id, ""], answer)

func way_shown(map: MapCatalogue, from: String, to: String, direction: String) -> bool:
	var answer: bool = super(map, from, to, direction)
	return answered([SHOWN, answer, direction, from, to], answer)

func sees_room(map: MapCatalogue, id: String) -> bool:
	var answer: bool = super(map, id)
	return answered([SEES, answer, "", id, ""], answer)
