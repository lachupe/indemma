class_name MemoryBudget
extends RefCounted

const ROOM_BYTES: int = 1153434
const SHARE_PERCENT: float = 50.0
const CEILING_GB: float = 8.0
const CEILING_ENV: String = "INDEMMA_ROOM_BUDGET_GB"
const CEILING_SETTING: String = GraphicsSettings.SECTION + "/" + GraphicsSettings.CACHE_MAX_KEY
const CEILING_ARGUMENT: String = "--cache-max="
const LOW_WATER_BYTES: int = 3 << 29
const LOW_WATER_SHARE: float = 0.05
const REFRESH_SECONDS: float = 5.0
const ROOMS_UNKNOWN: int = 450
const ROOMS_PER_ENTRY: int = 58
const ENTRIES_LEAST: int = 12
const ENTRIES_MOST: int = 48
const SETTING: String = "indemma/memory/cache_ram_mb"
const ARGUMENT: String = "--cache-ram="
const MEMINFO: String = "/proc/meminfo"
const BY_CEILING: String = "ceiling"
const BY_SHARE: String = "share"
const BY_AVAILABLE: String = "available"
const BY_LOW_WATER: String = "low water"
const BY_NOTHING: String = "unknown"
const CACHE_LEAST_BYTES: int = 4 << 30
const CACHE_MOST_BYTES: int = 8 << 30
const REQUIRED_BYTES: int = 14 << 30

static func shares_memory(adapter: int) -> bool:
	return adapter != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU

static func parse_amount(amount: Variant) -> Dictionary:
	if amount is int or amount is float:
		return {"megabytes": int(amount)} if int(amount) > 0 else {}
	var text: String = str(amount).strip_edges().replace(" ", "") if amount != null else ""
	if text.ends_with("%"):
		var share: String = text.trim_suffix("%")
		if share.is_valid_float() and share.to_float() > 0.0 and share.to_float() <= 100.0:
			return {"percent": share.to_float()}
		return {}
	text = text.to_lower().trim_suffix("mb")
	if text.is_valid_float() and text.to_float() >= 1.0:
		return {"megabytes": int(text.to_float())}
	return {}

static func ceiling_bytes(from_env: String = "", lower_mb: Variant = 0) -> int:
	var text: String = from_env.strip_edges()
	var gigabytes_set: float = text.to_float() if text.is_valid_float() and text.to_float() > 0.0 else CEILING_GB
	var ceiling: int = int(gigabytes_set * 1073741824.0)
	var lower: Dictionary = parse_amount(lower_mb)
	if lower.has("megabytes"):
		ceiling = mini(ceiling, int(lower["megabytes"]) << 20)
	return ceiling

static func plan(physical: int, available: int, amount: Variant = "", ceiling: int = -1, held: int = 0,
		own_swap: int = -1) -> Dictionary:
	if ceiling < 0:
		ceiling = ceiling_bytes()
	var set_to: Dictionary = parse_amount(amount)
	var percent: float = float(set_to.get("percent", SHARE_PERCENT))
	var share: int = -1
	if set_to.has("megabytes"):
		share = int(set_to["megabytes"]) << 20
		percent = -1.0
	elif physical > 0:
		share = int(physical * (percent / 100.0))
	@warning_ignore("integer_division")
	var half: int = (available + maxi(held, 0)) / 2 if available > 0 else -1
	var bytes: int = ceiling
	var limit: String = BY_CEILING
	if share < 0 and half < 0:
		bytes = mini(ceiling, ROOMS_UNKNOWN * ROOM_BYTES)
		limit = BY_NOTHING
	if share >= 0 and share < bytes:
		bytes = share
		limit = BY_SHARE
	if half >= 0 and half < bytes:
		bytes = half
		limit = BY_AVAILABLE
	if available > 0:
		var above_mark: int = maxi(held, 0) + maxi(available - low_water(physical), 0)
		if above_mark < bytes:
			bytes = above_mark
			limit = BY_LOW_WATER
	var mark: int = low_water(physical)
	var low: bool = (available > 0 and available < mark) or (own_swap > mark and available > 0 and available < 2 * mark)
	@warning_ignore("integer_division")
	var rooms: int = bytes / ROOM_BYTES
	return {"bytes": bytes, "held": maxi(held, 0), "limit": limit, "share": share, "percent": percent,
		"by_hand": not set_to.is_empty(), "ceiling": ceiling, "half": half, "low": low, "rooms": rooms,
		"own_swap": own_swap}

