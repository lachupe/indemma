class_name MemoryBudget
extends RefCounted

const ROOM_BYTES: int = 1153434
const SHARE_PERCENT: float = 50.0
const NO_CEILING: int = 0x7fffffffffffffff
const CEILING_ENV: String = "INDEMMA_ROOM_BUDGET_GB"
const CEILING_SETTING: String = GraphicsSettings.SECTION + "/" + GraphicsSettings.CACHE_MAX_KEY
const CEILING_ARGUMENT: String = "--cache-max="
const LOW_WATER_BYTES: int = 3 << 29
const LOW_WATER_SHARE: float = 0.05
const REFRESH_SECONDS: float = 5.0
const ROOMS_UNKNOWN: int = 450
const ROOMS_PER_ENTRY: int = 58
const ENTRIES_LEAST: int = 12
const SETTING: String = "indemma/memory/cache_ram_mb"
const ARGUMENT: String = "--cache-ram="
const BY_CEILING: String = "ceiling"
const BY_SHARE: String = "share"
const BY_AVAILABLE: String = "available"
const BY_LOW_WATER: String = "low water"
const BY_NOTHING: String = "unknown"
const UNKNOWN_FREE_BYTES: int = 4 << 30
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
	var ceiling: int = int(text.to_float() * 1073741824.0) if text.is_valid_float() and text.to_float() > 0.0 else NO_CEILING
	var lower: Dictionary = parse_amount(lower_mb)
	if lower.has("megabytes"):
		ceiling = mini(ceiling, int(lower["megabytes"]) << 20)
	return ceiling

static func plan(physical: int, available: int, amount: Variant = "", ceiling: int = -1, held: int = 0,
		own_swap: int = -1, previous_pool: int = 0) -> Dictionary:
	if ceiling < 0:
		ceiling = ceiling_bytes()
	if available < 0:
		ceiling = mini(ceiling, UNKNOWN_FREE_BYTES)
	var set_to: Dictionary = parse_amount(amount)
	var percent: float = float(set_to.get("percent", SHARE_PERCENT))
	var share: int = -1
	if set_to.has("megabytes"):
		share = int(set_to["megabytes"]) << 20
		percent = -1.0
	elif physical > 0:
		share = int(physical * (percent / 100.0))
	var mark: int = low_water(physical)
	var low: bool = available >= 0 and (available <= mark or (own_swap > mark and available < 2 * mark))
	var pool: int = maxi(0, available + maxi(held, 0) - mark) if available >= 0 else -1
	var half: int = pool >> 1
	var loan: int = 0
	if not low and own_swap <= mark and previous_pool > 0 and half > mark and held > 0:
		loan = mini(mini(pool, previous_pool) >> 2, mini(held >> 1, half - mark))
	var bytes: int = ceiling
	var limit: String = BY_CEILING
	if share < 0 and half < 0:
		bytes = mini(ceiling, ROOMS_UNKNOWN * ROOM_BYTES)
		limit = BY_NOTHING
	if share >= 0 and share < bytes:
		bytes = share
		limit = BY_SHARE
	if half >= 0 and half + loan < bytes:
		bytes = half + loan
		limit = BY_AVAILABLE
	if low:
		bytes = 0
		limit = BY_LOW_WATER
	@warning_ignore("integer_division")
	var rooms: int = bytes / ROOM_BYTES
	return {"bytes": bytes, "held": maxi(held, 0), "limit": limit, "share": share, "percent": percent,
		"by_hand": not set_to.is_empty(), "ceiling": ceiling, "half": half, "pool": pool if not low and own_swap <= mark else 0, "loan": loan, "low": low, "rooms": rooms,
		"own_swap": own_swap, "under": physical > 0 and physical < REQUIRED_BYTES}

static func low_water(physical: int) -> int:
	return maxi(LOW_WATER_BYTES, int(maxi(physical, 0) * LOW_WATER_SHARE))

