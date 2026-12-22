class_name FightSounds
extends Node

const SWING: String = "blow.swing"
const HIT: String = "blow.hit"
const HARD: String = "blow.hard"
const PARRY: String = "blow.parry"
const DODGE: String = "blow.dodge"
const HURT: String = "you.hurt"
const CRY: String = "you.cry"
const SCREAM: String = "you.scream"
const FALL: String = "body.fall"
const EVENTS: Array[String] = [SWING, HIT, HARD, PARRY, DODGE, HURT, CRY, SCREAM, FALL, MobVoices.ATTACK, MobVoices.HURT,
	MobVoices.DEATH]
const WOMAN: String = "woman"
const MAN: String = "man"
const CRY_REST: float = 2.5
const SCREAM_REST: float = 1.0
const SWING_EARLY: float = 0.04
const OTHERS_DB: float = -6.0
const LIGHT_DB: float = -6.0
const LIGHT_PITCH: float = 1.08
const HEAVY_PITCH: float = 0.94
const HEAVY_CRY_DB: float = 3.0
const HEAVY_CRY_PITCH: float = 0.9
const BUSY: int = 4
const YOURS: int = 2
const GROUPS: int = 1
const OTHERS: int = 0
const HURT_WAIT: float = 0.15
const BLOW_HUSH: float = 1.0
const HEAVY_FALL: float = 0.15
const FIRST_BAD_STEP: int = 2

enum Hurt { NONE, PLAIN, HEAVY }

var shots: ShotVoices
var sounds: SoundCatalogue
var director: CombatDirector = null
var vitals: CharVitals = null
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var burst: Array[Array] = []
var blow_on_you: float = -INF
var held_hp: float = -1.0
var held_max: float = -1.0
var hurt_due: float = INF
var hurt_kind: Hurt = Hurt.NONE
var profile: Callable = func() -> Dictionary: return {}
var cried: float = -INF
var mobs: MobVoices = null

func now() -> float:
	return TypedRead.num_of(clock.call())

func _init(voices: ShotVoices) -> void:
	name = "Fights"
	shots = voices
	sounds = voices.sounds

func bind(combat: CombatDirector, char_vitals: CharVitals) -> void:
	if combat != null and combat != director:
		director = combat
		director.blow_swung.connect(on_swung)
		director.blow_contact.connect(on_contact)
		director.slain.connect(on_slain)
	if char_vitals != null and char_vitals != vitals:
		vitals = char_vitals
		vitals.vitals_changed.connect(on_vitals)
	var ids: Array[String] = []
	for event: String in sounds.heard:
		if EVENTS.any(func(root: String) -> bool: return event.begins_with(root)) and not ids.has(sounds.heard[event]):
			ids.append(sounds.heard[event])
	shots.warm(ids)

func ear() -> Vector3:
	var listener: AudioListener3D = shots.engine.listener
	return listener.global_position if listener != null and listener.is_inside_tree() else Vector3.ZERO

func involvement(event: Dictionary, attacker: EntityView, defender: EntityView) -> int:
	if on_you(event, defender) or by_you(event, attacker):
		return YOURS
	if director != null and not CombatGroup.blow_side(director, event, attacker, defender).is_empty():
		return GROUPS
	return OTHERS

func by_you(event: Dictionary, attacker: EntityView) -> bool:
	return CombatFeed.is_you(TypedRead.text(event, "actor")) or (attacker != null and director != null and attacker == director.actor)

func on_you(event: Dictionary, defender: EntityView) -> bool:
	return CombatFeed.is_you(TypedRead.text(event, "target")) or (defender != null and director != null and defender == director.actor)

func on_swung(event: Dictionary, attacker: EntityView, defender: EntityView, lands: float, catching_up: bool) -> void:
	if on_you(event, defender):
		blow_on_you = now() + lands
	var shot: ShotVoices.Shot = swing_shot(event, attacker, defender, lands, catching_up, shots.sounding())
	if shot != null:
		shots.play(shot)
	if not catching_up:
		speak(MobVoices.ATTACK, TypedRead.text(event, "actor"), attacker, involvement(event, attacker, defender))

