extends SceneTree

const SCHEDSTAT: String = "/proc/thread-self/schedstat"
const BASELINE_FRAMES: int = 30

var kept: Array[Material] = []
var base_ran: float = 0.0
var base_blocked: float = 0.0
var rows: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

static func clock() -> PackedInt64Array:
	var text: String = FileAccess.get_file_as_string(SCHEDSTAT)
	var parts: PackedStringArray = text.split(" ", false)
	return PackedInt64Array([parts[0].to_int() if parts.size() > 0 else 0, Time.get_ticks_usec()])

func run() -> void:
	var together: int = 12
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--together="):
			together = argument.trim_prefix("--together=").to_int()
	for frame: int in range(60):
		await process_frame
	await baseline()
	var std_ids: PackedStringArray = []
	var file_ids: PackedStringArray = []
	for kind: Dictionary in ShaderWarmup.read_file(ShaderWarmup.SHIPPED):
		var id: String = str(kind["m"])
		if id.begins_with(ShaderWarmup.STD) and not std_ids.has(id):
			std_ids.append(id)
		elif id.begins_with("res://") and not file_ids.has(id):
			file_ids.append(id)
	print("KICKS std=%d files=%d together=%d baseline_ran_ms=%.2f baseline_blocked_ms=%.2f" % [std_ids.size(), file_ids.size(),
		together, base_ran, base_blocked])
	var first: PackedStringArray = std_ids.slice(0, together)
	await measured("together", "std", func() -> void:
		for id: String in first:
			keep(ShaderWarmup.material_of(id)))
	for frame: int in range(10):
		await process_frame
	for id: String in std_ids.slice(together) + file_ids:
		await measured(id, "std" if id.begins_with(ShaderWarmup.STD) else "file", func() -> void:
			keep(ShaderWarmup.material_of(id)))
		await process_frame
	for frame: int in range(10):
		await process_frame
	await measured("provided", "provided", func() -> void:
		for material: ShaderMaterial in WarmMaterials.all():
			keep(material))
	summary()
	quit(0)

func keep(material: Material) -> void:
	if material != null:
		kept.append(material)

func baseline() -> void:
	var ran: Array[float] = []
	var blocked: Array[float] = []
	for frame: int in range(BASELINE_FRAMES):
		var at: PackedInt64Array = clock()
		await process_frame
		var to: PackedInt64Array = clock()
		var ran_ms: float = (to[0] - at[0]) / 1000000.0
		ran.append(ran_ms)
		blocked.append((to[1] - at[1]) / 1000.0 - ran_ms)
	ran.sort()
	blocked.sort()
	base_ran = ran[ran.size() / 2]
	base_blocked = blocked[blocked.size() / 2]

func measured(name: String, what: String, work: Callable) -> void:
	await process_frame
	var at: PackedInt64Array = clock()
	work.call()
	var call_ms: float = (Time.get_ticks_usec() - at[1]) / 1000.0
	await process_frame
	var to: PackedInt64Array = clock()
	var frame_ms: float = (to[1] - at[1]) / 1000.0
	var ran_ms: float = (to[0] - at[0]) / 1000000.0
	var row: Dictionary = {"name": name, "what": what, "call": call_ms, "frame": frame_ms,
		"ran": ran_ms - base_ran, "blocked": frame_ms - ran_ms - base_blocked}
	rows.append(row)
	print("KICK %s what=%s call_ms=%.1f frame_ms=%.1f ran_over_ms=%.1f blocked_over_ms=%.1f" % [name, what, call_ms, frame_ms,
		row["ran"], row["blocked"]])

func summary() -> void:
	for what: String in ["std", "file", "provided"]:
		var ran: Array[float] = []
		var blocked: Array[float] = []
		var over5: int = 0
		var over15: int = 0
		for row: Dictionary in rows:
			if row["what"] != what or row["name"] == "together":
				continue
			ran.append(row["ran"])
			blocked.append(row["blocked"])
			if float(row["ran"]) + float(row["blocked"]) > 5.0:
				over5 += 1
			if float(row["ran"]) + float(row["blocked"]) > 15.0:
				over15 += 1
		if ran.is_empty():
			continue
		ran.sort()
		blocked.sort()
		print("SUMMARY %s n=%d ran_median_ms=%.1f ran_max_ms=%.1f blocked_median_ms=%.1f blocked_max_ms=%.1f over5=%d over15=%d" % [
			what, ran.size(), ran[ran.size() / 2], ran[-1], blocked[blocked.size() / 2], blocked[-1], over5, over15])
