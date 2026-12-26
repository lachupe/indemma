extends RefCounted

# A weapon in a figure's hand, a shield on its forearm, something held in its other hand: hung on
# the body's bones like BodyProps' props, and chosen from what MUME calls it (WeaponKinds).
#
# Each hangs from a BoneAttachment3D -- Worn_weapon on the right hand (a bow in the left, which is
# the hand that holds one), Worn_shield on the left forearm, Worn_offhand in the left hand -- with
# its place on the bone worked out once, from the body at rest, and never again: the attachment
# carries it through every clip, so nothing runs per frame (but the left hand's reach for a
# two-hander's grip, below, which does while one is in hand) and nothing waits for the body to stand.
# At rest the hand is measured rather than trusted, since every rig turns its hand bone its own way:
# the forearm's line (or the hand's, to the middle finger, where the rig has fingers) and the
# thumb's side of the fist (the knuckle row where it has fingers, else straight ahead, where the
# thumbs of a body standing with its arms out point). A blade leaves the fist on the thumb's side
# with its edge along the forearm, the hammer grip the library's sword clips are authored for; a
# spear or a staff is held a third of the way up its shaft, a two-hander further up its grip.
#
# A weapon held in both hands hangs from the right hand, and the left closes on the grip below it. The
# library has no clip that does that: KayKit's two-handed clips hold the wrists 0.45 to 0.65 of the
# figure's height apart, and a runtime reach from them (a TwoBoneIK3D, tried on 2026-09-30) fell 0.2 to
# 0.4 of the height short, because the grip was simply beyond the left arm. So the grip is made in two
# steps. The guard and the heavy blows are baked with the left hand on the grip on the library's own rig
# (RetargetedBody.grip_clip(), the Grip_* clips), bringing the grip in where it was out of reach; carried
# to a body by the retarget, the left wrist lands 0.04 to 0.17 of the height from where it belongs,
# the same offset through the whole clip, from the body's proportions. GripReach, on the body, closes
# that last stretch -- and the whole of it in every other clip the figure plays with the weapon in hand
# (a parry, a hit, a dodge, a walk), bringing the grip in before the body where the left arm cannot
# reach it (docs/current/assets-and-models.md, "Weapons").
#
# The model is, first that exists: the name's own (data/weapons.json "models", keyed by
# WeaponKinds.clean()), the kit's for the kind, then for its class ("kits", one picked by the name,
# so that one name keeps one model), or else a stand-in built here from a few primitives. The
# models in data/weapons.json are normalised by whoever adds them: the origin at the grip, +Y along
# the blade or haft to the tip, +X the edge, 1.0 long; a shield's origin at its centre, its face
# +Z, 1.0 across; a bow's grip at the origin, its limbs along +Y and -Y, the string towards -Z; a
# crossbow's stock along +Y from the grip to the prod, its top +Z. The stand-ins are built the same.
#
# Cost: meshes and materials are shared by every figure (a static cache of each), the materials
# set on the meshes themselves and never as an override, so that a renderer compiling shaders
# ahead compiles each once. No shadows, no light, and no script but a two-hander's GripReach.

const BodyProps = preload("res://src/runtime/bodies/body_props.gd")
const WeaponKinds = preload("res://src/runtime/data/weapon_kinds.gd")

const DATA_PATH: String = "res://data/weapons.json"
## Which mount each slot hangs from.
const MOUNTS: Dictionary[String, String] = {"weapon": "Worn_weapon", "shield": "Worn_shield",
	"offhand": "Worn_offhand"}
## Of an evil bearer's weapons of a kind that has models of that side (data/weapons.json "named_only" rows with
## `side`), one name in this many takes one of them; the others keep the kit's (model_path()).
const EVIL_ONE_IN: int = 2
## How long the left hand's reach for a two-hander's grip takes to come in or go (GripReach).
const GRIP_FADE: float = 0.15
## How far an arm holding the grip is let straighten, as a share of its length, and how many times the
## grip is brought in for the left arm and back for the right to find where both hands reach it.
const GRIP_STRETCH: float = 0.97
const GRIP_TRIES: int = 4
## Where a grip out of the left arm's reach is brought towards: from the left shoulder, to the body's left,
## up and ahead, in the left arm's length -- low before the chest, towards the middle.
const GRIP_HOLD: Vector3 = Vector3(-0.26, -0.5, 0.64)
## Where the fist closes, beyond the wrist along the hand, as a share of the figure's height.
const FIST: float = 0.04
## How far out from the forearm a shield sits, as a share of the figure's height.
const SHIELD_OFF: float = 0.035
## How much further up its grip a weapon held in both hands is held, as a share of its length.
const TWO_HANDED_GRIP: float = 0.1
## Kinds held by a hilt below a guard, where their origin is; and how far below the guard the fist's
## middle is, as a share of the figure's height.
const BLADES: PackedStringArray = ["sword", "greatsword", "dagger", "curved", "rapier"]
const GUARD_CLEAR: float = 0.03
## The profile's finger bones, by side, that say which way a hand is turned.
const FINGERS: Dictionary[String, Array] = {
	"Right": ["RightMiddleProximal", "RightIndexProximal", "RightLittleProximal", "RightThumbProximal"],
	"Left": ["LeftMiddleProximal", "LeftIndexProximal", "LeftLittleProximal", "LeftThumbProximal"],
}
## A bowstring and a banner's cloth.
const STRING: Color = Color(0.68, 0.64, 0.54)
const BANNER: Color = Color(0.3, 0.13, 0.1)

