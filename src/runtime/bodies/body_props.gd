extends RefCounted

# Small things a figure carries or wears, built from primitives and hung on its bones: a staff in
# the right hand, a wide-brimmed hat, a light in the left hand, a crown or a circlet, a cloak.
# They say who someone is where the body alone cannot -- a wizard is a man with a staff and a hat
# -- and the notable mobs choose which to give whom (appearance["accessories"]).
#
# Each prop hangs from a BoneAttachment3D, so it moves with the bone as the clips and poses move
# the body. It is shaped in the figure's own units, whatever scale the body was drawn at. A prop on
# the head or the back is placed by the skin at rest, which stands upright; a prop in a hand is
# placed the first time the body is drawn standing, because at rest the arms of most rigs are held
# out level, and a staff set upright there would lie flat once the arms came down.
#
# Nothing here gives off light: a lantern or a torch is an emissive, unshaded shape, never a light
# node, so that it cannot darken or wash out the map around it.

const WeaponKinds = preload("res://src/runtime/data/weapon_kinds.gd")
const KINDS: PackedStringArray = ["staff", "hat", "light", "crown", "circlet", "cloak"]
## How many times a body is drawn before a prop in its hand is placed.
const SETTLE_UPDATES: int = 4

## Where each kind hangs, as the bone names rigs give that place, best first: the humanoid
## profile's (every retargeted body; on a Standout 7 body the real head is spine.006, left under
## its own name), Quaternius's, UAL's own and Kenney's.
const RIGHT_HAND: Array = ["RightHand", "hand.R", "Wrist.R", "Hand.R", "hand_r", "arm-right"]
const LEFT_HAND: Array = ["LeftHand", "hand.L", "Wrist.L", "Hand.L", "hand_l", "arm-left"]
const HEAD: Array = ["spine.006", "Head", "head"]
const BACK: Array = ["UpperChest", "Chest", "Torso", "torso", "chest", "Spine"]
## The hips, where a light worn on the belt hangs (CarriedLight: a lantern or a gem on the belt).
const HIPS: Array = ["Hips", "hips", "pelvis", "Pelvis", "Root", "root"]
## The mount of the player's carried light (EntityView.set_carried_light()): one at a time, replaced as MUME lists the
## equipment again; any other prop's mount is "Worn_<kind>".
const CARRIED_MOUNT: String = "Worn_carried"
## The left forearm, where a shield is strapped (WeaponProps), by the same rigs' names.
const LEFT_FOREARM: Array = ["LeftLowerArm", "forearm.L", "Elbow.L", "LowerArm.L", "lowerarm_l"]

## Default colours, where the params give no "tint".
const WOOD: Color = WeaponKinds.WOOD
const FELT: Color = Color(0.34, 0.36, 0.40)
const GOLD: Color = Color(0.83, 0.66, 0.28)
const SILVER: Color = Color(0.78, 0.80, 0.84)
const CLOTH: Color = Color(0.24, 0.26, 0.22)
const FLAME: Color = Color(1.0, 0.62, 0.22)
const GLOW: Color = Color(1.0, 0.86, 0.52)
## A lantern's glass with no light in it.
const UNLIT_GLASS: Color = Color(0.2, 0.2, 0.18)
## Weapons' colours (WeaponKinds.tint_of()): worked iron, blackened iron, a leather grip, bone. They and WOOD are
## WeaponKinds' (data, which imports nothing), named here for the props.
const IRON: Color = WeaponKinds.IRON
const DARK_IRON: Color = WeaponKinds.DARK_IRON
const LEATHER: Color = WeaponKinds.LEATHER
const BONE: Color = WeaponKinds.BONE

## One material per colour, shared by every prop that asks for it (WeaponProps): set on the meshes
## themselves, so that a renderer compiling shaders ahead compiles each once, and two figures with
## the same weapon share every resource.
static var _shared: Dictionary[String, StandardMaterial3D] = {}

