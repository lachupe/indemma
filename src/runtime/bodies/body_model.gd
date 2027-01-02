class_name BodyModel
extends RefCounted
# A figure's body, moved out of EntityView (the architecture plan's phase 3): the model loaded and sized, or the
# capsule where there is none, the breathing put on its skeleton, and which of its clips answers each pose and
# action. Each function takes the figure as `view` and gives it what it builds: the figure's body parts are its
# public members (EntityView.model, skeleton, animator, life, clips, action_clips, ...). The figure calls these as
# BodyModel's: there are no forwarders on EntityView.

static func build_character(view: EntityView, identity: String) -> bool:
	var body: String = EntityView.MODELS[absi(identity.hash()) % EntityView.MODELS.size()] if not identity.is_empty() else EntityView.MODELS[0]
	return build_model(view, EntityView.MODEL_ROOT + body, EntityView.HEIGHT)

## Hides the meshes HIDDEN_MESHES names for the model at `path`: a mesh called one of them, or
## starting with one and an importer's suffix ("Cross_001", "Cross.001").
static func hide_model_meshes(body: Node, path: String) -> void:
	var names: Array = EntityView.HIDDEN_MESHES.get(path.get_file().get_basename(), [])
	if names.is_empty():
		return
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and CreatureCatalogue.names_any(mesh, names):
			mesh.visible = false

## The scale that stands a body of `bounds` `height` tall, raised so that its longest side is at least
## CreatureCatalogue.SMALLEST (FIX.122: a snake or an ant is seen from the map's camera). The longest side, not the
## height: a butterfly or a centipede is long and flat, and its height alone would make it huge.
static func fit_factor(bounds: AABB, height: float) -> float:
	var factor: float = height / bounds.size.y
	var longest: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z)) * factor
	return factor * (CreatureCatalogue.SMALLEST / longest) if longest < CreatureCatalogue.SMALLEST else factor

## Instantiates a model and sizes it to `height`, measuring the mesh instead of trusting a
## per-pack constant. Feet are put on the floor, because packs disagree about whether the
## origin is at the feet, the hips or the centre of the bounding box.
static func build_model(view: EntityView, path: String, height: float) -> bool:
	path = texture_variant(path, view.high_quality_preview)
	var body: Node3D = view.made
	view.made = null
	if body == null and view.rigs != null:
		body = view.rigs.take(path)
	if body != null:
		view.add_child(body)
		if body is RetargetedBody:
			view.skeleton = (body as RetargetedBody).target_skeleton
	else:
		var scene: PackedScene = load_scene(path)
		if scene == null:
			return false
		body = RetargetedBody.instantiate_body(scene)
		if body == null:
			return false
		if RetargetedBody.wants_library(body) and ResourceLoader.exists(path):
			var rig := RetargetedBody.new()
			view.add_child(rig)
			if rig.build(path):
				body.free()
				body = rig
				view.skeleton = rig.target_skeleton
			else:
				rig.queue_free()
				view.add_child(body)
		else:
			view.add_child(body)
		if view.rigs != null:
			# As built, before anything below changes it: what the pool puts it back to (RigPool.adopt()).
			view.rigs.adopt(body, path)
	if view.skeleton == null:
		view.skeleton = RetargetedBody.first_skeleton(body)
	# Both kinds of body: a stale import leaves a mesh unbound in either, and an unbound mesh
	# stands in a T-pose while its clips play on a skeleton nobody sees.
	RetargetedBody.bind_skins(body)
	hide_model_meshes(body, path) # polish: HIDDEN_MESHES, see there
	var bounds: AABB = measure(body)
	if bounds.size.y > 0.001:
		var factor: float = fit_factor(bounds, height)
		body.scale = Vector3.ONE * factor
		body.position.y = -bounds.position.y * factor
		view.body_length = bounds.size.z * factor
	view.model = body
	view.model_y = body.position.y
	view.model_z = body.position.z
	view.model_yaw = body.rotation.y
	view.model_pitch = body.rotation.x
	body.position.y = view.model_y + view.float_offset
	var players: Array[Node] = body.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		view.animator = players[0]
		bind_clips(view)
		view.fidget_at = Time.get_ticks_msec() / 1000.0 + randf_range(EntityView.FIDGET_EVERY.x, EntityView.FIDGET_EVERY.y)
		# Packs commonly ship these unlooped, which would leave the figure frozen after one
		# cycle. Death is deliberately left alone.
		for pose: String in ["idle", "walk", "jog", "run", "sit", "rest", "combat", "combat_shield", "combat_heavy",
				"combat_ranged", "combat_unarmed", "cast", "swim_idle", "swim", "idle_torch", "sneak", "crouch", "work",
				"look", "bind", "push"]:
			var clip: String = str(view.clips.get(pose, ""))
			if not clip.is_empty() and not "laytoidle" in clip.to_lower():
				RetargetedBody.set_clip_loop(view.animator, clip, true)
		view.actions.play("idle")
	add_life(view)
	return true

