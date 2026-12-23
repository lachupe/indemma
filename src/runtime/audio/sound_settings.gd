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
const TELL: StringName = &"sound_tell"
const STEPS_ON: StringName = &"sound_steps_on"
const UI_ON: StringName = &"sound_ui_on"
const ITEMS_ON: StringName = &"sound_items_on"
const DOORS_ON: StringName = &"sound_doors_on"
const MUSIC_SOURCE: StringName = &"sound_music_source"
const OWN_BUS: StringName = &"sound_own_bus"
const MUSIC_GAME: String = "game"
const MUSIC_MINE: String = "mine"
const MUSIC_NONE: String = "none"
const OWN_EFFECTS: String = "effects"
const OWN_NOTIFY: String = "notify"
const STINGERS_ON: StringName = &"sound_stingers_on"
const STINGERS_OFF: StringName = &"sound_stingers_off"
const TELL_IDLE: String = "idle"
const TELL_ALWAYS: String = "always"
const TELL_NEVER: String = "never"
const LEVELS: Array[StringName] = [MASTER, MUSIC, AMBIENCE, EFFECTS, NOTIFY]
const DEFAULTS: Dictionary[StringName, Variant] = {
	MASTER: 0.7, MUSIC: 0.5, AMBIENCE: 0.6, EFFECTS: 0.8, NOTIFY: 0.7,
	MUTE: false, MUSIC_ON: true, AMBIENCE_ON: true, EFFECTS_ON: true, NOTIFY_ON: true, MUSIC_FADE: 25.0,
	TELL: TELL_IDLE, STEPS_ON: true, UI_ON: true, ITEMS_ON: true, DOORS_ON: true, MUSIC_SOURCE: MUSIC_MINE, OWN_BUS: OWN_EFFECTS, STINGERS_ON: true, STINGERS_OFF: [],
}
const TELLS: PackedStringArray = [TELL_IDLE, TELL_ALWAYS, TELL_NEVER]
const MUSIC_SOURCES: PackedStringArray = [MUSIC_GAME, MUSIC_MINE, MUSIC_NONE]
const OWN_BUSES: Dictionary[String, String] = {OWN_EFFECTS: "world", OWN_NOTIFY: "notify"}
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

func choice(key: StringName) -> String:
	return str(value(key))

func list(key: StringName) -> PackedStringArray:
	return PackedStringArray(TypedRead.arr_of(value(key)))

func listed(key: StringName, item: String, wanted: bool) -> void:
	var now: PackedStringArray = list(key)
	if now.has(item) == wanted:
		return
	if wanted:
		now.append(item)
		now.sort()
	else:
		now.remove_at(now.find(item))
	set_value(key, now)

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
	if DEFAULTS[key] is Array:
		return PackedStringArray(TypedRead.arr_of(raw))
	if DEFAULTS[key] is String:
		return str(raw) if choices_of(key).has(str(raw)) else DEFAULTS[key]
	var span: Vector2 = range_of(key)
	return clampf(TypedRead.num_of(raw), span.x, span.y)

static func choices_of(key: StringName) -> PackedStringArray:
	match key:
		TELL:
			return TELLS
		MUSIC_SOURCE:
			return MUSIC_SOURCES
		OWN_BUS:
			return PackedStringArray(OWN_BUSES.keys())
	return PackedStringArray()

static func range_of(key: StringName) -> Vector2:
	return RANGES[key] if RANGES.has(key) else LEVEL_RANGE