## data/weapons.json as read, once.
static var _data: Dictionary = {}
static var _data_read: bool = false
## Meshes by their shape and colour, and models by path: shared by every figure.
static var _meshes: Dictionary[String, Mesh] = {}
## Paths that failed to load, not tried again.
static var _broken: Dictionary[String, bool] = {}

## Keeps a body's left hand on the grip of a weapon held in both hands, in whatever clip it plays: the guard
## and the heavy blows (the Grip_* clips, RetargetedBody.GRIP_CLIPS, which already bring it close), and the
## parry, the hits taken, the dodge and the gaits, whose left arm is somewhere else altogether. A two-bone
## reach of the left arm, run after the retarget, towards RetargetedBody.GRIP_GAP of the height below the
## right wrist along the weapon, its elbow down and out as the chest turns (RetargetedBody.GRIP_ELBOW, the
## bake's) and the hand turned as the right hand is, mirrored, so the fists close one above the other.
## Where the grip is beyond the left arm -- the Standout 7 bodies' arms are a quarter of their height, the
## library's a third, and a clip made for one hand leaves the weapon out at the right hip -- the grip is
## first brought in, towards a point low before the chest (GRIP_HOLD), the right arm reaching to hold it
## there, turned as the clip turns it (GRIP_TRIES): the weapon keeps its line -- in a fight; carried out of
## one (`carries`) it swings up with the arm, upright before the body. `holds` says when two hands
## on the weapon would be wrong (BodyWeapons.both_hands()); the reach fades in and out with it (GRIP_FADE),
## and comes in afresh with each weapon hung.
class GripReach extends SkeletonModifier3D:
	## Asks whether both hands hold the weapon now; with none they always do.
	var holds: Callable
	## Asks whether the weapon is carried, out of a fight (below); with none it never is.
	var carries: Callable
	## The weapon, placed against its bone as the mount places it.
	var prop: Node3D
	var mount_bone: int = -1
	## The arms: upper arm, forearm and hand, left and right; and the chest they hang from.
	var left: PackedInt32Array = []
	var right: PackedInt32Array = []
	var chest: int = -1
	## The gap between the wrists along the weapon, in the skeleton's units.
	var gap: float = 0.0
	## At rest, in the skeleton's space: how the chest and the right hand are turned, how the left hand is
	## turned when it mirrors the right, which way the left elbow points, where the grip is brought towards,
	## from the left shoulder, in the left arm's length.
	var chest_rest: Basis
	var right_rest: Basis
	var left_mirrored: Basis
	var elbow: Vector3
	var hold: Vector3
	## How far into the reach it is, 0 to 1.
	var weight: float = 0.0
	## How far the weapon is carried rather than held as its clip holds it, 0 to 1.
	var carry: float = 0.0
	## How far the left wrist was from the grip in the last frame, in the skeleton's units, for tests.
	var short: float = 0.0

	func _process_modification_with_delta(delta: float) -> void:
		var skeleton: Skeleton3D = get_skeleton()
		if skeleton == null or prop == null or not is_instance_valid(prop):
			return
		var wanted: bool = not holds.is_valid() or TypedRead.flag_of(holds.call())
		weight = move_toward(weight, 1.0 if wanted else 0.0, delta / GRIP_FADE)
		if weight <= 0.0:
			return
		var line: Vector3 = (skeleton.get_bone_global_pose(mount_bone) * prop.transform).basis.y.normalized()
		var turn: Basis = skeleton.get_bone_global_pose(chest).basis.orthonormalized() * chest_rest.inverse()
		var left_shoulder: Vector3 = skeleton.get_bone_global_pose(left[0]).origin
		var right_shoulder: Vector3 = skeleton.get_bone_global_pose(right[0]).origin
		var left_long: float = arm_length(skeleton, left) * GRIP_STRETCH
		var right_long: float = arm_length(skeleton, right) * GRIP_STRETCH
		var hand: Transform3D = skeleton.get_bone_global_pose(right[2])
		var held: Vector3 = hand.origin
		# Where the right wrist can hold the grip with the left hand on it too: brought in towards the
		# hold before the chest until the left arm reaches it, and back within the right arm's reach, in turn.
		# Out of a fight the weapon is carried (`carries`): it swings up with the arm, about the shoulder, as the
		# hand is brought from the hip to the front, where a haft that pointed ahead beside the hip would
		# otherwise run through the legs. In a fight it keeps the line its clip gives it: a parry stays a
		# parry, and the Grip_* clips what they were baked as.
		carry = move_toward(carry, 1.0 if carries.is_valid() and TypedRead.flag_of(carries.call()) else 0.0, delta / GRIP_FADE)
		var towards: Vector3 = left_shoulder + turn * hold * (left_long / GRIP_STRETCH)
		var wrist: Vector3 = held
		var swung := Basis.IDENTITY
		for _try: int in range(GRIP_TRIES):
			var goal: Vector3 = wrist - swung * line * gap
			if goal.distance_to(left_shoulder) > left_long:
				wrist += into_reach(goal, towards, left_shoulder, left_long)
			if wrist.distance_to(right_shoulder) > right_long:
				wrist = right_shoulder + (wrist - right_shoulder).normalized() * right_long
			swung = Basis(Quaternion.IDENTITY.slerp(
				RetargetedBody.shortest_arc(held - right_shoulder, wrist - right_shoulder), carry))
		if not wrist.is_equal_approx(held):
			reach(skeleton, right, wrist, skeleton.get_bone_global_pose(right[1]).origin - right_shoulder,
				swung * hand.basis)
			hand = skeleton.get_bone_global_pose(right[2])
			line = (skeleton.get_bone_global_pose(mount_bone) * prop.transform).basis.y.normalized()
		var grip: Vector3 = hand.origin - line * gap
		reach(skeleton, left, grip, turn * elbow, hand.basis.orthonormalized() * right_rest.inverse() * left_mirrored)
		short = skeleton.get_bone_global_pose(left[2]).origin.distance_to(grip)

	## The step that takes `from`, out of an arm's reach (`long` from `shoulder`), into it along the way to
	## `towards`, which is within it; straight at the shoulder where it is not.
	static func into_reach(from: Vector3, towards: Vector3, shoulder: Vector3, long: float) -> Vector3:
		var way: Vector3 = towards - from
		var out: Vector3 = from - shoulder
		var a: float = way.length_squared()
		var b: float = out.dot(way)
		var root: float = b * b - a * (out.length_squared() - long * long)
		if a < 0.0000001 or root < 0.0 or towards.distance_to(shoulder) >= long:
			return -out.normalized() * (out.length() - long)
		return way * clampf((-b - sqrt(root)) / a, 0.0, 1.0)

	## The length of an arm, shoulder to elbow to wrist, as posed.
	static func arm_length(skeleton: Skeleton3D, arm: PackedInt32Array) -> float:
		var shoulder: Vector3 = skeleton.get_bone_global_pose(arm[0]).origin
		var bend: Vector3 = skeleton.get_bone_global_pose(arm[1]).origin
		return shoulder.distance_to(bend) + bend.distance_to(skeleton.get_bone_global_pose(arm[2]).origin)

	## Turns `arm` so its wrist reaches for `goal`, as far as it goes, by `weight`: the elbow bent towards
	## `pole` (the way it is bent now where that says nothing), the hand turned to `turned`.
	func reach(skeleton: Skeleton3D, arm: PackedInt32Array, goal: Vector3, pole: Vector3, turned: Basis) -> void:
		var shoulder: Transform3D = skeleton.get_bone_global_pose(arm[0])
		var bend: Transform3D = skeleton.get_bone_global_pose(arm[1])
		var wrist: Transform3D = skeleton.get_bone_global_pose(arm[2])
		var first_long: float = shoulder.origin.distance_to(bend.origin)
		var second_long: float = bend.origin.distance_to(wrist.origin)
		var toward: Vector3 = goal - shoulder.origin
		if toward.length_squared() < 0.0000001 or first_long < 0.00001 or second_long < 0.00001:
			return
		var distance: float = clampf(toward.length(), absf(first_long - second_long) + 0.0001,
			(first_long + second_long) * 0.999)
		toward = toward.normalized()
		pole -= toward * pole.dot(toward)
		if pole.length_squared() < 0.0000001:
			pole = bend.origin - shoulder.origin
			pole -= toward * pole.dot(toward)
			if pole.length_squared() < 0.0000001:
				return
		pole = pole.normalized()
		var along: float = (first_long * first_long - second_long * second_long + distance * distance) / (2.0 * distance)
		var bent: Vector3 = shoulder.origin + toward * along + pole * sqrt(maxf(first_long * first_long - along * along, 0.0))
		var new_shoulder: Transform3D = shoulder
		new_shoulder.basis = Basis(RetargetedBody.shortest_arc(bend.origin - shoulder.origin, bent - shoulder.origin)) * shoulder.basis
		var new_elbow: Transform3D = new_shoulder * (shoulder.affine_inverse() * bend)
		var now: Vector3 = (new_elbow * (bend.affine_inverse() * wrist)).origin
		new_elbow.basis = Basis(RetargetedBody.shortest_arc(now - new_elbow.origin,
			shoulder.origin + toward * distance - new_elbow.origin)) * new_elbow.basis
		var parent: int = skeleton.get_bone_parent(arm[0])
		var above: Transform3D = skeleton.get_bone_global_pose(parent) if parent >= 0 else Transform3D.IDENTITY
		var turns: Array[Quaternion] = [
			(above.affine_inverse() * new_shoulder).basis.orthonormalized().get_rotation_quaternion(),
			(new_shoulder.affine_inverse() * new_elbow).basis.orthonormalized().get_rotation_quaternion(),
			(new_elbow.basis.orthonormalized().inverse() * turned.orthonormalized()).get_rotation_quaternion(),
		]
		for index: int in range(3):
			var was: Quaternion = skeleton.get_bone_pose_rotation(arm[index])
			skeleton.set_bone_pose_rotation(arm[index], was.slerp(turns[index], weight))

