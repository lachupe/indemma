class_name EntityView
extends Node3D

# Someone standing in a room: the player, a mob, a member of the group.
#
# The body is a rigged character rather than a capsule, and the animation follows what the
# figure is actually doing -- standing, or walking while the move tween runs.
#
# What a figure shows follows what MUME says of it (set_pose), what it does (act), how fast it
# goes (move_path) and what it sits on (set_mounted). A position MUME holds for a while -- sitting,
# resting, asleep, down -- is a held pose, entered and left through a transition where the body has
# one (getting up off the floor, lying down) and never through a stale one-shot: a pose change
# waits for a one-shot under way and is then always shown, where a reaction may be dropped.
#
# Bodies: the Meshy and Quaternius people (retargeted from Quaternius's animation library, see
# RetargetedBody), Quaternius's own animated creatures, and for anyone nothing more specific
# answers, a neutral pool of Meshy townsfolk (MODELS). See data/asset-provenance.json.

## How tall a person stands, in room units. A room is sixteen across.
const HEIGHT: float = 1.7
## The bodies a figure is drawn with when nothing says what it is: the player before a profile is
## chosen, the ghost, the placement editor's figures. Plain townsfolk in plain clothes, relative
## to MODEL_ROOT, picked by identity so that one name keeps one body.
## They are the creature catalogue's own townsfolk (data/creature_catalogue.json, `neutral`), so
## that a figure drawn from here and a stranger drawn by the catalogue come from the same people;
## the bandits are left to the archetypes that want them. Keep the two in step.
const MODEL_ROOT: String = "res://assets/creatures/meshy/"
## The Bree-land townsfolk (Meshy, 2026-10-09, TODO A.18; were Standout 7's hunter, adventurer, blacksmith and monk).
const MODELS: Array[String] = [
	"Townsfolk_Beggar_Female_Meshy.glb", "Townsfolk_Blacksmith_Male_Meshy.glb", "Townsfolk_Innkeeper_Male_Meshy.glb",
	"Townsfolk_Labourer_Male_Meshy.glb", "Townsfolk_Merchant_Female_Meshy.glb", "Townsfolk_Merchant_Male_Meshy.glb",
	"Townsfolk_Old_Man_Male_Meshy.glb", "Townsfolk_Old_Woman_Female_Meshy.glb",
	"Townsfolk_Washerwoman_Female_Meshy.glb",
]
## Meshes some models carry that are never drawn, whoever builds the model, by the model's file
## name without its extension. The Quaternius Medieval Woman carries a sword of her own; the catalogue's
## `model_looks` says the same for the bodies it dresses, and this covers the ones built without it (a
## profile's body, its preview, the default pool).
const HIDDEN_MESHES: Dictionary = {"Medieval_Woman": ["Sword"]}

## What this view asks for, and the clip names packs actually ship. Matched without regard
## to case, because Kenney writes "idle" and Quaternius writes "Idle", and a pose that is
## simply absent falls through to whatever the model was exported in.
## Each row is a pose followed by the clip names that answer it, best first. A flat list
## rather than a dictionary of arrays: Godot 4.7 segfaults on a typed constant dictionary
## whose values are packed arrays.
##
## The Pose_* clips are the held poses PoseLibrary builds from the library's own frames for every
## retargeted body. Quaternius's animals and Easy Enemy creatures prefix their clips with their
## kind (Spider_Walk, Rat_Idle); bind_clips() also offers each such clip without its prefix.
const POSE_CLIPS: Array[Array] = [
	["idle", "idle", "idle_a", "idle_b", "stand", "standing", "flying_idle"],
	["idle_torch", "idle_torch"],
	["walk", "walk", "walking", "walk_a", "run", "running", "fast_flying"],
	# An ordinary step from room to room. Four legs gallop.
	["jog", "jog_fwd", "gallop", "run", "running", "fast_flying", "walk", "walking"],
	# Hurrying: fleeing, or steps coming one after another.
	["run", "sprint", "gallop", "run", "running", "fast_flying", "walk", "walking"],
	# On the ground. The library's Sitting_Idle is a chair: it is only a fallback here, and the
	# chair row below is used only where the figure is known to have a seat (set_seat).
	["sit", "pose_sit", "sitting_idle", "sit", "sitting", "duck", "crouch"],
	["chair", "sitting_idle"],
	["rest", "pose_sit", "idle_headlow", "idle_2_headlow", "eating"],
	["die", "die", "death", "death01", "dead"],
	# Engaged and between blows. Only packs with a real guard have one; the rest stay in idle.
	["combat", "sword_idle", "idle_shield"],
	# The guard by the weapon in hand (stance()): behind a shield, a weapon held in both hands, a bow
	# drawn. A body without one keeps the sword's guard above.
	["combat_shield", "idle_shield", "blocking"],
	["combat_heavy", "grip_2h_idle", "2h_melee_idle"],
	["combat_ranged", "2h_ranged_aiming", "1h_ranged_aiming", "pistol_idle"],
	# A bow held low at the ready, KayKit's (Character Animations 1.1); a body without it takes the above.
	["combat_bow", "ranged_bow_idle"],
	# Bare-handed, the fists up where the body has KayKit's guard; otherwise it stands (guard()).
	["combat_unarmed", "unarmed_idle"],
	["cast", "spell_double_idle"],
	["sneak", "crouch_fwd"],
	["crouch", "crouch_idle"],
	["work", "fixing_kneeling"],
	["look", "idle_lookaround"],
	["bind", "bandage", "fixing_kneeling"],
	["push", "push", "interact"],
	# Lying down: asleep, knocked down, or hurt.
	["sleep", "pose_lie"],
	["bashed", "pose_lie"],
	["down", "pose_lie"],
	["kneel", "pose_kneel"],
	# Astride a mount: see set_mounted().
	["ride", "pose_ride"],
	["swim_idle", "swim_idle"],
	["swim", "swim_fwd"],
	["climb", "climb_up", "climbup_1m"],
	["climb_down", "climb_down"],
]

## What a pose falls back on where the body has no clip for it, tried in turn. An animal has no
## sleep, so it rests; a body that cannot rest sits; one that cannot sit stands.
const POSE_FALLBACK: Dictionary[String, String] = {
	"jog": "run", "run": "walk", "rest": "sit", "sleep": "rest", "down": "sleep", "bashed": "down",
	"kneel": "rest", "ride": "sit", "chair": "sit", "sit": "rest",
}

## Poses in which the body is on the floor rather than on its feet; nothing but a death or a
## knockdown is played over them (see act()), except a rider's fighting (SADDLE_ACTIONS).
const FLOOR_POSES: PackedStringArray = ["sit", "chair", "rest", "sleep", "bashed", "down", "kneel", "ride"]
## Poses lying full length.
const LYING_POSES: PackedStringArray = ["sleep", "bashed", "down", "die"]

## How a figure goes from one pose to another where its clips allow: from pose, to pose, the clip
## and the stretch of it played, in seconds, -1 meaning the clip's end; a stretch played backwards
## runs the clip in reverse. Getting up off the floor is LayToIdle, lying down is LayToIdle run
## backwards, and going down is the knockback. The times are PoseLibrary's measured frames, so each
## stretch ends where the held pose begins. A pair with no row, or whose clip the body lacks, is
## crossfaded.
const TRANSITIONS: Array[Array] = [
	["idle", "sit", "laytoidle", -1.0, 0.5], ["sit", "idle", "laytoidle", 0.5, -1.0],
	["idle", "rest", "laytoidle", -1.0, 0.5], ["rest", "idle", "laytoidle", 0.5, -1.0],
	["idle", "sleep", "laytoidle", -1.0, 0.0],
	["sit", "sleep", "laytoidle", 0.5, 0.0], ["rest", "sleep", "laytoidle", 0.5, 0.0],
	["sleep", "idle", "laytoidle", 0.0, -1.0], ["bashed", "idle", "laytoidle", 0.0, -1.0],
	["down", "idle", "laytoidle", 0.0, -1.0],
	["sleep", "sit", "laytoidle", 0.0, 0.5], ["bashed", "sit", "laytoidle", 0.0, 0.5],
	["down", "sit", "laytoidle", 0.0, 0.5],
	["sleep", "rest", "laytoidle", 0.0, 0.5], ["bashed", "rest", "laytoidle", 0.0, 0.5],
	["down", "rest", "laytoidle", 0.0, 0.5],
	["idle", "bashed", "hit_knockback", 0.0, -1.0], ["idle", "down", "hit_knockback", 0.0, -1.0],
	["idle", "kneel", "fixing_kneeling", 0.0, 0.8], ["kneel", "idle", "fixing_kneeling", 4.2, -1.0],
	["idle", "chair", "sitting_enter", 0.0, -1.0], ["chair", "idle", "sitting_exit", 0.0, -1.0],
]
## How fast transitions play against their clips' own pace.
const TRANSITION_SPEED: float = 1.25
## The crossfade from the end of a transition into the held pose it leads to.
const SETTLE_SECONDS: float = 0.25

