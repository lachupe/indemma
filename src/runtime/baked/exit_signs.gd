class_name ExitSigns
extends RefCounted

static func per_target(catalogue: MapCatalogue, id: String, direction: String, key: String, target: String) -> bool:
	return TypedRead.flag(TypedRead.dict_of(BakedRooms.exit_value(catalogue, id, direction, key)), target)

static func targets(catalogue: MapCatalogue, id: String, direction: String) -> Array[String]:
	var out: Array[String] = []
	for target: Variant in TypedRead.arr_of(BakedRooms.exit_value(catalogue, id, direction, "targets")):
		out.append(str(target))
	return out

static func shown_one_way(catalogue: MapCatalogue, id: String, direction: String, target: String) -> bool:
	if per_target(catalogue, id, direction, "back_unmapped", target):
		return false
	if not DiscoveryPolicy.of(catalogue).enabled:
		return per_target(catalogue, id, direction, "one_way", target)
	return catalogue.mapped(target) and not id in catalogue.known_targets(target, BakedRooms.opposite(direction))

static func says_one_way(catalogue: MapCatalogue, id: String, direction: String, target: String, as_known: bool = true) -> bool:
	if not as_known:
		return per_target(catalogue, id, direction, "said", target)
	return shown_one_way(catalogue, id, direction, target) and not TypedRead.flag_of(BakedRooms.exit_value(catalogue, id, direction, "shifting")) \
		and not BakedRooms.flag(catalogue, id, "maze")

static func signs_known(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return DiscoveryPolicy.of(catalogue).signs_shown(id, direction)

static func warning(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if DiscoveryPolicy.of(catalogue).secret_unknown(catalogue, id, direction):
		return ""
	for target: String in targets(catalogue, id, direction):
		if BakedRooms.deathtrap(catalogue, target) and (catalogue.mapped(target) or DiscoveryPolicy.of(catalogue).deathtrap_warned(id)):
			return "DEATH"
	var taken: String = BakedRooms.target(catalogue, id, direction)
	if not taken.is_empty() and says_one_way(catalogue, id, direction, taken):
		return "ONE WAY"
	if taken.is_empty() and BakedRooms.visible(catalogue, id, direction):
		return "NOT MAPPED"
	var side: int = BakedRooms.SIDES.find(direction)
	if side >= 0 and targets(catalogue, id, direction).is_empty():
		var back: String = BakedRooms.opposite(direction)
		for neighbor: String in catalogue.layout.beside(id, side):
			if catalogue.mapped(neighbor) and id in catalogue.known_targets(neighbor, back) \
					and says_one_way(catalogue, neighbor, back, id, false) and not BakedRooms.flag(catalogue, id, "maze"):
				return "NO RETURN"
	return ""

static func flag_words(catalogue: MapCatalogue, id: String, direction: String) -> PackedStringArray:
	if DiscoveryPolicy.of(catalogue).secret_unknown(catalogue, id, direction):
		return PackedStringArray()
	var words := PackedStringArray(TypedRead.arr_of(BakedRooms.exit_value(catalogue, id, direction, "flag_words")))
	var all: Array[String] = targets(catalogue, id, direction)
	if all.is_empty():
		if BakedRooms.visible(catalogue, id, direction) and not "unmapped" in words:
			words.append("unmapped")
		return words
	var known: Array[String] = all.filter(func(target: String) -> bool: return catalogue.mapped(target))
	for target: String in known:
		if BakedRooms.deathtrap(catalogue, target):
			words.append("deathtrap")
			break
	var taken: String = BakedRooms.target(catalogue, id, direction)
	if not taken.is_empty() and catalogue.mapped(taken) and not BakedRooms.deathtrap(catalogue, taken):
		if says_one_way(catalogue, id, direction, taken):
			words.append("oneway")
		if TypedRead.flag_of(BakedRooms.exit_value(catalogue, id, direction, "into_noride")):
			words.append("noride")
	if known.size() > 1:
		words.append("%d rooms" % known.size())
	return words
