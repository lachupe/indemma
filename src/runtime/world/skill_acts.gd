class_name SkillActs
extends RefCounted

const TABLE: JSON = preload("res://data/skills/acts.json")
const BACKSTAB: String = "backstab"
const AVOIDED: String = "avoided"
const ABSORBED: String = "absorbed"
const UNHURT: PackedStringArray = [AVOIDED, ABSORBED]
const STALK_SHARE: float = 0.9
const RUSH_SECONDS: float = 0.3
const CLOSE: float = 0.35
const ARC_STEP: float = 0.35
const WIDE: float = 1.25
const APPROACH_SECONDS: float = 0.6
const APPROACH_MOST: float = 6.0
const BRIEF_SECONDS: float = 1.2
const TURN_DELAY: float = 0.45
const STAY_SECONDS: float = 0.7
const FALL_DELAY: float = 0.25
const OWN_PATIENCE: float = 3.0
const LATE_SECONDS: float = 1.5
const ROUND_STEP: float = 0.175
const ROUND_SAME: float = 0.05
const SNEAK_OFF_SECONDS: float = 2.0
const STAB_WEIGHT: float = 0.9
const STAB_STOP: float = 0.12

class Act:
	var view: EntityView
	var skill: String = ""
	var until: float = 0.0
	var home: Vector3 = Vector3.ZERO
	var facing: Vector3 = Vector3.ZERO
	var away: bool = false
	var thrusting: bool = false
	var victim: EntityView = null
	var victim_name: String = ""
	var kept: int = -1
	var beat: Dictionary = {}
	var next_fx: float = INF
	var drawn: int = 0

	func victim_here() -> EntityView:
		return victim if victim != null and is_instance_valid(victim) and victim.is_inside_tree() else null

var dir: CombatDirector
var door_way: Callable = Callable()
var corpse_way: Callable = Callable()
var _acts: Dictionary[int, Act] = {}
var _falls: Dictionary[int, float] = {}
var _sneaks: Dictionary[int, float] = {}
var _returning: Act = null
var _afoot: Dictionary[int, PackedInt32Array] = {}

func _init(director: CombatDirector) -> void:
	dir = director

static func _rows() -> Dictionary:
	var data: Variant = TABLE.data
	if data is Dictionary:
		return TypedRead.dict(data, "acts")
	return {}

static func row_of(skill: String) -> Dictionary:
	return TypedRead.dict(_rows(), skill)

static func names() -> Array[String]:
	var found: Array[String] = []
	for skill: Variant in _rows().keys():
		found.append(str(skill))
	return found

func act_of(view: EntityView) -> Act:
	return _acts.get(view.get_instance_id(), null) if view != null and is_instance_valid(view) else null

func skill_of(view: EntityView) -> String:
	var act: Act = act_of(view)
	return act.skill if act != null else ""

func falls_at(view: EntityView) -> float:
	return float(_falls.get(view.get_instance_id(), 0.0)) if view != null else 0.0

func on_skill(phase: String, who: String, skill: String, event: Dictionary) -> void:
	var view: EntityView = dir.figure(who)
	if view == null or row_of(skill).is_empty():
		return
	var act: Act = act_of(view)
	match phase:
		"started":
			if act == null or act.skill != skill:
				act = _begin(view, skill)
				_go_to_work(act, str(event.get("effect", "")))
			_play_beat(act, "started")
			_set_end(act)
		"step":
			if act == null or act.skill != skill:
				act = _begin(view, skill)
			_play_beat(act, str(event.get("quality", "")))
			_set_end(act)
		"done", "broken":
			if act == null and phase == "done" and view != dir.actor:
				act = _begin(view, skill)
				_go_to_work(act, str(event.get("effect", "")))
				_play_beat(act, phase)
				act.until = _now() + BRIEF_SECONDS
				return
			if act == null or act.skill != skill:
				return
			_play_beat(act, phase)
			if phase == "broken" and TypedRead.dict(TypedRead.dict(row_of(skill), "beats"), "broken").is_empty():
				view.actions.act("shake")
			_release(act)

