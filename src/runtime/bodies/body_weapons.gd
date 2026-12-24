class_name BodyWeapons
extends RefCounted
# What a figure holds, moved out of EntityView (the architecture plan's phase 3): the weapon, shield and off-hand
# MUME names, the class learnt from blows, the stance and guard they make, the blow each intent plays, and the props
# hung on the body for them (WeaponProps). One per figure (EntityView.weapons), holding what it has in hand.
#
# What the figure holds comes from what MUME says: Room.Chars' `weapon` for everyone (RoomOccupants), the
# player's own Char.Equipment (RoomOccupants.set_player_equipment()). It is hung on the body
# (WeaponProps), chooses the guard it stands in while engaged (guard()) and the clip each blow plays
# (act_armed()). A figure MUME says nothing about stands and swings as it always did; a body with no
# hand keeps the stance and shows nothing in it.

## The one-shots that take the left hand off a two-hander (both_hands()): dying and falling, a spell's wind-up,
## release and loss, sitting down and getting up, the changes of pose (a "transition"), reaching into a chest or
## for a weapon, and a fidget, which folds the arms or talks with them.
const ONE_HANDED: PackedStringArray = ["die", "knockdown", "cast_start", "cast_release", "cast_break", "sit_down",
	"stand_up", "get_up", "transition", "interact", "draw", "sheathe", "fidget"]

## The figure this arms.
var view: EntityView
## What the figure has in hand (set_weapon(), set_shield(), set_offhand()), kept through EntityView.rebody(): the
## weapon's name as MUME gives it ("" for none), its kind (WeaponKinds.KINDS, the one a learnt class is shown as, or
## ""), held in both hands, and whether MUME says it fights bare-handed rather than saying nothing. `_learned` is the
## damage class taken from its blows where MUME never named its weapon (learn_class()).
var weapon_name: String = ""
var weapon_kind: String = ""
var _two_handed: bool = false
var _unarmed: bool = false
var _learned: String = ""
var shield_name: String = ""
var offhand_name: String = ""
## Whose side the body is on, from its appearance (CreatureCatalogue: an archetype's `side`): "evil" for the
## Shadow's own, "" for everyone else and for every player. It chooses among weapon models only (set_side()).
var side: String = ""

func _init(figure: EntityView) -> void:
	view = figure

## Takes the weapon MUME says the figure wields: its `name` as MUME writes it ("" for none), whether
## it is held in both hands, and `unarmed` where MUME says the figure fights bare-handed, as opposed
## to saying nothing. A name nothing recognises is shown as no weapon (WeaponKinds.kind_of()).
func set_weapon(name: String, two_handed: bool = false, unarmed: bool = false) -> void:
	var bare: bool = unarmed and name.is_empty()
	if name == weapon_name and two_handed == _two_handed and bare == _unarmed:
		return
	weapon_name = name
	_two_handed = two_handed
	_unarmed = bare
	# A class learnt from blows stands only while MUME still names nothing.
	if not name.is_empty() or bare:
		_learned = ""
	weapon_kind = EntityView.WeaponKinds.kind_of(name)
	if weapon_kind.is_empty():
		weapon_kind = EntityView.WeaponKinds.kind_of_class(_learned)
	hang_weapons()
	_regard()

## Takes what the figure wears as a shield, or "" for none.
func set_shield(name: String) -> void:
	if name == shield_name:
		return
	shield_name = name
	hang_weapons()
	_regard()

## Takes whose side the figure is on: "evil" for the Shadow's own (an archetype's `side` in the creature catalogue,
## which configure_creature() reads off the appearance), "" for anyone else. An evil bearer's weapon may be one of
## the demonic models of its kind (WeaponProps.model_path()); a player's body is never given a side.
func set_side(bearer_side: String) -> void:
	if bearer_side == side:
		return
	side = bearer_side
	hang_weapons()

## Takes what the figure holds in its other hand, or "" for nothing. A light is CarriedLight's (EntityView.set_carried_light()).
func set_offhand(name: String) -> void:
	if name == offhand_name:
		return
	offhand_name = name
	hang_weapons()

## The damage class of the weapon in hand (WeaponKinds.CLASSES), or "".
func weapon_class() -> String:
	return _learned if not _learned.is_empty() else EntityView.WeaponKinds.class_of_kind(weapon_kind)

## How the figure stands to fight: "unarmed", "sword", "heavy", "shield", "ranged", or "unknown"
## where MUME has said nothing of what it holds (WeaponKinds.stance_of()).
func stance() -> String:
	var shielded: bool = not shield_name.is_empty()
	if weapon_kind.is_empty() and _unarmed:
		return "shield" if shielded else "unarmed"
	return EntityView.WeaponKinds.stance_of(weapon_kind, _two_handed, shielded)

## Where MUME never named the weapon but a blow's `verb` names its class -- "X slashes you" -- the
## class is remembered and its model shown from then on. Not for one MUME says is bare-handed, nor
## for a body's own blows (a bite, a claw). Returns whether anything changed.
func learn_class(verb: String) -> bool:
	if _unarmed or not EntityView.WeaponKinds.kind_of(weapon_name).is_empty():
		return false
	var damage: String = EntityView.WeaponKinds.class_of_verb(verb)
	if not damage in EntityView.WeaponKinds.CLASSES or damage == _learned:
		return false
	_learned = damage
	weapon_kind = EntityView.WeaponKinds.kind_of_class(damage)
	hang_weapons()
	_regard()
	return true

