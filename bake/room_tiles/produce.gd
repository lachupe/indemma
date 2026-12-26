extends "res://bake/steps/bake_step.gd"

const BLOCK: int = 128
const MANY_ASKS: int = 6
const FEET: String = "shard_0.feet"
const LEVELS: String = "shard_0.levels"

var out: String = ""
var shard: String = ""
var chunk: Array = []
var mine: bool = false
var unclaimable: bool = false
var entries: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = argument("map")
	out = argument("out")
	var stamps_path: String = argument("stamps")
	var parts: PackedStringArray = argument("shard").split("/")
	if map_path.is_empty() or out.is_empty() or stamps_path.is_empty() or parts.size() != 2 or int(parts[1]) < 1:
		push_error("room_tiles: --map, --out, --stamps and --shard=K/N are required")
		done(2)
		return
	if not MapSeed.is_seed(map_path):
		push_error("room_tiles: no map seed at %s" % map_path)
		done(2)
		return
	shard = parts[0]
	var held: Variant = bytes_to_var(FileAccess.get_file_as_bytes(stamps_path))
	if not held is Dictionary:
		push_error("room_tiles: %s holds no stamps" % stamps_path)
		done(2)
		return
	var stored: Dictionary = held["stamps"]
	var floors: Dictionary = held["floors"]
	var began: int = Time.get_ticks_msec()
	var world: BakedWorld = BakedWorld.open(map_path)
	if not world.error.is_empty():
		push_error(world.error)
		done(1)
		return
	var loaded: int = Time.get_ticks_msec()
	var catalogue: MapCatalogue = world.catalogue
	var levels: Dictionary[String, PackedFloat32Array] = RoomEmit.level_floors(catalogue)
	var requested: Variant = held["rooms"]
	var scope: Array = catalogue.room_table.ids() if requested == null else requested
	var ids: Array = scope.filter(func(id: Variant) -> bool: return catalogue.room_table.has(str(id)) and catalogue.drawn(str(id)))
	var reads: Dictionary = {}
	var looks: Callable = world.overlay.looks
	world.overlay.looks = func(id: String) -> Dictionary:
		reads[id] = true
		return looks.call(id)
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
	var knowledge := RecordingKnowledge.new()
	var seen: int = 0
	var made: int = 0
	var pictured: int = 0
	var asking: int = 0
	var shifting: int = 0
	var extra: int = 0
	var asked_most: int = 0
	var crowded: int = 0
	entries = [{}, {}]
	if claimed("feet"):
		write_feet(FootNumbers.rows(catalogue, world.overlay))
	if claimed("levels"):
		write_levels(levels)
	var block: int = -1
	for k: int in range(ids.size()):
		if k / BLOCK != block:
			flush(block)
			block = k / BLOCK
			mine = claimed("%06d" % block)
		if not mine:
			continue
		reads.clear()
		var room: Dictionary = RoomEmit.entry(catalogue, world.overlay, str(ids[k]), knowledge, stored, floors)
		if room.is_empty():
			continue
		room["key"] = OverlayKeys.stable_key(catalogue, str(ids[k]))
		room["reads"] = reads.keys()
		made += RoomEmit.produced(room)
		if room.has("numbers"):
			var numbers: Dictionary = room["numbers"]
			pictured += 1
			asking += 1 if not (numbers["asks"] as Array).is_empty() else 0
			shifting += 1 if not (numbers["others"] as Array).is_empty() else 0
			extra += (numbers["others"] as Array).size()
			asked_most = maxi(asked_most, int(numbers["asked"]))
			crowded += 1 if int(numbers["asked"]) > MANY_ASKS else 0
		chunk.append(room)
		seen += 1
	flush(block)
	if unclaimable:
		done(1)
		return
	print("room_tiles: floor numbers: %d rooms need a picture, %d of them ask the player's knowledge, %d change their numbers under other answers, %d extra rows (every combination of the answers), %d rows in all, most asks in one room %d, %d rooms with more than %d asks, shard %s" % [
		pictured, asking, shifting, extra, pictured + extra, asked_most, crowded, MANY_ASKS, "/".join(parts)])
	var dial := FileAccess.open(out.path_join("shard_%s.dial" % shard), FileAccess.WRITE)
	dial.store_string(RoomTileKeys.dial_digest(catalogue))
	dial.close()
	print("room_tiles: %d rooms seen, %d families produced in %.1f s (the map read in %.1f s), shard %s" % [seen, made,
		float(Time.get_ticks_msec() - loaded) / 1000.0, float(loaded - began) / 1000.0, "/".join(parts)])
	done(0)

func held_entries() -> Array[Dictionary]:
	return entries

func claimed(work: String) -> bool:
	var said: Error = DirAccess.make_dir_absolute(out.path_join("claim_" + work))
	if said != OK and said != ERR_ALREADY_EXISTS:
		push_error("room_tiles: %s cannot be claimed in %s: %s" % [work, out, error_string(said)])
		unclaimable = true
	return said == OK

func write_feet(feet: Array) -> void:
	var file := FileAccess.open(out.path_join("feet.part"), FileAccess.WRITE)
	file.store_buffer(var_to_bytes(feet))
	file.close()
	DirAccess.rename_absolute(out.path_join("feet.part"), out.path_join(FEET))
	print("room_tiles: floor numbers of %d footprint cells need a picture" % feet.size())

func write_levels(levels: Dictionary[String, PackedFloat32Array]) -> void:
	var file := FileAccess.open(out.path_join("levels.part"), FileAccess.WRITE)
	file.store_buffer(var_to_bytes(levels))
	file.close()
	DirAccess.rename_absolute(out.path_join("levels.part"), out.path_join(LEVELS))
	print("room_tiles: %d floors are level where a wall holds the drop" % levels.size())

func flush(block: int) -> void:
	if chunk.is_empty():
		return
	var named: String = out.path_join("shard_%s_%06d.emit" % [shard, block])
	var file := FileAccess.open(named + ".part", FileAccess.WRITE)
	file.store_buffer(var_to_bytes(chunk))
	file.close()
	DirAccess.rename_absolute(named + ".part", named)
	chunk = []
