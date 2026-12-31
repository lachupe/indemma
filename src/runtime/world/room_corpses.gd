class_name RoomCorpses
extends RefCounted

signal changed(corpse: Corpse)
signal left(corpse: Corpse, line: String)

const ROOMS_KEPT: int = 8
const REST_FRAMES: int = 3
const OF: String = "corpse of "
const LINE: String = "The corpse of %s is lying here."
const ARTICLES: PackedStringArray = ["A ", "An ", "The "]
const AFTER_NAME: PackedStringArray = [" is ", " lies ", " lays ", " hangs ", " has been "]
const GUESSED_WIDTH: float = 0.4
const LABEL_COLOUR := Color(0.76, 0.73, 0.65)
const WORD_LETTERS: String = "abcdefghijklmnopqrstuvwxyz0123456789'"

class Corpse extends RefCounted:
	var name: String = ""
	var title: String = ""
	var mob: Dictionary = {}
	var look: Dictionary = {}
	var place := Vector3.INF
	var yaw: float = 0.0
	var side: float = 0.0
	var scale: float = 1.0
	var view: EntityView = null
	var box := AABB()
	var fell_at: int = -1
	var laid_at: int = -1
	var row: Dictionary = {}
	var listed: bool = false
	var going: bool = false
	var settled: int = 0

	func body() -> EntityView:
		return view if is_instance_valid(view) and not view.is_queued_for_deletion() else null

var occ: RoomOccupants
var here: Array[Corpse] = []
var room: String = ""
var _left: Dictionary[String, Array] = {}
var _awake: Array[Corpse] = []
var _resting: Array[Corpse] = []
var _seen: Array = []
var _kept_off: Array[Vector3] = []
var _entered: bool = false

func _init(people: RoomOccupants) -> void:
	occ = people

func enter(next: String) -> bool:
	if next.is_empty() or next == room:
		return false
	put_away()
	leave_unlisted()
	if not room.is_empty() and not here.is_empty():
		_left[room] = here.duplicate()
		while _left.size() > ROOMS_KEPT:
			_left.erase(_left.keys()[0])
	here.assign(_left.get(next, []))
	_left.erase(next)
	room = next
	_kept_off.clear()
	_entered = true
	return true

func forget() -> void:
	put_away()
	leave_unlisted()
	here.clear()
	_left.clear()

func fell(view: EntityView, mob: Dictionary) -> void:
	if not is_instance_valid(view):
		return
	var corpse: Corpse = of_view(view)
	if corpse == null:
		corpse = Corpse.new()
		corpse.view = view
		corpse.fell_at = Time.get_ticks_msec()
		here.append(corpse)
		_awake.append(corpse)
	_note(corpse, view, mob)
	show_as_thing(view, corpse.title)
	changed.emit(corpse)

func leaves(view: EntityView, name: String) -> void:
	var corpse: Corpse = of_view(view)
	if corpse != null and not corpse.listed:
		left.emit(corpse, line_for(name))

func enlist(corpse: Corpse, row: Dictionary) -> void:
	corpse.row = row
	corpse.listed = true
	corpse.going = false

func take_stand_in(corpse: Corpse) -> bool:
	if corpse.body() == null or not corpse.view.has_meta(RoomOccupantsDeparture.LEFT_AT):
		return false
	var left_at: int = corpse.view.get_meta(RoomOccupantsDeparture.LEFT_AT)
	for other: Corpse in here:
		if other.listed and other.fell_at < 0 and other.laid_at >= left_at and (other.name == corpse.name or alike(corpse.name, other.name, "")):
			enlist(corpse, other.row)
			here.erase(other)
			var body: EntityView = other.body()
			wake(other)
			_awake.erase(other)
			other.view = null
			if body != null:
				body.retire()
			return true
	return false

func player_fell(view: EntityView, name: String) -> void:
	var corpse := Corpse.new()
	corpse.fell_at = Time.get_ticks_msec()
	_note(corpse, view, {"name": name, "type": "player"})
	here.append(corpse)

