class_name SpaceRulesFrames
extends SpaceRulesMap

# The first two space rules, moved out of SpaceRules (docs/current/architecture.md, "Split files"): the parts of the map no
# exit joins to the main world (special) and those left after cutting the long exits (displaced), the sibling
# patches merged into one place drawn in two pieces, the mazes, and the frames these settle into, which every later
# rule finds its places inside. It reads the map as SpaceRulesMap holds it, as its own members; SpaceRules extends
# it, and its SOURCES name this file, since the rules' results depend on it.


# --- Special and displaced: the parts of the map -------------------------------------------------

## Parts of the map joined by ways in the six directions either way, self-loops left out, and with
## `cut` only by ways shorter than CUT. Returns each room's part, the parts numbered largest first
## (ties by their lowest room), and each part's size in `sizes`.
func components(cut: bool, sizes: PackedInt32Array) -> PackedInt32Array:
	var count: int = _ids.size()
	var found: PackedInt32Array = []
	found.resize(count)
	found.fill(-1)
	var raw_sizes: PackedInt32Array = []
	var stack: PackedInt32Array = []
	var parts: int = 0
	for start: int in range(count):
		if found[start] >= 0:
			continue
		found[start] = parts
		var size: int = 1
		stack.append(start)
		while not stack.is_empty():
			var u: int = stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			for e: int in range(_out_start[u], _out_start[u + 1]):
				var v: int = _out_to[e]
				if _out_dir[e] > DOWN or v == u or found[v] >= 0 or (cut and _out_long[e]):
					continue
				found[v] = parts
				size += 1
				stack.append(v)
			for k: int in range(_in_start[u], _in_start[u + 1]):
				var e: int = _in_exit[k]
				var v: int = _out_from[e]
				if _out_dir[e] > DOWN or v == u or found[v] >= 0 or (cut and _out_long[e]):
					continue
				found[v] = parts
				size += 1
				stack.append(v)
		raw_sizes.append(size)
		parts += 1
	# Largest first; the parts were found in order of their lowest room already.
	var order: Array[int] = []
	for part: int in range(parts):
		order.append(part)
	order.sort_custom(func(a: int, b: int) -> bool:
		return raw_sizes[a] > raw_sizes[b] or (raw_sizes[a] == raw_sizes[b] and a < b))
	var rank: PackedInt32Array = []
	rank.resize(parts)
	sizes.resize(parts)
	for r: int in range(parts):
		rank[order[r]] = r
		sizes[r] = raw_sizes[order[r]]
	for i: int in range(count):
		found[i] = rank[found[i]]
	return found

