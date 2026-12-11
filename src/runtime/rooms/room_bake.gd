class_name RoomBake
extends RefCounted
## A proof of concept (TODO P.9, the user 2026-10-09: "just a POC style to get an application working"): the plans of
## RoomPlans -- each room's bands of growth and rock (RoomBands.band_body()'s "out") and its shaped floor's arrays
## (GroundProducer.relief_arrays()), the two heavy pure computations of a room -- baked for the whole map ahead
## (tools/bake_rooms.gd) and read back instead of made: RoomPlans.end() takes a baked plan as a plan the worker has just
## made, and finish() lays it as ever. Everything else of the room is built as before, so the room's own state needs no
## saving.
##
## One file a room, compressed, `<dir>/<id>.bin`: [band outs, floor arrays]. A band's mesh is named by its kit piece
## (["m", piece] NatureKit.mesh(), ["h", piece] NatureKit.hedge_mesh()) and looked up again on reading; a plan holding
## anything else (an object of any other kind) is not baked, and its room is planned as ever.
##
## POC limits: the bake is not keyed by the overlay or the code (a bake older than either may draw a room's bands and
## floor as they were: bake again); the files are read from a directory given on the command line (`--bake=DIR` after
## `--`), not shipped in the .pck; Discovery mode is not considered (the plans do not read it). Main thread only.

const ARG: String = "--bake="

var dir: String = ""
## Recording (tools/bake_rooms.gd): finish() hands each plan it laid to record().
var recording: bool = false
## Checking: a plan made here is compared with the baked one (mismatched counts them), nothing written.
var checking: bool = false
var hits: int = 0
var misses: int = 0
var written: int = 0
var unbakeable: int = 0
var checked: int = 0
var mismatched: int = 0
## The band pieces written (record()), so that a bake of empty bands shows.
var pieces: int = 0

func _init(path: String) -> void:
	dir = path
	DirAccess.make_dir_recursive_absolute(dir)

## The bake the command line names, or null.
static func from_command_line() -> RoomBake:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(ARG):
			var bake := RoomBake.new(argument.trim_prefix(ARG))
			bake.checking = "--bake-check" in OS.get_cmdline_user_args()
			print("Room bake: %s%s" % [bake.dir, " (checking)" if bake.checking else ""])
			return bake
	return null

func path_of(id: String) -> String:
	return "%s/%s.bin" % [dir, id.replace(":", "_").replace("/", "_")]

## The baked plan of room `id`: {"outs": each band's "out" with its meshes found again, "arrays": the floor's or []},
## or {} where there is none.
func plan_of(id: String) -> Dictionary:
	if checking:
		return {}
	var file := FileAccess.open_compressed(path_of(id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		misses += 1
		return {}
	var data: Variant = bytes_to_var(file.get_buffer(file.get_length()))
	if not data is Array or (data as Array).size() != 2:
		misses += 1
		return {}
	var outs: Array = []
	for packed: Variant in data[0]:
		var out: Dictionary = (packed as Dictionary).duplicate()
		var adds: Array = []
		for add: Array in out["adds"]:
			var mesh: Variant = add[2]
			var found: Mesh = null
			if mesh is Array:
				found = NatureKit.mesh(str(mesh[1])) if str(mesh[0]) == "m" else NatureKit.hedge_mesh(str(mesh[1]))
				if found == null:
					misses += 1
					return {}
			var token: Variant = add[3]
			if token is Array and (token as Array).size() > 1 and token[1] is Array:
				token = (token as Array).duplicate()
				token[1] = found if found != null else mesh_named(token[1])
			adds.append([add[0], add[1], found, token, add[4], add[5]])
		out["adds"] = adds
		outs.append(out)
	hits += 1
	return {"outs": outs, "arrays": data[1]}

## A plan laid (RoomPlans.finish()): its bands' outs and its floor's arrays, written for room `id` (recording), or
## compared with the one baked (checking).
func record(id: String, outs: Array, arrays: Array) -> void:
	var packed: Array = []
	for out: Dictionary in outs:
		var adds: Array = []
		for add: Array in out["adds"]:
			var mesh: Mesh = add[2]
			var piece: String = str(add[0])
			var named: Variant = null
			var token: Variant = add[3]
			# A material's token holds the mesh it reads its surface from (BandKit.token_*()): named as the piece's.
			if token is Array and (token as Array).size() > 1 and token[1] is Mesh:
				var token_mesh: Variant = name_of(token[1], piece)
				if token_mesh == null:
					unbakeable += 1
					return
				token = (token as Array).duplicate()
				token[1] = token_mesh
			if mesh != null:
				named = name_of(mesh, piece)
				if named == null:
					unbakeable += 1
					if unbakeable <= 5:
						print("Room bake: %s not baked: piece %s role %s mesh %s %s" % [id, piece, add[1], mesh.get_class(), mesh.resource_path])
					return
			if not plain(token):
				unbakeable += 1
				if unbakeable <= 5:
					print("Room bake: %s not baked: piece %s token %s" % [id, str(add[0]), str(token)])
				return
			adds.append([add[0], add[1], named, token, add[4], add[5]])
			pieces += 1
		packed.append({"adds": adds, "depth": out["depth"], "missed": false})
	var bytes: PackedByteArray = var_to_bytes([packed, arrays])
	if checking:
		var file := FileAccess.open_compressed(path_of(id), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		if file == null:
			return
		checked += 1
		if file.get_buffer(file.get_length()) != bytes:
			mismatched += 1
			if mismatched <= 10:
				print("Room bake: %s planned here differs from its bake" % id)
		return
	var file := FileAccess.open_compressed(path_of(id), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if file == null:
		return
	file.store_buffer(bytes)
	written += 1

## A kit mesh's name, ["m", piece] or ["h", piece], or null where it is neither of the piece's.
static func name_of(mesh: Mesh, piece: String) -> Variant:
	if NatureKit.mesh(piece) == mesh:
		return ["m", piece]
	if NatureKit.hedge_mesh(piece) == mesh:
		return ["h", piece]
	return null

## The kit mesh a name (name_of()) stands for.
static func mesh_named(named: Array) -> Mesh:
	return NatureKit.mesh(str(named[1])) if str(named[0]) == "m" else NatureKit.hedge_mesh(str(named[1]))

## Whether a value holds no object (what var_to_bytes() keeps as it is).
static func plain(value: Variant) -> bool:
	if value is Object:
		return value == null
	if value is Array:
		for item: Variant in value:
			if not plain(item):
				return false
	elif value is Dictionary:
		for key: Variant in value:
			if not plain(key) or not plain((value as Dictionary)[key]):
				return false
	return true
