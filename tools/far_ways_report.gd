extends SceneTree

# What "a stair or a doorway, no line" (FarWays) does to every space of the map, by the setting View > Exit lines
# inside places. For each frame: the exits whose two rooms do not touch (ExitLines.jump()), which are the lines the
# game draws there with the setting TICKED (and drew until 2026-10-02); UNTICKED, the default, none of them is a line:
# how many are a stair, a shaft or a climbing passage to another storey, and how many a level doorway to a room
# apart. A maze's ways, which draw no line and say no words under either value, are counted apart. Headless; it loads
# the map and the layers as the map report does and writes nothing.
#
#   ./run.sh --headless --script tools/far_ways_report.gd -- --map=$(tools/store_paths.py map) [--overlay=PATH ...] [--top=20] [--list=FRAME] [--frame=FRAME ...]
#
# --list=FRAME (repeatable) prints every such way of a frame with its words; --frame=FRAME (repeatable) that frame's row
# whatever its rank. The world's own row says how many of its lines lead to another storey: neither value touches
# those, since a line in the world says a room was drawn out of its place.

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ExitLines = preload("res://src/runtime/world/exit_lines.gd")

func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var map_path: String = HeadlessWorld.require()
	var top: int = 20
	var listed: PackedStringArray = []
	var asked: PackedStringArray = []
	top = int(HeadlessWorld.argument("top", str(top)))
	for from_command_line: String in HeadlessWorld.values("frame"):
		asked.append(from_command_line)
	for from_command_line: String in HeadlessWorld.values("list"):
		listed.append(from_command_line)
	if map_path.is_empty():
		quit(2)
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(arguments)))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var layout: MapLayout = catalogue.layout
	# The map's maze rule, which the lines and the far ways read (MazeRule; load_map() told it the overlay).
	var rule: MazeRule = catalogue.maze
	var rows: Dictionary[StringName, Dictionary] = {}
	for id: String in catalogue.rooms:
		var frame: StringName = layout.frame_of(id)
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		for direction: String in exits:
			if not ExitLines.OPPOSITE.has(direction):
				continue
			var flags: Array = (exits[direction] as Dictionary).get("flags", [])
			if not "EXIT" in flags or "RANDOM" in flags or "SPECIAL" in flags:
				continue
			for to: String in (exits[direction] as Dictionary).get("outgoing", []):
				if to == id or not catalogue.rooms.has(to) or layout.frame_of(to) != frame or not ExitLines.jump(layout, id, direction, to):
					continue
				var row: Dictionary = rows.get_or_add(frame, {"jumps": 0, "stubs": 0, "storeys": 0, "up_down": 0, "passages": 0, "maze": 0, "level": 0})
				if rule.is_maze(id) or rule.is_maze(to):
					row["maze"] = int(row["maze"]) + 1
					continue
				row["jumps"] = int(row["jumps"]) + 1
				if layout.storey_of(id) != layout.storey_of(to):
					row["storeys"] = int(row["storeys"]) + 1
				if FarWays.stub(layout, id, direction, to):
					row["stubs"] = int(row["stubs"]) + 1
					if listed.has(str(frame)):
						print("  stub: %s (%s) %s: %s" % [catalogue.rooms[id].get("name", ""), id, direction, FarWays.words(catalogue, id, direction, to)])
					var kind: String = "passages" if direction in Grid.SIDES else "up_down"
					row[kind] = int(row[kind]) + 1
				elif frame != MapLayout.WORLD:
					row["level"] = int(row["level"]) + 1
					if listed.has(str(frame)):
						print("  level: %s (%s) %s: %s" % [catalogue.rooms[id].get("name", ""), id, direction, FarWays.words(catalogue, id, direction, to)])
	var frames: Array = rows.keys()
	frames.sort_custom(func(a: StringName, b: StringName) -> bool:
		return int(rows[a]["jumps"]) > int(rows[b]["jumps"]) or (int(rows[a]["jumps"]) == int(rows[b]["jumps"]) and str(a) < str(b)))
	var jumps: int = 0
	var stubs: int = 0
	var level: int = 0
	var mazes: int = 0
	var places: int = 0
	for frame: StringName in frames:
		if frame == MapLayout.WORLD:
			continue
		jumps += int(rows[frame]["jumps"])
		stubs += int(rows[frame]["stubs"])
		level += int(rows[frame]["level"])
		mazes += int(rows[frame]["maze"])
		places += 1 if int(rows[frame]["jumps"]) > 0 else 0
	var world: Dictionary = rows.get(MapLayout.WORLD, {"jumps": 0, "storeys": 0})
	print("far_ways_report: the world: %d exits drawn as a line under either value, %d of them to another level" % [int(world["jumps"]), int(world["storeys"])])
	print("far_ways_report: inside places, Map > Exit lines inside places TICKED: %d lines in %d places; UNTICKED (the default): 0 lines, %d a stair, a shaft or a passage to another storey, %d a level way to a room apart (its doorway, or the room's own stair); %d ways of mazes, no line either way" % [
		jumps, places, stubs, level, mazes])
	var shown: int = 0
	for frame: StringName in frames:
		if frame == MapLayout.WORLD or (shown >= top and not asked.has(str(frame))):
			continue
		shown += 1
		var record: Dictionary = layout.space(frame)
		print("  %-28s %-34s ticked %4d lines; unticked 0: %4d to another storey (%d up or down, %d passages), %4d level ways to a room apart" % [frame,
			str((record.get("entry", {}) as Dictionary).get("name", record.get("name", ""))).left(34), int(rows[frame]["jumps"]), int(rows[frame]["stubs"]),
			int(rows[frame]["up_down"]), int(rows[frame]["passages"]), int(rows[frame]["level"])])
	quit(0)