func _begin(view: EntityView, skill: String) -> Act:
	var before: Act = act_of(view)
	var act := Act.new()
	act.view = view
	act.skill = skill
	act.home = view.bound_for()
	act.facing = FxShow.forward_of(view)
	if _returning != null and _returning.view == view and view.moving():
		act.home = _returning.home
		act.facing = _returning.facing
	if before != null:
		if before.away:
			act.home = before.home
			act.facing = before.facing
			act.away = true
		_drop(before)
	_acts[view.get_instance_id()] = act
	view.set_held_pose(str(row_of(skill).get("pose", "")))
	_set_end(act)
	return act

func _set_end(act: Act) -> void:
	var seconds: float = TypedRead.num(row_of(act.skill), "seconds", BRIEF_SECONDS)
	var patience: float = seconds * OWN_PATIENCE + APPROACH_MOST if act.view == dir.actor else seconds + LATE_SECONDS
	act.until = _now() + TypedRead.num(row_of(act.skill), "most", patience)

func _now() -> float:
	return CombatBlows.now_seconds(dir)

func _play_beat(act: Act, stage: String) -> void:
	var beat: Dictionary = TypedRead.dict(TypedRead.dict(row_of(act.skill), "beats"), stage)
	if beat.is_empty():
		return
	act.beat = beat
	act.drawn = 0
	act.next_fx = INF
	if beat.has("pose"):
		act.view.set_held_pose(str(beat["pose"]))
	if beat.has("action"):
		act.view.actions.act(str(beat["action"]))
	if beat.has("fx"):
		_draw_fx(act)

func _draw_fx(act: Act) -> void:
	var facts: Dictionary = {"caster": act.view, "target": act.view, "caster_is_player": act.view == dir.actor}
	dir.play_fx(str(act.beat["fx"]), facts)
	act.drawn += 1
	var times: int = TypedRead.int_of(act.beat, "times")
	var every: float = TypedRead.num(act.beat, "every")
	act.next_fx = _now() + every if every > 0.0 and (times <= 0 or act.drawn < times) else INF

func can_travel(view: EntityView) -> bool:
	return view != null and view.is_inside_tree() and dir.occupants != null and dir.occupants.is_inside_tree() \
		and view.saddle.mount == null and view.saddle.riders.is_empty() and not view.first_person and not view.is_down() and not view.dead

func travel(view: EntityView, points: PackedVector3Array, seconds: float, then_face: Callable, hold_in: bool = true) -> void:
	var path := PackedVector3Array()
	for point: Vector3 in kept_on_floor(view.global_position, points):
		var spot: Vector3 = dir.occupants.to_local(point)
		spot = dir.occupants.grounded(dir.occupants.inside(spot) if hold_in else spot)
		path.append(RoomOccupants.parent_space(view, dir.occupants.to_global(spot)))
	view.move_path(path, seconds)
	if view.motion != null and view.motion.is_running():
		view.motion.finished.connect(func() -> void:
			if is_instance_valid(view):
				_face(view, then_face))
	else:
		_face(view, then_face)

func open_room() -> MapRoomView:
	var room: MapRoomView = RoomOccupantsFloor.built_view(dir.occupants) if dir.occupants != null else null
	return room if not PeopleFloor.opened_here(room).is_empty() else null

func kept_on_floor(from: Vector3, points: PackedVector3Array) -> PackedVector3Array:
	var room: MapRoomView = open_room()
	if room == null:
		return points
	var kept := PackedVector3Array()
	var last: Vector3 = from
	for point: Vector3 in points:
		var held: Vector3 = room.to_global(PeopleFloor.hold(room, room.to_local(point), 0.0))
		kept.append_array(PeopleFloor.way(room, last, held))
		last = held
	return kept

