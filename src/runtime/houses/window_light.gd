class_name WindowLight
extends RefCounted
const LapSpy_window_light = preload("res://tools/lap_spy.gd")

enum Use { HOME, SHOP, WATCH, INN }
enum Floor { GROUND, UPPER, GABLE }

const STEPS: Dictionary[Use, Array] = {
	Use.INN: [Vector2(0.95, 1.0), Vector2(0.55, 0.6), Vector2(0.2, 0.4)],
	Use.WATCH: [Vector2(0.8, 0.9), Vector2(0.5, 0.6), Vector2(0.2, 0.4)],
	Use.SHOP: [Vector2(0.75, 0.9), Vector2(0.4, 0.55), Vector2(0.15, 0.4)],
	Use.HOME: [Vector2(0.65, 0.8), Vector2(0.3, 0.5), Vector2(0.12, 0.35)],
}
const RANKED: Array[Use] = [Use.INN, Use.WATCH, Use.SHOP]
const SERVICES: Dictionary[Use, Array] = {
	Use.INN: ["inn"],
	Use.WATCH: [],
	Use.SHOP: ["shop", "food shop", "armour shop", "weapon shop", "pet shop", "post", "guild", "scout guild", "mage guild", "cleric guild", "warrior guild", "ranger guild"],
}
const WORDS: Dictionary[Use, Array] = {
	Use.INN: ["inn", "tavern", "taphouse", "alehouse", "pub"],
	Use.WATCH: ["guard", "guards", "guardhouse", "barracks", "gatehouse", "watchtower"],
	Use.SHOP: ["shop", "store", "workshop", "forge", "smithy", "bakery", "market"],
}
const TOGETHER: float = 0.75
const INWARD: float = 2.0
const PLACES: float = 10.0
const MODEL_UPPER: float = 2.0
const MODEL_GABLE: float = 5.0
const AWAKE: Array[Use] = [Use.INN, Use.WATCH]
const NOON: float = 12.0
const BEDTIME: float = 21.0
const AFTER_DUSK: float = 2.0
const TO_BED := Vector2(0.1, 3.0)
const UP_LATE := Vector2(4.0, 7.0)
const LATE_SHARE: float = 0.15
const NIGHT_WINDOW_SHARE: float = 0.2
const NIGHT_WINDOW: float = 0.35
const HOUR_UNKNOWN: float = -1.0
const ROW: int = 16
const LIT: int = 12
const WARM: int = 13
const REST: int = 15


static func use_of(catalogue: MapCatalogue, rooms: Array) -> Use:
	LapSpy_window_light.lap("window_light:46")
	var services := PackedStringArray()
	LapSpy_window_light.lap("window_light:47")
	var names := PackedStringArray()
	LapSpy_window_light.lap("window_light:48")
	if catalogue != null:
		LapSpy_window_light.lap("window_light:49")
		for room: String in rooms:
			LapSpy_window_light.lap("window_light:50")
			if catalogue.room_table.has(room):
				LapSpy_window_light.lap("window_light:51")
				services.append_array(BakedRooms.ids(catalogue, room, "services"))
				LapSpy_window_light.lap("window_light:52")
				names.append(RoomWords.name_of(catalogue, room))
	LapSpy_window_light.lap("window_light:53")
	return use_told(services, " ".join(names))


static func words_of(names: String) -> PackedStringArray:
	LapSpy_window_light.lap("window_light:57")
	var letters := ""
	LapSpy_window_light.lap("window_light:58")
	for mark: String in names.to_lower():
		LapSpy_window_light.lap("window_light:59")
		letters += mark if mark >= "a" and mark <= "z" else " "
	LapSpy_window_light.lap("window_light:60")
	return letters.split(" ", false)


