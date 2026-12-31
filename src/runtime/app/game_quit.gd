class_name GameQuit
extends RefCounted

var watchdog: Watchdog = null
var warmup: ShaderWarmup = null
var panel: ClosingPanel = null
var pacing: Callable = Callable()
var stilled: Array[Node] = []
var look: MouseLook = null
var sound: SoundEngine = null
var link: MumeLink = null
var client_port: ClientPort = null
var hide: Callable = QuitWindow.hide
var leave: Callable = QuitExit.leave
var mark_dir: String = SavingMark.DIR
var mark: SavingBeat = null


func run(tree: SceneTree) -> void:
	if watchdog != null:
		watchdog.hold(&"quit", "the quit", Watchdog.QUIT_MOST_S)
		watchdog.end_within(Watchdog.QUIT_MOST_S)
	for node: Node in stilled:
		node.set_process(false)
	mark = SavingBeat.new(mark_dir)
	var why: String = hide.call()
	if why.is_empty():
		QuitClock.mark("the window is off the screen")
		await _save_unseen(tree)
	else:
		QuitClock.mark("the window stays until the end (%s)" % why)
		await _save_in_sight(tree)
	leave.call(tree, finish)


func finish() -> void:
	if watchdog != null:
		watchdog.finish()
	if mark != null:
		mark.finish()


func _save_unseen(tree: SceneTree) -> void:
	var window: UnseenWindow = pacing.call()
	window.window_gone()
	look.set_looking(false)
	if sound != null:
		sound.silent = true
		sound.apply()
	client_port.close()
	link.close()
	QuitClock.mark("the sound is off, MUME and MMapper are left")
	var started: int = Time.get_ticks_msec()
	while warmup.keeps_compiled():
		await tree.process_frame
	_say_kept(started, 0, true)


func _save_in_sight(tree: SceneTree) -> void:
	var displayed: bool = await panel.drawn(ClosingPanel.SHADERS)
	QuitClock.mark("the closing line is on screen" if displayed else "the closing line could not be confirmed")
	var started: int = Time.get_ticks_msec()
	var draws: int = Engine.get_frames_drawn()
	var held: UnseenWindow = null
	while warmup.keeps_compiled():
		if displayed and held == null:
			held = pacing.call()
			held.hold_for_save()
		await tree.process_frame
	if held != null:
		held.resume_after_save()
	_say_kept(started, Engine.get_frames_drawn() - draws, held != null)
	await panel.drawn(ClosingPanel.ENDING)


func _say_kept(started: int, draws: int, held: bool) -> void:
	print("PIPELINE_CLOSE elapsed_ms=%d draws=%d held=%s" % [Time.get_ticks_msec() - started, draws, held])
	QuitClock.mark("the shader warm-up's pipelines are kept")