static func _face(view: EntityView, towards: Callable) -> void:
	var way: Vector3 = towards.call()
	if view.is_inside_tree() and Vector2(way.x, way.z).length() > 0.01:
		var above: Node3D = view.get_parent() as Node3D
		view.face_towards(above.global_transform.basis.inverse() * way if above != null else way)

static func scale_of(view: EntityView) -> float:
	return maxf(0.01, view.global_transform.basis.get_scale().y)

func _go_to_work(act: Act, object: String) -> void:
	if bool(row_of(act.skill).get("afoot", false)):
		_dismount(act.view)
	act.away = act.away or _afoot.has(act.view.get_instance_id())
	var place: Vector3 = _workplace(str(row_of(act.skill).get("at", "")), object, act.view)
	if place == Vector3.INF:
		return
	var view: EntityView = act.view
	var to_place := Callable(func() -> Vector3: return place - view.global_position)
	if not can_travel(view):
		return
	var flat := Vector3(view.global_position.x - place.x, 0.0, view.global_position.z - place.z)
	var reach: float = EntityView.REACH * scale_of(view)
	if flat.length() <= reach:
		_face(view, to_place)
		return
	act.away = true
	travel(view, PackedVector3Array([place + flat.normalized() * reach]), APPROACH_SECONDS, to_place)

func _workplace(kind: String, object: String, view: EntityView) -> Vector3:
	if dir.occupants == null or not dir.occupants.is_inside_tree() or not view.is_inside_tree():
		return Vector3.INF
	var found := Vector3.INF
	if kind == "door" and door_way.is_valid():
		var direction: String = door_way.call(object)
		if dir.occupants.doors.has(direction):
			found = dir.occupants.to_global(dir.occupants.inside(dir.occupants.way_point(direction)))
	elif kind == "corpse":
		var known: Vector3 = dir.occupants.corpses.place_of(object)
		if known.is_finite():
			return known
		var listed: Vector3 = corpse_way.call(object) if corpse_way.is_valid() else Vector3.INF
		if listed != Vector3.INF:
			return listed
		for point: Vector3 in dir.occupants.corpse_points():
			var at: Vector3 = dir.occupants.to_global(point)
			if found == Vector3.INF or RoomOccupants.flat_distance(at, view.global_position) < RoomOccupants.flat_distance(found, view.global_position):
				found = at
	return found

func _dismount(view: EntityView) -> void:
	var mount: EntityView = view.saddle.mount
	if mount == null or not is_instance_valid(mount) or not view.saddle.riders.is_empty() or view.first_person or view.is_down() \
			or view.dead or not view.is_inside_tree() or dir.occupants == null or not dir.occupants.is_inside_tree():
		return
	var held := PackedInt32Array([dir.occupants.id_of(view), dir.occupants.id_of(mount)])
	for id: int in held:
		if id >= 0:
			dir.occupants.keep_still(id)
	_afoot[view.get_instance_id()] = held
	view.saddle.steed = mount
	view.saddle.set_mounted(null)

func _return_to_steed(view: EntityView) -> void:
	var steed: EntityView = view.saddle.steed if is_instance_valid(view.saddle.steed) else null
	if steed == null or not can_travel(view):
		_remount(view)
		return
	var facing: Vector3 = FxShow.forward_of(steed)
	travel(view, PackedVector3Array([steed.global_position]), APPROACH_SECONDS, func() -> Vector3: return facing, false)
	CombatBlows.later(dir, _now() + APPROACH_SECONDS, [view, steed], _back_at_steed.bind(weakref(view)))

func _back_at_steed(view_ref: WeakRef) -> void:
	var view: EntityView = view_ref.get_ref()
	if view != null and act_of(view) == null:
		_remount(view)

func _remount(view: EntityView) -> void:
	var key: int = view.get_instance_id()
	if not _afoot.has(key):
		return
	var held: PackedInt32Array = _afoot[key]
	_afoot.erase(key)
	if is_instance_valid(view.saddle.steed):
		view.rotation.y = view.saddle.steed.rotation.y
	view.saddle.steed = null
	if dir.occupants == null:
		return
	dir.occupants.sync_pairs()
	_let_go_of(held)

