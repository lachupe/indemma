class_name SpellSounds
extends Node

const GATHER: String = "cast.gather"
const FIZZLE: String = "cast.fizzle"
const BACKFIRE: String = "cast.backfire"
const SPELL: String = "spell.group"
const NAMED: String = "spell.named"
const LAND: String = "spell.land"
const EVENTS: Array[String] = [GATHER, FIZZLE, BACKFIRE, SPELL, NAMED, LAND]
const YOURS: int = 2
const OTHERS: int = 0
const OTHERS_DB: float = -6.0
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
	shots.warm(sounds.reactions.sounds_under(EVENTS))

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

func spell_id(facts: Dictionary) -> String:
	var named: String = NAMED + SoundCatalogue.PART + word(TypedRead.text(facts, "spell"))
	return sounds.heard_on(named if sounds.reactions.names(named) else group_event(facts))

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

func landing_id(facts: Dictionary) -> String:
	if TypedRead.text(facts, "spell").is_empty():
		return ""
	var own: String = spell_id(facts)
	return own if not own.is_empty() else sounds.heard_on(LAND)

func moment_shots(phase: String, at: Vector3, facts: Dictionary) -> Array[ShotVoices.Shot]:
	var out: Array[ShotVoices.Shot] = []
	var own: bool = TypedRead.flag(facts, "caster_is_player")
	var on_you: bool = TypedRead.flag(facts, "target_is_player")
	var local: bool = on_you if phase == "impact" and facts.has("target_is_player") else own
	var place: SoundPlace.Place = SoundPlace.point(at) if not local and TypedRead.flag(facts, "positioned") else SoundPlace.none()
	match phase:
		"gather", "fizzle", "backfire":
			var cast: ShotVoices.Shot = shot_of(sounds.heard_on(cast_event(phase, facts)), own, place)
			if cast != null:
				if TypedRead.flag(facts, "strained"):
					cast.pitch *= STRAINED_PITCH
				out.append(cast)
		"release", "impact":
			if phase == "impact" or TypedRead.flag(facts, "lands_here"):
				var hit: ShotVoices.Shot = shot_of(landing_id(facts), own or on_you, place)
				if hit != null:
					out.append(hit)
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
