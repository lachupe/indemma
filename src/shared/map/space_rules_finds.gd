class_name SpaceRulesFinds
extends SpaceRulesFrames

# The space rules that find candidates inside the frames, moved out of SpaceRules (docs/current/architecture.md, "Split files"): the towers, keeps, houses and caves, then the perches, the compact places and the places behind doors. Each
# returns its claims; SpaceRules settles them into spaces, in the order its run() calls the rules. It reads the map
# as SpaceRulesMap holds it, as its own members; SpaceRules extends it, and its SOURCES name this file, since the
# rules' results depend on it.

const ENCLOSED_TERRAIN: Array[String] = ["INDOORS", "TUNNEL", "CAVERN", "UNDERWATER"]
## The most rooms of a perch over or under its foot. One: a group of two or three reached by one
## way up or down is as often the ground under a lone room as a perch over it, and every perch on the
## map is a single room.
const PERCH_ROOMS: int = 1

# --- Towers, keeps, houses and caves -------------------------------------------------------------

## The tower rule's candidates, each {"rule", "frame", "rooms", ...}.
func find_towers() -> Array[Dictionary]:
	var count: int = _ids.size()
	# The ways up and down within one frame, both ways, each with its rise.
	var level: Dictionary[int, int] = {}
	var found: Array[Dictionary] = []
	var seen: PackedByteArray = []
	seen.resize(count)
	var groups: int = 0
	var rejected: Dictionary[String, int] = {}
	for start: int in range(count):
		if seen[start] or not has_vertical(start):
			continue
		level.clear()
		level[start] = 0
		seen[start] = 1
		var queue: PackedInt32Array = [start]
		var head: int = 0
		var conflicts: int = 0
		while head < queue.size():
			var u: int = queue[head]
			head += 1
			for step: Vector2i in vertical_steps(u):
				var v: int = step.x
				if not level.has(v):
					level[v] = level[u] + step.y
					seen[v] = 1
					queue.append(v)
				elif level[v] != level[u] + step.y:
					conflicts += 1
		groups += 1
		var per: Dictionary[int, int] = {}
		for room: int in level:
			per[level[room]] = per.get(level[room], 0) + 1
		var lowest: int = 1 << 30
		var highest: int = -(1 << 30)
		var widest: int = 0
		for at: int in per:
			lowest = mini(lowest, at)
			highest = maxi(highest, at)
			widest = maxi(widest, per[at])
		var storeys: int = highest - lowest + 1
		if storeys < settings.tower_storeys or widest > settings.tower_per_storey:
			continue
		var stack: PackedInt32Array = []
		for room: int in level:
			stack.append(room)
		stack.sort()
		var enclosed: int = 0
		var open: int = 0
		var flagged: PackedStringArray = []
		var named: PackedStringArray = []
		var trees: int = 0
		var cliffs: int = 0
		for room: int in stack:
			var over: int = sky(room)
			if over == SKY_OPEN:
				open += 1
			else:
				enclosed += 1
			if (_rooms[_ids[room]]["fields"].get("loadflag", []) as Array).has("TOWER"):
				flagged.append(_ids[room])
			var words: String = name_words(room)
			if _re["tower"].search(words) != null:
				named.append(_ids[room])
			if _re["tree"].search(words) != null:
				trees += 1
			if _re["cliff"].search(words) != null:
				cliffs += 1
		var reason: String = ""
		if enclosed == 0 and named.size() < 2:
			reason = "no roofed or rock room: an open climb"
		elif flagged.is_empty() and named.is_empty():
			reason = "no tower hint"
		elif open * 2 > stack.size() and (trees > 0 or cliffs > 0):
			reason = "mostly open sky with tree or cliff names: a climb, not a building"
		elif enclosed == 0 and trees > 0:
			reason = "an open climb with tree names"
		if not reason.is_empty():
			rejected[reason] = rejected.get(reason, 0) + 1
			continue
		# The enclosed rooms joined along the ground to the storeys, within the frame.
		var frame: int = _frame[stack[0]]
		var grown: Dictionary[int, bool] = {}
		for room: int in stack:
			grown[room] = true
		var cap: int = maxi(settings.tower_grow_least, settings.tower_grow_per * stack.size())
		var walk: PackedInt32Array = stack.duplicate()
		var overflow: bool = false
		while not walk.is_empty() and not overflow:
			var u: int = walk[walk.size() - 1]
			walk.remove_at(walk.size() - 1)
			for e: int in range(_out_start[u], _out_start[u + 1]):
				var t: int = _out_to[e]
				if _out_dir[e] > SOUTH or grown.has(t) or _frame[t] != frame or sky(t) == SKY_OPEN:
					continue
				grown[t] = true
				walk.append(t)
			if grown.size() > cap:
				overflow = true
		var note: String = ""
		# Storeys inside a larger delving -- a guardroom with a watch post over it, halfway along a
		# tunnel under the mountain -- are that delving's: split off, the tunnel on either side of
		# them was two places with a wall between. The cave or compact rule takes them with the rest.
		if overflow:
			var rock: int = 0
			for room: int in grown:
				if sky(room) == SKY_ROCK:
					rock += 1
			if rock * 2 >= grown.size():
				rejected["storeys inside a larger delving: left to it"] = rejected.get("storeys inside a larger delving: left to it", 0) + 1
				continue
		if overflow:
			grown.clear()
			for room: int in stack:
				grown[room] = true
				for e: int in range(_out_start[room], _out_start[room + 1]):
					var t: int = _out_to[e]
					if _out_dir[e] <= SOUTH and _frame[t] == frame and sky(t) != SKY_OPEN:
						grown[t] = true
			note = "only the storeys' own neighbours: the enclosed rooms round it run on past %d" % cap
		var rooms: PackedInt32Array = []
		for room: int in grown:
			rooms.append(room)
		rooms.sort()
		found.append({"rule": "tower", "frame": frame, "rooms": rooms, "storeys": storeys, "widest": widest,
			"conflicts": conflicts / 2, "hint": {"TOWER flag": flagged.slice(0, 6), "name": named.slice(0, 6)}, "note": note})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["storeys"]) > int(b["storeys"]) or (int(a["storeys"]) == int(b["storeys"])
			and (a["rooms"] as PackedInt32Array)[0] < (b["rooms"] as PackedInt32Array)[0]))
	census["towers"] = {"vertical_groups": groups, "found": found.size(), "rejected": rejected}
	return found