func _let_go_of(held: PackedInt32Array) -> void:
	for id: int in held:
		if id >= 0 and dir.occupants != null:
			dir.occupants.let_go(id)

func victim_named(typed: String) -> EntityView:
	if dir.occupants == null or dir.chars == null:
		return null
	var word: String = typed.get_slice(".", 1) if typed.get_slice(".", 0).is_valid_int() else typed
	var index: int = typed.get_slice(".", 0).to_int() if word != typed else 1
	if not word.is_empty():
		var id: int = dir.chars.nth_answering(word.replace("*", ""), index)
		if id >= 0:
			return dir.occupants.view_of(id)
	return dir.occupants.view_of(dir.targets.selected) if dir.targets.selected >= 0 else null

func on_stalk(attacker_name: String, target_name: String) -> void:
	var attacker: EntityView = dir.figure(attacker_name, target_name)
	if attacker == null:
		return
	var victim: EntityView = victim_named(target_name) if CombatFeed.is_you(attacker_name) else dir.figure(target_name, attacker_name)
	var act: Act = _begin(attacker, BACKSTAB)
	if victim == null or victim == attacker:
		return
	act.victim = victim
	act.victim_name = RoomOccupants.who(dir.occupants.mob_of(dir.occupants.id_of(victim))) if dir.occupants != null else ""
	if not can_travel(attacker):
		return
	act.away = true
	attacker.set_stalking(true)
	travel(attacker, round_behind(attacker, victim), TypedRead.num(row_of(BACKSTAB), "seconds") * STALK_SHARE, _towards(attacker, victim))

static func _towards(from: EntityView, to: EntityView) -> Callable:
	var from_ref: WeakRef = weakref(from)
	var to_ref: WeakRef = weakref(to)
	return func() -> Vector3:
		var here: EntityView = from_ref.get_ref()
		var there: EntityView = to_ref.get_ref()
		return there.global_position - here.global_position if here != null and there != null and here.is_inside_tree() and there.is_inside_tree() \
			else Vector3.ZERO

static func behind(attacker: EntityView, victim: EntityView) -> PackedVector3Array:
	return arc_behind(attacker.global_position, victim.global_position, FxShow.forward_of(victim), EntityView.REACH * scale_of(victim))

func round_behind(attacker: EntityView, victim: EntityView) -> PackedVector3Array:
	var room: MapRoomView = open_room()
	if room == null:
		return behind(attacker, victim)
	var at: Vector3 = victim.global_position
	var reach: float = EntityView.REACH * scale_of(victim)
	var ahead: Vector3 = stood_ahead(room, at, FxShow.forward_of(victim), reach)
	if ahead == Vector3.ZERO:
		return PackedVector3Array([attacker.global_position])
	var best := PackedVector3Array()
	var widest: float = -INF
	for other_way: bool in [false, true]:
		var path: PackedVector3Array = kept_on_floor(attacker.global_position, arc_behind(attacker.global_position, at, ahead, reach, other_way))
		var least: float = passes(attacker.global_position, path, at)
		if least > widest + ROUND_SAME:
			widest = least
			best = path
	return best

static func stood_ahead(room: MapRoomView, victim: Vector3, ahead: Vector3, reach: float) -> Vector3:
	for step: int in range(ceili(PI / ROUND_STEP) + 1):
		for side: float in [1.0, -1.0]:
			var turned: Vector3 = ahead.rotated(Vector3.UP, minf(step * ROUND_STEP, PI) * side)
			var spot := Vector3(victim.x - turned.x * reach, victim.y, victim.z - turned.z * reach)
			if PeopleFloor.takes(room, room.to_local(spot)):
				return turned
	return Vector3.ZERO

