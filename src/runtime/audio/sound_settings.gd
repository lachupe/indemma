class_name SoundSettings
extends RefCounted

signal changed(key: StringName)

const MASTER: StringName = &"sound_master"
const MUSIC: StringName = &"sound_music"
const AMBIENCE: StringName = &"sound_ambience"
const EFFECTS: StringName = &"sound_effects"
const NOTIFY: StringName = &"sound_notify"
const MUTE: StringName = &"sound_mute"
const MUSIC_ON: StringName = &"sound_music_on"
const AMBIENCE_ON: StringName = &"sound_ambience_on"
const EFFECTS_ON: StringName = &"sound_effects_on"
const NOTIFY_ON: StringName = &"sound_notify_on"
const MUSIC_FADE: StringName = &"sound_music_fade"
const LEVELS: Array[StringName] = [MASTER, MUSIC, AMBIENCE, EFFECTS, NOTIFY]
const DEFAULTS: Dictionary[StringName, Variant] = {
	MASTER: 0.7, MUSIC: 0.5, AMBIENCE: 0.6, EFFECTS: 0.8, NOTIFY: 0.7,
	MUTE: false, MUSIC_ON: true, AMBIENCE_ON: true, EFFECTS_ON: true, NOTIFY_ON: true, MUSIC_FADE: 25.0,
}
const RANGES: Dictionary[StringName, Vector2] = {MUSIC_FADE: Vector2(10.0, 60.0)}
const LEVEL_RANGE: Vector2 = Vector2(0.0, 1.0)

var path: String = GraphicsSettings.CFG
var persist: bool = true
var _values: Dictionary[StringName, Variant] = {}

func _init(store_path: String = GraphicsSettings.CFG, keeps: bool = true) -> void:
	path = store_path
	persist = keeps
	for key: StringName in DEFAULTS:
		var kept: Variant = GraphicsSettings.stored(String(key), DEFAULTS[key], path) if persist else DEFAULTS[key]
		_values[key] = _typed(key, kept)

func value(key: StringName) -> Variant:
	return _values.get(key, DEFAULTS.get(key))

func level(key: StringName) -> float:
	return TypedRead.num_of(value(key))

func on(key: StringName) -> bool:
	return TypedRead.flag_of(value(key))

func set_value(key: StringName, wanted: Variant, keep: bool = true) -> void:
	if not DEFAULTS.has(key):
		return
	var typed: Variant = _typed(key, wanted)
	var moved: bool = typed != _values.get(key)
	_values[key] = typed
	if keep:
		store(key)
	if moved:
		changed.emit(key)

func store(key: StringName) -> void:
	if persist and DEFAULTS.has(key):
		GraphicsSettings.store(String(key), _values[key], path)

func _typed(key: StringName, raw: Variant) -> Variant:
	if DEFAULTS[key] is bool:
		return TypedRead.flag_of(raw)
	var span: Vector2 = range_of(key)
	return clampf(TypedRead.num_of(raw), span.x, span.y)

static func range_of(key: StringName) -> Vector2:
	return RANGES[key] if RANGES.has(key) else LEVEL_RANGE
