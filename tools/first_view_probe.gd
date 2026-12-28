extends "res://tools/perf_tour.gd"

const FirstViewTrace = preload("res://tools/lib/first_view_trace.gd")

var trace := FirstViewTrace.new()
var _told: bool = false


func _initialize() -> void:
	trace.world_drawn = draws_world
	trace.ended = tell
	trace.begin(self)
	super()


func run() -> void:
	label = HeadlessWorld.argument("label", label)
	_limit = float(HeadlessWorld.argument("limit", "600"))
	arm_limit()
	if not HeadlessWorld.apply_preset(root, HeadlessWorld.argument("preset", ""), TOUR_CASCADES):
		quit(1)
		return
	stamp("start")
	if not await load_world(HeadlessWorld.argument("start", local_reference("117089"))):
		return
	tell()
	stamp("end")
	quit(0 if trace.closed else 1)


func draws_world() -> bool:
	if app == null or app.loading or app.catalogue == null or root.disable_3d:
		return false
	var camera: Camera3D = root.get_camera_3d()
	return camera != null and camera.cull_mask != 0


func tell() -> void:
	if _told:
		return
	_told = true
	trace.end()
	for line: String in trace.lines(label):
		print(line)


func _finalize() -> void:
	tell()