static func passes(from: Vector3, path: PackedVector3Array, victim: Vector3) -> float:
	var least: float = INF
	var last := Vector2(from.x, from.z)
	for point: Vector3 in path:
		var next := Vector2(point.x, point.z)
		var at := Vector2(victim.x, victim.z)
		least = minf(least, Geometry2D.get_closest_point_to_segment(at, last, next).distance_to(at))
		last = next
	return least

static func arc_behind(from: Vector3, victim: Vector3, ahead: Vector3, reach: float, other_way: bool = false) -> PackedVector3Array:
	var flat := Vector3(from.x - victim.x, 0.0, from.z - victim.z)
	var start: float = atan2(flat.x, flat.z) if flat.length() > 0.01 else atan2(ahead.x, ahead.z)
	var turn: float = wrapf(atan2(-ahead.x, -ahead.z) - start, -PI, PI)
	if other_way:
		turn -= TAU if turn > 0.0 else -TAU
	var radius: float = maxf(flat.length(), reach)
	var steps: int = maxi(1, ceili(absf(turn) / ARC_STEP))
	var points := PackedVector3Array()
	for step: int in range(1, steps + 1):
		var share: float = float(step) / steps
		var out: float = lerpf(maxf(radius, reach * WIDE) if steps > 1 else radius, reach, share * share)
		points.append(victim + Vector3(sin(start + turn * share), 0.0, cos(start + turn * share)) * out)
	return points

func stabbed_by(attacker: EntityView, target_name: String, found: EntityView) -> EntityView:
	var act: Act = act_of(attacker)
	if act == null or act.skill != BACKSTAB or act.victim_here() == null or act.victim_name.is_empty():
		return found
	return act.victim if act.victim_name == RoomOccupants.match_name(target_name) else found

func hold_victim(attacker: EntityView, victim: EntityView) -> Act:
	if attacker == null or victim == null or attacker == victim:
		return null
	var act: Act = act_of(attacker)
	if act == null or act.skill != BACKSTAB:
		act = _begin(attacker, BACKSTAB)
	act.victim = victim
	_keep(act, victim)
	return act

func on_stab(attacker: EntityView, victim: EntityView, attacker_id: int, unhurt: String = "") -> void:
	var wait: float = 0.0
	var act: Act = hold_victim(attacker, victim)
	if act != null:
		if can_travel(attacker):
			var path: PackedVector3Array = round_behind(attacker, victim)
			if RoomOccupants.flat_distance(attacker.global_position, path[-1]) > CLOSE * scale_of(attacker):
				act.away = true
				attacker.set_stalking(false)
				travel(attacker, path, RUSH_SECONDS, _towards(attacker, victim))
				wait = RUSH_SECONDS
		act.thrusting = true
		act.until = _now() + wait + LATE_SECONDS + STAY_SECONDS
	elif attacker != null and skill_of(attacker) == BACKSTAB:
		act = act_of(attacker)
		act.until = _now() + LATE_SECONDS + STAY_SECONDS
	if victim != null and unhurt.is_empty():
		var lead: float = attacker.actions.impact_seconds("stab") if attacker != null else 0.0
		_falls[victim.get_instance_id()] = _now() + wait + lead + FALL_DELAY
	CombatBlows.later(dir, _now() + wait, [attacker, victim], _strike.bind(act, weakref(attacker), weakref(victim), attacker_id, unhurt))

func _keep(act: Act, victim: EntityView) -> void:
	var id: int = dir.occupants.id_of(victim) if dir.occupants != null else -1
	if id == act.kept:
		return
	_let_go(act)
	act.kept = id
	if id >= 0:
		dir.occupants.keep_still(id)

func _let_go(act: Act) -> void:
	if act.kept >= 0 and dir.occupants != null:
		dir.occupants.let_go(act.kept)
	act.kept = -1

func _current(act: Act) -> bool:
	return act == null or (is_instance_valid(act.view) and act_of(act.view) == act)

