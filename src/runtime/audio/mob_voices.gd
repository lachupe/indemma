class_name MobVoices
extends RefCounted

const TABLE: String = "res://data/audio/mob_cries.json"
const ATTACK: String = "mob.attack"
const HURT: String = "mob.hurt"
const DEATH: String = "mob.death"
const NOTICE: String = "mob.notice"
const IDLE: String = "mob.idle"
const MOMENTS: Array[String] = [ATTACK, HURT, DEATH, NOTICE, IDLE]
const OWN_ONLY: Array[String] = [NOTICE, IDLE]
const RESTS: Dictionary[String, float] = {ATTACK: 4.0, HURT: 1.5, DEATH: 0.0, NOTICE: 4.0, IDLE: 4.0}
const HEAVY: String = "heavy"

var races: Dictionary = {}
var race_of: Callable
var spoke: Dictionary[String, float] = {}

func _init(table: Dictionary, races_of: Callable) -> void:
	races = TypedRead.dict(table, "races")
	race_of = races_of

static func shipped(database: MobDatabase) -> MobVoices:
	return MobVoices.new(TypedRead.dict_of(JsonFile.fixed(TABLE)),
		func(mob: String) -> String: return database.race_of(MobDatabase.key_of(mob)) if database != null else "")

func voice_of(mob: String) -> String:
	if mob.is_empty() or CombatFeed.is_you(mob) or not race_of.is_valid():
		return ""
	var race: String = str(race_of.call(mob))
	return str(races[race]) if races.has(race) else ""

func said(moment: String, mob: String, now: float, heavy: bool = false) -> String:
	var voice: String = voice_of(mob)
	if voice.is_empty() or (not heavy and now - spoke.get(MobDatabase.key_of(mob), -INF) < RESTS[moment]):
		return ""
	return moment + SoundCatalogue.PART + voice + (SoundCatalogue.PART + HEAVY if heavy else "")

static func resolve_event(sounds: SoundCatalogue, event: String) -> String:
	if event.is_empty():
		return ""
	for moment: String in OWN_ONLY:
		if event.begins_with(moment + SoundCatalogue.PART):
			return event if sounds.reactions.names(event) else ""
	var suffix: String = SoundCatalogue.PART + HEAVY
	if not event.ends_with(suffix):
		return event
	var base: String = event.left(event.length() - suffix.length())
	var at: String = base
	while at.count(SoundCatalogue.PART) >= 2:
		var heavy_key: String = at + suffix
		if sounds.reactions.names(heavy_key):
			return heavy_key
		var cut: int = at.rfind(SoundCatalogue.PART)
		if cut < 0:
			break
		at = at.left(cut)
	return base

func spoken(mob: String, now: float) -> void:
	spoke[MobDatabase.key_of(mob)] = now

func forget() -> void:
	spoke.clear()
