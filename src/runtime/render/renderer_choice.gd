class_name RendererChoice
extends RefCounted

# Which renderer the game starts with (docs/renderer-choice.md): Mobile on an integrated GPU, Forward+ on a discrete
# one, or what the player fixed under Game > Renderer. Measured on an Intel iGPU (archive: perf/igpu-2026-09-30.md (git tag docs-archive-2026-10-21)),
# Mobile drew the same scene at about half of Forward+'s GPU time.
#
# The engine picks its rendering method before any script runs, so the choice is written for the next start:
# project.godot names `user://renderer.cfg` as its project_settings_override, which ProjectSettings reads after
# project.godot, and a start that finds the wrong method running writes the file and starts again (once). A
# --rendering-method on the command line still wins, and so does the OpenGL 3 fallback where Vulkan is missing.
# Under Compatibility the adapter's type is unknown (DEVICE_TYPE_OTHER), so nothing is decided there.

const CFG: String = "user://renderer.cfg"
## Where run.sh moves CFG when the start again with it died within 10 s.
const FAILED: String = "user://renderer.cfg.failed"
const METHODS: Array[String] = ["forward_plus", "mobile", "gl_compatibility"]
## The saved setting's values (the user settings' "renderer"), as Game > Renderer lists them.
const CHOICES: Array[String] = ["auto", "forward_plus", "mobile", "gl_compatibility"]
const NAMES: Dictionary[String, String] = {"auto": "Auto", "forward_plus": "Forward+", "mobile": "Mobile",
	"gl_compatibility": "Compatibility"}
## The exit code that asks run.sh to start the game again (it exports INDEMMA_RELAUNCH_CODE).
const RELAUNCH_ENV: String = "INDEMMA_RELAUNCH_CODE"
## Set in a restarted process (by run.sh, or inherited through OS.set_restart_on_exit); with the user argument below,
## the guard against a second restart.
const RESTARTED_ENV: String = "INDEMMA_RESTARTED"
const RESTARTED_ARG: String = "--renderer-restarted"

## What this start decided, in words, for the StartupMonitor's renderer row: "" until decide() ran.
static var reason: String = ""

## The method `choice` wants on an adapter of type `adapter` (RenderingDevice.DeviceType): a fixed choice as it
## is; "auto" gives Mobile on an integrated GPU (or a CPU device) and Forward+ on anything else, and nothing ("")
## where the adapter is unknown (Compatibility reports DEVICE_TYPE_OTHER).
static func wanted(choice: String, adapter: int) -> String:
	if choice in METHODS:
		return choice
	if adapter == RenderingDevice.DEVICE_TYPE_OTHER:
		return ""
	if adapter in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU]:
		return "mobile"
	return "forward_plus"

## Whether to write `want` and start again: something is wanted, it is not what runs, what runs is what the project
## settings asked for (otherwise the command line or the OpenGL fallback decided, and a restart would change
## nothing), the method was not pinned on the command line, and this process is not itself a restart.
static func needs_restart(want: String, running: String, configured: String, restarted: bool,
		pinned: bool = false) -> bool:
	return want != "" and want != running and running == configured and not restarted and not pinned

## Writes `method` to `path` as the project settings override, then reads it back: whether it holds there now.
static func write(method: String, path: String = CFG) -> bool:
	if not method in METHODS:
		return false
	var file: ConfigFile = _open(path) # the frame cap in the same file stays
	file.set_value("rendering", "renderer/rendering_method", method)
	if file.save(path) != OK:
		return false
	return configured_in(path) == method

## The method the override file at `path` names, "" where there is none.
static func configured_in(path: String = CFG) -> String:
	var file := ConfigFile.new()
	if not FileAccess.file_exists(path) or file.load(path) != OK:
		return ""
	return str(file.get_value("rendering", "renderer/rendering_method", ""))

## Takes the override away (Auto on a machine whose adapter this start cannot see): the project's own method next.
## The frame cap in the same file stays; a file left with nothing in it goes.
static func forget(path: String = CFG) -> void:
	if not FileAccess.file_exists(path):
		return
	var file: ConfigFile = _open(path)
	if file.has_section_key("rendering", "renderer/rendering_method"):
		file.erase_section_key("rendering", "renderer/rendering_method")
	if file.get_sections().is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	else:
		file.save(path)

