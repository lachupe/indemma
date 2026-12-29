# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const COURSE := {
	"origin": [0, 0],
	"start": [0, 17, 1, 0, 0.2],
	"runs": [
		{"room": "source", "sections": [[0, 8, 0.5, 0, 0.16]]},
		{"room": "bend", "sections": [[0, 1, 0.5, 0, 0.14]]},
		{"room": "bend", "sections": [[0.25, 0.25, 0.4, 0.4, 0.14], [1, 0, 0, 0.5, 0.14]]},
		{"room": "bend", "sections": [[8, 0, 0, 0.7, 0.12]]},
		{"room": "end", "sections": [[17, 0, 0, 0.6, 0.1]]},
		{"room": "end", "through": "down", "sections": [[21, -1, 0, 0.35, 0.09], [24, -1, 0, 0.35, 0.08]]}
	]
}

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func room(id: String, x: float, z: float, floor_height: int = 8) -> MapRoomView:
	var view := MapRoomView.new()
	view.id = id
	view.position = Vector3(x, 3.0, z)
	root.add_child(view)
	var field := CaveRoomField.new()
	field.to_rock.origin = Vector3(x, 0, z)
	field.columns = 17
	field.rows = 17
	field.north = -8.0
	field.west = -8.0
	field.depths.resize(field.rows * field.columns)
	field.depths.fill(16)
	field.floors.resize(field.depths.size() * 2)
	for i: int in range(field.depths.size()):
		field.floors.encode_s16(i * 2, floor_height)
	CaveRoomField.attach(view, field)
	return view

func run() -> void:
	var source := room("source", 0, Grid.SIZE)
	var bend := room("bend", 0, 0)
	var end := room("end", Grid.SIZE, 0)
	for view: MapRoomView in [source, bend, end]:
		CaveStream.lay(view, CaveRoomField.of(view), view.id, COURSE, null, {})
	var field := GroundField.new(null, null, {source.id: source, bend.id: bend, end.id: end})
	check_flow(source, 0, Vector2.UP)
	check_flow(bend, 0, Vector2.UP)
	check_flow(bend, 1, Vector2(1, -1).normalized())
	check_flow(bend, 2, Vector2.RIGHT)
	check_flow(end, 0, Vector2.RIGHT)
	check_join(source, bend, Vector2.UP * Grid.SIZE * 0.5, Vector2.RIGHT)
	check_join(bend, end, Vector2.RIGHT * Grid.SIZE * 0.5, Vector2.DOWN)
	for at: Vector2 in [Vector2(0, 16), Vector2(0, 8), Vector2(0, 4), Vector2(0.25, 0.25), Vector2(4, 0), Vector2(8, 0), Vector2(16, 0)]:
		var wet := field.surface(at.x, at.y, 3.0)
		check_eq(wet["kind"], GroundField.SHALLOW, "wade along the course at %s" % at)
		check(TypedRead.num(wet, "water_y") > TypedRead.num(wet, "ground_y"), "water stands over the shell")
	for at: Vector2 in [Vector2(1, 8), Vector2(2, 2), Vector2(8, -1), Vector2(16, -2.4), Vector2(21, -1)]:
		var dry := field.surface(at.x, at.y, 3.0)
		check_eq(dry["kind"], GroundField.LAND, "the bank or an absent opening is dry at %s" % at)
		check(is_nan(TypedRead.num(dry, "water_y")), "no water above the bank")
	check_eq(field.water_at(bend, Vector2(0, 4)), GroundField.SHALLOW, "room and world agree")
	check_eq(field.water_at(bend, Vector2(0.5, 4)), GroundField.LAND, "the outer edge meets the ground")
	check_eq(field.surface(0, 4, 3.0, false)["kind"], GroundField.LAND, "a height-only lookup skips the water")
	check(is_equal_approx(field.stand_y(0, 4, 3.0, NAN), 3.125), "wading leaves the original footing intact")
	check_absent()
	check_discovery()
	end_test(1 if failed else 0)