func _strike(act: Act, attacker_ref: WeakRef, victim_ref: WeakRef, attacker_id: int, unhurt: String) -> void:
	if not _current(act):
		return
	var attacker: EntityView = attacker_ref.get_ref() if attacker_ref != null else null
	var victim: EntityView = victim_ref.get_ref() if victim_ref != null else null
	var lands: float = 0.0
	if attacker != null and attacker.is_inside_tree():
		attacker.set_stalking(false)
		attacker.set_held_pose("")
		if attacker.moving():
			attacker.stop_moving(false)
		if victim != null and victim != attacker:
			attacker.saddle.face_foe(victim.global_position, victim)
		attacker.actions.brace(STAB_WEIGHT, "" if unhurt == AVOIDED else "hit")
		CombatStates.lunge(dir, attacker, "stab", attacker_id)
		lands = attacker.actions.impact_in()
	CombatBlows.later(dir, _now() + lands, [attacker, victim], _pierced.bind(act, attacker_ref, victim_ref, unhurt))

func _pierced(act: Act, attacker_ref: WeakRef, victim_ref: WeakRef, unhurt: String) -> void:
	if not _current(act):
		return
	var attacker: EntityView = attacker_ref.get_ref() if attacker_ref != null else null
	var victim: EntityView = victim_ref.get_ref() if victim_ref != null else null
	if act != null:
		act.until = _now() + TURN_DELAY + STAY_SECONDS
	if victim == null or not victim.is_inside_tree():
		return
	match unhurt:
		AVOIDED:
			victim.actions.act("dodge")
			CombatBlows.say(dir, victim, "Dodge", CombatDirector.DEFENCE)
		ABSORBED:
			victim.actions.hit_stop(STAB_STOP)
			CombatBlows.say(dir, victim, "Absorbed", CombatDirector.DEFENCE)
		_:
			_wound(attacker, victim)
	CombatBlows.later(dir, _now() + TURN_DELAY, [attacker, victim], _turn_on.bind(act, attacker_ref, victim_ref))

func _wound(attacker: EntityView, victim: EntityView) -> void:
	if attacker != null and attacker.is_inside_tree():
		victim.moves.recoil(attacker.global_position, STAB_WEIGHT)
	if not victim.actions.act("stabbed"):
		victim.actions.act("hit_body")
	victim.actions.hit_stop(STAB_STOP)
	victim.marks.bleed()
	if victim == dir.actor or attacker == dir.actor:
		dir.jolt.emit(CombatDirector.JOLT)
	CombatBlows.say(dir, victim, "Backstab!", CombatDirector.INCOMING if victim == dir.actor else CombatDirector.BYSTANDER)

func _turn_on(act: Act, attacker_ref: WeakRef, victim_ref: WeakRef) -> void:
	if not _current(act):
		return
	var attacker: EntityView = attacker_ref.get_ref() if attacker_ref != null else null
	var victim: EntityView = victim_ref.get_ref() if victim_ref != null else null
	if attacker == null or victim == null or attacker == victim or not attacker.is_inside_tree() or not victim.is_inside_tree() \
			or victim.dead or victim.is_down():
		return
	victim.saddle.face_foe(attacker.global_position, attacker)

func on_noticed(detail: String) -> void:
	var act: Act = act_of(dir.actor)
	if act == null or act.skill != BACKSTAB:
		return
	var victim: EntityView = act.victim_here()
	act.view.set_stalking(false)
	act.view.set_held_pose("")
	if act.view.moving():
		act.view.stop_moving()
	if victim != null:
		_keep(act, victim)
		victim.saddle.face_foe(act.view.global_position, act.view)
		act.view.saddle.face_foe(victim.global_position, victim)
	act.view.actions.act("flinch" if detail == "caught" else "shake")
	act.until = _now() + STAY_SECONDS

static func wear(actor: EntityView, modes: CharModes) -> void:
	var hidden: bool = modes.flag("hidden") == 1
	actor.set_sneaking(modes.sneak_state() == "on")
	actor.set_hiding(hidden)
	actor.set_veiled(hidden)

