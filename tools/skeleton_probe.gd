extends SceneTree

# Dumps the skeleton and the clip list of one model, which is what decides whether an
# animation library can be moved onto another rig at all.
#
#     ./run.sh --headless --script tools/skeleton_probe.gd -- --model=res://path/to.glb

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var paths: PackedStringArray = HeadlessWorld.values("model")
	for path: String in paths:
		if not ResourceLoader.exists(path):
			print("missing: " + path)
			continue
		var body: Node3D = (load(path) as PackedScene).instantiate() as Node3D
		root.add_child(body)
		print("=== %s" % path)
		for node: Node in body.find_children("*", "Skeleton3D", true, false):
			var skeleton := node as Skeleton3D
			var names := PackedStringArray()
			for index: int in range(skeleton.get_bone_count()):
				names.append(skeleton.get_bone_name(index))
			print("  skeleton %s: %d bones" % [skeleton.name, names.size()])
			print("  " + ", ".join(names))
		for node: Node in body.find_children("*", "AnimationPlayer", true, false):
			var player := node as AnimationPlayer
			print("  player %s: %s" % [player.name, ", ".join(player.get_animation_list())])
			for clip: String in player.get_animation_list():
				var animation: Animation = player.get_animation(clip)
				var sample: PackedStringArray = []
				for track: int in range(mini(3, animation.get_track_count())):
					sample.append(str(animation.track_get_path(track)))
				print("    %-22s %3d tracks  e.g. %s" % [clip, animation.get_track_count(),
					", ".join(sample)])
				break
		body.queue_free()
	quit(0)
