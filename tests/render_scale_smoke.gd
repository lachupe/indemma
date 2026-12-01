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
	check(RendererChoice.scale_mode("forward_plus", 0.67) == FSR, "FSR 1 below 100 % on Forward+")
	check(RendererChoice.scale_mode("mobile", 0.75) == BILINEAR, "bilinear on Mobile, which has no FSR in Godot 4.7.2")
	check(RendererChoice.scale_mode("gl_compatibility", 0.75) == BILINEAR, "bilinear under Compatibility")
	check(RendererChoice.scale_mode("mobile", 1.0) == BILINEAR and RendererChoice.scale_mode("forward_plus", 1.0) == BILINEAR,
		"bilinear at 100 %, where nothing is scaled")
	var sub := SubViewport.new()
	root.add_child(sub)
	RendererChoice.apply_scale(root, 0.67, "forward_plus")
	check(is_equal_approx(root.scaling_3d_scale, 0.67) and root.scaling_3d_mode == FSR,
		"the root viewport receives the share and FSR: %s, mode %d" % [str(root.scaling_3d_scale), root.scaling_3d_mode])
	check(is_equal_approx(sub.scaling_3d_scale, 1.0), "a SubViewport keeps its own 100 %%: %s" % str(sub.scaling_3d_scale))
	RendererChoice.apply_scale(root, 0.5, "gl_compatibility")
	check(is_equal_approx(root.scaling_3d_scale, 0.5) and root.scaling_3d_mode == BILINEAR, "under Compatibility, bilinear")
	RendererChoice.apply_scale(root, 1.0)
	check(is_equal_approx(root.scaling_3d_scale, 1.0) and root.scaling_3d_mode == BILINEAR, "back to 100 %, bilinear")
	RendererChoice.apply_scale(null, 0.5) # nothing to scale: no error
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
