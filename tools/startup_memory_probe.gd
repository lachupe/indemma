extends SceneTree
# Memory at the start window and at the offline profile list (FIX.821): what the process holds by stage while the
# world is built behind the start window, then at the profile list. A measurement tool, not a test.
#
#   ./run.sh --display-driver x11 --script tools/startup_memory_probe.gd -- --map=FILE [--hold=S] [--limit=S]
#       [--load-cap=S] [--no-map=1] [--trim-flag=FILE]
#
# One `MEM821 {json}` line every 3 s (resident, swapped and peak from ProcessMemory; Godot's own monitors; the
# warm-up's stage and count; the engine's five pipeline counters), and deep samples (smaps, the tree's largest
# children, node classes) at `scene-added`, `A-start-window` and `B-profile-list`.
# --no-map=1 runs the shader warm-up alone. --trim-flag=FILE: after `A-start-window`, FILE is created (a preloaded
# shim waiting for it may give freed memory back), and `A-after-trim` is sampled 5 s later.
# Run it with XDG_DATA_HOME set to a scratch folder: it writes the user folder's caches like the game.
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
var app: Node3D
var t0: int = 0
var phase: String = "init"

func _initialize() -> void:
	call_deferred("run")

func sh(cmd: String) -> String:
	var out: Array = []
	OS.execute("sh", ["-c", cmd], out, true)
	return "".join(out)

func sample(tag: String, deep: bool = false) -> void:
	var pid: int = OS.get_process_id()
	var own: Dictionary = ProcessMemory.read()
	var counters: Dictionary = {}
	for counter: String in ShaderWarmup.COUNTERS:
		counters[counter] = RenderingServer.get_rendering_info(ShaderWarmup.COUNTERS[counter])
	var w: ShaderWarmup = app.startup_watch.warmup if app != null and app.startup_watch != null else null
	var rec: Dictionary = {"t": (Time.get_ticks_msec() - t0) / 1000.0, "tag": tag, "phase": phase,
		"rss_mb": own["rss_mb"], "swap_mb": own["swap_mb"], "peak_mb": own["peak_mb"], "pipelines": counters,
		"static_mb": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		"static_max_mb": Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0,
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"video_mb": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		"tex_mb": Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		"buf_mb": Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,
		"loading": app.loading if app != null else null,
		"warm_stage": ShaderWarmup.Stage.keys()[w.stage] if w != null else "",
		"warm": "%d/%d skip %d" % [w.shown, w.total, w.skipped] if w != null else "",
		"rooms": app.catalogue.room_table.size() if app != null and app.catalogue != null else -1}
	print("MEM821 " + JSON.stringify(rec))
	if deep:
		print("MEM821-SMAPS " + tag + "\n" + sh("cat /proc/%d/smaps_rollup" % pid))
		print("MEM821-MAPS " + tag + "\n" + sh("awk '/^[0-9a-f]+-[0-9a-f]+ /{n=($6==\"\")?\"[anon]\":$6} /^Rss:/{r[n]+=$2} /^Swap:/{s[n]+=$2} END{for(k in r) printf \"%%9d %%9d %%s\\n\", r[k]/1024, s[k]/1024, k}' /proc/%d/smaps | sort -k1 -n -r | head -25" % pid))
		var counts: Array = []
		for child: Node in app.get_children():
			counts.append([_count(child), child.name, child.get_class()])
		counts.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print("MEM821-TREE " + tag + " " + JSON.stringify(counts.slice(0, 15)))
		var classes: Dictionary = {}
		_classes(root, classes)
		var cl: Array = []
		for k: String in classes: cl.append([classes[k], k])
		cl.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		print("MEM821-CLASSES " + tag + " " + JSON.stringify(cl.slice(0, 15)))

func _count(n: Node) -> int:
	var c: int = 1
	for ch: Node in n.get_children(): c += _count(ch)
	return c

func _classes(n: Node, into: Dictionary) -> void:
	into[n.get_class()] = into.get(n.get_class(), 0) + 1
	for ch: Node in n.get_children(): _classes(ch, into)

func wait_s(s: float, tag: String) -> void:
	var end: int = Time.get_ticks_msec() + int(s * 1000)
	var next: int = 0
	while Time.get_ticks_msec() < end:
		if Time.get_ticks_msec() >= next:
			sample(tag)
			next = Time.get_ticks_msec() + 3000
		await process_frame

func run() -> void:
	t0 = Time.get_ticks_msec()
	var limit: float = float(HeadlessWorld.argument("limit", "600"))
	create_timer(limit).timeout.connect(func() -> void:
		print("MEM821 out of time"); quit(2))
	root.size = Vector2i(1920, 1080)
	sample("bare")
	app = HeadlessWorld.open_world(self, "startup_memory_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1); return
	await process_frame
	app.profiles = ProfileStoreScript.new("user://mem821_nowhere", false)
	app.profiles.create({"name": "Idwar", "side": "free", "race": "man", "class": "warrior", "mode": "explorer"})
	sample("scene-added", true)
	if HeadlessWorld.argument("no-map", "") == "1":
		app.startup_watch.begin_warmup()
	else:
		app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	var start: StartController = app.start_controller
	start.open_start()
	phase = "start-window-loading"
	var monitor: StartupMonitor = app.startup
	var next: int = 0
	var cap: int = Time.get_ticks_msec() + int(float(HeadlessWorld.argument("load-cap", "400")) * 1000)
	while (app.loading or monitor.is_active()) and Time.get_ticks_msec() < cap:
		if Time.get_ticks_msec() >= next:
			sample("loading")
			next = Time.get_ticks_msec() + 3000
		await process_frame
	phase = "start-window-settled"
	await wait_s(10.0, "settle")
	sample("A-start-window", true)
	var flag: String = HeadlessWorld.argument("trim-flag", "")
	if not flag.is_empty():
		FileAccess.open(flag, FileAccess.WRITE).store_string("trim\n")
		await wait_s(5.0, "trim")
		sample("A-after-trim", true)
	start.screen.offline_button.pressed.emit()
	phase = "profile-list"
	await wait_s(float(HeadlessWorld.argument("hold", "30")), "list")
	sample("B-profile-list", true)
	quit(0)