static func use_told(services: PackedStringArray, names: String) -> Use:
	LapSpy_window_light.lap("window_light:64")
	var said := words_of(names)
	LapSpy_window_light.lap("window_light:65")
	for use: Use in RANKED:
		LapSpy_window_light.lap("window_light:66")
		for service: String in SERVICES[use]:
			LapSpy_window_light.lap("window_light:67")
			if services.has(service):
				LapSpy_window_light.lap("window_light:68")
				return use
		LapSpy_window_light.lap("window_light:69")
		for word: String in WORDS[use]:
			LapSpy_window_light.lap("window_light:70")
			if said.has(word):
				LapSpy_window_light.lap("window_light:71")
				return use
	LapSpy_window_light.lap("window_light:72")
	return Use.HOME


static func step_of(use: Use, storey: Floor) -> Vector2:
	LapSpy_window_light.lap("window_light:76")
	var row: Array = STEPS[use]
	LapSpy_window_light.lap("window_light:77")
	return row[storey]


static func floor_of(key: String) -> Floor:
	LapSpy_window_light.lap("window_light:81")
	var head := key.get_slice("/", 0)
	LapSpy_window_light.lap("window_light:82")
	if head == "roof":
		LapSpy_window_light.lap("window_light:83")
		return Floor.GABLE
	LapSpy_window_light.lap("window_light:84")
	return Floor.UPPER if head.begins_with("s") and head.substr(1).is_valid_int() else Floor.GROUND


static func model_floor(above_lowest: float) -> Floor:
	LapSpy_window_light.lap("window_light:88")
	if above_lowest > MODEL_GABLE:
		LapSpy_window_light.lap("window_light:89")
		return Floor.GABLE
	LapSpy_window_light.lap("window_light:90")
	return Floor.UPPER if above_lowest > MODEL_UPPER else Floor.GROUND


static func house_name(crown: Dictionary, fallback: String) -> String:
	LapSpy_window_light.lap("window_light:94")
	var rooms := TypedRead.arr(crown, "rooms")
	LapSpy_window_light.lap("window_light:95")
	return fallback if rooms.is_empty() else str(rooms[0])


static func kit_pane(house: String, use: Use, row: Dictionary, glass_rooms: Dictionary[String, String]) -> Color:
	LapSpy_window_light.lap("window_light:99")
	var window := window_of(row)
	LapSpy_window_light.lap("window_light:100")
	var room: String = glass_rooms.get(window, room_behind(row))
	LapSpy_window_light.lap("window_light:101")
	return pane(house, use, floor_of(TypedRead.text(row, "key")), room, window)


static func rooms_of(crown: Dictionary) -> Dictionary[String, String]:
	LapSpy_window_light.lap("window_light:105")
	var rooms: Dictionary[String, String] = {}
	LapSpy_window_light.lap("window_light:106")
	for row: Dictionary in TypedRead.arr(crown, "placements"):
		LapSpy_window_light.lap("window_light:107")
		if HouseKitParts.is_pane(row):
			LapSpy_window_light.lap("window_light:108")
			rooms.get_or_add(window_of(row), room_behind(row))
	LapSpy_window_light.lap("window_light:109")
	return rooms


static func window_of(row: Dictionary) -> String:
	LapSpy_window_light.lap("window_light:113")
	var at := HouseKitParts.point(row, "origin")
	LapSpy_window_light.lap("window_light:114")
	var yaw := TypedRead.num(row, "yaw")
	LapSpy_window_light.lap("window_light:115")
	var along := at.dot(Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(yaw)))
	LapSpy_window_light.lap("window_light:116")
	return "%s|%d|%d|%d" % [TypedRead.text(row, "key").get_base_dir(), posmod(roundi(yaw), 360), roundi(along * PLACES), roundi(at.y * PLACES)]


static func room_behind(row: Dictionary) -> String:
	LapSpy_window_light.lap("window_light:120")
	var at := HouseKitParts.point(row, "origin")
	LapSpy_window_light.lap("window_light:121")
	var within := (at - Vector3.BACK.rotated(Vector3.UP, deg_to_rad(TypedRead.num(row, "yaw"))) * INWARD) / Grid.SIZE
	LapSpy_window_light.lap("window_light:122")
	return "%s|%d|%d" % [TypedRead.text(row, "key").get_slice("/", 0), roundi(within.x), roundi(within.z)]


