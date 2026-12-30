class_name SideRuns
extends RefCounted

static func side_pieces(catalogue: MapCatalogue, room_id: String, side: int, targets: Array, present: bool,
		facts: Dictionary = {}) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var others: Array = []
	var opens: Array[String] = []
	var back: String = Grid.SIDES[(side + 2) % 4]
	for other: Variant in (facts["beside"] as Array if not facts.is_empty() else layout.beside(room_id, side)):
		var key: String = str(other)
		others.append([key, RectIndex.overlap(layout, room_id, key, side)])
		if targets.has(key):
			opens.append(key)
		elif room_id in catalogue.known_outgoing(key, back):
			opens.append(key)
	var way: float = NAN
	if present:
		way = float((facts if not facts.is_empty() else KnownWays.side_facts(catalogue, room_id, catalogue.knowledge())[side])["along"])
	var pieces: Array[Dictionary] = plan_side(RoomSpots.side_span(layout.rect_of(room_id), side), others, opens, way, MapLayout.room_scale(layout, room_id))
	if catalogue.field(room_id, "terrain", "") == "CITY":
		return SideGaps.mark(pieces, SideGaps.runs(layout, room_id, side, catalogue.drawn))
	return pieces

static func plan_side(span: Vector2, others: Array, opens: Array[String], way: float, scale: float) -> Array[Dictionary]:
	var segments: Array[Dictionary] = RoomSpots.side_runs(span, others)
	var pieces: Array[Dictionary] = []
	var way_taken: bool = is_nan(way)
	for run: Dictionary in segments:
		var from: float = run["from"]
		var to: float = run["to"]
		var rooms: Array[String] = run["rooms"]
		var joined: bool = false
		var centre: float = NAN
		for entry: Array in others:
			if not opens.has(str(entry[0])) or not rooms.has(str(entry[0])):
				continue
			joined = true
			var shared: Vector2 = entry[1]
			var middle: float = (shared.x + shared.y) * 0.5
			if middle >= from - RoomSpots.ALONG_EPSILON and middle <= to + RoomSpots.ALONG_EPSILON:
				centre = middle
				break
		var holds_way: bool = not way_taken and way >= from - RoomSpots.ALONG_EPSILON and way <= to + RoomSpots.ALONG_EPSILON
		if is_nan(centre) and holds_way and not joined:
			centre = way
		if is_nan(centre):
			split_run(pieces, from, to, rooms, scale, joined)
			continue
		var wide: float = minf(to - from, scale)
		centre = clampf(centre, from + wide * 0.5, to - wide * 0.5)
		split_run(pieces, from, centre - wide * 0.5, rooms, scale, joined)
		pieces.append({"from": centre - wide * 0.5, "to": centre + wide * 0.5, "rooms": rooms, "way": holds_way,
			"open": joined, "closed": false})
		split_run(pieces, centre + wide * 0.5, to, rooms, scale, joined)
		way_taken = way_taken or holds_way
	return pieces

static func split_run(pieces: Array[Dictionary], from: float, to: float, rooms: Array[String], scale: float,
		closed: bool) -> void:
	if to - from <= RoomSpots.ALONG_EPSILON:
		return
	var count: int = maxi(1, ceili((to - from) / maxf(scale, 0.01) - RoomSpots.ALONG_EPSILON))
	var step: float = (to - from) / count
	for k: int in range(count):
		pieces.append({"from": from + step * k, "to": from + step * (k + 1) if k < count - 1 else to, "rooms": rooms,
			"way": false, "open": false, "closed": closed})
