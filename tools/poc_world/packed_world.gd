extends RefCounted

const DIRS: Array[String] = ["north", "south", "east", "west", "up", "down", "unknown"]
const DOOR_BIT: int = 1
const EXIT_BIT: int = 2

var count: int = 0
var id_of := PackedInt32Array()
var number_of := PackedInt32Array()
var server := PackedInt64Array()
var x := PackedInt32Array()
var y := PackedInt32Array()
var z := PackedInt32Array()
var terrain := PackedByteArray()
var terrains: PackedStringArray = []
var name_text := PackedInt32Array()
var print_text := PackedInt32Array()
var field_from := PackedInt32Array()
var field_key := PackedByteArray()
var field_text := PackedInt32Array()
var keys: PackedStringArray = []
var exit_from := PackedInt32Array()
var exit_dir := PackedByteArray()
var exit_bits := PackedByteArray()
var exit_shape := PackedInt32Array()
var target_from := PackedInt32Array()
var target := PackedInt32Array()
var shapes: Array[Dictionary] = []
var text_from := PackedInt32Array()
var text := PackedByteArray()
var cell_key := PackedInt64Array()
var cell_room := PackedInt32Array()

static func key_at(cx: int, cy: int, cz: int) -> int:
	return ((cz + 1024) << 40) | ((cy + 524288) << 20) | (cx + 524288)

static func tile_key(cx: int, cy: int, cz: int) -> int:
	return ((cz + 1024) << 48) | (((cy + 524288) >> 4) << 28) | (((cx + 524288) >> 4) << 8) | ((cy & 15) << 4) | (cx & 15)

static func pack(rooms: Dictionary, by_place: bool = true) -> RefCounted:
	var w: RefCounted = load("res://tools/poc_world/packed_world.gd").new()
	w._pack(rooms, by_place)
	return w

func _pack(rooms: Dictionary, by_place: bool) -> void:
	count = rooms.size()
	var order: Array = []
	var most: int = 0
	for id: String in rooms:
		var at: Array = rooms[id]["map_position_enu"]
		order.append([tile_key(at[0], at[1], at[2]) if by_place else order.size(), int(id)])
		most = maxi(most, int(id))
	order.sort()
	number_of.resize(most + 1)
	number_of.fill(-1)
	for n: int in count:
		id_of.append(order[n][1])
		number_of[order[n][1]] = n
	var words: Dictionary[String, int] = {}
	var shape_at: Dictionary = {}
	var cells: Array = []
	text_from.append(0)
	for n: int in count:
		var room: Dictionary = rooms[str(id_of[n])]
		var at: Array = room["map_position_enu"]
		x.append(at[0]); y.append(at[1]); z.append(at[2])
		cells.append([key_at(at[0], at[1], at[2]), n])
		server.append(int(room["server_id"]) if not str(room["server_id"]).is_empty() else -1)
		name_text.append(_word(words, room["name"]) if (room["attributes"] as Dictionary).has("name") else -1)
		print_text.append(_word(words, room["attributes"]["fingerprint"]) if (room["attributes"] as Dictionary).has("fingerprint") else -1)
		field_from.append(field_key.size())
		var fields: Dictionary = room["fields"]
		var own: String = str((fields.get("terrain", [""]) as Array)[0])
		if not terrains.has(own): terrains.append(own)
		terrain.append(terrains.find(own))
		for key: String in fields:
			if not keys.has(key): keys.append(key)
			for value: String in fields[key]:
				field_key.append(keys.find(key))
				field_text.append(_word(words, value))
		exit_from.append(exit_dir.size())
		for dir: String in room["exits"]:
			var entry: Dictionary = room["exits"][dir]
			exit_dir.append(DIRS.find(dir))
			var flags: Array = entry["flags"]
			exit_bits.append((DOOR_BIT if flags.has("DOOR") or bool(entry.get(ExitRule.MAP_DOOR, false)) else 0) | (EXIT_BIT if flags.has("EXIT") else 0))
			var shape: Dictionary = entry.duplicate()
			shape.erase("outgoing")
			if not shape_at.has(shape):
				shape_at[shape] = shapes.size()
				shapes.append(shape)
			exit_shape.append(shape_at[shape])
			target_from.append(target.size())
			for to: String in entry["outgoing"]:
				var known: int = number_of[int(to)] if to.is_valid_int() and int(to) <= most else -1
				target.append(known if known >= 0 else -int(to) - 2)
	field_from.append(field_key.size())
	exit_from.append(exit_dir.size())
	target_from.append(target.size())
	cells.sort()
	for pair: Array in cells:
		cell_key.append(pair[0]); cell_room.append(pair[1])
	for shape: Dictionary in shapes: shape.make_read_only()

func _word(words: Dictionary[String, int], value: String) -> int:
	if words.has(value): return words[value]
	var at: int = words.size()
	words[value] = at
	text.append_array(value.to_utf8_buffer())
	text_from.append(text.size())
	return at

func words_at(at: int) -> String:
	return text.slice(text_from[at], text_from[at + 1]).get_string_from_utf8() if at >= 0 else ""

func field_at(n: int, key: int) -> String:
	for k: int in range(field_from[n], field_from[n + 1]):
		if field_key[k] == key:
			return words_at(field_text[k])
	return ""

func room(n: int) -> Dictionary:
	var id: String = str(id_of[n])
	var own_server: String = str(server[n]) if server[n] >= 0 else ""
	var made: Dictionary = {"room_id": id, "server_id": own_server, "name": words_at(name_text[n]),
		"map_position_enu": [x[n], y[n], z[n]], "attributes": {"id": id}, "fields": {}, "exits": {}}
	if name_text[n] >= 0: made["attributes"]["name"] = words_at(name_text[n])
	if not own_server.is_empty(): made["attributes"]["server_id"] = own_server
	if print_text[n] >= 0: made["attributes"]["fingerprint"] = words_at(print_text[n])
	for k: int in range(field_from[n], field_from[n + 1]):
		MapCatalogue.append_field(made["fields"], keys[field_key[k]], words_at(field_text[k]))
	for k: int in range(exit_from[n], exit_from[n + 1]):
		var entry: Dictionary = shapes[exit_shape[k]].duplicate()
		var outgoing: Array = []
		for t: int in range(target_from[k], target_from[k + 1]):
			outgoing.append(str(id_of[target[t]]) if target[t] >= 0 else str(-target[t] - 2))
		entry["outgoing"] = outgoing
		made["exits"][DIRS[exit_dir[k]]] = entry
	return made

func columns() -> Dictionary:
	return {"id_of": id_of, "number_of": number_of, "server": server, "x": x, "y": y, "z": z, "terrain": terrain, "terrains": terrains,
		"name_text": name_text, "print_text": print_text, "field_from": field_from, "field_key": field_key, "field_text": field_text,
		"keys": keys, "exit_from": exit_from, "exit_dir": exit_dir, "exit_bits": exit_bits, "exit_shape": exit_shape,
		"target_from": target_from, "target": target, "shapes": shapes, "text_from": text_from, "text": text,
		"cell_key": cell_key, "cell_room": cell_room}

func take(from: Dictionary) -> void:
	for key: String in from:
		if key == "shapes": shapes.assign(from[key])
		else: set(key, from[key])
	count = id_of.size()

func bytes() -> int:
	var sum: int = 0
	for value: Variant in columns().values():
		if value is PackedByteArray: sum += (value as PackedByteArray).size()
		elif value is PackedInt32Array: sum += (value as PackedInt32Array).size() * 4
		elif value is PackedInt64Array: sum += (value as PackedInt64Array).size() * 8
	return sum