static func pane(house: String, use: Use, storey: Floor, room: String, window: String) -> Color:
	LapSpy_window_light.lap("window_light:126")
	var own := _draws("%s|%s|%s|window" % [house, room, window])
	LapSpy_window_light.lap("window_light:127")
	var shared := _draws("%s|%s|room" % [house, room])
	LapSpy_window_light.lap("window_light:128")
	var agrees := own.randf() < TOGETHER
	LapSpy_window_light.lap("window_light:129")
	var alone := own.randf()
	LapSpy_window_light.lap("window_light:130")
	var step := step_of(use, storey)
	LapSpy_window_light.lap("window_light:131")
	var lit := (shared.randf() if agrees else alone) < step.x
	LapSpy_window_light.lap("window_light:132")
	return Color(step.y if lit else 0.0, own.randf(), 0.0, rest_of(house, use))


static func rest_of(house: String, use: Use) -> float:
	LapSpy_window_light.lap("window_light:136")
	if use in AWAKE:
		LapSpy_window_light.lap("window_light:137")
		return 0.0
	LapSpy_window_light.lap("window_light:138")
	var draws := _draws(house + "|night")
	LapSpy_window_light.lap("window_light:139")
	var kind := draws.randf()
	LapSpy_window_light.lap("window_light:140")
	if kind < LATE_SHARE:
		LapSpy_window_light.lap("window_light:141")
		return draws.randf_range(UP_LATE.x, UP_LATE.y)
	LapSpy_window_light.lap("window_light:142")
	var rest := draws.randf_range(TO_BED.x, TO_BED.y)
	LapSpy_window_light.lap("window_light:143")
	return -rest if kind < LATE_SHARE + NIGHT_WINDOW_SHARE else rest


static func asleep(rest: float, hour: float, dawn: float, dusk: float) -> bool:
	LapSpy_window_light.lap("window_light:147")
	if is_zero_approx(rest) or hour < 0.0:
		LapSpy_window_light.lap("window_light:148")
		return false
	LapSpy_window_light.lap("window_light:149")
	var since := fposmod(hour - NOON, 24.0)
	LapSpy_window_light.lap("window_light:150")
	var to_bed := maxf(BEDTIME, dusk + AFTER_DUSK) - NOON + absf(rest)
	LapSpy_window_light.lap("window_light:151")
	var day := NOON + dawn + 1.0 + fposmod(absf(rest) * 8.0, 1.0)
	LapSpy_window_light.lap("window_light:152")
	return since >= to_bed and since < day


static func lay(batch: MultiMesh, poses: Array[Transform3D], lights: Array[Color]) -> PackedFloat32Array:
	LapSpy_window_light.lap("window_light:156")
	var rows := PackedFloat32Array()
	LapSpy_window_light.lap("window_light:157")
	for i: int in poses.size():
		LapSpy_window_light.lap("window_light:158")
		var at := poses[i].origin
		LapSpy_window_light.lap("window_light:159")
		var b := poses[i].basis
		LapSpy_window_light.lap("window_light:160")
		var seen := lights[i]
		LapSpy_window_light.lap("window_light:161")
		rows.append_array(PackedFloat32Array([
			b.x.x, b.y.x, b.z.x, at.x,
			b.x.y, b.y.y, b.z.y, at.y,
			b.x.z, b.y.z, b.z.z, at.z,
			seen.r, seen.g, seen.b, seen.a]))
	LapSpy_window_light.lap("window_light:166")
	batch.instance_count = poses.size()
	LapSpy_window_light.lap("window_light:167")
	batch.buffer = rows
	LapSpy_window_light.lap("window_light:168")
	return rows


