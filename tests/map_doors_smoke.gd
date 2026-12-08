# tier: fast
extends "res://tests/test_support.gd"

# The map's doors in commands (FEAT.369, ADR 0162; FEAT.400), synthetic: one room with a named door west, a secret door
# north and no door east, under each of the three Discovery settings (off; on with door names "found"; on with "never"):
#   - MapDoorWord gives the word `$map.door.<dir>` and the door row put for each way;
#   - a secret door is offered with Discovery off, under "found" only once found, never under "never";
#   - `cast quick 'break door' ${map.door.$1} $1` with $1 = w sends that word in each setting (a nested name);
#   - the shipped rules are plain lines over the variables: Ctrl+Alt+keypad 4 makes `$door` `thornyshrubs west`, the
#     doors pack's `bb` then bashes it, `oe w` opens the west door by its word; no shipped line runs `#door`;
#   - bare `$map.door` is the word alone of the room's first secret door, else `exit`, and `$door` reads it until the
#     player picks one: a door line is never refused (the user, 2026-11-28).
#
#   ./run.sh --headless --script tests/map_doors_smoke.gd

const SHIPPED: PackedStringArray = ["res://data/profiles/default/bindings.txt", "res://data/profiles/default/aliases.txt",
	"res://data/profiles/include/doors.txt"]

var failed: bool = false
var sent: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func room() -> MapCatalogue:
	var map := MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "", "name": "Room 1", "map_position_enu": [0, 0, 0], "fields": {"terrain": ["FIELD"]}, "exits": {
		"west": {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "thornyshrubs", "outgoing": []},
		"north": {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "panel", "outgoing": []},
		"east": {"flags": ["EXIT"], "door_flags": [], "outgoing": []}}})
	BakedFixture.rooms(map)
	check_eq(BakedFixture.edges(map), "", "the made-up room's edges are baked")
	return map

## The word for each way, west north east, under one setting.
func words(map: MapCatalogue, names: String) -> Array[String]:
	var found: Array[String] = []
	for way: String in ["west", "north", "east"]:
		found.append(MapDoorWord.word(map, "1", way, names))
	return found

## An engine over the map's door words as CommandRunner.game_var() reads them, the shipped rules in its core.
func engine(map: MapCatalogue, names: String) -> CommandEngine:
	var made := CommandEngine.new()
	made.send = func(text: String) -> void: sent.append(text)
	made.game_var = func(name: String) -> Variant:
		if name == "map.door":
			var secret: String = MapDoorWord.first_secret_way(map, "1", names)
			return MapDoorWord.word(map, "1", secret, names) if not secret.is_empty() else MapDoorWord.ANY_DOOR
		if name.begins_with("map.door."):
			var way: String = preload("res://src/runtime/features/door_state.gd").direction_of(name.get_slice(".", 2))
			return MapDoorWord.word(map, "1", way, names) if not way.is_empty() else null
		return null
	for path: String in SHIPPED:
		made.core.read_text(FileAccess.get_file_as_string(path), path)
	made.start_vars(true)
	return made

func typed(made: CommandEngine, line: String) -> Array[String]:
	sent.clear()
	made.run_typed(line)
	return sent.duplicate()

func bound(made: CommandEngine, key: String) -> Array[String]:
	sent.clear()
	made.run(str(made.core.bindings.get("play|" + key, "")))
	return sent.duplicate()

func break_west(map: MapCatalogue, names: String) -> String:
	var made: CommandEngine = engine(map, names)
	typed(made, "#alias brk=cast quick 'break door' ${map.door.$1} $1")
	var lines: Array[String] = typed(made, "brk w")
	return lines[0] if lines.size() == 1 else str(lines)

