class_name StepSounds
extends Node

const TABLE: JSON = preload("res://data/audio/step_grounds.json")
const STEP: String = "step"
const FOOT: String = "foot"
const HOOF: String = "hoof"
const SWIM: String = "swim"
const MOUNT: String = "mount"
const DISMOUNT: String = "dismount"
const CLIMB: String = "climb"
const SPLASH: String = "splash"
const CLIMBING: Array[String] = ["climb", "climb_down"]
const FEET: int = 2
const HOOVES: int = 4
const OTHERS_DB: float = -8.0
const JOG_DB: float = 3.0
const BUSY: int = 4
const YOURS: int = 1
const OTHERS: int = 0

var shots: ShotVoices
var sounds: SoundCatalogue
var ports: Contexts
var grounds: Dictionary = {}
var phases: Dictionary[int, float] = {}
var climbing: Dictionary[int, bool] = {}
var dry: Dictionary[int, bool] = {}
var combat: CombatDirector = null

func _init(voices: ShotVoices, contexts: Contexts) -> void:
	name = "Steps"
	shots = voices
	sounds = voices.sounds
	ports = contexts
	grounds = TypedRead.dict(TypedRead.dict_of(TABLE.data), "grounds")
	shots.warm(sounds.reactions.sounds_under([STEP + SoundCatalogue.PART]))

func bind(director: CombatDirector) -> void:
	if director == null or director == combat or director.feed == null:
		return
	combat = director
	director.feed.ride.connect(on_ride)

func on_ride(detail: String, actor: String, mount: String, _event: Dictionary) -> void:
	if detail != MOUNT and detail != DISMOUNT:
		return
	var own: bool = CombatFeed.is_you(actor)
	var shot: ShotVoices.Shot = moment_shot(STEP + SoundCatalogue.PART + detail, own, shots.sounding())
	if shot == null:
		return
	if not own:
		var rider: EntityView = combat.figure(actor, mount)
		if rider == null:
			return
		shot.place = SoundPlace.point(rider.global_position)
	shots.play(shot)

func moment_shot(event: String, own: bool, sounding: int) -> ShotVoices.Shot:
	if not shots.engine.settings.on(SoundSettings.STEPS_ON) or (not own and sounding > BUSY):
		return null
	var id: String = sounds.heard_on(event)
	if id.is_empty():
		return null
	var shot := ShotVoices.Shot.new()
	shot.id = id
	shot.rank = int(sounds.number(id, "priority", 1.0)) + (YOURS if own else OTHERS)
	shot.gain_db = 0.0 if own else OTHERS_DB
	return shot

func moment_of(view: EntityView, event: String, own: bool) -> void:
	var shot: ShotVoices.Shot = moment_shot(event, own, shots.sounding())
	if shot == null:
		return
	if not own:
		shot.place = SoundPlace.point(view.global_position)
	shots.play(shot)

static func contacts(before: float, now: float, beats: int) -> int:
	if now < 0.0:
		return 0
	if before < 0.0:
		return 1 + floori(now * beats)
	var from: int = floori(before * beats)
	var to: int = floori(now * beats)
	return to - from if now >= before else to + beats - from

static func step_event(mover: String, ground: String, swims: bool) -> String:
	if swims:
		return STEP + SoundCatalogue.PART + SWIM
	return STEP + SoundCatalogue.PART + mover + ("" if ground.is_empty() else SoundCatalogue.PART + ground)

func ground_of(terrain: String) -> String:
	return TypedRead.text(grounds, terrain)

func step_shot(mover: String, terrain: String, swims: bool, gait: String, own: bool, silent: bool, sounding: int) -> ShotVoices.Shot:
	if silent or (not own and sounding > BUSY):
		return null
	var id: String = sounds.heard_on(step_event(mover, ground_of(terrain), swims))
	if id.is_empty():
		return null
	var shot := ShotVoices.Shot.new()
	shot.id = id
	shot.rank = int(sounds.number(id, "priority", 1.0)) + (YOURS if own else OTHERS)
	shot.gain_db = (0.0 if own else OTHERS_DB) + (0.0 if gait == "walk" else JOG_DB)
	return shot

func figures() -> Array[EntityView]:
	var out: Array[EntityView] = []
	var you: EntityView = ports.ui.combat.actor if ports.ui.combat != null else null
	if you != null:
		out.append(you)
	if ports.session.occupants != null:
		for view: EntityView in ports.session.occupants.views.values():
			if view != you and is_instance_valid(view):
				out.append(view)
	return out

func sneaking() -> bool:
	return ports.session.char_modes != null and ports.session.char_modes.sneak_state() == "on"

func _process(_delta: float) -> void:
	FrameBudget.begin(&"audio.steps")
	tick()
	FrameBudget.end(&"audio.steps")

func tick() -> void:
	if not shots.engine.settings.on(SoundSettings.STEPS_ON):
		forget()
		return
	var all: Array[EntityView] = figures()
	var you: EntityView = all[0] if not all.is_empty() and ports.ui.combat != null and all[0] == ports.ui.combat.actor else null
	var mounts: Array[EntityView] = []
	for view: EntityView in all:
		if view.saddle.mount != null:
			mounts.append(view.saddle.mount)
	var window: MapWindow = null
	var seen: Dictionary[int, float] = {}
	var climbs: Dictionary[int, bool] = {}
	var dries: Dictionary[int, bool] = {}
	for view: EntityView in all:
		var key: int = view.get_instance_id()
		var own_view: bool = view == you or (you != null and you.saddle.mount == view)
		var up: bool = view.shown in CLIMBING
		var deep: bool = view.swims()
		climbs[key] = up
		if view.has_body():
			dries[key] = view.water.is_empty()
		if up and climbing.has(key) and not climbing[key]:
			moment_of(view, STEP + SoundCatalogue.PART + CLIMB, own_view)
		if deep and dry.get(key, false):
			moment_of(view, STEP + SoundCatalogue.PART + SPLASH, own_view)
		var now: float = view.stride()
		seen[key] = now
		var hoofed: bool = mounts.has(view)
		var count: int = contacts(phases[key] if phases.has(key) else -1.0, now, HOOVES if hoofed else FEET)
		if count <= 0:
			continue
		if window == null:
			window = ports.map.window()
		if window == null:
			continue
		var room: MapRoomView = window.view_of(window.room_of(view))
		var own: bool = view == you or (you != null and you.saddle.mount == view)
		FrameBudget.begin(&"audio.steps.shot")
		var shot: ShotVoices.Shot = step_shot(HOOF if hoofed else FOOT, room.terrain if room != null else "", view.swims(),
			view.gait(), own, own and not hoofed and sneaking(), shots.sounding())
		if shot != null:
			if view != you:
				shot.place = SoundPlace.point(view.global_position)
			shots.play(shot)
		FrameBudget.end(&"audio.steps.shot")
	phases = seen
	climbing = climbs
	dry = dries

func forget() -> void:
	phases.clear()
	climbing.clear()
	dry.clear()
