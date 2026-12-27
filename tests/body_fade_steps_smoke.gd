# tier: fast
extends "res://tests/test_support.gd"

func _initialize() -> void:
	call_deferred("run")

func figure() -> EntityView:
	var view := EntityView.new()
	root.add_child(view)
	var body := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.6, 0.4, 0.3)
	mesh.material_override = skin
	body.add_child(mesh)
	view.add_child(body)
	view.model = body
	return view

func mesh_of(view: EntityView) -> MeshInstance3D:
	return view.model.get_child(0) as MeshInstance3D

func alpha_of(view: EntityView) -> float:
	var look := mesh_of(view).material_override as BaseMaterial3D
	return look.albedo_color.a if look.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA else 1.0

func on_materials() -> void:
	var view := figure()
	view.fader.by_materials = true
	var plain: Material = mesh_of(view).material_override
	var seen: Dictionary = {}
	var twins: Dictionary = {}
	for step: int in range(0, 101):
		view.fader.apply(step / 100.0)
		seen[alpha_of(view)] = true
		twins[mesh_of(view).material_override.get_instance_id()] = true
		check_eq(mesh_of(view).transparency, 0.0, "the mesh's own transparency is left alone on the material path")
	check(seen.size() >= 3, "a fade passes through several opacities: %d" % seen.size())
	check(twins.size() <= BodyFade.FADE_STEPS + 1, "the materials made are bounded: %d" % twins.size())
	view.fader.apply(0.5)
	check(alpha_of(view) > 0.0 and alpha_of(view) < 1.0, "half faded is part drawn: %f" % alpha_of(view))
	view.fader.apply(0.0)
	check(mesh_of(view).material_override == plain, "a figure faded back in has its own materials again")
	view.fader.apply(0.5)
	var first: Material = mesh_of(view).material_override
	view.fader.apply(0.0)
	view.fader.apply(0.5)
	check(mesh_of(view).material_override == first, "the same step is drawn in the same twin")
	view.fader.veil(true)
	view.fader.apply(0.0)
	check(alpha_of(view) < 1.0, "a veiled figure is still see-through when faded in")
	view.free()

func on_transparency() -> void:
	var view := figure()
	view.fader.by_materials = false
	var plain: Material = mesh_of(view).material_override
	view.fader.apply(0.5)
	check_eq(mesh_of(view).transparency, 0.5, "the mesh's transparency carries the fade where the renderer draws it")
	check(mesh_of(view).material_override == plain, "its materials are left alone there")
	view.free()

func veiled() -> void:
	for by_materials: bool in [true, false]:
		var view := figure()
		view.fader.by_materials = by_materials
		view.fader.veil(true)
		var look := mesh_of(view).material_override as BaseMaterial3D
		check(look.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, "a veiled body is drawn blended (materials %s)" % by_materials)
		check(look.next_pass != null, "a veiled opaque material carries the depth pass of its nearest layer (materials %s)" % by_materials)
		view.free()

func warmed() -> void:
	var names: Array[String] = []
	for entry: Dictionary in BodyFade.warm_drawn():
		names.append((entry.look as Callable).get_method())
	check("veiled_look" in names, "the veil's look is compiled before play")
	var view := figure()
	view.fader.by_materials = true
	var plain: Material = mesh_of(view).material_override
	view.fader.apply(0.5)
	check_eq(ShaderWarmup.id_of(mesh_of(view).material_override), ShaderWarmup.see_through_id(ShaderWarmup.id_of(plain)), "a half faded figure wears the see-through twin that is compiled before play")
	view.fader.apply(0.0)
	view.fader.veil(true)
	check(mesh_of(view).material_override == BodyFade.veiled_look(plain), "the look compiled for the veil is the one a veiled figure wears")
	view.free()

func motion_lifetime() -> void:
	var view := figure()
	root.remove_child(view)
	for action: String in ["dodge", "lunge", "panic"]:
		view.actions.start(action)
		check(view.actions.acting == action, "a detached figure accepts %s" % action)
	view.moves.recoil(Vector3.FORWARD, 1.0)
	view.moves.lean_into({"power": 1.0})
	view.moves.step_in(1.0, 0.2)
	view.moves.overreach()
	view.moves.throw(Vector2.ONE, 0.1, 0.2)
	view.move_path(PackedVector3Array([Vector3.RIGHT]), 1.0)
	view.face_towards(Vector3.RIGHT)
	check(not view.moving() and view.position == Vector3.RIGHT and is_equal_approx(view.rotation.y, PI / 2.0),
		"detached travel and turning place the figure immediately")
	root.add_child(view)
	var prior: Array[Tween] = view.get_tree().get_processed_tweens()
	view.moves.glance(1.0)
	view.moves.nudge(0.5, 1.0)
	var started: Array[Tween] = []
	for movement: Tween in view.get_tree().get_processed_tweens():
		if movement not in prior and movement.is_valid() and movement.is_running():
			started.append(movement)
	check(started.size() == 2, "glance and nudge both resume on attachment")
	view.rebody({"model": Silhouettes.path_of("troll")}, "")
	for movement: Tween in started:
		check(not movement.is_running(), "the old unpooled body releases its glance and nudge")
	view.move_path(PackedVector3Array([Vector3.ZERO]), 1.0)
	view.face_towards(Vector3.BACK)
	var walk: Tween = view.motion
	var turn: Tween = view.turning
	check(walk != null and walk.is_valid() and turn != null and turn.is_valid(), "the new body walks and turns")
	view.retire()
	check(not walk.is_running() and not turn.is_running(), "retirement cancels travel and turning")
	view.move_path(PackedVector3Array([Vector3.UP]), 1.0)
	check(not view.moving(), "a pending deletion cannot restart travel")

func run() -> void:
	motion_lifetime()
	warmed()
	on_materials()
	on_transparency()
	veiled()
	await process_frame
	end_test()
