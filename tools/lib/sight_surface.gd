extends RefCounted

const ATTEMPTS: int = 3
const IN_PLACE: float = 0.5
const UPRIGHT: float = 0.3
const WALL_SAMPLES: int = 16
const CLOSED_SHARE: float = 0.8
const BARE: int = 0
const FADED: int = 1
const SOLID: int = 2
const RANKS: Array[String] = ["closed", "faded", "part elsewhere", "hole unseen", "part", "hole other", "hole unknown", "hole"]
const HOME: Array[String] = ["own room", "same building"]
const RUNTIME: String = "res://src/runtime/"
const RULES: Dictionary[String, Array] = {
	"masked": ["world/side_draw.gd", "(layer as Node3D).visible = shown and not layer.has_meta"],
	"crown": ["world/side_kit_draw.gd", "mesh.visible = false"],
	"inside only leaf": ["rooms/inside_only.gd", "(leaf as Node3D).visible = shown"],
	"inside only holder": ["world/side_kit_draw.gd", "visible = inside_shows(holder, "],
	"inside only frame": ["world/side_draw.gd", "holder.visible = InsideOnly.shows(holder, _room_now)"],
	"bank mask": ["world/side_draw.gd", ".visible = mask"],
	"cover off": ["world/wall_fade.gd", "roof.visible = false"],
	"tile away": ["world/side_draw.gd", ".visible = shown_tile("],
	"view away": ["world/map_window.gd", "view.visible = false"],
	"roof away": ["world/map_window.gd", "roof.visible = false"],
	"space away": ["world/map_window.gd", "root.visible = false"],
	"mass away": ["world/map_window.gd", "mass.visible = false"],
	"roof taken inside": ["rooms/map_roof.gd", "visible = keeps_inside or not inside"],
	"roof part taken inside": ["rooms/map_roof.gd", "piece.visible = not inside or piece.has_meta(STANDS_WALL)"],
	"wall shell owner": ["world/map_window.gd", "view.wall_shells[side].visible = owner"],
	"turf walled": ["world/map_window.gd", "view.wall_shells[side].visible = not under_model"],
	"under model": ["world/map_window.gd", "node.visible = not under_model"],
	"space shell": ["world/local_space_root.gd", "shell.visible = not inside"],
	"way open": ["rooms/way_object.gd", "node.visible = not open"],
	"house front": ["world/house_fronts.gd", "fronts[room].visible ="],
	"surround faded": ["world/instance_surround.gd", "node.visible = not fade"],
	"cave storey": ["world/cave_shell_draw.gd", "_built[key].visible = cut[0]"],
	"formation storey": ["world/cave_formation_draw.gd", "_built[key].visible = cut[0]"],
	"deck over": ["world/side_kit_draw.gd", "PieceSurfaces.DECK"],
}

class Cover:
	var surfaces: Array[TriangleMesh] = []
	var culls := PackedInt32Array()
	var placed := Transform3D.IDENTITY
	var box := AABB()
	var opacity: Callable

static func site(rule: String) -> String:
	var held: Array = RULES[rule]
	var file: String = held[0]
	var needle: String = held[1]
	var named: String = ""
	var lines: PackedStringArray = FileAccess.get_file_as_string(RUNTIME + file).split("\n")
	var out: Array[String] = []
	for at: int in lines.size():
		if lines[at].begins_with("func ") or lines[at].begins_with("static func "):
			named = lines[at].get_slice("func ", 1).get_slice("(", 0)
		if lines[at].contains(needle):
			out.append("%s:%d %s" % [file.get_file(), at + 1, named])
	return " or ".join(out)

static func shapes(mesh: Mesh) -> Array[TriangleMesh]:
	var out: Array[TriangleMesh] = []
	var shown: bool = GpuReadback.is_shown(mesh)
	for surface: int in mesh.get_surface_count():
		var held: Array[Array] = [mesh.surface_get_arrays(surface) if shown else GpuReadback.arrays(mesh, surface)]
		var primitives := PackedInt32Array([GpuReadback.surface_primitive(mesh, surface)])
		out.append(CpuMesh.new(held, primitives).generate_triangle_mesh())
	return out

static func cull_of(material: Material) -> int:
	if material is BaseMaterial3D:
		return (material as BaseMaterial3D).cull_mode
	if material is ShaderMaterial and (material as ShaderMaterial).shader != null:
		var code: String = (material as ShaderMaterial).shader.code
		return 2 if code.contains("cull_disabled") else (1 if code.contains("cull_front") else 0)
	return 2

static func crossed(surfaces: Array[TriangleMesh], culls: PackedInt32Array, placed: Transform3D, from: Vector3, to: Vector3, every: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if is_zero_approx(placed.basis.determinant()):
		return out
	var into: Transform3D = placed.affine_inverse()
	for surface: int in surfaces.size():
		var shape: TriangleMesh = surfaces[surface]
		if shape == null:
			continue
		var start: Vector3 = from
		for attempt: int in ATTEMPTS * (3 if every else 1):
			var hit := shape.intersect_segment(into * start, into * to)
			if hit.is_empty():
				break
			var local: Vector3 = hit["position"]
			var at: Vector3 = placed * local
			var face: String = "unknown"
			var index: int = hit.get("face_index", -1)
			var faces: PackedVector3Array = shape.get_faces()
			if index >= 0 and index * 3 + 2 < faces.size():
				var plane := Plane(faces[index * 3], faces[index * 3 + 1], faces[index * 3 + 2])
				face = "front" if plane.is_point_over(into * start) else "back"
			if not ((culls[surface] == 0 and face == "back") or (culls[surface] == 1 and face == "front")):
				out.append({"at": at, "along": from.distance_to(at), "face": face, "surface": surface})
				if not every:
					break
			start = at + (to - from).normalized() * 0.02
			if start.distance_to(from) >= to.distance_to(from):
				break
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var near: float = a["along"]
		var far: float = b["along"]
		return near < far)
	return out