func check_flow(view: MapRoomView, part: int, expected: Vector2) -> void:
	var strips: Array[CaveStream] = view.get_meta(CaveStream.META)
	var sheet := strips[part]
	var look := sheet.material_override as ShaderMaterial
	check(WaterShaders.is_surface_shader(look.shader), "the current uses the water shader")
	for key: StringName in [&"flow_north", &"flow_south"]:
		var flow: Vector4 = look.get_shader_parameter(key)
		check(Vector2(flow.x, flow.y).normalized().is_equal_approx(expected) and Vector2(flow.z, flow.w).normalized().is_equal_approx(expected), "flow follows the bend")
	var origin: Vector2 = look.get_shader_parameter(&"map_origin")
	check_eq(origin, Vector2(view.position.x, view.position.z), "waves share a frame at both ends")

func check_join(a: MapRoomView, b: MapRoomView, edge: Vector2, across: Vector2) -> void:
	for offset: float in [-0.4, 0.0, 0.4]:
		var here := CaveStream.water_y(a, edge + across * offset)
		var there := CaveStream.water_y(b, -edge + across * offset)
		check(is_equal_approx(here, there), "both rooms share a wet cross section at %s" % edge)

func check_absent() -> void:
	var dry := room("none", 0, 0)
	var field := CaveRoomField.of(dry)
	CaveStream.lay(dry, field, "bend", {}, null, {})
	CaveStream.lay(dry, null, "bend", COURSE, null, {})
	CaveStream.lay(dry, field, "other", COURSE, null, {})
	check(not dry.has_meta(CaveStream.META), "no course, shell or matching room leaves no water")
	field.depths[8 * field.columns + 4] = 0
	var ridge := {"origin": [0, 0], "start": [-6, 0, 0, 0.5, 0.1],
		"runs": [{"room": "ridge", "sections": [[-2, 0, 0, 0.5, 0.1]]}]}
	CaveStream.lay(dry, field, "ridge", ridge, null, {})
	check(not dry.has_meta(CaveStream.META), "a rib between two clear ends stops the water")
	field.depths.fill(0)
	CaveStream.lay(dry, field, "bend", COURSE, null, {})
	check(not dry.has_meta(CaveStream.META), "rock stops a strip")
	check_eq(GroundField.new().water_at(dry, Vector2.ZERO), GroundField.LAND, "a dry cave stays dry")

func check_discovery() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "end", Vector3i(0, 0, 1), "TUNNEL", {"down": "pond"})
	LayoutOrder.add_room(map, "pond", Vector3i.ZERO, "CITY", {"up": "end"})
	var ways := WayRecords.new()
	ways.side_rows = {"grate": {"faces": {"a": {"room": "end", "dir": "down"}, "b": {"room": "pond", "dir": "up", "secret": true}}}}
	map.set_meta(WayRecords.HELD, ways)
	var policy := DiscoveryPolicy.of(map)
	policy.enabled = true
	var view := room("end", Grid.SIZE, 0, 16)
	CaveStream.lay(view, CaveRoomField.of(view), view.id, COURSE, map, {"end:down": {"other": "pond"}})
	var strips: Array[CaveStream] = view.get_meta(CaveStream.META)
	var outlet := Vector2(5, -1)
	check(not strips.back().visible and is_nan(CaveStream.water_y(view, outlet)), "the unknown reverse face leaves the extension hidden and dry")
	policy.learn("pond", "up")
	check(strips.back().visible and is_equal_approx(CaveStream.water_y(view, outlet), 0.34), "the revealed stream follows the raised floor")
	check(is_nan(CaveStream.water_y(view, Vector2(5, -2.4))), "the climbing lane stays dry")
	policy.configure(map, {}, true)
	check(not strips.back().visible and is_nan(CaveStream.water_y(view, outlet)), "a new character conceals the extension again")