func has_vertical(i: int) -> bool:
	for e: int in range(_out_start[i], _out_start[i + 1]):
		if (_out_dir[e] == UP or _out_dir[e] == DOWN) and _out_to[e] != i and _frame[_out_to[e]] == _frame[i]:
			return true
	for k: int in range(_in_start[i], _in_start[i + 1]):
		var e: int = _in_exit[k]
		if (_out_dir[e] == UP or _out_dir[e] == DOWN) and _out_from[e] != i and _frame[_out_from[e]] == _frame[i]:
			return true
	return false

## The rooms a room's ways up and down reach within its frame, either way, each with its rise.
func vertical_steps(i: int) -> Array[Vector2i]:
	var steps: Array[Vector2i] = []
	for e: int in range(_out_start[i], _out_start[i + 1]):
		var d: int = _out_dir[e]
		var t: int = _out_to[e]
		if (d == UP or d == DOWN) and t != i and _frame[t] == _frame[i]:
			steps.append(Vector2i(t, 1 if d == UP else -1))
	for k: int in range(_in_start[i], _in_start[i + 1]):
		var e: int = _in_exit[k]
		var d: int = _out_dir[e]
		var s: int = _out_from[e]
		if (d == UP or d == DOWN) and s != i and _frame[s] == _frame[i]:
			steps.append(Vector2i(s, -1 if d == UP else 1))
	return steps

## The keep and house rules' candidates: roofed groups joined by exits within one frame, as
## MapBuildings groups them.
func find_keeps_and_houses() -> Array[Dictionary]:
	var count: int = _ids.size()
	var building: PackedInt32Array = []
	building.resize(count)
	building.fill(-1)
	var houses: Array[Dictionary] = []
	var keeps: Array[Dictionary] = []
	var groups: int = 0
	var buildings_found: int = 0
	var big: int = 0
	for start: int in range(count):
		if building[start] >= 0 or not encloses(start):
			continue
		var frame: int = _frame[start]
		var rooms: PackedInt32Array = []
		var queue: PackedInt32Array = [start]
		var seen: Dictionary[int, bool] = {start: true}
		var street: bool = false
		# Whether a way out to the open sky leads to the cell beside the room on its own level: the
		# building stands by its street. A room drawn away from it -- a storey down beside the path, a
		# few cells off -- showed the path only a wall with a door in it.
		var beside_street: bool = false
		var head: int = 0
		while head < queue.size():
			var u: int = queue[head]
			head += 1
			rooms.append(u)
			for e: int in range(_out_start[u], _out_start[u + 1]):
				var t: int = _out_to[e]
				if encloses(t) and _frame[t] == frame:
					if not seen.has(t):
						seen[t] = true
						queue.append(t)
					continue
				if sky(t) == SKY_OPEN:
					street = true
					if _out_dir[e] <= SOUTH and _z[t] == _z[u] and absi(_x[t] - _x[u]) + absi(_y[t] - _y[u]) == 1:
						beside_street = true
				seen[t] = true
		rooms.sort()
		for room: int in rooms:
			building[room] = groups
		groups += 1
		var inner: int = inner_ways(rooms)
		if rooms.size() > settings.house_max_rooms:
			big += 1
			if rooms.size() >= settings.keep_least and rooms.size() <= settings.keep_most and inner > 0:
				keeps.append({"rule": "keep", "frame": frame, "rooms": rooms, "inner": inner, "street": street})
			continue
		if not street:
			continue
		buildings_found += 1
		var roofs: PackedInt32Array = dead_ends(rooms, SKY_OPEN, UP, settings.house_roofs)
		var cellars: PackedInt32Array = dead_ends(rooms, SKY_ROCK, DOWN, settings.house_cellars)
		# One room alone is a house of its own only where it is drawn away from its street: beside it,
		# it is drawn where it stands already.
		if rooms.size() < 2 and inner == 0 and roofs.is_empty() and cellars.is_empty() and beside_street:
			continue
		var all: Dictionary[int, bool] = {}
		for room: int in rooms:
			all[room] = true
		for room: int in roofs:
			all[room] = true
		for room: int in cellars:
			all[room] = true
		var members: PackedInt32Array = []
		for room: int in all:
			members.append(room)
		members.sort()
		houses.append({"rule": "house", "frame": frame, "rooms": members, "core": rooms.size(), "inner": inner,
			"roofs": roofs.size(), "cellars": cellars.size()})
	census["buildings"] = {"roofed_groups": groups, "buildings": buildings_found, "houses": houses.size(),
		"over_eight": big, "keeps": keeps.size()}
	var found: Array[Dictionary] = []
	found.append_array(keeps)
	found.append_array(houses)
	return found

