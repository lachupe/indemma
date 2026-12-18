class_name CoreMeter
extends RefCounted

const STAT_PATH: String = "/proc/thread-self/stat"
const P_CORES_PATH: String = "/sys/devices/cpu_core/cpus"
const E_CORES_PATH: String = "/sys/devices/cpu_atom/cpus"
const PERIOD_USEC: int = 1000000
const PROCESSOR_FIELD: int = 39
const FIRST_FIELD_AFTER_NAME: int = 3
const P: String = "P"
const E: String = "E"
const UNKNOWN: String = "unknown"

var core: int = -1
var kinds: Dictionary[int, String] = {}
var _stat_path: String = ""
var _sampled_at: int = -1
var _counts: Dictionary[int, int] = {}

func start(stat_path: String = STAT_PATH, p_path: String = P_CORES_PATH, e_path: String = E_CORES_PATH) -> void:
	_stat_path = stat_path if OS.get_name() == "Linux" else ""
	kinds = kinds_of(read_text(p_path), read_text(e_path))

func header() -> Dictionary:
	var p_cores: PackedInt32Array = []
	var e_cores: PackedInt32Array = []
	for each: int in kinds:
		if kinds[each] == P:
			p_cores.append(each)
		else:
			e_cores.append(each)
	p_cores.sort()
	e_cores.sort()
	return {"core_kinds": UNKNOWN if kinds.is_empty() else "known", "p_cores": Array(p_cores),
		"e_cores": Array(e_cores), "p_count": p_cores.size(), "e_count": e_cores.size(),
		"core_sampled": not _stat_path.is_empty()}

func sample(now: int) -> int:
	if _stat_path.is_empty() or (_sampled_at >= 0 and now - _sampled_at < PERIOD_USEC):
		return core
	_sampled_at = now
	var stat := FileAccess.open(_stat_path, FileAccess.READ)
	core = core_of_stat(stat.get_line()) if stat != null else -1
	if core < 0:
		_stat_path = ""
		return core
	_counts[core] = _counts.get(core, 0) + 1
	return core

func kind_of(at: int) -> String:
	return kinds.get(at, UNKNOWN)

func take() -> Dictionary:
	var line: Dictionary = summary(_counts, kinds)
	_counts = {}
	return line

static func summary(counts: Dictionary[int, int], core_kinds: Dictionary[int, String]) -> Dictionary:
	var total: int = 0
	var on_p: int = 0
	var on_e: int = 0
	var seen: PackedInt32Array = []
	for each: int in counts:
		var times: int = counts[each]
		total += times
		seen.append(each)
		match core_kinds.get(each, UNKNOWN):
			P:
				on_p += times
			E:
				on_e += times
	if total == 0:
		return {}
	seen.sort()
	var line: Dictionary = {"core_samples": total, "cores_seen": Array(seen)}
	if not core_kinds.is_empty():
		line["core_p_share"] = snappedf(float(on_p) / total, 0.001)
		line["core_e_share"] = snappedf(float(on_e) / total, 0.001)
	return line

static func core_of_stat(line: String) -> int:
	var name_end: int = line.rfind(")")
	if name_end < 0:
		return -1
	var fields: PackedStringArray = line.substr(name_end + 1).split(" ", false)
	var index: int = PROCESSOR_FIELD - FIRST_FIELD_AFTER_NAME
	if fields.size() <= index or not fields[index].is_valid_int():
		return -1
	return fields[index].to_int()

static func cpu_list(text: String) -> PackedInt32Array:
	var cores: PackedInt32Array = []
	for part: String in text.strip_edges().split(",", false):
		var span: PackedStringArray = part.strip_edges().split("-")
		if span.size() == 1 and span[0].is_valid_int():
			cores.append(span[0].to_int())
		elif span.size() == 2 and span[0].is_valid_int() and span[1].is_valid_int():
			for each: int in range(span[0].to_int(), span[1].to_int() + 1):
				cores.append(each)
		else:
			return PackedInt32Array()
	return cores

static func kinds_of(p_text: String, e_text: String) -> Dictionary[int, String]:
	var found: Dictionary[int, String] = {}
	var p_cores: PackedInt32Array = cpu_list(p_text)
	var e_cores: PackedInt32Array = cpu_list(e_text)
	if p_cores.is_empty() or e_cores.is_empty():
		return found
	for each: int in p_cores:
		found[each] = P
	for each: int in e_cores:
		found[each] = E
	return found

static func read_text(path: String) -> String:
	if path.is_empty() or not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	return file.get_as_text() if file != null else ""
