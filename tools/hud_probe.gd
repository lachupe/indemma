# ticket: P.8
extends SceneTree

# What the heads-up display costs a frame (TODO P.8, the iGPU report's HUD canvas at ~2 ms): how many of its
# canvas items are drawn again each frame, and by whom, and the frame with and without it. Off screen only:
#
#   xvfb-run -n 197 -s "-screen 0 1920x1080x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --rendering-method forward_plus --script tools/hud_probe.gd -- --map=$(tools/store_paths.py map) \
#       [--room=117089] [--frames=300] [--feed=30] [--capture=/tmp/minimap.png]
#
# The game's scene is opened with a fake link (attached and driving, nothing sent), the map loaded, the player put
# in --room (a local id; the default is the Old East Road in Bree), and a character named, with a group of three,
# a fight going and the vitals, stats and effects MUME reports. Then three phases of --frames frames each:
#   stand   the HUD shown, nothing arriving
#   feed    the HUD shown, a Char.Vitals every --feed frames (the regeneration a player sees), a transcript line
#           every other one, a group update every fourth
#   nohud   stand again with the HUD's canvas layers hidden
# Each phase prints `HUD <phase>_<key>=value`: redraws a frame (the `draw` signal of every CanvasItem under the Hud,
# summed), resizes a frame, the frame time's median and 90th percentile, the renderer's CPU time, the process time,
# the draw calls; then `HUD <phase>_top <class/node>=redraws per frame` for the ten items drawn most often.
# After stand, a draw-call count per shown part of the HUD (`HUD part <item>=draw calls`: the frame's with it shown
# less with it hidden), and with --capture the minimap's corner of the frame saved as a PNG.
# Hiding the layers keeps the HUD's scripts running, so stand - nohud is the canvas's drawing, not its scripts.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: Node
var link: OfflineLink
var draws: Dictionary[String, int] = {}
var resizes: int = 0
var watched: Dictionary[int, bool] = {}

func _initialize() -> void:
	call_deferred("run")

func report(key: String, value: Variant) -> void:
	print("HUD %s=%s" % [key, ("%.3f" % value) if value is float else str(value)])

func run() -> void:
	create_timer(float(HeadlessWorld.argument("limit", "600"))).timeout.connect(func() -> void:
		push_error("hud_probe: out of time")
		quit(2))
	OS.low_processor_usage_mode_sleep_usec = 0
	report("rendering_method", RenderingServer.get_current_rendering_method())
	report("adapter", RenderingServer.get_video_adapter_name().replace(" ", "_"))
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	link = OfflineLink.new()
	app = await HeadlessWorld.boot(self, map_path, OverlaySchema.GAME_OVERLAY, link)
	var room: String = HeadlessWorld.argument("room", "117089")
	app.navigator.confirm_room(room, true)
	start_character()
	# The fight is made of real frames: none of them may fall through CombatFeed's routing.
	var unrouted: int = app.combat_feed.unrouted
	report("unrouted", unrouted)
	if unrouted != 0:
		push_error("hud_probe: %d combat frames were not routed" % unrouted)
		quit(3)
		return
	# Let the window stream in and settle before measuring.
	var window: Node = app.get("window")
	for frame: int in range(4000):
		await process_frame
		if window == null or ((window.get("pending") as Array).is_empty() and (window.get("retiring") as Array).is_empty()):
			if frame > 120:
				break
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var frames: int = int(HeadlessWorld.argument("frames", "300"))
	var feed: int = int(HeadlessWorld.argument("feed", "30"))
	await phase("stand", frames, 0)
	if not HeadlessWorld.argument("capture").is_empty():
		capture(HeadlessWorld.argument("capture"))
	await phase("feed", frames, feed)
	var hud: Node = app.get("hud")
	await breakdown(hud)
	for layer: Node in hud.get_children():
		if layer is CanvasLayer:
			(layer as CanvasLayer).visible = false
	await phase("nohud", frames, 0)
	quit(0)

## A character in the game: named, vitals, stats, a group of three and a fight.
func start_character() -> void:
	link.feed([ProtocolFrames.session_state({"upstream": "connected", "role": "driving", "echo": true})])
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "race": "Man", "subrace": "Eriadorian", "level": 20})])
	vitals(0)
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": -5, "pb": 55, "armour": 66, "wimpy": 20, "mood": "wimpy",
		"affects": ["armour", "bless"], "wounds": []}), ProtocolFrames.char_affects([{"name": "armour", "source": "stat"}, {"name": "bless", "source": "stat"}])])
	var members: Array = []
	for index: int in range(3):
		members.append({"id": 10 + index, "name": "Member%d" % index, "hp": 80, "maxhp": 100, "mp": 50, "maxmp": 90,
			"mana": 30, "maxmana": 40, "race": "man", "position": "standing", "mapid": 117089})
	link.feed([ProtocolFrames.group_set(members)])
	# The fight, as the wire carries one (there is no "start" kind in MMapper's CombatKindEnum): the guard fighting the
	# player in the room's list, the vitals naming the opponent, and a blow of the player's.
	link.feed([ProtocolFrames.room_chars_set([ProtocolFrames.room_char_fighting(7, "a Bree guard", "you")]),
		ProtocolFrames.char_vitals({"opponent": "a Bree guard", "opponent-hits": "hurt", "position": "fighting"}),
		ProtocolFrames.combat_event(Protocol.COMBAT_KIND_BLOW, "You hit a Bree guard hard.", {"outcome": "hit",
			"actor": "you", "target": "a Bree guard", "verb": "hit", "part": "body", "severity": "hard"})])

