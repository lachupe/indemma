# tier: fast
extends "res://tests/combat_smoke.gd"

var PATH: String = test_path("ui-sounds-smoke.cfg")
const GROUP: StringName = &"ui_sounds_smoke_window"

func run() -> void:
	var engine := SoundEngine.new(SoundSettings.new(PATH, false), true)
	root.add_child(engine)
	engine.shots = ShotVoices.new(engine)
	engine.add_child(engine.shots)
	engine.shots.set_process(false)
	var ui := UiSounds.new(engine.shots)
	engine.add_child(ui)
	for event: String in UiSounds.EVENTS:
		check(not engine.shots.sounds.playable(engine.shots.sounds.heard_on(event)).is_empty(), "%s has a sound" % event)
	var hud := Control.new()
	root.add_child(hud)
	var old := Button.new()
	hud.add_child(old)
	ui.watch(hud, GROUP)
	old.pressed.emit()
	check(playing(engine) == "ui.click", "a button there before sounds a click: %s" % playing(engine))
	var tick := CheckBox.new()
	hud.add_child(tick)
	var window := PanelContainer.new()
	window.add_to_group(GROUP)
	window.visible = false
	hud.add_child(window)
	var tabs := TabContainer.new()
	window.add_child(tabs)
	var outside := Button.new()
	root.add_child(outside)
	await process_frame
	await process_frame
	engine.shots.stop_all()
	engine.shots.clock += 1.0
	tick.pressed.emit()
	check(playing(engine) == "ui.toggle", "a tick box made later sounds its switch: %s" % playing(engine))
	engine.shots.stop_all()
	outside.pressed.emit()
	check(playing(engine).is_empty(), "a button outside the HUD is not ours")
	window.visible = true
	check(playing(engine) == "ui.open", "a window shown opens: %s" % playing(engine))
	engine.shots.stop_all()
	tabs.tab_selected.emit(1)
	check(playing(engine) == "ui.page", "a tab turned is a page: %s" % playing(engine))
	engine.shots.stop_all()
	window.visible = false
	check(playing(engine) == "ui.close", "hidden, it closes: %s" % playing(engine))
	engine.shots.stop_all()
	await freed_before_taken(hud)
	ui.notice("ui.alert")
	check(playing(engine) == "ui.alert", "an alert has its own sound")
	engine.shots.stop_all()
	engine.settings.set_value(SoundSettings.UI_ON, false, false)
	engine.shots.clock += 1.0
	old.pressed.emit()
	check(playing(engine).is_empty(), "the switch silences them all")
	hud.queue_free()
	outside.queue_free()
	engine.queue_free()
	print("ui sounds smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func freed_before_taken(hud: Control) -> void:
	var errors := EngineErrors.new()
	OS.add_logger(errors)
	var gone := Button.new()
	hud.add_child(gone)
	gone.free()
	await process_frame
	await process_frame
	OS.remove_logger(errors)
	check(errors.lines.is_empty(), "a control freed before it is taken raises no engine error: %s" % [errors.lines])

class EngineErrors extends Logger:
	var lines: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if not rationale.begins_with("FAIL: ") and not code.begins_with("FAIL: "):
			lines.append("%s %s" % [code, rationale])

func playing(engine: SoundEngine) -> String:
	for voice: ShotVoices.Voice in engine.shots.voices():
		if voice.shot != null:
			return voice.shot.id
	return ""
