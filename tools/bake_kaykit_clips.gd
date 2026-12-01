extends SceneTree

# Bakes KayKit's weapon clips onto the animation library's rig, once, into the AnimationLibraries
# RetargetedBody merges at runtime (RetargetedBody.KAYKIT_LIBRARY, the Adventurers' clips, and
# RetargetedBody.KAYKIT_BOW_LIBRARY, Character Animations 1.1's bow), and then the two-handed grips
# (RetargetedBody.GRIP_LIBRARY: RetargetedBody.GRIP_CLIPS, the library's clips with the left hand put on
# the grip, see RetargetedBody.grip_clip()), which are made from the others and so come last. Re-run
# after changing a clip list, the KayKit rig dictionary or the bake:
#
#     ./run.sh --headless --script tools/bake_kaykit_clips.gd [-- --only=bow|adventurers|grip]
#
# It reads each source (RetargetedBody.KAYKIT_SOURCE, KAYKIT_BOW_SOURCE) and RetargetedBody.LIBRARY
# (the rig they are carried onto) and writes the libraries. Spliced clips
# (RetargetedBody.KAYKIT_BOW_SPLICED) are put together on KayKit's rig first and baked like the rest.
# Nothing is drawn.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## Each library: its name for --only, the source, the clips taken as they are, the spliced ones, the
## looped ones, and where it is written.
var jobs: Array[Array] = [
	["adventurers", RetargetedBody.KAYKIT_SOURCE, RetargetedBody.KAYKIT_CLIPS, {}, PackedStringArray(),
		RetargetedBody.KAYKIT_LIBRARY],
	["bow", RetargetedBody.KAYKIT_BOW_SOURCE, RetargetedBody.KAYKIT_BOW_CLIPS, RetargetedBody.KAYKIT_BOW_SPLICED,
		RetargetedBody.KAYKIT_BOW_LOOPED, RetargetedBody.KAYKIT_BOW_LIBRARY],
]

func _initialize() -> void:
	var only: String = ""
	only = HeadlessWorld.argument("only", only)
	var library_scene: Node3D = (load(RetargetedBody.LIBRARY) as PackedScene).instantiate() as Node3D
	var library: Skeleton3D = RetargetedBody.first_skeleton(library_scene)
	var library_player: AnimationPlayer = RetargetedBody.first_player(library_scene)
	RetargetedBody.rename_rig(library, RetargetedBody.SOURCE_BONES)
	# The path the library's own tracks use for its skeleton, from its player's root.
	var root: Node = library_player.get_node(library_player.root_node)
	var prefix: String = str(root.get_path_to(library))
	var library_turn: Basis = RetargetedBody.relative_transform(library, library_scene).basis
	var failed: bool = false
	for job: Array in jobs:
		if only == "grip" or (not only.is_empty() and only != str(job[0])):
			continue
		failed = not bake(job, library, library_turn, prefix) or failed
	library_scene.free()
	if not failed and (only.is_empty() or only == "grip"):
		failed = not bake_grips()
	quit(1 if failed else 0)

## Bakes RetargetedBody.GRIP_CLIPS from the library as a figure has it (its own clips and the KayKit
## ones just baked), on its rig; false where anything failed, and then nothing is written.
func bake_grips() -> bool:
	var started: int = Time.get_ticks_msec()
	var body := RetargetedBody.new()
	root.add_child(body)
	if not body.build_source():
		push_error("bake_kaykit_clips: the library does not build: %s" % body.failure)
		return false
	var skeleton: Skeleton3D = body.source_skeleton
	# The mannequin's height, in its skeleton's units, from its skin at rest.
	var scene: Node = body.get_child(0)
	var bounds := AABB()
	var first: bool = true
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var box: AABB = RetargetedBody.relative_transform(mesh, scene) * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	var scale: float = RetargetedBody.relative_transform(skeleton, scene).basis.get_scale().y
	var height: float = bounds.size.y / maxf(scale, 0.000001)
	var baked := AnimationLibrary.new()
	var failed: bool = false
	for name: String in RetargetedBody.GRIP_CLIPS:
		var part: Array = RetargetedBody.GRIP_CLIPS[name]
		if not body.has_clip(str(part[0])):
			push_error("bake_kaykit_clips: %s is made from %s, which the library does not have" % [name, part[0]])
			failed = true
			continue
		var animation: Animation = RetargetedBody.grip_clip(body.player.get_animation(str(part[0])), skeleton,
			height, float(part[1]), float(part[2]))
		if animation == null:
			push_error("bake_kaykit_clips: %s: the library's rig lacks the arms or fingers the grip needs" % name)
			failed = true
			continue
		print("bake_kaykit_clips: %s from %s, the left wrist at most %.3f of the height short of the grip" % [
			name, part[0], float(animation.get_meta(&"grip_short", 0.0))])
		animation.remove_meta(&"grip_short")
		if name in RetargetedBody.GRIP_LOOPED:
			animation.loop_mode = Animation.LOOP_LINEAR
		baked.add_animation(name, animation)
	body.free()
	if failed:
		return false
	DirAccess.make_dir_recursive_absolute(RetargetedBody.GRIP_LIBRARY.get_base_dir())
	var error: Error = ResourceSaver.save(baked, RetargetedBody.GRIP_LIBRARY, ResourceSaver.FLAG_COMPRESS)
	print("bake_kaykit_clips: %d grips to %s (%s) in %d ms, the mannequin %.3f tall" % [
		baked.get_animation_list().size(), RetargetedBody.GRIP_LIBRARY, error_string(error),
		Time.get_ticks_msec() - started, height])
	return error == OK

