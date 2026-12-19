# tier: fast
extends "res://tests/test_support.gd"

# The automatic renderer choice (RendererChoice, docs/renderer-choice.md).
#
#   ./run.sh --headless --script tests/renderer_choice_smoke.gd
#   ./run.sh --headless --script tests/renderer_choice_smoke.gd -- --expect-method=mobile
#   ./run.sh --headless --rendering-method forward_plus --script tests/renderer_choice_smoke.gd -- --expect-pinned
#
# Synthetic: what Auto and a fixed choice want on each adapter type; when a start restarts (never twice, never
# against the command line or the OpenGL fallback, never with nothing wanted); the override file written and read
# back, a method that is none and a path that cannot be written refused; a choice from a hand-edited file taken as
# Auto; decide() writing the file only when it restarts; the StartupMonitor's renderer row, done from the start and logged before the
# settled line; check_at_start() taking the saved choice and never restarting headless. All in files of its own under user://, never user://renderer.cfg.
#
# The frame cap (Game > Frame rate cap): 30 by default on an integrated GPU, none on a discrete one; [application]
# run/max_fps in the same file, written and read back beside the renderer without either losing the other; the start's
# own default marked and decided again, a value chosen or written by hand left alone; headless, nothing changes.
#
# --expect-fps=N: Engine.max_fps is N from the start, as user://renderer.cfg's run/max_fps asked (run it with the
# engine itself, not run.sh, which starts scripts with --max-fps 0).
# --expect-method=M: the engine runs M, as user://renderer.cfg asked (the override applied; run it with a
# renderer.cfg in a temporary XDG_DATA_HOME). --expect-pinned: --rendering-method was seen on the command line.

