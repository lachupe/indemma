extends "res://bake/steps/bake_step.gd"

const SolidArrivals = preload("res://bake/wall_facts/solid_arrivals.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var map: String = argument("map")
	var out: String = argument("out")
	if map.is_empty() or out.is_empty():
		push_error("wall_facts: --map and --out are required")
		done(1)
		return
	var world: BakedWorld = BakedWorld.open(map)
	if not world.error.is_empty():
		push_error("wall_facts: %s" % world.error)
		done(1)
		return
	if not world.surface.loaded:
		push_error("wall_facts: %s" % world.surface.error)
		done(1)
		return
	var pieces: String = MapBake.in_map(world.catalogue, BakeFolder.SIDE_PIECES)
	var head: Dictionary = SolidArrivals.header(pieces)
	if head.is_empty():
		push_error("wall_facts: no side pieces read from %s" % pieces)
		done(1)
		return
	var began: int = Time.get_ticks_msec()
	world.catalogue.begin_with(UnfoundWays.new())
	var facts := WallFacts.new()
	facts.make(world.catalogue, world.overlay, SolidArrivals.keys(world.catalogue, head))
	var took: int = Time.get_ticks_msec() - began
	if not facts.left_out.is_empty():
		for id: String in facts.left_out:
			push_error("wall_facts: room %s asks %s, which the file cannot say" % [id, facts.left_out[id]])
		done(1)
		return
	var bytes: PackedByteArray = facts.bytes()
	if not write_output(out, bytes):
		done(1)
		return
	print("wall facts: %d rooms, %d arrival walls %s, %d bytes, %d ms" % [facts.columns.size(), facts.arrivals.size(), facts.arrivals, bytes.size(), took])
	done(0)