## One-shots: played once over whatever the figure is doing, then back to it. Each row is an
## action and the clips that answer it, best first, matched the same way as POSE_CLIPS. An
## action a model has no clip for is simply not shown -- the floating text still is.
const ACTION_CLIPS: Array[Array] = [
	# The weapon is in the right hand, so every armed blow is a clip whose right hand strikes: the
	# library's sword clips, measured on the bodies (animation_smoke's lead check) -- Sword_Regular_A and
	# _B, Sword_Dash and Melee_Hook carry the right wrist 1.2 to 2 times as far as the left. Sword_Attack
	# swings the left arm nearly as wide, and KayKit's one-handed blows move the right wrist a quarter of
	# the height at most: both come later.
	["attack", "sword_regular_a", "sword_regular_b", "sword_attack", "sword_regular_c", "punch_cross",
		"attack-melee-right", "weapon", "punch", "bite_front", "headbutt", "attack", "attack_kick",
		"attack_headbutt"],
	# The right fist. Punch_Jab is a left jab.
	["attack_unarmed", "punch_cross", "attack-melee-right", "punch", "bite_front",
		"headbutt", "attack", "attack_headbutt", "attack_kick", "punch_jab"],
	# Blows by the weapon and the blow's verb (act_armed(), WeaponKinds.actions_for()): a slash sweeps,
	# a pierce or a stab thrusts, a heavy blow is two-handed, a cleave chops, a crush bashes. A slash and
	# a heavy blow take the clips their row finds in turn (ROTATING), so that a fight is not one swing
	# over and over; their rows name only right-handed clips, since every clip found is taken. A body
	# with none of a row's clips falls back on attack.
	["attack_slash", "sword_regular_a", "sword_regular_b"],
	["attack_thrust", "sword_dash", "1h_melee_attack_stab"],
	# A weapon in both hands: the library's swings with the left hand put on the grip (the Grip_* clips,
	# RetargetedBody.GRIP_CLIPS). A spear or a polearm in both hands thrusts.
	["attack_thrust_heavy", "grip_sword_dash", "grip_2h_stab", "2h_melee_attack_stab", "sword_dash"],
	["attack_heavy", "grip_sword_regular_b", "grip_sword_attack"],
	["attack_chop", "sword_regular_b", "sword_attack", "1h_melee_attack_chop"],
	["attack_bash", "melee_hook", "sword_regular_b", "1h_melee_attack_chop"],
	# A crossbow aimed, shot and loaded: KayKit's two-handed crossbow, which also stands in for a bow
	# on a body without the bow's own clips (shoot_bow, aim_bow). A sling is thrown.
	["shoot", "2h_ranged_shoot", "1h_ranged_shoot", "pistol_shoot"],
	["shoot_sling", "throw", "overhandthrow", "1h_ranged_shoot"],
	["aim", "2h_ranged_aiming", "1h_ranged_aiming"],
	["reload", "2h_ranged_reload", "1h_ranged_reload"],
	# A bow drawn and loosed, and drawn and held (KayKit Character Animations 1.1, spliced in the bake);
	# a body without them takes shoot and aim (WeaponKinds.actions_for()).
	["shoot_bow", "ranged_bow_shoot"],
	["aim_bow", "ranged_bow_aim"],
	# A parry behind a shield.
	["block", "block", "block_attack", "shield_oneshot", "sword_block"],
	# The player reaching for a weapon wielded or put away: the library's brief reach.
	["draw", "interact"],
	["sheathe", "interact"],
	["hit_head", "hit_head", "hitreact", "hitrecieve", "hit_chest", "idle_hitreact1", "idle_hitreact_left"],
	["hit_body", "hit_chest", "hitreact", "hitrecieve", "hit_head", "idle_hitreact2", "idle_hitreact_right"],
	# A body with no sword or shield block turns the blow aside with KayKit's guard where it has it (a bare
	# hand's parry); only a body with none of these ducks, which is then hard to tell from a dodge.
	["parry", "sword_block", "shield_oneshot", "block", "block_attack", "blocking", "duck"],
	# A dodge ducks: Jump_Land starts standing, drops the hips and comes back up. The roll it
	# replaced went head over heels across the room for every swing that missed.
	["dodge", "duck", "jump_land"],
	# A blow that only tickles: the start of the chest hit, cut short (ACTION_SHARE).
	["flinch", "hit_chest", "hit_head", "hitreact", "hitrecieve", "idle_hitreact2", "idle_hitreact1"],
	# A blow that shatters: thrown back a step and finding its feet again. Idle_Shield_Break is the
	# library's stagger that stays standing; the knockback itself ends on the floor, which is a bash.
	# A shove back goes with it (SHOVE).
	["stagger", "idle_shield_break", "hitreact", "hitrecieve", "idle_hitreact1", "hit_chest"],
	# The heaviest blow that leaves the figure standing (CombatBlows.hit_reaction()): thrown back by the
	# knockback, cut before it falls (ACTION_SHARE) and finding its feet over REEL_BLEND. Never the knockdown
	# itself, which floors the figure until MUME's position word gets it up.
	["reel", "hit_knockback", "idle_shield_break", "hitreact", "hitrecieve", "idle_hitreact1", "hit_chest"],
	# Knocked down: it ends on the floor, and the figure stays there (see act()).
	["knockdown", "hit_knockback", "hitreact", "hitrecieve", "idle_hitreact1"],
	# A move refused -- a closed door, too tired, engaged -- balks: the head shake, cut short, over a
	# half-step started and pulled back (BALK). Never a hit clip, which read as being struck, and
	# never the knockback, which reads as a bash. A body without the head shake still balks
	# (PROCEDURAL).
	["stumble", "idle_no", "emote-no", "no"],
	# Trying to flee, and failing to: the same shake over a glance aside, for a way out (GLANCE).
	["panic", "idle_no", "emote-no", "no"],
	# A bash: the shield charge, a shoulder into the other, with a lunge forward (LUNGE).
	["lunge", "shield_dash", "punch_cross", "attack-melee-right", "headbutt", "attack_headbutt",
		"attack", "punch", "bite_front", "attack_kick"],
	# The ground shaking under an earthquake: the start of the stagger that stays standing, cut short,
	# with a small sway to the side (TOTTER_SWAY). A body without it still sways (PROCEDURAL).
	["totter", "idle_shield_break", "hitreact", "hitrecieve", "idle_hitreact1"],
	# A backstab: the sword's lunge and thrust, with the same step forward.
	["stab", "sword_dash", "sword_attack", "punch_jab", "attack-melee-right", "weapon", "attack",
		"bite_front"],
	["stabbed", "hit_stomach", "hit_chest", "hitreact", "hitrecieve", "idle_hitreact1"],
	["shake", "idle_no", "emote-no", "no"],
	["die", "death01", "death", "die", "dead"],
	["cast_start", "spell_double_enter"],
	["cast_release", "spell_double_shoot"],
	["cast_break", "spell_double_exit"],
	["cast_lost", "idle_no", "emote-no"],
	["cast_struck", "hit_chest"],
	["sit_down", "sitting_enter"],
	["stand_up", "sitting_exit"],
	["get_up", "laytoidle"],
	# Handling a chest, a corpse or a bag: opening, looking in, taking out (ContainerView). The
	# library's reach-and-handle first, its chest opening where a body has only that.
	["interact", "interact", "chest_open", "pickup_table"],
	# Something to do while nothing happens, so that a room does not breathe in unison.
	["fidget", "idle_foldarms", "idle_talking", "idle_2", "eating", "idle_headlow"],
]

## How long a queued reaction stays worth playing, from when it was asked for -- which CombatDirector
## does at the blow's impact, not when the line came. Incoming blows bunch -- several attackers can
## land in the same packet -- and a reaction to a blow that is long past only looks like lag. A
## queued swing (SWINGS) is never dropped: it is the blow itself, and the line said it happened.
const STALE_SECONDS: float = 0.6
## One-shots that are a blow of the figure's own. A swing asked for while the figure is still
## finishing a reaction (REACTIONS) cuts the reaction short rather than waiting behind it: in MUME a
## round's lines come in one packet, "A slashes B" and "B slashes A", and B's answer must not wait
## for B's flinch to end.
const SWINGS: PackedStringArray = ["attack", "attack_unarmed", "attack_slash", "attack_thrust",
	"attack_thrust_heavy", "attack_heavy", "attack_chop", "attack_bash", "lunge", "stab", "shoot",
	"shoot_sling", "cast_release"]
const REACTIONS: PackedStringArray = ["hit_head", "hit_body", "parry", "block", "dodge", "flinch",
	"stagger", "reel", "totter", "stabbed"]