## How many ways up or down join rooms of a group to each other.
func inner_ways(rooms: PackedInt32Array) -> int:
	var own: Dictionary[int, bool] = {}
	for room: int in rooms:
		own[room] = true
	var ways: int = 0
	for room: int in rooms:
		for e: int in range(_out_start[room], _out_start[room + 1]):
			if (_out_dir[e] == UP or _out_dir[e] == DOWN) and own.has(_out_to[e]) and _out_to[e] != room:
				ways += 1
	return ways

## The rooms of one sky a group reaches only by its ways in one direction, which lead nowhere but
## back into the group or to each other, and which nobody else leads into: a roof over a house, a
## rock cellar under it. At most `limit` of them to a pocket.
func dead_ends(rooms: PackedInt32Array, want: int, direction: int, limit: int) -> PackedInt32Array:
	var own: Dictionary[int, bool] = {}
	for room: int in rooms:
		own[room] = true
	var frame: int = _frame[rooms[0]]
	var extra: Dictionary[int, bool] = {}
	for a: int in rooms:
		for e: int in range(_out_start[a], _out_start[a + 1]):
			var b: int = _out_to[e]
			if _out_dir[e] != direction or own.has(b) or sky(b) != want or _frame[b] != frame:
				continue
			var pocket: Dictionary[int, bool] = {b: true}
			var queue: PackedInt32Array = [b]
			var fits: bool = true
			while not queue.is_empty() and fits:
				var u: int = queue[queue.size() - 1]
				queue.remove_at(queue.size() - 1)
				for f: int in range(_out_start[u], _out_start[u + 1]):
					var t: int = _out_to[f]
					if own.has(t) or pocket.has(t):
						continue
					if sky(t) == want and _frame[t] == frame:
						pocket[t] = true
						queue.append(t)
						if pocket.size() > limit:
							fits = false
							break
					else:
						fits = false
						break
				for k: int in range(_in_start[u], _in_start[u + 1]):
					var source: int = _out_from[_in_exit[k]]
					if not own.has(source) and not pocket.has(source):
						fits = false
						break
			if fits:
				for room: int in pocket:
					extra[room] = true
	var result: PackedInt32Array = []
	for room: int in extra:
		result.append(room)
	result.sort()
	return result

## The cave rule's candidates: rooms under rock joined to each other either way within one frame,
## none of them a house's, with one to CAVE_OPENINGS openings to the open sky.
func find_caves(in_house: PackedByteArray) -> Array[Dictionary]:
	var count: int = _ids.size()
	var seen: PackedByteArray = []
	seen.resize(count)
	var found: Array[Dictionary] = []
	var small: Dictionary[String, int] = {}
	for start: int in range(count):
		if seen[start] or in_house[start] or sky(start) != SKY_ROCK:
			continue
		var frame: int = _frame[start]
		var rooms: PackedInt32Array = [start]
		seen[start] = 1
		var stack: PackedInt32Array = [start]
		while not stack.is_empty():
			var u: int = stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			for e: int in range(_out_start[u], _out_start[u + 1]):
				var t: int = _out_to[e]
				if not seen[t] and not in_house[t] and _frame[t] == frame and delving(t):
					seen[t] = 1
					rooms.append(t)
					stack.append(t)
			for k: int in range(_in_start[u], _in_start[u + 1]):
				var s: int = _out_from[_in_exit[k]]
				if not seen[s] and not in_house[s] and _frame[s] == frame and delving(s):
					seen[s] = 1
					rooms.append(s)
					stack.append(s)
		rooms.sort()
		var own: Dictionary[int, bool] = {}
		for room: int in rooms:
			own[room] = true
		var openings: Dictionary[int, bool] = {}
		var city: Dictionary[int, bool] = {}
		for u: int in rooms:
			for e: int in range(_out_start[u], _out_start[u + 1]):
				var t: int = _out_to[e]
				if own.has(t):
					continue
				if sky(t) == SKY_OPEN and not sunless_under_rock(t):
					openings[u] = true
				if _terrain[t] in TOWN_TERRAIN and sky(t) != SKY_ROCK:
					city[t] = true
			for k: int in range(_in_start[u], _in_start[u + 1]):
				var s: int = _out_from[_in_exit[k]]
				if not own.has(s) and sky(s) == SKY_OPEN and not sunless_under_rock(s):
					openings[u] = true
		# One room under rock is a cave of its own where it is a dead end: one way out, to one room of
		# the open sky. A tunnel room with open ground on two sides is a way through the rock.
		if rooms.size() < 2:
			var outside: Dictionary[int, bool] = {}
			for e: int in range(_out_start[start], _out_start[start + 1]):
				if _out_to[e] != start:
					outside[_out_to[e]] = true
			for k: int in range(_in_start[start], _in_start[start + 1]):
				if _out_from[_in_exit[k]] != start:
					outside[_out_from[_in_exit[k]]] = true
			if openings.size() != 1 or outside.size() != 1:
				small["one room, not a dead end"] = small.get("one room, not a dead end", 0) + 1
				continue
		if openings.is_empty():
			small["no opening to open sky"] = small.get("no opening to open sky", 0) + 1
			continue
		if openings.size() > settings.cave_openings:
			small["more than %d openings" % settings.cave_openings] = small.get("more than %d openings" % settings.cave_openings, 0) + 1
			continue
		var city_rooms: int = 0
		for room: int in rooms:
			if _terrain[room] == "CITY":
				city_rooms += 1
		var city_links: int = 0
		for room: int in city:
			if _terrain[room] == "CITY":
				city_links += 1
		# The halls of a city cut into the rock -- the Blue Mountains' dwarves' -- are that city's, not a
		# cave of their own: a cave portal would stand in the middle of its streets.
		if city_rooms >= settings.cave_city_share * rooms.size() or city_links >= settings.cave_city_links:
			small["part of a city"] = small.get("part of a city", 0) + 1
			dropped.append({"rule": "cave", "rooms": rooms.size(), "name": most_common_name(rooms),
				"reason": "CITY terrain in %d of %s, and it opens onto %s: the halls of a city cut into the rock, left with the city" % [
					city_rooms, counted(rooms.size(), "room"), counted(city_links, "city room")]})
			continue
		found.append({"rule": "cave", "frame": frame, "rooms": rooms, "openings": openings.size(),
			"city_links": city.size(), "city_rooms": city_rooms, "city_ways": city_links})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var size_a: int = (a["rooms"] as PackedInt32Array).size()
		var size_b: int = (b["rooms"] as PackedInt32Array).size()
		return size_a > size_b or (size_a == size_b and (a["rooms"] as PackedInt32Array)[0] < (b["rooms"] as PackedInt32Array)[0]))
	census["caves"] = {"found": found.size(), "left_out": small}
	return found

