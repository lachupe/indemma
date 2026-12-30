class_name RoomSteps
extends RefCounted

const WAYS: Dictionary[String, Vector2] = {"#walk forward": Vector2(0.0, 1.0), "#walk back": Vector2(0.0, -1.0),
	"#walk left": Vector2(-1.0, 0.0), "#walk right": Vector2(1.0, 0.0)}
const LETTERS: Dictionary[Key, String] = {KEY_W: "#walk forward", KEY_S: "#walk back", KEY_A: "#walk left", KEY_D: "#walk right"}
const PACE: float = 0.7
const DOOR_REACH: float = 3.0
const CLOSER: float = 0.5
const TOWARDS: float = 0.75
const BODY_ROOM: float = 0.9
const LEDGE: float = 0.5
const LEDGE_SLOPE: float = 1.5
const LOOK_AHEAD: float = 0.5
const DECK_MARGIN: float = 0.4
const LONGEST_FRAME: float = 0.05
const SLIDES: Array[float] = [0.0, 20.0, -20.0, 40.0, -40.0, 60.0, -60.0, 80.0, -80.0]
const NO_WAY_OUT: Array[String] = ["FALL", "DAMAGE"]
const SIGN_LIFT: float = 1.6

var ports: Contexts
var walker: Walker
var navigator: Navigator
var presses: KeyPresses
var on: bool = false
var about: bool = false
var door: String = ""
var _held: Dictionary[HeldKeys.Hold, Vector2] = {}
var _room: String = ""
var _strayed: String = ""
var _walking: EntityView = null
var _doors: Dictionary[String, Vector3] = {}
var _first_off: Dictionary[String, float] = {}
var _sign: Node3D = null
var _amid_things: bool = false
var _pushed_way: String = ""
var _pushed_at: Vector3 = Vector3.ZERO
var _pushed_towards: Vector3 = Vector3.ZERO

func _init(explorer_ports: Contexts, key_presses: KeyPresses) -> void:
	ports = explorer_ports
	presses = key_presses

func set_on(value: bool) -> void:
	on = value
	if not on:
		stop()

func takes(key: InputEventKey, keyboard_owner: String) -> bool:
	if not on or not key.shift_pressed or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	var command: String = walk_on(key)
	if command.is_empty():
		return false
	var refused: String = "" if about else why_not()
	if not refused.is_empty():
		ports.ui.flash(refused)
		return true
	if presses.held.is_empty():
		presses.owner = keyboard_owner
	if not about:
		start()
	var hold: HeldKeys.Hold = presses.held.down(key, InputBindings.PLAY)
	_held[hold] = WAYS[command]
	hold.on_end(_let_go)
	return true

func walk_on(key: InputEventKey) -> String:
	var bindings: InputBindings = ports.ui.hud.bindings
	var plain: InputEventKey = key.duplicate()
	plain.shift_pressed = false
	for asked: InputEventKey in [key, plain]:
		var command: String = InputBindings.normal(bindings.command_for(InputBindings.PLAY, asked))
		if WAYS.has(command):
			return command
	return LETTERS.get(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode, "")

func why_not() -> String:
	var window: MapWindow = ports.map.window()
	if window == null or ports.map.catalogue() == null or ports.map.loading() or window.view_of(ports.body_view.body_room) == null:
		return "No walking yet: the room is still loading."
	if navigator.route.active():
		return "No walking about while you travel a route."
	if not place_known():
		return "No walking yet: your last step is not answered." if not navigator.moves.directions.is_empty() \
			else "No walking about: the game has not said which room you are in."
	if ports.body_view.peeking:
		return "No walking about while you look ahead as a ghost."
	if ports.body.actor.engaged:
		return "No walking about in a fight."
	return "" if fit_to_go() and ports.body.actor.visible else "Stand up to walk about."

func fit_to_go() -> bool:
	var actor: EntityView = ports.body.actor
	return place_known() and not ports.body_view.peeking and not actor.engaged and not actor.is_down() \
		and actor.target() in ["idle", "ride"]

func place_known() -> bool:
	if navigator.route.active():
		return false
	if navigator.free_travel():
		return true
	navigator.moves.forget_old(Time.get_ticks_msec())
	return ports.body_view.body_placed() and navigator.moves.directions.is_empty()

func start() -> void:
	about = true
	_room = ports.body_view.body_room
	_strayed = _room
	_walking = RoomOccupants.mover(ports.body.actor)
	_amid_things = not StandClear.is_free(StandClear.solids(ports.map.window().view_of(_room)), feet())
	_pushed_way = ""
	_doors = doors_to_leave_by(_room)
	_first_off.clear()
	for way: String in _doors:
		_first_off[way] = RoomOccupants.flat_distance(_doors[way], feet())
	ports.body.rig.resume_follow()
	var shift := InputEventKey.new()
	shift.keycode = KEY_SHIFT
	shift.pressed = true
	presses.held.down(shift, InputBindings.PLAY).on_end(_shift_up)

func _let_go(hold: HeldKeys.Hold) -> void:
	_held.erase(hold)

