class_name WindowLight
extends RefCounted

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
const VIEW: String = "view"
const VIEWS: Dictionary[String, Shader] = {
	"archet": preload("res://src/runtime/houses/shaders/view_archet.gdshader"),
	"country": preload("res://src/runtime/houses/shaders/view_country.gdshader"),
	"crevice": preload("res://src/runtime/houses/shaders/view_crevice.gdshader"),
}
const HOUR_UNKNOWN: float = -1.0
const ROW: int = 16
const LIT: int = 12
const WARM: int = 13
const REST: int = 15


static func use_of(catalogue: MapCatalogue, rooms: Array) -> Use:
	var services := PackedStringArray()
	var names := PackedStringArray()
	if catalogue != null:
		for room: String in rooms:
			if catalogue.room_table.has(room):
				services.append_array(BakedRooms.ids(catalogue, room, "services"))
				names.append(RoomWords.name_of(catalogue, room))
	return use_told(services, " ".join(names))


static func words_of(names: String) -> PackedStringArray:
	var letters := ""
	for mark: String in names.to_lower():
		letters += mark if mark >= "a" and mark <= "z" else " "
	return letters.split(" ", false)


static func use_told(services: PackedStringArray, names: String) -> Use:
	var said := words_of(names)
	for use: Use in RANKED:
		for service: String in SERVICES[use]:
			if services.has(service):
				return use
		for word: String in WORDS[use]:
			if said.has(word):
				return use
	return Use.HOME


static func step_of(use: Use, storey: Floor) -> Vector2:
	var row: Array = STEPS[use]
	return row[storey]


static func floor_of(key: String) -> Floor:
	var head := key.get_slice("/", 0)
	if head == "roof":
		return Floor.GABLE
	return Floor.UPPER if head.begins_with("s") and head.substr(1).is_valid_int() else Floor.GROUND


static func model_floor(above_lowest: float) -> Floor:
	if above_lowest > MODEL_GABLE:
		return Floor.GABLE
	return Floor.UPPER if above_lowest > MODEL_UPPER else Floor.GROUND


static func house_name(crown: Dictionary, fallback: String) -> String:
	var rooms := TypedRead.arr(crown, "rooms")
	return fallback if rooms.is_empty() else str(rooms[0])


static func view_of(row: Dictionary) -> String:
	return TypedRead.text(row, VIEW)


static func view_place(row: Dictionary) -> Color:
	var right := Vector3.LEFT.rotated(Vector3.UP, deg_to_rad(TypedRead.num(row, "yaw")))
	var centre := HouseKitParts.point(row, "origin")
	return Color(centre.dot(right), centre.y, 1.0 if TypedRead.flag(row, "plains") else 0.0, 0.0)


static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for view: String in VIEWS:
		var pane := MeshInstance3D.new()
		pane.mesh = ShapeLibrary.make_quad(Vector2.ONE)
		pane.material_override = MaterialLibrary.shaded(VIEWS[view])
		drawn.append({"piece": pane})
	return drawn


static func kit_pane(house: String, use: Use, row: Dictionary, glass_rooms: Dictionary[String, String]) -> Color:
	var window := window_of(row)
	var room: String = glass_rooms.get(window, room_behind(row))
	return pane(house, use, floor_of(TypedRead.text(row, "key")), room, window)


static func rooms_of(crown: Dictionary) -> Dictionary[String, String]:
	var rooms: Dictionary[String, String] = {}
	for row: Dictionary in TypedRead.arr(crown, "placements"):
		if HouseKitParts.is_pane(row):
			rooms.get_or_add(window_of(row), room_behind(row))
	return rooms


static func window_of(row: Dictionary) -> String:
	var at := HouseKitParts.point(row, "origin")
	var yaw := TypedRead.num(row, "yaw")
	var along := at.dot(Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(yaw)))
	return "%s|%d|%d|%d" % [TypedRead.text(row, "key").get_base_dir(), posmod(roundi(yaw), 360), roundi(along * PLACES), roundi(at.y * PLACES)]


static func room_behind(row: Dictionary) -> String:
	var at := HouseKitParts.point(row, "origin")
	var within := (at - Vector3.BACK.rotated(Vector3.UP, deg_to_rad(TypedRead.num(row, "yaw"))) * INWARD) / Grid.SIZE
	return "%s|%d|%d" % [TypedRead.text(row, "key").get_slice("/", 0), roundi(within.x), roundi(within.z)]


