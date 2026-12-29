class_name FightSounds
extends Node

const SWING: String = "blow.swing"
const FLY: String = "blow.fly"
const HIT: String = "blow.hit"
const LAND: String = "blow.land"
const HARD: String = "blow.hard"
const PARRY: String = "blow.parry"
const DODGE: String = "blow.dodge"
const HURT: String = "you.hurt"
const CRY: String = "you.cry"
const SCREAM: String = "you.scream"
const FALL: String = "body.fall"
const DEATHTRAP: String = "you.deathtrap"
const MISS: String = "blow.miss"
const EVENTS: Array[String] = [SWING, FLY, HIT, LAND, HARD, PARRY, DODGE, MISS, HURT, CRY, SCREAM, FALL, DEATHTRAP,
	MobVoices.ATTACK, MobVoices.HURT, MobVoices.DEATH, MobVoices.NOTICE, MobVoices.IDLE, MobVoices.SPECIAL]
const MISSILE: String = "missile"
const MAIL: String = "mail"
const SLOT_OF_PART: Dictionary[String, String] = {"body": "body", "arm": "arms", "leg": "legs", "hand": "hands", "foot": "feet", "head": "head"}
const PAST_TARGET: float = 1.5
const WOMAN: String = "woman"
const MAN: String = "man"
const CRY_REST: float = 2.5
const SCREAM_REST: float = 1.0
const SWING_EARLY: float = 0.04
const LAND_FLIGHT: float = 0.3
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
const NOTICE_AGAIN: float = 60.0
const IDLE_FIRST := Vector2(10.0, 40.0)
const IDLE_WAIT := Vector2(30.0, 90.0)
const SILENT_STATES: Array[String] = [AvatarState.SLEEPING, AvatarState.INCAP, AvatarState.DEAD]

class Landing:
	var event: Dictionary
	var shot: ShotVoices.Shot

	func _init(blow: Dictionary, strike: ShotVoices.Shot) -> void:
		event = blow
		shot = strike

enum Hurt { NONE, PLAIN, HEAVY }

var shots: ShotVoices
var sounds: SoundCatalogue
var director: CombatDirector = null
var vitals: CharVitals = null
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var burst: Array[Array] = []
var landing: Array[Landing] = []
var blow_on_you: float = -INF
var held_hp: float = -1.0
var held_max: float = -1.0
var hurt_due: float = INF
var hurt_kind: Hurt = Hurt.NONE
var profile: Callable = func() -> Dictionary: return {}
var trapped: Callable = func() -> bool: return false
var worn_in: Callable = func(_slot: String) -> Array: return []
var cried: float = -INF
var mobs: MobVoices = null
var turned: Dictionary[int, float] = {}
var idle_due: float = INF
var rng := RandomNumberGenerator.new()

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
		director.blow_timed.connect(on_timed)
		director.blow_contact.connect(on_contact)
		director.slain.connect(on_slain)
		if director.feed != null:
			director.feed.you_died.connect(on_you_died)
			director.feed.special.connect(on_special)
		if director.chars != null:
			director.chars.occupant_added.connect(on_arrived)
			director.chars.occupant_updated.connect(on_occupant)
			director.chars.occupant_removed.connect(on_left)
			director.chars.occupants_reset.connect(on_room)
			on_room()
	if char_vitals != null and char_vitals != vitals:
		vitals = char_vitals
		vitals.vitals_changed.connect(on_vitals)
	shots.warm(sounds.reactions.sounds_under(EVENTS))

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
	var arrow: ShotVoices.Shot = fly_shot(event, attacker, defender, lands, catching_up, shots.sounding())
	if arrow != null:
		shots.play(arrow)
	if not catching_up:
		speak(MobVoices.ATTACK, TypedRead.text(event, "actor"), attacker, involvement(event, attacker, defender))

func on_timed(event: Dictionary, attacker: EntityView, defender: EntityView, wait: float, catching_up: bool) -> void:
	var strike: ShotVoices.Shot = land_shot(event, attacker, defender, wait, catching_up)
	if strike != null and shots.play(strike):
		landing.append(Landing.new(event, strike))
	var passed: ShotVoices.Shot = miss_shot(event, attacker, defender, wait, catching_up, shots.sounding())
	if passed != null:
		shots.play(passed)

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