func _shift_up(hold: HeldKeys.Hold) -> void:
	if not about:
		return
	var way: String = door if not hold.cancelled and _room == ports.body_view.body_room and fit_to_go() else ""
	stop()
	if not way.is_empty():
		navigator.move_key(way, false)

func stop() -> void:
	stand_still()
	_walking = null
	about = false
	_held.clear()
	_doors.clear()
	point_out("")

func stand_still() -> void:
	if is_instance_valid(_walking) and _walking.strolling:
		_walking.stop_moving()

func frame(delta: float) -> void:
	if _strayed.is_empty():
		return
	if ports.body_view.body_room != _strayed:
		_strayed = ""
		stop()
		return
	if about and (not fit_to_go() or RoomOccupants.mover(ports.body.actor) != _walking):
		stop()
	if not about:
		if ports.body.actor.engaged:
			back_in_line()
		return
	var view: MapRoomView = ports.map.window().view_of(_room)
	if view == null:
		stop()
		return
	if _walking.moving() and not _walking.strolling:
		return
	if _amid_things and StandClear.is_free(StandClear.solids(view), feet()):
		_amid_things = false
	var wanted: Vector3 = heading()
	if wanted == Vector3.ZERO or not go(view, wanted, minf(delta, LONGEST_FRAME)):
		stand_still()
	if wanted != Vector3.ZERO:
		push(view, wanted)
	point_out(way_near())

func back_in_line() -> void:
	_strayed = ""
	var actor: EntityView = ports.body.actor
	var figure: EntityView = RoomOccupants.mover(actor)
	var at: Vector3 = RoomOccupants.parent_space(figure, ports.session.occupants.to_global(ports.session.occupants.viewer))
	if RoomOccupants.flat_distance(at, figure.position) > 0.1:
		actor.move_to(at, RoomOccupants.WALK_SECONDS)

func heading() -> Vector3:
	var pushed := Vector2.ZERO
	for hold: HeldKeys.Hold in _held:
		pushed += _held[hold]
	if pushed.is_zero_approx():
		return Vector3.ZERO
	var ahead: Vector3 = walker.crowd_look()
	return (ahead * pushed.y + Vector3(-ahead.z, 0.0, ahead.x) * pushed.x).normalized()

func go(view: MapRoomView, wanted: Vector3, delta: float) -> bool:
	var actor: EntityView = ports.body.actor
	var pace: float = _walking.natural_speed("walk") * PACE
	var from: Vector3 = feet()
	for turn: float in SLIDES:
		var way: Vector3 = wanted.rotated(Vector3.UP, deg_to_rad(turn))
		var length: float = pace * delta * cos(deg_to_rad(turn))
		var to: Vector3 = walker.on_drawn_ground(from + way * length, _room)
		if may_stand(view, from, to, length):
			actor.stroll(RoomOccupants.parent_space(_walking, to), pace, delta)
			return true
	return false

func may_stand(view: MapRoomView, from: Vector3, to: Vector3, length: float) -> bool:
	if absf(to.y - from.y) > LEDGE * view.scale.y + length * LEDGE_SLOPE:
		return false
	if not clear_of_people(from, to):
		return false
	if on_floor(view, to):
		return not steep_ahead(view, from, to)
	var stand: Vector3 = view.to_global(RoomArea.of(view).stand)
	return not on_floor(view, from) and RoomOccupants.flat_distance(to, stand) < RoomOccupants.flat_distance(from, stand)

func steep_ahead(view: MapRoomView, from: Vector3, to: Vector3) -> bool:
	var reach: float = LOOK_AHEAD * view.scale.y
	var flat: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	var ahead: Vector3 = walker.on_drawn_ground(from + flat * reach, _room)
	return on_floor(view, ahead) and absf(ahead.y - from.y) > LEDGE * view.scale.y + reach * LEDGE_SLOPE

func on_floor(view: MapRoomView, at: Vector3) -> bool:
	if walker.top_of(_room) != null:
		return walker.top_of(_room).holds(at)
	return in_room(view, view.to_local(at)) and (view.bridge or _amid_things or StandClear.is_free(StandClear.solids(view), at))

func push(view: MapRoomView, wanted: Vector3) -> void:
	var ahead: Vector3 = feet() + wanted * BODY_ROOM * PlayScale.figure(ports.map.window(), _room)
	var top := walker.top_of(_room)
	if top.holds(ahead) if top != null else in_room(view, view.to_local(ahead)):
		if wanted.dot(_pushed_towards) < 0.0:
			_pushed_way = ""
		return
	_pushed_at = feet()
	_pushed_towards = wanted
	_pushed_way = ""
	var middle: Vector3 = view.to_global(RoomArea.of(view).stand)
	var most: float = TOWARDS
	for way: String in Grid.SIDES:
		if not _doors.has(way):
			continue
		var out: Vector3 = _doors[way] - middle
		out.y = 0.0
		var towards: float = out.normalized().dot(wanted)
		if towards > most:
			most = towards
			_pushed_way = way