static func caches(physical: int, free: int) -> Dictionary:
	@warning_ignore("integer_division")
	var each: int = clampi(free / 4, CACHE_LEAST_BYTES, CACHE_MOST_BYTES) if free > 0 else CACHE_LEAST_BYTES
	return {"rooms": each, "under": physical > 0 and physical < REQUIRED_BYTES}

static func low_water(physical: int) -> int:
	return maxi(LOW_WATER_BYTES, int(maxi(physical, 0) * LOW_WATER_SHARE))

static func apply(cache: FrameCache, facts: Dictionary) -> Dictionary:
	var before: int = cache.rooms_most
	var evicted: int = cache.evicted
	var rooms: int = int(facts.get("rooms", 0))
	cache.set_budget(entries_for(rooms), rooms)
	var low: bool = bool(facts.get("low", false))
	if low:
		cache.evict_unpinned()
	return {"rooms": before, "shrunk": rooms < before, "evicted": cache.evicted - evicted, "low": low}

static func entries_for(rooms: int) -> int:
	@warning_ignore("integer_division")
	return clampi(rooms / ROOMS_PER_ENTRY, ENTRIES_LEAST, ENTRIES_MOST)

static func meminfo_available(text: String) -> int:
	for line: String in text.split("\n"):
		if line.begins_with("MemAvailable:"):
			var parts: PackedStringArray = line.split(" ", false)
			if parts.size() >= 2 and parts[1].is_valid_int():
				return parts[1].to_int() << 10
	return -1

static func available_bytes() -> Dictionary:
	var file := FileAccess.open(MEMINFO, FileAccess.READ)
	if file != null:
		var from_proc: int = meminfo_available(file.get_buffer(8192).get_string_from_utf8())
		if from_proc > 0:
			return {"bytes": from_proc, "source": "MemAvailable"}
	var engine: int = int(OS.get_memory_info().get("available", -1))
	return {"bytes": engine, "source": "OS.get_memory_info"} if engine > 0 else {"bytes": -1, "source": "unknown"}

static func amount_set() -> Variant:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(ARGUMENT):
			return argument.trim_prefix(ARGUMENT)
	return ProjectSettings.get_setting(SETTING, "")

static func ceiling_set() -> Variant:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(CEILING_ARGUMENT):
			return argument.trim_prefix(CEILING_ARGUMENT)
	return ProjectSettings.get_setting(CEILING_SETTING, 0)

static func read(held_rooms: int = 0, environment: Dictionary = {}) -> Dictionary:
	var physical: int = int(OS.get_memory_info().get("physical", -1))
	var available: Dictionary = available_bytes()
	var adapter: int = RenderingServer.get_video_adapter_type()
	var from_env: String = str(environment[CEILING_ENV]) if environment.has(CEILING_ENV) else OS.get_environment(CEILING_ENV)
	var game: Dictionary = ProcessMemory.read()
	var rss: int = TypedRead.int_of(game, "rss_mb", -1)
	var swapped: int = TypedRead.int_of(game, "swap_mb", -1)
	var own: int = ((rss + maxi(swapped, 0)) << 20) if rss >= 0 else -1
	var held: int = maxi(held_rooms, 0) * ROOM_BYTES
	var sizes: Dictionary = caches(physical, int(available["bytes"]) + maxi(own, held))
	var set_ceiling: int = ceiling_bytes("", ceiling_set())
	var by_env: bool = not from_env.strip_edges().is_empty()
	var ceiling: int = ceiling_bytes(from_env, ceiling_set()) if by_env \
		else mini(maxi(set_ceiling, CACHE_LEAST_BYTES), int(sizes["rooms"]))
	var facts: Dictionary = plan(physical, int(available["bytes"]), amount_set(), ceiling, held,
		(swapped << 20) if swapped >= 0 else -1)
	facts.merge({"own": own, "rooms_cache": int(sizes["rooms"]),
		"under": bool(sizes["under"]), "raised_from": set_ceiling if not by_env and set_ceiling < CACHE_LEAST_BYTES else -1, "physical": physical, "available": int(available["bytes"]), "source": str(available["source"]),
		"adapter": adapter, "shared": shares_memory(adapter), "entries": entries_for(int(facts["rooms"])),
		"video_used": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))})
	return facts

