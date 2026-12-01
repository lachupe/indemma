extends SceneTree

# What each creature model actually contains: how big it is, whether it has a skeleton, and
# what animations it ships with.
#
#     ./run.sh --headless --script tools/model_report.gd
#     ./run.sh --headless --script tools/model_report.gd -- --filter=meshy
#
# Size matters because EntityView scales a model by its height, which goes wrong for
# anything much wider than it is tall. Skeletons and animations matter because a body with
# neither can only ever stand in the pose it was exported in. A model marked "unbound" has
# skinned meshes whose skeleton path resolves to nothing -- a stale import from an older
# Godot -- which EntityView binds when it builds the body, but a re-import would mend.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var catalogue := CreatureCatalogue.load_default()
	var filter: String = ""
	filter = HeadlessWorld.argument("filter", filter).to_lower()

	var rigged: int = 0
	var animated: int = 0
	var unbound: int = 0
	var shown: int = 0
	print("%-44s %16s %6s  %s" % ["model", "size w×h×d", "bones", "animations"])
	# The townsfolk every unmatched name falls back to are among the packs' own models, and are
	# marked where they appear.
	for path: String in catalogue.model_paths:
		if not filter.is_empty() and not filter in path.to_lower():
			continue
		shown += 1
		var scene: Resource = load(path)
		if not scene is PackedScene:
			print("%-44s  (not a scene)" % path.get_file())
			continue
		var body: Node3D = (scene as PackedScene).instantiate() as Node3D
		root.add_child(body)
		var rebound: int = RetargetedBody.bind_skins(body)
		if rebound > 0:
			unbound += 1

		var bounds: AABB = BodyModel.measure(body)
		var bones: int = 0
		for node: Node in body.find_children("*", "Skeleton3D", true, false):
			bones += (node as Skeleton3D).get_bone_count()
		var clips := PackedStringArray()
		for node: Node in body.find_children("*", "AnimationPlayer", true, false):
			clips.append_array((node as AnimationPlayer).get_animation_list())
		if bones > 0:
			rigged += 1
		if not clips.is_empty():
			animated += 1

		print("%-44s %5.2f×%5.2f×%5.2f %6s  %s" % [
			path.trim_prefix(CreatureCatalogue.CREATURE_ROOT + "/"),
			bounds.size.x, bounds.size.y, bounds.size.z,
			str(bones) if bones > 0 else "-",
			(", ".join(clips) if not clips.is_empty() else "(none)")
				+ ("  [unbound: %d]" % rebound if rebound > 0 else "")
				+ ("  [townsfolk]" if path in catalogue.fallback_models else "")])
		body.queue_free()

	print("")
	print("%d models: %d rigged, %d with animations, %d with unbound skins" % [
		shown, rigged, animated, unbound])
	quit(0)