func on_stealth(phase: String, who: String, _detail: String) -> void:
	if CombatFeed.is_you(who) or dir.occupants == null:
		return
	var view: EntityView = _stealthy(phase, who)
	if view == null or view == dir.actor:
		return
	_show_sneaking(view, phase != "hide-leave")
	if phase != "hide-leave":
		_sneaks[view.get_instance_id()] = _now() + SNEAK_OFF_SECONDS

func _stealthy(phase: String, who: String) -> EntityView:
	var leaving: EntityView = dir.occupants.leaving_figure(who) if phase == "sneak-move" else null
	if leaving != null:
		return leaving
	if phase == "sneak-arrive":
		var ids: Array[int] = dir.ids_named(who)
		if not ids.is_empty():
			return dir.occupants.view_of(ids[-1])
	return dir.figure(who)

static func _show_sneaking(view: EntityView, on: bool) -> void:
	view.set_sneaking(on)
	view.set_veiled(on)

func step(now: float) -> void:
	for key: int in _acts.keys():
		var act: Act = _acts[key]
		if not is_instance_valid(act.view):
			_let_go(act)
			_acts.erase(key)
			continue
		if now >= act.next_fx:
			_draw_fx(act)
		if now >= act.until:
			_release(act)
	for key: int in _afoot.keys():
		if instance_from_id(key) == null:
			_let_go_of(_afoot[key])
			_afoot.erase(key)
	for key: int in _falls.keys():
		if now > _falls[key] + LATE_SECONDS:
			_falls.erase(key)
	for key: int in _sneaks.keys():
		var walker: EntityView = instance_from_id(key) as EntityView
		if walker == null:
			_sneaks.erase(key)
		elif now >= _sneaks[key] and not walker.moving():
			_sneaks.erase(key)
			_show_sneaking(walker, false)

func _release(act: Act) -> void:
	var view: EntityView = act.view
	if act.away and view.is_inside_tree() and view.is_down() and not view.dead:
		act.next_fx = INF
		act.until = _now()
		_let_go(act)
		view.set_stalking(false)
		view.set_held_pose("")
		return
	_erase(act)
	if _afoot.has(view.get_instance_id()):
		_return_to_steed(view)
	elif act.away and view.is_inside_tree() and not view.dead and dir.occupants != null and dir.occupants.is_inside_tree():
		if view == dir.actor:
			_returning = act
			var facing: Vector3 = act.facing
			travel(view, PackedVector3Array([act.home]), APPROACH_SECONDS, func() -> Vector3: return facing, false)
		else:
			var id: int = dir.occupants.id_of(view)
			if id >= 0:
				dir.occupants.walk_to(view, dir.occupants.stand_point(id, dir.occupants.mob_of(id)))
	_let_go(act)

func _erase(act: Act) -> void:
	_acts.erase(act.view.get_instance_id())
	act.view.set_stalking(false)
	act.view.set_held_pose("")

func _drop(act: Act) -> void:
	_erase(act)
	_let_go(act)

func end(view: EntityView) -> void:
	var act: Act = act_of(view)
	if act != null:
		_drop(act)
	if view != null and is_instance_valid(view):
		_remount(view)

func give_way(view: EntityView) -> void:
	var act: Act = act_of(view)
	if act != null and not act.thrusting:
		_release(act)

func left_room() -> void:
	_returning = null
	end(dir.actor)

func forget() -> void:
	for act: Act in _acts.values():
		_let_go(act)
		if is_instance_valid(act.view):
			act.view.set_stalking(false)
			act.view.set_held_pose("")
	for key: int in _afoot.keys():
		var rider: EntityView = instance_from_id(key) as EntityView
		if rider != null:
			_remount(rider)
	_afoot.clear()
	_returning = null
	_acts.clear()
	_falls.clear()
	for key: int in _sneaks:
		var walker: EntityView = instance_from_id(key) as EntityView
		if walker != null:
			_show_sneaking(walker, false)
	_sneaks.clear()
