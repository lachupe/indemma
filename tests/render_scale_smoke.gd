# tier: fast
extends "res://tests/test_support.gd"

# The 3D render scale (Game > Render scale, RendererChoice's render-scale section, TODO P.16 item 1).
#
#   ./run.sh --headless --script tests/render_scale_smoke.gd
#   ./run.sh --headless --script tests/render_scale_smoke.gd -- --render-scale=0.7
#
# Synthetic: 100 % by default on every adapter;
# [rendering] scaling_3d/scale in the override file written and read back beside the renderer and the frame cap
# without either losing the other; the start's own default marked and decided again on other hardware, a value chosen
# or written by hand winning; `--render-scale=` read from the user arguments (a bad or out-of-range value is none);
# the mode, FSR 1 below 100 % on Forward+ alone and bilinear on Mobile, under Compatibility and at 100 %; the root
# viewport receiving the scale and the mode while a SubViewport keeps its own 100 %; the menu's words. All in a file
# of its own under user://, never user://renderer.cfg; the root viewport is put back at the end.
#
# With --render-scale=S on its own command line: check_at_start() puts S on the root viewport even headless.

var PATH: String = test_path("render-scale-smoke.cfg")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scale_own: float = root.scaling_3d_scale
	var mode_own: Viewport.Scaling3DMode = root.scaling_3d_mode
	check_defaults()
	check_file()
	check_flag()
	check_viewport()
	check_start()
	check_ladder()
	check_rule()
	check_switch()
	await check_owner()
	root.scaling_3d_scale = scale_own
	root.scaling_3d_mode = mode_own
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("render_scale_smoke: %s (%d checks)" % ["FAIL" if failed else "ok", checks_run])
	end_test(1 if failed else 0)

func check_defaults() -> void:
	check(is_equal_approx(RendererChoice.default_scale(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU), 0.7)
		and is_equal_approx(RendererChoice.default_scale(RenderingDevice.DEVICE_TYPE_CPU), 0.7),
		"70 % on an integrated GPU or a CPU device")
	for adapter: int in [RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU,
			RenderingDevice.DEVICE_TYPE_OTHER]:
		check(is_equal_approx(RendererChoice.default_scale(adapter), 1.0), "100 %% on adapter type %d" % adapter)
	check(Array(RendererChoice.SCALE_CHOICES) == [1.0, 0.85, 0.75, 0.7, 0.5], "the menu's shares: 100, 85, 75, 70, 50 %")
	var names: Array[String] = []
	for scale: float in RendererChoice.SCALE_CHOICES:
		names.append(RendererChoice.scale_name(scale))
	check(names == ["100 %", "85 %", "75 %", "70 %", "50 %"], "the menu's words: %s" % str(names))

