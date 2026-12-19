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
	var t_dir: Vector3 = (tangent + Vector3.UP * slope).normalized()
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
	_quad(tool, p1, p2, q2, q1, t_dir)
	_quad(tool, p3, p0, q0, q3, -t_dir)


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


static func build(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if view == null or view.sky != BakedRooms.OPEN or view.terrain != "CITY" or view.bridge or catalogue == null:
		return
	if BakedRooms.flag(catalogue, view.id, "natural_city"):
		return
	var rooms_tbl: Dictionary = catalogue.rooms
	var half: float = Grid.SIZE * 0.5
	var span: float = Grid.SIZE - 0.08
	var walk_st := SurfaceTool.new()
	walk_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curb_st := SurfaceTool.new()
	curb_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	for side: int in range(4):
		var dir_name: String = Grid.SIDES[side]
		if not ExitRule.of_room(rooms_tbl, view.id, dir_name).is_empty():
			continue
		var n: Vector3 = view.normals[side]
		var t: Vector3 = Vector3(1.0, 0.0, 0.0) if absf(n.z) > 0.5 else Vector3(0.0, 0.0, 1.0)
		var edge_at: Vector3 = n * (half - SIDEWALK_WIDTH * 0.5)
		var y_a: float = DrawnGround.in_room(view, edge_at - t * (half - 0.5))
		var y_b: float = DrawnGround.in_room(view, edge_at + t * (half - 0.5))
		var y_mid: float = (y_a + y_b) * 0.5
		var slope: float = (y_b - y_a) / maxf(Grid.SIZE - 1.0, 1.0)
		_add_sloped_slab(walk_st, Vector3(edge_at.x, y_mid, edge_at.z), t, n, span, SIDEWALK_WIDTH, SIDEWALK_HEIGHT, slope)
		var curb_at: Vector3 = n * (half - SIDEWALK_WIDTH)
		_add_sloped_slab(curb_st, Vector3(curb_at.x, y_mid, curb_at.z), t, n, span, CURB_WIDTH, CURB_HEIGHT, slope)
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
		curb.material_override = HouseKitCrown.material_for("dressed", "747068")
		curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(curb)