## The special and displaced rules: the parts of the map no exit joins to the main world, the parts
## left after the cut, the walk that finds each patch's parent, and the merge of a place drawn in
## two pieces.
func find_frames() -> void:
	var full_sizes: PackedInt32Array = []
	var full: PackedInt32Array = components(false, full_sizes)
	var cut_sizes: PackedInt32Array = []
	var cut: PackedInt32Array = components(true, cut_sizes)
	var count: int = _ids.size()
	# The parts after the cut, joined by the ways the cut took.
	var joins: Array[Dictionary] = []
	for part: int in range(cut_sizes.size()):
		joins.append({})
	for e: int in range(_out_to.size()):
		var u: int = _out_from[e]
		var v: int = _out_to[e]
		if _out_dir[e] > DOWN or u == v or cut[u] == cut[v]:
			continue
		(joins[cut[u]] as Dictionary)[cut[v]] = true
		(joins[cut[v]] as Dictionary)[cut[u]] = true
	# The largest part after the cut in each part of the map is where its walk starts.
	var root_of_full: Dictionary[int, int] = {}
	for i: int in range(count):
		var here: int = full[i]
		if not root_of_full.has(here) or cut[i] < root_of_full[here]:
			root_of_full[here] = cut[i]
	var parent: Dictionary[int, int] = {}
	var walk := func(root: int) -> void:
		parent[root] = -1
		var queue: Array[int] = [root]
		var head: int = 0
		while head < queue.size():
			var u: int = queue[head]
			head += 1
			var next: Array = (joins[u] as Dictionary).keys()
			# Larger parts first: the part numbers already run largest first.
			next.sort()
			for v: Variant in next:
				if not parent.has(int(v)):
					parent[int(v)] = u
					queue.append(int(v))
	_world = root_of_full[0]
	walk.call(_world)
	var specials: Array[int] = []
	var full_keys: Array = root_of_full.keys()
	full_keys.sort()
	for part: Variant in full_keys:
		if int(part) == 0:
			continue
		var root: int = root_of_full[int(part)]
		specials.append(root)
		if not parent.has(root):
			walk.call(root)
	# A part no exit reaches that is drawn among the main world's rooms -- a lone room of a canyon, a
	# few rooms of the Old Forest's shifting paths -- is not a place drawn elsewhere but rooms whose
	# ways the map lacks: it stays in the world, drawn where it is.
	var in_world: Array[int] = []
	var kept_rooms: int = 0
	# Measured against the world as the cut left it, so that a part moved into it does not bring its
	# neighbours after it.
	var as_cut: PackedInt32Array = cut.duplicate()
	for part: Variant in full_keys:
		if int(part) == 0:
			continue
		var rooms: PackedInt32Array = []
		for i: int in range(count):
			if full[i] == int(part):
				rooms.append(i)
		var beside: int = 0
		for i: int in rooms:
			if beside_part(i, as_cut, _world):
				beside += 1
		if beside > settings.maze_beside * rooms.size():
			in_world.append(int(part))
			kept_rooms += rooms.size()
			dropped.append({"rule": "special", "rooms": rooms.size(), "name": _name[rooms[0]],
				"reason": "no exit joins it to the main world, but it stands among the world's rooms (%d of %s beside them): rooms whose ways the map lacks, drawn where they are" % [
					beside, counted(rooms.size(), "room")]})
			for i: int in rooms:
				cut[i] = _world
			specials.erase(root_of_full[int(part)])
	# Frames: the world, the special parts' roots, and every other part a patch.
	_frame = cut
	var present: Dictionary[int, bool] = {}
	for i: int in range(count):
		present[cut[i]] = true
	for part: int in range(cut_sizes.size()):
		if part == _world or not present.has(part):
			continue
		_frame_rule[part] = "special" if part in specials else "displaced"
		_frame_parent[part] = parent.get(part, -1)
	var patches: int = 0
	var patch_rooms: int = 0
	var singles: int = 0
	for part: int in _frame_rule:
		if _frame_rule[part] == "special":
			continue
		if cut_sizes[part] >= 2:
			patches += 1
			patch_rooms += cut_sizes[part]
		else:
			singles += 1
	var specials_count: int = full_sizes.size() - 1
	var specials_rooms: int = 0
	for part: int in range(1, full_sizes.size()):
		specials_rooms += full_sizes[part]
	census["special"] = {"components": specials_count, "rooms": specials_rooms, "kept_in_world": in_world.size(),
		"kept_rooms": kept_rooms}
	census["cut"] = {"measure": "|dx|+|dy|+|dz|", "cut": settings.space_cut, "patches": patches, "patch_rooms": patch_rooms,
		"single_rooms": singles, "world_rooms": cut_sizes[_world]}
	merge_split_places()

## One place drawn in two pieces: two patches of the same parent and the same area, joined to each
## other by SPLIT_LINKS ways or more and at least half as many as either has to the parent, are
## merged into one (the survey's "split place"). A patch joined that way to a patch nested in it is
## left alone, since that is what nesting is; so are two of different places, such as the Trollshaws
## caves and the Troll Warrens beside them.
## Whether a room stands beside a room of one part, on MMapper's grid.
func beside_part(i: int, parts: PackedInt32Array, part: int) -> bool:
	for side: int in range(4):
		var offset: Vector3i = Grid.OFFSETS[side]
		var cell := Vector3i(_x[i] + offset.x, _y[i] + offset.y, _z[i])
		if not _rooms.has_cell(cell):
			continue
		for other: Variant in _rooms.rooms_at(cell):
			if parts[_index[str(other)]] == part:
				return true
	return false

