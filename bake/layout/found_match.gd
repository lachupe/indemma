class_name FoundMatch
extends RefCounted

static func match_ids(finds: Dictionary, stored: Dictionary, reserved: Array = [], mint: Callable = Callable()) -> Dictionary:
	var spaces: Dictionary = stored.get("spaces", {})
	var olds: Array[String] = []
	for id: Variant in spaces:
		if str((spaces[id] as Dictionary).get("origin", "rule")) == "rule":
			olds.append(str(id))
	olds.sort()
	var news: Array[String] = []
	for id: Variant in finds:
		news.append(str(id))
	news.sort()
	var old_sets: Dictionary[String, Dictionary] = {}
	for id: String in olds:
		old_sets[id] = FoundLayer.member_set(spaces[id])
	var new_sets: Dictionary[String, Dictionary] = {}
	for id: String in news:
		new_sets[id] = FoundLayer.member_set(finds[id])
	var ids: Dictionary = {}
	var how: Dictionary = {}
	var used: Dictionary[String, String] = {}
	# 1. Exact: the same front way and family, through the stored spaces by their front ways.
	var by_front: Dictionary[String, Array] = {}
	for s: String in olds:
		var way: String = FoundLayer.front_way(spaces[s])
		if not way.is_empty():
			if not by_front.has(way):
				by_front[way] = []
			by_front[way].append(s)
	for n: String in news:
		var best: String = ""
		var best_share: float = -1.0
		for s: Variant in by_front.get(FoundLayer.front_way(finds[n]), []):
			if used.has(str(s)) or not same_family(finds[n], str(s), spaces[s]):
				continue
			var share: float = FoundLayer.jaccard(new_sets[n], old_sets[str(s)])
			if (share >= SpaceIds.KEEP_SHARE or FoundLayer.inside(old_sets[str(s)], new_sets[n]) >= FoundLayer.PART_SHARE) and share > best_share:
				best = str(s)
				best_share = share
		if not best.is_empty():
			ids[n] = best
			how[n] = "exact"
			used[best] = n
	# 2. Overlap: the pairs that share a member, through an index of the stored spaces by room.
	var holders: Dictionary[String, Array] = {}
	for s: String in olds:
		if used.has(s):
			continue
		for room: String in old_sets[s]:
			if not holders.has(room):
				holders[room] = []
			holders[room].append(s)
	var pairs: Array[Dictionary] = []
	for n: String in news:
		if ids.has(n):
			continue
		var met: Dictionary[String, bool] = {}
		for room: String in new_sets[n]:
			for s: Variant in holders.get(room, []):
				met[str(s)] = true
		for s: String in met:
			var shared: int = FoundLayer.overlap(new_sets[n], old_sets[s])
			var union: int = new_sets[n].size() + old_sets[s].size() - shared
			var share: float = float(shared) / float(maxi(union, 1))
			var same_front: bool = FoundLayer.front_way(finds[n]) != "" and FoundLayer.front_way(finds[n]) == FoundLayer.front_way(spaces[s])
			pairs.append({"n": n, "s": s, "shared": shared, "share": share, "front": same_front,
				"score": share + (FoundLayer.FRONT_BONUS if same_front else 0.0)})
	pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if not is_equal_approx(float(a["score"]), float(b["score"])):
			return float(a["score"]) > float(b["score"])
		if a["s"] != b["s"]:
			return str(a["s"]) < str(b["s"])
		return str(a["n"]) < str(b["n"]))
	for pair: Dictionary in pairs:
		var n: String = pair["n"]
		var s: String = pair["s"]
		if ids.has(n) or used.has(s):
			continue
		if float(pair["share"]) >= SpaceIds.KEEP_SHARE or (float(pair["share"]) >= FoundLayer.FRONT_SHARE and bool(pair["front"])):
			ids[n] = s
			how[n] = "overlap"
			used[s] = n
	# 3. Split and merge below SpaceIds.KEEP_SHARE, the largest overlap first.
	pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["shared"]) != int(b["shared"]):
			return int(a["shared"]) > int(b["shared"])
		if bool(a["front"]) != bool(b["front"]):
			return bool(a["front"])
		if a["s"] != b["s"]:
			return str(a["s"]) < str(b["s"])
		return str(a["n"]) < str(b["n"]))
	for pair: Dictionary in pairs:
		var n: String = pair["n"]
		var s: String = pair["s"]
		if ids.has(n) or used.has(s):
			continue
		var shared: float = float(pair["shared"])
		var in_old: float = shared / float(maxi(new_sets[n].size(), 1))
		var in_new: float = shared / float(maxi(old_sets[s].size(), 1))
		if (in_old >= FoundLayer.PART_SHARE and in_new >= FoundLayer.PART_LEAST) or (in_new >= FoundLayer.PART_SHARE and in_old >= FoundLayer.PART_LEAST):
			ids[n] = s
			how[n] = "split" if new_sets[n].size() < old_sets[s].size() else "merge"
			used[s] = n
	# 4. New, on ids nothing has used.
	var taken: Dictionary[String, bool] = {}
	for id: Variant in spaces:
		taken[str(id)] = true
	for id: Variant in stored.get("retired", []):
		taken[str(id)] = true
	for id: Variant in reserved:
		taken[str(id)] = true
	var from: Dictionary = {}
	for n: String in news:
		if ids.has(n):
			continue
		# A found file of schema 4 (FEAT.83) mints a new space's id from its name (SpaceIds.mint(), the caller's `mint`).
		var id: String = str(mint.call(n, taken)) if mint.is_valid() else FoundLayer.fresh_id(n, taken)
		taken[id] = true
		ids[n] = id
		how[n] = "new"
		# A part of a stored space that kept its id elsewhere: where it came from, for the review.
		var best: String = FoundLayer.most_shared(new_sets[n], old_sets, used.keys())
		if not best.is_empty():
			from[id] = best
	# 5. Gone, and where most of each one's rooms went.
	var gone: Array = []
	var into: Dictionary = {}
	var final_sets: Dictionary[String, Dictionary] = {}
	for n: String in news:
		final_sets[str(ids[n])] = new_sets[n]
	for s: String in olds:
		if used.has(s):
			continue
		gone.append(s)
		var best: String = FoundLayer.most_shared(old_sets[s], final_sets, final_sets.keys())
		if not best.is_empty():
			into[s] = best
	var parents: Dictionary = {}
	var families: Dictionary = {}
	for n: String in news:
		var parent: String = str((finds[n] as Dictionary).get("parent", ""))
		parents[ids[n]] = str(ids.get(parent, parent)) if not parent.is_empty() else ""
		if how[n] != "new":
			families[ids[n]] = FoundFamily.refine(stored_family(spaces[ids[n]]), str((finds[n] as Dictionary).get("family_read", "")))
	return {"ids": ids, "how": how, "gone": gone, "into": into, "from": from, "parents": parents, "families": families}

