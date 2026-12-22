class_name HeadTies
extends RefCounted

const DONE: StringName = &"head_ties"
const FRONT_FROM: float = 0.3
const FRONT_TO: float = 0.6
const SIDE_FROM: float = 1.0
const SIDE_TO: float = 1.3
const CORE: float = 0.5

var head: int = -1
var stands_on: int = -1
var heads: PackedInt32Array = []
var origin: Vector3
var up: Vector3
var forward: Vector3
var side: Vector3
var shoulders: float = 0.0
var depth: float = 0.0
var width: float = 0.0
var head_bind: int = -1
var head_binds: PackedInt32Array = []

class Part extends RefCounted:
	var mesh: ArrayMesh
	var path: String = ""
	var lengths: PackedInt32Array = []
	var arrays: Array[Array] = []
	var surfaces: Array = []
	var tied: int = 0

	func _init(of_mesh: ArrayMesh) -> void:
		mesh = of_mesh
		path = GpuReadback.source_path(of_mesh)
		lengths = ImportedSource.lengths_of(of_mesh)

	func read() -> bool:
		if OS.get_environment(GpuReadback.SOURCE_ENV) == "0":
			return false
		surfaces = ImportedSource.surfaces_at(path, lengths)
		for surface: int in range(surfaces.size()):
			var data: Dictionary = surfaces[surface]
			var found: Array = ImportedSource.decode(data)
			if found.is_empty():
				return false
			arrays.append(found)
		return not surfaces.is_empty()

	func read_kept() -> void:
		arrays.clear()
		surfaces = []
		for surface: int in range(mesh.get_surface_count()):
			arrays.append(GpuReadback.arrays(mesh, surface))

class Job extends RefCounted:
	var ties: HeadTies
	var part: Part
	var done: bool = false

	func run() -> void:
		if not part.read():
			return
		ties.work(part)
		done = true

	func finish() -> int:
		var mesh: ArrayMesh = part.mesh
		if mesh.has_meta(DONE):
			return 0
		if not done:
			part.read_kept()
			ties.work(part)
			done = true
		if part.tied > 0:
			GpuReadback.put_surfaces(mesh, part.surfaces)
		for surface: int in range(part.arrays.size()):
			GpuReadback.keep(mesh, surface, part.arrays[surface])
		mesh.set_meta(DONE, ties)
		return part.tied

static func jobs_of(skeleton: Skeleton3D) -> Array[Job]:
	var jobs: Array[Job] = []
	for node: Node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.skin == null or not mesh.mesh is ArrayMesh or mesh.get_node_or_null(mesh.skeleton) != skeleton:
			continue
		if mesh.mesh.has_meta(DONE):
			continue
		var job := Job.new()
		job.ties = HeadTies.new()
		job.ties.stand(skeleton, mesh.skin)
		job.part = Part.new(mesh.mesh as ArrayMesh)
		jobs.append(job)
	return jobs

static func run_all(jobs: Array[Job]) -> void:
	for job: Job in jobs:
		job.run()

static func tie(skeleton: Skeleton3D) -> int:
	var tied: int = 0
	for job: Job in jobs_of(skeleton):
		job.run()
		tied += job.finish()
	return tied

func work(part: Part) -> void:
	GpuReadback.note_ties()
	if head < 0 or not measure(part.arrays):
		head = -1
		return
	apply(part)

static func of(mesh: MeshInstance3D) -> HeadTies:
	if mesh.mesh == null or not mesh.mesh.has_meta(DONE):
		return null
	var ties: HeadTies = mesh.mesh.get_meta(DONE)
	return ties

static func bind_bones(skeleton: Skeleton3D, skin: Skin) -> PackedInt32Array:
	var bones := PackedInt32Array()
	for bind: int in range(skin.get_bind_count()):
		var bone: int = skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(str(skin.get_bind_name(bind)))
		bones.append(bone)
	return bones

static func bound(bones: PackedInt32Array, wanted: Array[int]) -> bool:
	for bone: int in wanted:
		if bone < 0 or bones.find(bone) < 0:
			return false
	return true

static func joint(skin: Skin, bones: PackedInt32Array, bone: int) -> Vector3:
	return skin.get_bind_pose(bones.find(bone)).affine_inverse().origin

