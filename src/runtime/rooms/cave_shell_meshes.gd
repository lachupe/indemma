class_name CaveShellMeshes
extends RefCounted

const FLOOR: int = 0
const WALLS: int = 1
const TOP: int = 2
const HIGH: int = 3
const DARK: int = 4
const BED: int = 5
const END: int = 6
const END_HIGH: int = 7
const LAID: Array[String] = ["paving", "flags", "setts", "gravel", "sand", "rushes", "broken_flags", "marble", "planks", "earth", "dwarven_tiles", "dwarven_grand",
	"ruby", "homes", "shrine", "market", "temple", "temple_panels"]
const LAID_FROM: int = 8
const LAID_KEY: String = "cave|floor "
const CUSTOM_PARTS: int = TileStore.MOST_LAYERS >> 2
const BATCH_OF: Dictionary[String, int] = {"cave|floor": FLOOR, "cave|walls": WALLS, "cave|top": TOP, "cave|high": HIGH, "cave|dark": DARK, "cave|bed": BED, "cave|end": END, "cave|end_high": END_HIGH}

static func batch_of(key: String) -> int:
	if key.begins_with(LAID_KEY):
		var at: int = LAID.find(key.trim_prefix(LAID_KEY))
		return LAID_FROM + at if at >= 0 else -1
	return BATCH_OF.get(key, -1)

static func laid_of(batch: int) -> String:
	return LAID[batch - LAID_FROM] if batch >= LAID_FROM and batch < LAID_FROM + LAID.size() else ""

static func is_floor(batch: int) -> bool:
	return batch == FLOOR or batch >= LAID_FROM

static func add_batch(mesh: ArrayMesh, arrays: Array) -> void:
	var format: int = 0
	for part: int in CUSTOM_PARTS:
		if arrays[Mesh.ARRAY_CUSTOM0 + part] != null:
			format |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + part * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)

static func batches_of(store: TileStore, row: Array) -> Array:
	var out: Array = []
	for one: Array in (store.tile_at(row).get(TileStore.GEOMETRY, {}) as Dictionary).get("batches", []):
		var batch: int = batch_of(store.material_key(int(one[1])))
		if batch < 0:
			store.fault("a batch of a material the cave shell does not draw")
			continue
		out.append([batch, one[2]])
	return out

static func meshes_of(batches: Array) -> Array:
	var seen := ArrayMesh.new()
	var within := ArrayMesh.new()
	var seen_batches := PackedInt32Array()
	var within_batches := PackedInt32Array()
	for one: Array in batches:
		var batch: int = one[0]
		var inside: bool = batch == HIGH or batch == DARK or batch == END_HIGH
		add_batch(within if inside else seen, one[1])
		(within_batches if inside else seen_batches).append(batch)
	return [[seen, seen_batches], [within, within_batches]]
