class_name SoundMix
extends RefCounted

const MASTER: StringName = &"Master"
const GAME: StringName = &"Game"
const MUSIC: StringName = &"Music"
const AMBIENCE: StringName = &"Ambience"
const WORLD: StringName = &"World"
const NOTIFY: StringName = &"Notify"
const MUFFLED: StringName = &"AmbienceMuffled"
const MUFFLED_DB: float = -9.0
const MUFFLED_CUTOFF_HZ: float = 900.0
const GAME_CHANNELS: Array[StringName] = [MUSIC, AMBIENCE, WORLD]
const BUSES: Array[StringName] = [MASTER, MUSIC, AMBIENCE, WORLD, NOTIFY]
const SLIDER_OF: Dictionary[StringName, StringName] = {
	MASTER: SoundSettings.MASTER, MUSIC: SoundSettings.MUSIC, AMBIENCE: SoundSettings.AMBIENCE,
	WORLD: SoundSettings.EFFECTS, NOTIFY: SoundSettings.NOTIFY,
}
const SILENT_DB: float = -80.0
const DULL_DB: float = -9.0
const CUTOFF_HZ: float = 5000.0
const BUS_OF: Dictionary[String, StringName] = {
	"master": MASTER, "music": MUSIC, "ambience": AMBIENCE, "world": WORLD, "notify": NOTIFY,
}

static func gain(slider: float) -> float:
	var at: float = clampf(slider, 0.0, 1.0)
	return at * at

static func db_of(slider: float) -> float:
	var linear: float = gain(slider)
	return SILENT_DB if linear <= 0.0 else maxf(linear_to_db(linear), SILENT_DB)

static func levels(settings: SoundSettings, silent: bool) -> Dictionary[StringName, Dictionary]:
	var out: Dictionary[StringName, Dictionary] = {}
	for bus: StringName in BUSES:
		out[bus] = {"db": db_of(settings.level(SLIDER_OF[bus])), "mute": false}
	out[MASTER]["mute"] = silent or settings.on(SoundSettings.MUTE)
	out[MUSIC]["mute"] = not settings.on(SoundSettings.MUSIC_ON)
	out[AMBIENCE]["mute"] = not settings.on(SoundSettings.AMBIENCE_ON)
	out[WORLD]["mute"] = not settings.on(SoundSettings.EFFECTS_ON)
	out[NOTIFY]["mute"] = not settings.on(SoundSettings.NOTIFY_ON)
	return out

static func ambience_off(settings: SoundSettings) -> bool:
	return not settings.on(SoundSettings.AMBIENCE_ON) or settings.on(SoundSettings.MUTE)

static func heard(unit: float, reach: float, distance: float) -> float:
	if unit <= 0.0 or distance > reach:
		return 0.0
	if distance <= unit:
		return 1.0
	return unit / distance * clampf((reach - distance) / (reach - unit), 0.0, 1.0)

static func dull_db(near: float) -> float:
	return (1.0 - clampf(near, 0.0, 1.0)) * DULL_DB

static func shelf_db(dull: float, volume: float) -> float:
	var open: float = 1.0 - minf(1.0, volume)
	return 0.0 if open <= 0.0 else clampf(dull / open, SILENT_DB, 0.0)

static func apply_distance(voice: AudioStreamPlayer3D, gain: float, close: float) -> void:
	var volume: float = gain * close
	voice.volume_db = linear_to_db(maxf(volume, db_to_linear(SILENT_DB)))
	voice.attenuation_filter_db = shelf_db(dull_db(close), volume)