func _note(corpse: Corpse, view: EntityView, mob: Dictionary) -> void:
	if corpse.mob.is_empty() or not RoomChars.identity(mob).is_empty():
		corpse.mob = mob.duplicate(true)
		corpse.name = RoomOccupants.who(mob)
		corpse.title = RoomChars.plate_title(mob)
	corpse.look = view.look
	corpse.side = view.fader.side
	corpse.scale = view.scale.x
	_stand(corpse, view)

func _stand(corpse: Corpse, view: EntityView) -> void:
	corpse.place = occ.world_of(view.position)
	corpse.yaw = view.rotation.y

func of_view(view: EntityView) -> Corpse:
	for corpse: Corpse in here:
		if corpse.view == view:
			return corpse
	return null

func release(view: EntityView) -> void:
	var corpse: Corpse = of_view(view)
	if corpse != null:
		wake(corpse)
		corpse.view = null
		_awake.erase(corpse)
		if not corpse.listed:
			here.erase(corpse)
		view.plate.tell(true)
		changed.emit(corpse)

func listed(objects: Array[Dictionary], displayed: bool) -> Dictionary[int, Corpse]:
	var spare: Array[Corpse] = here.filter(func(corpse: Corpse) -> bool: return corpse.listed)
	spare.sort_custom(func(one: Corpse, other: Corpse) -> bool: return row_place(one) < row_place(other))
	var unlisted: Array[Corpse] = here.filter(func(corpse: Corpse) -> bool: return not corpse.listed)
	unlisted.reverse()
	spare.append_array(unlisted)
	var found: Dictionary[int, Corpse] = {}
	for object: Dictionary in objects:
		for corpse: Corpse in spare:
			if corpse.listed and is_same(corpse.row, object):
				found[TypedRead.int_of(object, "index", -1)] = corpse
				spare.erase(corpse)
				break
	for exact: bool in [true, false]:
		for object: Dictionary in objects:
			var index: int = TypedRead.int_of(object, "index", -1)
			if found.has(index):
				continue
			var named: String = RoomOccupants.match_name(name_in(object))
			for corpse: Corpse in spare:
				if (corpse.name == named if exact else alike(corpse.name, named, TypedRead.text(object, "line"))):
					found[index] = corpse
					corpse.row = object
					spare.erase(corpse)
					break
	for corpse: Corpse in found.values():
		enlist(corpse, corpse.row)
		if corpse.body() != null:
			_stand(corpse, corpse.view)
	for corpse: Corpse in spare:
		if corpse.listed or displayed:
			_let_go(corpse)
	return found

func _let_go(corpse: Corpse) -> void:
	var wait: float = RoomOccupants.DEAD_LINGER_SECONDS - (Time.get_ticks_msec() - corpse.fell_at) / 1000.0
	if corpse.fell_at < 0 or corpse.body() == null or wait <= 0.0:
		remove(corpse)
		return
	corpse.listed = false
	corpse.going = true
	Later.after(occ, wait, func() -> void:
		if corpse.going and corpse in here:
			remove(corpse))

func remove(corpse: Corpse) -> void:
	here.erase(corpse)
	_drop_body(corpse)
	occ.relayout(true)
	changed.emit(corpse)

func from_listing(object: Dictionary) -> Corpse:
	var corpse := Corpse.new()
	corpse.mob = mob_in(object)
	corpse.name = RoomOccupants.who(corpse.mob)
	corpse.title = RoomChars.plate_title(corpse.mob)
	corpse.scale = occ.figure_scale()
	corpse.laid_at = Time.get_ticks_msec()
	enlist(corpse, object)
	here.append(corpse)
	return corpse

static func row_place(corpse: Corpse) -> int:
	return TypedRead.int_of(corpse.row, "index", -1)

static func line_for(name: String) -> String:
	var bare: String = name.strip_edges().trim_prefix("*").trim_suffix("*").strip_edges()
	for article: String in ARTICLES:
		if bare.begins_with(article):
			bare = bare.left(1).to_lower() + bare.substr(1)
	return LINE % bare

func lay(corpse: Corpse, place: Vector3, yaw: float) -> void:
	corpse.place = place
	corpse.yaw = yaw

