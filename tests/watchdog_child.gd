extends SceneTree

class HeldQueue extends IoQueue:
	func hold_writer() -> void:
		_mutex.lock()

var writer: HeldQueue = null
var mode: String = "block"
var marker: String = ""
var logs: String = ""
var hold_s: float = 0.0
var budget := FrameBudget.new()
var frames: int = 0
var game: GameLog = null
var dog: Watchdog = null

func _initialize() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--mode="):
			mode = argument.get_slice("=", 1)
		elif argument.begins_with("--marker="):
			marker = argument.get_slice("=", 1)
		elif argument.begins_with("--logs="):
			logs = argument.get_slice("=", 1)
		elif argument.begins_with("--hold-s="):
			hold_s = argument.get_slice("=", 1).to_float()
	if mode == "queue_locked":
		writer = HeldQueue.new()
		Engine.set_meta(IoQueue.SHARED, writer)
		root.add_child.call_deferred(writer)
	elif mode in ["killed", "block"]:
		IoQueue.install(root)
	var game_log: GameLog = GameLog.made(logs)
	OS.add_logger(game_log)
	print("watchdog_child: log %s" % game_log.path)
	game = game_log
	dog = Watchdog.install(root, game_log, marker)
	print("watchdog_child: armed %s, deadline %.1f s, mode %s" % [dog != null, dog.deadline_s if dog != null else 0.0, mode])
	budget.log_path = ""
	budget.watch(self)
	budget.share()

func _process(_delta: float) -> bool:
	frames += 1
	if frames < 5:
		return false
	match mode:
		"endless":
			if frames == 5:
				dog.hold(&"quit", "the quit", hold_s * 10.0)
				dog.end_within(hold_s / 2.0)
			OS.delay_msec(5)
		"clean":
			dog.finish()
			budget.unwatch()
			budget.unshare()
			print("watchdog_child: clean end")
			OS.remove_logger(game)
			quit(0)
		"killed":
			ShaderWarmup.report_shader("bind", "index=72 kind=res://fixture.gdshader#3#3#0")
			OS.kill(OS.get_process_id())
			quit(3)
		"crash":
			ShaderWarmup.report_shader("bind", "index=72 kind=res://fixture.gdshader#3#3#0")
			OS.crash("watchdog_child: a crash on purpose")
		_:
			if mode == "hold":
				Watchdog.busy(&"test", "a test's hold", hold_s)
			FrameBudget.begin(&"test.block", "the loop")
			print("watchdog_child: blocking the main thread")
			if mode == "queue_locked":
				writer.hold_writer()
				FrameBudget.begin(&"test.writer_locked")
				OS.delay_msec(15000)
				DirAccess.remove_absolute(marker)
				OS.kill(OS.get_process_id())
			var spins: int = 0
			while true:
				spins += 1
	return false
