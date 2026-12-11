class_name HeldNodes
extends RefCounted

const META: StringName = &"held_nodes"

var _ids: Array[int] = []

static func own(holder: Object) -> void:
	var script: Script = holder.get_script()
	if script == null:
		return
	var held: HeldNodes = holder.get_meta(META) if holder.has_meta(META) else HeldNodes.new()
	for property: Dictionary in script.get_script_property_list():
		var usage: int = property["usage"]
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var name: StringName = property["name"]
			held._take(holder.get(name))
	if not held._ids.is_empty():
		holder.set_meta(META, held)

static func loose(node: Node) -> bool:
	return node.get_parent() == null and not node.is_inside_tree()

func _take(value: Variant) -> void:
	if value is Node:
		var node: Node = value
		if loose(node) and not _ids.has(node.get_instance_id()):
			_ids.append(node.get_instance_id())
	elif value is Array:
		var items: Array = value
		for item: Variant in items:
			_take(item)
	elif value is Dictionary:
		var table: Dictionary = value
		for item: Variant in table.values():
			_take(item)

static func release(holder: Object) -> void:
	if holder.has_meta(META):
		var held: HeldNodes = holder.get_meta(META)
		_free_loose(held._ids)

static func _free_loose(ids: Array[int]) -> void:
	for id: int in ids:
		var node: Node = instance_from_id(id) as Node
		if node != null and loose(node):
			node.queue_free()
	ids.clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_free_loose(_ids)
