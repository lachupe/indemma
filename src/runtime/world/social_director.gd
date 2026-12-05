class_name SocialDirector
extends Node

# Raises a social's stamp over whoever used it and sends it to whoever it was aimed at: the names
# SocialFeed reports are found among the room's figures, the actor's race picks the picture, and
# SocialBillboard does the rest (docs/current/session-and-protocol.md, "Socials").
#
# Who, and at whom:
#   * the actor is found by name among the room's figures (RoomOccupants.id_named, as the fight
#     does), or is the player's own figure for MMapper.Room.Social's actor "you";
#   * the target the same way, a look-alike of the actor's name being the other one; "you" is the
#     player, whose stamp lands at the screen edge nearest the player's figure (view_rect), or in
#     first person at `you_point`; a social at oneself, or at somebody not found, stays over the actor.
#
# A name that is nobody in the room raises nothing. That is also the plain-text path's safety
# net: "The campfire burns here, its low flames giving off only a little light." ends like the
# flame social, but "The campfire burns here, its low" is no figure. Where the line came from the
# plain transcript, an actor in a fight is skipped as well, since "The warg bites you!" is far more
# often a blow than the bite social; MUME's markup and MMapper's package say it is a social, and
# are believed.
#
# While anyone in the room fights (a Room.Chars occupant with a `fighting`, or the player engaged):
# the stamp is drawn the fight's way (smaller, no pop, a faster flight on a thinner trail); it never
# pops over a figure in the middle of a blow, but waits up to WAIT_SECONDS for the blow to end and
# is dropped if it does not; one actor raises at most one stamp every RATE_SECONDS, the rest wait in
# a queue, and a queue grown past QUEUE_LIMIT is cut to its newest. `mode` "quiet" shows nothing in a
# fight (the console still has the line) and "off" nothing at all: `#socials on|quiet|off` on the
# command line (command()), kept in the user settings (Settings, section "socials").

## Room.Chars archetypes (data/creature_catalogue.json) to the races whose icons they use. Anything
## else -- a wolf, a spider -- takes the _default icons.
const ARCHETYPE_RACE: Dictionary[String, String] = {
	"man": "man", "civilian": "man", "soldier": "man", "child": "man", "brigand": "man",
	"wizard": "man", "dunlending": "man", "easterling": "man",
	"elf": "elf", "half-elf": "half-elf", "dwarf": "dwarf", "hobbit": "hobbit",
	"orc": "orc", "goblin": "orc", "uruk": "orc", "troll": "troll", "numenorean": "numenorean",
}

const MODES: PackedStringArray = ["on", "quiet", "off"]
## How long a stamp waits for a blow to end before it is dropped, the least time between two stamps
## of one actor in a fight, and how long the queue may grow before it is cut to its newest.
const WAIT_SECONDS: float = 1.0
const RATE_SECONDS: float = 2.0
const QUEUE_LIMIT: int = 3
## How far in from the screen's edge a stamp aimed at the player lands, in pixels.
const EDGE_INSET: float = 64.0

var feed: SocialFeed
var occupants: RoomOccupants
var player: EntityView
var vitals: CharVitals
## "on", "quiet" (nothing while anyone in the room fights) or "off".
var mode: String = "on"
## Where on the screen the 3D view is free of the HUD, for the landing at the player's edge. The
## viewport's whole rect where nothing is set; map_explorer.gd gives the HUD's free_rect.
var view_rect: Callable = Callable()
## In first person, the screen point a stamp aimed at the player lands on: the target frame's, once
## there is one (TODO 8.4). Unset, the middle of the free view's lower edge.
var you_point: Callable = Callable()
## The seconds this director has run, advanced in _process: the clock of the queue and the rate
## limit, so a test can step it.
var clock: float = 0.0
## Stamps waiting in a fight: {spec, since, blocked_since}.
var pending: Array[Dictionary] = []
## When each actor (by figure instance id) last raised a stamp, on `clock`.
var _last_raised: Dictionary[int, float] = {}
## The races' MUME words (data/races.json's "mume"), lowercased, to the race id: how the player's
## own Char.StatusVars race is read.
var _race_words: Dictionary[String, String] = {}
## Socials whose actor was not found in the room, by social, for a developer to look at.
var missed: Dictionary[String, int] = {}
## What happened to socials that were found: raised, queued, dropped (a blow that did not end, or
## a queue cut), quiet (in a fight, `socials quiet`) and off.
var counts: Dictionary[String, int] = {}
## The last stamp raised, for a test to read: {social, race, art, figure, target, aim, combat, board}.
var last: Dictionary = {}
## Where stamps with no figure to belong to are held: the player's own social in first person.
var stage := Node3D.new()

func _init() -> void:
	stage.name = "SocialStage"
	add_child(stage)