static func head_bones(skeleton: Skeleton3D, head_bone: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for bone: int in range(skeleton.get_bone_count()):
		var up_from: int = bone
		while up_from >= 0 and up_from != head_bone:
			up_from = skeleton.get_bone_parent(up_from)
		if up_from == head_bone:
			found.append(bone)
	return found

func stand(skeleton: Skeleton3D, skin: Skin) -> void:
	head = skeleton.find_bone("Head")
	if head >= 0 and not _measure_joints(skeleton, skin):
		head = -1

func _measure_joints(skeleton: Skeleton3D, skin: Skin) -> bool:
	stands_on = skeleton.get_bone_parent(head)
	if stands_on < 0:
		return false
	var bones: PackedInt32Array = bind_bones(skeleton, skin)
	var left_arm: int = skeleton.find_bone("LeftUpperArm")
	var right_arm: int = skeleton.find_bone("RightUpperArm")
	if not bound(bones, [head, stands_on, left_arm, right_arm]):
		return false
	var left: Vector3 = joint(skin, bones, left_arm)
	var right: Vector3 = joint(skin, bones, right_arm)
	origin = joint(skin, bones, stands_on)
	up = joint(skin, bones, head) - origin
	if up.length_squared() < 0.0000001:
		return false
	up = up.normalized()
	forward = (left - right).cross(up)
	if forward.length_squared() < 0.0000001:
		return false
	forward = forward.normalized()
	side = up.cross(forward)
	shoulders = minf((left - origin).dot(up), (right - origin).dot(up))
	if shoulders >= 0.0:
		return false
	heads = head_bones(skeleton, head)
	head_bind = bones.find(head)
	for bind: int in range(bones.size()):
		if bones[bind] in heads:
			head_binds.append(bind)
	return true

func measure(surfaces: Array[Array]) -> bool:
	for arrays: Array in surfaces:
		if arrays[Mesh.ARRAY_BONES] == null or arrays[Mesh.ARRAY_WEIGHTS] == null:
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per: int = binds.size() / maxi(vertices.size(), 1)
		for index: int in range(vertices.size()):
			if share_of(binds, weights, index * per, per, head_binds) < CORE:
				continue
			var from: Vector3 = vertices[index] - origin
			depth = maxf(depth, from.dot(forward))
			width = maxf(width, absf(from.dot(side)))
	return depth > 0.0 and width > 0.0

static func share_of(binds: PackedInt32Array, weights: PackedFloat32Array, start: int, per: int,
		head_binds: PackedInt32Array) -> float:
	var total: float = 0.0
	var on_head: float = 0.0
	for slot: int in range(per):
		var weight: float = weights[start + slot]
		total += weight
		if binds[start + slot] in head_binds:
			on_head += weight
	return on_head / total if total > 0.0 else 0.0

func reach(at: Vector3) -> float:
	var from: Vector3 = at - origin
	var height: float = smoothstep(shoulders, 0.0, from.dot(up))
	var ahead: float = smoothstep(FRONT_FROM * depth, FRONT_TO * depth, from.dot(forward))
	var beside: float = 1.0 - smoothstep(SIDE_FROM * width, SIDE_TO * width, absf(from.dot(side)))
	return height * ahead * beside

func apply(part: Part) -> void:
	var skins: Dictionary[int, Array] = {}
	var tied: int = 0
	for surface: int in range(part.arrays.size()):
		var arrays: Array = part.arrays[surface]
		if arrays[Mesh.ARRAY_BONES] == null or arrays[Mesh.ARRAY_WEIGHTS] == null:
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var given_binds: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var given_weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var binds: PackedInt32Array = given_binds.duplicate()
		var weights: PackedFloat32Array = given_weights.duplicate()
		var per: int = binds.size() / maxi(vertices.size(), 1)
		var changed: int = 0
		for index: int in range(vertices.size()):
			var pull: float = reach(vertices[index])
			if pull <= 0.0:
				continue
			if retie(binds, weights, index * per, per, head_binds, head_bind, pull):
				changed += 1
		if changed == 0:
			continue
		skins[surface] = [binds, weights]
		tied += changed
	if tied > 0 and _reskin(part, skins):
		part.tied = tied

func _reskin(part: Part, skins: Dictionary[int, Array]) -> bool:
	var given: Array = part.surfaces if not part.surfaces.is_empty() else GpuReadback.surfaces_of(part.mesh)
	var surfaces: Array = []
	for entry: Dictionary in given:
		surfaces.append(entry.duplicate())
	for surface: int in skins:
		if surface >= surfaces.size():
			return false
		var data: Dictionary = surfaces[surface]
		var binds: PackedInt32Array = skins[surface][0]
		var weights: PackedFloat32Array = skins[surface][1]
		var made: Dictionary = ImportedSource.reskinned(data, binds, weights)
		if made.is_empty():
			return false
		surfaces[surface] = made
	part.surfaces = surfaces
	for surface: int in skins:
		var made: Dictionary = surfaces[surface]
		part.arrays[surface] = ImportedSource.decode(made)
	return true

static func retie(binds: PackedInt32Array, weights: PackedFloat32Array, start: int, per: int,
		head_binds: PackedInt32Array, head_bind: int, pull: float) -> bool:
	var total: float = 0.0
	var on_head: float = 0.0
	for slot: int in range(per):
		total += weights[start + slot]
		if binds[start + slot] in head_binds:
			on_head += weights[start + slot]
	if total <= 0.0:
		return false
	var was: float = on_head / total
	var now: float = was + (1.0 - was) * pull
	if now - was < 0.0001:
		return false
	var rest_scale: float = (1.0 - now) / (1.0 - was) if was < 1.0 else 0.0
	var head_scale: float = now / was if was > 0.0 else 0.0
	var smallest: int = -1
	for slot: int in range(per):
		var weight: float = weights[start + slot] / total
		weights[start + slot] = weight * (head_scale if binds[start + slot] in head_binds else rest_scale)
		if smallest < 0 or weights[start + slot] < weights[start + smallest]:
			smallest = slot
	if was <= 0.0:
		weights[start + smallest] = now
		binds[start + smallest] = head_bind
		var sum: float = 0.0
		for slot: int in range(per):
			sum += weights[start + slot]
		for slot: int in range(per):
			weights[start + slot] /= sum
	return true
