extends RefCounted

# The animation lab's demo battle (tools/animation_lab.gd): two figures close in and fight a fixed exchange, so that a
# pack's combat clips can be seen against each other at the game's pace. Every beat is a timed event -- engage, a hit,
# a parry, a miss and a dodge, a bash, a spell cast, the one hit incapacitated, a death -- whose clip is found by its
# name in the pack chosen for that figure (INTENTS, best first), and else in the game's own library. Each event is
# logged with the clip it played. Reset (stop()) ends a battle at its next beat and stands the figures apart again.

const LabFigure = preload("res://tools/animlab/lab_figure.gd")

## Each intent: words a clip's name may hold (lower case, without spaces or underscores), best first, and words it
## must not hold.
const INTENTS: Dictionary[String, Array] = {
	"guard": [["combatidle", "fightingidle", "idlecombat", "swordidle", "meleeidle", "1hmeleeidle", "idle"],
		["sit", "lay", "lie", "crouch", "swim", "kneel", "sleep", "bow", "pose", "talk", "bored", "fishing"]],
	"approach": [["runforward", "run", "jog", "walkforward", "walk"],
		["back", "left", "right", "strafe", "stop", "start", "turn", "carry", "crouch", "injured", "pose"]],
	"attack": [["attack1h", "swordregulara", "swordattack", "1hmeleeattackslice", "meleeattack", "attack", "slash",
		"slice", "jab", "punch"], ["2h", "polearm", "bow", "spell", "cast", "kick", "shield", "throw", "pose", "hit"]],
	"attack2": [["swordregularb", "1hmeleeattackchop", "chop", "stab", "attack", "hook", "cross"],
		["2h", "polearm", "bow", "spell", "cast", "throw", "pose", "hit", "shield"]],
	"heavy": [["attack2h", "2hmeleeattack", "swordheavy", "heavy", "overhead", "attack"],
		["bow", "spell", "cast", "throw", "pose", "hit"]],
	"hit": [["combatdamage", "damage", "hitchest", "hita", "hit", "hurt", "impact", "react"],
		["attack", "death", "idle", "pose"]],
	"parry": [["parry", "block", "deflect", "guard"], ["idle", "pose", "walk", "run"]],
	"dodge": [["dodgeback", "dodgeleft", "dodge", "evade", "roll", "sidestep"], ["pose"]],
	"bash": [["shieldbash", "bash", "kick", "shove", "attackshield", "shieldattack", "headbutt"], ["pose"]],
	"cast": [["castspell", "spellcast", "cast", "spell", "magic", "shootmagic"], ["idle", "pose", "walk", "run"]],
	"stunned": [["stun", "dizzy", "knockdown", "incapacitat", "idlehurt", "hurtidle", "kneelingtired", "tired",
		"poselie", "poserest"], ["pose", "walk", "run"]],
	"death": [["combatdeath", "deatha", "death01", "death", "die", "dead"], ["pose"]],
}
## Share of an attack's clip at which its blow lands.
const IMPACT: float = 0.45
## Words tried before an intent's own, by what the figure wields: "2h" (in both hands), "1h", "" (nothing).
const WIELDING: Dictionary[String, Dictionary] = {
	"2h": {"guard": ["combatidle2h", "2hmeleeidle", "idle2h"], "attack": ["attack2h", "2hmeleeattackspin",
		"2hmeleeattack"], "attack2": ["attackpolearm", "2hmeleeattackchop", "attack2h"], "heavy": ["attack2h"]},
	"1h": {"guard": ["combatidle1h", "1hmeleeidle", "swordidle"], "attack": ["attack1h01r", "attack1h"],
		"attack2": ["attack1h01l", "attack1h02", "swordregularb"]},
	"": {"guard": ["fightingidle", "unarmedidle", "combatidle01"], "attack": ["fightingrightjab", "punch", "jab",
		"unarmedmeleeattackpunch"], "attack2": ["fightingleftjab", "hook", "kick"], "heavy": ["kick", "hook"]},
}
## How far apart the figures start and fight, in units of the taller one's height.
const START_APART: float = 2.4
const FIGHT_APART: float = 0.95

var tree: SceneTree
var token: int = 0
var running: bool = false
var report: Callable

## Ends a battle at its next beat.
func stop() -> void:
	token += 1
	running = false

## The best clip for `intent` among `names` (a figure's playable names, its chosen pack's first), else ""; `wields` is
## a WIELDING key, whose words come first.
static func pick(intent: String, names: PackedStringArray, fallback: PackedStringArray, wields: String = "") -> String:
	for pool: PackedStringArray in [names, fallback]:
		var found: String = pick_in(intent, pool, wields)
		if not found.is_empty():
			return found
	return ""

static func pick_in(intent: String, names: PackedStringArray, wields: String = "") -> String:
	var rule: Array = INTENTS.get(intent, [[], []])
	var words: Array = (WIELDING.get(wields, {}) as Dictionary).get(intent, []).duplicate()
	words.append_array(rule[0])
	# The male figure's take first, where a pack has both (Kevin Iglesias's "M " and "F "), so that one fight is one style.
	var male: Array[String] = []
	var others: Array[String] = []
	for name: String in names:
		if (name.get_slice("/", 1) if "/" in name else name).begins_with("M "):
			male.append(name)
		else:
			others.append(name)
	var ordered: Array[String] = male + others
	for word: String in words:
		for name: String in ordered:
			var plain: String = squash(name.get_slice("/", 1) if "/" in name else name)
			# A clip's root-motion copy ("_RM_") walks the figure off its place.
			if not word in plain or plain.ends_with("rm"):
				continue
			var barred: bool = false
			for bad: String in rule[1]:
				if bad in plain and not bad in word:
					barred = true
			if not barred:
				return name
	return ""