func figure(corpse: Corpse) -> EntityView:
	if corpse.body() != null or (corpse.look.is_empty() and nameless(corpse.mob)):
		return corpse.body()
	var view := EntityView.new()
	view.rigs = occ.rigs
	if corpse.side == 0.0:
		corpse.side = view.fader.side
	view.fader.side = corpse.side
	view.plate.set_title(corpse.title)
	view.set_pose("dead")
	view.rotation.y = corpse.yaw
	view.scale = Vector3.ONE * corpse.scale
	occ.add_child(view)
	corpse.view = view
	corpse.settled = 0
	_awake.append(corpse)
	occ.await_body(view, corpse.mob, corpse.look)
	return view

func nameless(mob: Dictionary) -> bool:
	var identity: String = RoomChars.identity(mob)
	return identity.is_empty() or occ.catalogue.is_unseen(identity)

func laid() -> void:
	var points: Array[Vector3] = occ.corpse_points()
	if points != _kept_off:
		_kept_off = points
		occ.make_room(_entered)
	_entered = false

func points() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for corpse: Corpse in here:
		if corpse.body() != null:
			result.append(corpse.view.position)
		elif corpse.listed and corpse.place.is_finite():
			result.append(occ.to_local(corpse.place) if occ.is_inside_tree() else corpse.place)
	return result

func place_of(words: String) -> Vector3:
	var said: Dictionary = {"line": words}
	var named: String = RoomOccupants.match_name(name_in(said))
	for exact: bool in [true, false]:
		for corpse: Corpse in here:
			if corpse.place.is_finite() and not corpse.name.is_empty() \
					and (corpse.name == named if exact else alike(corpse.name, named, words)):
				return corpse.place
	return Vector3.INF

func put_away() -> void:
	for corpse: Corpse in here:
		if corpse.listed:
			corpse.listed = false
			_drop_body(corpse)

func leave_unlisted() -> void:
	for corpse: Corpse in here:
		if not corpse.listed:
			_drop_body(corpse)

func _drop_body(corpse: Corpse) -> void:
	var view: EntityView = corpse.body()
	wake(corpse)
	corpse.view = null
	_awake.erase(corpse)
	if view == null:
		return
	if occ.id_of(view) < 0:
		RoomOccupantsDeparture.fade_away(view, RoomOccupants.UNSEEN_FADE_SECONDS)
	else:
		view.plate.tell(true)

func body_came(view: EntityView) -> void:
	var corpse: Corpse = of_view(view)
	if corpse == null:
		return
	corpse.look = view.look
	corpse.settled = 0
	changed.emit(corpse)

func redress(wanted: Callable) -> void:
	var all: Array[Corpse] = here.duplicate()
	for kept: Array in _left.values():
		all.append_array(kept)
	for corpse: Corpse in all:
		if not wanted.call(corpse.mob):
			continue
		corpse.look = {}
		corpse.box = AABB()
		var view: EntityView = corpse.body()
		if view == null or occ.id_of(view) >= 0:
			continue
		wake(corpse)
		RoomOccupantsBodies.redraw(occ, view, corpse.mob)
		if not corpse in _awake:
			_awake.append(corpse)
		body_came(view)

func tick() -> void:
	hold_resting()
	for at: int in range(_awake.size() - 1, -1, -1):
		var corpse: Corpse = _awake[at]
		var view: EntityView = corpse.body()
		if view == null:
			_awake.remove_at(at)
			continue
		if view.plate.get_parent() == null or not view.dead or view.fader.busy() \
				or not view.actions.acting.is_empty() or occ.id_of(view) >= 0:
			corpse.settled = 0
			continue
		corpse.settled += 1
		if corpse.settled == 1 and not view.fader.toppled() and is_instance_valid(view.skeleton):
			view.skeleton.skeleton_updated.connect(_measure.bind(corpse), CONNECT_ONE_SHOT)
		if corpse.settled > REST_FRAMES and (corpse.fell_at < 0 \
				or Time.get_ticks_msec() - corpse.fell_at > int(RoomOccupants.DEAD_LINGER_SECONDS * 1000.0)):
			_awake.remove_at(at)
			_rest(corpse)