static func wall_points(surfaces: Array[TriangleMesh]) -> Array[PackedVector3Array]:
	var upright: Array[PackedVector3Array] = []
	var areas := PackedFloat32Array()
	var total: float = 0.0
	for shape: TriangleMesh in surfaces:
		if shape == null:
			continue
		var faces: PackedVector3Array = shape.get_faces()
		for at: int in range(0, faces.size() - 2, 3):
			var cross: Vector3 = (faces[at + 1] - faces[at]).cross(faces[at + 2] - faces[at])
			var area: float = cross.length()
			if area < 0.05 or absf(cross.y / area) > UPRIGHT:
				continue
			upright.append(PackedVector3Array([faces[at], faces[at + 1], faces[at + 2], cross / area]))
			areas.append(area)
			total += area
	var out: Array[PackedVector3Array] = []
	var passed: float = 0.0
	var face: int = 0
	for index: int in WALL_SAMPLES if total > 0.0 else 0:
		var wanted: float = (index + 0.5) / WALL_SAMPLES * total
		while face < upright.size() - 1 and passed + areas[face] < wanted:
			passed += areas[face]
			face += 1
		var first: float = fposmod((index + 1) * 0.7548776662, 1.0)
		var second: float = fposmod((index + 1) * 0.5698402910, 1.0)
		if first + second > 1.0:
			first = 1.0 - first
			second = 1.0 - second
		var corners: PackedVector3Array = upright[face]
		out.append(PackedVector3Array([corners[0] + (corners[1] - corners[0]) * first + (corners[2] - corners[0]) * second, corners[3]]))
	return out

static func stands(cover: Cover, from: Vector3, to: Vector3) -> int:
	var best: int = BARE
	if cover.box.grow(0.01).intersects_segment(from, to) == null:
		return best
	for hit: Dictionary in crossed(cover.surfaces, cover.culls, cover.placed, from, to, true):
		var at: Vector3 = hit["at"]
		var surface: int = hit["surface"]
		var drawn: float = cover.opacity.call(at, surface)
		if drawn > Palette.FADE_OPACITY + 0.005:
			return SOLID
		if drawn > 0.01:
			best = FADED
	return best

static func looked(samples: Array[PackedVector3Array], placed: Transform3D, eye: Vector3, covers: Array[Cover], used: Array[Cover]) -> PackedInt32Array:
	var out := PackedInt32Array()
	for sample: PackedVector3Array in samples:
		var segment: PackedVector3Array = across(sample, placed, eye)
		var best: int = BARE
		var by: Cover = null
		for cover: Cover in covers:
			var state: int = stands(cover, segment[0], segment[1])
			if state > best:
				best = state
				by = cover
			if best == SOLID:
				break
		if by != null and not by in used:
			used.append(by)
		out.append(best)
	return out

static func verdict(states: PackedInt32Array) -> String:
	var solid: int = states.count(SOLID)
	var covered: int = solid + states.count(FADED)
	if covered * 2 < states.size():
		return "yes"
	if covered < CLOSED_SHARE * states.size():
		return "part"
	return "faded" if solid < CLOSED_SHARE * states.size() else "no"

static func clear(from: Vector3, to: Vector3, covers: Array[Cover]) -> bool:
	for cover: Cover in covers:
		if stands(cover, from, to) == SOLID:
			return false
	return true

static func belongs(rooms: Array[String], room: String, home: Dictionary[String, bool]) -> String:
	if rooms.is_empty():
		return "unknown"
	if room in rooms:
		return "own room"
	for one: String in rooms:
		if home.has(one):
			return "same building"
	return "other building"

static func tallied(judged: String, whose: String, in_sight: bool) -> String:
	if judged == "no":
		return "closed"
	if judged == "faded":
		return "faded"
	if judged == "part":
		return "part" if in_sight and whose in HOME else "part elsewhere"
	if not in_sight:
		return "hole unseen"
	if whose in HOME:
		return "hole"
	return "hole other" if whose == "other building" else "hole unknown"

static func across(sample: PackedVector3Array, placed: Transform3D, eye: Vector3) -> PackedVector3Array:
	var point: Vector3 = placed * sample[0]
	var normal: Vector3 = (placed.basis.inverse().transposed() * sample[1]).normalized()
	if (eye - point).dot(normal) < 0.0:
		normal = -normal
	return PackedVector3Array([point + normal * IN_PLACE, point - normal * IN_PLACE])

static func kept_share(point: Vector3, eye: Vector3, figure: Vector3, width: float, right: Vector3) -> float:
	var ray: Vector3 = figure - eye
	var offset: Vector3 = point - eye
	var along: float = offset.dot(ray) / maxf(ray.length_squared(), 0.0001)
	var reach: float = SightCone.cone_at(eye, figure, width, point).y
	if reach <= 0.0 or SightCone.House.under_sill(eye, figure, width, point):
		return 1.0
	var aside: Vector3 = offset - ray * along
	var sideways: float = aside.dot(right)
	var up: Vector3 = aside - right * sideways
	var squared: float = (sideways * sideways / (SightCone.House.WIDE * SightCone.House.WIDE) + up.length_squared() / (SightCone.House.TALL * SightCone.House.TALL)) / (reach * reach)
	if squared >= SightCone.House.SOLID_SQUARED:
		return 1.0
	return lerpf(Palette.FADE_OPACITY, 1.0, smoothstep(SightCone.House.CLEAR, SightCone.House.SOLID, sqrt(squared)))
