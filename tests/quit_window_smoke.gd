# tier: fast
extends "res://tests/test_support.gd"

const NOW: float = 1_800_000_000.0

var failed: bool = false


class HidingWindow extends RefCounted:
	var works: bool = true
	var asked: int = 0

	func hide(_display: int, _window: int) -> bool:
		asked += 1
		return works


class SlowWarmup extends ShaderWarmup:
	var frames_left: int = 5
	var seen: Callable = Callable()

	func keeps_compiled() -> bool:
		if frames_left == 5:
			seen.call()
		frames_left -= 1
		return frames_left >= 0


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	hides_or_says_why()
	marks_decide_by_time()
	await marks_renew()
	await second_start_waits()
	restarts_are_bounded()
	protects_caches()
	await quits(true)
	await quits(false)
	print("quit_window_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "ok"])
	end_test(1 if failed else 0)


func hides_or_says_why() -> void:
	var native := HidingWindow.new()
	var opener: Callable = func() -> Variant: return native
	check_eq(QuitWindow.hide(opener, "X11"), "", "a window the system took away is gone")
	native.works = false
	check(not QuitWindow.hide(opener, "Windows").is_empty(), "a refusal is said")
	check_eq(native.asked, 2, "the system was asked each time")
	check(not QuitWindow.hide(opener, "Wayland").is_empty(), "Wayland keeps its window until the end")
	check(not QuitWindow.hide(opener, "headless").is_empty(), "headless has no window to hide")
	check_eq(native.asked, 2, "neither asked the library")
	check_eq(QuitWindow.hide(func() -> Variant: return "no library", "X11"), "no library", "a missing library is said")


func marks_decide_by_time() -> void:
	var dir: String = test_path("quit-window-marks")
	check_eq(SavingMark.saving(dir, NOW), 0, "no folder, nobody is saving")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var at: String = dir.path_join("1-1.json")
	SavingMark.write(at, NOW - 1.0)
	check_eq(SavingMark.saving(dir, NOW), 1, "a mark renewed a second ago is a game that saves")
	SavingMark.write(at, NOW - SavingMark.FRESH_S - 1.0)
	check_eq(SavingMark.saving(dir, NOW), 0,
		"a crashed game's old mark holds nobody up, though its process id (this one's) lives")
	SavingMark.write(at, NOW + 3600.0)
	check_eq(SavingMark.saving(dir, NOW), 0, "nor does a mark from a clock that was set back")
	var broken: FileAccess = FileAccess.open(at, FileAccess.WRITE)
	broken.store_string("{")
	broken.close()
	check_eq(SavingMark.saving(dir, NOW), 0, "nor does a broken one")
	var alive: String = dir.path_join("2-2.json")
	SavingMark.write(alive, NOW)
	SavingMark.sweep(dir, NOW)
	check(not FileAccess.file_exists(at) and FileAccess.file_exists(alive), "the sweep takes the dead mark and leaves the live one")


func marks_renew() -> void:
	var dir: String = test_path("quit-window-renew")
	var mark: SavingBeat = SavingBeat.new(dir)
	var at: String = mark.path
	var first: float = beat(at)
	check(first > 0.0, "the mark stands as soon as it begins")
	await await_until(func() -> bool: return beat(at) > first, 10.0, "the mark's next beat")
	mark.finish()
	check(not FileAccess.file_exists(at), "a finished game takes its mark away")
	mark.finish()
	check_eq(SavingMark.saving(dir), 0, "finishing twice does no harm")


func beat(at: String) -> float:
	return TypedRead.num(TypedRead.dict_of(JsonFile.read_quiet(at)), "beat", -1.0)


func second_start_waits() -> void:
	var dir: String = test_path("quit-window-second")
	check(await SecondStart.saved(self, dir, 5.0), "nobody saves: no wait")
	var mark: SavingBeat = SavingBeat.new(dir)
	check(not await SecondStart.saved(self, dir, 0.3), "a game that never ends holds the next one up for a bounded time")
	var done: Array[bool] = []
	var wait: Callable = func() -> void: done.append(await SecondStart.saved(self, dir, 20.0))
	wait.call()
	await process_frame
	check(done.is_empty(), "the second start waits while the first saves")
	mark.finish()
	await await_until(func() -> bool: return not done.is_empty(), 10.0, "the wait for the last game")
	check_eq(done, [true] as Array[bool], "and goes on when it is done")


func restarts_are_bounded() -> void:
	var mark: String = SecondStart.ARGUMENT
	check_eq(SecondStart.times(PackedStringArray(["--map=x"])), 0, "a first start has not restarted")
	check_eq(SecondStart.times(PackedStringArray([mark + "1"])), 1, "a restarted one knows it")
	check(SecondStart.may_restart(0, false, false), "the first wait ends in a restart")
	check(not SecondStart.may_restart(SecondStart.RESTARTS_MOST, false, false), "the restarts have an end")
	check(SecondStart.may_restart(0, true, false), "run.sh starts the game once more")
	check(not SecondStart.may_restart(0, true, true), "but only once")
	var whole := PackedStringArray(["godot", "--", RendererChoice.RESTARTED_ARG, mark + "1"])
	check_eq(RendererChoice.restart_arguments(whole, PackedStringArray(), PackedStringArray(), "", mark + "2"),
		PackedStringArray(["--", RendererChoice.RESTARTED_ARG, mark + "2"]), "one count stands, the renderer's mark stays")


func protects_caches() -> void:
	var dir: String = test_path("quit-window-vulkan")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var at: String = dir.path_join("pipelines.test.cache")
	var file: FileAccess = FileAccess.open(at, FileAccess.WRITE)
	file.store_string("whole")
	file.close()
	SecondStart.keep_caches(dir, true)
	if OS.get_name() == "Windows":
		check(FileAccess.get_read_only_attribute(at), "a start that only waited leaves the whole cache read-only")
	else:
		check_eq(FileAccess.get_unix_permissions(at) & FileAccess.UNIX_WRITE_OWNER, 0,
			"a start that only waited leaves the whole cache read-only")
	if not _is_root():
		check(FileAccess.open(at, FileAccess.READ_WRITE) == null, "and cannot write over it")
	SecondStart.keep_caches(dir, false)
	var again: FileAccess = FileAccess.open(at, FileAccess.READ_WRITE)
	check(again != null, "the next start can")
	if again != null:
		again.close()


func _is_root() -> bool:
	var status: FileAccess = FileAccess.open("/proc/self/status", FileAccess.READ)
	while status != null and not status.eof_reached():
		var line: String = status.get_line()
		if line.begins_with("Uid:"):
			return line.get_slice("\t", 2) == "0"
	return false


func quits(hidden: bool) -> void:
	var loop_before: bool = RenderingServer.render_loop_enabled
	var low_before: bool = OS.low_processor_usage_mode
	var window := UnseenWindow.new()
	root.add_child(window)
	var quit := GameQuit.new()
	quit.mark_dir = test_path("quit-window-quit-%s" % hidden)
	quit.panel = ClosingPanel.new()
	root.add_child(quit.panel)
	quit.look = MouseLook.new()
	quit.look.looking = true
	quit.sound = SoundEngine.new(null, true)
	quit.link = MumeLink.new()
	quit.client_port = ClientPort.new()
	for node: Node in [quit.sound, quit.link, quit.client_port] as Array[Node]:
		root.add_child(node)
	quit.sound.silent = false
	quit.pacing = func() -> UnseenWindow: return window
	quit.hide = func() -> String: return "" if hidden else "a reason"
	var seen: Dictionary[String, bool] = {}
	var warmup := SlowWarmup.new()
	warmup.seen = func() -> void:
		seen["marked"] = SavingMark.saving(quit.mark_dir) == 1
		seen["silent"] = quit.sound.silent
		seen["left"] = not quit.link.is_open()
	quit.warmup = warmup
	var left: Array[Callable] = []
	quit.leave = func(_tree: SceneTree, at_end: Callable) -> void: left.append(at_end)
	await quit.run(self)
	check_eq(left.size(), 1, "the quit ends once (hidden %s)" % hidden)
	check(warmup.frames_left < 0, "after the pipelines are kept")
	check(seen["marked"] and seen["left"], "the mark stands and MUME is left while it saves")
	check_eq(seen["silent"], hidden, "the sound stops with a window that is gone")
	check_eq(quit.look.looking, not hidden, "and the pointer is let go")
	if hidden:
		window.seen("a test")
		window.resume_after_save()
		window.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		check(not RenderingServer.render_loop_enabled, "nothing draws into a window that is gone")
	check_eq(SavingMark.saving(quit.mark_dir), 1, "the mark stands until the process ends")
	left[0].call()
	check_eq(SavingMark.saving(quit.mark_dir), 0, "and goes with it")
	for node: Node in [window, quit.panel, quit.sound, quit.link, quit.client_port, warmup] as Array[Node]:
		node.free()
	RenderingServer.render_loop_enabled = loop_before
	OS.low_processor_usage_mode = low_before
