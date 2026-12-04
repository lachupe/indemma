class_name MemoryBudget
extends RefCounted

# How much memory the rooms kept built beyond need may take: the frames put away (FrameCache) with the window drawn
# and, later, the rooms built ahead of a walk (the reach preload, TODO P.13), which shares this same budget. The user:
# "By machine, I guess video RAM and RAM? I would try to preload and stream as much as possible in advance."; "Room
# budget is not quite clear for the user. Setting should take RAM value. And I would easily give like 50 percent per
# default."; "also limit the game to something like 8 GB max, the room buffer I mean"; and, of where to set that,
# "the run script".
#
# The budget is the least of three amounts of memory, and the line the start prints names the one that applied:
#   - the ceiling: 8 GB unless the environment variable INDEMMA_ROOM_BUDGET_GB says otherwise (run.sh documents it and
#     takes --room-budget-gb=N; fractions allowed). The setting `indemma/memory/cache_max_mb`, or `--cache-max=8192`
#     after `--`, can only lower it;
#   - the share: half the physical RAM for the whole game (ADR 0244: what the game holds beside its kept rooms comes off
#     it, never under FLOOR_ROOMS rooms; the game's own swap over the low-water mark is low water too) unless set, as megabytes or a share, by `indemma/memory/cache_ram_mb` (the
#     override file user://renderer.cfg can carry it, RendererChoice's file: `[indemma]`, `memory/cache_ram_mb=4096` or
#     `memory/cache_ram_mb="50%"`) or `--cache-ram=4096` / `--cache-ram=50%` after `--`, which wins over the file;
#   - the low-water bound (FEAT.149): what the cache holds plus what is available above the low-water mark, so a full
#     cache never puts the machine under the mark that makes it drop everything;
#   - half of what is available: of the RAM that can be had now and what the kept rooms hold already (which is theirs
#     to keep counting on: without it the budget would fall as the cache filled). The cache never plans to take more
#     than half of what is free.
# It is read again every few seconds while playing (MapWindow, REFRESH_SECONDS; /proc is not read every frame) and
# follows the machine both ways: where it fell the cache evicts down to it, a few nodes a frame; where the RAM
# available falls under the low-water mark (LOW_WATER_BYTES or LOW_WATER_SHARE of the physical RAM, the greater)
# everything not on the way out is dropped and freed at once; and it grows again when memory comes free. No OS limit
# is used (a cgroup's MemoryMax, ulimit): those kill the game instead of shrinking its buffer -- the user's game died
# out of memory on a 30 GB machine with no swap on 2026-10-01, beside many test runs.
#
# Rooms follow from the bytes at ROOM_BYTES a room, measured (tools/crossing_probe.gd's KEPT line, 2026-10-01, off
# screen on an RTX 3060 Ti): the world's window round Bree's gate, 286 rooms of open country, 1.11 MB a room (1.01
# of static memory and 0.10 of video memory); Bree's 69 rooms 1.09 MB (1.00 and 0.09). So 1.1 MiB. What is freed
# goes back to the engine's allocator and the video memory to the driver; the process's resident size did not fall
# in either measurement, so the RAM available to other programs rises less than what was freed.
#
# What Godot 4.7.2 tells, and what it does not (probed 2026-10-01, Linux, an RTX 3060 Ti):
#   - RAM: OS.get_memory_info() gives `physical`, `free` and `available`. On Linux `available` is the same number
#     as `free` (MemFree: 7.6 GB of 32 while /proc/meminfo's MemAvailable said 15.2 GB, the page cache being
#     reclaimable), so on Linux MemAvailable is read from /proc/meminfo instead (available_bytes()).
#   - The adapter's type: RenderingServer.get_video_adapter_type(), integrated or discrete, under Forward+ and
#     Mobile. Under Compatibility and headless it is DEVICE_TYPE_OTHER: unknown. It is told in read()'s facts and
#     changes nothing: an integrated GPU, whose video memory comes out of the same RAM, gets the same share (the
#     user's 50 %; whether it wants less is an open question (docs/current/world-streaming.md, "The memory budget")).
#   - The size of the video memory: NOT exposed. RenderingServer.get_rendering_info(RENDERING_INFO_VIDEO_MEM_USED)
#     and RenderingDevice.get_memory_usage() are what this process has allocated; get_device_total_memory() and
#     get_driver_total_memory() are the driver's allocation tracking (0 unless tracked), not the card's size;
#     limit_get() has counts and sizes of things, no memory. 1,000 rooms are about 100 MB of video memory.

