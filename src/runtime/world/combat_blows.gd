class_name CombatBlows
extends RefCounted

# Blows and their timing: what a reported blow makes the figures do, one exchange at a time (on_blow(), docs/current/session-and-protocol.md, "The blow's timing").
# Moved out of combat_director.gd as a group; the state (_pending, _busy, _striking, _answered, ...) stays on the CombatDirector it is handed.

## Texts landing on one figure within this of each other are stacked rather than overlapped.
const STACK_WINDOW: float = 0.45
## The spell whose hit is a bolt from the sky (call_lightning()).
const CALL_LIGHTNING: String = "call lightning"
## The words that make a hit hard enough to jolt the view, besides a HEAVY_EFFECTS effect: MUME's top
## severities ("hits your body extremely hard.") and the top quality of the other wording
## ("savagely"). MUME has no verb tiers of its own (no "massacre"): the verb says how, not how hard.
const JOLT_SEVERITIES: PackedStringArray = ["extremely hard", "incredibly hard"]
const JOLT_QUALITIES: PackedStringArray = ["savagely"]
## The colour a tunic's shimmer washes the one it saved in, and how strongly: a brief silver.
const SHIMMER := Color(0.86, 0.9, 1.0, 0.32)
## MUME's effect words for how a hit landed, by weight: the light ones a flinch, the severe ones a
## stagger with larger words. MUME itself says "tickles it" and "shatters it"; the others are there
## for a wording MMapper may map onto them later ("reduce it to small fragments").
const LIGHT_EFFECTS: PackedStringArray = ["tickle"]
const HEAVY_EFFECTS: PackedStringArray = ["shatter", "fragment", "crush", "mutilate"]
## After a spell was released on a caster, how long a second release -- the `done` of the cast that
## follows the hit line, or the hit line after the words were uttered -- is not played again.
const RELEASE_WINDOW: float = 1.5
## The blow's timing (on_blow(), docs/current/session-and-protocol.md, "The blow's timing"): a parry or a dodge starts this long before the swing lands; a
## figure in a blow is held for REACT_BEAT after the impact before another blow of its own or at it by one it
## swings at starts; several blows on one defender have their answers REACT_SPACING apart; and no blow waits
## longer than LAG_CAP (OWN_LAG_CAP for the player's own) behind the others before everything catches up.
const PARRY_LEAD: float = 0.1
## How hard a blow landed, 0 to 1, by MUME's words (blow_weight()): the quality before the verb ("barely", "lightly",
## "strongly", "savagely"), the severity after the part ("hard", "very hard", "extremely hard", "incredibly hard") and
## the effect (LIGHT_EFFECTS, HEAVY_EFFECTS). The heavier wins; a blow that says none is PLAIN_WEIGHT. It weighs the
## swing (EntityView.brace()), the stop at contact, the recoil and the reaction (hit_reaction()).
const WEIGHT_WORDS: Dictionary[String, float] = {"barely": 0.1, "lightly": 0.25, "strongly": 0.55, "hard": 0.55,
	"very hard": 0.7, "extremely hard": 0.85, "savagely": 0.85, "incredibly hard": 0.95}
const PLAIN_WEIGHT: float = 0.4
const LIGHT_WEIGHT: float = 0.1
const HEAVY_WEIGHT: float = 1.0
## The reaction a hit calls for by its weight: under FLINCH_BELOW a flinch, from STAGGER_FROM a stagger, from
## REEL_FROM a reel (EntityView "reel": the knockback cut before it falls); between, the hit to the head or body.
const FLINCH_BELOW: float = 0.2
const STAGGER_FROM: float = 0.65
const REEL_FROM: float = 0.95
## A parried blow's clang at contact: a burst of sparks between the blades (spark()).
const SPARK_COLOUR := Color(1.0, 0.86, 0.5)
## Half a mount's width and its rider's leg: how much nearer than the saddle the body one on foot must keep off
## stands, when it steps into a blow at a rider (strike()).
const MOUNT_FLANK: float = 0.45
const REACT_BEAT: float = 0.2
const REACT_SPACING: float = 0.25
const LAG_CAP: float = 0.9
const OWN_LAG_CAP: float = 0.5

