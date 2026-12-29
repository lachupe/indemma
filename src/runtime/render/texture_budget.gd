extends RefCounted

const FALLBACK: int = 2944 << 20
const GUARD: int = 128 << 20
const RECOVERY: int = 128 << 20
const SAMPLE_MS: int = 1000
const EVERYTHING: int = 8 << 30

var target: int = FALLBACK
var capacity: int = -1
var driver_budget: int = -1
var driver_used: int = -1
var available: int = -1
var characters: int = 0
var scenery: int = 0
var buffers: int = 0
var base_textures: int = 0
var other: int = 0
var high_extra: int = 0
var loaded_images: int = 0
var loaded_bytes: int = 0
var skipped_bytes: int = 0
var lock := Mutex.new()
var next_sample: int = 0
var shared: bool = false
var physical: int = -1
var low_water: int = 0
var heap: RefCounted
var host_available: Callable
var page_in: bool = false
var sampled: bool = false

static func card_limit(size: int) -> int:
	if size <= 0:
		return FALLBACK
	var margin: int = maxi(3 * (size >> 4), mini(1152 << 20, 9 * (size >> 5)))
	return size - margin

func holds_everything() -> bool:
	if shared or heap == null:
		return false
	var reading: PackedInt64Array = heap.call(&"sample")
	return reading.size() == 3 and card_limit(reading[0]) >= EVERYTHING and reading[1] - reading[2] >= EVERYTHING

func update(used: int, texture_bytes: int, buffer_bytes: int, device: PackedInt64Array, free_ram: int) -> void:
	buffers = buffer_bytes
	base_textures = maxi(0, texture_bytes - characters - scenery)
	other = maxi(0, used - buffers - texture_bytes)
	available = free_ram
	capacity = device[0] if device.size() == 3 else -1
	driver_budget = device[1] if device.size() == 3 else -1
	driver_used = device[2] if device.size() == 3 else -1
	var limit: int = card_limit(capacity)
	if shared:
		if physical > 0 and available >= 0:
			var fixed: int = maxi(0, used - characters - scenery)
			var pool: int = maxi(0, available + characters + scenery - low_water) >> 2
			limit = mini(physical >> 2, fixed + pool)
		else:
			limit = FALLBACK
	if driver_budget >= 0 and driver_used >= 0:
		var free: int = driver_budget - driver_used
		limit = mini(limit, maxi(0, used + free - maxi(mini(GUARD, driver_budget >> 3), free >> 3)))
	target = mini(limit, target + RECOVERY) if sampled else limit
	sampled = true

func refresh(now: int, used: int) -> void:
	if now < next_sample:
		return
	next_sample = now + SAMPLE_MS
	var reading := PackedInt64Array()
	if heap != null:
		reading = heap.call(&"sample")
	var free_ram: int = -1
	if host_available.is_valid():
		var memory: Dictionary = host_available.call()
		free_ram = TypedRead.int_of(memory, "bytes", -1)
		page_in = (free_ram >= 0 and free_ram < low_water * 2) or TypedRead.int_of(ProcessMemory.read(), "swap_mb", -1) > 0
	update(used, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED), reading, free_ram)

func loaded(bytes: int, skipped: int = 0) -> void:
	lock.lock()
	loaded_bytes += bytes
	skipped_bytes += skipped
	loaded_images += 1
	lock.unlock()

func charge(character: bool, delta: int, above_medium: int = 0) -> void:
	if character:
		characters += delta
	else:
		scenery += delta
		high_extra += above_medium

func snapshot() -> Dictionary:
	lock.lock()
	var cpu: int = loaded_bytes
	var skipped: int = skipped_bytes
	var count: int = loaded_images
	lock.unlock()
	return {"skipped_mip_bytes_total": skipped, "loaded_image_bytes_total": cpu, "images_loaded": count, "resident_above_512": high_extra, "physical": physical, "low_water": low_water,
		"target": target, "capacity": capacity, "driver_budget": driver_budget, "driver_used": driver_used, "shared": shared,
		"available": available, "characters": characters, "scenery": scenery, "buffers": buffers, "base_textures": base_textures, "other": other}
