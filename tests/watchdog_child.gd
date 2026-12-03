extends SceneTree

# The child Godot of tests/watchdog_smoke.gd (FEAT.472), not a test of its own: it arms the game's log and watchdog as the
# game does (INDEMMA_WATCHDOG=1 and a short INDEMMA_WATCHDOG_S come from the parent), opens a scope on a frame budget
# shared as the map window's is, and then, by its mode:
#   --mode=block   blocks the main thread for good inside the scope `test.block`: the watchdog must end the process;
#   --mode=hold    the same inside Watchdog.busy(&"test", ..., --hold-s): ended only after the hold's longer limit;
#   --mode=crash   crashes the engine (OS.crash): the log's crash hook marks the run CRASHED;
#   --mode=clean   runs a few frames and ends cleanly (Watchdog.finish(), as QuitExit.now()): no marker left.
# Arguments after `--`: --mode=, --marker=PATH, --logs=DIR, --hold-s=SECONDS.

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
	var game_log: GameLog = GameLog.install(logs)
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
		"clean":
			dog.finish()
			budget.unwatch()
			budget.unshare()
			print("watchdog_child: clean end")
			game.uninstall()
			quit(0)
		"crash":
			OS.crash("watchdog_child: a crash on purpose")
		_:
			if mode == "hold":
				Watchdog.busy(&"test", "a test's hold", hold_s)
			FrameBudget.begin(&"test.block", "the loop")
			print("watchdog_child: blocking the main thread")
			var spins: int = 0
			while true:
				spins += 1
	return false