## One blow: the attacker swings and the defender reacts -- hit in the head or the body, parries
## (a block and an intercept too), dodges -- at the swing's impact, not when the line came. The
## player's own blow always plays: where its target names nobody in the room -- a name Room.Chars
## spells otherwise, a look-alike MUME counted differently, a line that named no target -- it is taken
## to be at the opponent Char.Vitals names, and with no opponent either the player still swings and
## the words float beside the player. The swing that opens a fight (`phase` attempt, "You approach X,
## trying to pound him.") is a swing only: where it lands comes as a blow of its own.
##
## The blow's timing (docs/current/session-and-protocol.md, "The blow's timing"): the attacker turns to the defender and swings, stepping in
## where the defender stands out of reach (EntityView.step_in()); the defender's hit-react, and the
## words over it, come at the swing's impact (EntityView.impact_in()), a parry or a dodge PARRY_LEAD
## before it. A miss is the attacker's: the swing carried through (EntityView.overreach()) with "Miss"
## over the attacker, and the defender does nothing. A blow that involves a figure still busy with
## an earlier one waits for it (blow_start()), so that "A slashes B" and "B slashes A" in one packet
## play as an exchange.
##
## A spell that hits (SPELLS) is released from the caster's hands, not swung. How the hit landed
## weighs the reaction: a tickle is a flinch, a shatter a stagger with larger words. Anyone's blow at
## somebody not found in the room still says its words, beside the attacker. The two names are
## resolved as a pair (blow_pair()); where both still find one figure -- "Someone pierces Someone's
## body", two look-alikes -- the one struck is the next look-alike, and with none the figure does not
## hit itself.
##
## Some blows are not an exchange and have their own: a fumble (on_fumble()), an opening held off or
## got through (on_keep_at_bay()), a called shot at a gap in the armour (on_armour_gap()), and the
## earthquake with no one struck (on_earthquake()). A tunic that shimmers is a dodge that also washes
## the one it saved in a brief silver (SHIMMER). An opening turned aside -- held off, or a tunic
## shimmering at an "engage" -- keeps `phase` attempt but has its reaction, since it has landed.
static func on_blow(dir: CombatDirector, event: Dictionary) -> void:
	var attacker_name: String = str(event.get("actor", ""))
	var target_name: String = str(event.get("target", ""))
	match str(event.get("detail", "")):
		"fumble":
			on_fumble(dir, event)
			return
		"keep-at-bay":
			on_keep_at_bay(dir, event)
			return
		"armour-gap":
			on_armour_gap(dir, event)
			return
	if spell_of(event) == "earthquake" and target_name.is_empty():
		on_earthquake(dir, event)
		return
	var pair: Array = dir.blow_pair(attacker_name, target_name)
	var attacker: EntityView = pair[0]
	var defender: EntityView = pair[1]
	var attacker_id: int = int(pair[2])
	var yours: bool = attacker != null and attacker == dir.actor
	if yours and (defender == null or defender == dir.actor) and dir.occupants != null:
		defender = dir.occupants.view_of(dir.targets.opponent_id())
	elif attacker != null and attacker == defender and dir.occupants != null:
		defender = dir.occupants.view_of(lookalike_besides(dir, target_name, attacker_id))
	dir.engage_hint(attacker, defender, attacker_id)
	var start: float = blow_start(dir, attacker, defender)
	if start <= now_seconds(dir):
		strike(dir, event, attacker, defender, attacker_id)
		return
	# Reserved at once, so that a blow after this one in the same packet waits behind it too.
	reserve(dir, attacker, defender, start + EntityView.IMPACT_FALLBACK)
	later(dir, start, [attacker, defender], func() -> void:
		strike(dir, event, attacker if is_instance_valid(attacker) else null,
			defender if is_instance_valid(defender) else null, attacker_id))