## Separate scenes let the low setting load only its smaller textures. Profile paths stay
## canonical, and an unbuilt variant falls back to the installed high-quality body.
static func texture_variant(path: String, preview: bool = false) -> String:
	return ModelTextures.resolve(path, preview)

## Hands the figure's body back to the room's pool (EntityView.surrender_body()): out from under the figure
## while the figure is where it was -- in the tree, the body's skeleton leaves it the way a body freed does
## (RetargetedBody.release_rests()) -- and the figure is left without a body, as before its first. What the
## figure's own tweens were doing to the body stops. A body the pool does not keep is freed.
static func surrender(view: EntityView) -> void:
	view.moves.forget_body()
	if view.rigs == null or view.model == null or not is_instance_valid(view.model) or view.model.get_parent() != view:
		return
	view.saddle.forget_body()
	# What lies on the body's meshes is the figure's: the spirit's material and the overlay come off.
	view.marks.set_spirit(false)
	view.fader.lift_veil()
	view.marks.lift_overlay()
	var body: Node3D = view.model
	view.remove_child(body)
	if not view.rigs.give_back(body):
		body.queue_free()
	view.model = null
	view.skeleton = null
	view.animator = null
	view.life = null
	view.clips.clear()
	view.action_clips.clear()
	view.transitions.clear()
	view.actions.cut()

static func exists(path: String) -> bool:
	return Silhouettes.shape_of(path) in Silhouettes.SHAPES or (not path.is_empty() and ResourceLoader.exists(path))

static func load_scene(path: String) -> PackedScene:
	if path.is_empty():
		return null
	if Silhouettes.is_path(path):
		return Silhouettes.scene(Silhouettes.shape_of(path))
	if ResourceLoader.exists(path):
		var scene: Resource = load(path)
		return scene as PackedScene
	if path.begins_with("res://") or not FileAccess.file_exists(path) \
			or not (path.ends_with(".gltf") or path.ends_with(".glb")):
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(path, state) != OK:
		return null
	var root: Node = document.generate_scene(state)
	if root == null:
		return null
	for node: Node in root.find_children("*", "", true, false):
		node.owner = root
	var packed := PackedScene.new()
	var packed_ok: bool = packed.pack(root) == OK
	root.free()
	return packed if packed_ok else null

## Breathing and the daze, on the body's skeleton ahead of anything else there: see body_life.gd.
static func add_life(view: EntityView) -> void:
	if view.skeleton == null:
		return
	view.life = EntityView.BodyLife.new()
	view.life.name = "Life"
	(view.life as Object).call("find_bones", view.skeleton)
	view.skeleton.add_child(view.life)
	# Before RetargetedBody's hip motion, which bends a lying head clear of the floor and must see
	# the breath it bends.
	for child: Node in view.skeleton.get_children():
		if child is SkeletonModifier3D and child != view.life:
			view.skeleton.move_child(view.life, child.get_index())
			break

## The combined extent of every mesh under `body`, in the body's own space. Each mesh is
## lifted out of whatever nesting the pack authored it in, rather than assuming the meshes
## hang directly off the root.
static func measure(body: Node3D) -> AABB:
	var bounds := AABB()
	var first: bool = true
	for node: Node in body.find_children("*", "VisualInstance3D", true, false):
		var visual := node as VisualInstance3D
		if visual == null or not visual.visible:
			# RetargetedBody carries the library's mannequin hidden; it is not the body.
			continue
		var placement := Transform3D.IDENTITY
		# A retargeted body's skeleton may carry an upright turn in its bones that its skinned
		# meshes' nodes do not show (RetargetedBody.turn_upright); at rest the bones put it back.
		var mesh := visual as MeshInstance3D
		if mesh != null and mesh.skin != null:
			var skeleton := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
			if skeleton != null and skeleton.has_meta(RetargetedBody.REST_TURN):
				placement = skeleton.get_meta(RetargetedBody.REST_TURN)
		var walker: Node = visual
		while walker != null and walker != body:
			var spatial := walker as Node3D
			if spatial != null:
				placement = spatial.transform * placement
			walker = walker.get_parent()
		var box: AABB = placement * visual.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds

static func build_capsule(view: EntityView, material: StandardMaterial3D) -> void:
	var body := MeshInstance3D.new()
	var capsule := ShapeLibrary.make_capsule(0.22, 1.15)
	body.mesh = capsule
	body.material_override = material
	body.position.y = 0.78
	view.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := ShapeLibrary.make_sphere(0.18, 0.36)
	head.mesh = sphere
	head.material_override = material
	head.position.y = 1.52
	view.add_child(head)

