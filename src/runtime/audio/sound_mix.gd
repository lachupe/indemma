class_name SoundMix
extends RefCounted

const MASTER: StringName = &"Master"
const MUSIC: StringName = &"Music"
const AMBIENCE: StringName = &"Ambience"
const WORLD: StringName = &"World"
const NOTIFY: StringName = &"Notify"
const MUFFLED: StringName = &"AmbienceMuffled"
const MUFFLED_DB: float = -9.0
const MUFFLED_CUTOFF_HZ: float = 900.0
const BUSES: Array[StringName] = [MASTER, MUSIC, AMBIENCE, WORLD, NOTIFY]
const SLIDER_OF: Dictionary[StringName, StringName] = {
	MASTER: SoundSettings.MASTER, MUSIC: SoundSettings.MUSIC, AMBIENCE: SoundSettings.AMBIENCE,
	WORLD: SoundSettings.EFFECTS, NOTIFY: SoundSettings.NOTIFY,
}
const SILENT_DB: float = -80.0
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
	return out