## The blow itself, once its turn has come (on_blow()): the swing now, the defender's answer and the words at
## the impact.
static func strike(dir: CombatDirector, event: Dictionary, attacker: EntityView, defender: EntityView, attacker_id: int) -> void:
	var attacker_name: String = str(event.get("actor", ""))
	var target_name: String = str(event.get("target", ""))
	var yours: bool = attacker != null and attacker == dir.actor
	face_off(dir, attacker, defender)
	var swung: bool = false
	var outcome: String = str(event.get("outcome", ""))
	var attempt: bool = str(event.get("phase", "")) == "attempt" and outcome == "hit"
	var weight: float = blow_weight(event)
	if is_spell(event):
		release(dir, attacker)
		swung = attacker != null and attacker.actions.acting == "cast_release"
	else:
		# The swing's shape by the blow's weight, a stop at contact on a hit, the blade springing back off a parry.
		if attacker != null:
			attacker.actions.brace(weight, "" if attempt or not outcome in ["hit", "parry"] or defender == null else outcome)
		swung = dir.swing(attacker, attacker_id, str(event.get("verb", "")))
	var lands: float = attacker.actions.impact_in() if swung and attacker.actions.impact_in() > 0.0 else EntityView.IMPACT_FALLBACK
	reserve(dir, attacker, defender, now_seconds(dir) + lands)
	if swung and defender != null and not is_spell(event):
		# Where the other stands out of reach, a step in, so that the blow reads as aimed at them.
		# Flat: a rider sits a saddle's height above the one on foot. A rider's step is its mount's surge.
		var apart: float = RoomOccupants.flat_distance(attacker.global_position, defender.global_position)
		if defender.saddle.mount != null and attacker.saddle.mount == null:
			# One on foot striking a rider keeps off the mount's flank, which stands between it and the saddle.
			apart -= MOUNT_FLANK * defender.global_transform.basis.get_scale().z
		attacker.moves.step_in(apart / maxf(0.01, attacker.global_transform.basis.get_scale().z), lands, 0.35 + 0.25 * weight,
			weight, defender.global_position)
	if attempt:
		return
	var jolting: bool = hard_blow(event) and (yours or (defender != null and defender == dir.actor)
			or CombatFeed.is_you(attacker_name) or CombatFeed.is_you(target_name))
	var lead: float = PARRY_LEAD if outcome == "parry" or outcome == "dodge" else 0.0
	var answer_at: float = now_seconds(dir) + maxf(0.0, lands - lead)
	if defender != null and outcome != "miss":
		# Several blows on one defender: each answer on its own (REACT_SPACING).
		var key: int = defender.get_instance_id()
		if dir._answered.has(key):
			answer_at = maxf(answer_at, float(dir._answered[key]) + REACT_SPACING)
		dir._answered[key] = answer_at
	later(dir, answer_at, [attacker, defender], func() -> void:
		answer(dir, event, attacker if is_instance_valid(attacker) else null,
			defender if is_instance_valid(defender) else null, jolting))
	if outcome == "parry" and defender != null and not is_spell(event):
		# The clang: at contact, after the block went up.
		later(dir, answer_at + lead, [attacker, defender], func() -> void:
			clang(dir, attacker if is_instance_valid(attacker) else null, defender if is_instance_valid(defender) else null))

## The one struck by a hit, after the stop at contact: recoils away from `from` by the blow's `weight`
## (EntityView.recoil()) and plays its reaction (hit_reaction()), the next lighter one where its body has not that
## one, down to the plain hit to the head or body.
static func react(dir: CombatDirector, event: Dictionary, defender: EntityView, from: Vector3, weight: float) -> void:
	var part: String = str(event.get("part", ""))
	var plain: String = "hit_head" if part == "head" or part == "neck" else "hit_body"
	var weighed: String = hit_reaction(event)
	# A reel throws the body back by its own clip: no lean on top (EntityView.REEL_SHARE).
	defender.moves.recoil(from, weight, 0.0, weighed != "reel" or not defender.has_action("reel"))
	for action: String in [weighed, "stagger" if weighed == "reel" else weighed, plain]:
		if defender.actions.act(action):
			return

## A parried blow's contact: the one who parried held a moment and sparks between the blades. The attacker's
## stop and its blade springing back are in its swing (EntityView.brace()).
static func clang(dir: CombatDirector, attacker: EntityView, defender: EntityView) -> void:
	if defender == null:
		return
	if not defender.actions.swinging():
		defender.actions.hit_stop(EntityView.PARRY_STOP)
	var at: Vector3 = hand_of(defender)
	if attacker != null:
		at = at.lerp(hand_of(attacker), 0.5)
	spark(dir, at)

## Where a figure's right hand is, in the world: the weapon's end of the arm; its chest where it has no hand bone.
static func hand_of(view: EntityView) -> Vector3:
	var skeleton: Skeleton3D = view.skeleton
	if skeleton != null and is_instance_valid(skeleton):
		var bone: int = skeleton.find_bone("RightHand")
		if bone >= 0:
			return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
	return view.global_position + Vector3.UP * view.figure_height() * view.global_transform.basis.get_scale().y * 0.6

