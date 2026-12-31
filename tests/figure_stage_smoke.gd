# tier: fast
extends "res://tests/test_support.gd"

const Screen = preload("res://src/runtime/hud/profile_screen.gd")
const Store = preload("res://src/runtime/profile/profile_store.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")
const Avatars = preload("res://src/runtime/profile/avatar_catalogue.gd")

var failed: bool = false


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	await check_stage()
	await check_stand()
	await check_making()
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


func check_stand() -> void:
	var bodies: Array[String] = []
	for body: String in Avatars.new().bodies():
		if bodies.size() < 3 and body.contains("/players/") and ResourceLoader.exists(body):
			bodies.append(body)
	check_eq(bodies.size(), 3, "three player bodies are installed")
	if bodies.size() < 3:
		return
	var stage := BodyStage.new()
	root.add_child(stage)
	var stood: Array[EntityView] = []
	var keep: Callable = func(figure: EntityView) -> void: stood.append(figure)
	var before: Dictionary = GpuReadback.count()
	stage.stand({"model": bodies[0], "height": 1.8}, keep)
	stage.stand({"model": bodies[1], "height": 1.8}, keep)
	check(stood.is_empty() and stage.waiting(), "a figure is not built in the frame that asks for it")
	check(await await_frames_until(func() -> bool: return not stage.waiting(), 60.0), "the figure asked for last is shown")
	check(stood.size() == 1 and stage.shown == stood[0], "one overtaken while it was made never stands")
	check(stood[0].skeleton != null and stood[0].model is RetargetedBody and stood[0].model.get_parent() == stood[0],
		"it stands in its own body")
	check(RetargetedBody.has_contact(ModelTextures.resolve(bodies[1], true)), "its skin is read for the floor")
	check_eq(int(GpuReadback.count()["main_ties"]) - int(before["main_ties"]), 0, "no head is tied on the main thread")
	check_eq(int(GpuReadback.count()["main_reads"]) - int(before["main_reads"]), 0, "and no model's vertices are read there")
	stage.stand({"model": bodies[2], "height": 1.8}, keep)
	await process_frame
	root.remove_child(stage)
	root.add_child(stage)
	check(await await_frames_until(func() -> bool: return stood.size() == 2, 60.0), "a stage moved in the tree still makes its figure")
	stage.stand({"model": bodies[0], "height": 1.8}, keep)
	await process_frame
	stage.clear()
	await settle()
	check(stood.size() == 2 and stage.shown == null and not stage.waiting(), "clear() ends the making")
	stage.stand({"model": "res://assets/creatures/none.glb", "height": 1.8}, keep)
	check(await await_frames_until(func() -> bool: return stood.size() == 3, 60.0), "a body that cannot be read stands as the plain shape")
	stage.queue_free()
	await settle()


func check_making() -> void:
	var bodies: PackedStringArray = Avatars.new().bodies()
	var out: int = Workers.let_go_out()
	var elsewhere: int = 0
	var gone: int = 0
	var held: int = 0
	var portraits := Avatars.new()
	for body: String in bodies:
		elsewhere += int(not body.contains("/players/"))
		gone += int(not ResourceLoader.exists(body))
		held += int(RetargetedBody.has_contact(body))
	print("FLAKE entries=%d bodies=%d elsewhere=%d gone=%d held=%d let_go=%d keys=%s" % [portraits.entries.size(), bodies.size(), elsewhere,
		gone, held, out, RetargetedBody._contacts.keys()])
	var unread: Array[String] = []
	for body: String in bodies:
		if body.contains("/players/") and not RetargetedBody.has_contact(body):
			unread.append(body)
	check(unread.size() >= 3, "three models whose skin is not read yet: %d of %d, the first %s" % [unread.size(), bodies.size(),
		bodies[0] if not bodies.is_empty() else "none"])
	if unread.size() < 3:
		return
	var holder := Node3D.new()
	root.add_child(holder)
	var dropped := BodyMaking.new(unread[0], holder)
	check(await stepped(dropped, BodyMaking.State.SCAN) and dropped.working(), "a skin is read for the floor on a worker")
	dropped.drop()
	dropped = null
	check(Workers.let_go_out() > 0, "a body dropped while a worker reads it does not wait for the worker")
	Workers.end_all()
	check(not RetargetedBody.has_contact(unread[0]), "a reading let go keeps nothing")
	var closed := BodyMaking.new(unread[1], holder)
	check(await stepped(closed, BodyMaking.State.TIES) and closed.working(), "a head is tied on a worker")
	closed.close()
	check_eq(Workers.let_go_out(), 0, "one closed leaves no task with the pool")
	var first := BodyMaking.new(unread[2], holder)
	var second := BodyMaking.new(unread[2], holder)
	check(await stepped(second, BodyMaking.State.TIES), "two bodies of one model are in the making")
	check(await stepped(first, BodyMaking.State.DONE) and await stepped(second, BodyMaking.State.DONE), "and both are made")
	for making: BodyMaking in [first, second]:
		var body: RetargetedBody = making.take() as RetargetedBody
		check(body != null and not body.hip_motion.contact_bones.is_empty(), "each holds the skin's points for the floor")
		if body != null:
			body.free()
	holder.queue_free()


func stepped(making: BodyMaking, until: BodyMaking.State) -> bool:
	for _frame: int in range(900):
		if making.state == until or making.ended():
			break
		making.step()
		await process_frame
	return making.state == until


func check_previews() -> void:
	var races := Races.new()
	var screen := Screen.new()
	screen.bind(Store.new(test_path("profiles"), false), races)
	root.add_child(screen)
	check(screen.preview_viewport is BodyStage, "the profile editor's preview stands on a figure stage")
	var doll := EquipmentDoll.new(null)
	root.add_child(doll)
	check(doll.figure_stage is BodyStage, "the equipment doll's figure stands on a figure stage")
	screen.queue_free()
	doll.queue_free()
	await settle()


func check_bodies_held() -> void:
	var warm := ShaderWarmup.new()
	warm.read_kinds()
	var bodies: PackedStringArray = Avatars.new().bodies()
	check(not bodies.is_empty(), "the portraits give player bodies")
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