func fly_shot(event: Dictionary, attacker: EntityView, defender: EntityView, lands: float, catching_up: bool,
		sounding: int) -> ShotVoices.Shot:
	if catching_up or attacker == defender:
		return null
	var from: SoundPlace.Place = SoundPlace.figure(attacker)
	var to: SoundPlace.Place = SoundPlace.figure(defender)
	var involved: int = involvement(event, attacker, defender)
	if not from.placed or not to.placed or (involved == OTHERS and sounding > BUSY):
		return null
	var shot: ShotVoices.Shot = shot_on(blow_event(FLY, TypedRead.text(event, "verb")), involved)
	if shot == null:
		return null
	shot.span = maxf(0.0, lands - SWING_EARLY)
	shot.place = SoundPlace.point(from.at.lerp(to.at, 0.5))
	return shot

func land_shot(event: Dictionary, attacker: EntityView, defender: EntityView, wait: float, catching_up: bool) -> ShotVoices.Shot:
	if catching_up or TypedRead.text(event, "outcome") != "hit":
		return null
	var struck: bool = on_you(event, defender)
	if not struck and not SoundPlace.figure(defender).placed:
		return null
	var shot: ShotVoices.Shot = shot_on(landing_event(event, struck), involvement(event, attacker, defender))
	if shot == null:
		return null
	weigh(shot, event)
	shot.delay = maxf(0.0, wait - LAND_FLIGHT)
	shot.place = SoundPlace.of_contact(ear(), struck, SoundPlace.figure(attacker), SoundPlace.figure(defender))
	return shot

static func slot_of(part: String) -> String:
	var word: String = part.get_slice(" ", part.get_slice_count(" ") - 1)
	return TypedRead.text(SLOT_OF_PART, word)

func in_mail(part: String) -> bool:
	var slot: String = slot_of(part)
	if slot.is_empty():
		return false
	for item: Variant in worn_in.call(slot):
		if item is Dictionary:
			var worn: Dictionary = item
			if TypedRead.text(worn, "name").to_lower().contains(MAIL):
				return true
	return false

func landing_event(event: Dictionary, struck: bool) -> String:
	var verb: String = TypedRead.text(event, "verb")
	if struck and EntityView.WeaponKinds.class_of_verb(verb) == MISSILE and in_mail(TypedRead.text(event, "part")):
		return SoundCatalogue.PART.join([LAND, MISSILE, MAIL])
	return blow_event(LAND, verb)

func miss_shot(event: Dictionary, attacker: EntityView, defender: EntityView, wait: float, catching_up: bool,
		sounding: int) -> ShotVoices.Shot:
	var verb: String = TypedRead.text(event, "verb")
	if catching_up or TypedRead.text(event, "outcome") != "miss" or EntityView.WeaponKinds.class_of_verb(verb) != MISSILE:
		return null
	var involved: int = involvement(event, attacker, defender)
	if involved == OTHERS and sounding > BUSY:
		return null
	var shot: ShotVoices.Shot = shot_on(blow_event(MISS, verb), involved)
	if shot == null:
		return null
	shot.delay = maxf(0.0, wait - LAND_FLIGHT)
	var from: SoundPlace.Place = SoundPlace.figure(attacker)
	var to: SoundPlace.Place = SoundPlace.figure(defender)
	if to.placed:
		var along: Vector3 = to.at - from.at if from.placed else Vector3.ZERO
		along.y = 0.0
		shot.place = SoundPlace.point(to.at + (along.normalized() * PAST_TARGET if along.length() > 0.0 else Vector3.ZERO))
	return shot

func landed(event: Dictionary) -> bool:
	for one: Landing in landing:
		if is_same(one.event, event):
			landing.erase(one)
			return one.shot.begun or shots.holds(one.shot)
	return false

static func weigh(shot: ShotVoices.Shot, event: Dictionary) -> void:
	var weight: float = CombatBlows.blow_weight(event)
	shot.gain_db += lerpf(LIGHT_DB, 0.0, weight)
	shot.pitch = lerpf(LIGHT_PITCH, HEAVY_PITCH, weight)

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
	if catching_up:
		if not made.is_empty():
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

func on_special(detail: String, actor: String, target: String, direction: String, _event: Dictionary) -> void:
	var shot: ShotVoices.Shot = special_shot(detail, actor, target, direction, shots.sounding())
	if shot != null and shots.play(shot):
		mobs.special_spoken(detail, actor, target, now())

func special_shot(detail: String, actor: String, target: String, direction: String, sounding: int) -> ShotVoices.Shot:
	if mobs == null:
		return null
	var far: bool = detail == MobVoices.FAR_HOWL
	var involved: int = YOURS if CombatFeed.is_you(target) else OTHERS
	if involved == OTHERS and sounding > BUSY:
		return null
	var shot: ShotVoices.Shot = shot_on(mobs.said_special(detail, actor, target, now()), involved)
	if shot == null:
		return null
	if far:
		var way: Vector3 = MobVoices.way_of(direction)
		if way == Vector3.ZERO:
			return null
		shot.place = SoundPlace.point(ear() + way * MobVoices.FAR)
		shot.gain_db = OTHERS_DB
	elif director != null:
		shot.place = SoundPlace.figure(director.figure(actor, target))
	return shot