## Bakes one library; false where anything failed, and then nothing is written.
func bake(job: Array, library: Skeleton3D, library_turn: Basis, prefix: String) -> bool:
	var started: int = Time.get_ticks_msec()
	var source: String = str(job[1])
	var kaykit_scene: Node3D = (load(source) as PackedScene).instantiate() as Node3D
	var kaykit: Skeleton3D = RetargetedBody.first_skeleton(kaykit_scene)
	var kaykit_player: AnimationPlayer = RetargetedBody.first_player(kaykit_scene)
	RetargetedBody.rename_rig(kaykit, RetargetedBody.KAYKIT_BONES)
	var kaykit_turn: Basis = RetargetedBody.relative_transform(kaykit, kaykit_scene).basis
	# The clips to bake, by name: those taken as they are, then the spliced ones.
	var clips: Dictionary[String, Animation] = {}
	var failed: bool = false
	for clip: String in job[2]:
		if not kaykit_player.has_animation(clip):
			push_error("bake_kaykit_clips: %s is not in %s" % [clip, source])
			failed = true
			continue
		clips[clip] = kaykit_player.get_animation(clip)
	var spliced: Dictionary = job[3]
	for name: String in spliced:
		var animation: Animation = splice(kaykit_player, spliced[name])
		if animation == null:
			push_error("bake_kaykit_clips: %s names a clip %s does not have" % [name, source])
			failed = true
			continue
		clips[name] = animation
	var baked := AnimationLibrary.new()
	for name: String in clips:
		var animation: Animation = RetargetedBody.bake_kaykit_clip(clips[name], kaykit, library, kaykit_turn,
			library_turn, prefix)
		if animation == null:
			push_error("bake_kaykit_clips: the rests are not matching T-poses; nothing baked")
			failed = true
			break
		if name in (job[4] as PackedStringArray):
			animation.loop_mode = Animation.LOOP_LINEAR
		baked.add_animation(name, animation)
	if not failed:
		var path: String = str(job[5])
		var error: Error = ResourceSaver.save(baked, path, ResourceSaver.FLAG_COMPRESS)
		print("bake_kaykit_clips: %d clips to %s (%s) in %d ms, skeleton path '%s'" % [
			baked.get_animation_list().size(), path, error_string(error), Time.get_ticks_msec() - started, prefix])
		failed = error != OK
	kaykit_scene.free()
	return not failed

## One clip made of `parts` of `player`'s clips in turn, on KayKit's own rig: each part [clip, from, to,
## speed] (seconds, -1 for the clip's end; played `speed` times KayKit's pace) is sampled at 30 frames a
## second of the result and keyed after the one before. The tracks are every part's; a track a part lacks
## keeps its last key through it. Null where a part's clip is missing.
static func splice(player: AnimationPlayer, parts: Array, fps: float = 30.0) -> Animation:
	var out := Animation.new()
	for part: Array in parts:
		if not player.has_animation(str(part[0])):
			return null
		var clip: Animation = player.get_animation(str(part[0]))
		for track: int in range(clip.get_track_count()):
			if out.find_track(clip.track_get_path(track), clip.track_get_type(track)) < 0:
				var added: int = out.add_track(clip.track_get_type(track))
				out.track_set_path(added, clip.track_get_path(track))
	var offset: float = 0.0
	for part: Array in parts:
		var clip: Animation = player.get_animation(str(part[0]))
		var from: float = clampf(float(part[1]), 0.0, clip.length)
		var to: float = clip.length if float(part[2]) < 0.0 else clampf(float(part[2]), from, clip.length)
		var speed: float = maxf(float(part[3]) if part.size() > 3 else 1.0, 0.01)
		var frames: int = maxi(int(ceil((to - from) / speed * fps)), 1)
		# Each part starts on the last one's closing key: its first frame is not keyed twice.
		var start: int = 0 if offset == 0.0 else 1
		for track: int in range(out.get_track_count()):
			var found: int = clip.find_track(out.track_get_path(track), out.track_get_type(track))
			if found < 0:
				continue
			for frame: int in range(start, frames + 1):
				var time: float = minf(from + frame * speed / fps, to)
				var at: float = offset + (time - from) / speed
				match out.track_get_type(track):
					Animation.TYPE_ROTATION_3D:
						out.rotation_track_insert_key(track, at, clip.rotation_track_interpolate(found, time))
					Animation.TYPE_POSITION_3D:
						out.position_track_insert_key(track, at, clip.position_track_interpolate(found, time))
					Animation.TYPE_SCALE_3D:
						out.scale_track_insert_key(track, at, clip.scale_track_interpolate(found, time))
		offset += (to - from) / speed
	out.length = offset
	return out