func check_file() -> void:
	const I := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	const D := RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	check(RendererChoice.scale_in(PATH) < 0.0, "no file, no share named")
	# Nothing stored: the adapter's default, written and marked as the start's own.
	check(is_equal_approx(RendererChoice.settle_scale(I, PATH), 0.7) and is_equal_approx(RendererChoice.scale_in(PATH), 0.7)
		and RendererChoice.scale_automatic(PATH), "none stored, integrated GPU: 70 %, written, marked automatic")
	var text: String = FileAccess.get_file_as_string(PATH)
	check("[rendering]" in text and "scaling_3d/scale=0.7" in text, "the engine's own section and key: %s" % text)
	check(is_equal_approx(RendererChoice.settle_scale(D, PATH), 1.0) and RendererChoice.scale_automatic(PATH),
		"the start's own decided again on a discrete GPU: 100 %")
	# Upgrade the old automatic 75 % default, while preserving an explicit 75 % choice.
	RendererChoice.write_scale(0.75, PATH, true)
	check(is_equal_approx(RendererChoice.settle_scale(I, PATH), 0.7) and RendererChoice.scale_automatic(PATH),
		"the old automatic 75 % becomes the integrated default, 70 %")
	RendererChoice.write_scale(0.75, PATH)
	check(is_equal_approx(RendererChoice.settle_scale(I, PATH), 0.75) and not RendererChoice.scale_automatic(PATH),
		"an explicit 75 % choice stays available and is kept")
	# A stored choice wins on any adapter.
	check(RendererChoice.write_scale(0.67, PATH) and not RendererChoice.scale_automatic(PATH), "a chosen share written")
	check(is_equal_approx(RendererChoice.settle_scale(I, PATH), 0.67) and is_equal_approx(RendererChoice.settle_scale(D, PATH), 0.67)
		and is_equal_approx(RendererChoice.scale_in(PATH), 0.67), "the chosen share wins over either adapter's default")
	# Beside the renderer and the frame cap in the same file.
	check(RendererChoice.write("mobile", PATH) and RendererChoice.write_fps(60, PATH)
		and is_equal_approx(RendererChoice.scale_in(PATH), 0.67), "the renderer and the cap written keep the share")
	check(RendererChoice.write_scale(0.5, PATH) and RendererChoice.configured_in(PATH) == "mobile"
		and RendererChoice.fps_in(PATH) == 60, "and the share written keeps them")
	RendererChoice.forget(PATH)
	check(is_equal_approx(RendererChoice.scale_in(PATH), 0.5), "forgetting the renderer keeps the share")
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("rendering", "scaling_3d/scale", 0.8)
	file.set_value("indemma", "auto_render_scale", 0.75)
	file.save(PATH)
	check(is_equal_approx(RendererChoice.settle_scale(I, PATH), 0.8) and not RendererChoice.scale_automatic(PATH),
		"a hand-edited share is left alone")
	check(not RendererChoice.write_scale(0.0, PATH) and not RendererChoice.write_scale(3.0, PATH)
		and not RendererChoice.write_scale(0.75, "/proc/render-scale-smoke.cfg"),
		"a share out of range, or a file that cannot be written: false")

func check_flag() -> void:
	check(is_equal_approx(RendererChoice.scale_from(PackedStringArray(["--map=x", "--render-scale=0.75"])), 0.75),
		"--render-scale=0.75 read")
	check(is_equal_approx(RendererChoice.scale_from(PackedStringArray(["--render-scale=1"])), 1.0), "an integer share read")
	for bad: String in ["--render-scale=", "--render-scale=fast", "--render-scale=0.1", "--render-scale=5", "--render-scale"]:
		check(RendererChoice.scale_from(PackedStringArray([bad])) < 0.0, "%s is no share" % bad)
	check(RendererChoice.scale_from(PackedStringArray()) < 0.0, "no arguments, no share")

func check_viewport() -> void:
	const FSR := Viewport.SCALING_3D_MODE_FSR
	const BILINEAR := Viewport.SCALING_3D_MODE_BILINEAR
	check(RenderScale.mode_for("forward_plus", 0.67) == FSR, "FSR 1 below 100 % on Forward+")
	check(RenderScale.mode_for("mobile", 0.75) == BILINEAR, "bilinear on Mobile, which has no FSR in Godot 4.7.2")
	check(RenderScale.mode_for("gl_compatibility", 0.75) == BILINEAR, "bilinear under Compatibility")
	check(RenderScale.mode_for("mobile", 1.0) == BILINEAR and RenderScale.mode_for("forward_plus", 1.0) == BILINEAR,
		"bilinear at 100 %, where nothing is scaled")
	var sub := SubViewport.new()
	root.add_child(sub)
	RenderScale.choose(root, 0.67, "forward_plus")
	check(is_equal_approx(root.scaling_3d_scale, 0.67) and root.scaling_3d_mode == FSR,
		"the root viewport receives the share and FSR: %s, mode %d" % [str(root.scaling_3d_scale), root.scaling_3d_mode])
	check(is_equal_approx(sub.scaling_3d_scale, 1.0), "a SubViewport keeps its own 100 %%: %s" % str(sub.scaling_3d_scale))
	RenderScale.choose(root, 0.5, "gl_compatibility")
	check(is_equal_approx(root.scaling_3d_scale, 0.5) and root.scaling_3d_mode == BILINEAR, "under Compatibility, bilinear")
	RenderScale.choose(root, 1.0)
	check(is_equal_approx(root.scaling_3d_scale, 1.0) and root.scaling_3d_mode == BILINEAR, "back to 100 %, bilinear")
	RenderScale.choose(null, 0.5)
	sub.queue_free()