## What a room kept built costs, static and video memory together: measured, 1.09-1.11 MB (the header).
const ROOM_BYTES: int = 1153434
## The share of the physical RAM given where nothing is set: "I would easily give like 50 percent per default".
const SHARE_PERCENT: float = 50.0
## The ceiling where the environment says nothing: "limit the game to something like 8 GB max, the room buffer".
const CEILING_GB: float = 8.0
## The environment variable that sets the ceiling, in GB (run.sh); the setting and the argument that can lower it.
const CEILING_ENV: String = "INDEMMA_ROOM_BUDGET_GB"
const CEILING_SETTING: String = "indemma/memory/cache_max_mb"
const CEILING_ARGUMENT: String = "--cache-max="
## Under this much RAM available -- the greater of the two -- everything not on the way out is dropped at once.
const LOW_WATER_BYTES: int = 3 << 29
const LOW_WATER_SHARE: float = 0.05
## How often the window reads the budget again while playing.
const REFRESH_SECONDS: float = 5.0
## Where the machine tells nothing of its RAM (the web): the worst before the cache, the window's 289 rooms and an
## instance left of 160.
const ROOMS_UNKNOWN: int = 450
## A cache entry for about this many rooms of budget (the design's 12 entries for 700 rooms), between the two.
const ROOMS_PER_ENTRY: int = 58
const ENTRIES_LEAST: int = 12
const ENTRIES_MOST: int = 48
const SETTING: String = "indemma/memory/cache_ram_mb"
const ARGUMENT: String = "--cache-ram="
const MEMINFO: String = "/proc/meminfo"
## Which of the three amounts the budget is (plan()'s "limit"), or that the machine told nothing.
const BY_CEILING: String = "ceiling"
const BY_SHARE: String = "share"
const BY_AVAILABLE: String = "available"
## The bound that keeps a full cache above the low-water mark (FEAT.149).
const BY_LOW_WATER: String = "low water"
## The share is the whole game's (ADR 0244): what the game holds beside its kept rooms comes off it, down to FLOOR_ROOMS.
const BY_GAME: String = "the game's share"
## The rooms the cache keeps however much the rest of the game holds (D5's "small floor of rooms"): the worst before the
## cache, the window's 289 rooms and an instance left of 160, as where the machine tells nothing.
const FLOOR_ROOMS: int = ROOMS_UNKNOWN
const BY_NOTHING: String = "unknown"

## Whether an adapter of this type (RenderingDevice.DeviceType) takes its video memory out of the RAM, or may:
## anything but a discrete card. Told in read()'s facts; the budget is the same either way.
static func shares_memory(adapter: int) -> bool:
	return adapter != RenderingDevice.DEVICE_TYPE_DISCRETE_GPU

## What an amount set means: "50%" (or "50 %") {"percent": 50.0}, "4096" or 4096 {"megabytes": 4096}; {} where it
## says nothing that can be read (empty, 0, a negative number, more than 100 %), which is the default.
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

## The ceiling in bytes: the environment's word in GB (`from_env`, "" or unreadable for CEILING_GB), which the
## setting in megabytes (`lower_mb`, 0 or less for none) can only lower.
static func ceiling_bytes(from_env: String = "", lower_mb: Variant = 0) -> int:
	var text: String = from_env.strip_edges()
	var gigabytes_set: float = text.to_float() if text.is_valid_float() and text.to_float() > 0.0 else CEILING_GB
	var ceiling: int = int(gigabytes_set * 1073741824.0)
	var lower: Dictionary = parse_amount(lower_mb)
	if lower.has("megabytes"):
		ceiling = mini(ceiling, int(lower["megabytes"]) << 20)
	return ceiling