## A short burst of sparks at `at`: FireView's spark, thrown out and falling, gone in a moment. Nothing new is
## loaded: the material and the dot are the fires'.
static func spark(dir: CombatDirector, at: Vector3) -> void:
	var sparks := CPUParticles3D.new()
	sparks.name = "Clang"
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 14
	sparks.lifetime = 0.35
	sparks.local_coords = false
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = 1.2
	sparks.initial_velocity_max = 2.8
	sparks.gravity = Vector3(0.0, -6.0, 0.0)
	sparks.damping_min = 1.0
	sparks.damping_max = 3.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.97, 0.85, 1.0))
	fade.set_color(1, Color(SPARK_COLOUR, 0.0))
	sparks.color_ramp = fade
	sparks.mesh = FireView.dot(0.045)
	sparks.material_override = FireView.spark_material()
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dir.add_child(sparks)
	sparks.global_position = at
	sparks.emitting = true
	dir.get_tree().create_timer(sparks.lifetime + 0.3).timeout.connect(sparks.queue_free)

## The defender's answer to a blow at its impact, and the words: see on_blow().
static func answer(dir: CombatDirector, event: Dictionary, attacker: EntityView, defender: EntityView, jolting: bool) -> void:
	if jolting:
		dir.jolt.emit(CombatDirector.JOLT)
	var size: float = blow_size(event)
	var outcome: String = str(event.get("outcome", ""))
	# Whose blow it is, of the group's (TODO 12.3): its words' tint, and at a hit a wash of it on the one struck.
	var colour: Color = blow_colour(dir, event, CombatGroup.blow_side(dir, event, attacker, defender))
	if outcome == "hit" and spell_of(event) == CALL_LIGHTNING:
		call_lightning(dir, defender)
	if outcome == "miss":
		# The attacker's failure, not the defender's dodge: the swing carried through, and the word over the one
		# who missed.
		if attacker != null:
			attacker.moves.overreach()
		say(dir, attacker if attacker != null else defender, blow_words(event), colour, size)
		return
	if defender == null:
		say(dir, attacker, blow_words(event), colour, size)
		return
	match outcome:
		"hit":
			# The stop at contact: the one struck held as the blade meets it (the attacker's own stop is in its
			# swing), then thrown back along the blow with the reaction its weight calls for.
			var weight: float = blow_weight(event)
			var stop: float = lerpf(EntityView.HIT_STOP.x, EntityView.HIT_STOP.y, weight)
			if not defender.actions.swinging():
				defender.actions.hit_stop(stop)
			CombatGroup.friend_wash(dir, defender, CombatGroup.blow_side(dir, event, attacker, defender))
			var from: Vector3 = attacker.global_position if attacker != null and attacker != defender \
					else defender.global_position + defender.global_transform.basis.z
			later(dir, now_seconds(dir) + stop, [attacker, defender], func() -> void:
				if is_instance_valid(defender):
					react(dir, event, defender, from, weight))
		"parry":
			# Behind a shield, a block (weapons).
			defender.weapons.act_armed("parry")
		"dodge":
			defender.actions.act("dodge")
			if str(event.get("detail", "")) == "shimmer":
				defender.marks.pulse(SHIMMER, 0.1, 0.4)
	say(dir, defender, blow_words(event), colour, size)

## A call lightning has landed on `struck` (null where the one named is not among the room's figures): the
## weather's own lightning flash (MapLighting.strike_at()), so under the player's flashes setting (on, soft, off),
## the minimum gap between flashes and the sky's reach into the room, with a short bolt from above onto the one
## struck. Returns whether a flash was shown.
##
## What arrives is MMapper.Combat.Event `kind` blow, `outcome` hit, `detail` "call lightning" (MMapper's
## CombatLines.cpp, g_spellLines), read from five lines (docs/current/session-and-protocol.md, "The combat feed"): the caster's
## "With a crack of thunder, you call down lightning on X." and "As you call down lightning, X is scorched to
## death.", the victim's "A loud crack of thunder can be heard as X calls down lightning on you." and "X calls down
## lightning from the sky, killing you.", and the room's "X strikes Y with a mighty bolt of lightning from the sky."
## The cast's `done` ("utters the words") flashes nothing: the spell may still fail. MUME refuses the spell without
## open sky, so there is no rule for indoors here beyond the flash's own.
static func call_lightning(dir: CombatDirector, struck: EntityView) -> bool:
	if dir.lighting == null and dir.get_parent() != null:
		for sibling: Node in dir.get_parent().get_children():
			if sibling is MapLighting:
				dir.lighting = sibling as MapLighting
				break
	if dir.lighting == null:
		return false
	if struck == null or not is_instance_valid(struck):
		return dir.lighting.strike()
	return dir.lighting.strike_at(struck.global_position)