## Where in a swing the blow lands, as a share of its clip's playing time (impact_seconds()); a body
## with no clip for its swing is taken to land this long after it starts.
const IMPACT_SHARE: float = 0.4
const IMPACT_FALLBACK: float = 0.3
## The step in of a swing at someone standing out of reach (step_in()): taken where the other stands
## farther than REACH, by at most STEP_IN, and back again as the swing ends.
const REACH: float = 1.1
const STEP_IN: float = 0.6
## A missed blow's follow-through: the body carried on a little past where it swung, and back.
const OVERREACH: float = 0.18
## The swing's shape (the user, 2026-10-01: "little swing and power in the hits"): where each blow's wind-up
## ends and where its blade meets the other, as shares of the clip, measured on the retargeted Knight as the
## right wrist's fastest travel and furthest reach (docs/current/session-and-protocol.md, "The swing"). The code had taken 0.4 of
## every clip: early on the library's slashes (0.48-0.58), 0.34 s late on Sword_Dash (0.19). A clip not
## listed is taken to wind up to STRIKE_DEFAULT.x and meet at .y.
const STRIKES: Dictionary[String, Vector2] = {
	"sword_regular_a": Vector2(0.39, 0.54), "sword_regular_b": Vector2(0.36, 0.48),
	"grip_sword_regular_b": Vector2(0.36, 0.47), "melee_hook": Vector2(0.45, 0.58),
	"punch_cross": Vector2(0.17, 0.25), "sword_dash": Vector2(0.13, 0.185), "grip_sword_dash": Vector2(0.13, 0.19),
	"sword_attack": Vector2(0.215, 0.27), "grip_sword_attack": Vector2(0.22, 0.27), "grip_2h_stab": Vector2(0.21, 0.29),
	"spell_double_shoot": Vector2(0.0, 0.5),
}
const STRIKE_DEFAULT := Vector2(0.24, 0.4)
const FOLLOWED_BY: Dictionary[String, String] = {"cast_release": "cast_break", "cast_lost": "cast_break",
	"cast_struck": "cast_break"}
const LEFT: String = "left"
const RIGHT: String = "right"
const BETWEEN: String = "between"
const HAND_ANCHORS: Dictionary[String, String] = {"spell_double_enter": BETWEEN, "spell_double_idle": BETWEEN,
	"spell_double_shoot": BETWEEN, "spell_double_exit": BETWEEN}
## How far each swing clip carries the upper body forward on its own, up to its follow-through, as a share of the
## figure's height: the head's travel, the most of three bodies measured (Knight, Army_Knight_Blue,
## Ironbound_Marauder; the orc's is the longest, its big head bending furthest). The lunging slashes, the hook and
## the dash go 0.18-0.245 of the height; the heavy swing 0.08; the punch none. step_in() keeps the upper body
## BODY_GAP of the height from the other's middle, this travel and the lean (at LEAN_HEIGHT) counted.
const STRIKE_TRAVEL: Dictionary[String, float] = {"sword_regular_a": 0.18, "sword_regular_b": 0.245,
	"grip_sword_regular_b": 0.245, "melee_hook": 0.226, "sword_dash": 0.243, "grip_sword_dash": 0.243,
	"sword_attack": 0.082, "grip_sword_attack": 0.082, "grip_2h_stab": 0.063, "punch_cross": 0.0}
const TRAVEL_DEFAULT: float = 0.2
const BODY_GAP: float = 0.4
const LEAN_HEIGHT: float = 0.6
## The swings that take the shape (BodyActions.swing_plan()): the weapon blows and the backstab. A bash's lunge, a shot and a
## spell keep their clip's own pace.
const SHAPED: PackedStringArray = ["attack", "attack_unarmed", "attack_slash", "attack_thrust", "attack_thrust_heavy",
	"attack_heavy", "attack_chop", "attack_bash", "stab"]
## The speed of the wind-up, the strike and the follow-through, at power 0 (x) and 1 (y), times the action's own
## ACTION_SPEED: a heavy blow gathers slowly and snaps through; a dagger's is quick throughout. Power is
## HEFT_SHARE of the weapon's heft (heft()) and the rest the blow's weight (brace(), CombatBlows.blow_weight()).
const WINDUP_SPEED := Vector2(1.15, 0.65)
const STRIKE_SPEED := Vector2(1.25, 1.6)
const FOLLOW_SPEED := Vector2(1.1, 0.9)
const HEFT_SHARE: float = 0.55
## How heavy each kind of weapon swings, 0 to 1; a weapon in both hands is 1, a bare hand UNARMED_HEFT, and a figure
## whose weapon nobody named DEFAULT_HEFT.
const HEFT: Dictionary[String, float] = {"dagger": 0.2, "rapier": 0.35, "whip": 0.3, "light": 0.3, "sling": 0.3,
	"sword": 0.55, "curved": 0.5, "spear": 0.6, "staff": 0.55, "axe": 0.7, "hammer": 0.75, "mace": 0.7, "flail": 0.7,
	"club": 0.65, "greatsword": 1.0, "greataxe": 1.0, "polearm": 1.0, "odd": 0.6}
const UNARMED_HEFT: float = 0.3
const DEFAULT_HEFT: float = 0.5
## The weight a swing is braced with where nobody says (brace()): a plain hit.
const DEFAULT_WEIGHT: float = 0.4
## The stop at contact (hit-stop): both figures held this long, from a light hit (x) to the heaviest (y); a parried
## blow's is PARRY_STOP, and its blade then springs back along its own path (REBOUND_SECONDS at REBOUND_SPEED
## backwards) before the attacker takes its guard again over PARRIED_BLEND.
const HIT_STOP := Vector2(0.05, 0.08)
const PARRY_STOP: float = 0.05
const REBOUND_SPEED: float = 1.0
const REBOUND_SECONDS: float = 0.1
const PARRIED_BLEND: float = 0.2
## The body into the blow: leaned back in the wind-up and forward at contact, in radians at power 1, and eased
## back over the follow-through; and a drive of DRIVE (power 0 to 1) towards the other with every swing, never
## so far that the upper body comes within BODY_GAP of the other (step_in()).
const LEAN_BACK: float = 0.06
const LEAN_IN: float = 0.16
const DRIVE := Vector2(0.05, 0.25)
## The one struck recoils along the blow, RECOIL from the lightest (x) to the heaviest (y), out fast and eased back
## (recoil()).
const RECOIL := Vector2(0.1, 0.4)
## The library's slashes and hook are the first halves of combos, and end low in the lunge; their `_Rec` halves
## (bind_clips(): any clip with one) finish the follow-through standing, played as a "recover" one-shot at
## RECOVER_SPEED up to RECOVER_SHARE of the clip, which anything cuts short (act()).
const RECOVER_SPEED: float = 1.4
const RECOVER_SHARE: float = 0.78
## One-shots played faster than their clips' own pace. The duck is over in about 0.8 s, so the
## blows behind it do not go stale while it plays; the reactions below likewise stay near
## STALE_SECONDS.
const ACTION_SPEED: Dictionary[String, float] = {"dodge": 1.6, "flinch": 1.2, "stagger": 1.4,
	"stumble": 1.3, "panic": 1.3, "lunge": 1.3, "stab": 1.5, "totter": 1.5,
	"shake": 1.3, "stabbed": 0.8}
## One-shots that play only the start of their clip, as a share of its length, and blend back from
## there: the first moment of the chest hit is a flinch, the first shake of the head a balk, and
## Idle_Shield_Break has found its feet again seven tenths of the way through.
const ACTION_SHARE: Dictionary[String, float] = {"flinch": 0.6, "stagger": 0.7, "stumble": 0.32,
	"panic": 0.32, "totter": 0.4, "shake": 0.32}
## One-shots shown by moving the body alone where it has no clip for them, and for how long, in
## seconds: a refused move and a flight attempt always show something.
const PROCEDURAL: Dictionary[String, float] = {"stumble": 0.45, "panic": 0.55, "totter": 0.4}
## The lunge of a bash or a backstab, forward and back, in metres; the shove of a shattering blow,
## backwards; the half-step of a balk; and the glance aside of a flight attempt, in radians.
const LUNGE: float = 0.35
const SHOVE: float = 0.3
const BALK: float = 0.12
const GLANCE: float = 0.7
## The dodge's step aside: how far the body sways, in metres, and how long out and back take.
const DODGE_SWAY: float = 0.25
const DODGE_SWAY_SECONDS: float = 0.4
## The earthquake's totter: a smaller sway than the dodge's, over the totter's own short time.
const TOTTER_SWAY: float = 0.1
## What a figure held fast -- entangled in webs or roots -- does not do: nothing that swings or moves
## the body along the floor. Its hits, flinches and head shakes still play.
const HELD_STILL: PackedStringArray = ["attack", "attack_unarmed", "lunge", "stab", "dodge", "stagger", "reel",
	"totter", "stumble", "fidget", "attack_slash", "attack_thrust", "attack_thrust_heavy", "attack_heavy",
	"attack_chop", "attack_bash", "shoot", "shoot_sling", "aim", "reload", "draw", "sheathe", "shoot_bow", "aim_bow"]