## Whether a room belongs to the delving it opens onto: under rock, or a roofed pocket whose ways out
## all lead under rock (sealed_by_rock()) -- a pen, a cellar, a crypt at the end of a tunnel, which
## keeps its roof for the light but is the caves' as a place.
func delving(i: int) -> bool:
	var kind: int = sky(i)
	return kind == SKY_ROCK or (kind == SKY_ROOFED and sealed_by_rock(i))

# --- Perches, compact places and places behind doors ---------------------------------------------

## The compact places left in the world: its rooms built or dug (compact()) joined to each other by
## ways shorter than CUT, COMPACT_LEAST or more of them, the rooms of the spaces already found among
## them counted, and at least half that many the world still holds: a few rooms left between caves
## and houses already found are no place of their own. Largest first.
func find_compact() -> Array[Dictionary]:
	var count: int = _ids.size()
	var seen: PackedByteArray = []
	seen.resize(count)
	var found: Array[Dictionary] = []
	var smaller: int = 0
	for start: int in range(count):
		if seen[start] or _frame[start] != _world or not compact(start):
			continue
		var rooms: PackedInt32Array = [start]
		seen[start] = 1
		var stack: PackedInt32Array = [start]
		while not stack.is_empty():
			var u: int = stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			for e: int in range(_out_start[u], _out_start[u + 1]):
				var t: int = _out_to[e]
				if not seen[t] and not _out_long[e] and _frame[t] == _world and compact(t):
					seen[t] = 1
					rooms.append(t)
					stack.append(t)
			for k: int in range(_in_start[u], _in_start[u + 1]):
				var e: int = _in_exit[k]
				var s: int = _out_from[e]
				if not seen[s] and not _out_long[e] and _frame[s] == _world and compact(s):
					seen[s] = 1
					rooms.append(s)
					stack.append(s)
		var free: int = 0
		var terrain: Dictionary[String, int] = {}
		for room: int in rooms:
			if _owner[room] < 0:
				free += 1
			terrain[_terrain[room]] = terrain.get(_terrain[room], 0) + 1
		if rooms.size() < settings.compact_least or free < settings.compact_free:
			smaller += 1
			continue
		rooms.sort()
		found.append({"rule": "compact", "frame": _world, "rooms": rooms, "free": free, "terrain": terrain})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var size_a: int = (a["rooms"] as PackedInt32Array).size()
		var size_b: int = (b["rooms"] as PackedInt32Array).size()
		return size_a > size_b or (size_a == size_b and (a["rooms"] as PackedInt32Array)[0] < (b["rooms"] as PackedInt32Array)[0]))
	census["compact"] = {"found": found.size(), "smaller": smaller}
	return found