func on_slain(event: Dictionary, fallen: EntityView) -> void:
	speak(MobVoices.DEATH, TypedRead.text(event, "actor"), fallen, GROUPS)
	var fall: ShotVoices.Shot = fall_shot(fallen)
	if fall != null:
		shots.play(fall)

func on_you_died(_event: Dictionary) -> void:
	if not trapped.call():
		return
	var shot: ShotVoices.Shot = shot_on(DEATHTRAP, YOURS)
	if shot != null:
		shots.play(shot)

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

func on_room() -> void:
	idle_due = INF
	for id: int in turned.keys():
		if not director.chars.occupants.has(id):
			turned.erase(id)
	for id: int in director.chars.occupants:
		on_arrived(id, director.chars.occupants[id])

func on_arrived(id: int, mob: Dictionary) -> void:
	if RoomChars.fights_you(mob):
		turned[id] = INF
	elif turned.get(id, -INF) == INF:
		turned[id] = now()
	if idle_due == INF:
		idle_due = now() + rng.randf_range(IDLE_FIRST.x, IDLE_FIRST.y)

func on_left(id: int, _mob: Dictionary) -> void:
	turned.erase(id)
	if director.chars.occupants.is_empty():
		idle_due = INF

func on_occupant(id: int, mob: Dictionary, _changed: PackedStringArray) -> void:
	var before: float = turned.get(id, -INF)
	if not RoomChars.fights_you(mob):
		if before == INF:
			turned[id] = now()
		return
	turned[id] = INF
	if now() - before < NOTICE_AGAIN or RoomChars.is_player(mob):
		return
	var figure: EntityView = director.occupants.view_of(id) if director.occupants != null else null
	if SoundPlace.figure(figure).placed:
		speak(MobVoices.NOTICE, TypedRead.text(mob, "name"), figure, YOURS)

func fighting() -> bool:
	return (vitals != null and vitals.engaged()) or director.chars.occupants.values().any(RoomChars.fights_you)

func idle_shot(id: int, sounding: int) -> ShotVoices.Shot:
	var mob: Dictionary = director.chars.occupants[id]
	if RoomChars.is_player(mob) or RoomChars.in_combat(mob) or director.chars.is_own_mount(id) or director.occupants == null \
			or AvatarState.of_word(TypedRead.text(mob, "position"), false) in SILENT_STATES:
		return null
	var shot: ShotVoices.Shot = voice_shot(MobVoices.IDLE, TypedRead.text(mob, "name"), director.occupants.view_of(id), OTHERS, sounding)
	if shot == null or not shot.place.placed:
		return null
	shot.gain_db = 0.0
	return shot

func idle() -> void:
	idle_due = now() + rng.randf_range(IDLE_WAIT.x, IDLE_WAIT.y)
	if fighting():
		return
	var able: Dictionary[int, ShotVoices.Shot] = {}
	for id: int in director.chars.occupants:
		var shot: ShotVoices.Shot = idle_shot(id, shots.sounding())
		if shot != null:
			able[id] = shot
	if able.is_empty():
		return
	var chosen: int = able.keys()[rng.randi_range(0, able.size() - 1)]
	if shots.play(able[chosen]):
		mobs.spoken(TypedRead.text(director.chars.occupants[chosen], "name"), now())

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
			if not landed(event):
				first = shot_on(blow_event(HIT, TypedRead.text(event, "verb")), involved)
			if first != null:
				weigh(first, event)
		"parry":
			first = shot_on(PARRY if detail.is_empty() else PARRY + SoundCatalogue.PART + detail, involved)
		"dodge":
			first = shot_on(DODGE if detail.is_empty() else DODGE + SoundCatalogue.PART + detail, involved)
	if first != null:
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
	if now() >= idle_due:
		idle()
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
	var kind: Hurt = fall_kind(held_hp, now_hp, now_max) if now_max == held_max and vitals.heard_live("hp") else Hurt.NONE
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
	landing.clear()
	held_hp = -1.0
	held_max = -1.0
	hurt_due = INF
	blow_on_you = -INF
	cried = -INF
	turned.clear()
	idle_due = INF
	if mobs != null:
		mobs.forget()