## Actions that take every clip their row finds in turn rather than the first (BodyModel.bind_clips(), BodyActions.start()).
const ROTATING: PackedStringArray = ["attack_slash", "attack_heavy"]
## The lasting looks of the harmful states MUME tells of, by MMapper's word, drawn over the whole body
## until MUME says the state ended or the figure leaves: blind a slight darkening, poisoned a green
## cast, entangled the faint grey of the webs. Bleeding has no tint, only its drips (BLEED_EVERY).
## Kept faint: they are a hint on a figure, not a lamp.
const CONDITION_TINTS: Dictionary[String, Color] = {
	"blind": Color(0.02, 0.02, 0.05, 0.26),
	"poisoned": Color(0.32, 0.62, 0.24, 0.18),
	"entangled": Color(0.82, 0.82, 0.76, 0.15),
}
## A bleeding figure lets a drop fall every so often, at random within the range, in seconds.
const BLEED_EVERY: Vector2 = Vector2(1.4, 3.0)
const DRIP_COLOUR := Color(0.45, 0.04, 0.03)
## A pulse's rise to its colour and fall back, in seconds: see pulse().
const PULSE_RISE: float = 0.12
const PULSE_FALL: float = 0.5
## Crossfade into and out of a one-shot.
const BLEND_SECONDS: float = 0.15
## The reel (BodyActions.swing_plan()): the stretch of the knockback where the body is thrown back but still on its feet,
## from REEL_START (upright: the torso 11-19 degrees off the vertical on three bodies measured) to REEL_SHARE
## (31-34 degrees back, the limit), at REEL_SPEED; held REEL_HOLD, and played back to REEL_START at
## REEL_BACK_SPEED. The clip before REEL_START is doubled over and after 0.24 falls. The weight is the recoil's
## (RECOIL), not a lean on top.
const REEL_START: float = 0.1
const REEL_SHARE: float = 0.17
const REEL_SPEED: float = 0.7
const REEL_HOLD: float = 0.12
const REEL_BACK_SPEED: float = 0.5
const REEL_BLEND: float = 0.2
const REEL_FADE_SPEED: float = 0.3
## How long an idle figure stands still before it fidgets, at random within the range.
const FIDGET_EVERY: Vector2 = Vector2(9.0, 24.0)

## MUME's `position` field, and the few words the client adds to it, mapped onto the poses above.
## A fighter stands, and play() swaps the idle for a guard while engaged where the model has one.
## Resting is kept apart from sitting. Stunned, incapacitated, mortally wounded and dying are all
## down: lying hurt, dazed, not dead. `bashed` is down on the floor after a knockdown, and `riding`
## is seated on the mount given to set_mounted().
const POSES: Dictionary[String, String] = {
	"standing": "idle",
	"fighting": "idle",
	"stunned": "down",
	"sitting": "sit",
	"resting": "rest",
	"sleeping": "sleep",
	"bashed": "bashed",
	"down": "down",
	"incapacitated": "down",
	"dying": "down",
	"mortally wounded": "down",
	"dead": "die",
	"riding": "ride",
}
## The words that get a figure up off the floor it was knocked to. Sitting does not: MUME's own
## word for someone bashed is sitting, until they stand.
const RISING_WORDS: PackedStringArray = ["standing", "fighting", "resting", "sleeping", "riding",
	"stunned", "incapacitated", "dying", "mortally wounded", "dead", "down"]

const CarriedLight = preload("res://src/runtime/bodies/carried_light.gd")
const BodyLife = preload("res://src/runtime/bodies/body_life.gd")
const SaddleLock = preload("res://src/runtime/bodies/saddle_lock.gd")
## What a rider does from the saddle (FIX.16.1, the user, 2026-09-29): swings, hits taken, parries,
## dodges and the reactions, played from the waist up while SaddleLock holds the legs on the mount.
## Also every armed swing and block (act_armed()): the actions starting "attack" or "hit_".
const SADDLE_ACTIONS: PackedStringArray = ["parry", "block", "dodge", "flinch", "stagger", "reel", "lunge", "stab",
	"totter"]
## A mounted fighter's stance (docs/current/session-and-protocol.md, "From the saddle"): the mount stands quartering, the one fought
## MOUNT_BEARING to the right of its heading -- the weapon's side, clear of the mount's own neck and head -- and
## SADDLE_REACH from the saddle (two riders SADDLES_APART, saddle to saddle). The rider turns in the saddle to
## the one fought (SaddleLock.aim), no further than AIM_MOST either way, at AIM_SPEED radians a second, for as
## long as it fights or AIM_HOLD seconds after the last blow.
const MOUNT_BEARING: float = 1.047
const SADDLE_REACH: float = 1.3
const SADDLES_APART: float = 1.65
const AIM_MOST: float = 1.22
const AIM_SPEED: float = 5.0
const AIM_HOLD: float = 3.0
## How long a mount takes to turn to its fighting stance (face_foe()), and how far off it may stand before it
## turns again: a mount does not shuffle with every blow.
const MOUNT_TURN_SECONDS: float = 0.35
const MOUNT_TURN_SLACK: float = 0.26
## A rider's body moves from the saddle: the lean of a blow is the trunk's alone, SADDLE_LEAN times the lean a
## figure on its feet takes with its whole body; a dodge leans SADDLE_ROLL radians aside for each metre the feet
## would have stepped. The drive into a blow is the mount's, a surge forward of the on-foot drive (DRIVE), never
## so far that the one fought comes more than SURGE_BEARING abeam; and a rider struck gives ground with its
## mount, RIDER_RECOIL of the on-foot recoil, the mount shying with its own flinch from SHY_FROM of weight.
## A rider striking at someone lower than its saddle stoops to them: the trunk bent STOOP radians forward at
## contact for each metre its chest (CHEST_HEIGHT of its height above its feet) is above the other's shoulders
## (SHOULDER_HEIGHT of theirs), at most STOOP_MOST -- or the blade passes over the head of one on foot.
const STOOP: float = 0.8
const STOOP_MOST: float = 0.5
const CHEST_HEIGHT: float = 0.5
const SHOULDER_HEIGHT: float = 0.8
const SADDLE_LEAN: float = 1.6
const SADDLE_ROLL: float = 1.0
const SURGE_BEARING: float = 1.31
const RIDER_RECOIL: float = 0.5
const SHY_FROM: float = 0.65
## How long the saddle's hold on the legs takes to let go when the rider leaves the saddle: the
## slower crossfade BodyActions.resume() gives a change between a floor pose and another.
const SADDLE_RELEASE_SECONDS: float = 0.35
const BodyProps = preload("res://src/runtime/bodies/body_props.gd")
const PoseLibrary = preload("res://src/runtime/bodies/pose_library.gd")
const WeaponKinds = preload("res://src/runtime/data/weapon_kinds.gd")
const WeaponProps = preload("res://src/runtime/bodies/weapon_props.gd")
## The flesh between a rider's hip joints and the saddle, as a share of the rider's height.
const SEAT_DEPTH: float = 0.06

## How a body that is not really there is drawn. One material for every such figure.
const SPIRIT_SHADER: Shader = preload("res://src/runtime/world/shaders/spirit.gdshader")

## Above this speed, in room units a second, a figure runs rather than walks. A room is sixteen
## across, and a step on its own crosses it in a third of a second (MovementTiming.STEP_SECONDS).
## Kept for callers; the gait now follows gait_for(), which this no longer decides.
const RUN_SPEED: float = 8.0
const SNEAK_PACE: float = 0.9
const GAITS: PackedStringArray = ["sneak", "walk", "jog", "run"]
const LOOPED_SPANS: Dictionary[String, Vector2] = {"fixing_kneeling": Vector2(0.8, 4.0)}
## Each gait's own ground speed, in metres a second on the library's mannequin, from the root motion
## the library's _RM files bake in: Walk 1.30 m in 1.33 s, Jog_Fwd 5.0 m in 0.93 s, Sprint 5.50 m
## in 0.67 s. A body goes as fast as its legs are long, so these scale with its height.
const GAIT_SPEEDS: Dictionary[String, float] = {"sneak": SNEAK_PACE, "walk": 0.97, "jog": 5.36, "run": 8.25}
const FigureSize = preload("res://src/runtime/core/figure_size.gd")
const MANNEQUIN_HEIGHT: float = FigureSize.MANNEQUIN_HEIGHT
## How much faster than their legs figures cross the map. A room is sixteen across and a step
## crosses it in a third of a second, so the world is drawn compressed: at this pace a single step
## is a jog at the jog's own cadence, quicker steps sprint, and a mob stepping into its place walks.
const WORLD_PACE: float = 9.5
## How far a gait's playback may be sped up or slowed down to match the ground, beyond which the
## next gait is chosen instead or the feet are let slide.
const GAIT_SCALE: Vector2 = Vector2(0.6, 1.8)
## How long turning to face the way it is going takes.
const TURN_SECONDS: float = 0.12
const SWIM_DEPTH: Dictionary = {"swim_idle": 0.15, "swim": -0.08, "float_idle": 0.15, "float": -0.04,
	"dive_idle": 0.62, "dive": 0.8}