## The perches of the world: a group of at most PERCH_ROOMS rooms of open sky on a storey other than
## its foot's, joined to each other along the ground and to the rest of the world only by ways up or
## down to one room of open sky, the foot, which nothing has claimed and which has a way across to a
## room of the world beside it -- the anchor the two are entered from. The claim is the group and its
## foot.
func find_perches() -> Array[Dictionary]:
	var count: int = _ids.size()
	var seen: PackedByteArray = []
	seen.resize(count)
	var found: Array[Dictionary] = []
	for start: int in range(count):
		if seen[start] or _frame[start] != _world or _owner[start] >= 0 or sky(start) != SKY_OPEN:
			continue
		var group: PackedInt32Array = [start]
		seen[start] = 1
		var head: int = 0
		var fits: bool = true
		while head < group.size() and fits:
			var u: int = group[head]
			head += 1
			for e: int in range(_out_start[u], _out_start[u + 1]):
				var t: int = _out_to[e]
				if _out_dir[e] <= SOUTH and _z[t] == _z[u] and not seen[t]:
					if _frame[t] != _world or _owner[t] >= 0 or sky(t) != SKY_OPEN:
						fits = false
						break
					seen[t] = 1
					group.append(t)
			if group.size() > PERCH_ROOMS:
				fits = false
		if not fits:
			continue
		var own: Dictionary[int, bool] = {}
		for room: int in group:
			own[room] = true
		# Its ways out: every one up or down, and all to one foot.
		var foot: int = -1
		for room: int in group:
			for e: int in range(_out_start[room], _out_start[room + 1]):
				var t: int = _out_to[e]
				if own.has(t) or t == room:
					continue
				if (_out_dir[e] != UP and _out_dir[e] != DOWN) or (foot >= 0 and t != foot):
					fits = false
				foot = t if fits else foot
			for k: int in range(_in_start[room], _in_start[room + 1]):
				var e: int = _in_exit[k]
				var s: int = _out_from[e]
				if own.has(s) or s == room:
					continue
				if (_out_dir[e] != UP and _out_dir[e] != DOWN) or (foot >= 0 and s != foot):
					fits = false
				foot = s if fits else foot
		if not fits or foot < 0 or _frame[foot] != _world or _owner[foot] >= 0 or sky(foot) != SKY_OPEN or _z[foot] == _z[start]:
			continue
		var grounded: bool = false
		for e: int in range(_out_start[foot], _out_start[foot + 1]):
			var t: int = _out_to[e]
			if _out_dir[e] <= SOUTH and not own.has(t) and t != foot and _frame[t] == _world and _z[t] == _z[foot]:
				grounded = true
		if not grounded:
			continue
		var rooms: PackedInt32Array = group.duplicate()
		rooms.append(foot)
		rooms.sort()
		found.append({"rule": "perch", "frame": _world, "rooms": rooms, "foot": foot, "perch": group.size()})
	census["perches"] = found.size()
	return found