static func now_seconds(dir: CombatDirector) -> float:
	return Time.get_ticks_msec() / 1000.0

## When a blow between `attacker` and `defender` may start: now, unless the attacker is still busy in an
## earlier blow, either side of it, or the defender is still swinging one of its own -- then once that one
## has landed and been answered (REACT_BEAT). Several attackers on one defender swing together; their
## answers are spaced instead (strike()). A wait longer than LAG_CAP (OWN_LAG_CAP for the player's own
## blow, which should not feel like input lag) catches up instead: whatever is pending for the two plays
## at once, in order, and the blow starts now.
static func blow_start(dir: CombatDirector, attacker: EntityView, defender: EntityView) -> float:
	var now: float = now_seconds(dir)
	var start: float = now
	if attacker != null:
		start = maxf(start, float(dir._busy.get(attacker.get_instance_id(), 0.0)))
	if defender != null:
		start = maxf(start, float(dir._striking.get(defender.get_instance_id(), 0.0)))
	var cap: float = OWN_LAG_CAP if attacker != null and attacker == dir.actor else LAG_CAP
	if start - now > cap:
		flush(dir, [attacker, defender])
		for view: EntityView in [attacker, defender]:
			if view != null:
				dir._busy.erase(view.get_instance_id())
				dir._striking.erase(view.get_instance_id())
				dir._answered.erase(view.get_instance_id())
		return now
	return start

## Holds the two of a blow landing at `lands` until REACT_BEAT after it: see blow_start().
static func reserve(dir: CombatDirector, attacker: EntityView, defender: EntityView, lands: float) -> void:
	var until: float = lands + REACT_BEAT
	if attacker != null:
		var key: int = attacker.get_instance_id()
		dir._busy[key] = maxf(float(dir._busy.get(key, 0.0)), until)
		dir._striking[key] = maxf(float(dir._striking.get(key, 0.0)), until)
	if defender != null and defender != attacker:
		var key: int = defender.get_instance_id()
		dir._busy[key] = maxf(float(dir._busy.get(key, 0.0)), until)

## Runs `run` at `at` (seconds, now_seconds()), from _process(); at once where that is not in the future.
## `views` are the figures it is about, for flush(). The callable checks its figures are still there.
static func later(dir: CombatDirector, at: float, views: Array, run: Callable) -> void:
	if at <= now_seconds(dir):
		run.call()
		return
	var index: int = dir._pending.size()
	while index > 0 and float(dir._pending[index - 1]["at"]) > at:
		index -= 1
	dir._pending.insert(index, {"at": at, "views": views, "run": run})

## Whether anything of a blow is still waiting to play.
static func pending(dir: CombatDirector) -> bool:
	return not dir._pending.is_empty()

## Plays at once, in order, whatever is waiting for any of `views` -- or, with none given, everything.
static func flush(dir: CombatDirector, views: Array = []) -> void:
	var index: int = 0
	while index < dir._pending.size():
		var entry: Dictionary = dir._pending[index]
		var mine: bool = views.is_empty()
		for view: Variant in views:
			if view != null and is_instance_valid(view) and view in (entry["views"] as Array):
				mine = true
		if mine:
			dir._pending.remove_at(index)
			(entry["run"] as Callable).call()
			# What it ran may have added or removed entries: start again from the top.
			index = 0
		else:
			index += 1

## The blows' waiting parts whose time has come, oldest first; and the reservations long past, let go.
static func run_due(dir: CombatDirector) -> void:
	var now: float = now_seconds(dir)
	while not dir._pending.is_empty() and float(dir._pending[0]["at"]) <= now:
		var entry: Dictionary = dir._pending.pop_front()
		(entry["run"] as Callable).call()
	if dir._busy.size() + dir._striking.size() + dir._answered.size() > 64:
		for table: Dictionary in [dir._busy, dir._striking, dir._answered]:
			for key: Variant in table.keys():
				if float(table[key]) < now:
					table.erase(key)

## "Ooops! You fumble... and hit yourself HARD!": the one who fumbled flinches at their own blow.
static func on_fumble(dir: CombatDirector, event: Dictionary) -> void:
	var view: EntityView = dir.figure(str(event.get("actor", event.get("target", ""))))
	if view == null:
		view = dir.figure(str(event.get("target", "")))
	if view != null:
		view.actions.act("flinch")
	say(dir, view, "Fumble!", CombatDirector.INCOMING if view == dir.actor else CombatDirector.BYSTANDER)