## How long the body takes to settle to a new depth.
const FLOAT_SECONDS: float = 0.35

## The walk under way (move_path()). Ended only by stop_moving(), however the walk ends (FIX.867).
var motion: Tween
var turning: Tween
var target_position: Vector3
## The name over the head: smaller than a plain plate and wrapped onto up to three lines (Nameplate.wrap_names()).
## Its title and colour are set on it (Nameplate.set_title(), set_colour()).
var plate := EntityView.name_plate()
## What the figure does, by its parts (src/bodies/): what is drawn on and around the body (the rings, the spirit, the layer of a
## condition or a pulse), what its animation plays and when, the body moved by hand, the saddle, what it holds, its fade and fall
## and its drawn size far off (BodyHold). Each keeps its own state; callers use them directly (FEAT.88: no forwarders here).
## The body itself is built by BodyModel, onto the members below (model, skeleton, animator, clips, ...).
var marks := BodyMarks.new(self)
var actions := BodyActions.new(self)
var moves := BodyMoves.new(self)
var saddle := BodySaddle.new(self)
var weapons := BodyWeapons.new(self)
var fader := BodyFade.new(self)
var sizing := BodyHold.new(self)
var finish: String = ""
var look: Dictionary = {}
## True while this figure is drawn as a spirit: see BodyMarks.set_spirit().
var spirit: bool = false
## True while a camera looks out through this figure's eyes, and the figure is hidden for it: see
## set_first_person().
var first_person: bool = false

var animator: AnimationPlayer
## The profile stage always uses the detailed player texture, regardless of world quality.
var high_quality_preview: bool = false
## What this figure goes back to when it is not walking somewhere.
var _pose: String = "idle"
## Pose name to the clip on this particular model that answers it.
var clips: Dictionary[String, String] = {}
## Action name to the clip that answers it, for the one-shots in ACTION_CLIPS.
var action_clips: Dictionary[String, String] = {}
## The clips this body was given for itself (its appearance's "clips", override_clips()): state or action -> clip.
var own_clips: Dictionary[String, String] = {}
## True while this figure is in a fight, which swaps its idle for a guard where it has one.
var engaged: bool = false
## True while this figure holds a delayed action -- a spell being concentrated on.
var casting: bool = false
var sneaking: bool = false
var stalking: bool = false
var hiding: bool = false
var held: String = ""
var fidget_at: float = 0.0
## Pose and base the figure was in before this set_pose, to pick a transition.
var _previous_pose: String = "idle"
var dead: bool = false:
	set(value):
		dead = value
		_show_veil()
var veiled: bool = false
## The pose MUME last gave, as a POSES value: what the figure should be showing once nothing else
## is under way. _pose keeps the older, coarser name (resting is "sit" there), which tests read.
var _want: String = "idle"
## The pose the body is showing now, or "" when it has not shown one yet. Transitions go from this.
var shown: String = ""
## True from a knockdown until MUME gets the figure up: see RISING_WORDS.
var floored: bool = false
## From pose to pose, the clip and stretch that carries a figure between them on this body.
var transitions: Dictionary[String, Array] = {}
## True while the gait is forced to the sprint: see set_hurry().
var hurry: bool = false
## The gait playing while the figure moves, and the playback speed matched to its ground speed.
var _gait: String = ""

## The gait the figure walks in now (walk, jog, run), or "" while it does not walk: see move_path().
func gait() -> String:
	return _gait

func stride() -> float:
	if _gait.is_empty() or not moving() or animator == null or not animator.is_playing() or target() == "ride":
		return -1.0
	var length: float = animator.current_animation_length
	return fposmod(animator.current_animation_position, length) / length if length > 0.0 else -1.0

var gait_scale: float = 1.0
const BODY_WIDTH: float = 0.6
const TALL_HEIGHT: float = 2.0
const TALL_WIDTH: float = 0.5
const LENGTH_WIDTH: float = 0.5
var body_length: float = 0.0
var _height: float = HEIGHT
## True where the figure is known to have a seat, so that sitting is the chair: see set_seat().
var seat: bool = false
## The body's skeleton, where it has one: the retargeted body's own, or the model's.
var skeleton: Skeleton3D
## Breathing and the daze on held poses: see body_life.gd.
var life: SkeletonModifier3D
## The props given with attach_accessory(), kind and params, kept to be put back on a new body.
var _worn: Array[Dictionary] = []
## Every clip a ROTATING action's row found, and how many times each has played.
var variants: Dictionary[String, Array] = {}
## The ground speed of the move under way, in room units a second.
var _ground_speed: float = 0.0
## How the figure is in the water of its room (set_water()): "" on dry ground and in the shallows,
## "swim" in open water, "float" in the river under a bridge, "dive" at the bottom of the water.
var water: String = ""
## The model, where build_model() stood it, and how far it is lowered or lifted from there now, for
## the water: see SWIM_DEPTH.
var model: Node3D
var model_y: float = 0.0
var float_offset: float = 0.0
var _floating: Tween
var model_z: float = 0.0
var model_yaw: float = 0.0
var model_pitch: float = 0.0
var recoveries: Dictionary[String, String] = {}
## What MUME has said is on this figure, by MMapper's word for it ("armour", "sanctuary", "blind", ...),
## to when it last said it took hold or was renewed, in seconds on the ticks clock. MUME gives no
## durations and tells only changes -- an effect already on when the client connected, or one MUME
## does not announce, is not here, and one it never says wore off stays -- so this is a best guess
## until MUME says more. CombatDirector keeps it (on_affect(), on_afflicted(), on_death()) through
## set_affect(); TODO 8.2's affects row is to read it, and nothing else does yet. It goes with the
## figure: a mob that leaves the room takes its record, and its tint, with it.
var affects: Dictionary[String, float] = {}

## Draws whatever the creature catalogue resolved: a model from an extracted character
## pack, scaled to the height the archetype stands at. The model is measured rather than
## assumed, because every pack has its own idea of scale and none of them agree. Two optional
## fields dress it further: "clips", state or action to clip name, over what the body's clips
## would otherwise answer (override_clips()); and "accessories", the props it carries or wears,
## each a kind or a Dictionary with a "kind" and its params (attach_accessory()).
func configure_creature(appearance: Dictionary, title: String) -> void:
	var at_x: int = Time.get_ticks_usec()
	configure_creature_x(appearance, title)
	RoomOccupantsDrawn.spent("configure_creature", at_x)

func configure_creature_x(appearance: Dictionary, title: String) -> void:
	look = appearance
	var tint: Color = appearance.get("tint", Color(0.55, 0.53, 0.48))
	var height: float = TypedRead.num(appearance, "height", HEIGHT)
	_height = height
	weapons.side = str(appearance.get("side", ""))
	finish = str(appearance.get("finish", ""))
	var path: String = str(appearance.get("model", ""))
	if not BodyModel.build_model(self, path, height):
		BodyModel.build_capsule(self, MaterialLibrary.standard(tint, 0.65))
	elif Silhouettes.is_path(path):
		Silhouettes.paint(model, tint)
	elif UnseenLook.SKINS.has(finish):
		UnseenLook.wear(model, finish)
	var own: Variant = appearance.get("clips", {})
	if own is Dictionary:
		var own_clips: Dictionary = own
		BodyModel.override_clips(self, own_clips)
	_worn.clear()
	var worn: Variant = appearance.get("accessories", [])
	if worn is Array:
		for entry: Variant in worn:
			if entry is Dictionary:
				var accessory: Dictionary = entry
				attach_accessory(str(accessory.get("kind", "")), accessory)
			else:
				attach_accessory(str(entry), {})
	plate.position.y = height + 0.32
	if plate.get_parent() == null:
		add_child(plate)
	plate.set_title(title)

## `identity` picks which body this is: the same identity always the same one, so a character keeps its looks with its name.
func configure(tint: Color, title: String, identity: String = "") -> void:
	_height = HEIGHT
	if not BodyModel.build_character(self, identity):
		BodyModel.build_capsule(self, MaterialLibrary.standard(tint, 0.65))
	plate.position.y = HEIGHT + 0.32
	if plate.get_parent() == null:
		add_child(plate)
	plate.set_title(title)

## A plate for a figure's name (see `plate`).
static func name_plate() -> Nameplate:
	var made := Nameplate.new()
	made.wrap_names()
	return made