static func pane(house: String, use: Use, storey: Floor, room: String, window: String) -> Color:
	var own := _draws("%s|%s|%s|window" % [house, room, window])
	var shared := _draws("%s|%s|room" % [house, room])
	var agrees := own.randf() < TOGETHER
	var alone := own.randf()
	var step := step_of(use, storey)
	var lit := (shared.randf() if agrees else alone) < step.x
	return Color(step.y if lit else 0.0, own.randf(), 0.0, rest_of(house, use))


static func rest_of(house: String, use: Use) -> float:
	if use in AWAKE:
		return 0.0
	var draws := _draws(house + "|night")
	var kind := draws.randf()
	if kind < LATE_SHARE:
		return draws.randf_range(UP_LATE.x, UP_LATE.y)
	var rest := draws.randf_range(TO_BED.x, TO_BED.y)
	return -rest if kind < LATE_SHARE + NIGHT_WINDOW_SHARE else rest


static func asleep(rest: float, hour: float, dawn: float, dusk: float) -> bool:
	if is_zero_approx(rest) or hour < 0.0:
		return false
	var since := fposmod(hour - NOON, 24.0)
	var to_bed := maxf(BEDTIME, dusk + AFTER_DUSK) - NOON + absf(rest)
	var day := NOON + dawn + 1.0 + fposmod(absf(rest) * 8.0, 1.0)
	return since >= to_bed and since < day


static func rows_of(poses: Array[Transform3D], lights: Array[Color]) -> PackedFloat32Array:
	var rows := PackedFloat32Array()
	for i: int in poses.size():
		var at := poses[i].origin
		var b := poses[i].basis
		var seen := lights[i]
		rows.append_array(PackedFloat32Array([
			b.x.x, b.y.x, b.z.x, at.x,
			b.x.y, b.y.y, b.z.y, at.y,
			b.x.z, b.y.z, b.z.z, at.z,
			seen.r, seen.g, seen.b, seen.a]))
	return rows


static func lay(batch: MultiMesh, poses: Array[Transform3D], lights: Array[Color]) -> PackedFloat32Array:
	var rows := rows_of(poses, lights)
	batch.instance_count = poses.size()
	batch.buffer = rows
	return rows


static func lights_on(rows: PackedFloat32Array, corners: int) -> PackedVector2Array:
	var lights := PackedVector2Array()
	var panes: int = floori(float(rows.size()) / ROW)
	for pane_at: int in panes:
		var light := Vector2(rows[pane_at * ROW + LIT], rows[pane_at * ROW + WARM])
		for corner: int in floori(float(corners) / panes):
			lights.append(light)
	return lights


static func relit(mesh: Mesh, rows: PackedFloat32Array) -> ArrayMesh:
	var arrays: Array = GpuReadback.arrays(mesh, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	arrays[Mesh.ARRAY_TEX_UV2] = lights_on(rows, points.size())
	var glass := ArrayMesh.new()
	GpuReadback.add_held(glass, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return glass


static func follow_night(view: MultiMeshInstance3D, rows: PackedFloat32Array) -> void:
	BatchPoses.hold_rows(view, rows, ROW)
	_watch(view, Glass.new(view, rows))


static func follow_night_on(piece: MeshInstance3D, rows: PackedFloat32Array) -> void:
	_watch(piece, PieceGlass.new(piece, rows))


static func _watch(view: GeometryInstance3D, glass: Glass) -> void:
	if glass.houses.is_empty():
		glass.free()
		return
	view.add_child(glass)


static func _draws(name: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = name.hash()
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
		var rows := _drawn()
		for rest: float in turned:
			_turn(rows, rest, sleeping[rest])
		_draw(rows)
		return true

	func _drawn() -> PackedFloat32Array:
		return BatchPoses.rows_of(panes).duplicate()

	func _draw(rows: PackedFloat32Array) -> void:
		BatchPoses.draw_rows(panes, rows)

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


class PieceGlass:
	extends Glass

	var piece: MeshInstance3D
	var shown: PackedFloat32Array

	func _init(drawn: MeshInstance3D, laid: PackedFloat32Array) -> void:
		super(null, laid)
		piece = drawn
		shown = laid

	func relight() -> void:
		if sleeping.is_empty():
			return
		piece.mesh = WindowLight.relit(piece.mesh, shown)
		if piece.has_meta(Placement.DRAPED):
			var built: Mesh = piece.get_meta(Placement.DRAPED)
			piece.set_meta(Placement.DRAPED, WindowLight.relit(built, shown))

	func _drawn() -> PackedFloat32Array:
		return shown.duplicate()

	func _draw(rows: PackedFloat32Array) -> void:
		shown = rows
		relight()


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
