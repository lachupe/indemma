# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const ReadonlyWorld = preload("res://tests/readonly_world.gd")

var layout: MapLayout

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(map_path)
	check(laid.error.is_empty(), "the map loads: %s" % laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	layout = laid.layout
	check(layout.warnings.is_empty(), "the layout warns of nothing: %s" % [layout.warnings.slice(0, 5)])
	one_frame_each()
	legend_homes()
	end_test(0)

func one_frame_each() -> void:
	var holder: Dictionary[String, StringName] = {}
	var twice: Array = []
	for id: StringName in SpaceRead.space_ids(layout):
		for member: String in SpaceRead.members_of(layout, id):
			if holder.has(member):
				twice.append([member, holder[member], id])
			holder[member] = id
			if layout.space_of(member) != id:
				twice.append([member, id, layout.space_of(member)])
	check(twice.is_empty(), "No room is in two frames: %s" % [twice.slice(0, 5)])

func legend_homes() -> void:
	var homes: int = 0
	var wrong: Array = []
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("display", "")) != "legendhome":
			continue
		homes += 1
		var parent := StringName(str(record.get("parent", "")))
		var anchor: String = SpaceSchema.front_room(record)
		if not layout.catalogue().rooms.has(anchor) or layout.space_of(anchor) != parent:
			wrong.append([id, parent, anchor])
	check(homes > 0, "the world has legends' homes")
	check(wrong.is_empty(), "the way into each legend's home starts in a room of the place it lies in: %s" % [wrong.slice(0, 5)])