## A social's icon over the head for a second (SocialBillboard, raised by SocialDirector); a newer one
## replaces it. `aim` sends it flying to someone (SocialBillboard.raise). Not while a camera looks out
## through this figure's eyes.
func show_social(social: String, race: String, category: String, aim: Dictionary = {}) -> SocialBillboard:
	return null if first_person else SocialBillboard.raise(self, social, race, category, _height, aim)

func figure_height() -> float:
	return _height

func body_width() -> float:
	if model == null or not is_instance_valid(model):
		return BODY_WIDTH
	var upright: float = _height * TALL_WIDTH if _height > TALL_HEIGHT else BODY_WIDTH
	return maxf(BODY_WIDTH, maxf(upright * model.scale.x / maxf(model.scale.y, 0.001), body_length * LENGTH_WIDTH))

func _init() -> void:
	HeldNodes.own(self)

## Swaps the body for another, keeping the figure: where it stands and faces, its plate and target
## ring, whether it is fighting or holding a spell, and its pose, down on the floor included. A hand
## choosing a body in the mob panel changes how a creature looks, not what it is doing; a figure
## built afresh instead would stand up, lose the target ring and let its spell go.
func rebody(appearance: Dictionary, title: String) -> void:
	var at_x: int = Time.get_ticks_usec()
	rebody_x(appearance, title)
	RoomOccupantsDrawn.spent("rebody", at_x)

func rebody_x(appearance: Dictionary, title: String) -> void:
	var was_spirit: bool = spirit
	var was_worn: Array[Dictionary] = _worn.duplicate()
	marks.set_spirit(false)
	# The old body goes back to the room's pool, where it came from one (RigPool).
	BodyModel.surrender(self)
	for child: Node in get_children():
		if child == plate or marks.owns(child):
			continue
		remove_child(child)
		child.queue_free()
	animator = null
	clips.clear()
	action_clips.clear()
	own_clips.clear()
	transitions.clear()
	skeleton = null
	life = null
	# The saddle's hold went with the old body's skeleton; the new body is held again below.
	saddle.forget_body()
	model = null
	# The old body's meshes are gone with their overlay; the new one gets the tint again below.
	marks.forget_body()
	# A one-shot under way was one of the old body's clips.
	actions.cut()
	configure_creature(appearance, title)
	if saddle.mount != null:
		saddle.hold_saddle(true)
	# Props a caller hung on the old body, rather than the appearance, go on the new one too.
	for entry: Dictionary in was_worn:
		if TypedRead.flag(TypedRead.dict(entry, "params"), "carried") or not _worn.any(func(on: Dictionary) -> bool: return str(on.get("kind", "")) == str(entry.get("kind", ""))):
			hang_accessory(str(entry.get("kind", "")), TypedRead.dict(entry, "params"))
	# And what it holds: weapons.
	weapons.hang_weapons()
	if was_spirit:
		marks.set_spirit(true)
	if first_person:
		set_first_person(true)
	marks.refresh_overlay()
	# As faded and as fallen as the old body was.
	fader.refresh()
	shown = ""
	if dead or target() == "die":
		fader.lie_still()
		return
	if moving():
		actions.play(_gait if not _gait.is_empty() else "walk")
	else:
		actions.resume()

## MUME's word says this figure rides (the `riding` pose) and it sits no mount: whoever knows which mount is its
## own seats it (RoomOccupants.seat_player(), from Room.Chars; FIX.868: after a ZBLAM the figure gets up to ride
## again, and it is put back in the saddle rather than left standing while its mount walks on).
signal saddle_wanted

signal placed

## Takes MUME's position word. Applied once the figure stops if it is walking, and through the
## transition between the two where the model has one: sitting down, standing up, getting off
## the floor.
func set_pose(position_name: String) -> void:
	apply_pose(position_name)
	if _want == "ride" and saddle.mount == null:
		saddle_wanted.emit()

## set_pose()'s work: the pose, without the saddle's question.
func apply_pose(position_name: String) -> void:
	var word: String = position_name.to_lower()
	var next: String = POSES.get(word, "idle")
	var was_floored: bool = floored
	if word in RISING_WORDS:
		floored = false
	if next == _want and was_floored == floored:
		return
	_previous_pose = _pose
	_want = next
	_pose = "sit" if next == "rest" else next
	if next != "die" and dead:
		dead = false
	if next in LYING_POSES and saddle.mount != null:
		# Nobody stays in the saddle asleep, hurt or dead.
		saddle.set_mounted(null)
	if target() in LYING_POSES and next != "sleep" and moving():
		# Down where it is: a figure that falls on its way somewhere does not finish the walk. Shown below, once the
		# one-shot under way is cut.
		stop_moving(false)
	# A fidget gives way to anything MUME says, and a blow, a swing or a transition gives way to
	# going down: nobody finishes a flourish before they fall.
	var falling: bool = target() in LYING_POSES and next != "sleep"
	if actions.acting == "fidget" or (falling and not actions.acting.is_empty() and actions.acting != "knockdown" and actions.acting != "die"):
		actions.cut()
	if moving() or not actions.acting.is_empty():
		# Shown once the walk or the one-shot under way is over, whatever its age: a pose is what
		# the figure is, not a reaction that may be dropped.
		return
	actions.resume()

## What the figure should show once nothing else is under way: the pose MUME gave, kept on the
## floor after a knockdown until MUME gets it up, in the saddle while it has a mount, and on a
## chair where it has one.
func target() -> String:
	var want: String = _want
	if want == "ride" and saddle.mount == null:
		# Riding with nothing to ride stands.
		want = "idle"
	if floored and (want == "idle" or want == "sit"):
		want = "bashed"
	if saddle.mount != null and (want == "idle" or want == "sit" or want == "rest"):
		want = "ride"
	if want == "sit" and seat and clips.has("chair"):
		want = "chair"
	return want

## Swaps the figure's idle for a guard while it fights. Packs without a guard keep their idle.
func set_engaged(on: bool) -> void:
	if engaged == on:
		return
	engaged = on
	if actions.acting.is_empty() and not moving():
		actions.resume()

func moving() -> bool:
	return strolling or (motion != null and motion.is_running())

func bound_for() -> Vector3:
	var walker: EntityView = saddle.mount if saddle.mount != null and is_instance_valid(saddle.mount) else self
	var above: Node3D = walker.get_parent_node_3d()
	return above.to_global(walker.target_position) if walker.moving() and above != null else global_position

## True while the figure is down on the floor full length -- dead, lying hurt, knocked down or
## asleep -- which is when it is not walked anywhere: see move_path().
func is_down() -> bool:
	return target() in LYING_POSES

## Starts or stops holding a delayed action. Starting plays the wind-up where the model has one;
## the hold itself is the casting loop, over whatever the figure was doing.
func set_casting(on: bool) -> void:
	if casting == on:
		return
	casting = on
	if on and actions.act("cast_start"):
		return
	if actions.acting.is_empty() and not moving():
		actions.resume()

## The room's pool of built bodies, where the figure is one of a room's (RoomOccupantsBodies.build_view()): its
## body is taken from there where one of its model is kept, and goes back there (surrender_body()). Null for
## every other figure, whose body is built and freed as it always was.
var rigs: RigPool

## Takes the figure away for good: its body goes back to the pool, the rest is freed. What RoomOccupants calls
## where it used to call queue_free().
func retire() -> void:
	stop_moving(false)
	for tween: Tween in [turning, _floating]:
		if tween != null and tween.is_valid():
			tween.kill()
	BodyModel.surrender(self)
	queue_free()

static func anchor_of(clip: String) -> String:
	return HAND_ANCHORS.get(clip.get_file().split("|")[-1].to_lower(), RIGHT)

func hand_anchor() -> Vector3:
	var clip: String = str(animator.current_animation) if animator != null else ""
	match anchor_of(clip):
		LEFT:
			return hand_point(LEFT)
		BETWEEN:
			return (hand_point(LEFT) + hand_point(RIGHT)) * 0.5
	return hand_point(RIGHT)

func hand_point(side: String) -> Vector3:
	if skeleton != null and is_instance_valid(skeleton):
		var bone: int = skeleton.find_bone("LeftHand" if side == LEFT else "RightHand")
		if bone < 0:
			bone = skeleton.find_bone("RightHand")
		if bone >= 0:
			return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
	return global_position + Vector3.UP * figure_height() * global_transform.basis.get_scale().y * 0.6

## How long the clip a pose plays lasts, in seconds; 0 where the figure has none.
func clip_length(pose: String) -> float:
	if animator == null:
		return 0.0
	var clip: String = str(clips.get(pose, ""))
	return animator.get_animation(clip).length if not clip.is_empty() and animator.has_animation(clip) else 0.0

func has_action(action: String) -> bool:
	return action_clips.has(action)

