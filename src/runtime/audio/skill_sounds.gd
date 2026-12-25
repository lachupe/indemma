class_name SkillSounds
extends Node

const BASH: String = "skill.bash"
const TAIL: String = "tail"
const BASH_DODGED: String = "skill.bash.dodged"
const BACKSTAB: String = "skill.backstab"
const RESCUE: String = "skill.rescue"
const FLEE: String = "skill.flee"
const SHOOT: String = "skill.shoot"
const USE: String = "skill.use"
const ROOTS: Array[String] = [BASH, BACKSTAB, RESCUE, FLEE, SHOOT, USE]
const YOURS: int = 2
const OTHERS_DB: float = -6.0
const BUSY: int = 4

var shots: ShotVoices
var sounds: SoundCatalogue
var director: CombatDirector = null
var feed: CombatFeed = null

func _init(voices: ShotVoices) -> void:
	name = "Skills"
	shots = voices
	sounds = voices.sounds
	shots.warm(sounds.reactions.sounds_under(ROOTS))

func bind(combat: CombatDirector) -> void:
	director = combat
	if combat == null or combat.feed == null or combat.feed == feed:
		return
	feed = combat.feed
	feed.bash.connect(func(event: Dictionary) -> void:
		sound(bash_event(TypedRead.text(event, "detail")), TypedRead.text(event, "target"), TypedRead.text(event, "actor")))
	feed.bash_dodged.connect(func(attacker: String, target: String, _event: Dictionary) -> void: sound(BASH_DODGED, attacker, target))
	feed.backstab.connect(func(event: Dictionary) -> void: sound(BACKSTAB, TypedRead.text(event, "target"), TypedRead.text(event, "actor")))
	feed.rescue.connect(func(phase: String, rescuer: String, rescued: String, _event: Dictionary) -> void:
		sound(rescue_event(phase), rescuer, rescued))
	feed.flee.connect(func(event: Dictionary) -> void: sound(flee_event(TypedRead.text(event, "phase")), TypedRead.text(event, "actor"), ""))
	feed.ranged_ready.connect(func(how: String, shooter: String, _target: String, _weapon: String, _event: Dictionary) -> void:
		sound(SHOOT + SoundCatalogue.PART + how, shooter, ""))
	feed.backstab_setup.connect(func(phase: String, attacker: String, target: String, _event: Dictionary) -> void:
		sound(use_event("started", "hide") if phase == "attempt" else "", attacker, target))
	feed.skill.connect(func(phase: String, who: String, skill_name: String, event: Dictionary) -> void:
		sound(told_event(phase, skill_name, TypedRead.text(event, "quality")), who, ""))

func bash_event(detail: String) -> String:
	if detail == TAIL and not sounds.heard_on(MobVoices.special_event(TAIL)).is_empty():
		return ""
	return BASH

static func rescue_event(phase: String) -> String:
	return RESCUE if phase.is_empty() else ""

static func flee_event(phase: String) -> String:
	return FLEE if phase == "attempt" else ""

static func use_event(phase: String, skill_name: String) -> String:
	return USE + SoundCatalogue.PART + skill_name if phase == "started" and not skill_name.is_empty() else ""

func told_event(phase: String, skill_name: String, stage: String) -> String:
	if phase == "started":
		return use_event(phase, skill_name)
	var event: String = USE + SoundCatalogue.PART + skill_name + SoundCatalogue.PART + (stage if phase == "step" else phase)
	return event if sounds.reactions.names(event) else ""

func skill_shot(event: String, who: String, figure: EntityView, sounding: int) -> ShotVoices.Shot:
	var id: String = sounds.heard_on(event) if not event.is_empty() else ""
	if id.is_empty():
		return null
	var yours: bool = who.is_empty() or CombatFeed.is_you(who) or (director != null and figure != null and figure == director.actor)
	if not yours and sounding > BUSY:
		return null
	var shot := ShotVoices.Shot.new()
	shot.id = id
	shot.rank = int(sounds.number(id, "priority", 1.0)) + (YOURS if yours else 0)
	shot.gain_db = 0.0 if yours else OTHERS_DB
	if not yours:
		shot.place = SoundPlace.figure(figure)
	return shot

func sound(event: String, who: String, other: String) -> void:
	var figure: EntityView = director.figure(who, other) if director != null and not who.is_empty() else null
	var shot: ShotVoices.Shot = skill_shot(event, who, figure, shots.sounding())
	if shot != null:
		shots.play(shot)
