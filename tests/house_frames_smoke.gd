# tier: fast
extends "res://tests/test_support.gd"

const CENTRE := Vector3(12.0, 1.5, -20.0)

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var crowns := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.PATH)), "crowns")
	var ahead := HouseFrames.new()
	ahead.shelve_some(Time.get_ticks_usec() + 60000000)
	check(not ahead.shelving(), "every house part is on the shelf")
	var walls: Array[Array] = []
	for anchor: String in crowns:
		var plan := TypedRead.dict(crowns, anchor)
		var finish := {"plan": plan, "offset": [1.0, 2.0]}
		for room: String in TypedRead.dict(plan, "frames"):
			for side: String in Grid.SIDES:
				var rows := HouseKitCrown.frame_rows(finish, room, side)
				if not rows.is_empty():
					var centre := CENTRE + Vector3.RIGHT * walls.size()
					walls.append([finish, rows, "%s %s of %s" % [room, side, anchor], centre])
					ahead.order(finish, rows, centre)
	ahead.order({"plaster": true}, [], CENTRE)
	check(walls.size() > 100, "Bree's houses have framed walls: %d" % walls.size())
	while ahead.in_work() > 0:
		await process_frame
	for wall: Array in walls:
		same_frame(ahead, wall)
	var once := ahead.stats()
	check(int(once["frames_made_here"]) == 0 and int(once["frames_drafted"]) == walls.size(), "every frame came from a worker: %s" % once)
	kept_while_drawn(walls[0])
	end_test(1 if failed else 0)

func same_frame(ahead: HouseFrames, wall: Array) -> void:
	var drawn := Node3D.new()
	var plain := Node3D.new()
	ahead.stand(drawn, wall[0], wall[1], wall[3], "GroundFrame")
	HouseKitCrown.stand_rows(plain, wall[0], wall[1], wall[3], "GroundFrame")
	check(plain.get_child_count() > 0 and drawn.get_child_count() == plain.get_child_count(), "%s has the same pieces" % wall[2])
	for at: int in mini(drawn.get_child_count(), plain.get_child_count()):
		var one := drawn.get_child(at) as MeshInstance3D
		var other := plain.get_child(at) as MeshInstance3D
		check(one.transform == other.transform and look_of(one.material_override) == look_of(other.material_override), "%s wears the same material" % wall[2])
		check(one.mesh.get_surface_count() == other.mesh.get_surface_count(), "%s has the same surfaces" % wall[2])
		for surface: int in one.mesh.get_surface_count():
			check(one.mesh.surface_get_arrays(surface) == other.mesh.surface_get_arrays(surface), "%s has the same points" % wall[2])
	drawn.free()
	plain.free()

func look_of(material: Material) -> Array:
	var worn := material as ShaderMaterial
	if worn == null:
		return [material]
	var values: Array = [worn.shader]
	for row: Dictionary in worn.shader.get_shader_uniform_list():
		values.append(worn.get_shader_parameter(str(row["name"])))
	return values

func kept_while_drawn(wall: Array) -> void:
	var frames := HouseFrames.new()
	var first := Node3D.new()
	var second := Node3D.new()
	frames.stand(first, wall[0], wall[1], CENTRE, "GroundFrame")
	frames.stand(second, wall[0], wall[1], CENTRE, "GroundFrame")
	var one := first.get_child(0) as MeshInstance3D
	var other := second.get_child(0) as MeshInstance3D
	check(frames.made_here == 1 and frames.kept == 1 and one.mesh == other.mesh, "a wall built again wears the frame it has")
	check(one.material_override != other.material_override or not one.material_override is ShaderMaterial, "each wall has its own material to dress")
	first.free()
	second.free()
	var third := Node3D.new()
	frames.stand(third, wall[0], wall[1], CENTRE, "GroundFrame")
	third.free()
	check(frames.made_here == 2, "a frame no wall wears is let go")
	frames.order(wall[0], wall[1], CENTRE + Vector3.RIGHT)
	frames.tidy()
	check(frames.in_work() == 0, "a frame nobody came for is dropped")
	Workers.end_all()
	check(Workers.let_go_out() == 0, "the quit waits for the dropped frame")
