class_name RoomDressing
extends RefCounted

const TERRAIN: String = "Terrain_"

var batches: Array[DrawnBatch] = []

func add(view: Node3D, batch: DrawnBatch) -> void:
	batches.append(batch)
	view.set_notify_transform(true)
	if view.is_inside_tree():
		batch.enter(DrawnBatch.field(view.get_tree()), view.get_world_3d().scenario, view.global_transform, view.is_visible_in_tree())

func named(label: String) -> DrawnBatch:
	for batch: DrawnBatch in batches:
		if batch.label == label:
			return batch
	return null

func follow(view: Node3D, what: int) -> void:
	if batches.is_empty():
		return
	match what:
		Node3D.NOTIFICATION_ENTER_WORLD:
			for batch: DrawnBatch in batches:
				batch.enter(DrawnBatch.field(view.get_tree()), view.get_world_3d().scenario, view.global_transform, view.is_visible_in_tree())
		Node3D.NOTIFICATION_EXIT_WORLD:
			for batch: DrawnBatch in batches:
				batch.leave()
		Node3D.NOTIFICATION_VISIBILITY_CHANGED:
			var shown: bool = view.is_visible_in_tree()
			for batch: DrawnBatch in batches:
				batch.show(shown)
		Node3D.NOTIFICATION_TRANSFORM_CHANGED:
			for batch: DrawnBatch in batches:
				batch.place(view.global_transform)

func stand_ins() -> PackedStringArray:
	var paths := PackedStringArray()
	for batch: DrawnBatch in batches:
		for path: String in KitLoad.paths_of(batch.mesh):
			if not path in paths:
				paths.append(path)
	return paths