## Hangs a prop of `kind` on `skeleton`, which draws the body of `view`, a figure `height` tall.
## Returns the prop's root, or null when the kind is unknown or the body has no bone for it.
## `upright` answers whether the figure is standing now: a prop in a hand waits for that.
static func attach(view: Node3D, skeleton: Skeleton3D, kind: String, params: Dictionary, height: float,
		upright: Callable) -> Node3D:
	if skeleton == null or not kind in KINDS:
		return null
	var bone: int = -1
	match kind:
		"staff":
			bone = first_bone(skeleton, RIGHT_HAND)
		"light":
			bone = first_bone(skeleton, HIPS if str(params.get("at", "hand")) == "belt" else LEFT_HAND)
		"hat", "crown", "circlet":
			bone = first_bone(skeleton, HEAD)
		"cloak":
			bone = first_bone(skeleton, BACK)
	if bone < 0:
		return null
	var mount := BoneAttachment3D.new()
	mount.name = CARRIED_MOUNT if TypedRead.flag(params, "carried") else "Worn_%s" % kind
	mount.bone_name = skeleton.get_bone_name(bone)
	skeleton.add_child(mount)
	var prop := Node3D.new()
	prop.name = kind.capitalize()
	mount.add_child(prop)
	var unit: float = height
	var place: Transform3D = view_transform(skeleton, view)
	match kind:
		"staff":
			build_staff(prop, unit, params)
		"light":
			build_light(prop, unit, params)
		"hat":
			build_hat(prop, unit, params, head_of(skeleton, bone, place))
		"crown", "circlet":
			build_crown(prop, unit, params, head_of(skeleton, bone, place), kind == "circlet" or str(params.get("style", "")) == "circlet")
		"cloak":
			build_cloak(prop, unit, params, back_of(skeleton, bone, place, height))
	if kind == "staff" or kind == "light" and str(params.get("at", "hand")) != "belt":
		# Placed once the body is first seen standing: see the note at the top. The handler is kept
		# on the prop, which it finds itself on to disconnect: a lambda captures a copy of a local, not
		# the local itself. Kept in an array the lambda captured, as it was, the two held each other
		# for good once the figure went before it was ever seen standing, and with them the script
		# (animation_smoke's "ObjectDB instances were leaked at exit"); the prop is freed with the body.
		prop.visible = false
		# The first few updates may still show the rest pose, before the clip or the retarget has
		# posed the body; they are let pass.
		var updates: Array[int] = [0]
		var handler: Callable = func() -> void:
			if not is_instance_valid(prop) or not is_instance_valid(skeleton):
				return
			updates[0] += 1
			if updates[0] < SETTLE_UPDATES or (upright.is_valid() and not TypedRead.flag_of(upright.call())):
				return
			var bone_view: Transform3D = view_transform(skeleton, view) * skeleton.get_bone_global_pose(bone)
			prop.transform = bone_view.affine_inverse() * hand_goal(skeleton, bone, bone_view, view, unit, kind)
			prop.visible = true
			var settle: Callable = prop.get_meta(&"settle")
			prop.remove_meta(&"settle")
			# The engine's own drop of a BoneAttachment3D's connection does not find it in a release build's
			# export (the same defect the focus_entered/tree_exited and Skeleton3D ones come from): ask the
			# signal for the connections it has, and drop the one that is there.
			for connection: Dictionary in skeleton.get_signal_connection_list(&"skeleton_updated"):
				if connection["callable"] == settle:
					skeleton.disconnect(&"skeleton_updated", settle)
		prop.set_meta(&"settle", handler)
		skeleton.skeleton_updated.connect(handler)
	else:
		# The builder placed it in the figure's space; the rest pose stands upright, and a head or a
		# back barely turns from it standing.
		var bone_rest: Transform3D = place * skeleton.get_bone_global_rest(bone)
		prop.transform = bone_rest.affine_inverse() * prop.transform
	return mount

static func first_bone(skeleton: Skeleton3D, names: Array) -> int:
	for name: Variant in names:
		var index: int = skeleton.find_bone(str(name))
		if index >= 0:
			return index
	return -1

## The skeleton's placement in the figure's space, walked up the tree so that it works before the
## figure is in the scene.
static func view_transform(skeleton: Skeleton3D, view: Node3D) -> Transform3D:
	var combined := Transform3D.IDENTITY
	var walker: Node = skeleton
	while walker != null and walker != view:
		var spatial := walker as Node3D
		if spatial != null:
			combined = spatial.transform * combined
		walker = walker.get_parent()
	return combined