## Hangs the thing in `slot` ("weapon", "shield", "offhand"), called `name` and of `kind`
## (WeaponKinds.kind_of(), or the kind of a class learnt from blows with no name), on `skeleton`,
## which draws the body of `view`, a figure `height` tall; `holds` and `carries` are asked each frame
## whether both hands hold a two-hander, and whether it is carried, out of a fight (GripReach). Returns the
## mount, or null where there is nothing to show (an unknown kind, a light, which stays BodyProps' torch) or
## no bone to hang it on. `side` is the bearer's ("evil" or ""): which models it may carry (model_path()).
static func attach(view: Node3D, skeleton: Skeleton3D, slot: String, name: String, kind: String, height: float,
		two_handed: bool, holds: Callable = Callable(), carries: Callable = Callable(), side: String = "") -> Node3D:
	if skeleton == null or not MOUNTS.has(slot):
		return null
	if slot == "shield" and (kind.is_empty() or kind == "shield"):
		# Whatever is worn as a shield is one, a smelly piece of worm hide included.
		kind = "shield"
	elif slot == "shield":
		# A staff used as a shield is still a staff, in the other hand.
		slot = "offhand"
	if kind.is_empty() or kind == "light" or not kind in WeaponKinds.KINDS:
		return null
	var left: bool = slot != "weapon" or kind == "bow"
	var hand: int = BodyProps.first_bone(skeleton, BodyProps.LEFT_HAND if left else BodyProps.RIGHT_HAND)
	var bone: int = hand
	if kind == "shield":
		bone = BodyProps.first_bone(skeleton, BodyProps.LEFT_FOREARM)
		if bone < 0:
			bone = hand
	if bone < 0 or hand < 0:
		return null
	var place: Transform3D = BodyProps.view_transform(skeleton, view)
	var goal: Transform3D = grip(skeleton, place, hand, bone, left, kind, name, height, two_handed, side)
	var mount := BoneAttachment3D.new()
	mount.name = str(MOUNTS.get(slot if kind != "shield" else "shield", "Worn_weapon"))
	mount.bone_name = skeleton.get_bone_name(bone)
	skeleton.add_child(mount)
	var prop := Node3D.new()
	prop.name = kind.capitalize()
	var bearer: WeakRef = weakref(view)
	if not add_model(prop, name, kind, side, dress_weapon.bind(bearer)):
		build(prop, name, kind)
		dress_weapon(prop, bearer)
	mount.add_child(prop)
	prop.transform = (place * skeleton.get_bone_global_rest(bone)).affine_inverse() * goal
	if slot == "weapon" and WeaponKinds.stance_of(kind, two_handed, false) == "heavy":
		add_grip(skeleton, prop, bone, place, height, holds, carries)
	return mount