## The model where its offsets add up to (BodyMoves: nudge_z, sway_x, recoil_by, lean_by).
##
## A rider's body stays on the saddle: its lean, its sway and what a blow throws it are its trunk's
## (SaddleLock.bend), and whoever rides this figure goes with its model (_carry()).
func place_model() -> void:
	if model == null or not is_instance_valid(model):
		return
	if saddle.mount != null and saddle.lock != null and is_instance_valid(saddle.lock):
		model.position.x = 0.0
		model.position.z = model_z
		model.rotation.x = model_pitch
		saddle.lock.bend = (Vector2(-moves.sway_x * SADDLE_ROLL, moves.lean_by) + moves.thrown) * SADDLE_LEAN
		return
	model.position.x = moves.sway_x + moves.recoil_by.x
	model.position.z = model_z + moves.nudge_z + moves.recoil_by.y
	model.rotation.x = model_pitch + moves.lean_by
	if not saddle.riders.is_empty():
		_carry()

## The pose a gait, the guard or a held spell stands in, for choosing a transition.
static func base(pose: String) -> String:
	if pose in GAITS or pose in ["combat", "cast"]:
		return "idle"
	return pose

## What a figure is to the player, shown as a thin faint ring on the ground outside the target's (set_bond()): nothing,
## a player of their group, a follower of theirs, the follower their orders go to, the player themselves.
enum Bond { NONE, GROUP, FOLLOWER, PICKED, SELF }
const BOND_COLOURS: Array[Color] = [Color.BLACK, Color(0.56, 0.84, 0.62), Color(0.56, 0.84, 0.62), Color(0.96, 0.80, 0.42),
	Color(0.24, 0.8, 0.82)]
## The ring's inner and outer radius: a group's player, a follower and oneself, and the wider one of the follower picked.
const BOND_RING := Vector2(0.655, 0.675)
const BOND_RING_PICKED := Vector2(0.645, 0.685)
const BOND_ALPHA: float = 0.35
var bond: Bond = Bond.NONE

## One of the player's own who is close to death (TODO 12.3; CombatGroup.mark_group()): the ring is the wider
## one in the danger colour for as long, whatever it was, and what it was again after.
const PERIL_COLOUR := Color(0.96, 0.42, 0.36)
var peril: bool = false

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"bodies.entity_view")
	process_frame_work(_delta)
	FrameBudget.end(&"bodies.entity_view")

func process_frame_work(_delta: float) -> void:
	sizing.hold()
	actions.drive_speed(Time.get_ticks_msec() / 1000.0)
	if saddle.mount != null:
		saddle.follow_mount()
		saddle.turn_in_saddle(_delta)
	if affects.has("bleeding"):
		marks.bleed()
	if animator == null or dead or engaged or not actions.acting.is_empty() or moving() or target() != "idle" or swims() \
			or not held.is_empty() or hiding:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	if now < fidget_at:
		return
	fidget_at = now + randf_range(FIDGET_EVERY.x, FIDGET_EVERY.y)
	actions.act("fidget")

func move_to(destination: Vector3, duration: float = 0.18) -> void:
	move_path(PackedVector3Array([destination]), duration)

func move_path(points: PackedVector3Array, duration: float) -> void:
	if points.is_empty() or is_queued_for_deletion():
		return
	if saddle.mount != null and is_instance_valid(saddle.mount):
		# The mount carries its rider, at the mount's own gait: see set_mounted().
		target_position = points[-1]
		saddle.mount.move_path(points, duration)
		return
	if not is_inside_tree():
		stop_moving(false)
		target_position = points[-1]
		position = target_position
		return
	if is_down():
		# A figure that is down does not get up to walk. Sent somewhere all the same -- the player's
		# own body, say, with MUME's word for its position not yet caught up -- it is put there.
		target_position = points[-1]
		position = target_position
		# A walk cut here shows the pose again; one lying still is left as it lies.
		stop_moving(moving())
		return
	target_position = points[-1]
	var length: float = 0.0
	var previous: Vector3 = position
	for point: Vector3 in points:
		length += previous.distance_to(point)
		previous = point
	if length < 0.001:
		position = target_position
		stop_moving()
		return
	# The walk under way gives way to this one, which plays its own gait at once.
	stop_moving(false)
	motion = create_tween()
	_ground_speed = length / maxf(duration, 0.001)
	_gait = gait_for(_ground_speed)
	gait_scale = clampf(_ground_speed / natural_speed(_gait), GAIT_SCALE.x, GAIT_SCALE.y)
	# The gait plays over whatever one-shot plays now: that one-shot is over (FIX.889), so the walk's end resumes the pose.
	actions.yield_to_walk()
	var wait: float = actions.acting_until - Time.get_ticks_msec() / 1000.0 if actions.acting == "transition" else 0.0
	if wait > 0.0:
		# Getting up first -- off the floor, say -- and walking once on its feet.
		motion.tween_interval(wait)
		motion.tween_callback(func() -> void: actions.play(_gait))
	else:
		actions.play(_gait)
	motion.finished.connect(stop_moving)
	previous = position
	for point: Vector3 in points:
		var segment_length: float = previous.distance_to(point)
		if segment_length > 0.001:
			# Share one bounded time budget across the route; no per-waypoint delay.
			motion.tween_method(_travel, previous, point, duration * segment_length / length)
		previous = point

func step_ahead(delta: float) -> Vector3:
	if saddle.mount != null and is_instance_valid(saddle.mount):
		return saddle.mount.step_ahead(delta)
	if motion == null or not motion.is_running() or actions.acting == "transition":
		return Vector3.ZERO
	var way: Vector3 = target_position - position
	way.y = 0.0
	var moved: Vector3 = way.limit_length(_ground_speed * delta)
	var parent: Node3D = get_parent_node_3d()
	return parent.global_basis * moved if parent != null else moved

func _travel(point: Vector3) -> void:
	if ground_under.is_valid():
		point.y = TypedRead.num_of(ground_under.call(point))
	position = point
	_carry()

const STROLL_TURN: float = 12.0
var strolling: bool = false

func stroll(to: Vector3, speed: float, delta: float) -> void:
	if saddle.mount != null and is_instance_valid(saddle.mount):
		saddle.mount.stroll(to, speed, delta)
		target_position = to
		return
	var way: Vector3 = to - position
	if not strolling:
		stop_moving(false)
		strolling = true
		actions.yield_to_walk()
	var gait: String = gait_for(speed)
	_ground_speed = speed
	if gait != _gait:
		_gait = gait
		gait_scale = clampf(speed / natural_speed(gait), GAIT_SCALE.x, GAIT_SCALE.y)
		actions.play(gait)
	if Vector2(way.x, way.z).length_squared() > 0.0:
		rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), 1.0 - exp(-STROLL_TURN * delta))
	target_position = to
	position = to
	_carry()

## Where the ground stands under a point of the parent's space the figure walks over (move_path()), as a height in
## that space, the point's own height telling a level from the one above or below; unset, the walk keeps the straight
## line between its points. RoomOccupants sets it to its grounded() for the room's people: their places stand on the
## room's shaped ground, and a walk from one to the next went straight through the hill between them or over the hollow
## (up to 1.9 under or over the drawn ground on steep Misty Mountains rooms, tools/figures_ground_probe.gd; the user,
## 2026-10-02: "mobs (guard, orc) are either sinking in terrain or standing high above").
var ground_under: Callable = Callable()

## Stands the figure, at rest where it is, at `height` in its parent's space, its riders with it: the ground under it
## changed (RoomOccupants.settle_heights()). Nothing else of it changes: what it is doing, where it faces.
func rest_on(height: float) -> void:
	# STAND (Placement): on the ground the crowd reads under it (RoomOccupants.grounded()).
	Placement.place(self, Placement.spot(func(_at: Vector3) -> float: return height), Placement.Footing.STAND)
	target_position.y = height
	_carry()

## One step of a turn (face_towards()), riders turning with it as for _travel().
func _turn(yaw: float) -> void:
	rotation.y = yaw
	_carry()

func _carry() -> void:
	for rider: Variant in saddle.riders:
		if not is_instance_valid(rider):
			continue
		var rider_view: EntityView = rider
		if rider_view.saddle.mount == self:
			rider_view.saddle.follow_mount()
	placed.emit()

## The one end of a walk, however it ends: walked to its end (the tween's finished), cut by the next move, a snap, a
## zero-length move, a fall, the figure seated on a mount, taken away or dying on its way out. The tween goes and the
## gait with it, its clip and its pace; the pose comes back unless `resume_pose` is off, for a caller that shows what
## comes next itself (the next walk's gait, a fall's pose). FIX.867: the gait outlived the walk where a walk was cut
## another way. No other code kills `motion` (docs/contracts/facts.json, figure.gait).
func stop_moving(resume_pose: bool = true) -> void:
	if motion != null and motion.is_valid():
		motion.kill()
	motion = null
	strolling = false
	_gait = ""
	gait_scale = 1.0
	if resume_pose:
		actions.resume()