## The file at `path` as it stands, or an empty one.
static func _open(path: String) -> ConfigFile:
	var file := ConfigFile.new()
	if FileAccess.file_exists(path) and file.load(path) != OK:
		file = ConfigFile.new()
	return file

# --- The frame cap ---------------------------------------------------------------------------------------------------
#
# Measured on an Intel iGPU laptop (archive: perf/igpu-2026-09-30.md (git tag docs-archive-2026-10-21), CHANGELOG 2026-09-30), the main thread took 45-83 %
# of a core while walking: frames as fast as the GPU would draw them, each with its ~11 ms of script and renderer
# work. The user: "fps cap should be configurable, at least via some settings file", and the default 30 frames a
# second on an integrated GPU, none on a discrete one. The cap is the engine's own `application/run/max_fps`, kept in
# the same override file as the renderer (CFG, section [application], key run/max_fps; 0 is none), so the engine
# applies it from the first frame; it can be edited there by hand. Game > Frame rate cap sets it at once
# (Engine.max_fps) and writes it. Where the file has none, the start writes the adapter's default (default_fps())
# and marks it as the automatic one ([indemma] auto_max_fps): a later start with other hardware decides it again,
# while a value the player chose, or wrote by hand (anything differing from the mark), is left alone.

## The frame caps Game > Graphics… offers; 0 is none.
const FPS_CHOICES: Array[int] = [0, 30, 60, 120]
const FPS_SECTION: String = "application"
const FPS_KEY: String = "run/max_fps"
## Where the start notes the cap it chose itself (not ProjectSettings' business, which reads it as a stray setting).
const AUTO_SECTION: String = "indemma"
const AUTO_KEY: String = "auto_max_fps"
## The cap on an integrated GPU (or a CPU device), unless the player chose another.
const INTEGRATED_FPS: int = 30

## The cap an adapter of type `adapter` gets by default: INTEGRATED_FPS on an integrated GPU or a CPU device, none on
## anything else, the unknown adapter under Compatibility included.
static func default_fps(adapter: int) -> int:
	if adapter in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU]:
		return INTEGRATED_FPS
	return 0

## The cap the file at `path` names, -1 where it names none.
static func fps_in(path: String = CFG) -> int:
	var file: ConfigFile = _open(path)
	var value: Variant = file.get_value(FPS_SECTION, FPS_KEY, -1)
	return maxi(int(value), 0) if (value is int or value is float) and int(value) >= 0 else -1

## Whether the cap in the file at `path` is the one a start chose by itself (and may choose again).
static func fps_automatic(path: String = CFG) -> bool:
	var file: ConfigFile = _open(path)
	return file.has_section_key(AUTO_SECTION, AUTO_KEY) and file.has_section_key(FPS_SECTION, FPS_KEY) \
		and int(file.get_value(AUTO_SECTION, AUTO_KEY, -1)) == int(file.get_value(FPS_SECTION, FPS_KEY, -2))

## Writes the cap `fps` to the file at `path`, the renderer in it kept; `automatic` marks it as the start's own
## choice. Reads it back: whether it holds there now.
static func write_fps(fps: int, path: String = CFG, automatic: bool = false) -> bool:
	if fps < 0:
		return false
	var file: ConfigFile = _open(path)
	file.set_value(FPS_SECTION, FPS_KEY, fps)
	if automatic:
		file.set_value(AUTO_SECTION, AUTO_KEY, fps)
	elif file.has_section_key(AUTO_SECTION, AUTO_KEY):
		file.erase_section_key(AUTO_SECTION, AUTO_KEY)
	if file.save(path) != OK:
		return false
	return fps_in(path) == fps and fps_automatic(path) == automatic

## The start's cap for an adapter of type `adapter`: what the file at `path` holds where the player chose it (or wrote
## it by hand), otherwise the adapter's default, written there (marked automatic) so that the next start has it
## from its first frame.
static func settle_fps(adapter: int, path: String = CFG) -> int:
	var held: int = fps_in(path)
	if held >= 0 and not fps_automatic(path):
		return held
	var fps: int = default_fps(adapter)
	if held != fps or not fps_automatic(path):
		write_fps(fps, path, true)
	return fps

static func fps_name(fps: int) -> String:
	return "Off" if fps <= 0 else "%d fps" % fps

