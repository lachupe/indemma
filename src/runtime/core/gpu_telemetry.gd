extends Timer

const COLUMNS: Array[String] = ["graphics_mhz", "memory_mhz", "utilization_pct", "power_w", "temperature_c", "vram_mib"]
const QUERY: String = "timestamp,index,name,clocks.gr,clocks.mem,utilization.gpu,power.draw,temperature.gpu,memory.used"

var pipes: Dictionary = {}
var startup: Thread
var pending: String = ""
var last_sample_ms: int = 0


static func reading(line: String) -> Dictionary:
	var fields: PackedStringArray = line.split(",")
	if fields.size() != COLUMNS.size() + 3 or not fields[1].strip_edges().is_valid_int():
		return {}
	var record: Dictionary = {"sample_time": fields[0].strip_edges(), "index": fields[1].to_int(), "device": fields[2].strip_edges()}
	for index: int in COLUMNS.size():
		var value: String = fields[index + 3].strip_edges()
		record[COLUMNS[index]] = value.to_float() if value.is_valid_float() else null
	return record


func _ready() -> void:
	add_to_group(QuitExit.LEAVERS)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var program: String = "/usr/bin/nvidia-smi"
	if OS.has_feature("windows"):
		program = OS.get_environment("SystemRoot").path_join("System32/nvidia-smi.exe")
	if not FileAccess.file_exists(program):
		print("GPU TELEMETRY unavailable: nvidia-smi missing")
		return
	startup = Workers.thread(start_monitor.bind(program, "--gpu-telemetry" in OS.get_cmdline_user_args()))
	timeout.connect(sample)
	start(1.0)


static func start_monitor(program: String, enabled: bool) -> Dictionary:
	if Threads.main() or not enabled:
		return {}
	return OS.execute_with_pipe(program, ["--query-gpu=" + QUERY, "--format=csv,noheader,nounits", "--loop=2"], false)


func sample() -> void:
	if startup != null:
		if startup.is_alive():
			return
		pipes = startup.wait_to_finish()
		startup = null
		last_sample_ms = Time.get_ticks_msec()
	if pipes.is_empty():
		print("GPU TELEMETRY unavailable: monitor could not start")
		stop()
		return
	var stream: FileAccess = pipes["stdio"]
	pending += stream.get_buffer(4096).get_string_from_utf8()
	var end: int = pending.find("\n")
	while end >= 0:
		var record: Dictionary = reading(pending.left(end))
		pending = pending.substr(end + 1)
		if not record.is_empty():
			last_sample_ms = Time.get_ticks_msec()
			record["at_ms"] = last_sample_ms
			print("GPU TELEMETRY ", JSON.stringify(record))
		end = pending.find("\n")
	if not OS.is_process_running(TypedRead.int_of(pipes, "pid")) or Time.get_ticks_msec() - last_sample_ms > 15000:
		print("GPU TELEMETRY unavailable: monitor stopped reporting")
		finish()


func finish() -> void:
	stop()
	if startup != null:
		pipes = startup.wait_to_finish()
		startup = null
	if not pipes.is_empty() and OS.is_process_running(TypedRead.int_of(pipes, "pid")):
		OS.kill(TypedRead.int_of(pipes, "pid"))
	pipes.clear()


func leave_at_quit() -> void:
	finish()

func _exit_tree() -> void:
	finish()