## Where a prop held in the hand goes, in the figure's space, given the hand bone's pose there now:
## at the fist, a little beyond the wrist along the forearm, and upright whatever way the hand is
## turned.
static func hand_goal(skeleton: Skeleton3D, bone: int, bone_view: Transform3D, view: Node3D, unit: float,
		kind: String) -> Transform3D:
	var along := Vector3.DOWN
	var parent: int = skeleton.get_bone_parent(bone)
	if parent >= 0:
		var elbow: Vector3 = (view_transform(skeleton, view) * skeleton.get_bone_global_pose(parent)).origin
		if (bone_view.origin - elbow).length_squared() > 0.000001:
			along = (bone_view.origin - elbow).normalized()
	var grip: Vector3 = bone_view.origin + along * unit * 0.045
	if kind == "staff":
		# Its foot on the floor while the figure stands.
		return Transform3D(Basis.IDENTITY, Vector3(grip.x, 0.0, grip.z))
	return Transform3D(Basis.IDENTITY, grip)

## The head's skin at rest, in the figure's space: an AABB round every vertex its bone and those
## hanging from it carry most.
static func head_of(skeleton: Skeleton3D, bone: int, place: Transform3D) -> AABB:
	var found: AABB = skin_bounds(skeleton, place, func(carrier: int) -> bool:
		return RetargetedBody.hangs_from(skeleton, carrier, bone))
	return found

## The back's skin at rest, in the figure's space: the trunk from the hips to below the neck.
static func back_of(skeleton: Skeleton3D, bone: int, place: Transform3D, height: float) -> AABB:
	var neck: int = first_bone(skeleton, ["Neck", "spine.004", "Neck1", "neck"])
	var arms: PackedInt32Array = []
	for name: String in ["LeftShoulder", "RightShoulder", "shoulder.L", "shoulder.R"]:
		var index: int = skeleton.find_bone(name)
		if index >= 0:
			arms.append(index)
	var found: AABB = skin_bounds(skeleton, place, func(carrier: int) -> bool:
		if neck >= 0 and RetargetedBody.hangs_from(skeleton, carrier, neck):
			return false
		for arm: int in arms:
			if RetargetedBody.hangs_from(skeleton, carrier, arm):
				return false
		return carrier == bone or RetargetedBody.hangs_from(skeleton, bone, carrier))
	if found.size == Vector3.ZERO:
		found = AABB(Vector3(-0.15, 0.45, -0.12) * height, Vector3(0.3, 0.35, 0.24) * height)
	return found