## The plan for `physical` and `available` bytes of RAM (0 or less: unknown), the amount set (parse_amount()'s words,
## "" for the default), the ceiling (ceiling_bytes()) and the bytes the kept rooms hold now (`held`: they count as
## available to them): {"bytes" (the budget), "limit" (which amount it is: BY_CEILING, BY_SHARE, BY_AVAILABLE, BY_LOW_WATER (what is held plus what is available above the low-water mark), or
## BY_NOTHING where the machine told nothing), "share" (bytes the setting asks, -1 unknown), "percent" (the share
## asked, -1 where megabytes were), "by_hand", "ceiling", "half" (half of what is available with what is held, -1
## unknown), "low" (the RAM available is under the low-water mark), "rooms"}.
##
## `own` (bytes, -1 unknown): what the whole game holds now, resident and swapped (ProcessMemory), the kept rooms among
## it. Where it is known, the share (a percent of the RAM, the default 50 %) covers the whole game: the rooms may take
## the share less what the rest of the game holds, never under FLOOR_ROOMS (limit BY_GAME; a share set in megabytes stays
## the cache's own). "The rest of the game" is `own` less the most the rooms held this session (`held_most`, bytes,
## the caller's peak; `held` where it is less): freed rooms do not lower the resident size, so `own - held` after a
## shrink would count the freed heap as the game's and the budget could never grow back. `own_swap` (bytes, -1
## unknown): the game's own pages in swap, which MemAvailable does not count; over the low-water mark they make the
## plan `low` only while the RAM available is also short (under twice the mark): swap is not given back when RAM comes
## free, so alone it would hold the plan low, every room dropped every reading, for the rest of the session (ADR 0244).
static func plan(physical: int, available: int, amount: Variant = "", ceiling: int = -1, held: int = 0, own: int = -1,
		own_swap: int = -1, held_most: int = -1) -> Dictionary:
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
	var by_game: bool = false
	if share >= 0 and own >= 0 and not set_to.has("megabytes"):
		share = maxi(share - maxi(own - maxi(maxi(held, 0), held_most), 0), FLOOR_ROOMS * ROOM_BYTES)
		by_game = true
	@warning_ignore("integer_division")
	var half: int = (available + maxi(held, 0)) / 2 if available > 0 else -1
	var bytes: int = ceiling
	var limit: String = BY_CEILING
	if share < 0 and half < 0:
		bytes = mini(ceiling, ROOMS_UNKNOWN * ROOM_BYTES)
		limit = BY_NOTHING
	if share >= 0 and share < bytes:
		bytes = share
		limit = BY_GAME if by_game else BY_SHARE
	if half >= 0 and half < bytes:
		bytes = half
		limit = BY_AVAILABLE
	# FEAT.149: never past the mark apply() reacts to -- what the cache holds plus what is available above the mark --
	# else a full cache would put the machine under it and the next reading would evict every frame.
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
		"by_hand": not set_to.is_empty(), "ceiling": ceiling, "half": half, "low": low, "rooms": rooms, "own": own,
		"own_swap": own_swap, "held_most": maxi(held_most, maxi(held, 0))}

## The RAM available under which everything not on the way out is dropped at once.
static func low_water(physical: int) -> int:
	return maxi(LOW_WATER_BYTES, int(maxi(physical, 0) * LOW_WATER_SHARE))

## Brings a cache to a plan (plan(), read()): its budget in entries and rooms, which evicts down to it where it fell,
## the nodes freed a few a frame by the cache's step(); and where the plan says the RAM available is under the
## low-water mark, every entry that is not pinned evicted at once -- the caller then frees them at once too
## (FrameCache.step(-1)). Returns {"rooms" (the budget before), "shrunk" (the room budget fell), "evicted" (entries
## this evicted), "low"}.
static func apply(cache: FrameCache, facts: Dictionary) -> Dictionary:
	var before: int = cache.rooms_most
	var evicted: int = cache.evicted
	var rooms: int = int(facts.get("rooms", 0))
	cache.set_budget(entries_for(rooms), rooms)
	var low: bool = bool(facts.get("low", false))
	if low:
		cache.evict_unpinned()
	return {"rooms": before, "shrunk": rooms < before, "evicted": cache.evicted - evicted, "low": low}

## How many entries a cache of `rooms` rooms may hold.
static func entries_for(rooms: int) -> int:
	@warning_ignore("integer_division")
	return clampi(rooms / ROOMS_PER_ENTRY, ENTRIES_LEAST, ENTRIES_MOST)