func merge_split_places() -> void:
	var links: Dictionary[Vector2i, int] = {}
	var to_parent: Dictionary[int, int] = {}
	for e: int in range(_out_to.size()):
		var a: int = _frame[_out_from[e]]
		var b: int = _frame[_out_to[e]]
		if a == b:
			continue
		links[Vector2i(mini(a, b), maxi(a, b))] = links.get(Vector2i(mini(a, b), maxi(a, b)), 0) + 1
		if _frame_parent.get(a, -2) == b:
			to_parent[a] = to_parent.get(a, 0) + 1
		if _frame_parent.get(b, -2) == a:
			to_parent[b] = to_parent.get(b, 0) + 1
	var areas: Dictionary[int, String] = {}
	for part: int in _frame_rule:
		areas[part] = ""
	var tally: Dictionary[int, Dictionary] = {}
	for i: int in range(_ids.size()):
		var part: int = _frame[i]
		if not _frame_rule.has(part) or _area[i].is_empty():
			continue
		if not tally.has(part):
			tally[part] = {}
		(tally[part] as Dictionary)[_area[i]] = int((tally[part] as Dictionary).get(_area[i], 0)) + 1
	for part: int in tally:
		areas[part] = most_common(tally[part])
	var union: Dictionary[int, int] = {}
	var find := func(part: int) -> int:
		var at: int = part
		while union.has(at) and union[at] != at:
			at = union[at]
		return at
	var merged: Array[Dictionary] = []
	var pairs: Array = links.keys()
	pairs.sort()
	for pair: Vector2i in pairs:
		var a: int = pair.x
		var b: int = pair.y
		if _frame_rule.get(a, "") != "displaced" or _frame_rule.get(b, "") != "displaced":
			continue
		if _frame_parent[a] != _frame_parent[b] or areas[a].is_empty() or areas[a] != areas[b]:
			continue
		var n: int = links[pair]
		if n < settings.space_split_links or (n * 2 < to_parent.get(a, 0) and n * 2 < to_parent.get(b, 0)):
			continue
		var ra: int = find.call(a)
		var rb: int = find.call(b)
		if ra == rb:
			continue
		# The larger part, which has the lower number, keeps its place.
		union[maxi(ra, rb)] = mini(ra, rb)
		union[mini(ra, rb)] = mini(ra, rb)
		merged.append({"parts": [a, b], "links": n, "to_parent": [to_parent.get(a, 0), to_parent.get(b, 0)],
			"area": areas[a]})
	var into: Dictionary[int, Array] = {}
	if not union.is_empty():
		_piece = _frame.duplicate()
		for i: int in range(_ids.size()):
			var part: int = _frame[i]
			if union.has(part):
				_frame[i] = find.call(part)
		for part: int in union.keys():
			var root: int = find.call(part)
			if root != part:
				_frame_rule.erase(part)
				_frame_parent.erase(part)
				if not into.has(root):
					into[root] = []
				(into[root] as Array).append(part)
		# A patch whose parent was merged away has the merged part for its parent.
		for part: int in _frame_parent:
			if _frame_parent[part] >= 0:
				_frame_parent[part] = find.call(_frame_parent[part])
	census["merged"] = merged
	census["merged_into"] = into

