class_name ProcessMemory
extends RefCounted

# The game's own footprint as the system counts it (FIX.821): what the process holds in RAM, what of it went to swap,
# and the most it ever held. Godot's own monitors (MEMORY_STATIC, the video counters) see only what Godot allocated
# itself; the driver's side of the shaders, the native libraries and freed-but-kept heap are outside them, and were 7 of
# 11 GB at the start window (FIX.821, 2026-12-04). The one reader of /proc/self/status under src/ (docs/contracts/
# facts.json, `start.memory`); the start-up monitor's lines and, later, the room cache's budget read it here.
# Any thread.

const STATUS_PATH: String = "/proc/self/status"
## The fields read, by their names in STATUS_PATH (kB there), and their keys in read()'s answer (MB).
const FIELDS: Dictionary[String, String] = {"VmRSS": "rss_mb", "VmSwap": "swap_mb", "VmHWM": "peak_mb"}

## {rss_mb, swap_mb, peak_mb}: resident, swapped and the resident peak, in MB; -1 each where there is no /proc
## (Windows, macOS) or the field is missing.
static func read() -> Dictionary:
	var file := FileAccess.open(STATUS_PATH, FileAccess.READ)
	var lines: PackedStringArray = []
	# Read by lines: the kernel's files say they are empty, so get_as_text() gives nothing.
	while file != null and not file.eof_reached():
		lines.append(file.get_line())
	return parse("\n".join(lines))

## read() from the text of a status file (the tests give their own).
static func parse(text: String) -> Dictionary:
	var answer: Dictionary = {}
	for key: String in FIELDS.values():
		answer[key] = -1
	for line: String in text.split("\n", false):
		var colon: int = line.find(":")
		if colon < 0 or not FIELDS.has(line.substr(0, colon)):
			continue
		var value: String = line.substr(colon + 1).strip_edges().get_slice(" ", 0)
		if value.is_valid_int():
			answer[FIELDS[line.substr(0, colon)]] = roundi(value.to_int() / 1024.0)
	return answer

static func ledger_on() -> bool:
	return OS.get_environment("INDEMMA_MEM_LEDGER") == "1"

static func ledger(stage: String) -> void:
	if not ledger_on():
		return
	var own: Dictionary = read()
	print("MEM " + JSON.stringify({"stage": stage, "rss_mb": own["rss_mb"], "peak_mb": own["peak_mb"],
		"static_mb": snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)), "ms": Time.get_ticks_msec()}))
