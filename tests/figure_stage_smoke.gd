# tier: fast
extends "res://tests/test_support.gd"

const Screen = preload("res://src/runtime/hud/profile_screen.gd")
const Store = preload("res://src/runtime/profile/profile_store.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")

var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	await check_stage()
	await check_previews()
	check_bodies_held()
	end_test(1 if failed else 0)


func check_stage() -> void:
	var stage := FigureStage.new()
	root.add_child(stage)
	check(stage.msaa_3d == Viewport.MSAA_DISABLED and stage.own_world_3d and stage.transparent_bg,
		"a figure stage draws in a world of its own, with no multisampling")
	var first := Node3D.new()
	stage.present(first)
	check(not first.visible and stage.waiting(), "a presented figure stands hidden while its pipelines compile")
	check(await await_frames_until(func() -> bool: return not stage.waiting(), 30.0), "the first figure is revealed")
	check(first.visible and stage.shown == first, "and then shown")
	var second := Node3D.new()
	stage.present(second)
	check(first.visible and not second.visible, "the figure shown stays until the next one is through")
	var third := Node3D.new()
	stage.present(third)
	check(not is_instance_valid(second) or second.is_queued_for_deletion(), "a figure overtaken while it waited is dropped")
	check(await await_frames_until(func() -> bool: return not stage.waiting(), 30.0), "the last figure is revealed")
	await settle()
	check(third.visible and stage.shown == third and not is_instance_valid(first), "it replaces the one shown")
	stage.clear()
	await settle()
	check(stage.shown == null and not is_instance_valid(third), "clear() takes the figure away")
	stage.queue_free()


func check_previews() -> void:
	var races := Races.new()
	var screen := Screen.new()
	screen.bind(Store.new(test_path("profiles"), false), races)
	root.add_child(screen)
	check(screen.preview_viewport is FigureStage, "the profile editor's preview stands on a figure stage")
	var doll := EquipmentDoll.new(null)
	root.add_child(doll)
	check(doll.figure_stage is FigureStage, "the equipment doll's figure stands on a figure stage")
	screen.queue_free()
	doll.queue_free()
	await settle()


func check_bodies_held() -> void:
	var races := Races.new()
	var warm := ShaderWarmup.new()
	warm.read_kinds()
	var bodies: Array[String] = []
	for entry: Dictionary in races.races:
		for body: String in races.bodies(str(entry.get("id", ""))):
			if not bodies.has(body):
				bodies.append(body)
	check(not bodies.is_empty(), "the race table lists player bodies")
	for body: String in bodies:
		var figure := EntityView.new()
		figure.high_quality_preview = true
		root.add_child(figure)
		figure.configure_creature({"model": body, "height": 1.8}, "")
		var outside: Array[String] = []
		for piece: Node in figure.find_children("*", "GeometryInstance3D", true, false):
			for kind: Dictionary in warm.kinds_of(piece as GeometryInstance3D):
				var id: String = ShaderWarmup.kind_id(kind)
				if not warm.known.has(id) and not outside.has(id):
					outside.append(id)
		check(outside.is_empty(), "%s draws kinds the warm-up does not hold: %s" % [body.get_file(), ", ".join(outside)])
		figure.free()
	warm.free()