class Host extends Node:
	var renderer_choice: String = "auto"
	var persist_settings: bool = true
	func flash(_text: String) -> void:
		pass
	func remember_settings() -> void:
		pass

func check_start() -> void:
	var host := Host.new()
	root.add_child(host)
	root.scaling_3d_scale = 1.0
	RendererChoice.check_at_start(host, {})
	var flagged: float = RendererChoice.scale_from(OS.get_cmdline_user_args())
	if flagged > 0.0:
		check(is_equal_approx(root.scaling_3d_scale, flagged), "--render-scale on the command line applied at the start, "
			+ "headless too: %s" % str(root.scaling_3d_scale))
	else:
		check(is_equal_approx(root.scaling_3d_scale, 1.0), "headless without the flag, the start leaves the scale alone")
	host.queue_free()

func check_ladder() -> void:
	for ceiling: float in [2.0, 1.0, 0.9, 0.85, 0.8, 0.75, 0.6, RenderScale.FLOOR, 0.4]:
		var ladder: Array[float] = RenderScale.steps_under(ceiling)
		var wanted: Array[float] = []
		for each: float in RendererChoice.SCALE_CHOICES:
			if each < ceiling and each >= RenderScale.FLOOR and not is_equal_approx(each, ceiling):
				wanted.append(each)
		var falling: bool = true
		for index: int in range(1, ladder.size()):
			falling = falling and ladder[index] < ladder[index - 1]
		check(is_equal_approx(ladder[0], ceiling), "ceiling %.2f: the ladder starts at the ceiling" % ceiling)
		check(falling, "ceiling %.2f: the ladder falls step by step: %s" % [ceiling, str(ladder)])
		check(ladder.slice(1).all(func(each: float) -> bool: return each in wanted) and wanted.all(func(each: float) -> bool: return each in ladder),
			"ceiling %.2f: below it every share of the menu from the floor up, and nothing else: %s" % [ceiling, str(ladder)])
		if ceiling <= RenderScale.FLOOR:
			check(ladder.size() == 1, "ceiling %.2f at or under the floor: the ceiling alone" % ceiling)
	check(is_equal_approx(RenderScale.budget_ms(30, 144.0), 1000.0 / 30.0), "a frame cap sets the budget")
	check(is_equal_approx(RenderScale.budget_ms(0, 144.0), 1000.0 / 144.0), "no cap: the screen's refresh")
	check(is_equal_approx(RenderScale.budget_ms(0, -1.0), 1000.0 / RenderScale.FALLBACK_HZ), "no refresh known: the fallback's")

func simulate(fixed: float, fill: float, budget: float, ceiling: float, frames: int, start: int = 0) -> Dictionary:
	var ladder: Array[float] = RenderScale.steps_under(ceiling)
	var step: int = clampi(start, 0, ladder.size() - 1)
	var samples: PackedFloat32Array = []
	var changes: PackedInt32Array = []
	var lowest: float = ladder[0]
	var highest: float = 0.0
	var noise: RandomNumberGenerator = RandomNumberGenerator.new()
	noise.seed = 7
	for frame: int in frames:
		var scale: float = ladder[step]
		lowest = minf(lowest, scale)
		highest = maxf(highest, scale)
		samples.append((fixed + fill * scale * scale) * noise.randf_range(0.93, 1.07))
		var next: int = RenderScale.next_step(step, ladder, samples, budget)
		if next != step:
			step = next
			samples = []
			changes.append(frame)
	return {"step": step, "scale": ladder[step], "changes": changes, "lowest": lowest, "highest": highest, "ladder": ladder}