## What `figure` wields, as a WIELDING key.
static func wielding(figure: LabFigure) -> String:
	if figure.weapon.is_empty():
		return ""
	return "2h" if figure.two_handed else "1h"

static func squash(name: String) -> String:
	return name.to_lower().replace(" ", "").replace("_", "").replace("-", "")

## Stands the two figures apart, facing each other, on guard.
func stand(a: LabFigure, b: LabFigure, names_a: PackedStringArray, names_b: PackedStringArray,
		fallback_a: PackedStringArray, fallback_b: PackedStringArray) -> void:
	var apart: float = START_APART * maxf(a.height, b.height) * 0.5
	a.position = Vector3(-apart, 0.0, 0.0)
	b.position = Vector3(apart, 0.0, 0.0)
	a.rotation.y = PI * 0.5
	b.rotation.y = -PI * 0.5
	a.play(pick("guard", names_a, fallback_a, wielding(a)), true)
	b.play(pick("guard", names_b, fallback_b, wielding(b)), true)

## Runs the exchange at `speed` (the lab's slider); returns when it is over or stopped.
func run(a: LabFigure, b: LabFigure, names_a: PackedStringArray, names_b: PackedStringArray,
		fallback_a: PackedStringArray, fallback_b: PackedStringArray, speed: float) -> void:
	stop()
	var mine: int = token
	running = true
	speed = maxf(speed, 0.05)
	var started: int = Time.get_ticks_msec()
	var names: Dictionary = {a: [names_a, fallback_a, "A"], b: [names_b, fallback_b, "B"]}
	var act := func(who: LabFigure, intent: String, loop: bool = false) -> float:
		var pool: Array = names[who]
		var clip: String = pick(intent, pool[0], pool[1], wielding(who))
		var seconds: float = who.play(clip, loop) if not clip.is_empty() else 0.0
		report.call("%5.2f s  %s %s: %s" % [(Time.get_ticks_msec() - started) / 1000.0, pool[2], intent,
			clip if not clip.is_empty() else "(no clip)"])
		return seconds
	var wait := func(seconds: float) -> bool:
		if seconds > 0.0:
			await tree.create_timer(seconds / speed).timeout
		return mine == token
	var glide := func(who: LabFigure, to: Vector3, seconds: float) -> void:
		var tween: Tween = who.create_tween()
		tween.tween_property(who, "position", to, seconds / speed).set_trans(Tween.TRANS_SINE)
	a.set_speed(speed)
	b.set_speed(speed)
	stand(a, b, names_a, names_b, fallback_a, fallback_b)
	report.call("-- battle: A %s, B %s, speed %.2f" % [a.model.get("stem", "?"), b.model.get("stem", "?"), speed])
	if not await wait.call(0.6):
		return
	# Engage: both close in.
	var gap: float = FIGHT_APART * maxf(a.height, b.height)
	act.call(a, "approach", true)
	act.call(b, "approach", true)
	glide.call(a, Vector3(-gap * 0.5, 0.0, 0.0), 0.9)
	glide.call(b, Vector3(gap * 0.5, 0.0, 0.0), 0.9)
	if not await wait.call(0.9):
		return
	act.call(a, "guard", true)
	act.call(b, "guard", true)
	if not await wait.call(0.4):
		return
	# A hits B.
	var swing: float = act.call(a, "attack")
	if not await wait.call(swing * IMPACT):
		return
	var reel: float = act.call(b, "hit")
	if not await wait.call(maxf(swing * (1.0 - IMPACT), reel)):
		return
	act.call(a, "guard", true)
	act.call(b, "guard", true)
	# B swings, A parries.
	swing = act.call(b, "attack")
	if not await wait.call(swing * IMPACT * 0.7):
		return
	act.call(a, "parry")
	if not await wait.call(swing * (1.0 - IMPACT * 0.7)):
		return
	act.call(b, "guard", true)
	# A misses: B dodges.
	swing = act.call(a, "attack2")
	if not await wait.call(swing * IMPACT * 0.6):
		return
	act.call(b, "dodge")
	if not await wait.call(swing * (1.0 - IMPACT * 0.6)):
		return
	act.call(a, "guard", true)
	act.call(b, "guard", true)
	# A bashes B, who reels back.
	var bash: float = act.call(a, "bash")
	if not await wait.call(bash * IMPACT):
		return
	act.call(b, "hit")
	glide.call(b, b.position + Vector3(gap * 0.4, 0.0, 0.0), 0.4)
	if not await wait.call(maxf(bash * (1.0 - IMPACT), 0.6)):
		return
	act.call(a, "guard", true)
	# B casts; A is struck down and lies incapacitated.
	var cast: float = act.call(b, "cast")
	if not await wait.call(cast * 0.8):
		return
	var struck: float = act.call(a, "hit")
	if not await wait.call(struck * 0.8):
		return
	act.call(b, "guard", true)
	act.call(a, "stunned", true)
	if not await wait.call(1.6):
		return
	# B closes in and kills A.
	glide.call(b, Vector3(gap * 0.5, 0.0, 0.0), 0.4)
	var heavy: float = act.call(b, "heavy")
	if not await wait.call(heavy * IMPACT):
		return
	var dying: float = act.call(a, "death")
	if not await wait.call(maxf(dying, heavy * (1.0 - IMPACT))):
		return
	a.hold_end()
	act.call(b, "guard", true)
	report.call("-- over: Reset to stand them apart again")
	running = false