static func apply(cache: FrameCache, facts: Dictionary) -> Dictionary:
	var before: int = cache.rooms_most
	var evicted: int = cache.evicted
	var rooms: int = int(facts.get("rooms", 0))
	var low: bool = bool(facts.get("low", false))
	if low:
		cache.evict_unpinned()
	cache.set_budget(entries_for(rooms), rooms)
	return {"rooms": before, "shrunk": rooms < before, "evicted": cache.evicted - evicted, "low": low}

static func entries_for(rooms: int) -> int:
	@warning_ignore("integer_division")
	return maxi(rooms / ROOMS_PER_ENTRY, ENTRIES_LEAST)

static func meminfo_available(text: String) -> int:
	return MachineMemory.field_bytes(text, "MemAvailable")

static func available_bytes() -> Dictionary:
	var from_proc: int = meminfo_available(MachineMemory.text())
	if from_proc >= 0:
		return {"bytes": from_proc, "source": "MemAvailable"}
	var engine: int = int(OS.get_memory_info().get("available", -1))
	return {"bytes": engine, "source": "OS.get_memory_info"} if engine >= 0 else {"bytes": -1, "source": "unknown"}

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

static func read(held_rooms: int = 0, environment: Dictionary = {}, previous_pool: int = 0) -> Dictionary:
	var physical: int = int(OS.get_memory_info().get("physical", -1))
	var available: Dictionary = available_bytes()
	var adapter: int = RenderingServer.get_video_adapter_type()
	var from_env: String = str(environment[CEILING_ENV]) if environment.has(CEILING_ENV) else OS.get_environment(CEILING_ENV)
	var game: Dictionary = ProcessMemory.read()
	var rss: int = TypedRead.int_of(game, "rss_mb", -1)
	var swapped: int = TypedRead.int_of(game, "swap_mb", -1)
	var own: int = ((rss + maxi(swapped, 0)) << 20) if rss >= 0 else -1
	var held: int = maxi(held_rooms, 0) * ROOM_BYTES
	var ceiling: int = ceiling_bytes(from_env, ceiling_set())
	var free_ram: int = int(available["bytes"])
	var facts: Dictionary = plan(physical, free_ram, amount_set(), ceiling, held,
		(swapped << 20) if swapped >= 0 else -1, previous_pool)
	facts.merge({"own": own, "physical": physical, "available": free_ram, "source": str(available["source"]),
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
	var capped: int = TypedRead.int_of(facts, "ceiling", NO_CEILING)
	var half: int = TypedRead.int_of(facts, "half", -1)
	var others: Array[String] = []
	var applied: String = str(facts.get("limit", BY_NOTHING))
	if applied == BY_NOTHING:
		return "cache: the machine's RAM is not told, about %d rooms" % rooms
	if TypedRead.int_of(facts, "share", -1) >= 0:
		others.append(setting)
	if half >= 0:
		others.append("half of available plus held rooms above low water is %s GB" % gigabytes(half))
		var loan: int = TypedRead.int_of(facts, "loan")
		if loan > 0:
			others.append("up to %s GB spare" % gigabytes(loan))
	if capped != NO_CEILING:
		others.append("ceiling %s GB" % gigabytes(capped))
	var low_words: String = ""
	if bool(facts.get("low", false)):
		low_words = "; the game's own swap is over the low-water mark and the RAM available near it" \
			if TypedRead.int_of(facts, "own_swap", -1) > low_water(physical) else "; the RAM available is at or below the low-water mark"
	return "cache: %s GB (%s; %s), about %d rooms%s%s" % [gigabytes(int(facts.get("bytes", 0))), applied, ", ".join(others), rooms,
		low_words, caches_words(facts)]

static func caches_words(facts: Dictionary) -> String:
	if not facts.has("source"):
		return ""
	var applied: int = int(facts.get("bytes", 0))
	var said: String = "; rooms cache %s GB; every model kept, no limit" % gigabytes(applied)
	if bool(facts.get("under", false)):
		said += "; under the memory requirement of %s GB RAM" % gigabytes(REQUIRED_BYTES)
	return said

static func gigabytes(bytes: int) -> String:
	return "%.1f" % (bytes / 1073741824.0) if bytes > 0 else "0.0"