## MemAvailable of a /proc/meminfo's text in bytes, or -1 where it has none.
static func meminfo_available(text: String) -> int:
	for line: String in text.split("\n"):
		if line.begins_with("MemAvailable:"):
			var parts: PackedStringArray = line.split(" ", false)
			if parts.size() >= 2 and parts[1].is_valid_int():
				return parts[1].to_int() << 10
	return -1

## The RAM that can be had now, in bytes, and where the number is from: Linux's MemAvailable, else the engine's
## `available` (on Linux only MemFree), else -1.
static func available_bytes() -> Dictionary:
	var file := FileAccess.open(MEMINFO, FileAccess.READ)
	if file != null:
		# A /proc file has no length: read as far as it goes.
		var from_proc: int = meminfo_available(file.get_buffer(8192).get_string_from_utf8())
		if from_proc > 0:
			return {"bytes": from_proc, "source": "MemAvailable"}
	var engine: int = int(OS.get_memory_info().get("available", -1))
	return {"bytes": engine, "source": "OS.get_memory_info"} if engine > 0 else {"bytes": -1, "source": "unknown"}

## The amount the player set, "" for none: --cache-ram=... on the command line, else the project setting (megabytes
## as a number, or a share as "50%").
static func amount_set() -> Variant:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(ARGUMENT):
			return argument.trim_prefix(ARGUMENT)
	return ProjectSettings.get_setting(SETTING, "")

## What may lower the ceiling, megabytes, 0 for nothing: --cache-max=... on the command line, else the project setting.
static func ceiling_set() -> Variant:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(CEILING_ARGUMENT):
			return argument.trim_prefix(CEILING_ARGUMENT)
	return ProjectSettings.get_setting(CEILING_SETTING, 0)

## This machine, read now, the kept rooms holding `held_rooms`: plan()'s facts with {"physical", "available" (bytes,
## -1 unknown), "source", "adapter" (DeviceType), "shared", "entries", "video_used" (bytes this process holds; the
## card's size is not told)}. `environment` in place of the process's own, for the tests: {CEILING_ENV: "2.5"}.
## `held_most_rooms`: the most rooms the cache held this session (plan()'s `held_most`), -1 unknown.
static func read(held_rooms: int = 0, environment: Dictionary = {}, held_most_rooms: int = -1) -> Dictionary:
	var physical: int = int(OS.get_memory_info().get("physical", -1))
	var available: Dictionary = available_bytes()
	var adapter: int = RenderingServer.get_video_adapter_type()
	var from_env: String = str(environment[CEILING_ENV]) if environment.has(CEILING_ENV) else OS.get_environment(CEILING_ENV)
	var game: Dictionary = ProcessMemory.read()
	var rss: int = TypedRead.int_of(game, "rss_mb", -1)
	var swapped: int = TypedRead.int_of(game, "swap_mb", -1)
	var own: int = ((rss + maxi(swapped, 0)) << 20) if rss >= 0 else -1
	var facts: Dictionary = plan(physical, int(available["bytes"]), amount_set(), ceiling_bytes(from_env, ceiling_set()),
		maxi(held_rooms, 0) * ROOM_BYTES, own, (swapped << 20) if swapped >= 0 else -1,
		held_most_rooms * ROOM_BYTES if held_most_rooms >= 0 else -1)
	facts.merge({"physical": physical, "available": int(available["bytes"]), "source": str(available["source"]),
		"adapter": adapter, "shared": shares_memory(adapter), "entries": entries_for(int(facts["rooms"])),
		"video_used": int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED))})
	return facts

## plan()'s or read()'s facts as the line the start prints, in the user's terms, the limit that applied first:
## "cache: 2.2 GB (half of the 4.4 GB available; setting 50 % of 30.5 GB RAM, ceiling 8.0 GB), about 1997 rooms".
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
		BY_GAME:
			applied = "%s, %s, of which the game holds %s GB beside its rooms" % [BY_GAME, setting,
				gigabytes(maxi(int(facts.get("own", 0)) - TypedRead.int_of(facts, "held", 0), 0))]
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
	return "cache: %s GB (%s; %s), about %d rooms%s" % [gigabytes(int(facts.get("bytes", 0))), applied, ", ".join(others), rooms,
		low_words]

static func gigabytes(bytes: int) -> String:
	return "%.1f" % (bytes / 1073741824.0) if bytes > 0 else "0.0"