## The gait for going `speed` room units a second: the walk, the jog or the sprint whose own pace,
## scaled to this body and the world's (natural_speed()), is nearest, the boundaries lying halfway
## between them in proportion. set_hurry() forces the sprint.
func gait_for(speed: float) -> String:
	if hurry:
		return "run"
	if (sneaking or stalking) and clips.has("sneak"):
		return "sneak"
	var walk: float = natural_speed("walk")
	var jog: float = natural_speed("jog")
	if speed < sqrt(walk * jog):
		return "walk"
	if speed < sqrt(jog * natural_speed("run")):
		return "jog"
	return "run"

## How fast a gait carries this body over the map at its own cadence, in room units a second: at the
## size it stands at, which in a miniature walked in place is the miniature's.
func natural_speed(gait: String) -> float:
	return TypedRead.num_of(GAIT_SPEEDS.get(gait, GAIT_SPEEDS["walk"])) * (_height / MANNEQUIN_HEIGHT) * WORLD_PACE * scale.y

## While on, moves sprint whatever their pace: fleeing. Off, the gait follows the ground speed.
func set_hurry(on: bool) -> void:
	if hurry == on:
		return
	hurry = on
	_change_gait()

func _change_gait() -> void:
	if moving() and not _gait.is_empty():
		_gait = gait_for(_ground_speed)
		gait_scale = clampf(_ground_speed / natural_speed(_gait), GAIT_SCALE.x, GAIT_SCALE.y)
		actions.play(_gait)

func set_sneaking(on: bool) -> void:
	if sneaking != on:
		sneaking = on
		_change_gait()

func set_stalking(on: bool) -> void:
	if stalking != on:
		stalking = on
		_change_gait()

func set_hiding(on: bool) -> void:
	if hiding != on:
		hiding = on
		_show_stance()

func set_veiled(on: bool) -> void:
	veiled = on
	_show_veil()

func _show_veil() -> void:
	fader.veil(veiled and not dead)

func set_held_pose(pose: String) -> void:
	if held != pose:
		held = pose
		_show_stance()

func _show_stance() -> void:
	if actions.acting.is_empty() and not moving():
		actions.resume(0.35)

## Says how the figure is in the water of the room it stands in: "" on dry ground or in the
## shallows, where it walks as ever; "swim" in water too deep to stand in, a river, a lake, rapids,
## where it treads water or swims along, lowered into it (SWIM_DEPTH); "float" the same in the river
## under a bridge, lowered half as far; "dive" at the bottom of the
## water, where it swims clear of the bottom. A figure with no swimming clips -- an animal, a
## creature pack's own body -- and a rider, whose mount carries it, are left as they are.
func set_water(kind: String) -> void:
	if kind == water:
		return
	water = kind
	if not actions.acting.is_empty():
		settle_in_water("")
		return
	if moving():
		actions.play(_gait if not _gait.is_empty() else "walk")
	else:
		actions.resume()
	if not swims():
		settle_in_water("")

## Whether the figure swims where it is: it is in deep water, has the clips to swim with, is not in
## the saddle and not down on the floor.
func swims() -> bool:
	return water in ["swim", "float", "dive"] and clips.has("swim_idle") and clips.has("swim") and saddle.mount == null \
		and not is_down() and not dead

## Lowers the body into the water, or lifts it off the bottom, for `pose` ("swim_idle", "swim", or ""
## for its own height), over FLOAT_SECONDS.
func settle_in_water(pose: String) -> void:
	var depth: float = 0.0
	if not pose.is_empty() and swims():
		# "swim_idle" or "swim" in open water, and the same pose's "float" or "dive" entry in the others.
		var kind: String = pose
		if water != "swim":
			kind = water + ("_idle" if pose == "swim_idle" else "")
		depth = TypedRead.num_of(SWIM_DEPTH.get(kind, 0.0)) * _height
	if is_equal_approx(depth, float_offset) and (_floating == null or not _floating.is_running()):
		return
	if _floating != null:
		_floating.kill()
	if model == null or not is_instance_valid(model) or not is_inside_tree():
		float_offset = depth
		if model != null and is_instance_valid(model):
			model.position.y = model_y + depth
		return
	_floating = create_tween()
	_floating.tween_method(func(value: float) -> void:
		float_offset = value
		if is_instance_valid(model):
			model.position.y = model_y + value, float_offset, depth, FLOAT_SECONDS)

## Says whether the figure has something to sit on where it is -- a bench, a chair -- so that
## sitting uses the library's chair clips instead of sitting on the ground.
func set_seat(on: bool) -> void:
	if seat == on:
		return
	seat = on
	if actions.acting.is_empty() and not moving():
		actions.resume()

## Hangs a small prop on the body: a staff, a hat, a light, a crown or circlet, a cloak (see
## body_props.gd for what each is and where it goes). `params` may give a "tint" and, per kind, a
## "style" ("lantern" or "torch"; "circlet"), a staff's "length", a hat's "tall" or a cloak's "hem",
## as fractions of the figure's height. Returns the prop, or null where the body has no bone for it.
## Props are kept through rebody().
func attach_accessory(kind: String, params: Dictionary = {}) -> Node3D:
	var prop: Node3D = hang_accessory(kind, params)
	if prop != null and kind == "light":
		replay_pose()
	return prop

func hang_accessory(kind: String, params: Dictionary = {}) -> Node3D:
	if kind.is_empty() or skeleton == null:
		return null
	var prop: Node3D = BodyProps.attach(self, skeleton, kind, params, _height, func() -> bool:
		return actions.acting.is_empty() and target() == "idle" and not moving() and (animator == null or animator.current_animation_position >= BLEND_SECONDS))
	if prop != null:
		_worn.append({"kind": kind, "params": params})
		marks.refresh_equipment()
	return prop

func holds_torch_up() -> bool:
	return _worn.any(CarriedLight.torch_in_hand)

func replay_pose() -> void:
	if actions.acting.is_empty() and not moving():
		actions.resume()

## Puts the light the character carries in its hand or on its belt (`look` from CarriedLight.of(): kind and params), in
## place of the one it carried, or none for {}. Kept through rebody() as any prop.
func set_carried_light(look: Dictionary) -> void:
	var was_up: bool = holds_torch_up()
	_worn.assign(_worn.filter(func(on: Dictionary) -> bool: return not TypedRead.flag(TypedRead.dict(on, "params"), "carried")))
	var old: Node = skeleton.get_node_or_null(BodyProps.CARRIED_MOUNT) if skeleton != null else null
	if old != null:
		skeleton.remove_child(old)
		old.queue_free()
	if not look.is_empty():
		hang_accessory(str(look.get("kind", "")), TypedRead.dict(look, "params").merged({"carried": true}))
	if holds_torch_up() != was_up:
		replay_pose()

# -- Weapons ---------------------------------------------------------------------------
#
# What the figure holds, from what MUME says: see BodyWeapons (src/runtime/bodies/body_weapons.gd).

# -- Affects and conditions -------------------------------------------------------------

func has_affect(name: String) -> bool:
	return affects.has(name)

## Turns to face along `towards`, over a moment rather than at once, the short way round. The
## figures' models face +Z at no rotation. A rider's mount is turned instead.
func face_towards(towards: Vector3, seconds: float = TURN_SECONDS) -> void:
	if is_queued_for_deletion():
		return
	if saddle.mount != null and is_instance_valid(saddle.mount):
		saddle.mount.face_towards(towards, seconds)
		return
	if Vector2(towards.x, towards.z).length() < 0.01:
		return
	var goal: float = atan2(towards.x, towards.z)
	var start: float = rotation.y
	goal = start + wrapf(goal - start, -PI, PI)
	if turning != null and turning.is_valid():
		turning.kill()
	if seconds <= 0.0 or not is_inside_tree():
		rotation.y = goal
		return
	turning = create_tween()
	turning.tween_method(_turn, start, goal, seconds)

## Hides everything of the figure (body, ring, plate) while a camera looks out through its eyes; the figure keeps moving.
func set_first_person(on: bool) -> void:
	first_person = on
	for child: Node in get_children():
		var shown := child as Node3D
		if shown != null:
			shown.visible = not on

func snap(destination: Vector3) -> void:
	if saddle.mount != null and is_instance_valid(saddle.mount):
		saddle.mount.snap(destination)
		target_position = destination
		return
	target_position = destination
	position = destination
	_carry()
	stop_moving()

# -- Coming into sight, going out of it, and falling over (BodyFade) ------------------------------------------------

## How see-through the figure is drawn: 0 whole, 1 not at all (BodyFade.fade_to()).
var fade: float = 0.0

## Whether the figure has its body yet: one made to wait for it (RoomOccupants.bodies_per_frame, a model's first
## use) draws nothing, and its nameplate is not hung on it until the body comes.
func has_body() -> bool:
	return plate.get_parent() != null
