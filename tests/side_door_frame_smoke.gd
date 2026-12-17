# tier: fast
extends "res://tests/test_support.gd"

const Audit = preload("res://tools/terrain_faults_probe.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var layout: MapLayout = MapLayout.new(MapCatalogue.new())
	for id: String in ["1", "2"]:
		layout.frames.frame_of[id] = &"outpost"
	layout.frames.frame_of["3"] = &"valley"
	layout.frames.spaces[&"outpost"] = {"parent": MapLayout.WORLD}
	layout.frames.spaces[&"valley"] = {"parent": MapLayout.WORLD}
	layout.frames.spaces[&"hills"] = {"parent": MapLayout.WORLD}
	var whats: Array[String] = ["room view of the world", "room view of another space", "space root of another frame", "", ""]
	var app := Node3D.new()
	root.add_child(app)
	var own_door: LocalSpaceRoot = door(app, &"hills", "2")
	var shown: Dictionary = Audit.foreign_frames(app, layout, &"outpost", whats)
	check(not shown.has(whats[2]), "a side door in the player's frame, into another space, is its entrance, no fault: %s" % str(shown))
	var far_door: LocalSpaceRoot = door(app, &"hills", "3")
	shown = Audit.foreign_frames(app, layout, &"outpost", whats)
	check((shown.get(whats[2], []) as Array) == [str(far_door.name)], "a side door standing in another frame is a fault: %s" % str(shown))
	far_door.visible = false
	var space_root := LocalSpaceRoot.new()
	space_root.space = &"valley"
	space_root.name = "valley"
	app.add_child(space_root)
	shown = Audit.foreign_frames(app, layout, &"outpost", whats)
	check((shown.get(whats[2], []) as Array) == ["valley"], "another frame's own space root is a fault: %s" % str(shown))
	check(own_door.is_visible_in_tree(), "the entrance stays drawn")
	app.queue_free()
	print("Side door frame smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func door(parent: Node3D, space: StringName, room: String) -> LocalSpaceRoot:
	var made := LocalSpaceRoot.new()
	made.space = space
	made.name = "SideDoor_%s_%s_0" % [space, room]
	made.set_meta("side_door", room)
	parent.add_child(made)
	return made