static func same_family(find: Dictionary, id: String, space: Dictionary) -> bool:
	if not find.has("family"):
		return true
	var said: String = str(find.get("family_read", ""))
	return FoundFamily.refine(str(find["family"]), said) == FoundFamily.refine(stored_family(space), said)

static func placed_was(layout: MapLayout, record: Dictionary) -> Dictionary:
	var front_room: String = SpaceEntries.front_room(record)
	var cell: Vector3i = layout.cell_of(front_room)
	var low: Vector3i = (record.get("box", {}) as Dictionary).get("low", Vector3i.ZERO)
	var high: Vector3i = (record.get("box", {}) as Dictionary).get("high", Vector3i.ZERO)
	var was: Dictionary = {"front": [cell.x, cell.y, cell.z], "rooms": (record.get("members", []) as Array).size(),
		"box": [[low.x, low.y, low.z], [high.x, high.y, high.z]]}
	if SpaceEntries.front_stair(record).is_empty():
		was["side"] = SpaceEntries.front_side(record)
	else:
		was["way"] = SpaceEntries.front_stair(record)
	return was

static func stored_family(stored: Dictionary) -> String:
	return str(stored.get("family", ""))

static func placements(layout: MapLayout, portable: Callable) -> Dictionary:
	var answers: Dictionary = {}
	for id: StringName in layout.fit_answers:
		var fit: Array = layout.fit_answers[id]["fit"]
		var placed: Dictionary = {"by": "fit", "fit": fit.duplicate(), "was": FoundMatch.placed_was(layout, layout.space(id))}
		if fit.size() == 4:
			placed["scale"] = snappedf(float(layout.fit_answers[id]["scale"]), 0.001)
		answers[str(portable.call(str(id)))] = placed
	return answers

static func placed_holds(layout: MapLayout, record: Dictionary, placed: Dictionary) -> bool:
	return OverlayIO.same(placed.get("was"), FoundMatch.placed_was(layout, record))