func hold_resting() -> void:
	if _resting.is_empty() or not occ.is_inside_tree():
		return
	var camera: Camera3D = occ.get_viewport().get_camera_3d()
	var seen: Array = [LabelKinds.live.held_at] + LabelKinds.view_of(camera)
	if seen == _seen:
		return
	_seen = seen
	for corpse: Corpse in _resting:
		if corpse.body() == null:
			continue
		var held: float = ReadableSize.factor(camera, corpse.view.global_position)
		if not is_equal_approx(corpse.view.sizing.held, held):
			corpse.view.sizing.to(held)

func _measure(corpse: Corpse) -> void:
	if corpse.body() != null:
		corpse.box = corpse.view.fader.lying_box()
		changed.emit(corpse)

func _rest(corpse: Corpse) -> void:
	if not corpse.box.has_volume():
		_measure(corpse)
	corpse.view.plate.process_mode = Node.PROCESS_MODE_PAUSABLE
	corpse.view.process_mode = Node.PROCESS_MODE_DISABLED
	_resting.append(corpse)
	_seen.clear()
	changed.emit(corpse)

func wake(corpse: Corpse) -> void:
	_resting.erase(corpse)
	if corpse.body() != null:
		corpse.view.process_mode = Node.PROCESS_MODE_INHERIT
		corpse.view.plate.process_mode = Node.PROCESS_MODE_INHERIT

static func box_of(corpse: Corpse) -> AABB:
	if corpse.box.has_volume():
		return corpse.box
	var tall: float = corpse.view.figure_height()
	return AABB(Vector3(-tall * 0.5, 0.0, -tall * 0.5), Vector3(tall, corpse.view.body_width() * GUESSED_WIDTH, tall))

static func name_plate(plate: Nameplate, title: String) -> void:
	plate.tell(false)
	plate.wrap_names(LabelKinds.THINGS)
	plate.set_colour(LABEL_COLOUR)
	plate.set_title("corpse of %s" % title)

static func words_over(node: Node3D, title: String) -> Nameplate:
	var plate := Nameplate.new()
	node.add_child(plate)
	name_plate(plate, title)
	return plate

static func show_as_thing(view: EntityView, title: String) -> void:
	view.marks.set_bond(EntityView.Bond.NONE)
	view.marks.set_peril(false)
	view.marks.set_targeted(false)
	view.marks.set_chosen(false)
	view.plate.set_marked(false)
	name_plate(view.plate, title)

static func name_in(object: Dictionary) -> String:
	for field: String in ["name", "line"]:
		var said: String = TypedRead.text(object, field)
		var at: int = said.to_lower().find(OF)
		if at < 0:
			continue
		var named: String = said.substr(at + OF.length())
		var ends: int = named.length()
		for word: String in AFTER_NAME:
			var cut: int = named.find(word)
			if cut >= 0:
				ends = mini(ends, cut)
		return named.left(ends).strip_edges().trim_suffix(".").strip_edges()
	return ""

func mob_in(object: Dictionary) -> Dictionary:
	var named: String = name_in(object)
	var mob: Dictionary = {"name": named}
	if named.is_empty() or RoomChars.is_player(mob):
		return mob
	var known: bool = occ.database != null and not occ.database.primary(MobDatabase.key_of(named)).is_empty()
	var first: String = named.left(1)
	var proper: bool = first != first.to_lower() and RoomChars.bare_name(mob) == named
	mob["type"] = "player" if proper and not known else RoomChars.TYPE_NPC
	return mob

static func alike(name: String, named: String, line: String) -> bool:
	if named.is_empty():
		return word_in(line.to_lower(), name)
	return word_in(name, named) or named.begins_with(name + " the ") and not name.is_empty()

static func word_in(line: String, name: String) -> bool:
	if name.is_empty() or line.is_empty():
		return false
	var at: int = line.find(name)
	while at >= 0:
		var past: int = at + name.length()
		if (at == 0 or not WORD_LETTERS.contains(line.substr(at - 1, 1))) \
				and (past >= line.length() or not WORD_LETTERS.contains(line.substr(past, 1))):
			return true
		at = line.find(name, at + 1)
	return false