func bind(source: SocialFeed, crowd: RoomOccupants, own: EntityView, state: CharVitals = null) -> void:
	feed = source
	occupants = crowd
	player = own
	vitals = state
	feed.social_seen.connect(on_social)
	var races := ProfileRaces.new()
	for race: Dictionary in races.races:
		var id: String = str(race.get("id", ""))
		_race_words[id] = id
		_race_words[str(race.get("name", "")).to_lower()] = id
		for word: Variant in race.get("mume", []):
			_race_words[str(word).to_lower()] = id

func on_social(event: Dictionary) -> void:
	var spec: Dictionary = resolve(event)
	if spec.is_empty():
		return
	if mode == "off":
		_count("off")
		return
	var fighting: bool = room_fighting()
	if fighting and mode == "quiet":
		_count("quiet")
		return
	if not fighting:
		raise(spec, false)
		return
	pending.append({"spec": spec, "since": clock, "blocked_since": -1.0})
	_count("queued")
	if pending.size() > QUEUE_LIMIT:
		_count("dropped", pending.size() - 1)
		pending = [pending.back()]
	pump()

## Who did it and at whom, as figures: {social, category, race, actor (EntityView or null), actor_key,
## holder, height, target, target_height, you, source}; empty where the actor is nobody in the room.
func resolve(event: Dictionary) -> Dictionary:
	var actor: String = str(event.get("actor", ""))
	var social: String = str(event.get("social", ""))
	var target: String = str(event.get("target", "")).strip_edges()
	var view: EntityView = null
	var race: String = ""
	var actor_id: int = -1
	var own: bool = actor.to_lower() == "you"
	if own:
		view = player
		race = own_race()
	elif occupants != null:
		actor_id = occupants.id_named(actor)
		view = occupants.view_of(actor_id)
		if view != null:
			race = race_of(occupants.mob_of(actor_id))
	if view == null or not is_instance_valid(view):
		missed[social] = int(missed.get(social, 0)) + 1
		return {}
	var spec: Dictionary = {"social": social, "category": str(event.get("category", "")), "race": race,
		"actor": view, "height": view.figure_height(), "source": str(event.get("source", ""))}
	if str(event.get("form", "")) == "self" or target.is_empty():
		return spec
	if target.to_lower() == "you":
		if not own:
			spec["you"] = true
		return spec
	var target_id: int = _other_named(target, actor_id) if occupants != null else -1
	var target_view: EntityView = occupants.view_of(target_id) if target_id >= 0 else null
	if target_view != null and target_view != view:
		spec["target"] = target_view
		spec["target_height"] = target_view.figure_height()
	else:
		missed["target:" + social] = int(missed.get("target:" + social, 0)) + 1
	return spec

## The figure called `name` that is not `besides`: "the cityguard bows before the cityguard" is two.
func _other_named(name: String, besides: int) -> int:
	var found: int = occupants.id_named(name, func(mob: Dictionary) -> bool: return int(mob.get("id", 0)) != besides)
	return found if found != besides else -1

## Raises the stamp `spec` describes, the fight's way where `combat`.
func raise(spec: Dictionary, combat: bool) -> SocialBillboard:
	var view: EntityView = spec.get("actor")
	if view == null or not is_instance_valid(view):
		return null
	var aim: Dictionary = {"combat": combat}
	var target: EntityView = spec.get("target")
	if target != null and is_instance_valid(target):
		aim["target"] = target
		aim["target_height"] = float(spec.get("target_height", EntityView.HEIGHT))
	elif bool(spec.get("you", false)):
		aim["you"] = landing_point
	var board: SocialBillboard
	if view.first_person:
		# The player looking out through their own eyes: no stamp over the player, but one aimed at
		# someone still flies, from the bottom of the view.
		if not aim.has("target"):
			return null
		aim["actor"] = null
		aim["start_screen"] = _free_rect().get_center() + Vector2(0.0, _free_rect().size.y * 0.4)
		board = SocialBillboard.raise(stage, str(spec["social"]), str(spec["race"]), str(spec["category"]),
			float(spec.get("height", EntityView.HEIGHT)), aim)
	else:
		board = view.show_social(str(spec["social"]), str(spec["race"]), str(spec["category"]), aim)
	_last_raised[view.get_instance_id()] = clock
	_count("raised")
	last = {"social": spec["social"], "race": spec["race"], "art": board.art if board != null else "",
		"figure": view, "target": aim.get("target"), "aim": board.aim if board != null else -1,
		"combat": combat, "board": board}
	return board