func check_rule() -> void:
	var loads: Array = [[2.0, 10.0], [4.0, 30.0], [1.0, 60.0], [10.0, 14.0], [0.5, 4.0], [20.0, 40.0], [12.0, 3.0]]
	for budget: float in [1000.0 / 30.0, 1000.0 / 60.0, 1000.0 / 144.0]:
		for ceiling: float in [1.0, 0.75]:
			for each: Array in loads:
				for start: int in [0, 99]:
					var fixed: float = each[0]
					var fill: float = each[1]
					var run: Dictionary = simulate(fixed, fill, budget, ceiling, 6000, start)
					var words: String = "load %.1f + %.1f s^2, budget %.1f ms, ceiling %.2f, from step %d" % [fixed, fill, budget, ceiling, start]
					var changes: PackedInt32Array = run["changes"]
					check(changes.is_empty() or changes[changes.size() - 1] < 3000, "%s: settles, no change in the second half (%s)" % [words, str(changes)])
					check(float(run["lowest"]) >= RenderScale.FLOOR - 0.001 and float(run["highest"]) <= ceiling + 0.001,
						"%s: never under the floor nor over the ceiling" % words)
					var aim: float = budget * RenderScale.GPU_SHARE
					var settled: float = run["scale"]
					var cost: float = fixed + fill * settled * settled
					var ladder: Array[float] = run["ladder"]
					check(cost <= aim * 1.07 or is_equal_approx(settled, ladder[ladder.size() - 1]),
						"%s: settles where the GPU keeps the budget, or at the floor (%.2f at %.2f)" % [words, cost, settled])
					var floor_cost: float = fixed + fill * RenderScale.FLOOR * RenderScale.FLOOR
					if (fixed + fill * ceiling * ceiling) * pow(ceiling / RenderScale.FLOOR, 2.0) < aim * RenderScale.HEADROOM * 0.9 \
							or (start == 0 and fixed + fill * ceiling * ceiling < aim * 0.9):
						check(is_equal_approx(settled, ceiling), "%s: room to spare: at the ceiling (%.2f, floor %.2f)" % [words, settled, floor_cost])
	var ladder: Array[float] = RenderScale.steps_under(1.0)
	check(RenderScale.next_step(2, ladder, PackedFloat32Array(), 16.0) == 2, "no samples, no move")
	var slow: PackedFloat32Array = []
	slow.resize(RenderScale.DOWN_SAMPLES - 1)
	slow.fill(500.0)
	check(RenderScale.next_step(0, ladder, slow, 16.0) == 0, "too few samples, no move, however slow")
	slow.append(500.0)
	check(RenderScale.next_step(0, ladder, slow, 16.0) == 1, "enough slow samples: one step down, never more")
	check(RenderScale.next_step(ladder.size() - 1, ladder, slow, 16.0) == ladder.size() - 1, "at the floor, slow: stays")
	var quick: PackedFloat32Array = []
	quick.resize(RenderScale.UP_SAMPLES)
	quick.fill(0.1)
	check(RenderScale.next_step(0, ladder, quick, 16.0) == 0, "at the ceiling, quick: stays")
	check(RenderScale.next_step(3, ladder, quick, 16.0) == 2, "quick for the long window: one step up")
	check(RenderScale.next_step(3, ladder, quick.slice(0, RenderScale.UP_SAMPLES - 1), 16.0) == 3, "quick for less than it: stays")

