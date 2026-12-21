extends SceneTree
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
var last: float = 0.0

func mark(what: String) -> void:
	var now: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	print("FACTMEM %-46s static %.0f MB (%+.0f) t=%d ms" % [what, now, now - last, Time.get_ticks_msec()])
	last = now

func shared(pool: Dictionary, value: Dictionary) -> Dictionary:
	var kept: Variant = pool.get(value)
	if kept != null:
		return kept
	value.make_read_only()
	pool[value] = value
	return value

func _initialize() -> void:
	var loaded: BakedMapLoad.Loaded = HeadlessWorld.load(HeadlessWorld.require(), HeadlessWorld.layers())
	if not loaded.error.is_empty():
		print(loaded.error); quit(1); return
	var map: MapCatalogue = loaded.catalogue
	var ids: Array[String] = []
	for id: String in map.rooms:
		if map.drawn(id):
			ids.append(id)
	ShellFacts.of(map, loaded.overlay, ids[0], null)
	mark("map loaded, %d rooms drawn" % ids.size())
	var made: Array[ShellFacts] = []
	made.resize(ids.size())
	FanOut.run(func(k: int) -> void: made[k] = ShellFacts.of(map, loaded.overlay, ids[k], null), ids.size(), "facts")
	mark("facts made")
	var again: Array[ShellFacts] = []
	again.resize(2000)
	for k: int in 2000:
		again[k] = ShellFacts.of(map, loaded.overlay, ids[k * 7], null)
	for part: String in ["floor", "own", "entry", "across", "sides", "known"]:
		var pool: Dictionary = {}
		var asked: int = 0
		var at: int = Time.get_ticks_usec()
		for facts: ShellFacts in made:
			match part:
				"floor": facts.floor = shared(pool, facts.floor); asked += 1
				"own": facts.own = shared(pool, facts.own); asked += 1
				"known":
					for side: int in 4: facts.known[side] = shared(pool, facts.known[side]); asked += 1
				_:
					for side: int in 4:
						if bool(facts.sides[side][ShellFacts.SEGMENTED]):
							continue
						asked += 1
						if part == "sides": facts.sides[side] = shared(pool, facts.sides[side])
						else: facts.sides[side][part] = shared(pool, facts.sides[side][part])
		var took: float = (Time.get_ticks_usec() - at) / 1000.0
		var distinct: int = pool.size()
		pool = {}
		mark("%s: %d of %d distinct, %.0f ms" % [part, distinct, asked, took])
	var wrong: int = 0
	for k: int in 2000:
		var a: ShellFacts = again[k]
		var b: ShellFacts = made[k * 7]
		if a.sides != b.sides or a.known != b.known or a.floor != b.floor or a.own != b.own:
			wrong += 1
	print("FACTMEM unequal after sharing: %d of 2000" % wrong)
	print("FACTMEM a side: " + JSON.stringify(made[5000].sides[0]).left(900))
	print("FACTMEM a known: " + JSON.stringify(made[5000].known[0]).left(900))
	print("FACTMEM floor/own: " + JSON.stringify([made[5000].floor, made[5000].own]).left(900))
	quit(0)