var PATH: String = test_path("renderer-smoke.cfg")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check_wanted()
	check_needs_restart()
	check_file()
	check_decide()
	check_in_force()
	check_monitor()
	check_host()
	check_restart_arguments()
	check_fps()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--expect-method="):
			var expected: String = argument.trim_prefix("--expect-method=")
			var running: String = RenderingServer.get_current_rendering_method()
			var configured: String = str(ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method"))
			print("  running %s, configured %s, renderer.cfg %s (%s)" % [running, configured,
				RendererChoice.configured_in(), ProjectSettings.globalize_path(RendererChoice.CFG)])
			check(running == expected and configured == expected, "the override applied: %s wanted, %s runs, %s configured"
				% [expected, running, configured])
		elif argument.begins_with("--expect-fps="):
			var fps: int = int(argument.trim_prefix("--expect-fps="))
			print("  Engine.max_fps %d, renderer.cfg %d" % [Engine.max_fps, RendererChoice.fps_in()])
			check(Engine.max_fps == fps and int(ProjectSettings.get_setting_with_override("application/run/max_fps")) == fps,
				"the frame cap in the override applied from the start: %d wanted, %d" % [fps, Engine.max_fps])
		elif argument == "--expect-pinned":
			check(RendererChoice.pinned(), "--rendering-method seen on the command line")
	if not "--expect-pinned" in OS.get_cmdline_user_args() and OS.get_environment("INDEMMA_RENDERER_PINNED") != "1":
		check(not RendererChoice.pinned(), "not pinned without --rendering-method")
	print("renderer_choice_smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func check_wanted() -> void:
	var blind: Dictionary = StartPick.machine("")
	for method: String in RendererChoice.METHODS:
		for seen: Dictionary in [blind, StartPick.machine("Some Card 1", "integrated", 16000, "Linux"),
				StartPick.machine("Some Card 2", "discrete", 16000, "Linux")]:
			check(RendererChoice.wanted(method, seen) == method, "a fixed choice is wanted as it is: %s on %s" % [method, seen])
	check(RendererChoice.wanted("auto", blind) == "" and RendererChoice.wanted("nonsense", blind) == "",
		"Auto on an adapter whose kind this start cannot see wants nothing")
	for kind: String in StartPick.KINDS.values():
		var seen: Dictionary = StartPick.machine("Some Card 3", kind, 16000, "Linux")
		check(RendererChoice.wanted("auto", seen) == str(StartPick.pick(seen, StartPick.table())["renderer"])
			and RendererChoice.wanted("auto", seen) in RendererChoice.METHODS,
			"Auto on a %s adapter wants the table's renderer: %s" % [kind, RendererChoice.wanted("auto", seen)])
	check(RendererChoice.normal("mobile") == "mobile" and RendererChoice.normal("auto") == "auto"
		and RendererChoice.normal("vulkan") == "auto" and RendererChoice.normal(null) == "auto" and RendererChoice.normal(3) == "auto",
		"a saved choice that is none is Auto")

func check_needs_restart() -> void:
	# want, running, configured, restarted, pinned -> restart
	var table: Array[Array] = [
		["mobile", "forward_plus", "forward_plus", false, false, true], # an iGPU's first start
		["forward_plus", "mobile", "mobile", false, false, true], # back to a discrete GPU
		["mobile", "mobile", "mobile", false, false, false], # already right
		["mobile", "forward_plus", "forward_plus", true, false, false], # restarted once already: never twice
		["mobile", "forward_plus", "mobile", false, false, false], # the command line (or a fallback) decided
		["mobile", "gl_compatibility", "mobile", false, false, false], # the OpenGL fallback
		["mobile", "forward_plus", "forward_plus", false, true, false], # pinned to what the file says anyway
		["", "gl_compatibility", "gl_compatibility", false, false, false], # nothing wanted
		["gl_compatibility", "forward_plus", "forward_plus", false, false, true], # a fixed Compatibility
	]
	for row: Array in table:
		check(RendererChoice.needs_restart(row[0], row[1], row[2], row[3], row[4]) == row[5],
			"needs_restart%s should be %s" % [str(row.slice(0, 5)), row[5]])

func check_file() -> void:
	RendererChoice.forget(PATH)
	check(RendererChoice.configured_in(PATH) == "", "no file, nothing configured")
	check(RendererChoice.write("mobile", PATH) and RendererChoice.configured_in(PATH) == "mobile", "written and read back")
	var text: String = FileAccess.get_file_as_string(PATH)
	check("[rendering]" in text and "renderer/rendering_method=\"mobile\"" in text,
		"the override's section and key, as ProjectSettings reads them: %s" % text)
	check(RendererChoice.write("forward_plus", PATH) and RendererChoice.configured_in(PATH) == "forward_plus", "rewritten")
	check(not RendererChoice.write("dummy", PATH) and RendererChoice.configured_in(PATH) == "forward_plus",
		"a method that is none is not written")
	check(not RendererChoice.write("mobile", "/proc/renderer-smoke.cfg"), "a path that cannot be written: false")
	RendererChoice.forget(PATH)
	check(not FileAccess.file_exists(PATH), "forgotten")

func check_decide() -> void:
	var running: String = RenderingServer.get_current_rendering_method()
	var other: String = "mobile" if running != "mobile" else "forward_plus"
	RendererChoice.forget(PATH)
	# Headless the adapter is unknown: Auto decides nothing and writes nothing.
	var adapter: int = RenderingServer.get_video_adapter_type()
	if adapter == RenderingDevice.DEVICE_TYPE_OTHER:
		check(RendererChoice.decide("auto", PATH) == "" and not FileAccess.file_exists(PATH), "Auto with no adapter: nothing")
		check("unknown" in RendererChoice.reason, "and says why: " + RendererChoice.reason)
	check(RendererChoice.decide(running, PATH) == "" and not FileAccess.file_exists(PATH), "the method that runs: no restart")
	var configured: String = str(ProjectSettings.get_setting_with_override("rendering/renderer/rendering_method"))
	var pinned_or_restarted: bool = RendererChoice.pinned() or RendererChoice.restarted() or running != configured
	var asked: String = RendererChoice.decide(other, PATH)
	if pinned_or_restarted:
		check(asked == "" and not FileAccess.file_exists(PATH), "pinned or restarted: no restart (%s)" % RendererChoice.reason)
	else:
		check(asked == other and RendererChoice.configured_in(PATH) == other,
			"another fixed method: written, then a restart (%s)" % RendererChoice.reason)
	check(RendererChoice.decide(other, "/proc/renderer-smoke.cfg") == "", "a file that cannot be written: no restart")
	RendererChoice.forget(PATH)
	print("  decide: " + RendererChoice.reason)

func check_in_force() -> void:
	RendererChoice.forget(PATH)
	var table: Dictionary = {"renderer": "forward_plus", "preset": "full", "row": "smoke-row", "why": "a made-up row"}
	check(GraphicsSettings.store_preset("laptop", PATH), "the Laptop preset is stored")
	var told: String = RendererChoice.in_force_words(table, PATH)
	check("settings in force: Laptop" in told and "would give Full" in told, "the start note names the Laptop rows in force, not the table's Full: " + told)
	check(GraphicsSettings.store_preset("full", PATH), "the Full preset is stored")
	told = RendererChoice.in_force_words(table, PATH)
	check("settings in force: Full" in told and not "would give" in told, "the table's own preset in force: " + told)
	RendererChoice.forget(PATH)
	GraphicsSettings.forget_start_rows(PATH)

## Stands in for MapExplorer at the start and in the menu.
class Host extends Node:
	var renderer_choice: String = "auto"
	var persist_settings: bool = true
	var flashed: String = ""
	var remembered: int = 0
	func flash(text: String) -> void:
		flashed = text
	func remember_settings() -> void:
		remembered += 1

func check_host() -> void:
	var host := Host.new()
	root.add_child(host)
	check(not RendererChoice.check_at_start(host, {"renderer": "mobile"}) and host.renderer_choice == "mobile",
		"the saved choice taken; headless, never a restart")
	check(not RendererChoice.check_at_start(host, {"renderer": "vulkan"}) and host.renderer_choice == "auto",
		"a choice that is none is Auto")
	check(not RendererChoice.check_at_start(host, null) and host.renderer_choice == "auto", "no settings file: Auto")
	check(host.flashed.is_empty(), "and nothing said")
	host.queue_free()

func check_restart_arguments() -> void:
	var R: String = RendererChoice.RESTARTED_ARG
	check(RendererChoice.restart_arguments(PackedStringArray(["godot", "--path", "/p", "--gpu-index", "1", "--", "--map=x"]),
		PackedStringArray(), PackedStringArray(), "") == PackedStringArray(["--path", "/p", "--gpu-index", "1", "--", "--map=x", R]),
		"the whole command line kept, consumed arguments too, the mark among the user arguments")
	check(RendererChoice.restart_arguments(PackedStringArray(["godot", "--display-driver", "x11"]), PackedStringArray(),
		PackedStringArray(), "") == PackedStringArray(["--display-driver", "x11", "--", R]), "a -- added where there was none")
	check(RendererChoice.restart_arguments(PackedStringArray(), PackedStringArray(["--verbose"]), PackedStringArray(["--map=x"]),
		"/p") == PackedStringArray(["--verbose", "--path", "/p", "--", "--map=x", R]), "without /proc: the engine's, the path, the user's")
	check(RendererChoice.restart_arguments(PackedStringArray(), PackedStringArray(), PackedStringArray(), "")
		== PackedStringArray(["--", R]), "an export without arguments")
	var whole: PackedStringArray = RendererChoice.process_arguments()
	if OS.get_name() == "Linux":
		check(whole.size() > 2 and "--headless" in whole, "this process's command line read: %s" % str(whole))

func check_monitor() -> void:
	# Given the row's source as the explorer gives it (MapExplorer.startup).
	var monitor := StartupMonitor.new(RendererChoice.summary)
	var log_path: String = test_path("renderer-smoke-startup.jsonl")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(log_path))
	monitor.log_path = log_path
	monitor.start_run("x.xml")
	var rows: Dictionary = {}
	for row: Dictionary in monitor.snapshot()["stages"]:
		rows[row["id"]] = row
	var row: Dictionary = rows.get(StartupMonitor.RENDERER, {})
	check(row.get("state") == "done" and StartupMonitor.describe(row) == RendererChoice.name_of(
		RenderingServer.get_current_rendering_method()), "the renderer row, done from the start: %s" % str(row))
	check(StartupMonitor.explanation(row).contains("This time: "), "and what decided it: " + StartupMonitor.explanation(row))
	monitor.fail("map", "test")
	var lines: PackedStringArray = FileAccess.get_file_as_string(log_path).split("\n", false)
	check(lines.size() >= 3 and JSON.parse_string(lines[lines.size() - 2]).get("stage") == StartupMonitor.RENDERER,
		"logged just before the settled line: %s" % str(lines))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(log_path))

