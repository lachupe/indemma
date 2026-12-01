class_name DemoActions
extends RefCounted

# The demo studio's actions (TODO 7.14) as the frames MUME and MMapper would send for them: each builder returns
# the frames, [package, payload] pairs, that DemoStudio feeds to the game's own MumeLink.receive(), so what a
# figure does is what RoomChars, RoomOccupants, CombatFeed, CombatDirector and SocialDirector make of it in play.
# Every frame is built by ProtocolFrames (ARCH.29), the one builder of fake frames, so the fields are the wire's.

## The buttons, in the panel's order: [section, label, action id, whether it needs a second figure]. The Fight
## section's blows are FIGHT_ROWS, a grid above these; the buttons here are for the one acting alone (Engage asks
## for the other too: both fight).
const BUTTONS: Array[Array] = [
	["Come and go", "Walk in", "walk_in", false],
	["Come and go", "Walk out", "walk_out", false],
	["Come and go", "Flee out", "flee_out", false],
	["Position", "Stand", "standing", false],
	["Position", "Sit", "sitting", false],
	["Position", "Rest", "resting", false],
	["Position", "Sleep", "sleeping", false],
	["Fight", "Engage", "engage", true],
	["Fight", "Stop", "stop", false],
	["Fight", "Gets up", "get_up", false],
	["Fight", "Die", "die", false],
	["Fight", "Bring back", "bring_back", false],
	["Cast", "Start", "cast_started", false],
	["Cast", "Step", "cast_step", false],
	["Cast", "Done", "cast_done", false],
	["Cast", "Broken", "cast_broken", false],
	["Riding", "Mount the other", "mount", true],
	["Riding", "Dismount", "dismount", false],
]

## The Fight grid's rows: [verb, action id], read as "<attacker> <verb> <target>". The left column is the one acting
## against the other (the id as it is), the right the other against the one acting (the id with BY, which
## oriented() turns round), so that every blow can be had both ways without choosing the figures again (the user,
## 2026-10-06: "bashes" and "is bashed"). "is parried" and "is dodged" are the attacker's blow, parried or dodged by
## the target; "bash fails" a bash the target avoids, the attacker falling (MUME: "<T> avoids being bashed by <A>
## who loses its balance and falls."); "kills" a last blow, and the target dies as Die has it.
const FIGHT_ROWS: Array[Array] = [
	["hits", "hit"],
	["misses", "miss"],
	["is parried", "parry"],
	["is dodged", "dodge"],
	["bashes", "bash"],
	["bash fails", "bash_fail"],
	["kills", "kill"],
]
## The suffix of a Fight grid's right-hand action: the other is the one acting.
const BY: String = "_by"

const WeaponKindsScript = preload("res://src/runtime/data/weapon_kinds.gd")
## A blow's verb by the weapon's damage class, as MUME words it (from RC: Weapons in hand).
const VERBS: Dictionary = {"slash": "slash", "pierce": "pierce", "stab": "stab", "cleave": "cleave", "crush": "pound",
	"whip": "whip", "missile": "shoot"}

## Where a figure comes from and goes to: a side the stage has.
const SIDES: Array[String] = ["north", "east", "south", "west"]

## The frames MumeLink.receive() takes, one string each.
static func line(entry: Array) -> String:
	var payload: Variant = entry[1]
	return str(entry[0]) + ("" if payload == null else " " + (str(payload) if payload is int else JSON.stringify(payload)))

## A figure put in the room as it stands: what MUME's Room.Chars.Add says of a creature already there, with the
## weapon it holds where it holds one.
static func spawn(id: int, name: String, weapon: String = "") -> Array[Array]:
	return [ProtocolFrames.room_chars_add(ProtocolFrames.room_char(id, name, "npc", "standing",
		{"weapon": weapon} if not weapon.is_empty() else {}))]

## Whether an action wants a second figure: every blow of the Fight grid, and the buttons that say so.
static func needs_other(action: String) -> bool:
	for row: Array in FIGHT_ROWS:
		if action == str(row[1]) or action == str(row[1]) + BY:
			return true
	for button: Array in BUTTONS:
		if str(button[2]) == action:
			return TypedRead.flag_of(button[3])
	return false