## Hangs a GripReach on `skeleton` for `prop`, held in both hands, where the body has both arms and a chest
## by the profile's names (the library's bodies, which alone have the Grip_* clips).
static func add_grip(skeleton: Skeleton3D, prop: Node3D, bone: int, place: Transform3D, height: float,
		holds: Callable, carries: Callable) -> void:
	var reach := GripReach.new()
	for name: String in ["LeftUpperArm", "LeftLowerArm", "LeftHand"]:
		reach.left.append(skeleton.find_bone(name))
	for name: String in ["RightUpperArm", "RightLowerArm", "RightHand"]:
		reach.right.append(skeleton.find_bone(name))
	reach.chest = BodyProps.first_bone(skeleton, ["UpperChest", "Chest", "Spine"])
	if -1 in reach.left or -1 in reach.right or reach.chest < 0:
		reach.free()
		return
	reach.name = MOUNTS["weapon"] + "_grip"
	reach.prop = prop
	reach.mount_bone = bone
	reach.holds = holds
	reach.carries = carries
	reach.gap = RetargetedBody.GRIP_GAP * height / maxf(place.basis.get_scale().y, 0.000001)
	# The body at rest (GripReach's members).
	var up := Vector3.UP
	var head: int = skeleton.find_bone("Head")
	var hips: int = skeleton.find_bone("Hips")
	if head >= 0 and hips >= 0:
		up = (skeleton.get_bone_global_rest(head).origin - skeleton.get_bone_global_rest(hips).origin).normalized()
	var leftward: Vector3 = (skeleton.get_bone_global_rest(reach.left[0]).origin
		- skeleton.get_bone_global_rest(reach.right[0]).origin).normalized()
	var frame := Basis(leftward, up, leftward.cross(up).normalized())
	reach.elbow = frame * RetargetedBody.GRIP_ELBOW
	reach.hold = frame * GRIP_HOLD
	reach.chest_rest = skeleton.get_bone_global_rest(reach.chest).basis.orthonormalized()
	reach.right_rest = skeleton.get_bone_global_rest(reach.right[2]).basis.orthonormalized()
	var left_frame: Array = hand_frame(skeleton, Transform3D.IDENTITY, reach.left[2], true)
	var right_frame: Array = hand_frame(skeleton, Transform3D.IDENTITY, reach.right[2], false)
	var left_a: Vector3 = left_frame[1]
	var left_b: Vector3 = left_frame[2]
	var right_a: Vector3 = right_frame[1]
	var right_b: Vector3 = right_frame[2]
	var of_left := Basis(left_a, left_b, left_a.cross(left_b))
	var of_right := Basis(right_a, right_b, right_a.cross(right_b))
	reach.left_mirrored = (of_right.orthonormalized() * of_left.orthonormalized().inverse()) \
		* skeleton.get_bone_global_rest(reach.left[2]).basis.orthonormalized()
	skeleton.add_child(reach)