func check_switch() -> void:
	check(not GraphicsSettings.dynamic_scale_in(PATH), "dynamic resolution is off as shipped")
	check(GraphicsSettings.write_dynamic_scale(true, PATH) and GraphicsSettings.dynamic_scale_in(PATH), "switched on, read back")
	check(GraphicsSettings.write_dynamic_scale(false, PATH) and not GraphicsSettings.dynamic_scale_in(PATH), "and off")
	check(RenderScale.dynamic_from(PackedStringArray(["--dynamic-scale=on"])) == "on"
		and RenderScale.dynamic_from(PackedStringArray(["--dynamic-scale=off"])) == "off"
		and RenderScale.dynamic_from(PackedStringArray(["--dynamic-scale=yes"])).is_empty()
		and RenderScale.dynamic_from(PackedStringArray()).is_empty(), "--dynamic-scale=on|off read, anything else is none")
	check(RenderScale.dynamic_for_run(PackedStringArray(["--dynamic-scale=on"])), "the flag wins for the run")

func check_owner() -> void:
	var owner := RenderScale.new()
	var now: Array[int] = [0]
	var gpu: Array[int] = [100000]
	owner.clock = func() -> int: return now[0]
	owner.gpu_source = func() -> int: return gpu[0]
	RenderScale.choose(root, 0.85)
	check(owner.watch(self), "the owner watches the root")
	var second := RenderScale.new()
	check(not second.watch(self) and RenderScale.owner_of(root) == owner, "a second owner of the same root is refused")
	check(is_equal_approx(owner.ceiling, 0.85) and same(owner.steps, RenderScale.steps_under(0.85)),
		"the owner takes the root's share as its ceiling: %s" % str(owner.steps))
	RenderScale.choose(root, 1.0)
	check(is_equal_approx(owner.ceiling, 1.0) and is_equal_approx(root.scaling_3d_scale, 1.0) and owner.step == 0,
		"a share chosen goes through the owner: its ceiling and the root's")
	owner.set_dynamic(true)
	now[0] += RenderScale.LEAST_GAP_MSEC
	for frame: int in RenderScale.LAG_FRAMES + RenderScale.DOWN_SAMPLES - 1:
		owner.on_drawn()
	check(owner.step == 0, "slow drawn frames, fewer than the window: no step")
	owner.on_drawn()
	check(owner.step == 1 and owner.changes == 1 and is_equal_approx(root.scaling_3d_scale, owner.steps[1]),
		"the window's worth of slow drawn frames: one step down, on the root")
	for frame: int in RenderScale.UP_SAMPLES * 3:
		owner.on_drawn()
	check(owner.step == 1, "slow still, but within the least gap: no second step")
	now[0] += RenderScale.LEAST_GAP_MSEC
	for frame: int in RenderScale.LAG_FRAMES + RenderScale.DOWN_SAMPLES:
		owner.on_drawn()
	check(owner.step == 2 and owner.changes == 2, "after the least gap, still slow: the next step down")
	now[0] += RenderScale.LEAST_GAP_MSEC
	var before: int = owner.samples.size()
	RenderingServer.render_loop_enabled = false
	for frame: int in 40:
		await process_frame
	RenderingServer.render_loop_enabled = true
	check(owner.step == 2 and owner.samples.size() == before, "frames that draw nothing give no sample and no step (%d -> %d)" % [before, owner.samples.size()])
	owner.ready = func() -> bool: return false
	owner.on_drawn()
	check(owner.samples.is_empty() and owner.step == 2, "the start not settled: the samples dropped, no step")
	owner.ready = Callable()
	gpu[0] = 0
	for frame: int in RenderScale.UP_SAMPLES * 2:
		owner.on_drawn()
	check(owner.step == 2 and owner.samples.is_empty(), "a GPU time of 0 is no sample")
	owner.set_dynamic(false)
	check(owner.step == 0 and is_equal_approx(root.scaling_3d_scale, 1.0), "switched off: back at the ceiling")
	owner.unwatch()
	check(RenderScale.owner_of(root) == null, "unwatched: the root has no owner")

func same(found: Array[float], wanted: Array) -> bool:
	if found.size() != wanted.size():
		return false
	for index: int in found.size():
		if not is_equal_approx(found[index], float(wanted[index])):
			return false
	return true