## An action as it is done: [action, the one doing it, the one it is done to]. A Fight grid's right-hand action
## (BY) is the same action with the two the other way round, so that everything after this -- the frames, the
## striker's weapon and its verb, the transcript's line -- is worded once, from the one acting.
static func oriented(action: String, id: int, other: int) -> Array:
	if action.ends_with(BY):
		return [action.trim_suffix(BY), other, id]
	return [action, id, other]

## Who an action leaves dead, of the one acting and the other: the one acting for Die, the target for a kill.
static func dying(action: String, id: int, other: int) -> int:
	match action:
		"die": return id
		"kill": return other
	return -1

## A name as MUME starts a line with it: "A studio orc", "Broghha".
static func capital(name: String) -> String:
	return name.capitalize() if name.begins_with("a ") or name.begins_with("an ") or name.begins_with("the ") else name

## The corpse MUME leaves of `name`, as a line of the room's contents.
static func corpse_line(name: String) -> String:
	return "The corpse of %s is lying here." % name

## MMapper.Room.Contents for a stage, as MMapper publishes the room's objects at a room display: the corpses of
## `dead`, newest first as MUME lists what was last left, each a container MMapper names by its keyword
## ("corpse", "2.corpse"), with nothing known of it. The stages have no MUME id, so the frame names none, and
## RoomContents.is_for_room() gives objects without an id to a room without one: the body's stage room.
static func contents(dead: Array[String]) -> Array:
	var objects: Array[Dictionary] = []
	for name: String in dead:
		var index: int = objects.size()
		objects.append(ProtocolFrames.room_object(index, corpse_line(name), {"container": true, "keyword": "corpse",
			"target": "corpse" if index == 0 else "%d.corpse" % (index + 1)}))
	return ProtocolFrames.room_contents({}, objects)

static func movement(tag: String, name: String, side: String, text: String) -> Array:
	return ProtocolFrames.xml_element(tag, "movement", text, {"direction": side,
		"children": [ProtocolFrames.xml_payload("character", "entity", name)]})

## The frames for one action of the figure `id`, called `name`, with `other` and `other_name` the second figure
## (the target, the mount) where the action wants one; `side` the way it comes or goes, `verb` the striker's. A
## Fight grid's right-hand action (BY) is turned round first (oriented()): `verb` is then the other's.
static func frames(action: String, id: int, name: String, other: int = -1, other_name: String = "",
		side: String = "west", verb: String = "slash") -> Array[Array]:
	if action.ends_with(BY):
		return frames(action.trim_suffix(BY), other, other_name, id, name, side, verb)
	var who: String = capital(name)
	match action:
		"walk_in":
			return [ProtocolFrames.room_chars_add(ProtocolFrames.room_char(id, name)),
				movement("move_in", name, side, "%s has arrived from the %s." % [who, side])]
		"walk_out":
			return [movement("move_out", name, side, "%s leaves %s." % [who, side]), ProtocolFrames.room_chars_remove(id)]
		"flee_out":
			return [ProtocolFrames.combat_event(Protocol.COMBAT_KIND_FLEE, "%s flees head over heels." % who,
					{"phase": "escaped", "actor": name}),
				movement("move_out", name, side, "%s leaves %s." % [who, side]), ProtocolFrames.room_chars_remove(id)]
		"standing", "sitting", "resting", "sleeping":
			return [ProtocolFrames.room_chars_update(id, {"position": action})]
		"engage":
			return [ProtocolFrames.room_chars_update(id, {"fighting": other}),
				ProtocolFrames.room_chars_update(other, {"fighting": id})]
		"hit", "parry", "dodge", "miss":
			return [blow(action, name, other_name, verb)]
		"bash":
			return [ProtocolFrames.combat_event(Protocol.COMBAT_KIND_BASH, "%s sends %s sprawling with a powerful bash." % [who, other_name],
				{"actor": name, "target": other_name})]
		"bash_fail":
			# CombatFeed's bash_dodged: the one bashing falls, the one it was aimed at dodges.
			return [ProtocolFrames.combat_event(Protocol.COMBAT_KIND_BASH,
				"%s avoids being bashed by %s who loses its balance and falls." % [capital(other_name), name],
				{"phase": "dodged", "actor": name, "target": other_name})]
		"get_up":
			# CombatFeed's bash_recovered names the one getting over it as the target.
			return [ProtocolFrames.combat_event(Protocol.COMBAT_KIND_BASH, "%s seems to have recovered its senses." % who,
				{"phase": "recovered", "target": name})]
		"kill":
			# The last blow, then the target dies as Die has it.
			var last: Array[Array] = [blow("hit", name, other_name, verb)]
			last.append_array(frames("die", other, other_name))
			return last
		"stop":
			return [ProtocolFrames.room_chars_update(id, {"fighting": null})]
		"die":
			# MUME takes the dead out of the room's list just before it says they died (CombatStates.on_death(),
			# RoomOccupantsDeparture.die_leaving()): the figure falls where it stood, lies a moment and fades.
			return [ProtocolFrames.room_chars_remove(id),
				ProtocolFrames.combat_event(Protocol.COMBAT_KIND_DEATH, "%s is dead! R.I.P." % who, {"actor": name})]
		"cast_started", "cast_step", "cast_done", "cast_broken":
			return [ProtocolFrames.combat_event(Protocol.COMBAT_KIND_CAST, "%s utters some strange words." % who,
				{"phase": action.trim_prefix("cast_"), "actor": name, "detail": "burning hands"})]
		"mount":
			return [ProtocolFrames.room_chars_update(id, {"riding": other})]
		"dismount":
			return [ProtocolFrames.room_chars_update(id, {"riding": null})]
		"unarm":
			return [ProtocolFrames.room_chars_update(id, {"weapon": false})]
	return []

