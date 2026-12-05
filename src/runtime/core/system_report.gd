class_name SystemReport
extends RefCounted

# What a bug ticket says about the game and the machine it ran on (FEAT.505 slice 5b; the user, 2026-12-04: "attach the
# game version (setup versions), useful system information, drivers version, hardware"): one owner (facts row
# report.system_info). The versions the caller knows (the client's, the world pack's) come in; the rest is read here:
# the engine's version, the system's name and version, the processor's model and cores, the memory, the display
# server, the screen and window sizes and scale, the graphics card, its driver and API, the renderer in use.
# Nothing that names the person or the machine: no user or host name, no unique id, no address, no serial; every text
# is cut to TEXT_LIMIT and passed through ErrorRing's redaction (folders and the user's name in a path).

## The most characters of one text field.
const TEXT_LIMIT: int = 160

## The report: {"versions": {...`versions`, "engine"}, "system": {...}, "graphics": {...}, "screen": {...}}.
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
		"rendering_method": clean(RenderingServer.get_current_rendering_method(), pairs)}
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	var window_size: Vector2i = DisplayServer.window_get_size()
	var screen: Dictionary = {"size": [screen_size.x, screen_size.y], "window": [window_size.x, window_size.y],
		"scale": snappedf(DisplayServer.screen_get_scale(), 0.01)}
	return {"versions": game, "system": system, "graphics": graphics, "screen": screen}

## `text` cut to TEXT_LIMIT, then redacted (ErrorRing.redact()).
static func clean(text: String, pairs: PackedStringArray) -> String:
	return ErrorRing.redact(text.left(TEXT_LIMIT), pairs)