## An opening held off: "You approach X, but he manages to keep you at bay." (`parry`) has the one
## approaching balk and the one keeping them off parry; "X tries to keep you at bay, but fails." (`hit`,
## `actor` the one who gets through) has the one getting through swing and the one who tried flinch.
## Where it lands comes as a blow of its own.
static func on_keep_at_bay(dir: CombatDirector, event: Dictionary) -> void:
	var mover_name: String = str(event.get("actor", ""))
	var keeper_name: String = str(event.get("target", ""))
	var mover: EntityView = dir.figure(mover_name, keeper_name)
	var keeper: EntityView = dir.figure(keeper_name, mover_name)
	if mover != null and mover == keeper:
		keeper = null
	face_off(dir, mover, keeper)
	if str(event.get("outcome", "")) == "parry":
		if mover != null:
			mover.actions.act("stumble")
		if keeper != null:
			keeper.actions.act("parry")
		say(dir, mover if mover != null else keeper, "Kept at bay", CombatDirector.DEFENCE)
		return
	dir.swing(mover, dir.figure_id_of(mover_name, keeper_name))
	if keeper != null:
		keeper.actions.act("flinch")
	say(dir, keeper if keeper != null else mover, "Got through", blow_colour(dir, event))

## A called shot: "X aims for a gap in your armour!" The striker swings; where it lands comes as a
## blow of its own, so the one aimed at only reacts with a flinch and the words say what it was.
static func on_armour_gap(dir: CombatDirector, event: Dictionary) -> void:
	var striker_name: String = str(event.get("actor", ""))
	var aimed_name: String = str(event.get("target", ""))
	var striker: EntityView = dir.figure(striker_name, aimed_name)
	var aimed: EntityView = dir.figure(aimed_name, striker_name)
	if striker != null and striker == aimed:
		aimed = null
	face_off(dir, striker, aimed)
	dir.swing(striker, dir.figure_id_of(striker_name, aimed_name))
	if aimed != null:
		aimed.actions.act("flinch")
	say(dir, aimed if aimed != null else striker, "Armour gap!", blow_colour(dir, event))

## The earthquake with nobody struck: the caster's "The earth trembles beneath your feet!" and the
## room's "X makes the earth tremble and shiver." shake the view (QUAKE) and every figure standing in
## the room totters a little, the caster excepted, who releases the spell; "The earth trembles and
## shivers.", felt from nearby with neither caster nor target, only shakes the view faintly (QUAKE_FAR).
static func on_earthquake(dir: CombatDirector, event: Dictionary) -> void:
	var caster_name: String = str(event.get("actor", ""))
	if caster_name.is_empty():
		dir.quake.emit(CombatDirector.QUAKE_FAR)
		return
	dir.quake.emit(CombatDirector.QUAKE)
	var caster: EntityView = dir.figure(caster_name)
	release(dir, caster)
	for view: EntityView in room_figures(dir):
		if view != caster:
			# A figure on the floor or in the saddle does not totter (EntityView.act()).
			view.actions.act("totter")
	say(dir, caster if caster != null else dir.actor, "Earthquake", blow_colour(dir, event))

## Every figure in the player's room, the player's own included.
static func room_figures(dir: CombatDirector) -> Array[EntityView]:
	var views: Array[EntityView] = []
	if dir.actor != null and is_instance_valid(dir.actor):
		views.append(dir.actor)
	if dir.occupants != null:
		for id: int in dir.occupants.views:
			var view: EntityView = dir.occupants.views[id]
			if is_instance_valid(view) and not view.is_queued_for_deletion() and not view in views:
				views.append(view)
	return views

## Two figures turn to face each other for a blow, a bash or a backstab. The player's own figure
## keeps facing its opponent rather than turning to every blow, unless `turn_player` says otherwise.
## A rider turns in the saddle and its mount takes the fighting stance (EntityView.face_foe()); the one on
## foot faces the rider, not the mount's middle.
static func face_off(dir: CombatDirector, attacker: EntityView, defender: EntityView, turn_player: bool = false) -> void:
	if attacker == null or defender == null or attacker == defender:
		return
	attacker.saddle.face_foe(defender.global_position, defender)
	if defender != dir.actor or turn_player:
		defender.saddle.face_foe(attacker.global_position, attacker)