## Works out which of this model's clips answers each pose. Done once on load rather than
## on every play, and it is what lets one pose name drive packs that agree on nothing.
static func bind_clips(view: EntityView) -> void:
	view.clips.clear()
	var available: Dictionary[String, String] = available_clips(view.animator.get_animation_list())
	for row: Array in EntityView.POSE_CLIPS:
		var found: String = row_clip(row, available)
		if not found.is_empty():
			view.clips[str(row[0])] = found
	var named: Dictionary[String, String] = view.clips.duplicate()
	for pose: String in EntityView.POSE_FALLBACK:
		var floored: bool = pose in ["bashed", "down"]
		var lenders: Dictionary[String, String] = named if floored else view.clips
		var fallback: String = EntityView.POSE_FALLBACK[pose]
		var tried: Array[String] = [pose]
		while not view.clips.has(pose) and not fallback.is_empty() and not fallback in tried \
				and (not floored or fallback in EntityView.LYING_POSES):
			if lenders.has(fallback):
				view.clips[pose] = lenders[fallback]
			tried.append(fallback)
			fallback = str(EntityView.POSE_FALLBACK.get(fallback, ""))
	view.action_clips.clear()
	view.variants.clear()
	for row: Array in EntityView.ACTION_CLIPS:
		var found_clip: String = row_clip(row, available)
		if not found_clip.is_empty():
			view.action_clips[str(row[0])] = found_clip
		if str(row[0]) in EntityView.ROTATING:
			var found: Array[String] = []
			for index: int in range(1, row.size()):
				var clip: String = str(available.get(str(row[index]), ""))
				if not clip.is_empty() and not clip in found:
					found.append(clip)
			if found.size() > 1:
				view.variants[str(row[0])] = found
	view.recoveries.clear()
	for clip: String in view.action_clips.values():
		var bare: String = clip.get_file().split("|")[-1].to_lower()
		if available.has(bare + "_rec"):
			view.recoveries[clip] = available[bare + "_rec"]
	for found: Array in view.variants.values():
		for clip: Variant in found:
			var bare: String = str(clip).get_file().split("|")[-1].to_lower()
			if available.has(bare + "_rec"):
				view.recoveries[str(clip)] = available[bare + "_rec"]
	view.transitions.clear()
	for row: Array in EntityView.TRANSITIONS:
		var clip: String = str(available.get(str(row[2]), ""))
		if clip.is_empty():
			continue
		var length: float = view.animator.get_animation(clip).length
		var row_from: float = TypedRead.num_of(row[3])
		var row_to: float = TypedRead.num_of(row[4])
		var from: float = row_from if row_from >= 0.0 else length
		var to: float = row_to if row_to >= 0.0 else length
		view.transitions["%s>%s" % [row[0], row[1]]] = [clip, from, to]

static func available_clips(names: PackedStringArray) -> Dictionary[String, String]:
	var available: Dictionary[String, String] = {}
	for clip: String in names:
		var bare: String = clip.get_file().split("|")[-1].to_lower()
		if not available.has(bare):
			available[bare] = clip
	for bare: String in available.keys():
		var cut: int = bare.find("_")
		if cut > 0 and cut < bare.length() - 1 and not available.has(bare.substr(cut + 1)):
			available[bare.substr(cut + 1)] = available[bare]
	return available

static func row_clip(row: Array, available: Dictionary[String, String]) -> String:
	for index: int in range(1, row.size()):
		if available.has(str(row[index])):
			return available[str(row[index])]
	return ""

static func fall_by_death(view: EntityView) -> void:
	view.fall_clip = ""
	view.fader.forget_fall()
	if view.animator == null or view.clips.has("down") or view.clips.has("bashed"):
		return
	var clip: String = str(view.action_clips.get("die", ""))
	if clip.is_empty():
		return
	view.fall_clip = clip
	view.action_clips["knockdown"] = clip
	view.variants.erase("knockdown")
	var length: float = view.animator.get_animation(clip).length
	for up: String in ["idle", "sit", "rest", "sleep"]:
		for lying: String in ["down", "bashed"]:
			view.transitions["%s>%s" % [up, lying]] = [clip, 0.0, length]
			view.transitions["%s>%s" % [lying, up]] = [clip, length, 0.0]

## Takes a creature's own names for what it does, state or action to clip name (appearance["clips"]),
## over what bind_clips() found. A name the body has no clip by is ignored.
static func override_clips(view: EntityView, overrides: Dictionary) -> void:
	if view.animator == null:
		return
	var available: Dictionary[String, String] = {}
	for clip: String in view.animator.get_animation_list():
		available[clip.get_file().split("|")[-1].to_lower()] = clip
	for key: Variant in overrides:
		var clip: String = str(available.get(str(overrides[key]).to_lower(), ""))
		if clip.is_empty():
			continue
		var name: String = str(key)
		view.own_clips[name] = clip
		var is_action: bool = EntityView.ACTION_CLIPS.any(func(row: Array) -> bool: return str(row[0]) == name)
		if is_action and name != "die":
			view.action_clips[name] = clip
			# A creature's own clip is its only one.
			view.variants.erase(name)
		else:
			view.clips[name] = clip
			if name != "die" and not name in ["sleep", "bashed", "down"]:
				RetargetedBody.set_clip_loop(view.animator, clip, true)
			if name == "die":
				view.action_clips["die"] = clip
	view.actions.resume()