## Where the weapon goes on the body at rest, in the figure's space, sized: see the note at the top.
static func grip(skeleton: Skeleton3D, place: Transform3D, hand: int, bone: int, left: bool, kind: String,
		name: String, height: float, two_handed: bool, side: String = "") -> Transform3D:
	var frame: Array = hand_frame(skeleton, place, hand, left)
	var wrist: Vector3 = frame[0]
	var along: Vector3 = frame[1]
	var thumb: Vector3 = frame[2]
	var size: float = size_of(name, kind, side) * height
	var x: Vector3
	var y: Vector3
	var z: Vector3
	var at: Vector3 = wrist + along * FIST * height
	match kind:
		"bow":
			# Upright in the fist, its string towards the archer.
			y = thumb
			z = along
			x = y.cross(z)
		"crossbow":
			# Its stock along the forearm, like a pistol's, the prod ahead.
			y = along
			z = thumb
			x = y.cross(z)
		"shield":
			# Strapped along the forearm, its face turned out from the back of the hand.
			var dorsal: Vector3 = thumb.cross(along) if left else along.cross(thumb)
			z = dorsal.normalized()
			y = thumb
			x = y.cross(z)
			var elbow: Vector3 = (place * skeleton.get_bone_global_rest(bone)).origin
			at = (elbow.lerp(wrist, 0.55) if bone != hand else wrist) + z * SHIELD_OFF * height
		_:
			x = along
			y = thumb
			z = x.cross(y)
	if kind != "shield" and kind != "bow" and kind != "crossbow":
		at -= y * right_fist(kind, two_handed, size / height) * size
	return Transform3D(Basis(x.normalized() * size, y.normalized() * size, z.normalized() * size), at)

## Where the right fist closes on the weapon, along it from its origin, in its own length (`share` of
## the figure's height): a blade's a little below its guard, where the origin is; a haft's at the
## origin, or further up it where both hands hold it, to leave the other hand room below.
static func right_fist(kind: String, two_handed: bool, share: float) -> float:
	if kind in BLADES:
		return -GUARD_CLEAR / maxf(share, 0.01)
	return TWO_HANDED_GRIP if two_handed else 0.0

## The hand at rest, in the figure's space: [its wrist, the way along the hand, the thumb's side].
static func hand_frame(skeleton: Skeleton3D, place: Transform3D, hand: int, left: bool) -> Array:
	var wrist: Vector3 = (place * skeleton.get_bone_global_rest(hand)).origin
	var fingers: Array = FINGERS["Left" if left else "Right"]
	var along := Vector3.ZERO
	var middle: int = skeleton.find_bone(str(fingers[0]))
	if middle >= 0:
		along = (place * skeleton.get_bone_global_rest(middle)).origin - wrist
	var elbow: int = skeleton.get_bone_parent(hand)
	if along.length_squared() < 0.0000001 and elbow >= 0:
		along = wrist - (place * skeleton.get_bone_global_rest(elbow)).origin
	along = along.normalized() if along.length_squared() > 0.0000001 else Vector3.DOWN
	# The knuckle row, index to little finger, points to the thumb's side; the thumb itself sits too
	# far into the palm to say it alone, but says which way the row runs.
	var thumb := Vector3.ZERO
	var index: int = skeleton.find_bone(str(fingers[1]))
	var little: int = skeleton.find_bone(str(fingers[2]))
	if index >= 0 and little >= 0:
		var row: Vector3 = (place * skeleton.get_bone_global_rest(index)).origin \
			- (place * skeleton.get_bone_global_rest(little)).origin
		if row.length_squared() > 0.0000001 and absf(row.normalized().dot(along)) < 0.9:
			thumb = (row - along * row.dot(along)).normalized()
			var thumb_bone: int = skeleton.find_bone(str(fingers[3]))
			if thumb_bone >= 0 and ((place * skeleton.get_bone_global_rest(thumb_bone)).origin - wrist).dot(thumb) < 0.0:
				thumb = -thumb
	if thumb.length_squared() < 0.5:
		# No fingers: the thumbs of a body at rest, arms out and palms down, point ahead.
		var ahead := Vector3.BACK
		if absf(ahead.dot(along)) > 0.9:
			ahead = Vector3.UP
		thumb = (ahead - along * ahead.dot(along)).normalized()
	return [wrist, along, thumb]

## How big a thing of `kind` called `name` is, against its bearer's height: the length a model keeps
## for itself (data/weapons.json "lengths", by its path), or the name's (WeaponKinds.length_for()); a
## shield's breadth by the words that say how big it is. `side` is the bearer's (model_path()).
static func size_of(name: String, kind: String, side: String = "") -> float:
	var lengths: Dictionary = TypedRead.dict(data(), "lengths")
	var path: String = model_path(name, kind, side)
	if not path.is_empty() and lengths.has(path):
		return TypedRead.num_of(lengths[path])
	if kind != "shield":
		return WeaponKinds.length_for(name, kind)
	var words: PackedStringArray = WeaponKinds.clean(name).replace(",", " ").split(" ", false)
	var size: float = WeaponKinds.length_of(kind)
	if words.has("tower") or words.has("wall") or words.has("full"):
		return size * 1.6
	if words.has("buckler") or words.has("small"):
		return size * 0.72
	return size * (1.15 if words.has("large") else 1.0)

# -- Models ----------------------------------------------------------------------------

## data/weapons.json, or nothing where there is none: {"schema", "models", "kits"}.
static func data() -> Dictionary:
	if _data_read:
		return _data
	_data_read = true
	if not FileAccess.file_exists(DATA_PATH):
		return _data
	var parsed: Variant = JsonFile.read(DATA_PATH)
	if parsed is Dictionary:
		_data = parsed
	return _data

