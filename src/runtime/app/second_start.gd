class_name SecondStart
extends RefCounted

const ARGUMENT: String = "--after-save="
const RESTARTS_MOST: int = 2
const POLL_MS: int = 200
const WORDS: String = "The last game is still saving. This one starts as soon as it is done."


static func needed(dir: String = SavingMark.DIR) -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	keep_caches(QuitExit.PIPELINE_CACHE_DIR, false)
	SavingMark.sweep(dir)
	return SavingMark.saving(dir) > 0


static func restarts(host: Node) -> bool:
	var mode: Node.ProcessMode = host.process_mode
	host.process_mode = Node.PROCESS_MODE_DISABLED
	print("Indemma: " + WORDS)
	var notice: CanvasLayer = RendererChoice.show_notice(host, WORDS)
	var done: bool = await saved(host.get_tree())
	var before: int = times(OS.get_cmdline_user_args())
	if done and may_restart(before, OS.get_environment(RendererChoice.RELAUNCH_ENV).is_valid_int(), RendererChoice.restarted()):
		keep_caches(QuitExit.PIPELINE_CACHE_DIR, true)
		RendererChoice.restart(host.get_tree(), ARGUMENT + str(before + 1))
		return true
	if not done:
		print("Indemma: the last game has not finished saving; this one starts now.")
	notice.queue_free()
	host.process_mode = mode
	return false


static func saved(tree: SceneTree, dir: String = SavingMark.DIR, most_s: float = SavingMark.WAIT_MOST_S) -> bool:
	var until: int = Time.get_ticks_msec() + int(most_s * 1000.0)
	var look_at: int = 0
	while Time.get_ticks_msec() < until:
		if Time.get_ticks_msec() >= look_at:
			if SavingMark.saving(dir) == 0:
				return true
			look_at = Time.get_ticks_msec() + POLL_MS
		await tree.process_frame
	return false


static func times(user: PackedStringArray) -> int:
	var most: int = 0
	for argument: String in user:
		if argument.begins_with(ARGUMENT):
			most = maxi(most, argument.trim_prefix(ARGUMENT).to_int())
	return most


static func may_restart(before: int, by_script: bool, restarted: bool) -> bool:
	return before < RESTARTS_MOST and not (by_script and restarted)


static func keep_caches(dir: String, kept: bool) -> void:
	for path: String in QuitExit.cache_files(dir):
		if OS.get_name() == "Windows":
			FileAccess.set_read_only_attribute(path, kept)
			continue
		var now: int = FileAccess.get_unix_permissions(path)
		var next: int = now & ~FileAccess.UNIX_WRITE_OWNER if kept else now | FileAccess.UNIX_WRITE_OWNER
		if next != now:
			FileAccess.set_unix_permissions(path, next)
