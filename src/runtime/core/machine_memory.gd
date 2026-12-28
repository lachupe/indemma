class_name MachineMemory

const MEMINFO: String = "/proc/meminfo"

static func text() -> String:
	var file := FileAccess.open(MEMINFO, FileAccess.READ)
	return file.get_buffer(8192).get_string_from_utf8() if file != null else ""

static func field_bytes(meminfo: String, field: String) -> int:
	var at: int = 0 if meminfo.begins_with(field + ":") else meminfo.find("\n" + field + ":")
	if at < 0:
		return -1
	var parts: PackedStringArray = meminfo.substr(meminfo.find(":", at) + 1).get_slice("\n", 0).split(" ", false)
	return parts[0].to_int() << 10 if parts.size() >= 1 and parts[0].is_valid_int() else -1

static func megabytes(meminfo: String) -> Dictionary:
	var available: int = field_bytes(meminfo, "MemAvailable")
	var total: int = field_bytes(meminfo, "SwapTotal")
	var free: int = field_bytes(meminfo, "SwapFree")
	return {"machine_available_mb": available >> 20 if available >= 0 else -1,
		"machine_swap_used_mb": (total - free) >> 20 if total >= 0 and free >= 0 else -1}
