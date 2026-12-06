# tier: fast
extends "res://tests/test_support.gd"

# The barriers' meshes made ahead (FEAT.91 package 3, BarrierPreload), no map: run inline (the headless display), the preload
# takes every barrier piece, crown, mass and generated stem into its cache, and each is the mesh the on-demand path makes (the
# same functions, NatureKit.from_scene(), crown_of(), clump_of(), GrowthStems.make()): surfaces, vertices, bounds, material.
# A mesh a room made first is kept (adopt() takes none twice). The worker itself runs only with a renderer (the probes).
#
#   ./run.sh --headless --script tests/barrier_preload_smoke.gd

var failed: bool = false

## A mesh's shape in words, for comparing two makings.
func shape_of(mesh: Mesh) -> String:
	if mesh == null:
		return "null"
	var words: PackedStringArray = [str(mesh.get_surface_count()), str(mesh.get_aabb())]
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(surface)
		# A rock's materials are made anew at each making (NatureKit.as_rock()): compared by what they are.
		var material := mesh.surface_get_material(surface) as BaseMaterial3D
		var said: String = "%s %s %s %s" % [material.resource_name, material.albedo_color, material.albedo_texture, material.get_meta("detail", "")] \
				if material != null else str(mesh.surface_get_material(surface))
		words.append("%d/%s" % [(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), said])
	return " ".join(words)

## How many of the preload's meshes are in their caches: barrier pieces, hedge crowns, masses and stems.
func cached_count() -> int:
	var count: int = 0
	for piece: String in NatureKit.barrier_pieces():
		var path: String = NatureKit.path_of(piece)
		if not path.is_empty() and ResourceLoader.exists(path) and NatureKit.cached(piece):
			count += 1
	for piece: String in NatureKit.HEDGE_CROWNS:
		count += int(NatureKit.crown_cached(piece))
	for name: String in NatureKit.HEDGE_MASSES:
		count += int(NatureKit.clump_cached(name))
	for kind: String in GrowthStems.KINDS:
		for variant: int in range(GrowthStems.VARIANTS):
			count += int(MaterialLibrary.shapes().has_built(GrowthStems.key_of(kind, variant)))
	return count

func run() -> void:
	# One piece made before: the preload keeps it.
	var first: Mesh = NatureKit.mesh("bush")
	# In a shared Godot (run_all.sh packs tests into one) the tests before this one may have made some of these meshes
	# already, so how many the preload makes is not fixed (FIX.319: "made 32" late on a busy run). The rule: it makes
	# exactly those not made yet, and each is taken.
	var before: int = cached_count()
	var ahead := BarrierPreload.new()
	ahead.enabled = true
	ahead.threaded = false
	ahead.poll()
	check(ahead.done, "the preload ran inline")
	var counts: Dictionary = ahead.counters()
	var after: int = cached_count()
	print("preload: %s; cached before %d, after %d" % [counts, before, after])
	check(after > 40, "the barriers' meshes are all made: %d" % after)
	check_eq(int(counts["made"]), after - before, "the preload made exactly those not made before: %s" % counts)
	check_eq(int(counts["adopted"]), int(counts["made"]), "each mesh made was taken (no room made it meanwhile): %s" % counts)
	check(is_same(NatureKit.mesh("bush"), first), "a mesh made before the preload is kept")
	for piece: String in NatureKit.barrier_pieces():
		var path: String = NatureKit.path_of(piece)
		if path.is_empty() or not ResourceLoader.exists(path):
			continue
		check(NatureKit.cached(piece), "%s: made ahead" % piece)
		var fresh: Mesh = NatureKit.from_scene(load(ModelTextures.resolve(path)) as PackedScene, NatureKit.entry_of(piece))
		check_eq(shape_of(NatureKit.mesh(piece)), shape_of(fresh), "%s: the same mesh" % piece)
	for piece: String in NatureKit.HEDGE_CROWNS:
		if NatureKit.mesh(piece) != null:
			check(NatureKit.crown_cached(piece), "crown %s: made ahead" % piece)
			check_eq(shape_of(NatureKit.crown(piece)), shape_of(ModelSet.crown_of(NatureKit.mesh(ModelSet.crown_source(piece)), piece)), "crown %s: the same" % piece)
	for name: String in NatureKit.HEDGE_MASSES:
		check(NatureKit.clump_cached(name), "mass %s: made ahead" % name)
		var leaves: Dictionary = {}
		for part: Array in NatureKit.HEDGE_MASSES[name]:
			var piece: String = part[0]
			leaves[piece] = NatureKit.crown(piece) if piece in NatureKit.HEDGE_CROWNS else NatureKit.mesh(piece)
		check_eq(shape_of(NatureKit.clump(name)), shape_of(NatureKit.clump_of(name, leaves)), "mass %s: the same" % name)
	for kind: String in GrowthStems.KINDS:
		for variant: int in range(GrowthStems.VARIANTS):
			var key: String = GrowthStems.key_of(kind, variant)
			check(MaterialLibrary.shapes().has_built(key), "%s: made ahead" % key)
			check_eq(shape_of(GrowthStems.mesh(kind, variant)), shape_of(GrowthStems.make(kind, key, MaterialLibrary.standard(GrowthStems.BARK))),
				"%s: the same" % key)
	# Their pipelines are the warm-up's: every surface of them, as a barrier draws it (the palette shader, BarrierBatch), is a
	# shipped kind (ShaderWarmup.SHIPPED), so no barrier compiles a pipeline in the frame it is first shown.
	var shipped: Dictionary = {}
	for kind: Dictionary in ShaderWarmup.read_file(ShaderWarmup.SHIPPED):
		shipped[ShaderWarmup.kind_id(kind)] = true
	var drawn: Array[Mesh] = []
	for piece: String in NatureKit.barrier_pieces():
		if NatureKit.cached(piece):
			drawn.append(NatureKit.mesh(piece))
	for name: String in NatureKit.HEDGE_MASSES:
		drawn.append(NatureKit.clump(name))
	for kind: String in GrowthStems.KINDS:
		drawn.append(GrowthStems.mesh(kind, 0))
	for mesh: Mesh in drawn:
		var array := mesh as ArrayMesh
		for surface: int in range(array.get_surface_count() if array != null else 0):
			var kind: Dictionary = {"m": ShaderWarmup.PALETTE, "f": array.surface_get_format(surface) & ShaderWarmup.FORMAT_BITS,
				"p": array.surface_get_primitive_type(surface), "i": false}
			check(shipped.has(ShaderWarmup.kind_id(kind)), "%s surface %d: kind %s shipped for the warm-up" % [mesh.resource_name, surface, kind])
	# Polled again: nothing more.
	ahead.poll()
	check_eq(int(ahead.counters()["made"]), int(counts["made"]), "the preload runs once")
	if not failed:
		print("PASS: barrier preload: every barrier mesh made ahead, the same as made on demand")
	end_test(1 if failed else 0)
