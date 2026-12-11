class_name PropHolder
extends Node3D

const SHELL_TALL: float = 8.0

var drawn_by: PropPieces = null
var behaves: bool = false
var batches: PackedInt32Array = PackedInt32Array()
var rows: PackedInt32Array = PackedInt32Array()
var locals: Array[Transform3D] = []
var meshes: Array[Mesh] = []
var keys: PackedStringArray = PackedStringArray()
var tints: PackedColorArray = PackedColorArray()

func add_piece(batch: int, row: int, local: Transform3D, mesh: Mesh, key: String, tint: Color) -> void:
	batches.append(batch)
	rows.append(row)
	locals.append(local)
	meshes.append(mesh)
	keys.append(key)
	tints.append(tint)
	set_notify_transform(true)

func laid_count() -> int:
	return locals.size()

func laid_box() -> AABB:
	var box := AABB()
	for index: int in range(locals.size()):
		var each: AABB = locals[index] * meshes[index].get_aabb()
		box = each if index == 0 else box.merge(each)
	return box

func _notification(what: int) -> void:
	if locals.is_empty() or drawn_by == null or not is_instance_valid(drawn_by):
		return
	if what == NOTIFICATION_TRANSFORM_CHANGED or what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_ENTER_TREE \
			or what == NOTIFICATION_EXIT_TREE:
		drawn_by.move(self, what != NOTIFICATION_EXIT_TREE)

static func parts(node: Node3D) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var drawn := child as MeshInstance3D
		found.append({"mesh": drawn.mesh, "transform": NatureKit.relative_transform(drawn, node), "node": drawn,
			"material": drawn.material_override if drawn.material_override != null else drawn.get_active_material(0), "cast_shadow": drawn.cast_shadow})
	var holders: Array[Node] = node.find_children("*", "PropHolder", true, false)
	if node is PropHolder:
		holders.append(node)
	for each: Node in holders:
		var holder := each as PropHolder
		var through: Transform3D = NatureKit.relative_transform(holder, node)
		for index: int in range(holder.laid_count()):
			var batch: MultiMeshInstance3D = holder.drawn_by.drawn[holder.batches[index]] if holder.drawn_by != null and is_instance_valid(holder.drawn_by) else null
			found.append({"mesh": holder.meshes[index], "transform": through * holder.locals[index], "node": batch,
				"material": batch.material_override if batch != null else null,
				"cast_shadow": batch.cast_shadow if batch != null else GeometryInstance3D.SHADOW_CASTING_SETTING_ON})
	return found
