class_name CaveShellMeshes
extends RefCounted
const LapSpy_cave_shell_meshes = preload("res://tools/lap_spy.gd")

const FLOOR: int = 0
const WALLS: int = 1
const TOP: int = 2
const HIGH: int = 3
const DARK: int = 4
const BED: int = 5
const END: int = 6
const END_HIGH: int = 7
const CUSTOM_PARTS: int = TileStore.MOST_LAYERS >> 2
const BATCH_OF: Dictionary[String, int] = {"cave|floor": FLOOR, "cave|walls": WALLS, "cave|top": TOP, "cave|high": HIGH, "cave|dark": DARK, "cave|bed": BED, "cave|end": END, "cave|end_high": END_HIGH}

static func add_batch(mesh: ArrayMesh, arrays: Array) -> void:
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:16")
	var format: int = 0
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:17")
	for part: int in CUSTOM_PARTS:
		LapSpy_cave_shell_meshes.lap("cave_shell_meshes:18")
		if arrays[Mesh.ARRAY_CUSTOM0 + part] != null:
			LapSpy_cave_shell_meshes.lap("cave_shell_meshes:19")
			format |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + part * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:20")
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)

static func batches_of(store: TileStore, row: Array) -> Array:
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:23")
	var out: Array = []
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:24")
	for one: Array in (store.tile_at(row).get(TileStore.GEOMETRY, {}) as Dictionary).get("batches", []):
		LapSpy_cave_shell_meshes.lap("cave_shell_meshes:25")
		var batch: int = BATCH_OF.get(store.material_key(int(one[1])), -1)
		LapSpy_cave_shell_meshes.lap("cave_shell_meshes:26")
		if batch < 0:
			LapSpy_cave_shell_meshes.lap("cave_shell_meshes:27")
			store.fault("a batch of a material the cave shell does not draw")
			LapSpy_cave_shell_meshes.lap("cave_shell_meshes:28")
			continue
		LapSpy_cave_shell_meshes.lap("cave_shell_meshes:29")
		out.append([batch, one[2]])
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:30")
	return out

static func meshes_of(batches: Array) -> Array:
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:33")
	var seen := ArrayMesh.new()
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:34")
	var within := ArrayMesh.new()
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:35")
	var seen_batches := PackedInt32Array()
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:36")
	var within_batches := PackedInt32Array()
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:37")
	for one: Array in batches:
		LapSpy_cave_shell_meshes.lap("cave_shell_meshes:38")
		var batch: int = one[0]
		LapSpy_cave_shell_meshes.lap("cave_shell_meshes:39")
		var inside: bool = batch == HIGH or batch == DARK or batch == END_HIGH
		LapSpy_cave_shell_meshes.lap("cave_shell_meshes:40")
		add_batch(within if inside else seen, one[1])
		LapSpy_cave_shell_meshes.lap("cave_shell_meshes:41")
		(within_batches if inside else seen_batches).append(batch)
	LapSpy_cave_shell_meshes.lap("cave_shell_meshes:42")
	return [[seen, seen_batches], [within, within_batches]]