## The model for a thing of `kind` called `name`, or "" where only a stand-in will do. `side` is its bearer's:
## an "evil" bearer's weapon with no model of its own name is, for one name in EVIL_ONE_IN, one of the kind's
## models kept for that side (sided_models()), by the name's hash, so a name keeps its model in every evil hand;
## with any other side (the default, and every player's) nothing of a side is ever picked.
static func model_path(name: String, kind: String, side: String = "") -> String:
	var table: Dictionary = data()
	var cleaned: String = WeaponKinds.clean(name)
	var models: Dictionary = TypedRead.dict(table, "models")
	if not cleaned.is_empty() and usable(str(models.get(cleaned, ""))):
		return str(models[cleaned])
	if not side.is_empty():
		var sided: Array[String] = sided_models(kind, side)
		var pick: int = absi((cleaned if not cleaned.is_empty() else kind).hash())
		if not sided.is_empty() and (pick >> 3) % EVIL_ONE_IN == 0:
			var chosen: String = sided[(pick >> 5) % sided.size()]
			if usable(chosen):
				return chosen
	var kits_data: Variant = table.get("kits", {})
	if not kits_data is Dictionary:
		return ""
	var kits: Dictionary = kits_data
	# A kind given an empty row wants its stand-in rather than its class's model: MUME's staves are
	# plain oak, and the one staff in the packs is a wizard's, with an orb.
	var own: Variant = kits.get(kind)
	if own is Array:
		var own_row: Array = own
		if own_row.is_empty():
			return ""
	for key: String in [kind, WeaponKinds.class_of_kind(kind)]:
		var row: Array = TypedRead.arr_of(kits.get(key, []))
		if not row.is_empty():
			var picked: String = str(row[absi((cleaned if not cleaned.is_empty() else kind).hash()) % row.size()])
			if usable(picked):
				return picked
	return ""

## The models of `kind` kept for bearers of `side` alone: data/weapons.json "named_only" rows with that `side`
## and `kind`, in the file's order.
static func sided_models(kind: String, side: String) -> Array[String]:
	var found: Array[String] = []
	var named: Variant = data().get("named_only", {})
	if side.is_empty() or not named is Dictionary:
		return found
	var named_rows: Dictionary = TypedRead.dict_of(named)
	for path: String in named_rows:
		var row: Dictionary = TypedRead.dict_of(named_rows[path])
		if TypedRead.text(row, "side") == side and TypedRead.text(row, "kind") == kind:
			found.append(path)
	return found

static func usable(path: String) -> bool:
	return not path.is_empty() and not _broken.has(path) and ResourceLoader.exists(path)

static func dress_weapon(model: Node, bearer: WeakRef) -> void:
	if model is GeometryInstance3D:
		DrawReach.none(model as GeometryInstance3D)
	for node: Node in model.find_children("*", "GeometryInstance3D", true, false):
		DrawReach.none(node as GeometryInstance3D)
	var held: Variant = bearer.get_ref()
	if not held is EntityView:
		return
	var view: EntityView = held
	if view.is_ancestor_of(model):
		view.marks.refresh_equipment()

static func add_model(prop: Node3D, name: String, kind: String, side: String, dress: Callable) -> bool:
	var path: String = model_path(name, kind, side)
	if path.is_empty():
		return false
	var model: Node = KitLoad.instance(path, prop, dress)
	if not model is Node3D:
		if model != null:
			model.free()
		_broken[path] = true
		return false
	return true

## Loads, or builds, what these kinds are shown with ahead of their first use: the kit models, and
## the stand-ins' meshes in their plain colours.
static func warm(kinds: Array) -> void:
	for value: Variant in kinds:
		var kind: String = str(value)
		var path: String = model_path("", kind)
		if usable(path):
			KitLoad.ask(path)
		var scratch := Node3D.new()
		build(scratch, "", kind)
		scratch.free()

static func worn_models() -> PackedStringArray:
	var table: Dictionary = data()
	var paths: PackedStringArray = []
	for path: Variant in TypedRead.dict(table, "models").values():
		paths.append(str(path))
	for row: Variant in TypedRead.dict(table, "kits").values():
		for path: Variant in TypedRead.arr_of(row):
			paths.append(str(path))
	var named: Dictionary = TypedRead.dict(table, "named_only")
	for path: String in named:
		if not TypedRead.text(TypedRead.dict_of(named[path]), "side").is_empty():
			paths.append(path)
	return paths

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	var asked: Dictionary[String, bool] = {}
	for path: String in worn_models():
		if asked.has(path) or not usable(path):
			continue
		asked[path] = true
		var prop := Node3D.new()
		KitLoad.instance(path, prop)
		drawn.append({"piece": prop, "worn": true})
	for kind: String in WeaponKinds.KINDS:
		var prop := Node3D.new()
		build(prop, "", kind)
		drawn.append({"piece": prop, "worn": true})
	return drawn

# -- Stand-ins -------------------------------------------------------------------------
#
# Each is 1.0 long, pommel to point, its origin where a kit model's is (see build()), and built from a few shared shapes in
# the muted colours WeaponKinds.tint_of() gives: the working part in the name's metal or wood, the
# grip in leather, the haft in wood.

static func build(prop: Node3D, name: String, kind: String) -> void:
	var into := Node3D.new()
	into.name = "Shapes"
	prop.add_child(into)
	shapes(into, name, kind)
	# Built from the butt or the pommel; the origin goes where the kit models have it: a blade's at its
	# guard, a long haft's a third of the way up (WeaponKinds.grip_at()).
	into.position.y = -(0.035 if kind in BLADES else WeaponKinds.grip_at(kind))