func check_fps() -> void:
	const I := RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU
	const D := RenderingDevice.DEVICE_TYPE_DISCRETE_GPU
	check(RendererChoice.default_fps(I) == 30 and RendererChoice.default_fps(RenderingDevice.DEVICE_TYPE_CPU) == 30
		and RendererChoice.default_fps(D) == 0 and RendererChoice.default_fps(RenderingDevice.DEVICE_TYPE_OTHER) == 0
		and RendererChoice.default_fps(RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU) == 0,
		"30 fps on an integrated GPU, no cap on a discrete one or an unknown adapter")
	check(Array(RendererChoice.FPS_CHOICES) == [0, 30, 60, 120], "the menu's caps: Off, 30, 60, 120")
	RendererChoice.forget(PATH)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	check(RendererChoice.fps_in(PATH) == -1, "no file, no cap named")
	check(RendererChoice.write_fps(60, PATH) and RendererChoice.fps_in(PATH) == 60 and not RendererChoice.fps_automatic(PATH),
		"a chosen cap written and read back")
	var text: String = FileAccess.get_file_as_string(PATH)
	check("[application]" in text and "run/max_fps=60" in text, "the engine's own section and key: %s" % text)
	check(RendererChoice.write("mobile", PATH) and RendererChoice.fps_in(PATH) == 60, "writing the renderer keeps the cap")
	check(RendererChoice.write_fps(120, PATH) and RendererChoice.configured_in(PATH) == "mobile", "and the cap the renderer")
	RendererChoice.forget(PATH)
	check(RendererChoice.configured_in(PATH) == "" and RendererChoice.fps_in(PATH) == 120, "forgetting the renderer keeps the cap")
	check(RendererChoice.settle_fps(I, PATH) == 120 and RendererChoice.fps_in(PATH) == 120, "a chosen cap is left alone")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	check(RendererChoice.settle_fps(I, PATH) == 30 and RendererChoice.fps_in(PATH) == 30 and RendererChoice.fps_automatic(PATH),
		"none in the file: the integrated GPU's default written, marked as the start's own")
	check(RendererChoice.settle_fps(D, PATH) == 0 and RendererChoice.fps_in(PATH) == 0 and RendererChoice.fps_automatic(PATH),
		"the start's own decided again on other hardware")
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("application", "run/max_fps", 45)
	file.save(PATH)
	check(RendererChoice.settle_fps(I, PATH) == 45 and not RendererChoice.fps_automatic(PATH), "a hand-edited cap is left alone")
	check(not RendererChoice.write_fps(-1, PATH) and not RendererChoice.write_fps(30, "/proc/renderer-smoke.cfg"),
		"a cap that is none, or a file that cannot be written: false")
	check(RendererChoice.fps_name(0) == "Off" and RendererChoice.fps_name(30) == "30 fps", "the menu's words")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	# Headless the start leaves the cap and the game's file alone.
	var before: int = Engine.max_fps
	var host := Host.new()
	root.add_child(host)
	RendererChoice.check_at_start(host, {})
	check(Engine.max_fps == before, "headless, the start sets no cap: %d" % Engine.max_fps)
	# The restart says what it is before the window closes: on the command line and in the middle of the screen.
	var words: String = RendererChoice.restart_notice("mobile", "Intel Iris Xe, integrated")
	check(words.contains(RendererChoice.name_of("mobile")) and words.contains("Intel Iris Xe") and words.contains("restarting once")
		and words.contains("not a crash"), "the restart's notice names the renderer and the GPU, and says once and not a crash: %s" % words)
	check(RendererChoice.started_again_notice("mobile").contains("started again") and RendererChoice.started_again_notice("mobile").contains(RendererChoice.name_of("mobile")),
		"the second start says it is the second")
	var layer: CanvasLayer = RendererChoice.show_notice(host, words)
	check(layer.get_parent() == host and (layer.get_node("Words") as Label).text == words and layer.layer > 100,
		"the notice stands in the middle of the screen, over everything")
	check(RendererChoice.NOTICE_SECONDS >= 1.0 and RendererChoice.NOTICE_SECONDS <= 3.0, "for long enough to read, not long enough to annoy")
	host.queue_free()
