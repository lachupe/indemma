class_name StreetDressing
extends RefCounted

const SIDEWALK_WIDTH: float = 1.65
const SIDEWALK_HEIGHT: float = 0.14
const CURB_WIDTH: float = 0.28
const CURB_HEIGHT: float = 0.18


static func _add_sloped_slab(tool: SurfaceTool, center: Vector3, tangent: Vector3, normal: Vector3, length: float, width: float, height: float, slope: float) -> void:
	var hl: float = length * 0.5
	var hw: float = width * 0.5
	var up_n: Vector3 = (Vector3.UP - tangent * slope).normalized()
	var t_dir := tangent + Vector3.UP * slope
	var n_dir: Vector3 = normal.normalized()
	var p0: Vector3 = center - t_dir * hl - n_dir * hw
	var p1: Vector3 = center + t_dir * hl - n_dir * hw
	var p2: Vector3 = center + t_dir * hl + n_dir * hw
	var p3: Vector3 = center - t_dir * hl + n_dir * hw
	var top: Vector3 = Vector3.UP * height
	var q0: Vector3 = p0 + top
	var q1: Vector3 = p1 + top
	var q2: Vector3 = p2 + top
	var q3: Vector3 = p3 + top
	_quad(tool, q0, q1, q2, q3, up_n)
	_quad(tool, p0, p1, q1, q0, -n_dir)
	_quad(tool, p2, p3, q3, q2, n_dir)
	_quad(tool, p1, p2, q2, q1, t_dir.normalized())
	_quad(tool, p3, p0, q0, q3, -t_dir.normalized())


static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	var cross_n: Vector3 = (b - a).cross(c - a)
	var flip: bool = cross_n.dot(n) > 0.0
	tool.set_normal(n)
	tool.add_vertex(a)
	tool.set_normal(n)
	tool.add_vertex(c if flip else b)
	tool.set_normal(n)
	tool.add_vertex(b if flip else c)
	tool.set_normal(n)
	tool.add_vertex(a)
	tool.set_normal(n)
	tool.add_vertex(d if flip else c)
	tool.set_normal(n)
	tool.add_vertex(c if flip else d)


static func front_runs(face: Dictionary, tangent: Vector3) -> Array[Vector2]:
	var half := Grid.SIZE * 0.5
	if face.is_empty():
		return [Vector2(-half, half)]
	var middle := WayObject.window_transform(face).origin.dot(tangent)
	var clearance := TypedRead.num(TypedRead.dict(face, "window"), "width") * 0.5 + CURB_WIDTH
	var runs: Array[Vector2] = []
	if middle - clearance > -half + SIDEWALK_WIDTH:
		runs.append(Vector2(-half, middle - clearance))
	if middle + clearance < half - SIDEWALK_WIDTH:
		runs.append(Vector2(middle + clearance, half))
	return runs


static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if view == null or view.sky != BakedRooms.OPEN or view.terrain != "CITY" or view.bridge or catalogue == null:
		return
	if BakedRooms.flag(catalogue, view.id, "natural_city"):
		return
	if PropLooks.bridge_room(OverlayKeys.stable_key(catalogue, view.id)).get("kind") == "embankment":
		return
	var rooms_tbl: Dictionary = catalogue.rooms
	var half: float = Grid.SIZE * 0.5
	var walk_st := SurfaceTool.new()
	walk_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curb_st := SurfaceTool.new()
	curb_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	for side: int in range(4):
		var dir_name: String = Grid.SIDES[side]
		var face := {}
		if not ExitRule.of_room(rooms_tbl, view.id, dir_name).is_empty():
			face = HouseDoor.entry_face(catalogue, view.id, dir_name)
			var far := TypedRead.text(face, "far")
			if far.is_empty() or BakedRooms.sky(catalogue, far) != BakedRooms.ROOFED:
				continue
			if catalogue.layout.frame_of(far) != catalogue.layout.frame_of(view.id):
				continue
		var n: Vector3 = view.normals[side]
		var t := Vector3.RIGHT if absf(n.z) > 0.5 else Vector3.BACK
		var edge_at := n * (half - SIDEWALK_WIDTH * 0.5)
		for run: Vector2 in front_runs(face, t):
			var span := run.y - run.x
			var y_a := DrawnGround.in_room(view, edge_at + t * run.x)
			var y_b := DrawnGround.in_room(view, edge_at + t * run.y)
			var centre := t * (run.x + run.y) * 0.5 + Vector3.UP * (y_a + y_b) * 0.5
			var slope := (y_b - y_a) / span
			_add_sloped_slab(walk_st, centre + edge_at, t, n, span, SIDEWALK_WIDTH, SIDEWALK_HEIGHT, slope)
			_add_sloped_slab(curb_st, centre + n * (half - SIDEWALK_WIDTH), t, n, span, CURB_WIDTH, CURB_HEIGHT, slope)
			any = true
	if not any:
		return
	var holder := Node3D.new()
	holder.name = "StreetDressing"
	view.add_child(holder)
	var walk_mesh: ArrayMesh = walk_st.commit()
	if walk_mesh.get_surface_count() > 0:
		var walk := MeshInstance3D.new()
		walk.name = "Sidewalks"
		walk.mesh = walk_mesh
		walk.material_override = HouseKitCrown.material_for("rubble", "8a857b")
		walk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(walk)
	var curb_mesh: ArrayMesh = curb_st.commit()
	if curb_mesh.get_surface_count() > 0:
		var curb := MeshInstance3D.new()
		curb.name = "Curbs"
		curb.mesh = curb_mesh
		curb.material_override = HouseKitCrown.material_for("stone", "747068")
		curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(curb)