static func shapes(prop: Node3D, name: String, kind: String) -> void:
	var tint: Color = WeaponKinds.tint_of(name, kind)
	match kind:
		"sword":
			blade(prop, tint, 0.13, 0.05, 0.2)
		"greatsword":
			blade(prop, tint, 0.2, 0.055, 0.26)
		"dagger":
			blade(prop, tint, 0.26, 0.09, 0.22)
		"curved":
			blade(prop, tint, 0.13, 0.062, 0.18, true)
		"rapier":
			blade(prop, tint, 0.14, 0.022, 0.15)
			piece(prop, sphere(0.045, tint), Vector3(0.0, 0.05, 0.0))
		"axe", "greataxe":
			var wood: Color = BodyProps.WOOD
			piece(prop, cylinder(0.02, 0.022, 0.95, wood), Vector3(0.0, 0.355, 0.0))
			var double: bool = kind == "greataxe"
			for side: float in ([1.0, -1.0] if double else [1.0]):
				piece(prop, box(Vector3(0.2, 0.15, 0.022), tint), Vector3(0.1 * side, 0.76, 0.0))
				piece(prop, box(Vector3(0.035, 0.24, 0.018), tint), Vector3(0.205 * side, 0.76, 0.0))
			if not double:
				# The back of a single head, a stub.
				piece(prop, box(Vector3(0.06, 0.07, 0.03), tint), Vector3(-0.04, 0.76, 0.0))
		"hammer":
			piece(prop, cylinder(0.02, 0.022, 0.9, BodyProps.WOOD), Vector3(0.0, 0.33, 0.0))
			piece(prop, box(Vector3(0.26, 0.13, 0.13), tint), Vector3(0.0, 0.8, 0.0))
			piece(prop, cylinder(0.0, 0.025, 0.07, tint, 4), Vector3(0.0, 0.9, 0.0))
		"mace":
			piece(prop, cylinder(0.018, 0.02, 0.82, BodyProps.WOOD), Vector3(0.0, 0.29, 0.0))
			piece(prop, cylinder(0.022, 0.022, 0.1, BodyProps.LEATHER), Vector3(0.0, -0.05, 0.0))
			piece(prop, sphere(0.09, tint), Vector3(0.0, 0.78, 0.0))
			piece(prop, box(Vector3(0.24, 0.15, 0.03), tint), Vector3(0.0, 0.78, 0.0))
			piece(prop, box(Vector3(0.03, 0.15, 0.24), tint), Vector3(0.0, 0.78, 0.0))
		"flail":
			piece(prop, cylinder(0.02, 0.022, 0.62, BodyProps.WOOD), Vector3(0.0, 0.19, 0.0))
			for link: int in range(3):
				piece(prop, sphere(0.02, BodyProps.DARK_IRON), Vector3(0.015 * (link + 1), 0.53 + 0.065 * link, 0.0))
			piece(prop, sphere(0.085, tint), Vector3(0.06, 0.78, 0.0))
			for spike: int in range(4):
				var angle: float = TAU * float(spike) / 4.0
				piece(prop, cylinder(0.0, 0.02, 0.06, tint, 4), Vector3(0.06 + cos(angle) * 0.09, 0.78 + sin(angle) * 0.09, 0.0),
					Vector3(0.0, 0.0, angle - PI * 0.5))
		"club":
			piece(prop, cylinder(0.075, 0.025, 1.0, tint), Vector3(0.0, 0.38, 0.0))
			piece(prop, sphere(0.045, tint), Vector3(0.05, 0.62, 0.0))
		"staff":
			piece(prop, cylinder(0.018, 0.02, 0.97, tint), Vector3(0.0, 0.465, 0.0))
			piece(prop, sphere(0.035, tint), Vector3(0.0, 0.96, 0.0))
		"spear", "polearm", "odd":
			var top: float = 0.86 if kind == "spear" else 0.82
			piece(prop, cylinder(0.015, 0.017, top + 0.02, BodyProps.WOOD), Vector3(0.0, (top - 0.02) * 0.5, 0.0))
			if kind == "odd":
				# The battle-standard: a pole with its cloth.
				piece(prop, box(Vector3(0.26, 0.3, 0.006), BANNER), Vector3(0.14, 0.72, 0.0))
				piece(prop, cylinder(0.0, 0.02, 0.1, tint, 6), Vector3(0.0, 0.88, 0.0))
				piece(prop, cylinder(0.006, 0.006, 0.3, BodyProps.WOOD), Vector3(0.14, 0.87, 0.0), Vector3(0.0, 0.0, PI * 0.5))
			else:
				piece(prop, cylinder(0.0, 0.03, 1.0 - top, tint, 6), Vector3(0.0, top + (1.0 - top) * 0.5, 0.0))
				piece(prop, cylinder(0.02, 0.02, 0.04, tint, 6), Vector3(0.0, top, 0.0))
			if kind == "polearm":
				piece(prop, box(Vector3(0.18, 0.16, 0.02), tint), Vector3(0.1, 0.8, 0.0))
				piece(prop, cylinder(0.0, 0.02, 0.1, tint, 4), Vector3(-0.06, 0.8, 0.0), Vector3(0.0, 0.0, PI * 0.5))
		"bow":
			for side: float in [1.0, -1.0]:
				piece(prop, cylinder(0.009, 0.014, 0.505, tint), Vector3(0.0, 0.25 * side, -0.04),
					Vector3(atan2(-0.08, 0.5) * side, 0.0, 0.0))
			piece(prop, cylinder(0.003, 0.003, 1.0, STRING, 4), Vector3(0.0, 0.0, -0.08))
			piece(prop, cylinder(0.018, 0.018, 0.1, BodyProps.LEATHER), Vector3.ZERO)
		"crossbow":
			piece(prop, box(Vector3(0.06, 0.9, 0.07), BodyProps.WOOD), Vector3(0.0, 0.35, 0.0))
			piece(prop, cylinder(0.014, 0.014, 0.7, BodyProps.IRON if tint == BodyProps.WOOD else tint), Vector3(0.0, 0.76, 0.0),
				Vector3(0.0, 0.0, PI * 0.5))
			piece(prop, cylinder(0.003, 0.003, 0.66, STRING, 4), Vector3(0.0, 0.66, 0.02), Vector3(0.0, 0.0, PI * 0.5))
		"sling":
			piece(prop, cylinder(0.006, 0.006, 0.8, tint, 4), Vector3(0.0, 0.4, 0.0))
			piece(prop, sphere(0.04, tint), Vector3(0.0, 0.82, 0.0))
		"whip":
			piece(prop, cylinder(0.02, 0.022, 0.22, BodyProps.DARK_IRON if tint == BodyProps.LEATHER else tint), Vector3.ZERO)
			# The lash, falling away in a curve.
			var at := Vector3(0.0, 0.11, 0.0)
			var turn: float = 0.0
			for segment: int in range(4):
				turn -= 0.35
				var reach := Vector3(-sin(turn), cos(turn), 0.0) * 0.2
				piece(prop, cylinder(0.01 - 0.0015 * segment, 0.011 - 0.0015 * segment, 0.2, tint, 5), at + reach * 0.5,
					Vector3(0.0, 0.0, turn))
				at += reach
		"shield":
			var words: PackedStringArray = WeaponKinds.clean(name).split(" ", false)
			var rim: Color = BodyProps.DARK_IRON if tint != BodyProps.DARK_IRON else BodyProps.IRON
			if words.has("tower") or words.has("wall") or words.has("full"):
				piece(prop, box(Vector3(0.62, 1.0, 0.05), tint), Vector3.ZERO)
				piece(prop, box(Vector3(0.06, 0.94, 0.02), rim), Vector3(0.0, 0.0, 0.03))
			else:
				piece(prop, cylinder(0.5, 0.5, 0.05, tint, 16), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0))
				piece(prop, torus(0.47, 0.52, rim), Vector3.ZERO, Vector3(PI * 0.5, 0.0, 0.0))
			piece(prop, sphere(0.09, rim), Vector3(0.0, 0.0, 0.03))

