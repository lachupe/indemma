extends SceneTree
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Packed = preload("res://tools/poc_world/packed_world.gd")
var store: WorldStorePoc
var rows: Array = []
var seen: Dictionary = {}

func heap() -> float:
	return store.heap_in_use() / 1048576.0

func weigh(name: String, value: Variant, depth: int) -> void:
	if value is Dictionary or value is Array:
		if value.is_empty(): return
		var before: float = heap()
		var copy: Variant = value.duplicate(true)
		var took: float = heap() - before
		rows.append([took, "%s (%d)" % [name, copy.size()]])
		if value is Dictionary and took > 20.0 and depth < 4:
			for key: Variant in value:
				if value.size() < 60: weigh("%s.%s" % [name, key], value[key], depth + 1)
	elif value is Object and value is RefCounted and depth < 4 and not seen.has(value.get_instance_id()):
		seen[value.get_instance_id()] = true
		for property: Dictionary in (value as Object).get_property_list():
			if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE: weigh("%s.%s" % [name, property["name"]], value.get(property["name"]), depth + 1)
		for meta: StringName in (value as Object).get_meta_list(): weigh("%s#%s" % [name, meta], value.get_meta(meta), depth + 1)

func _initialize() -> void:
	store = WorldStorePoc.new()
	var before: float = heap()
	var loaded: BakedMapLoad.Loaded = HeadlessWorld.load(HeadlessWorld.require(), HeadlessWorld.layers())
	if not loaded.error.is_empty():
		print(loaded.error); quit(1); return
	print("HOLD the loaded world, heap %+.0f MB" % (heap() - before))
	var w: Packed = Packed.pack(loaded.catalogue.rooms, false)
	var wrong: int = 0
	for n: int in w.count:
		var made: Dictionary = w.room(n)
		if made != loaded.catalogue.rooms[made["room_id"]]: wrong += 1
	print("HOLD rooms rebuilt unequal: %d of %d" % [wrong, w.count])
	weigh("catalogue", loaded.catalogue, 0)
	weigh("overlay", loaded.overlay, 0)
	weigh("loaded", loaded, 0)
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Array in rows.slice(0, 70): print("HOLD %7.1f MB  %s" % row)
	print("HOLD done")
	quit(0)
