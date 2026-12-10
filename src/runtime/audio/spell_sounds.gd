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
const KEPT: int = 32

var shots: ShotVoices
var sounds: SoundCatalogue
var fx: FxPlayer = null
var actor: Callable = func() -> EntityView: return null
var murmurs: Dictionary[int, ShotVoices.Shot] = {}
var carried: Array[int] = []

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

func shot_of(id: String, facts: Dictionary, on_you: bool) -> ShotVoices.Shot:
	if id.is_empty():
		return null
	var involved: int = YOURS if TypedRead.flag(facts, "yours") or on_you else OTHERS
	var shot := ShotVoices.Shot.new()
	shot.id = id
	shot.rank = int(sounds.number(id, "priority", 1.0)) + involved
	shot.gain_db = OTHERS_DB if involved == OTHERS else 0.0
	return shot

func placed(shot: ShotVoices.Shot, source: Node3D, at: Vector3, own: bool) -> ShotVoices.Shot:
	if not own and (source != null or at != Vector3.ZERO):
		shot.place = SoundPlace.point(at)
	return shot

func moment_shots(phase: String, source: Node3D, at: Vector3, facts: Dictionary) -> Array[ShotVoices.Shot]:
	var out: Array[ShotVoices.Shot] = []
	var you: EntityView = actor.call()
	var own: bool = TypedRead.flag(facts, "yours")
	var on_you: bool = you != null and source == you and not own
	var serial: int = int(TypedRead.num(facts, "serial", -1.0))
	var level: int = int(TypedRead.num(facts, "level", 0.0))
	match phase:
		"gather", "fizzle", "backfire":
			var cast: ShotVoices.Shot = shot_of(sounds.heard_on(cast_event(phase, facts)), facts, false)
			if cast != null:
				if TypedRead.flag(facts, "strained"):
					cast.pitch *= STRAINED_PITCH
				out.append(placed(cast, source, at, own))
		"carrier":
			var flight: ShotVoices.Shot = shot_of(spell_id(facts), facts, false)
			if flight != null:
				sized(flight, level)
				out.append(placed(flight, source, at, own))
		"impact":
			var landed: bool = carried.has(serial)
			var hit: ShotVoices.Shot = shot_of(sounds.heard_on(LAND + SoundCatalogue.PART + TypedRead.text(facts, "group"))
				if landed else spell_id(facts), facts, on_you)
			if hit != null:
				sized(hit, level)
				out.append(placed(hit, source, at, on_you or (own and source == you)))
			if on_you:
				var felt: ShotVoices.Shot = shot_of(sounds.heard_on(RECEIVED), facts, true)
				if felt != null:
					out.append(felt)
	return out

func on_sounded(_cue: StringName, phase: StringName, source: Node3D, at: Vector3, facts: Dictionary) -> void:
	var serial: int = int(TypedRead.num(facts, "serial", -1.0))
	var moment: String = String(phase)
	if moment != "gather" and murmurs.has(serial):
		shots.end(murmurs[serial])
		murmurs.erase(serial)
	var made: Array[ShotVoices.Shot] = moment_shots(moment, source, at, facts)
	for shot: ShotVoices.Shot in made:
		shots.play(shot)
	if moment == "gather" and not made.is_empty():
		murmurs[serial] = made[0]
	if moment == "impact":
		shots.engine.touch(word(TypedRead.text(facts, "spell")))
	if moment == "carrier":
		carried.append(serial)
		if carried.size() > KEPT:
			carried.pop_front()

func forget() -> void:
	for shot: ShotVoices.Shot in murmurs.values():
		shots.end(shot)
	murmurs.clear()
	carried.clear()