## A sword's kind: pommel, grip, guard and blade, `grip_long` of its length the grip, the blade
## `wide` across and the guard `guard` across; a curved one leans its blade towards the edge.
static func blade(prop: Node3D, tint: Color, grip_long: float, wide: float, guard: float, curved: bool = false) -> void:
	var metal: Color = BodyProps.DARK_IRON if tint != BodyProps.DARK_IRON else BodyProps.IRON
	piece(prop, sphere(0.024, metal), Vector3(0.0, -grip_long - 0.003, 0.0))
	piece(prop, cylinder(0.017, 0.017, grip_long + 0.02, BodyProps.LEATHER), Vector3(0.0, (0.02 - grip_long) * 0.5, 0.0))
	piece(prop, box(Vector3(guard, 0.024, 0.035), metal), Vector3(0.0, 0.035, 0.0))
	var top: float = 1.0 - grip_long - 0.027
	var tip: float = minf(0.1, top * 0.15)
	var long: float = top - 0.05 - tip
	var lean: float = -0.07 if curved else 0.0
	var shown: MeshInstance3D = piece(prop, box(Vector3(wide, long, 0.012), tint),
		Vector3(-sin(lean) * long * 0.5, 0.05 + long * 0.5, 0.0), Vector3(0.0, 0.0, lean))
	shown.name = "Blade"
	var point := Vector3(wide, tip, 0.012)
	piece(prop, shape("prism:%s" % point, tint, func() -> Mesh: return ShapeLibrary.make_prism(point)),
		Vector3(-sin(lean) * long, 0.05 + long + tip * 0.5, 0.0), Vector3(0.0, 0.0, lean * 2.0))

static func piece(parent: Node3D, mesh: Mesh, at: Vector3, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.position = at
	made.rotation = turn
	DrawReach.none(made)
	parent.add_child(made)
	return made

## The shared mesh called `key` in `tint`, made by `make` the first time.
static func shape(key: String, tint: Color, make: Callable) -> Mesh:
	var full: String = "%s|%s" % [key, tint.to_html()]
	if not _meshes.has(full):
		var made: Mesh = make.call()
		if made is PrimitiveMesh:
			(made as PrimitiveMesh).material = BodyProps.shared_material(tint)
		_meshes[full] = made
	return _meshes[full]

static func cylinder(top: float, bottom: float, tall: float, tint: Color, sides: int = 8) -> Mesh:
	return shape("cylinder:%s:%s:%s:%d" % [top, bottom, tall, sides], tint, func() -> Mesh:
		return ShapeLibrary.make_cylinder(bottom, top, tall, sides, 1))

static func box(size: Vector3, tint: Color) -> Mesh:
	return shape("box:%s" % size, tint, func() -> Mesh: return ShapeLibrary.make_box(size))

static func sphere(radius: float, tint: Color) -> Mesh:
	return shape("sphere:%s" % radius, tint, func() -> Mesh: return ShapeLibrary.make_sphere(radius, radius * 2.0, 8, 4))

static func torus(inner: float, outer: float, tint: Color) -> Mesh:
	return shape("torus:%s:%s" % [inner, outer], tint, func() -> Mesh: return ShapeLibrary.make_torus(inner, outer, 20, 4))