## Every skinned vertex whose heaviest bone passes `carries`, at rest, placed by `place`.
static func skin_bounds(skeleton: Skeleton3D, place: Transform3D, carries: Callable) -> AABB:
	var bounds := AABB()
	var first: bool = true
	for node: Node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.skin == null or mesh.mesh == null or mesh.get_node_or_null(mesh.skeleton) != skeleton:
			continue
		var skin: Skin = mesh.skin
		var bones := PackedInt32Array()
		var at_rest: Array[Transform3D] = []
		for bind: int in range(skin.get_bind_count()):
			var index: int = skin.get_bind_bone(bind)
			if index < 0:
				index = skeleton.find_bone(str(skin.get_bind_name(bind)))
			bones.append(index)
			at_rest.append(skeleton.get_bone_global_rest(maxi(index, 0)) * skin.get_bind_pose(bind))
		for surface: int in range(mesh.mesh.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(mesh.mesh, surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if arrays[Mesh.ARRAY_BONES] == null or vertices.is_empty():
				continue
			var weighted: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per: int = floori(float(weighted.size()) / vertices.size())
			for vertex: int in range(vertices.size()):
				var heaviest: int = vertex * per
				for slot: int in range(vertex * per, vertex * per + per):
					if weights[slot] > weights[heaviest]:
						heaviest = slot
				var bind: int = weighted[heaviest]
				if bind >= bones.size() or bones[bind] < 0 or not TypedRead.flag_of(carries.call(bones[bind])):
					continue
				var at: Vector3 = place * (at_rest[bind] * vertices[vertex])
				if first:
					bounds = AABB(at, Vector3.ZERO)
					first = false
				else:
					bounds = bounds.expand(at)
	return bounds

static func material(tint: Color, glowing: bool = false) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = tint
	made.roughness = 0.8
	if glowing:
		made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		made.emission_enabled = true
		made.emission = tint
		made.emission_energy_multiplier = 1.6
	return made

## The shared material for `tint`: see _shared. Never to be changed by its taker.
static func shared_material(tint: Color, glowing: bool = false) -> StandardMaterial3D:
	var key: String = tint.to_html() + ("*" if glowing else "")
	if not _shared.has(key):
		_shared[key] = material(tint, glowing)
	return _shared[key]

static func piece(parent: Node3D, mesh: Mesh, at: Vector3, tint: Material) -> MeshInstance3D:
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.material_override = tint
	shape.position = at
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shape)
	return shape

## A tall, thin staff with a knob at the top, its foot at the prop's origin.
static func build_staff(prop: Node3D, unit: float, params: Dictionary) -> void:
	var tall: float = unit * TypedRead.num(params, "length", 1.05)
	var wood_tint: Color = params.get("tint", WOOD)
	var wood: Material = material(wood_tint)
	piece(prop, ShapeLibrary.make_cylinder(unit * 0.018, unit * 0.014, tall, 8, 1), Vector3(0.0, tall * 0.5, 0.0), wood)
	var knob := ShapeLibrary.make_sphere(unit * 0.034, unit * 0.06, 8, 4)
	var head: Material = wood
	if params.get("glow") is Color and TypedRead.flag(params, "lit", true):
		var glow: Color = params["glow"]
		head = material(glow, true)
	piece(prop, knob, Vector3(0.0, tall + unit * 0.015, 0.0), head)      # a staff used as light: its head glows (CarriedLight)

## A light held in the hand or hung on the belt: a torch, a short handle with a flame on it, a lantern hanging below
## the fist, or a gem glowing in its colour (a red ruby). Emissive and unshaded only.
static func build_light(prop: Node3D, unit: float, params: Dictionary) -> void:
	if str(params.get("at", "hand")) == "belt":
		prop.position = Vector3(unit * 0.1, -unit * 0.02, unit * 0.04)      # at the belt: on the hip's side, in front of the body (the figure's space at rest)
	var lit: bool = TypedRead.flag(params, "lit", true)      # not lit (snuffed, covered, out of oil: CarriedLight): the thing, dark
	if str(params.get("style", "torch")) == "gem":
		var gem_tint: Color = params.get("tint", GLOW)
		piece(prop, ShapeLibrary.make_sphere(unit * 0.018, unit * 0.036, 8, 4), Vector3.ZERO, material(gem_tint if lit else gem_tint.darkened(0.7), lit))
		return
	if str(params.get("style", "torch")) == "lantern":
		var frame: Material = material(Color(0.22, 0.2, 0.18))
		piece(prop, ShapeLibrary.make_cylinder(unit * 0.003, unit * 0.003, unit * 0.05, 4, 1), Vector3(0.0, -unit * 0.025, 0.0), frame)
		var cage := ShapeLibrary.make_box(Vector3(unit * 0.05, unit * 0.07, unit * 0.05))
		var glow_tint: Color = params.get("tint", GLOW)
		piece(prop, cage, Vector3(0.0, -unit * 0.09, 0.0), material(glow_tint, true) if lit else material(UNLIT_GLASS))
		var lid := ShapeLibrary.make_box(Vector3(unit * 0.06, unit * 0.012, unit * 0.06))
		piece(prop, lid, Vector3(0.0, -unit * 0.05, 0.0), frame)
		return
	piece(prop, ShapeLibrary.make_cylinder(unit * 0.009, unit * 0.012, unit * 0.22, 8, 1), Vector3(0.0, unit * 0.06, 0.0), material(WOOD))
	# The head of the torch, wrapped and burning, and its flame (FireView), which leaves its sparks behind
	# as it is carried.
	var flame_tint: Color = params.get("tint", FLAME)
	piece(prop, ShapeLibrary.make_cylinder(unit * 0.014, unit * 0.017, unit * 0.04, 8, 1), Vector3(0.0, unit * 0.17, 0.0), material(flame_tint, true) if lit else material(CLOTH))
	if not lit:
		return      # a torch snuffed: its wrapped head, no flame
	var fire: FireView = FireView.make("torch", unit * 0.07, unit * 0.17)
	fire.position = Vector3(0.0, unit * 0.175, 0.0)
	prop.add_child(fire)

## How wide a head is, from its skin at rest: half the lesser of its breadth and its depth, since
## ears (a goblin's reach 0.37 of its height from the middle) widen only the one. The skin a head
## carries may already be a hat -- the Standout 7 Wizard wears a brim as wide as its shoulders --
## and a hat sized to that covers the whole figure, so such a body is not given one.
static func head_radius(head: AABB, unit: float) -> float:
	if head.size == Vector3.ZERO:
		return unit * 0.08
	return minf(head.size.x, head.size.z) * 0.5

## A wide-brimmed, pointed hat set down on the top of the head.
static func build_hat(prop: Node3D, unit: float, params: Dictionary, head: AABB) -> void:
	var felt_tint: Color = params.get("tint", FELT)
	var felt: Material = material(felt_tint)
	var radius: float = head_radius(head, unit)
	var top: float = head.end.y if head.size != Vector3.ZERO else unit
	var centre := Vector3(head.get_center().x, top - radius * 0.35, head.get_center().z) if head.size != Vector3.ZERO \
		else Vector3(0.0, top - radius * 0.35, 0.0)
	prop.position = centre
	piece(prop, ShapeLibrary.make_cylinder(radius * 1.6, radius * 1.6, unit * 0.008, 16, 1), Vector3.ZERO, felt)
	var tall: float = unit * TypedRead.num(params, "tall", 0.26)
	var cone: MeshInstance3D = piece(prop, ShapeLibrary.make_cylinder(radius * 0.9, unit * 0.006, tall, 12, 1), Vector3(0.0, tall * 0.5, 0.0), felt)
	# The tip droops back a little, as a soft hat's does.
	cone.rotation.x = -0.12

## A crown -- a band with points -- or a plain circlet, round the head a little below its top.
static func build_crown(prop: Node3D, unit: float, params: Dictionary, head: AABB, plain: bool) -> void:
	var metal_tint: Color = params.get("tint", SILVER if plain else GOLD)
	var metal: Material = material(metal_tint)
	var radius: float = head_radius(head, unit)
	var top: float = head.end.y if head.size != Vector3.ZERO else unit
	prop.position = Vector3(head.get_center().x, top - radius * 0.55, head.get_center().z) if head.size != Vector3.ZERO \
		else Vector3(0.0, top - radius * 0.55, 0.0)
	var band := ShapeLibrary.make_torus(radius * (0.96 if plain else 0.94), radius * (1.03 if plain else 1.06), 24, 6)
	piece(prop, band, Vector3.ZERO, metal)
	if plain:
		return
	for index: int in range(6):
		var angle: float = TAU * float(index) / 6.0
		var point: MeshInstance3D = piece(prop, ShapeLibrary.make_cylinder(radius * 0.1, 0.0, radius * 0.32, 4, 1),
			Vector3(sin(angle) * radius, radius * 0.16, cos(angle) * radius), metal)
		point.rotation.y = angle

## A cloak hanging from the shoulders down the back, a plane drawn from both sides.
static func build_cloak(prop: Node3D, unit: float, params: Dictionary, back: AABB) -> void:
	var cloth_tint: Color = params.get("tint", CLOTH)
	var cloth := material(cloth_tint)
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var width: float = back.size.x * 1.1
	var top: float = back.end.y
	var bottom: float = unit * TypedRead.num(params, "hem", 0.2)
	var length: float = maxf(top - bottom, unit * 0.2)
	var sheet := ShapeLibrary.make_quad(Vector2(width, length))
	prop.position = Vector3(back.get_center().x, top, back.position.z - unit * 0.012)
	var hang: MeshInstance3D = piece(prop, sheet, Vector3(0.0, -length * 0.5, 0.0), cloth)
	# It falls away from the back towards the hem rather than clinging to it.
	prop.rotation.x = 0.1
	hang.rotation.y = PI
