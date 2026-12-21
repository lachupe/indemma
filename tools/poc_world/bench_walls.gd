extends SceneTree
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const SIDE_READS: Array[String] = ["kind", "cave", "kit", "opening", "mouth", "building", "wide", "door", "entry", "faces", "away", "across", "nobody"]

var store: WorldStorePoc
var sums: Dictionary = {}

class Walls:
	var shapes: Array[Dictionary] = []
	var side := PackedInt32Array()
	var floors: Array[Dictionary] = []
	var floor_at := PackedInt32Array()
	var owns: Array[Dictionary] = []
	var own_at := PackedInt32Array()
	var along := PackedFloat64Array()
	var toward := PackedVector3Array()
	var partner := PackedInt32Array()
	var beside_from := PackedInt32Array([0])
	var beside := PackedInt32Array()
	var target_from := PackedInt32Array([0])
	var target := PackedInt32Array()

	static func pool(into: Array[Dictionary], at: Dictionary, value: Dictionary) -> int:
		if at.has(value): return at[value]
		at[value] = into.size()
		into.append(value.duplicate(true))
		return into.size() - 1

	func take(all: Array[ShellFacts]) -> void:
		var shape_at: Dictionary = {}
		var floor_of: Dictionary = {}
		var own_of: Dictionary = {}
		for facts: ShellFacts in all:
			floor_at.append(Walls.pool(floors, floor_of, facts.floor))
			own_at.append(Walls.pool(owns, own_of, facts.own))
			for k: int in 4:
				side.append(Walls.pool(shapes, shape_at, facts.sides[k]))
				var known: Dictionary = facts.known[k]
				along.append(known["along"])
				toward.append(known["toward"])
				partner.append(int(known["partner"]) if not str(known["partner"]).is_empty() else -1)
				for id: Variant in known["beside"]: beside.append(int(str(id)))
				beside_from.append(beside.size())
				for id: Variant in known["targets"]: target.append(int(str(id)))
				target_from.append(target.size())

	func ids(list: PackedInt32Array, from: int, to: int) -> Array:
		var out: Array = []
		for k: int in range(from, to): out.append(str(list[k]))
		return out

	func known(room: int) -> Array[Dictionary]:
		var lists: Array = []
		for k: int in 4: lists.append(ids(beside, beside_from[room * 4 + k], beside_from[room * 4 + k + 1]))
		var out: Array[Dictionary] = []
		for k: int in 4:
			var at: int = room * 4 + k
			out.append({"beside": lists[k], "lists": lists, "targets": ids(target, target_from[at], target_from[at + 1]),
				"partner": str(partner[at]) if partner[at] >= 0 else "", "along": along[at], "toward": toward[at]})
		return out

func say(text: String) -> void:
	print("WALLS " + text)

func held(what: String, before: Array) -> Array:
	var now: Array = [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, store.heap_in_use() / 1048576.0]
	if not before.is_empty():
		say("%-46s Godot counts %+8.1f MB, heap %+8.1f MB" % [what, now[0] - before[0], now[1] - before[1]])
	return now

func timed(what: String, ops: int, job: Callable) -> void:
	var took: Array[float] = []
	var answer: Variant
	for k: int in 15:
		var at: int = Time.get_ticks_usec()
		answer = job.call()
		took.append(Time.get_ticks_usec() - at)
	took.sort()
	var group: String = what.get_slice("|", 0)
	var same: String = "" if not sums.has(group) or sums[group] == answer else "  DIFFERENT ANSWER %s, not %s" % [answer, sums[group]]
	if not sums.has(group): sums[group] = answer
	say("%-34s %9.1f ns an op   best %8.2f ms  median %8.2f ms%s" % [what, took[0] * 1000.0 / ops, took[0] / 1000.0, took[7] / 1000.0, same])

func plain(value: Variant) -> Variant:
	if value is Array:
		var out: Array = []
		for each: Variant in value: out.append(plain(each))
		return out
	if value is Dictionary:
		var out: Dictionary = {}
		for key: Variant in value: out[str(key)] = plain(value[key])
		return out
	return value