## The stamps waiting in a fight, each raised once its actor may raise another and neither figure is
## in the middle of a blow, and dropped after WAIT_SECONDS of a blow that does not end. All of them go
## where `socials quiet` or `off` says so. Once the fight is over the rest are raised the calm way.
func pump() -> void:
	if pending.is_empty():
		return
	var fighting: bool = room_fighting()
	if (fighting and mode == "quiet") or mode == "off":
		_count("quiet" if mode == "quiet" else "off", pending.size())
		pending.clear()
		return
	var kept: Array[Dictionary] = []
	for entry: Dictionary in pending:
		var spec: Dictionary = entry["spec"]
		var view: EntityView = spec.get("actor")
		if view == null or not is_instance_valid(view):
			_count("dropped")
			continue
		var target: EntityView = spec.get("target")
		if target != null and not is_instance_valid(target):
			spec.erase("target")
			target = null
		var key: int = view.get_instance_id()
		if clock - float(_last_raised.get(key, -INF)) < RATE_SECONDS:
			kept.append(entry)
			continue
		if view.actions.mid_blow() or (target != null and target.actions.mid_blow()):
			if float(entry["blocked_since"]) < 0.0:
				entry["blocked_since"] = clock
			if clock - float(entry["blocked_since"]) >= WAIT_SECONDS:
				_count("dropped")
				continue
			kept.append(entry)
			continue
		raise(spec, fighting)
	pending = kept

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"world.social_director")
	process_frame_work(delta)
	FrameBudget.end(&"world.social_director")

func process_frame_work(delta: float) -> void:
	advance(delta)

## Moves the clock on and raises what may be raised now.
func advance(delta: float) -> void:
	clock += delta
	pump()

## True while anyone in the room fights, the player included.
func room_fighting() -> bool:
	if vitals != null and vitals.engaged():
		return true
	if occupants == null or occupants.chars == null:
		return false
	for id: int in occupants.chars.occupants:
		if RoomChars.in_combat(occupants.chars.occupants[id]):
			return true
	return false

## The screen point where a stamp aimed at the player lands: the free view's edge nearest the
## player's figure, or in first person `you_point` (the middle of the lower edge until the target
## frame exists).
func landing_point() -> Vector2:
	var rect: Rect2 = _free_rect()
	if player != null and player.first_person:
		if you_point.is_valid():
			return you_point.call()
		return Vector2(rect.get_center().x, rect.end.y - EDGE_INSET)
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if player == null or camera == null or not player.is_inside_tree():
		return Vector2(rect.get_center().x, rect.end.y - EDGE_INSET)
	var at: Vector3 = player.global_position + Vector3.UP * player.figure_height() * 0.5
	var seen: Vector2 = camera.unproject_position(at)
	if camera.is_position_behind(at):
		seen = Vector2(rect.get_center().x, rect.end.y)
	return SocialBillboard.nearest_edge(rect, seen, EDGE_INSET)

func _free_rect() -> Rect2:
	if view_rect.is_valid():
		var given: Rect2 = view_rect.call()
		if given.size.x > 1.0 and given.size.y > 1.0:
			return given
	return get_viewport().get_visible_rect() if is_inside_tree() else Rect2(0, 0, 1024, 640)

func _count(what: String, by: int = 1) -> void:
	counts[what] = int(counts.get(what, 0)) + by

# -- The command line ------------------------------------------------------------------------

## Runs a `socials on|quiet|off` line (#socials, CommandRunner) and says what it did.
func command(text: String) -> String:
	var words: PackedStringArray = text.strip_edges().to_lower().split(" ", false)
	if words.size() != 2 or not words[1] in MODES:
		return "#socials on | quiet | off"
	set_mode(words[1])
	match mode:
		"quiet":
			return "Socials: shown, but not while anyone in the room fights."
		"off":
			return "Socials: not shown (the console still has the lines)."
	return "Socials: shown over whoever uses one."

## Sets the mode; anything but the three is taken as "on", so a hand-edited settings file cannot
## leave socials in a state the command line does not name.
func set_mode(wanted: String) -> void:
	mode = wanted if wanted in MODES else "on"
	if mode != "on":
		pump()

# -- Races ----------------------------------------------------------------------------------

## The race whose icons a character uses, or "" for the _default ones. A player is read by race
## words only, as CreatureCatalogue.resolve_player() does: a player called Pike is not a fish.
func race_of(mob: Dictionary) -> String:
	var catalogue: CreatureCatalogue = occupants.catalogue if occupants != null else null
	if catalogue == null:
		return ""
	var name: String = str(mob.get("name", ""))
	var archetype: String = catalogue.match_in(name, catalogue.player_races, false) if RoomChars.is_player(mob) \
		else catalogue.match_archetype(name)
	return ARCHETYPE_RACE.get(archetype, "")

## The player's race, from Char.StatusVars.
func own_race() -> String:
	if vitals == null:
		return ""
	var word: String = str(vitals.status.get("race", "")).to_lower()
	return _race_words.get(word, "")
