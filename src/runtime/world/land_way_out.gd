class_name LandWayOut
extends RefCounted

static func way_out(catalogue: MapCatalogue, id: String, most: int = 4000) -> String:
	var seen: Dictionary[String, bool] = {id: true}
	var queue: Array[String] = [id]
	var head: int = 0
	while head < queue.size() and head < most:
		var at: String = queue[head]
		head += 1
		if catalogue.layout.frame_of(at) == MapLayout.WORLD and catalogue.layout.storey_of(at) >= 0:
			return at
		for direction: String in catalogue.exits_of(at):
			for target: String in catalogue.known_targets(at, direction):
				if not seen.has(target) and catalogue.room_table.has(target):
					seen[target] = true
					queue.append(target)
	return ""