func _initialize() -> void:
	store = WorldStorePoc.new()
	var loaded: BakedMapLoad.Loaded = HeadlessWorld.load(HeadlessWorld.require(), HeadlessWorld.layers())
	if not loaded.error.is_empty():
		print(loaded.error); quit(1); return
	var map: MapCatalogue = loaded.catalogue
	var ids: Array[String] = []
	for id: String in map.rooms:
		if map.drawn(id): ids.append(id)
	for k: int in 5000: ShellFacts.of(map, loaded.overlay, ids[k * 5], null)
	var before: Array = held("", [])
	var made: Array[ShellFacts] = []
	made.resize(ids.size())
	var at: int = Time.get_ticks_msec()
	FanOut.run(func(k: int) -> void: made[k] = ShellFacts.of(map, loaded.overlay, ids[k], null), ids.size(), "facts")
	say("working the facts out: %d ms for %d rooms" % [Time.get_ticks_msec() - at, ids.size()])
	before = held("today: a record a room", before)
	at = Time.get_ticks_msec()
	var walls := Walls.new()
	walls.take(made)
	say("packing %d ms; %d side shapes, %d floors, %d looks" % [Time.get_ticks_msec() - at, walls.shapes.size(), walls.floors.size(), walls.owns.size()])
	before = held("packed: shared shapes and number columns", before)
	var wrong: int = 0
	var first: String = ""
	for k: int in made.size():
		var same: bool = plain(made[k].known) == plain(walls.known(k)) and made[k].floor == walls.floors[walls.floor_at[k]] and made[k].own == walls.owns[walls.own_at[k]]
		for s: int in 4: same = same and made[k].sides[s] == walls.shapes[walls.side[k * 4 + s]]
		if not same:
			wrong += 1
			if first.is_empty(): first = "%s\n%s" % [made[k].known, walls.known(k)]
	say("rooms rebuilt unequal: %d of %d %s" % [wrong, made.size(), first.left(900)])
	var pick := PackedInt32Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k: int in 5000: pick.append(rng.randi_range(0, made.size() - 1))
	timed("a room's sides|records", 5000, func() -> int:
		var c: int = 0
		for n: int in pick:
			var facts: ShellFacts = made[n]
			for s: int in 4:
				var closed: Dictionary = facts.sides[s]
				if closed["segmented"]: continue
				for key: String in SIDE_READS:
					if closed[key]: c += 1
		return c)
	timed("a room's sides|packed", 5000, func() -> int:
		var c: int = 0
		var side: PackedInt32Array = walls.side
		var shapes: Array[Dictionary] = walls.shapes
		for n: int in pick:
			for s: int in 4:
				var closed: Dictionary = shapes[side[n * 4 + s]]
				if closed["segmented"]: continue
				for key: String in SIDE_READS:
					if closed[key]: c += 1
		return c)
	timed("a room's neighbours|records", 5000, func() -> int:
		var c: int = 0
		for n: int in pick:
			var facts: ShellFacts = made[n]
			for s: int in 4:
				for id: Variant in facts.known[s]["beside"]: c += int(str(id))
				if (facts.known[s]["toward"] as Vector3).x > 0.0: c += 1
		return c)
	timed("a room's neighbours|packed", 5000, func() -> int:
		var c: int = 0
		for n: int in pick:
			for s: int in 4:
				var k: int = n * 4 + s
				for b: int in range(walls.beside_from[k], walls.beside_from[k + 1]): c += walls.beside[b]
				if walls.toward[k].x > 0.0: c += 1
		return c)
	timed("a room's neighbours|old form rebuilt", 5000, func() -> int:
		var c: int = 0
		for n: int in pick:
			var known: Array[Dictionary] = walls.known(n)
			for s: int in 4:
				for id: Variant in known[s]["beside"]: c += int(str(id))
				if (known[s]["toward"] as Vector3).x > 0.0: c += 1
		return c)
	made.clear()
	held("today's records let go", before)
	say("done")
	quit(0)