static func follow_night(view: MultiMeshInstance3D, rows: PackedFloat32Array) -> void:
	LapSpy_window_light.lap("window_light:172")
	BatchPoses.hold_rows(view, rows, ROW)
	LapSpy_window_light.lap("window_light:173")
	var glass := Glass.new(view, rows)
	LapSpy_window_light.lap("window_light:174")
	if glass.houses.is_empty():
		LapSpy_window_light.lap("window_light:175")
		glass.free()
		LapSpy_window_light.lap("window_light:176")
		return
	LapSpy_window_light.lap("window_light:177")
	view.add_child(glass)


static func _draws(name: String) -> RandomNumberGenerator:
	LapSpy_window_light.lap("window_light:181")
	var rng := RandomNumberGenerator.new()
	LapSpy_window_light.lap("window_light:182")
	rng.seed = name.hash()
	LapSpy_window_light.lap("window_light:183")
	return rng


class Glass:
	extends Node

	const GROUP: StringName = &"window_glass"

	var panes: MultiMeshInstance3D
	var evening: PackedFloat32Array
	var houses: Dictionary[float, PackedInt32Array] = {}
	var sleeping: Dictionary[float, bool] = {}

	func _init(drawn: MultiMeshInstance3D, laid: PackedFloat32Array) -> void:
		name = "WindowNight"
		panes = drawn
		evening = laid
		for at: int in range(0, laid.size(), ROW):
			var rest := laid[at + REST]
			if laid[at + LIT] > 0.0 and not is_zero_approx(rest):
				var had: PackedInt32Array = houses.get(rest, PackedInt32Array())
				had.append(at)
				houses[rest] = had

	func _enter_tree() -> void:
		add_to_group(GROUP)
		var night := get_tree().get_first_node_in_group(Night.GROUP) as Night
		if night != null:
			show_hour(night.hour, night.clock.dawn_hour, night.clock.dusk_hour)

	func show_hour(hour: float, dawn: float, dusk: float) -> bool:
		var turned: Array[float] = []
		for rest: float in houses:
			var dark := WindowLight.asleep(rest, hour, dawn, dusk)
			var was: bool = sleeping.get(rest, false)
			if dark != was:
				sleeping[rest] = dark
				turned.append(rest)
		if turned.is_empty():
			return false
		var rows := BatchPoses.rows_of(panes).duplicate()
		for rest: float in turned:
			_turn(rows, rest, sleeping[rest])
		BatchPoses.draw_rows(panes, rows)
		return true

	func _turn(rows: PackedFloat32Array, rest: float, dark: bool) -> void:
		var kept := _night_window(rest) if dark and rest < 0.0 else Vector2(-1.0, -1.0)
		for at: int in houses[rest]:
			var light := evening[at + LIT]
			if dark:
				light = minf(light, NIGHT_WINDOW) if kept == Vector2(light, evening[at + WARM]) else 0.0
			rows[at + LIT] = light

	func _night_window(rest: float) -> Vector2:
		var found := Vector2(INF, INF)
		for at: int in houses[rest]:
			var window := Vector2(evening[at + LIT], evening[at + WARM])
			if window < found:
				found = window
		return found


class Night:
	extends Node

	const GROUP: StringName = &"window_night"
	const LOOK_SECONDS: float = 1.0

	var clock: WorldClock
	var hour: float = HOUR_UNKNOWN
	var _timer := Timer.new()

	func _init(world_clock: WorldClock) -> void:
		name = "WindowNight"
		clock = world_clock
		add_to_group(GROUP)
		_timer.wait_time = LOOK_SECONDS
		_timer.autostart = true
		_timer.timeout.connect(look)
		add_child(_timer)
		clock.changed.connect(look)
		hour = clock.hour if clock.known() else HOUR_UNKNOWN

	func _ready() -> void:
		look()

	func look() -> void:
		hour = clock.hour if clock.known() else HOUR_UNKNOWN
		if not is_inside_tree():
			return
		for node: Node in get_tree().get_nodes_in_group(Glass.GROUP):
			(node as Glass).show_hour(hour, clock.dawn_hour, clock.dusk_hour)