## The room's id of a figure called `name` other than `taken`: for a line whose two names find the
## same figure. One fighting is preferred, then the next after `taken` in MUME's order. -1 if none.
static func lookalike_besides(dir: CombatDirector, name: String, taken: int) -> int:
	if dir.occupants == null or dir.chars == null or taken < 0:
		return -1
	var wanted: String = RoomChars.bare_name({"name": name}).to_lower()
	var others: Array[int] = []
	var after: Array[int] = []
	var passed: bool = false
	for id: int in dir.chars.order:
		if id == taken:
			passed = true
			continue
		if dir.occupants.views.has(id) and RoomChars.bare_name(dir.occupants.mob_of(id)).to_lower() == wanted:
			others.append(id)
			if passed:
				after.append(id)
	for id: int in others:
		if RoomChars.in_combat(dir.occupants.mob_of(id)):
			return id
	if not after.is_empty():
		return after[0]
	return others[0] if not others.is_empty() else -1

## The spell a blow is, or "": its `detail` where that names an attack spell, and burning hands
## for the burn MMapper reads with no body part and no detail ("You burn *an Elf*.").
static func spell_of(event: Dictionary) -> String:
	var detail: String = str(event.get("detail", "")).to_lower()
	if detail in CombatDirector.SPELLS:
		return detail
	if detail.is_empty() and str(event.get("verb", "")) == "burn" and str(event.get("part", "")).is_empty():
		return "burning hands"
	return ""

static func is_spell(event: Dictionary) -> bool:
	return not spell_of(event).is_empty()

## The reaction a hit calls for by its weight (blow_weight()): a flinch for a tickle or a blow that barely lands,
## a stagger for a very or extremely hard one, a reel for an incredibly hard one or a shatter, otherwise the hit to
## the head or the body.
static func hit_reaction(event: Dictionary) -> String:
	var weight: float = blow_weight(event)
	if weight < FLINCH_BELOW:
		return "flinch"
	if weight >= REEL_FROM:
		return "reel"
	if weight >= STAGGER_FROM:
		return "stagger"
	var part: String = str(event.get("part", ""))
	return "hit_head" if part == "head" or part == "neck" else "hit_body"

## How hard a blow landed, 0 to 1, by MUME's words (WEIGHT_WORDS): a tickle is the lightest whatever else is
## said, a shatter the heaviest; otherwise the heavier of the quality and the severity, PLAIN_WEIGHT for neither.
static func blow_weight(event: Dictionary) -> float:
	var effect: String = str(event.get("effect", ""))
	if effect in LIGHT_EFFECTS:
		return LIGHT_WEIGHT
	if effect in HEAVY_EFFECTS:
		return HEAVY_WEIGHT
	var quality: String = str(event.get("quality", "")).to_lower()
	var severity: String = str(event.get("severity", "")).to_lower()
	if not WEIGHT_WORDS.has(quality) and not WEIGHT_WORDS.has(severity):
		return PLAIN_WEIGHT
	return maxf(float(WEIGHT_WORDS.get(quality, 0.0)), float(WEIGHT_WORDS.get(severity, 0.0)))

## Whether a landed hit is a hard one (JOLT_SEVERITIES, JOLT_QUALITIES, HEAVY_EFFECTS): the
## threshold for jolting the view when the player is in it (on_blow()).
static func hard_blow(event: Dictionary) -> bool:
	if str(event.get("outcome", "")) != "hit" or str(event.get("phase", "")) == "attempt":
		return false
	return (str(event.get("effect", "")) in HEAVY_EFFECTS
		or str(event.get("severity", "")).to_lower() in JOLT_SEVERITIES
		or str(event.get("quality", "")).to_lower() in JOLT_QUALITIES)

## How large a blow's words float: larger for one that shatters, a little smaller for a tickle.
static func blow_size(event: Dictionary) -> float:
	if str(event.get("outcome", "")) != "hit":
		return 1.0
	var effect: String = str(event.get("effect", ""))
	if effect in HEAVY_EFFECTS:
		return FloatingText.LARGE
	if effect in LIGHT_EFFECTS:
		return FloatingText.SMALL
	return 1.0