func swing_shot(event: Dictionary, attacker: EntityView, defender: EntityView, lands: float, catching_up: bool,
		sounding: int) -> ShotVoices.Shot:
	if catching_up or attacker == null:
		return null
	var involved: int = involvement(event, attacker, defender)
	if involved == OTHERS and sounding > BUSY:
		return null
	var shot: ShotVoices.Shot = shot_on(blow_event(SWING, TypedRead.text(event, "verb")), involved)
	if shot == null:
		return null
	shot.span = maxf(0.0, lands - SWING_EARLY)
	if not by_you(event, attacker):
		shot.place = SoundPlace.point(attacker.hand_point(EntityView.RIGHT))
	return shot

static func blow_event(root: String, verb: String) -> String:
	var kind: String = EntityView.WeaponKinds.class_of_verb(verb)
	if kind.is_empty():
		return root
	return SoundCatalogue.PART.join([root, kind, EntityView.WeaponKinds.verb_root(verb)])

func shot_on(event: String, involved: int) -> ShotVoices.Shot:
	var id: String = sounds.heard_on(event)
	if id.is_empty():
		return null
	var shot := ShotVoices.Shot.new()
	shot.id = id
	shot.rank = int(sounds.number(id, "priority", 1.0)) + involved
	shot.gain_db = OTHERS_DB if involved == OTHERS else 0.0
	return shot

func on_contact(event: Dictionary, attacker: EntityView, defender: EntityView, catching_up: bool) -> void:
	if on_you(event, defender):
		blow_on_you = now()
	var made: Array[ShotVoices.Shot] = contact_shots(event, attacker, defender)
	if made.is_empty():
		return
	if catching_up:
		burst.append(made)
		return
	for shot: ShotVoices.Shot in made:
		shots.play(shot)
	if TypedRead.text(event, "outcome") != "hit":
		return
	if on_you(event, defender):
		cry(CombatBlows.hard_blow(event))
	else:
		speak(MobVoices.HURT, TypedRead.text(event, "target"), defender, involvement(event, attacker, defender),
			CombatBlows.hard_blow(event))

func on_slain(event: Dictionary, fallen: EntityView) -> void:
	speak(MobVoices.DEATH, TypedRead.text(event, "actor"), fallen, GROUPS)
	var fall: ShotVoices.Shot = fall_shot(fallen)
	if fall != null:
		shots.play(fall)

func fall_shot(fallen: EntityView) -> ShotVoices.Shot:
	if fallen == null or (director != null and fallen == director.actor):
		return null
	var shot: ShotVoices.Shot = shot_on(FALL, OTHERS)
	if shot != null:
		shot.place = SoundPlace.figure(fallen)
	return shot

func voice_shot(moment: String, mob: String, figure: EntityView, involved: int, sounding: int, heavy: bool = false) -> ShotVoices.Shot:
	if mobs == null or (involved == OTHERS and sounding > BUSY):
		return null
	var event: String = MobVoices.resolve_event(sounds, mobs.said(moment, mob, now(), heavy))
	var shot: ShotVoices.Shot = shot_on(event, involved)
	if shot == null:
		return null
	shot.place = SoundPlace.figure(figure)
	if heavy and not event.ends_with(SoundCatalogue.PART + MobVoices.HEAVY):
		shot.gain_db += HEAVY_CRY_DB
		shot.pitch = HEAVY_CRY_PITCH
		shot.rank += 1
	return shot

func speak(moment: String, mob: String, figure: EntityView, involved: int, heavy: bool = false) -> void:
	var shot: ShotVoices.Shot = voice_shot(moment, mob, figure, involved, shots.sounding(), heavy)
	if shot != null and shots.play(shot):
		mobs.spoken(mob, now())

static func own_voice(played: Dictionary) -> String:
	var sex: String = WOMAN if TypedRead.text(played, "sex") == "female" else MAN
	var side: String = TypedRead.text(played, "side")
	return sex if side.is_empty() else sex + SoundCatalogue.PART + side

static func cry_due(hard: bool, since_cry: float) -> bool:
	return since_cry >= (SCREAM_REST if hard else CRY_REST)

func cry_shot(hard: bool) -> ShotVoices.Shot:
	var played: Dictionary = profile.call()
	return shot_on((SCREAM if hard else CRY) + SoundCatalogue.PART + own_voice(played), YOURS)

func cry(hard: bool) -> void:
	if not cry_due(hard, now() - cried):
		return
	var shot: ShotVoices.Shot = cry_shot(hard)
	if shot != null and shots.play(shot):
		cried = now()