func run() -> void:
	var found: String = DiscoveryOptions.DOOR_NAMES_FOUND
	var never: String = DiscoveryOptions.DOOR_NAMES_NEVER
	# Discovery off: the map's name, secret doors included, whatever the setting says.
	var map: MapCatalogue = room()
	for names: String in [found, never]:
		check(words(map, names) == ["thornyshrubs", "panel", "exit"], "Discovery off: the map's names, the secret too: %s" % [words(map, names)])
	check(MapDoorWord.offered_ways(map, "1", found) == ["west", "north"], "and both doors are offered: %s" % [MapDoorWord.offered_ways(map, "1", found)])
	check(break_west(map, found) == "cast quick 'break door' thornyshrubs w", "${map.door.$1}, off: %s" % break_west(map, found))
	# Discovery on, with hints: the secret only once found.
	map = room()
	DiscoveryPolicy.of(map).enabled = true
	check(words(map, found) == ["thornyshrubs", "exit", "exit"] and MapDoorWord.offered_ways(map, "1", found) == ["west"],
		"on with hints, nothing found: the named door's name, the secret `exit` and not offered: %s" % [words(map, found)])
	check(break_west(map, found) == "cast quick 'break door' thornyshrubs w", "${map.door.$1}, on with hints: %s" % break_west(map, found))
	map = room()
	DiscoveryPolicy.of(map).enabled = true
	DiscoveryPolicy.of(map).secrets["1"] = {"north": true}
	check(words(map, found) == ["thornyshrubs", "panel", "exit"] and MapDoorWord.offered_ways(map, "1", found) == ["west", "north"],
		"on with hints, the secret found: named and offered: %s" % [words(map, found)])
	# Discovery on, without hints: `exit` always, the secret never offered even once found.
	check(words(map, never) == ["exit", "exit", "exit"] and MapDoorWord.offered_ways(map, "1", never) == ["west"],
		"on without hints: `exit` for every way: %s" % [words(map, never)])
	check(break_west(map, never) == "cast quick 'break door' exit w", "${map.door.$1}, on without hints: %s" % break_west(map, never))
	# The shipped rules, Discovery off: pick the west door, bash it; open by direction.
	map = room()
	var made: CommandEngine = engine(map, found)
	check(bound(made, "Ctrl+Alt+Keypad 4").is_empty() and str(made.vars.get("door", "")) == "thornyshrubs west",
		"Ctrl+Alt+keypad 4 makes the west door the current one: \"%s\"" % made.vars.get("door", ""))
	check(typed(made, "bb") == ["bash thornyshrubs west"], "and bb bashes it: %s" % [sent])
	check(bound(made, "Ctrl+Keypad 5") == ["open thornyshrubs west"], "keypad 5 opens it: %s" % [sent])
	check(bound(made, "Ctrl+Keypad 8") == ["open panel north"] and bound(made, "Ctrl+Shift+Keypad 6") == ["close exit east"],
		"Ctrl+keypad opens and closes by the way's word: %s" % [sent])
	check(typed(made, "oe w") == ["open thornyshrubs w"], "oe w opens the west door by its word: %s" % [sent])
	# Bare $map.door, and $door before one is picked.
	made.vars.erase("door")
	check(bound(made, "Ctrl+Keypad 5") == ["open panel"], "keypad 5 before a pick: the secret door's word alone: %s" % [sent])
	made = engine(map, never)
	DiscoveryPolicy.of(map).enabled = true
	check(typed(made, "open $map.door") == ["open exit"] and bound(made, "Keypad Subtract") == ["open exit"],
		"no secret door offered: `exit`, and the line still goes: %s" % [sent])
	# No shipped line runs the retired #door.
	var old: Array[String] = []
	for path: String in SHIPPED + PackedStringArray(["res://data/profiles/include/aza.txt"]):
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			if not line.begins_with("# ") and (line.contains("#door ") or line.contains("{#door") or line.ends_with("#door")):
				old.append(line)
	check(old.is_empty(), "no shipped rule runs #door: %s" % [old])
	if not failed:
		print("PASS: the map's doors by the Discovery setting, ${map.door.$1}, the shipped keys over $map.door and $door")
	end_test(1 if failed else 0)