## The places of the world behind doors (docs/current/map-layout.md, "Where spaces come from"). Every exit
## with a door, every exit into a space and every deathtrap cut, the largest part of what the world
## still holds is the world itself; each other part joined to it by a door, merged across the doors
## between such parts into one place, is a locked-down area -- a valley behind a hidden thicket, a
## swamp behind a tangle, a spider's lair, a guardhouse's rooms -- and is taken off the world's map when
## it has ENCLOSED_LEAST rooms or more and most of them are indoors, dug or under water; or, with
## ENCLOSED_OPEN_LEAST or more, when less than ENCLOSED_ISLAND of the cells round it are the world's
## rooms, so that it stands apart; or less than ENCLOSED_HIDDEN of them with a hidden door into it, so
## that it stands among them behind a secret way. Open ground counts only where a door leads in across a
## side: a hidden path up a scarp or down a bank is the lie of the land. A little pocket of open ground
## behind a gate, among the fields it belongs with, stays.
func find_enclosed() -> Array[Dictionary]:
	var count: int = _ids.size()
	var free: PackedByteArray = []
	free.resize(count)
	for i: int in range(count):
		free[i] = 1 if _frame[i] == _world and _owner[i] < 0 and not deathtrap(i) else 0
	# The parts the world's free rooms make joined without doors, either way along an exit.
	var part: PackedInt32Array = []
	part.resize(count)
	part.fill(-1)
	var sizes: PackedInt32Array = []
	for start: int in range(count):
		if not free[start] or part[start] >= 0:
			continue
		var index: int = sizes.size()
		var size: int = 0
		part[start] = index
		var stack: PackedInt32Array = [start]
		while not stack.is_empty():
			var u: int = stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			size += 1
			for e: int in range(_out_start[u], _out_start[u + 1]):
				var t: int = _out_to[e]
				if free[t] and part[t] < 0 and not (_out_flags[e] & F_DOOR):
					part[t] = index
					stack.append(t)
			for k: int in range(_in_start[u], _in_start[u + 1]):
				var e: int = _in_exit[k]
				var s: int = _out_from[e]
				if free[s] and part[s] < 0 and not (_out_flags[e] & F_DOOR):
					part[s] = index
					stack.append(s)
		sizes.append(size)
	if sizes.is_empty():
		return []
	var main: int = 0
	for index: int in range(sizes.size()):
		if sizes[index] > sizes[main]:
			main = index
	# The other parts, merged across the doors between them: one place each.
	var region: PackedInt32Array = []
	region.resize(count)
	region.fill(-1)
	var found: Array[Dictionary] = []
	var counts: Dictionary[String, int] = {"regions": 0, "taken": 0, "orphans": 0, "small": 0, "open": 0}
	for start: int in range(count):
		if not free[start] or part[start] == main or region[start] >= 0:
			continue
		var index: int = counts["regions"]
		counts["regions"] += 1
		var rooms: PackedInt32Array = [start]
		region[start] = index
		var head: int = 0
		var ways_in: Dictionary[Vector2i, bool] = {}
		var hidden: bool = false
		# Whether a door leads in across a side, not only up or down: a hidden path up a scarp to the
		# downs above is the lie of the land, not a locked door.
		var across: bool = false
		while head < rooms.size():
			var u: int = rooms[head]
			head += 1
			for e: int in range(_out_start[u], _out_start[u + 1]):
				var t: int = _out_to[e]
				if not free[t]:
					continue
				if part[t] == main:
					ways_in[Vector2i(mini(u, t), maxi(u, t))] = true
					hidden = hidden or hidden_door(u, _out_dir[e])
					across = across or _out_dir[e] < UP
				elif region[t] < 0:
					region[t] = index
					rooms.append(t)
			for k: int in range(_in_start[u], _in_start[u + 1]):
				var e: int = _in_exit[k]
				var s: int = _out_from[e]
				if not free[s]:
					continue
				if part[s] == main:
					ways_in[Vector2i(mini(u, s), maxi(u, s))] = true
					hidden = hidden or hidden_door(s, _out_dir[e])
					across = across or _out_dir[e] < UP
				elif region[s] < 0:
					region[s] = index
					rooms.append(s)
		# Each door between the place and the world once, whichever way its exits run.
		var doors: int = ways_in.size()
		if doors == 0:
			# Reached only through a space, or through nothing at all: not a place of the world's.
			counts["orphans"] += 1
			continue
		if rooms.size() < settings.enclosed_least:
			counts["small"] += 1
			continue
		# How much of the ring of cells round it the world's own rooms take.
		var inside: Dictionary[Vector3i, bool] = {}
		for room: int in rooms:
			inside[Vector3i(_x[room], _y[room], _z[room])] = true
		var ring: Dictionary[Vector3i, bool] = {}
		for room: int in rooms:
			for offset: Vector3i in [Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0)]:
				var cell := Vector3i(_x[room], _y[room], _z[room]) + offset
				if not inside.has(cell):
					ring[cell] = true
		var world_side: int = 0
		for cell: Vector3i in ring:
			for other: Variant in _cells.get(cell, []):
				var j: int = _index.get(str(other), -1)
				if j >= 0 and free[j] and part[j] == main:
					world_side += 1
					break
		var share: float = float(world_side) / maxf(1.0, float(ring.size()))
		var built: int = 0
		for room: int in rooms:
			if _terrain[room] in ENCLOSED_TERRAIN:
				built += 1
		var reason: String = ""
		if built * 2 >= rooms.size():
			reason = "%s of its %s indoors, dug or under water" % [counted(built, "room"), counted(rooms.size(), "room")]
		elif rooms.size() >= settings.enclosed_open_least and across and share < settings.enclosed_island:
			reason = "%.0f%% of the cells round it the world's rooms: it stands apart" % (share * 100.0)
		elif rooms.size() >= settings.enclosed_open_least and across and hidden and share < settings.enclosed_hidden:
			reason = "a hidden door in, and %.0f%% of the cells round it the world's rooms" % (share * 100.0)
		if reason.is_empty():
			counts["open"] += 1
			continue
		rooms.sort()
		counts["taken"] += 1
		found.append({"rule": "enclosed", "frame": _world, "rooms": rooms, "doors": doors, "hidden": hidden,
			"share": snappedf(share, 0.01), "reason": reason})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var size_a: int = (a["rooms"] as PackedInt32Array).size()
		var size_b: int = (b["rooms"] as PackedInt32Array).size()
		return size_a > size_b or (size_a == size_b and (a["rooms"] as PackedInt32Array)[0] < (b["rooms"] as PackedInt32Array)[0]))
	census["enclosed"] = counts
	return found

## Whether the exit of room `i` in direction `direction` (an index of DIRECTIONS) is a hidden door, as
## the map marks it.
func hidden_door(i: int, direction: int) -> bool:
	if direction < 0 or direction >= DIRECTIONS.size():
		return false
	var exits: Dictionary = _rooms[_ids[i]]["exits"]
	var entry: Dictionary = exits.get(DIRECTIONS[direction], {})
	return "HIDDEN" in (entry.get("door_flags", []) as Array)

## Whether a room is built or dug: a street, a hall, a tunnel, a cavern or the deep of the water, or
## roofed or under rock by the sky rule.
func compact(i: int) -> bool:
	return _terrain[i] in settings.compact_terrain or sky(i) != SKY_OPEN

# --- One place in pieces (S-18) ------------------------------------------------------------------