static func words(facts: Dictionary) -> String:
	var rooms: int = int(facts.get("rooms", 0))
	var physical: int = int(facts.get("physical", -1))
	var percent: float = float(facts.get("percent", -1.0))
	var setting: String = ("%s %% of %s GB RAM" % [String.num(percent, 1).trim_suffix(".0"), gigabytes(physical)]) if percent >= 0.0 \
		else "%d MB" % (int(facts.get("share", 0)) >> 20)
	if bool(facts.get("by_hand", false)):
		setting += " set by hand"
	var ceiling: String = "ceiling %s GB" % gigabytes(int(facts.get("ceiling", 0)))
	var half: int = int(facts.get("half", -1))
	var free: String = "half of what is available is %s GB" % gigabytes(half)
	var applied: String
	var others: Array[String] = []
	match str(facts.get("limit", BY_NOTHING)):
		BY_CEILING:
			applied = "the ceiling, %s or cache_max_mb" % CEILING_ENV
			others = ["setting " + setting, free]
		BY_SHARE:
			applied = setting
			others = [ceiling, free]
		BY_AVAILABLE:
			applied = "half of the %s GB available" % gigabytes(half * 2)
			others = ["setting " + setting, ceiling]
		BY_LOW_WATER:
			applied = "%s: what is held and the RAM available above the mark" % BY_LOW_WATER
			others = ["setting " + setting, ceiling, free]
		_:
			return "cache: the machine's RAM is not told, about %d rooms" % rooms
	if half < 0:
		others.erase(free)
	var low_words: String = ""
	if bool(facts.get("low", false)):
		low_words = "; the game's own swap is over the low-water mark and the RAM available near it" \
			if TypedRead.int_of(facts, "own_swap", -1) > low_water(physical) else "; the RAM available is under the low-water mark"
	return "cache: %s GB (%s; %s), about %d rooms%s%s" % [gigabytes(int(facts.get("bytes", 0))), applied, ", ".join(others), rooms,
		low_words, caches_words(facts)]

static func caches_words(facts: Dictionary) -> String:
	if not facts.has("rooms_cache"):
		return ""
	var applied: int = int(facts.get("bytes", 0))
	var sized: int = int(facts["rooms_cache"])
	var said: String = "; rooms cache %s GB; every model kept, no limit" % gigabytes(applied)
	if applied < sized:
		said += " (sized %s GB, lowered by %s)" % [gigabytes(sized), str(facts.get("limit", BY_NOTHING))]
	var raised: int = TypedRead.int_of(facts, "raised_from", -1)
	if raised >= 0:
		said += "; cache_max_mb %d MB raised to the %s GB floor (ADR 0404)" % [raised >> 20, gigabytes(CACHE_LEAST_BYTES)]
	if bool(facts.get("under", false)):
		said += "; under the memory requirement of %s GB RAM" % gigabytes(REQUIRED_BYTES)
	return said

static func gigabytes(bytes: int) -> String:
	return "%.1f" % (bytes / 1073741824.0) if bytes > 0 else "0.0"
