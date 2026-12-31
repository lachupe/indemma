class_name SecondStart
extends RefCounted

const ARGUMENT: String = "--after-save="
const RESTARTS_MOST: int = 2
const POLL_MS: int = 200
const CODE_ENV: String = "INDEMMA_AFTER_SAVE_CODE"
const COUNT_ENV: String = "INDEMMA_AFTER_SAVES"


static func needed(dir: String = SavingMark.DIR) -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	keep_caches(QuitExit.PIPELINE_CACHE_DIR, false)
	SavingMark.sweep(dir)
	return SavingMark.saving(dir) > 0


static func restarts(host: Node) -> bool:
	var mode: Node.ProcessMode = host.process_mode
	host.process_mode = Node.PROCESS_MODE_DISABLED
	print("Indemma: " + SavingMark.WORDS)
	var notice: CanvasLayer = RendererChoice.show_notice(host, SavingMark.WORDS)
	var began: int = Time.get_ticks_msec()
	var done: bool = await saved(host.get_tree())
	SavingMark.add_waited((Time.get_ticks_msec() - began) / 1000.0)
	var before: int = maxi(times(OS.get_cmdline_user_args()), OS.get_environment(COUNT_ENV).to_int())
	if done and before < RESTARTS_MOST:
		keep_caches(QuitExit.PIPELINE_CACHE_DIR, true)
		start_again(host.get_tree(), before)
		return true
	if not done:
		print("Indemma: the last game has not finished saving; this one starts now.")
	notice.queue_free()
	host.process_mode = mode
	return false


static func saved(tree: SceneTree, dir: String = SavingMark.DIR, most_s: float = SavingMark.wait_left_s()) -> bool:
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


static func start_again(tree: SceneTree, before: int) -> void:
	var code: String = OS.get_environment(CODE_ENV)
	if code.is_valid_int():
		tree.quit(int(code))
		return
	OS.unset_environment(RendererChoice.RELAUNCH_ENV)
	RendererChoice.restart(tree, ARGUMENT + str(before + 1))


static func keep_caches(dir: String, kept: bool) -> void:
	for path: String in QuitExit.cache_files(dir):
		if OS.get_name() == "Windows":
			FileAccess.set_read_only_attribute(path, kept)
			continue
		var now: int = FileAccess.get_unix_permissions(path)
		var next: int = now & ~FileAccess.UNIX_WRITE_OWNER if kept else now | FileAccess.UNIX_WRITE_OWNER
		if next != now:
			FileAccess.set_unix_permissions(path, next)
