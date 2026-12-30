# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const TURN: String = "60819"

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func check_curtain(view: MapRoomView, edge: ShaftOutline) -> void:
	var origin: Vector3 = RectIndex.units(app.window.origin)
	var off: float = 0.0
	var least: float = INF
	var most: float = -INF
	for holder: Node in view.find_children("Liner", "Node3D", true, false):
		var rock := holder.get_node("Rock") as MeshInstance3D
		var points: PackedVector3Array = rock.global_transform * rock.mesh.get_faces()
		for point: Vector3 in points:
			var from_edge: float = -edge.inside(Vector2(point.x + origin.x, point.z + origin.z))
			if from_edge < ShaftLiner.BACK + ShaftLiner.WANDER + 0.1:
				off = maxf(off, -from_edge)
				least = minf(least, point.x)
				most = maxf(most, point.x)
	check(off < 0.2, "The curtain under %s hangs behind that edge: %.2f before it" % [view.id, off])
	check(most - least > 1.0, "and is no straight wall: %.2f in and out" % (most - least))

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	app.navigator.confirm_room(TURN, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	await create_timer(1.5).timeout
	var layout: MapLayout = app.catalogue.layout
	var edge: ShaftOutline = ShaftOutline.of(app.catalogue, layout.frame_of(TURN), layout.storey_of(TURN))
	check(not edge.loops.is_empty(), "The bake says where the shaft's edge runs beside %s" % TURN)
	check_curtain(app.window.views[TURN], edge)
	end_test(1 if failed else 0)