func vitals(tick: int) -> void:
	link.feed([ProtocolFrames.char_vitals({"hp": 90 + tick % 10, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80 + tick % 10,
		"maxmp": 90, "mood": "wimpy", "spell-effort": "normal", "alertness": "normal"})])

## Connects the draw and resized signals of every CanvasItem under the HUD not yet watched.
func watch(node: Node) -> void:
	if node is CanvasItem and not watched.has(node.get_instance_id()):
		watched[node.get_instance_id()] = true
		var key: String = label(node)
		(node as CanvasItem).draw.connect(func() -> void: draws[key] = draws.get(key, 0) + 1)
		if node is Control:
			(node as Control).resized.connect(func() -> void: resizes += 1)
	for child: Node in node.get_children(true):
		watch(child)

## The node's nearest scripted ancestor's class, and the node's own class and name.
func label(node: Node) -> String:
	var owner_node: Node = node
	while owner_node != null:
		var script: Script = owner_node.get_script()
		if script != null and not script.get_global_name().is_empty():
			break
		owner_node = owner_node.get_parent()
	var owner_name: String = "?" if owner_node == null else String(owner_node.get_script().get_global_name())
	return "%s/%s:%s" % [owner_name, node.get_class(), node.name]

func phase(tag: String, frames: int, feed: int) -> void:
	watch(app.get("hud"))
	watch(app.get("console"))
	for frame: int in range(30):
		await process_frame
	draws.clear()
	resizes = 0
	var times: Array[float] = []
	var cpu: Array[float] = []
	var calls: Array[float] = []
	var process: Array[float] = []
	var viewport: RID = root.get_viewport_rid()
	for frame: int in range(frames):
		if feed > 0 and frame % feed == 0:
			var tick: int = frame / feed
			vitals(tick)
			if tick % 2 == 0:
				link.feed([ProtocolFrames.terminal_output("The guard hits you.\r\n", "mud", true)])
			if tick % 4 == 0:
				link.feed([ProtocolFrames.group_update({"id": 10, "hp": 70 + tick % 20})])
		var at: int = Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - at) / 1000.0)
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport) + RenderingServer.get_frame_setup_time_cpu())
		calls.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		process.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	var total: int = 0
	for key: String in draws:
		total += draws[key]
	report(tag + "_redraws_per_frame", float(total) / frames)
	report(tag + "_resizes_per_frame", float(resizes) / frames)
	report(tag + "_frame_ms_median", median(times))
	report(tag + "_frame_ms_p90", percentile(times, 0.9))
	report(tag + "_render_cpu_ms_median", median(cpu))
	report(tag + "_process_ms_median", median(process))
	report(tag + "_draw_calls_median", median(calls))
	var keys: Array[String] = draws.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return draws[a] > draws[b])
	for key: String in keys.slice(0, 12):
		print("HUD %s_top %s=%.2f" % [tag, key, float(draws[key]) / frames])

## Saves the minimap's corner of the frame as a PNG, to compare the pixels across a change.
func capture(path: String) -> void:
	var minimap: Control = (app.get("hud") as Node).get("minimap")
	var rect := Rect2i(minimap.get_global_rect())
	var image: Image = root.get_texture().get_image()
	image.get_region(rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))).save_png(path)
	report("captured", "%s %s" % [path, rect])

## The draw calls each shown part of the HUD costs: the frame's draw calls with it shown, less with it hidden.
func breakdown(hud: Node) -> void:
	var parts: Array[CanvasItem] = []
	for layer: Node in hud.get_children():
		if layer is CanvasLayer:
			for child: Node in layer.get_children():
				if child is CanvasItem and (child as CanvasItem).visible:
					parts.append(child)
					if child.name == "BottomBars":
						for box: Node in child.get_children():
							for part: Node in box.get_children():
								if part is CanvasItem and (part as CanvasItem).visible:
									parts.append(part)
	var whole: float = await draw_calls()
	report("draw_calls_all", whole)
	for part: CanvasItem in parts:
		part.visible = false
		var without: float = await draw_calls()
		part.visible = true
		print("HUD part %s=%d" % [label(part), int(whole - without)])

func draw_calls() -> float:
	for frame: int in range(4):
		await process_frame
	var calls: Array[float] = []
	for frame: int in range(9):
		await process_frame
		calls.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	return median(calls)

func median(values: Array[float]) -> float:
	return percentile(values, 0.5)

func percentile(values: Array[float], share: float) -> float:
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	return sorted[mini(sorted.size() - 1, int(sorted.size() * share))]