static func in_room(view: MapRoomView, local: Vector3) -> bool:
	var area: ActiveArea = RoomArea.of(view)
	var deck: Node3D = FigureFloor.deck_of(view) if area.zone.is_empty() else null
	if deck != null:
		return FigureFloor.on_deck(deck, view.to_global(local), DECK_MARGIN * view.global_basis.get_scale().x)
	var measured: ActiveArea = PeopleFloor.measured(view)
	if measured != null:
		return measured.in_zone(local)
	return area.on_area(local) or (area.zone.is_empty() and area.on_way(local))

func clear_of_people(from: Vector3, to: Vector3) -> bool:
	var occupants: RoomOccupants = ports.session.occupants
	if occupants == null:
		return true
	var own: EntityView = occupants.own_mount_view()
	for id: int in occupants.views:
		var other: EntityView = occupants.views[id]
		if other == own or other.is_down() or not other.is_inside_tree():
			continue
		var after: float = RoomOccupants.flat_distance(to, other.global_position)
		if after < BODY_ROOM * other.scale.x and after < RoomOccupants.flat_distance(from, other.global_position):
			return false
	return true

func feet() -> Vector3:
	return RoomOccupants.mover(ports.body.actor).global_position

func doors_to_leave_by(id: String) -> Dictionary[String, Vector3]:
	var found: Dictionary[String, Vector3] = {}
	var catalogue: MapCatalogue = ports.map.catalogue()
	var doors: Dictionary = walker.doors_of(id)
	for way: String in doors:
		if leads_on(catalogue, id, way):
			var at: Vector3 = doors[way]
			found[way] = at
	return found

static func leads_on(catalogue: MapCatalogue, id: String, way: String) -> bool:
	if catalogue.known_targets(id, way).is_empty():
		return false
	for flag: String in NO_WAY_OUT:
		if TypedRead.arr(catalogue.room_table.exit_of(id, way), "flags").has(flag):
			return false
	return not catalogue.room_table.leads(id, way).any(func(target: String) -> bool: return BakedRooms.deathtrap(catalogue, target))

func way_near() -> String:
	if not _pushed_way.is_empty() and RoomOccupants.flat_distance(feet(), _pushed_at) < CLOSER * PlayScale.figure(ports.map.window(), _room):
		return _pushed_way
	var best: String = ""
	var nearest: float = DOOR_REACH * PlayScale.figure(ports.map.window(), _room)
	for way: String in _doors:
		var off: float = RoomOccupants.flat_distance(_doors[way], feet())
		if off < nearest and off < _first_off[way] - CLOSER * PlayScale.figure(ports.map.window(), _room):
			best = way
			nearest = off
		elif off > _first_off[way]:
			_first_off[way] = off
	return best

func point_out(way: String) -> void:
	if way == door:
		return
	door = way
	if is_instance_valid(_sign):
		_sign.queue_free()
	_sign = null
	var view: MapRoomView = ports.map.window().view_of(_room) if not way.is_empty() else null
	if view == null:
		return
	_sign = Node3D.new()
	_sign.name = "RoomStepsSign"
	view.add_child(_sign)
	var label: SteadyLabel = RoomExits.marker_label(way, view.to_local(_doors[way]) + Vector3.UP * SIGN_LIFT, ThirdPersonKeys.LETTER_COLOR, _sign)
	label.target_pixels = ThirdPersonKeys.LETTER_PIXELS
	label.kind = LabelKinds.LETTERS
	label.draw_over()

static func spoken_with(element: Dictionary) -> String:
	var told: String = LastTeller.sent_from_speech(element)
	if told.is_empty():
		told = LastTeller.from_speech(element)
	if not told.is_empty() or str(CommsFeed.TAG_TO_CHANNEL.get(XmlStream.tag(element).to_lower(), "")) != "room":
		return told
	var line: String = AnsiText.plain(XmlStream.text(element))
	var opening: String = line.left(maxi(line.find("'"), 0)).to_lower() + " "
	var said: int = line.find(LastTeller.SPEECH_VERBS[0])
	if said <= 0 or line.begins_with("You ") or (opening.contains(" to ") and not opening.contains(" to you ")):
		return ""
	return line.left(said).strip_edges()

func heard(speaker: String) -> void:
	var occupants: RoomOccupants = ports.session.occupants
	if not on or speaker.is_empty() or occupants == null or _strayed.is_empty() or _strayed != ports.body_view.body_room:
		return
	var id: int = only_one_named(occupants, RoomOccupants.match_name(speaker))
	if id < 0 or occupants.in_fight(id):
		return
	var figure: EntityView = RoomOccupants.mover(occupants.views[id])
	if figure.moving() or figure.is_down() or figure == occupants.own_mount_view():
		return
	figure.face_towards(RoomOccupants.parent_space(figure, feet()) - figure.position)

static func only_one_named(occupants: RoomOccupants, wanted: String) -> int:
	var found: int = -1
	for id: int in occupants.views:
		if RoomOccupants.who(occupants.mob_of(id)) == wanted:
			if found >= 0:
				return -1
			found = id
	return found