## Plays what `intent` -- swing, parry, aim, shoot, draw, sheathe -- looks like with the weapon in hand
## and, for a swing, the blow's `verb`: the first of WeaponKinds.actions_for() the body has a clip
## for, and for a swing then attack and attack_unarmed (the other way round bare-handed), as a figure
## MUME says nothing about always swung. Returns whether anything plays (act()).
func act_armed(intent: String, verb: String = "") -> bool:
	var standing: String = stance()
	for action: String in EntityView.WeaponKinds.actions_for(intent, verb, weapon_kind, standing):
		if view.action_clips.has(action):
			return view.actions.act(action)
	if intent != "swing":
		return false
	var fallback: PackedStringArray = ["attack_unarmed", "attack"] if standing == "unarmed" else ["attack", "attack_unarmed"]
	for action: String in fallback:
		if view.action_clips.has(action):
			return view.actions.act(action)
	return false

## The guard the figure stands in while engaged, by its stance: behind its shield, with a weapon in
## both hands, a bow at the ready, the sword's; bare-handed the fists' where the body has one, and
## otherwise it stands. "" for none.
func guard() -> String:
	var standing: String = stance()
	if standing == "unarmed":
		return "combat_unarmed" if view.clips.has("combat_unarmed") else ""
	if standing == "ranged" and weapon_kind == "bow" and view.clips.has("combat_bow"):
		return "combat_bow"
	var wanted: String = {"shield": "combat_shield", "heavy": "combat_heavy", "ranged": "combat_ranged"}.get(standing, "combat")
	if view.clips.has(wanted):
		return wanted
	return "combat" if view.clips.has("combat") else ""

## Hangs what the figure holds on its body afresh: after a change, and on a new body (rebody()).
func hang_weapons() -> void:
	if view.skeleton == null:
		return
	for mount: String in EntityView.WeaponProps.MOUNTS.values():
		for child: Node in view.skeleton.get_children():
			if child.name == mount or String(child.name).begins_with(mount):
				view.skeleton.remove_child(child)
				child.queue_free()
	if UnseenLook.SKINS.has(view.finish):
		return
	# A spirit's material and the overlay go on whatever is new too.
	var was_spirit: bool = view.spirit
	if was_spirit:
		view.marks.set_spirit(false)
	EntityView.WeaponProps.attach(view, view.skeleton, "weapon", weapon_name, weapon_kind, view.figure_height(),
		_two_handed, both_hands, carried, side)
	if not shield_name.is_empty():
		EntityView.WeaponProps.attach(view, view.skeleton, "shield", shield_name, EntityView.WeaponKinds.kind_of(shield_name), view.figure_height(), false,
			Callable(), Callable(), side)
	if not offhand_name.is_empty():
		EntityView.WeaponProps.attach(view, view.skeleton, "offhand", offhand_name, EntityView.WeaponKinds.kind_of(offhand_name), view.figure_height(), false,
			Callable(), Callable(), side)
	if was_spirit:
		view.marks.set_spirit(true)
	if view.marks.overlaid():
		view.marks.lift_overlay()
		view.marks.refresh_overlay()
	view.fader.refresh()

## Whether both hands hold the two-hander now (WeaponProps.GripReach asks each frame). They do in every clip a
## figure on its feet plays -- standing, on guard, walking, swinging, parrying, struck, dodging -- but where two
## hands on the weapon would be wrong: dead or falling (a knockdown); down on the floor, sitting, resting,
## kneeling, or on the way down or up; swimming; holding or casting a spell, which the left hand does; something
## in the left hand (a shield, anything held); reaching for a thing, idling (ONE_HANDED); and in the saddle the
## left hand keeps the reins until the rider fights.
func both_hands() -> bool:
	if view.dead or view.casting or view.actions.acting in ONE_HANDED or not shield_name.is_empty() \
			or not offhand_name.is_empty() or view.swims():
		return false
	if view.target() == "ride":
		return view.engaged or view.saddle.fights_from_saddle(view.actions.acting)
	return not (view.target() in EntityView.FLOOR_POSES or EntityView.base(view.shown) in EntityView.FLOOR_POSES
		or view.shown == "die")

## Whether the two-hander is carried rather than fought with (WeaponProps.GripReach asks each frame): standing or
## walking with nothing under way and nobody to fight.
func carried() -> bool:
	return view.actions.acting.is_empty() and not view.engaged

## Shows the guard the stance now calls for, where the figure stands engaged with nothing under way.
func _regard() -> void:
	if view.engaged and view.actions.acting.is_empty() and not view.moving():
		view.actions.resume()

## How heavy the weapon in hand swings, 0 to 1 (HEFT).
func heft() -> float:
	if _two_handed or stance() == "heavy":
		return 1.0
	if weapon_kind.is_empty():
		return EntityView.UNARMED_HEFT if _unarmed else EntityView.DEFAULT_HEFT
	return TypedRead.num_of(EntityView.HEFT.get(weapon_kind, EntityView.DEFAULT_HEFT))
