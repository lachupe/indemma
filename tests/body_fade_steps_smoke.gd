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
	check_eq("faded_look" in names, RenderPath.method() != "forward_plus", "the fade's look is compiled before play where materials carry it")
	var view := figure()
	view.fader.by_materials = true
	var plain: Material = mesh_of(view).material_override
	view.fader.apply(0.5)
	check(mesh_of(view).material_override == BodyFade.faded_look(plain), "the look compiled for the fade is the one a half faded figure wears")
	view.fader.apply(0.0)
	view.fader.veil(true)
	check(mesh_of(view).material_override == BodyFade.veiled_look(plain), "the look compiled for the veil is the one a veiled figure wears")
	view.free()

func run() -> void:
	warmed()
	on_materials()
	on_transparency()
	veiled()
	await process_frame
	end_test()
