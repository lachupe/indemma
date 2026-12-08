class_name SystemReport
extends RefCounted

const TEXT_LIMIT: int = 160
const UNKNOWN: String = "unknown"
const LIMIT_ENUM: String = "Limit"
const LIMIT_PREFIX: String = "LIMIT_"
const SHADER_LIMITS: Array[String] = ["max_textures_per_shader_stage", "max_samplers_per_shader_stage",
	"max_texture_size_2d", "max_texture_array_layers", "max_uniform_buffer_size"]
const KINDS: Dictionary[int, String] = {RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: "integrated GPU",
	RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: "discrete GPU", RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU: "virtual GPU",
	RenderingDevice.DEVICE_TYPE_CPU: "CPU"}

static func collect(versions: Dictionary) -> Dictionary:
	var pairs: PackedStringArray = ErrorRing.redactions()
	var game: Dictionary = {}
	for key: Variant in versions:
		game[str(key)] = clean(str(versions[key]), pairs)
	game["engine"] = clean(str(Engine.get_version_info().get("string", "")), pairs)
	var memory: Dictionary = OS.get_memory_info()
	var system: Dictionary = {"os": clean(OS.get_name(), pairs), "os_version": clean(OS.get_version(), pairs),
		"distribution": clean(OS.get_distribution_name(), pairs), "cpu": clean(OS.get_processor_name(), pairs),
		"cores": OS.get_processor_count(), "ram_mb": int(TypedRead.num(memory, "physical") / (1024.0 * 1024.0)),
		"display_server": clean(DisplayServer.get_name(), pairs)}
	var driver: PackedStringArray = OS.get_video_adapter_driver_info()
	var graphics: Dictionary = {"adapter": clean(RenderingServer.get_video_adapter_name(), pairs),
		"vendor": clean(RenderingServer.get_video_adapter_vendor(), pairs),
		"api_version": clean(RenderingServer.get_video_adapter_api_version(), pairs),
		"driver": clean(driver[0] if driver.size() > 0 else "", pairs),
		"driver_version": clean(driver[1] if driver.size() > 1 else "", pairs),
		"rendering_driver": clean(RenderingServer.get_current_rendering_driver_name(), pairs),
		"rendering_method": clean(RenderingServer.get_current_rendering_method(), pairs),
		"adapter_type": adapter_kind(), "video_mem_used_mb": video_mem_used_mb()}
	graphics["limits"] = limits()
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var window_size: Vector2i = DisplayServer.window_get_size()
	var screen: Dictionary = {"size": [screen_size.x, screen_size.y], "window": [window_size.x, window_size.y],
		"scale": snappedf(DisplayServer.screen_get_scale(), 0.01)}
	return {"versions": game, "system": system, "graphics": graphics, "screen": screen}

static func clean(text: String, pairs: PackedStringArray) -> String:
	return ErrorRing.redact(text.left(TEXT_LIMIT), pairs)


static func adapter_kind() -> String:
	return KINDS.get(RenderingServer.get_video_adapter_type(), "type unknown")

static func limit_keys() -> Dictionary[String, int]:
	var keys: Dictionary[String, int] = {}
	for constant: String in ClassDB.class_get_enum_constants("RenderingDevice", LIMIT_ENUM):
		keys[constant.trim_prefix(LIMIT_PREFIX).to_lower()] = ClassDB.class_get_integer_constant("RenderingDevice", constant)
	return keys

static func limits() -> Dictionary:
	var device: RenderingDevice = RenderingServer.get_rendering_device()
	var keys: Dictionary[String, int] = limit_keys()
	var found: Dictionary = {}
	for key: String in keys:
		found[key] = UNKNOWN if device == null else device.limit_get(keys[key] as RenderingDevice.Limit)
	return found

static func video_mem_used_mb() -> Variant:
	if RenderingServer.get_current_rendering_driver_name().is_empty():
		return UNKNOWN
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / (1024 * 1024))