## S-18: the spaces of one place found in pieces -- a ruined fortress whose gatehouse and tower are houses, its temple a
## keep and the crypt under both a cave, with the courtyard and the battlements left in the world -- become one space.
## Two spaces of `settings.place_rules` entered from the same parent (the anchors of a first pass: a house entered from
## a town's street nests in the town, not beside it), whose most common areas agree (or one has none), are pieces of
## one place where a way shorter than the cut joins them. A part of the world's own rooms (not a patch's; no room
## with a RANDOM way) that is not its largest, no larger than `settings.place_pocket`, whose every way out leads into pieces of that
## frame of one area, is their inside and joins them (a single piece too: a yard only a house reaches). The largest
## piece keeps its record, so that the found tool's matcher gives the place its id; the others' rooms move to it, and
## the spaces nested in them nest in it (the anchors are chosen again after). A place over `settings.place_cap` rooms, or over `settings.place_storey_cap` on
## one storey, is left in its pieces and flagged "one place too large". `apart` holds the spaces a hand keeps as they
## are (turned down, or rooms moved by hand): they are never a piece. Runs after the claims and a first choice of anchors.
func merge_one_places(apart: Dictionary[int, bool]) -> void:
	var piece: Dictionary[int, bool] = {}
	for index: int in range(_spaces.size()):
		var record: Dictionary = _spaces[index]
		if str(record["rule"]) in settings.place_rules and not apart.has(index) and not bool(record.get("dead", false)):
			piece[index] = true
	# Each piece's most common area, over the rooms it holds itself.
	var tallies: Dictionary[int, Dictionary] = {}
	for i: int in range(_ids.size()):
		var holder: int = _owner[i]
		if not piece.has(holder) or _area[i].is_empty():
			continue
		if not tallies.has(holder):
			tallies[holder] = {}
		(tallies[holder] as Dictionary)[_area[i]] = int((tallies[holder] as Dictionary).get(_area[i], 0)) + 1
	var areas: Dictionary[int, String] = {}
	for index: int in piece:
		areas[index] = most_common(tallies[index]) if tallies.has(index) else ""
	var union: Dictionary[int, int] = {}
	var find := func(index: int) -> int:
		var at: int = index
		while union.has(at) and union[at] != at:
			at = union[at]
		return at
	var join := func(a: int, b: int) -> void:
		var ra: int = find.call(a)
		var rb: int = find.call(b)
		if ra != rb:
			union[maxi(ra, rb)] = mini(ra, rb)
			union[mini(ra, rb)] = mini(ra, rb)
	for e: int in range(_out_to.size()):
		if _out_long[e] or _out_dir[e] > DOWN:
			continue
		var a: int = _owner[_out_from[e]]
		var b: int = _owner[_out_to[e]]
		if a == b or not piece.has(a) or not piece.has(b) or int(_spaces[a].get("parent", -1)) != int(_spaces[b].get("parent", -1)):
			continue
		if areas[a].is_empty() or areas[b].is_empty() or areas[a] == areas[b]:
			join.call(a, b)
	# The parts of each frame's own rooms (the world's too), over short ways; the largest of a frame is its body.
	var part: PackedInt32Array = []
	part.resize(_ids.size())
	part.fill(-1)
	var part_rooms: Array[PackedInt32Array] = []
	var stack: PackedInt32Array = []
	for start: int in range(_ids.size()):
		if part[start] >= 0 or not frame_holder(_owner[start]):
			continue
		var number: int = part_rooms.size()
		var rooms: PackedInt32Array = [start]
		part[start] = number
		stack.append(start)
		while not stack.is_empty():
			var u: int = stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			for v: int in short_neighbours(u):
				if part[v] < 0 and _owner[v] == _owner[start]:
					part[v] = number
					rooms.append(v)
					stack.append(v)
		part_rooms.append(rooms)
	var body: Dictionary[int, int] = {}
	for number: int in range(part_rooms.size()):
		var holder: int = _owner[part_rooms[number][0]]
		if not body.has(holder) or part_rooms[number].size() > part_rooms[body[holder]].size():
			body[holder] = number
	# Each pocket and the root of the pieces round it.
	var pockets: Array[PackedInt32Array] = []
	var pocket_piece: PackedInt32Array = []
	for number: int in range(part_rooms.size()):
		var rooms: PackedInt32Array = part_rooms[number]
		var holder: int = _owner[rooms[0]]
		# Only the world's own rooms: a displaced patch's are its place, not a courtyard of a piece in it (the
		# Barrow-downs' catacombs must not take the maze round them). And no maze room: a RANDOM way is a maze's.
		if holder >= 0 or body[holder] == number or rooms.size() > settings.place_pocket:
			continue
		var mazy: bool = false
		for u: int in rooms:
			if random_way(u):
				mazy = true
				break
		if mazy:
			continue
		var touched: Dictionary[int, bool] = {}
		var closed: bool = true
		for u: int in rooms:
			for v: int in every_neighbour(u):
				if part[v] == number:
					continue
				var other: int = _owner[v]
				# A piece nested in another piece counts as the outermost one.
				var steps: int = 0
				while piece.has(other) and piece.has(int(_spaces[other].get("parent", -1))) and steps < 64:
					other = int(_spaces[other]["parent"])
					steps += 1
				if not piece.has(other) or int(_spaces[other].get("parent", -1)) != holder:
					closed = false
					break
				touched[other] = true
			if not closed:
				break
		if not closed or touched.is_empty():
			continue
		var tally: Dictionary = {}
		for u: int in rooms:
			if not _area[u].is_empty():
				tally[_area[u]] = int(tally.get(_area[u], 0)) + 1
		var area: String = most_common(tally) if not tally.is_empty() else ""
		var agrees: bool = true
		for other: int in touched:
			if not (area.is_empty() or areas[other].is_empty() or areas[other] == area):
				agrees = false
		if not agrees:
			continue
		var first: int = touched.keys()[0]
		for other: int in touched:
			join.call(first, other)
		pockets.append(rooms)
		pocket_piece.append(first)
	# The places: every piece by its root, the pockets with them.
	var groups: Dictionary[int, Array] = {}
	for index: int in piece:
		var root: int = find.call(index)
		if not groups.has(root):
			groups[root] = []
		(groups[root] as Array).append(index)
	var inside: Dictionary[int, PackedInt32Array] = {}
	for n: int in range(pockets.size()):
		var root: int = find.call(pocket_piece[n])
		if not inside.has(root):
			inside[root] = PackedInt32Array()
		inside[root].append_array(pockets[n])
	var made: Array[Dictionary] = []
	var roots: Array = groups.keys()
	roots.sort()
	for root: int in roots:
		var pieces: Array = groups[root]
		var pocket: PackedInt32Array = inside.get(root, PackedInt32Array())
		if pieces.size() < 2 and pocket.is_empty():
			continue
		var sizes: Dictionary[int, int] = {}
		var storeys: Dictionary[int, int] = {}
		var total: int = pocket.size()
		for room: int in pocket:
			storeys[_z[room]] = storeys.get(_z[room], 0) + 1
		for index: int in pieces:
			sizes[index] = 0
			for room: int in _spaces[index]["claimed"]:
				if _owner[room] == index:
					sizes[index] += 1
					storeys[_z[room]] = storeys.get(_z[room], 0) + 1
			total += sizes[index]
		pieces.sort_custom(func(a: int, b: int) -> bool: return sizes[a] > sizes[b] or (sizes[a] == sizes[b] and a < b))
		var keeper: int = pieces[0]
		var widest: int = 0
		for z: int in storeys:
			widest = maxi(widest, storeys[z])
		var names: PackedStringArray = []
		for index: int in pieces:
			names.append("%s %s" % [_spaces[index]["rule"], most_common_name(_spaces[index]["claimed"])])
		if total > settings.place_cap or widest > settings.place_storey_cap:
			(_spaces[keeper]["flags"] as Array).append({"kind": "one place too large", "reason": "with %s it would be %s, %d on its widest storey: left in its pieces" % [
				", ".join(names.slice(1)), counted(total, "room"), widest]})
			continue
		var record: Dictionary = _spaces[keeper]
		var claimed: PackedInt32Array = record["claimed"]
		for index: int in pieces.slice(1):
			var other: Dictionary = _spaces[index]
			for room: int in other["claimed"]:
				if _owner[room] == index:
					_owner[room] = keeper
					claimed.append(room)
			if not str(other["rule"]) in (record["rules"] as Array):
				(record["rules"] as Array).append(other["rule"])
			other["merged_into"] = keeper
		for room: int in pocket:
			_owner[room] = keeper
			claimed.append(room)
		claimed.sort()
		record["claimed"] = claimed
		record["one_place"] = {"pieces": pieces.size(), "inside": pocket.size(), "rooms": total}
		var said: String = "one place found in %d piece%s" % [pieces.size(), "" if pieces.size() == 1 else "s"]
		if pieces.size() > 1:
			said += " (%s)" % ", ".join(names)
		if not pocket.is_empty():
			said += ", with %s inside that only it reaches" % counted(pocket.size(), "room")
		(record["notes"] as Array).append(said)
		made.append({"keeper": keeper, "pieces": pieces.size(), "inside": pocket.size(), "rooms": total})
	var pieces_merged: int = 0
	var rooms_inside: int = 0
	for place: Dictionary in made:
		pieces_merged += int(place["pieces"])
		rooms_inside += int(place["inside"])
	census["one_place"] = {"places": made.size(), "pieces": pieces_merged, "inside": rooms_inside}

