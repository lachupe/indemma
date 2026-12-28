class_name PerformanceSwitches
extends RefCounted

const AUTO_SKIP: String = "INDEMMA_AUTO_SKIP_PREPARATION"
const CFG: String = RendererChoice.CFG
const SECTION: String = "performance"
const PREPARE_WORLD: String = "prepare_world"
const PREPARE_WALL_FACTS: String = "prepare_wall_facts"
const PREPARE_PIECES: String = "prepare_pieces"
const PREPARE_COVER: String = "prepare_cover"
const PREPARE_FACES: String = "prepare_faces"
const PREPARE_PROPS: String = "prepare_props"
const WORLD_MB: int = 1100
const SWITCHES: Array[Dictionary] = [
	{"key": PREPARE_WORLD, "ram_mb": WORLD_MB, "depends_on": "room data",
		"name": "Prepare the whole world at start", "default": true, "env": "INDEMMA_PREPARE_WORLD",
		"words": "Makes every room's floors, dressing and cave shells once while the loading screen stands, and keeps them"
			+ " in memory (about 1.1 GB). With limited RAM, Auto prepares nearby rooms first. Takes effect at the next start."},
	{"key": PREPARE_WALL_FACTS, "ram_mb": 80, "depends_on": "wall count",
		"name": "Prepare the walls' facts at start", "default": true, "env": "INDEMMA_PREPARE_WALL_FACTS",
		"words": "Works out what every room's walls are made of while the loading screen stands, and keeps it (an estimated 80 MB,"
			+ " 13-22 s more loading); saves about 0.4 ms a room when it is built. Takes effect at the next start."},
	{"key": PREPARE_PIECES, "ram_mb": -1, "depends_on": "unique side pieces",
		"name": "Make the side pieces at start", "default": true, "env": "INDEMMA_PREPARE_PIECES",
		"words": "Makes every wall piece, cave formation, door leaf, door cover and cloth once while the loading screen stands,"
			+ " instead of when a room first shows one. Takes effect at the next start."},
	{"key": PREPARE_COVER, "ram_mb": -1, "depends_on": "worker queue and tuft density",
		"name": "Lay the ground cover on worker threads", "default": true, "env": "INDEMMA_PREPARE_COVER",
		"words": "Works out where every tuft, stone and plant of the ground cover stands, and its shape, on worker threads"
			+ " ahead of the player; the main thread only hands the finished batches to the renderer. Takes effect at the next start."},
	{"key": PREPARE_FACES, "ram_mb": -1, "depends_on": "requires prepare_world and depends on cliff count",
		"name": "Make the rock faces at start", "default": true, "env": "INDEMMA_PREPARE_FACES",
		"words": "Works out every rock face and cliff between rooms on worker threads while the loading screen stands, with"
			+ " the whole world prepared; a room then only hands its faces to the renderer. Takes effect at the next start."},
	{"key": PREPARE_PROPS, "ram_mb": 30, "depends_on": "unique prop geometry",
		"name": "Prepare the props at start", "default": true, "env": "INDEMMA_PREPARE_PROPS",
		"words": "Makes every prop the world names once while the loading screen stands: each made-in-code prop (signs,"
			+ " fingerposts, racks, bridges) as a few merged meshes, and each prop model's mesh (about 30 MB and 5 s more"
			+ " loading); rooms then place copies. Takes effect at the next start."},
]

static func row(key: String) -> Dictionary:
	for each: Dictionary in SWITCHES:
		if each["key"] == key:
			return each
	return {}

static func default_of(key: String) -> bool:
	return bool(row(key).get("default", false))

static func stored(key: String, path: String = CFG) -> bool:
	var value: Variant = RendererChoice._open(path).get_value(SECTION, key, default_of(key))
	return value if value is bool else default_of(key)

static func asked(key: String) -> String:
	var argument: String = "--%s=" % key.replace("_", "-")
	for each: String in OS.get_cmdline_user_args():
		if each.begins_with(argument):
			return each.trim_prefix(argument)
	return OS.get_environment(str(row(key).get("env", "")))

static func live(key: String) -> bool:
	var word: String = asked(key)
	if word in ["1", "on"]:
		return true
	if word in ["0", "off"]:
		return false
	var automatic: bool = default_of(key) and key not in OS.get_environment(AUTO_SKIP).split(",", false)
	var value: Variant = ProjectSettings.get_setting("%s/%s" % [SECTION, key], automatic)
	return value if value is bool else default_of(key)

static func write(key: String, on: bool, path: String = CFG) -> bool:
	if row(key).is_empty():
		return false
	var file: ConfigFile = RendererChoice._open(path)
	file.set_value(SECTION, key, on)
	if file.save(path) != OK:
		return false
	if path == CFG:
		ProjectSettings.set_setting("%s/%s" % [SECTION, key], on)
	return stored(key, path) == on

static func forget(key: String, path: String = CFG) -> void:
	if path == CFG:
		ProjectSettings.set_setting("%s/%s" % [SECTION, key], null)
	if not FileAccess.file_exists(path):
		return
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	if file.has_section_key(SECTION, key):
		file.erase_section_key(SECTION, key)
		if file.get_sections().is_empty():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		else:
			file.save(path)

## The launcher estimates before loading. RoomFill checks the active device and remaining RAM again.
## An integrated GPU shares the optional preparation allowance with the CPU.
static func allowance_mb(available_mb: int, shared: bool) -> int:
	return maxi(0, available_mb) >> (4 if shared else 3)

static func world_share(available_mb: int, shared: bool, whole: bool, manual: bool) -> float:
	if manual or available_mb < 0:
		return 1.0 if whole else 0.0
	var share: float = clampf(float(allowance_mb(available_mb, shared)) / WORLD_MB, 0.01, 1.0)
	# If the launcher already declined the full preparation, leave the spare for other enabled work.
	return share if whole else minf(0.5, share)

static func world_manual() -> bool:
	return asked(PREPARE_WORLD) in ["0", "1", "on", "off"] or ProjectSettings.has_setting(SECTION + "/" + PREPARE_WORLD)

static func recommend(available_mb: int, current: Dictionary[String, bool], file: ConfigFile, shared: bool = false) -> Dictionary[String, bool]:
	var plan: Dictionary[String, bool] = current.duplicate()
	if available_mb < 0:
		return plan
	var left: int = allowance_mb(available_mb, shared)
	for entry: Dictionary in SWITCHES:
		var key: String = entry["key"]
		var cost: int = entry["ram_mb"]
		if cost > 0 and plan.get(key, false) and file.has_section_key(SECTION, key):
			left -= cost
	for entry: Dictionary in SWITCHES:
		var key: String = entry["key"]
		if file.has_section_key(SECTION, key) or not plan.get(key, false):
			continue
		var cost: int = entry["ram_mb"]
		if key == PREPARE_FACES and not plan.get(PREPARE_WORLD, false):
			plan[key] = false
		elif cost > 0:
			plan[key] = cost <= left
			if plan[key]:
				left -= cost
	return plan