## A spell leaves the caster's hands: whatever was held is let go and the release plays -- once,
## though the words uttered, the hit and MMapper's completion may each say so (RELEASE_WINDOW).
static func release(dir: CombatDirector, view: EntityView) -> void:
	if view == null:
		return
	var key: int = view.get_instance_id()
	var now: float = Time.get_ticks_msec() / 1000.0
	dir._casts.erase(key)
	view.set_casting(false)
	dir.end_ring(view, "done")
	if dir._released.has(key) and now - float(dir._released[key]) < RELEASE_WINDOW:
		return
	dir._released[key] = now
	view.actions.act("cast_release")

## What floats beside the blow: MUME's own words for how hard it landed, "Extremely hard and
## shatters it!", or just "Parry", "Block", "Intercept", "Dodge", "Miss"; for a spell with nothing
## more to say, the spell.
static func blow_words(event: Dictionary) -> String:
	var detail: String = str(event.get("detail", ""))
	match str(event.get("outcome", "")):
		"parry":
			if detail == "block": return "Block"
			if detail == "intercept": return "Intercept"
			return "Parry"
		"dodge": return "Shimmer" if detail == "shimmer" else "Dodge"
		"miss": return "Miss"
	var how: String = str(event.get("severity", ""))
	if how.is_empty():
		how = str(event.get("quality", ""))
	var effect: String = str(event.get("effect", ""))
	var said: String
	if not how.is_empty() and not effect.is_empty():
		said = "%s and %s it!" % [how, third_person(effect)]
	elif not how.is_empty():
		said = how + "!"
	elif not effect.is_empty():
		said = third_person(effect) + " it!"
	elif not detail.is_empty():
		said = detail
	elif is_spell(event):
		said = spell_of(event)
	else:
		said = str(event.get("verb", "hit"))
	return said.substr(0, 1).to_upper() + said.substr(1)

## A base verb as MUME writes it for someone else: "shatter" to "shatters", "scratch" to
## "scratches".
static func third_person(verb: String) -> String:
	for ending: String in ["ch", "sh", "ss", "x"]:
		if verb.ends_with(ending):
			return verb + "es"
	return verb + "s"

## The colour of a blow's words. A defence first, whoever's; then the player's own, taken and dealt; then the
## group's (`side`, from blow_side(): GroupState.SIDE_TAKES or SIDE_DEALS), one struck before one striking; a blow
## between strangers is a bystander's.
static func blow_colour(dir: CombatDirector, event: Dictionary, side: String = "") -> Color:
	var outcome: String = str(event.get("outcome", ""))
	if outcome == "parry" or outcome == "dodge":
		return CombatDirector.DEFENCE
	if CombatFeed.is_you(str(event.get("target", ""))):
		return CombatDirector.INCOMING
	if CombatFeed.is_you(str(event.get("actor", ""))):
		return CombatDirector.OUTGOING
	match side:
		GroupState.SIDE_TAKES:
			return CombatDirector.FRIEND_TAKES
		GroupState.SIDE_DEALS:
			return CombatDirector.FRIEND_DEALS
	return CombatDirector.BYSTANDER

## Floats words over a figure, stacking them when several land close together. While the camera
## looks out of that figure's own eyes, the words go in front of the eyes instead, just above
## where they look, and turn with the view: the same small words at the same size on screen, gone
## as quickly. Leaving them out for the player's own figure would lose what matters most there --
## the blows landing on the player, "Engaged!", "PANIC!" -- which the player cannot otherwise see
## from inside, with their own figure hidden.
static func say(dir: CombatDirector, view: EntityView, words: String, colour: Color, size: float = 1.0) -> void:
	if view == null or words.is_empty() or not dir.is_inside_tree():
		return
	var key: int = view.get_instance_id()
	var now: float = Time.get_ticks_msec() / 1000.0
	var stack: int = 0
	if dir._stacks.has(key) and now - float(dir._stacks[key][1]) < STACK_WINDOW:
		stack = int(dir._stacks[key][0]) + 1
	dir._stacks[key] = [stack, now]
	var eyes: Camera3D = dir.get_viewport().get_camera_3d()
	if view.first_person and eyes != null:
		var sight: Basis = eyes.global_transform.basis
		FloatingText.spawn(eyes, eyes.global_position - sight.z * CombatDirector.EYE_WORDS_AHEAD + sight.y * CombatDirector.EYE_WORDS_ABOVE,
			words, colour, stack, size)
		return
	var above: float = view.plate.position.y + 0.28
	FloatingText.spawn(dir, view.global_position + Vector3(0.0, above, 0.0), words, colour, stack, size)