## The survey's maze flag, for each patch: its ways inside mostly skip the grid neighbour, or it
## has RANDOM or SPECIAL ways or maze words in its names. A maze is kept as a space only where it is
## drawn apart from its parent, as the Barrow-downs are, so that its long ways are displacement; a
## maze drawn among its parent's rooms is paths shifting in place, and its rooms go back to the
## parent, with any patch nested in it.
func find_mazes() -> void:
	var rooms_of: Dictionary[int, PackedInt32Array] = {}
	for i: int in range(_ids.size()):
		var part: int = _frame[i]
		if _frame_rule.get(part, "") != "displaced":
			continue
		if not rooms_of.has(part):
			rooms_of[part] = PackedInt32Array()
		rooms_of[part].append(i)
	var parts: Array = rooms_of.keys()
	parts.sort()
	var kept: int = 0
	var dissolved: int = 0
	for part: Variant in parts:
		var rooms: PackedInt32Array = rooms_of[int(part)]
		var inside: int = 0
		var astray: int = 0
		var odd: int = 0
		var mazy: int = 0
		for i: int in rooms:
			if _re["maze"].search(name_words(i)) != null:
				mazy += 1
			for e: int in range(_out_start[i], _out_start[i + 1]):
				if _out_dir[e] > SOUTH:
					continue
				if _out_flags[e] & F_ODD:
					odd += 1
				var j: int = _out_to[e]
				if _frame[j] != int(part):
					continue
				inside += 1
				var step: Vector3i = Grid.OFFSETS[_out_dir[e]]
				if _x[j] - _x[i] != step.x or _y[j] - _y[i] != step.y or _z[j] != _z[i]:
					astray += 1
		if not (inside >= settings.maze_inside and (astray >= settings.maze_astray * inside or (odd >= settings.maze_odd and odd >= settings.maze_odd_share * rooms.size()) or mazy >= settings.maze_names)):
			continue
		var parent: int = _frame_parent.get(int(part), _world)
		if parent < 0:
			parent = _world
		var beside: int = 0
		for i: int in rooms:
			var near: bool = false
			for side: int in range(4):
				var offset: Vector3i = Grid.OFFSETS[side]
				var cell := Vector3i(_x[i] + offset.x, _y[i] + offset.y, _z[i])
				if not _rooms.has_cell(cell):
					continue
				for other: Variant in _rooms.rooms_at(cell):
					if _frame[_index[str(other)]] == parent:
						near = true
			if near:
				beside += 1
		var reason: String = "%s inside, %d of them skipping the grid neighbour; %s RANDOM or SPECIAL; %s with maze words" % [
			counted(inside, "way"), astray, counted(odd, "way"), counted(mazy, "room")]
		if beside <= settings.maze_beside * rooms.size():
			kept += 1
			if not _frame_flags.has(int(part)):
				_frame_flags[int(part)] = []
			(_frame_flags[int(part)] as Array).append({"kind": "maze", "reason": reason +
				"; kept as a space: it is drawn apart from its parent (%d of %s beside it), so its long ways are displacement, and the ways inside it shift rather than lead elsewhere" % [
					beside, counted(rooms.size(), "room")]})
			continue
		# Drawn among its parent's rooms: shifting paths in place, not a place drawn elsewhere.
		dissolved += 1
		dropped.append({"rule": "displaced", "rooms": rooms.size(), "name": most_common_name(rooms),
			"reason": reason + "; it is drawn among its parent's rooms (%d of %s beside them), so its long ways shift in place: its rooms stay in the parent" % [
				beside, counted(rooms.size(), "room")]})
		for i: int in rooms:
			_frame[i] = parent
		for child: int in _frame_parent:
			if _frame_parent[child] == int(part):
				_frame_parent[child] = parent
		_frame_rule.erase(int(part))
		_frame_parent.erase(int(part))
	census["mazes"] = {"kept": kept, "dissolved": dissolved}

## One space for each frame the first two rules made, holding every room of it.
func settle_frames() -> void:
	var count: int = _ids.size()
	for i: int in range(count):
		var part: int = _frame[i]
		if not _frame_rooms.has(part):
			_frame_rooms[part] = PackedInt32Array()
		_frame_rooms[part].append(i)
	var parts: Array = _frame_rule.keys()
	parts.sort()
	for part: Variant in parts:
		var index: int = _spaces.size()
		_space_of_frame[int(part)] = index
		_spaces.append({"rule": _frame_rule[int(part)], "rules": [_frame_rule[int(part)]], "frame": int(part),
			"claimed": _frame_rooms[int(part)], "home": -2, "notes": [], "flags": (_frame_flags.get(int(part), []) as Array).duplicate()})
	for index: int in range(_spaces.size()):
		var part: int = _spaces[index]["frame"]
		var up: int = _frame_parent.get(part, -1)
		_spaces[index]["home"] = -1 if up == _world or up < 0 else _space_of_frame.get(up, -1)
		if _spaces[index]["rule"] == "special":
			_spaces[index]["home"] = -3
	_owner.resize(count)
	for i: int in range(count):
		_owner[i] = _space_of_frame.get(_frame[i], -1)
	var merged_into: Dictionary = census.get("merged_into", {})
	for part: Variant in merged_into:
		if _space_of_frame.has(int(part)):
			var record: Dictionary = _spaces[_space_of_frame[int(part)]]
			record["merged_parts"] = (merged_into[part] as Array).size() + 1