# --- The render scale ------------------------------------------------------------------------------------------------
#
# The frame-cost round (archive: perf/frame-cost-2026-10-07/RESULTS-2026-10-09.md (git tag docs-archive-2026-10-21)) found the ThinkPad's Intel iGPU frame
# fill-bound at 1920x1080 on Mobile: 30-100 ms of GPU a frame, and half the resolution alone gave back 63 ms (median).
# So the root viewport's 3D is drawn at a share of the window's size and scaled up (TODO P.16): FSR 1 where the
# renderer has it (Forward+ and Mobile), bilinear under Compatibility (which has no FSR) and at 100 %, where nothing
# is scaled. Only the root viewport's 3D: the HUD, its text and every SubViewport (the minimap's cache, the profile
# screen's portrait, the warm-ups' views) stay at the full size, since scaling_3d is the viewport's own and a
# SubViewport does not take its parent's. The share is the engine's own `rendering/scaling_3d/scale` in the same
# override file as the renderer and the frame cap (CFG, [rendering] scaling_3d/scale), so the engine applies it from
# the first frame; the mode is set by the start, since it depends on the renderer that runs. As with the frame cap,
# a start that finds none writes the default (70 % on an integrated GPU or a CPU device, 100 % elsewhere; the user,
# 2026-11-20, after the laptop's pictures at 1.0 and 0.7: Bree 34 -> 18 ms of GPU, storage/perf/laptop-7fps-2026-11-20.md)
# marked as its own ([indemma] auto_render_scale), and a value chosen under Game > Render scale or written by hand
# is left alone. `--render-scale=0.75` after `--` wins over both, for this run only (probes).

## The shares Game > Graphics… offers.
const SCALE_CHOICES: Array[float] = [1.0, 0.85, 0.75, 0.7, 0.5]
const SCALE_SECTION: String = "rendering"
const SCALE_KEY: String = "scaling_3d/scale"
const AUTO_SCALE_KEY: String = "auto_render_scale"
## Full resolution by default; an integrated GPU or a CPU device draws at INTEGRATED_SCALE (FEAT.327).
const DEFAULT_SCALE: float = 1.0
const INTEGRATED_SCALE: float = 0.7
const SCALE_ARGUMENT: String = "--render-scale="
## What a share is held to, from a file or the command line.
const SCALE_MIN: float = 0.25
const SCALE_MAX: float = 2.0

## The share an adapter of type `adapter` gets by default: INTEGRATED_SCALE on an integrated GPU or a CPU device
## (pixel-bound there: the laptop's views cost the whole 30 fps budget at full size), full resolution elsewhere.
static func default_scale(adapter: int) -> float:
	if adapter in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_CPU]:
		return INTEGRATED_SCALE
	return DEFAULT_SCALE

## The share the file at `path` names, -1 where it names none (or one out of SCALE_MIN..SCALE_MAX).
static func scale_in(path: String = CFG) -> float:
	var value: Variant = _open(path).get_value(SCALE_SECTION, SCALE_KEY, -1.0)
	if not (value is int or value is float) or float(value) < SCALE_MIN or float(value) > SCALE_MAX:
		return -1.0
	return float(value)

## Whether the share in the file at `path` is the one a start chose by itself (and may choose again).
static func scale_automatic(path: String = CFG) -> bool:
	var file: ConfigFile = _open(path)
	return file.has_section_key(AUTO_SECTION, AUTO_SCALE_KEY) and file.has_section_key(SCALE_SECTION, SCALE_KEY) \
		and is_equal_approx(float(file.get_value(AUTO_SECTION, AUTO_SCALE_KEY, -1.0)),
			float(file.get_value(SCALE_SECTION, SCALE_KEY, -2.0)))

## Writes the share `scale` to the file at `path`, the renderer and the cap in it kept; `automatic` marks it as the
## start's own choice. Reads it back: whether it holds there now.
static func write_scale(scale: float, path: String = CFG, automatic: bool = false) -> bool:
	if scale < SCALE_MIN or scale > SCALE_MAX:
		return false
	var file: ConfigFile = _open(path)
	file.set_value(SCALE_SECTION, SCALE_KEY, scale)
	if automatic:
		file.set_value(AUTO_SECTION, AUTO_SCALE_KEY, scale)
	elif file.has_section_key(AUTO_SECTION, AUTO_SCALE_KEY):
		file.erase_section_key(AUTO_SECTION, AUTO_SCALE_KEY)
	if file.save(path) != OK:
		return false
	return is_equal_approx(scale_in(path), scale) and scale_automatic(path) == automatic

