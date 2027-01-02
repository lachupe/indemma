# tier: fast
extends "res://tests/test_support.gd"

const Passages = preload("res://src/runtime/rooms/tower_passages.gd")

var failed := false


func room_with(exits: Array[int]) -> MapRoomView:
	var view := MapRoomView.new()
	view.shell_facts = RoomWalls.new()
	for side: int in Grid.SIDES.size():
		view.shell_facts.sides.append({ShellFacts.SEGMENTED: true, ShellFacts.OPENED: side in exits, ShellFacts.WITH_DOOR: false,
			ShellFacts.NOBODY: false})
		view.shell_facts.toward.append(Vector3.ZERO)
	return view


func geometry(holder: Node3D) -> TriangleMesh:
	var faces := PackedVector3Array()
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		var placement := holder.transform * NatureMeshes.relative_transform(drawn, holder)
		faces.append_array(placement * GpuReadback.faces(drawn.mesh))
	var whole := TriangleMesh.new()
	check(whole.create_from_faces(faces), "The carved tower and its stonework form a mesh")
	return whole


func check_lane(whole: TriangleMesh, out: Vector3) -> void:
	for y: float in [0.1, 1.65, 2.45]:
		for offset: float in [-1.25, 0.0, 1.25]:
			var start := Vector3.UP * y + Vector3.UP.cross(out) * offset
			var finish := start + out * 18.0
			check(whole.intersect_segment(start, finish).is_empty() and whole.intersect_segment(finish, start).is_empty(),
				"The tower clears both approaches to %s at height %.2f and offset %.2f" % [out, y, offset])


func fitted(view: MapRoomView, source: Mesh) -> Mesh:
	var holder := Node3D.new()
	holder.rotation.y = PI * 0.5
	var drawn := MeshInstance3D.new()
	drawn.mesh = source
	drawn.scale = Vector3.ONE * 9.0
	drawn.position.y = 4.5
	holder.add_child(drawn)
	Passages.fit(view, holder, drawn)
	var whole := geometry(holder)
	var count := 0
	for side: int in Grid.SIDES.size():
		var out := (view.normals[side] * (Grid.SIZE * 0.5) + view.shell_facts.toward[side]).normalized()
		if TypedRead.flag(view.shell_facts.sides[side], ShellFacts.OPENED):
			check_lane(whole, out)
			count += 1
		else:
			check(not whole.intersect_ray(Vector3.UP, out).is_empty(), "Keep the stone across a closed side")
		check(not whole.intersect_ray(Vector3.UP * 5.0, out).is_empty(), "Keep the stone over the head of the door")
	check(drawn.get_child_count() == count, "Build one lining across the cut in each open side")
	WindowRoofs.open_shell(holder, true, 0.0)
	for child: Node in drawn.get_children():
		var frame := child as MeshInstance3D
		check(frame.material_override != null and not frame.has_meta("shell_open"),
			"Keep the full lintel and both jambs when the shell opens")
	WindowRoofs.open_shell(holder, false, 0.0)
	var result := drawn.mesh
	holder.free()
	return result


func check_installed() -> void:
	var spec := PropNames.kind_row("statue")
	var looks := TypedRead.dict(spec, "appearances")
	for name: String in looks:
		var piece := TypedRead.dict(looks, name)
		if not TypedRead.flag(piece, "tower_passages") or NatureMeshes.mesh(TypedRead.text(piece, "piece")) == null:
			continue
		var exits: Array[int] = [0, 2, 3]
		var bearing := 180.0
		if name == "bm_barazinbar":
			exits = [0]
			bearing = 270.0
		elif name == "bm_bundushathur":
			exits = [2, 3]
		var view := room_with(exits)
		var holder := Node3D.new()
		holder.rotation.y = Compass.yaw_of(bearing)
		MapProps.dress(holder, spec, name, {"position": Vector3.ZERO}, view, false)
		var whole := geometry(holder)
		for side: int in exits:
			check_lane(whole, view.normals[side])
		check(holder.find_children("*", "MeshInstance3D", true, false).size() == exits.size() + 1, "%s has each mapped passage lined" % name)
		holder.free()
		view.free()


func run() -> void:
	var source := ShapeLibrary.make_box(Vector3(2, 1, 2))
	var view := room_with([0, 3])
	view.shell_facts.toward[3] = Vector3.RIGHT * 2.0
	var first := fitted(view, source)
	check(first != source and fitted(view, source) == first, "Reuse the fitted shell without changing the model shared by other rooms")
	view.free()
	view = room_with([1, 2, 3])
	check(fitted(view, source) != first, "A different set of open sides needs its own shell")
	view.free()
	view = room_with([])
	check(fitted(view, source) == source, "A sealed tower keeps its original shell")
	view.free()
	check_installed()
	end_test(1 if failed else 0)