## Whether a room's owner is a frame's own rooms (the world, a displaced patch, a special part), not a claim in one.
func frame_holder(holder: int) -> bool:
	return holder < 0 or str(_spaces[holder]["rule"]) in ["displaced", "special"]

## The rooms a room is joined to by a way in the six directions shorter than the cut, either way.
func short_neighbours(u: int) -> PackedInt32Array:
	var found: PackedInt32Array = []
	for e: int in range(_out_start[u], _out_start[u + 1]):
		if not _out_long[e] and _out_dir[e] <= DOWN and _out_to[e] != u:
			found.append(_out_to[e])
	for k: int in range(_in_start[u], _in_start[u + 1]):
		var e: int = _in_exit[k]
		if not _out_long[e] and _out_dir[e] <= DOWN and _out_from[e] != u:
			found.append(_out_from[e])
	return found

## Whether a room has a way out the map flags RANDOM (a maze's shifting path).
func random_way(u: int) -> bool:
	var exits: Dictionary = _rooms[_ids[u]]["exits"]
	for direction: Variant in exits:
		if "RANDOM" in ((exits[direction] as Dictionary).get("flags", []) as Array):
			return true
	return false

## The rooms a room is joined to by any way, either way.
func every_neighbour(u: int) -> PackedInt32Array:
	var found: PackedInt32Array = []
	for e: int in range(_out_start[u], _out_start[u + 1]):
		if _out_to[e] != u:
			found.append(_out_to[e])
	for k: int in range(_in_start[u], _in_start[u + 1]):
		if _out_from[_in_exit[k]] != u:
			found.append(_out_from[_in_exit[k]])
	return found