## One blow of `name` at `other_name`, as MMapper relays MUME's line: it lands (hit), the target parries or dodges
## it, or it misses.
static func blow(outcome: String, name: String, other_name: String, verb: String) -> Array:
	return ProtocolFrames.combat_event(Protocol.COMBAT_KIND_BLOW,
		"%s %s %s." % [capital(name), third_person(verb) if outcome == "hit" else "tries to " + verb, other_name],
		{"outcome": outcome, "actor": name, "target": other_name, "verb": verb, "part": "body",
		"severity": "extremely hard" if outcome == "hit" else ""})

## What the figure holds, as Room.Chars says it: MUME's name for the weapon ("a scimitar").
static func wield(id: int, weapon: String) -> Array[Array]:
	return [ProtocolFrames.room_chars_update(id, {"weapon": weapon if not weapon.is_empty() else false})]

## MUME's weapon names, kind by kind, from the game's weapon table (WeaponKinds.examples()).
static func weapon_names() -> Array[String]:
	var names: Array[String] = []
	var table: Dictionary = WeaponKindsScript.examples()
	var kinds: Array = table.keys()
	kinds.sort()
	for kind: Variant in kinds:
		for name: Variant in table[kind]:
			names.append(str(name))
	return names

## MUME's verb for a blow with a weapon of one damage class (EntityView.weapon_class()), which the game's swing
## follows (EntityView.act_armed()); a bare hand hits.
static func verb_of(damage: String) -> String:
	return str(VERBS.get(damage, "hit"))

## The transcript's line for a fight action, "<attacker> → <target>: <outcome>", so that who does what to whom is
## never in doubt, whichever column of the grid it came from; "" for an action that is not one.
static func blow_line(action: String, name: String, other_name: String) -> String:
	if action.ends_with(BY):
		return blow_line(action.trim_suffix(BY), other_name, name)
	var said: Dictionary = {"hit": "hit", "miss": "missed", "parry": "parried", "dodge": "dodged", "bash": "bashed",
		"bash_fail": "bash failed", "kill": "killed"}
	return "%s → %s: %s" % [name, other_name, said[action]] if said.has(action) else ""

## The verb as a line of MUME's says it of someone else: "slashes", "pounds".
static func third_person(verb: String) -> String:
	return verb + ("es" if verb.ends_with("sh") or verb.ends_with("ch") or verb.ends_with("s") else "s")

## A social by the figure, to the other or alone, as MMapper.Room.Social names it outright. `entry` is the social's entry in
## data/socials/socials.json.
static func social(entry: Dictionary, name: String, other_name: String) -> Array[Array]:
	if entry.is_empty():
		return []
	return [ProtocolFrames.room_social(name, str(entry.get("name", "")), other_name, "other" if not other_name.is_empty() else "alone")]
