class_name NotifySounds
extends Node

const TELL: String = "tell"
const GROUP_TELL: String = "tell.group"
const IDLE_AFTER: float = 60.0

var shots: ShotVoices
var settings: SoundSettings
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var focused: Callable = func() -> bool: return get_window() != null and get_window().has_focus()
var stirred: float = 0.0

func now() -> float:
	return TypedRead.num_of(clock.call())

func _init(voices: ShotVoices) -> void:
	name = "Notes"
	shots = voices
	settings = voices.engine.settings
	stirred = now()
	shots.warm([shots.sounds.heard_on(TELL), shots.sounds.heard_on(GROUP_TELL)])

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		stirred = now()

static func tell_heard(mode: String, has_focus: bool, idle_for: float) -> bool:
	match mode:
		SoundSettings.TELL_ALWAYS:
			return true
		SoundSettings.TELL_NEVER:
			return false
	return not has_focus or idle_for >= IDLE_AFTER

func tell() -> bool:
	return told(TELL)

func group_tell() -> bool:
	return told(GROUP_TELL)

func told(event: String) -> bool:
	if not tell_heard(settings.choice(SoundSettings.TELL), TypedRead.flag_of(focused.call()), now() - stirred):
		return false
	var shot := ShotVoices.Shot.new()
	shot.id = shots.sounds.heard_on(event)
	shot.rank = int(shots.sounds.number(shot.id, "priority", 1.0))
	shot.urgent = true
	return shots.play(shot)