func contact_shots(event: Dictionary, attacker: EntityView, defender: EntityView) -> Array[ShotVoices.Shot]:
	var out: Array[ShotVoices.Shot] = []
	var involved: int = involvement(event, attacker, defender)
	var struck: bool = on_you(event, defender)
	var place: SoundPlace.Place = SoundPlace.of_contact(ear(), struck, SoundPlace.figure(attacker), SoundPlace.figure(defender))
	var outcome: String = TypedRead.text(event, "outcome")
	var detail: String = TypedRead.text(event, "detail")
	var first: ShotVoices.Shot = null
	match outcome:
		"hit":
			var weight: float = CombatBlows.blow_weight(event)
			first = shot_on(blow_event(HIT, TypedRead.text(event, "verb")), involved)
			if first != null:
				first.gain_db += lerpf(LIGHT_DB, 0.0, weight)
				first.pitch = lerpf(LIGHT_PITCH, HEAVY_PITCH, weight)
		"parry":
			first = shot_on(PARRY if detail.is_empty() else PARRY + SoundCatalogue.PART + detail, involved)
		"dodge":
			first = shot_on(DODGE if detail.is_empty() else DODGE + SoundCatalogue.PART + detail, involved)
	if first == null:
		return out
	first.place = place
	out.append(first)
	var hard_hit: bool = outcome == "hit" and CombatBlows.hard_blow(event)
	if hard_hit:
		var effect: String = TypedRead.text(event, "effect")
		var hard: ShotVoices.Shot = shot_on(HARD if effect.is_empty() else HARD + SoundCatalogue.PART + effect, involved)
		if hard != null:
			hard.place = place
			out.append(hard)
	if outcome == "hit" and struck:
		var hurt: ShotVoices.Shot = shot_on(HURT, YOURS)
		if hurt != null:
			out.append(hurt)
	return out

static func loudest(waiting: Array[Array]) -> Array:
	var best: Array = []
	var rank: int = -1
	for made: Array in waiting:
		var first: ShotVoices.Shot = made[0]
		if first.rank >= rank:
			rank = first.rank
			best = made
	return best

func _process(_delta: float) -> void:
	FrameBudget.begin(&"audio.fights")
	tick()
	FrameBudget.end(&"audio.fights")

func tick() -> void:
	if not burst.is_empty():
		for shot: ShotVoices.Shot in loudest(burst):
			shots.play(shot)
		burst.clear()
	if now() >= hurt_due:
		hurt_due = INF
		play_hurt(hurt_of(hurt_kind, now() - blow_on_you))

static func step_of(share: float) -> int:
	var step: int = 0
	for index: int in CharVitals.HP_WORDS.size():
		if share <= TypedRead.num_of(CharVitals.HP_WORDS[index][1]):
			step = index
	return step

static func fall_kind(before: float, after: float, most: float) -> Hurt:
	if most <= 0.0 or before < 0.0 or after < 0.0 or after >= before:
		return Hurt.NONE
	var crossed: bool = step_of(after / most) > step_of(before / most) and step_of(after / most) >= FIRST_BAD_STEP
	return Hurt.HEAVY if crossed or (before - after) / most >= HEAVY_FALL else Hurt.PLAIN

static func hurt_of(kind: Hurt, since_blow: float) -> Hurt:
	return Hurt.NONE if absf(since_blow) <= BLOW_HUSH else kind

func on_vitals() -> void:
	var now_hp: float = vitals.hit_points()
	var now_max: float = vitals.max_hit_points()
	var kind: Hurt = fall_kind(held_hp, now_hp, now_max) if now_max == held_max else Hurt.NONE
	held_hp = now_hp
	held_max = now_max
	if kind != Hurt.NONE and (hurt_due == INF or kind > hurt_kind):
		hurt_kind = kind
		hurt_due = minf(hurt_due, now() + HURT_WAIT)

func play_hurt(kind: Hurt) -> void:
	if kind == Hurt.NONE:
		return
	var hurt: ShotVoices.Shot = shot_on(HURT, YOURS)
	if hurt != null:
		shots.play(hurt)
	if kind == Hurt.HEAVY:
		var hard: ShotVoices.Shot = shot_on(HARD, YOURS)
		if hard != null:
			shots.play(hard)
	cry(kind == Hurt.HEAVY)

func forget() -> void:
	burst.clear()
	held_hp = -1.0
	held_max = -1.0
	hurt_due = INF
	blow_on_you = -INF
	cried = -INF
	if mobs != null:
		mobs.forget()