## The start's share for an adapter of type `adapter`: what the file at `path` holds where the player chose it (or
## wrote it by hand), otherwise the adapter's default, written there (marked automatic).
static func settle_scale(adapter: int, path: String = CFG) -> float:
	var held: float = scale_in(path)
	if held > 0.0 and not scale_automatic(path):
		return held
	var scale: float = default_scale(adapter)
	if not is_equal_approx(held, scale) or not scale_automatic(path):
		write_scale(scale, path, true)
	return scale

## The share `--render-scale=` names among `arguments` (the user arguments, after `--`), -1 where none or not a
## number in SCALE_MIN..SCALE_MAX.
static func scale_from(arguments: PackedStringArray) -> float:
	for argument: String in arguments:
		if argument.begins_with(SCALE_ARGUMENT):
			var text: String = argument.trim_prefix(SCALE_ARGUMENT)
			if text.is_valid_float() and float(text) >= SCALE_MIN and float(text) <= SCALE_MAX:
				return float(text)
	return -1.0

## The share this run draws at: `--render-scale=` among `arguments` wins for the run; otherwise what the file at
## `path` holds, -1 where it holds none (the start then settles the adapter's default: settle_scale()).
static func scale_for_run(arguments: PackedStringArray, path: String = CFG) -> float:
	var flagged: float = scale_from(arguments)
	return flagged if flagged > 0.0 else scale_in(path)

## How a share `scale` is drawn under the rendering method `method`: FSR 1 below 100 % on Forward+, bilinear on Mobile
## and Compatibility (Godot 4.7.2 has FSR on Forward+ alone: asked on Mobile it warns "FSR1 3D scaling is only
## available when using the Forward+ renderer" and draws bilinear; the user saw it, 2026-10-09) and at 100 % or more.
static func scale_mode(method: String, scale: float) -> Viewport.Scaling3DMode:
	if method != "forward_plus" or scale >= 1.0:
		return Viewport.SCALING_3D_MODE_BILINEAR
	return Viewport.SCALING_3D_MODE_FSR

## Draws `viewport`'s 3D at the share `scale`, in the mode the running renderer (or `method`) has for it.
static func apply_scale(viewport: Viewport, scale: float, method: String = "") -> void:
	if viewport == null:
		return
	viewport.scaling_3d_mode = scale_mode(method if not method.is_empty()
		else RenderingServer.get_current_rendering_method(), scale)
	viewport.scaling_3d_scale = scale

static func scale_name(scale: float) -> String:
	return "%d %%" % roundi(scale * 100.0)

## Whether this process was started again for its renderer already.
static func restarted() -> bool:
	return OS.get_environment(RESTARTED_ENV) == "1" or RESTARTED_ARG in OS.get_cmdline_user_args()

## Whether --rendering-method was given on the command line. main.cpp consumes it, so it is missing from
## OS.get_cmdline_args(); on Linux /proc/self/cmdline still has it. run.sh also says so (INDEMMA_RENDERER_PINNED).
static func pinned() -> bool:
	if OS.get_environment("INDEMMA_RENDERER_PINNED") == "1":
		return true
	for argument: String in process_arguments():
		if argument.begins_with("--rendering-method"):
			return true
	return false

## Whether --max-fps was given on the command line (consumed by main.cpp, as --rendering-method is).
static func pinned_fps() -> bool:
	for argument: String in process_arguments():
		if argument.begins_with("--max-fps"):
			return true
	return false

## This process's whole command line, the executable first, from /proc/self/cmdline (Linux); empty elsewhere.
static func process_arguments() -> PackedStringArray:
	var file := FileAccess.open("/proc/self/cmdline", FileAccess.READ)
	if file == null:
		return PackedStringArray()
	var bytes := PackedByteArray()
	while not file.eof_reached() and bytes.size() < 65536:
		var chunk: PackedByteArray = file.get_buffer(4096)
		if chunk.is_empty():
			break
		bytes.append_array(chunk)
	return _split_nul(bytes)

static func _split_nul(bytes: PackedByteArray) -> PackedStringArray:
	var out := PackedStringArray()
	var start: int = 0
	for index: int in range(bytes.size() + 1):
		if index == bytes.size() or bytes[index] == 0:
			if index > start:
				out.append(bytes.slice(start, index).get_string_from_utf8())
			start = index + 1
	return out

