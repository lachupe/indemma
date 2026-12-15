class_name SpellSounds
extends Node

const GATHER: String = "cast.gather"
const FIZZLE: String = "cast.fizzle"
const BACKFIRE: String = "cast.backfire"
const SPELL: String = "spell.group"
const NAMED: String = "spell.named"
const LAND: String = "spell.land"
const RECEIVED: String = "spell.received"
const EVENTS: Array[String] = [GATHER, FIZZLE, BACKFIRE, SPELL, NAMED, LAND, RECEIVED]
const YOURS: int = 2
const OTHERS: int = 0
const OTHERS_DB: float = -6.0
const SMALL_BELOW: int = 7
const GREAT_FROM: int = 14
const SMALL_DB: float = -4.0
const SMALL_PITCH: float = 1.08
const GREAT_PITCH: float = 0.9
const STRAINED_PITCH: float = 0.9

var shots: ShotVoices
var sounds: SoundCatalogue
var fx: FxPlayer = null
var murmurs: Dictionary[int, ShotVoices.Shot] = {}

func _init(voices: ShotVoices) -> void:
	name = "Spells"
	shots = voices
	sounds = voices.sounds

func bind(player: FxPlayer) -> void:
	if player != null and player != fx:
		fx = player
		fx.sounded.connect(on_sounded)
	var ids: Array[String] = []
	for event: String in sounds.heard:
		if EVENTS.any(func(root: String) -> bool: return event.begins_with(root)) and not ids.has(sounds.heard[event]):
			ids.append(sounds.heard[event])
	shots.warm(ids)

static func word(text: String) -> String:
	return text.strip_edges().to_lower().replace(" ", "_").replace("-", "_")

static func cast_event(phase: String, facts: Dictionary) -> String:
	var voice: String = TypedRead.text(facts, "voice")
	match phase:
		"gather":
			var guild: String = TypedRead.text(facts, "class")
			return GATHER + SoundCatalogue.PART + voice + ("" if guild.is_empty() else SoundCatalogue.PART + guild)
		"fizzle":
			return FIZZLE + SoundCatalogue.PART + voice
		"backfire":
			return BACKFIRE + SoundCatalogue.PART + voice
	return ""

static func group_event(facts: Dictionary) -> String:
	return SPELL + SoundCatalogue.PART + TypedRead.text(facts, "group") + SoundCatalogue.PART + TypedRead.text(facts, "voice")

static func sized(shot: ShotVoices.Shot, level: int) -> void:
	if level > 0 and level < SMALL_BELOW:
		shot.gain_db += SMALL_DB
		shot.pitch *= SMALL_PITCH
	elif level >= GREAT_FROM:
		shot.pitch *= GREAT_PITCH

func spell_id(facts: Dictionary) -> String:
	var named: String = NAMED + SoundCatalogue.PART + word(TypedRead.text(facts, "spell"))
	return sounds.heard[named] if sounds.heard.has(named) else sounds.heard_on(group_event(facts))

func shot_of(id: String, personal: bool, place: SoundPlace.Place) -> ShotVoices.Shot:
	if id.is_empty():
		return null
	var involved: int = YOURS if personal else OTHERS
	var shot := ShotVoices.Shot.new()
	shot.id = id
	shot.place = place
	shot.rank = int(sounds.number(id, "priority", 1.0)) + involved
	shot.gain_db = OTHERS_DB if involved == OTHERS else 0.0
	return shot

func moment_shots(phase: String, at: Vector3, facts: Dictionary) -> Array[ShotVoices.Shot]:
	var out: Array[ShotVoices.Shot] = []
	var own: bool = TypedRead.flag(facts, "caster_is_player")
	var on_you: bool = TypedRead.flag(facts, "target_is_player")
	var local: bool = on_you if phase == "impact" and facts.has("target_is_player") else own
	var place: SoundPlace.Place = SoundPlace.point(at) if not local and TypedRead.flag(facts, "positioned") else SoundPlace.none()
	var level: int = int(TypedRead.num(facts, "level", 0.0))
	match phase:
		"gather", "fizzle", "backfire":
			var cast: ShotVoices.Shot = shot_of(sounds.heard_on(cast_event(phase, facts)), own, place)
			if cast != null:
				if TypedRead.flag(facts, "strained"):
					cast.pitch *= STRAINED_PITCH
				out.append(cast)
		"carrier":
			var flight: ShotVoices.Shot = shot_of(spell_id(facts), own, place)
			if flight != null:
				sized(flight, level)
				out.append(flight)
		"impact":
			var landed: bool = TypedRead.flag(facts, "carried")
			var hit: ShotVoices.Shot = shot_of(sounds.heard_on(LAND + SoundCatalogue.PART + TypedRead.text(facts, "group"))
				if landed else spell_id(facts), own or on_you, place)
			if hit != null:
				sized(hit, level)
				out.append(hit)
			if landed and on_you and not own:
				var felt: ShotVoices.Shot = shot_of(sounds.heard_on(RECEIVED), true, SoundPlace.none())
				if felt != null:
					out.append(felt)
	return out

func on_sounded(cue: StringName, phase: StringName, _source: Node3D, at: Vector3, facts: Dictionary) -> void:
	var serial: int = int(TypedRead.num(facts, "serial", -1.0))
	var moment: String = String(phase)
	if moment != "gather" and murmurs.has(serial):
		shots.end(murmurs[serial])
		murmurs.erase(serial)
	var made: Array[ShotVoices.Shot] = moment_shots(moment, at, facts)
	for shot: ShotVoices.Shot in made:
		shots.play(shot)
	if moment == "gather" and not made.is_empty():
		murmurs[serial] = made[0]
	if moment == "impact":
		shots.engine.touches.touch(String(cue), serial, shots.engine.now())

func forget() -> void:
	for shot: ShotVoices.Shot in murmurs.values():
		shots.end(shot)
	murmurs.clear()
