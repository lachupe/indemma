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

func bind(fates: LineFates) -> void:
	fates.sounds_changed.connect(warm)
	warm(fates.sound_ids)

func warm(ids: Array[String]) -> void:
	for id: String in ids:
		if not shots.sounds.looped(id):
			shots.warm([id])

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

func message(kind: String, verdict: Dictionary) -> bool:
	var event: String = ""
	match kind:
		LastTeller.DIRECT: event = TELL
		LastTeller.GROUP: event = GROUP_TELL
	var tell: bool = not event.is_empty()
	var id: String = LineFates.sound_of(verdict, shots.sounds.heard_on(event) if tell else "")
	if id.is_empty() or shots.sounds.looped(id):
		return false
	if tell and not tell_heard(settings.choice(SoundSettings.TELL), TypedRead.flag_of(focused.call()), now() - stirred):
		return false
	var shot := ShotVoices.Shot.new()
	shot.id = id
	shot.rank = int(shots.sounds.number(id, "priority", 1.0))
	shot.urgent = tell
	shot.notification = true
	return shots.play(shot)