## The start's decision for `choice` (the saved setting): the method to restart with, or "" to go on. Writes the
## override file (`path`, CFG but in the tests) before it says to restart; a file that cannot be written means no
## restart. Sets `reason`.
static func decide(choice: String, path: String = CFG) -> String:
	var adapter: int = RenderingServer.get_video_adapter_type()
	var running: String = RenderingServer.get_current_rendering_method()
	var configured: String = str(ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method"))
	var want: String = wanted(choice, adapter)
	var is_pinned: bool = pinned()
	reason = "%s on %s, %s" % [name_of(running), adapter_words(),
		"chosen under Game > Renderer" if choice in METHODS else "automatic"]
	if want == "":
		reason += " (the adapter's type is unknown under Compatibility: nothing decided)"
	elif want != running:
		reason += " (%s wanted; %s)" % [name_of(want), "pinned on the command line" if is_pinned
			else "restarted once already" if restarted() else "the OpenGL fallback decided" if running != configured
			else "restarting"]
	if not needs_restart(want, running, configured, restarted(), is_pinned):
		return ""
	# run.sh moves the file aside when the start it asked for died at once: Auto does not ask for that method again.
	if choice == "auto" and configured_in(path + ".failed") == want:
		reason = "%s on %s, automatic (%s died at its last start: %s)" % [name_of(running), adapter_words(),
			name_of(want), path + ".failed"]
		return ""
	if not write(want, path):
		reason += "; %s could not be written" % path
		return ""
	return want

## Quits so that the game starts again with the method just written: with INDEMMA_RELAUNCH_CODE where run.sh waits
## for it, otherwise through the engine's own restart (an export, a bare binary), which runs the same executable.
## Its arguments are this process's own from /proc/self/cmdline, since main.cpp consumes --path, --gpu-index,
## --display-driver and the like and OS.get_cmdline_args() lacks them; elsewhere what OS.get_cmdline_args() has,
## with the project's path given again where this is not an export.
static func restart(tree: SceneTree) -> void:
	var code: String = OS.get_environment(RELAUNCH_ENV)
	if code.is_valid_int():
		tree.quit(int(code))
		return
	var arguments: PackedStringArray = restart_arguments(process_arguments(), OS.get_cmdline_args(),
		OS.get_cmdline_user_args(), "" if OS.has_feature("template") else ProjectSettings.globalize_path("res://"))
	OS.set_environment(RESTARTED_ENV, "1")
	OS.set_restart_on_exit(true, arguments)
	tree.quit(0)

## The arguments for the engine's restart: `whole` (the process's command line, executable first) without the
## executable where there is one, otherwise `engine` + ("--path", `project` where given and missing) + "--" + `user`;
## RESTARTED_ARG last, among the user arguments.
static func restart_arguments(whole: PackedStringArray, engine: PackedStringArray, user: PackedStringArray,
		project: String) -> PackedStringArray:
	var arguments := PackedStringArray()
	if whole.size() > 1:
		arguments = whole.slice(1)
		if not "--" in arguments and not "++" in arguments:
			arguments.append("--")
	else:
		arguments = engine.duplicate()
		if not project.is_empty() and not "--path" in arguments:
			arguments.append_array(["--path", project])
		arguments.append("--")
		arguments.append_array(user)
	arguments.append(RESTARTED_ARG)
	return arguments

## Game > Graphics…, its renderer: remembers `choice` for the next start. A fixed method is written as it is; Auto writes what this
## adapter wants, or takes the file away where the adapter is unknown, so that the next start decides. Returns the
## line to show.
static func choose(choice: String) -> String:
	var method: String = wanted(choice, RenderingServer.get_video_adapter_type())
	if choice == "auto" and configured_in(FAILED) == method:
		method = ""
	if method.is_empty():
		forget()
	elif not write(method):
		return "Could not write %s" % CFG
	var running: String = RenderingServer.get_current_rendering_method()
	if (method if not method.is_empty() else "forward_plus") == running: # without the file, the project's Forward+
		return "Renderer: %s (%s now)" % [NAMES.get(choice, choice), name_of(running)]
	return "Renderer: %s. Applies on restart" % NAMES.get(choice, choice)

static func name_of(method: String) -> String:
	return NAMES.get(method, method)

## The adapter, as the StartupMonitor's row says it.
static func adapter_words() -> String:
	var adapter_name: String = RenderingServer.get_video_adapter_name()
	var kind: String = {RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: "integrated GPU",
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU: "discrete GPU", RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU: "virtual GPU",
		RenderingDevice.DEVICE_TYPE_CPU: "CPU"}.get(RenderingServer.get_video_adapter_type(), "type unknown")
	return "%s, %s" % [adapter_name if not adapter_name.is_empty() else "no adapter", kind]

## The StartupMonitor's renderer row: {label, note}.
static func summary() -> Dictionary:
	var running: String = RenderingServer.get_current_rendering_method()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var scale: String = "" if tree == null else "; render scale %s" % scale_name(tree.root.scaling_3d_scale)
	return {"label": name_of(running), "note": "%s; frame rate cap %s%s" % [reason if not reason.is_empty() else "%s on %s"
		% [name_of(running), adapter_words()], fps_name(Engine.max_fps), scale]}

## A saved choice as one of CHOICES; anything else (a hand-edited file) is "auto".
static func normal(value: Variant) -> String:
	var choice: String = str(value)
	return choice if choice in CHOICES else "auto"

## The game's start, right after the user settings were read (`settings`, its parsed contents or anything else):
## takes the saved choice into `host`'s renderer_choice and, for a game that keeps settings (persist_settings), in a
## window (not headless) and not on the web, decides. Where the start must begin again on another method it says so
## on `host` (flash()), quits two frames on and returns true: the caller then loads nothing.
static func check_at_start(host: Node, settings: Variant) -> bool:
	var choice: String = normal((settings as Dictionary).get("renderer", "auto") if settings is Dictionary else "auto")
	host.set("renderer_choice", choice)
	# The render scale on the command line holds for this run, whatever is saved (probes, tests).
	var flagged: float = scale_from(OS.get_cmdline_user_args())
	if flagged > 0.0:
		apply_scale(host.get_viewport(), flagged)
	if not bool(host.get("persist_settings")) or DisplayServer.get_name() == "headless" or OS.has_feature("web"):
		return false
	# The frame cap: the engine took it from the file already where there was one; the adapter's default otherwise.
	# A --max-fps on the command line wins, as it does over the file.
	if not pinned_fps():
		Engine.max_fps = settle_fps(RenderingServer.get_video_adapter_type())
	# The render scale: the engine took the share from the file already; the mode follows the renderer that runs.
	if flagged <= 0.0:
		apply_scale(host.get_viewport(), settle_scale(RenderingServer.get_video_adapter_type()))
	var method: String = decide(choice)
	if method.is_empty():
		# The second start says that it is the second, so that the command line reads as one story.
		if restarted():
			print(started_again_notice(RenderingServer.get_current_rendering_method()))
		return false
	# Said three times over, since a window that closes by itself at the first start was taken for a crash (the
	# user, release build, 2026-10-01): on the command line, in the notice line, and in the middle of the screen
	# for long enough to be read.
	var words: String = restart_notice(method, adapter_words())
	print(words)
	host.call("flash", words)
	show_notice(host, words)
	restart_soon(host.get_tree(), NOTICE_SECONDS)
	return true

## How long the notice stands before the game quits for the restart.
const NOTICE_SECONDS: float = 1.5

## What the game says before it quits to start again on `method`: what happens, why, and that it happens once.
static func restart_notice(method: String, adapter: String) -> String:
	return "Indemma: switching to the %s renderer for this GPU (%s) and restarting once. This is not a crash." % [
		name_of(method), adapter]

## What the start after that says on the command line.
static func started_again_notice(method: String) -> String:
	return "Indemma: started again on the %s renderer." % name_of(method)

## The notice in the middle of the screen, over everything, on a dark ground: nothing of the map is loaded yet,
## so it is all there is to see. Returns the layer it stands on.
static func show_notice(host: Node, words: String) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "RestartNotice"
	layer.layer = 120
	var ground := ColorRect.new()
	ground.color = Color(0.0, 0.0, 0.0, 0.6)
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ground)
	var label := Label.new()
	label.name = "Words"
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 22)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(label)
	host.add_child(layer)
	return layer

## Quits for the restart `seconds` and two frames on, so that the notice is drawn and can be read first.
static func restart_soon(tree: SceneTree, seconds: float = 0.0) -> void:
	await tree.process_frame
	await tree.process_frame
	if seconds > 0.0:
		await tree.create_timer(seconds).timeout
	restart(tree)
