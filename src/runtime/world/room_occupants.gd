class_name RoomOccupants
extends Node3D

# Everyone MUME reports standing in the player's room, drawn around the player.
#
# This owns the bodies; RoomChars owns the facts. The split matters because the two change
# on different clocks: characters come and go several times a room, while the room itself
# only changes when the player walks.
#
# Placement follows MUME's own order for the room. Everyone answering to the same keyword stands
# together -- a dirty uruk with the renegade uruks, since MUME counts them all as uruks -- in a group
# of its own somewhere on the room's floor, and each group runs left to right as the player sees it,
# so the second uruk from the left is `2.uruk`. The groups are spread over the part of the floor the
# player sees (floor_spots()), not stood in one crowd in front of them (the user, 2026-09-30: "all
# mobs come and join in one big crowd right in front of the player"). A place, once given, is kept
# while its holder stays: someone leaving moves nobody else, and someone coming takes a free place
# by its group; those who do move walk rather than jump. Whoever fights stands by the one it fights
# (fight_places()). Where a hand has placed the room's crowd, it stands in rings around that spot
# instead. Each occupant turns to face the player, or its opponent.
#
# The player's own are not the room's crowd (TODO 12.1): the players of their group stand together to one side
# of the player and their followers right beside the player on the other (party_places(), the PARTY_ constants),
# facing the way the player does, each marked with a thin ring (mark_party()). Who they are is asked of `party`.

## Ring sizes and their radius in room units. A room is sixteen across, so the outermost
## ring still leaves a comfortable margin before the walls.
const RING_SLOTS: Array[int] = [6, 12, 18]
const RING_RADIUS: Array[float] = [2.4, 4.2, 6.0]
## A crowded city room can hold more characters than there are slots. The rest stay in
## RoomChars, and in the room listing, but are not given a body.
const SLOT_COUNT: int = 36
## The rows ahead of the player that were the whole crowd's until 2026-09-30, and are now only where
## those go that the room's floor has no place left for (a crowd in a small room): rows at these
## distances in front of the player, nearest first, each holding this many, spread this far to
## either side of straight ahead. Everyone MUME lists is in plain sight in the game -- nobody stands
## behind you unless they are sneaking up to backstab -- so nobody is put where the player, or the
## first-person camera, would have to turn to see them.
const ROW_DISTANCE: Array[float] = [3.0, 4.4, 5.8, 7.2, 8.6]
const ROW_SLOTS: Array[int] = [3, 5, 7, 9, 12]
const ROW_SPREAD: float = 0.66
## How far inside the walls anyone is put.
const WALL_MARGIN: float = 1.0

## The places on the floor the crowd is spread over (floor_spots()), all in room units at a room's
## full size and times room_scale in a smaller one: a lattice this far apart, no nearer the player
## than a keeper stands (RoomSpots.KEEPER_NEAREST), and seen: from the eyes, within EYES_LIMIT of
## where they look less half a body's breadth, so that nobody is cut by the edge of the view (the
## first-person camera shows about 0.86 either side at 16:10); on the map, within MAP_LIMIT of the way
## the player faces and at least MAP_AHEAD ahead of them, and off CAMERA_SHADOW of the camera's side
## of the player as far as CAMERA_SHADOW_REACH, where a figure would hide the player from the camera
## looking down (a figure 1.8 tall hides it within 1.8 / tan(pitch 0.8), about 1.75).
const SPOT_PITCH: float = 1.25
const EYES_LIMIT: float = 0.78
const BODY_HALF_WIDTH: float = 0.6
const MAP_LIMIT: float = 1.4
const MAP_AHEAD: float = 1.0
const CAMERA_SHADOW: float = 0.7
const CAMERA_SHADOW_REACH: float = 3.6
## On a floor larger than a room of one cell, how far from the player a place may be and still be in the map
## camera's picture (in_map_frame()): to either side of the way the camera looks, beyond the player along it, and
## on the camera's side of them. The camera at its own zoom (MapExplorer.zoom_base 21 at pitch 0.8, 16:10) shows
## the ground 16.8 to either side of the player and 14.6 beyond and before them; these leave a figure's height and
## its title inside the picture, and the panels along its bottom edge out. Without it twelve spread along a room
## of two cells stood past the picture's edge (the captures of 2026-10-01).
const MAP_FRAME_SIDE: float = 13.5
const MAP_FRAME_FAR: float = 12.5
const MAP_FRAME_NEAR: float = 8.0
## How wide a person of the crowd stands on the floor's rule (FigureFloor.allows(): off a prop's footprint past its own
## radius, out of the wells; the ways in are FigureFloor.DOOR_CLEARANCE off), and how far a place keeps from a
## keeper's or the group's spot.
const PROP_CLEARANCE: float = 0.6
const ROLE_CLEARANCE: float = 1.2
## How much floor round one standing keeps others' places off it: a person, a mount (a horse is
## over two units long), a corpse lying full length.
const PERSON_ROOM: float = 1.0
const MOUNT_ROOM: float = 1.6
const CORPSE_ROOM: float = 0.9
const TIGHTEST: float = 0.6
const TIGHTEN_STEP: float = 0.1
const SMALLEST: float = 0.75
const SHRINK_STEP: float = 0.05
const SHRINK_SECONDS: float = 0.6
## Where the first group stands: the free place nearest this far straight ahead. Every later group
## takes the free place farthest from the others, counted up to GROUP_SEPARATION, a little farther
## in rather than out (group_centre()).
const FIRST_DEPTH: float = 4.5
const GROUP_SEPARATION: float = 5.0
## How far the farthest place is from the player in a room of one cell come into by a side, which the depths a
## group's spot is weighed by are made for (group_centre()): from three in from the middle to a far corner.
const FLOOR_REACH: float = 14.0
## How much farther apart and farther in the groups stand in a larger room, at most (group_centre()).
const FLOOR_STRETCH: float = 1.5
## How far behind the player, at most, a place beside the view may lie (spare_spots()): level with them, so that a
## floor that is a line across the way they face still has places.
const SPARE_BEHIND: float = 0.5
## Two fighting each other stand PAIR_GAP apart, side on to the player, at a free place; those fighting
## the player stand round them in MELEE_ROWS (fight_places()).
const PAIR_GAP: float = 1.4
## The player in the saddle: the first row of those fighting them stands this far from the saddle, where the
## rider's weapon reaches (EntityView.SADDLE_REACH and a step), not MELEE_ROWS' own distance; the rows behind as
## much nearer.
const SADDLE_ROW: float = 1.5
## The player's own party (TODO 12.1, party_places()): the players of their group and their followers -- charmed
## creatures, a led mount -- stand by the player rather than with the room's crowd, the followers on one side
## (PARTY_FOLLOWERS_SIDE: -1 the left of the way the player faces, 1 the right) and the group's players on the
## other. All in room units, times room_scale. *The user is to agree to these.*
##
## Each takes the first of its side's places that is on the floor, clear, free and seen, and keeps it while it
## stays (someone leaving moves nobody; one that fights keeps its place for when the fight is over); past the
## list, the floor's free place nearest the side's first; and they face the way the player does, as a company
## does, not the player as the room's crowd does.
##
## On the map, each place (to the side, ahead of the player along the way they face): the followers abreast of
## the player, the first right beside them and a little ahead (level counts as not behind, as SPARE_BEHIND has it),
## then one row ahead -- side by side first, since a led horse is two long --; the players a step farther out and
## ahead, in rows of two, then a third column; the last of each is for a corridor. Nobody behind the player, in the
## camera's shadow or outside its picture. Where the camera looks across the way the player faces (more than
## PARTY_SIDE_ON of it), the followers take the side away from the camera, where the places beside the player are
## not in its shadow, and the players the other, ahead of the shadow.
const PARTY_FOLLOWERS_SIDE: float = -1.0
const PARTY_SIDE_ON: float = 0.5
const PARTY_MAP_FOLLOWERS: Array[Vector2] = [Vector2(1.3, 0.3), Vector2(2.55, 0.3), Vector2(3.8, 0.3), Vector2(1.9, 1.5),
	Vector2(3.15, 1.5), Vector2(1.4, 3.0)]
const PARTY_MAP_PLAYERS: Array[Vector2] = [Vector2(2.2, 0.9), Vector2(3.5, 0.9), Vector2(2.2, 2.15), Vector2(3.5, 2.15),
	Vector2(4.7, 0.9), Vector2(4.7, 2.15), Vector2(2.2, 3.4), Vector2(3.5, 3.4), Vector2(1.4, 3.0)]
## From the eyes, each place (how far off where the eyes look in radians, how far away), the same on either side:
## off to the side and ahead, at different bearings, since one figure hides another behind it; clear of the three
## who can stand round the player in a fight (MELEE_ROWS). Nobody's middle within PARTY_CENTRE_CONE of where the
## eyes look: the middle of the view is the room's and the fight's.
const PARTY_EYES_PLACES: Array[Vector2] = [Vector2(0.54, 3.8), Vector2(0.34, 5.3), Vector2(0.46, 6.9)]
const PARTY_CENTRE_CONE: float = 0.3
## From the eyes the room's crowd keeps off the floor right behind each of the party, where it would stand hidden
## by them: this many places of PARTY_PITCH along the line of sight past each (party_shadow()).
const PARTY_SHADOW_STEPS: int = 2
## Round a hand's group spot: the spot, then rings this far apart.
const PARTY_PITCH: float = 1.25
## How near the player's own figure a place of the party may be.
const PARTY_NEAREST: float = 1.1
## Someone going to a new place in the room walks it at this pace, in no less than WALK_SECONDS
## and no more than WALK_MOST: half a second for twelve units read as a jump.
const WALK_PACE: float = 4.0
const WALK_MOST: float = 2.0

## Where someone walks in from and out to when nobody said which way: just inside the wall, on
## the same bearing as the slot they will stand in, so an arrival crosses the room towards its
## place.
const ENTRY_RADIUS: float = 7.4
const WALK_SECONDS: float = 0.5
const ENTRANCE_PACE: float = 12.0
const ENTRANCE_LEAST: float = 0.45
const ENTRANCE_MOST: float = 0.85
const FADE_SECONDS: float = 0.2
const UNSEEN_FADE_SECONDS: float = 0.6
const WeaponKinds = preload("res://src/runtime/data/weapon_kinds.gd")
## How long a word about someone's arrival or departure is kept waiting for the arrival or
## departure it describes, and how long a figure already walking can still be sent the right
## way. GMCP and MUME's markup travel separately: an arrival's Room.Chars.Add comes just before
## the line saying where from, and a departure's line ("An orc leaves north.") just before its
## Remove, so the usual departure finds its word already waiting (HINT_SECONDS). The line is
## MMapper's, sent once it has read the whole line, and can fall behind the GMCP it came with: a
## Remove with no word yet waits LATE_HINT_SECONDS for one before its figure sets off towards the
## side it stands nearest, and a word coming while it waits or walks re-aims it. Until 2026-09-29
## the Remove walked at once and the figure was gone after WALK_SECONDS, so a word later than half
## a second found nobody to send the right way, whatever REROUTE_SECONDS said.
const HINT_SECONDS: float = 2.0
const LATE_HINT_SECONDS: float = 0.4
const REROUTE_SECONDS: float = 1.6
## How long after "X panics, and attempts to flee." a departure of X is taken for the flee, and run
## rather than walked. MUME tells nobody else which way someone fled: the line after the panic, when
## the flee works, is the ordinary "X leaves north.", paired like any other departure.
const FLEE_SECONDS: float = 4.0
## A figure running out takes this share of a walk's time.
const RUN_SHARE: float = 0.6
## A group label as MUME writes it by a name, "(buh)" or "[K]": not part of the name, and Room.Chars
## does not carry it.
static var group_label: RegEx = RegEx.create_from_string("[\\(\\[][^\\)\\]]{1,16}[\\)\\]]")
## Players are coloured by MUME's own `type`: an ally, an enemy of your race, or anyone
## else. Whoever is actually swinging at you outranks all three.
const NEUTRAL_TINT := Color(0.38, 0.72, 0.80)
const ALLY_TINT := Color(0.42, 0.74, 0.50)
const ENEMY_TINT := Color(0.74, 0.44, 0.44)
const HOSTILE_TINT := Color(0.85, 0.38, 0.32)
const MOB_TITLE := Color(0.92, 0.91, 0.86)
const NEUTRAL_TITLE := Color(0.58, 0.86, 0.94)
const ALLY_TITLE := Color(0.62, 0.90, 0.68)
const ENEMY_TITLE := Color(0.90, 0.66, 0.62)
const HOSTILE_TITLE := Color(0.96, 0.52, 0.44)

var chars: RoomChars
## What to draw for a given creature. Shared, because it holds a scan of every model found.
var catalogue: CreatureCatalogue = CreatureCatalogue.load_default()
## The built bodies of figures gone, kept for the next of their model, and the models made ready ahead (RigPool).
var rigs := RigPool.new()
## The models of the zones the body is in or near, made ready ahead, and each figure drawn filed under its zone
## (ZonePreload). It does nothing until the game opens it (MapExplorer: zones.open()).
var zones := ZonePreload.new()

func _init() -> void:
	rigs.holder = self
	zones.rigs = rigs

## The bodies the pool keeps are in no tree: they go with the room's figures.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		rigs.close()

var anchor := Vector3.ZERO
## Where characters with a role keep to in this room -- a guildmaster, a shopkeeper -- by role,
## in world space. With none set, everybody stands in the ring. See RoomSpots.ROLES.
var role_spots: Dictionary = {}
## The room's spot for the player's group (the overlay's `spot:group`, set_spots()). The room's middle unless a
## hand placed it; only a hand's is stood at (group_anchored), the group's players round it (party_places()).
var group_anchor := Vector3.ZERO
## Whether a hand placed the room's group spot (the overlay's `by_hand` on `spot:group`): set_spots() is told with
## the spot (Navigator.place_people()).
var group_anchored: bool = false
## Who of the room's figures is the player's own (TODO 12.1): asked at every layout, a Callable giving
## {"players": the Room.Chars ids of the group's players, "followers": of the player's followers, "picked": the
## follower orders go to or -1}. The session gives it
## (SessionController.party_figures()), from the one matching of members to figures (GroupState.figures()); with
## none nobody is, and the room is the crowd's alone.
var party: Callable
var _party_players: Dictionary[int, bool] = {}
var _party_followers: Dictionary[int, bool] = {}
var _party_picked: int = -1
## Where each of the party stands (party_places()), kept while it stays, and as what it was given the place.
var _party_at: Dictionary[int, Vector3] = {}
var _party_as: Dictionary[int, Party] = {}
enum Party { NONE, PLAYER, FOLLOWER }
## A figure was clicked (pick()): its Room.Chars id. The group's frames take it as a click on its frame.
signal figure_clicked(id: int)
## A line said someone left the room (movement_seen(), a move_out): the name as lines are matched by
## (match_name()), the way they went, and whether they had just tried to flee. For where a member of the group
## went (CombatGroup.on_departed(), TODO 12.3); it changes nothing here.
signal departed(named: String, direction: String, ran: bool)
var views: Dictionary[int, EntityView] = {}
var slots: Dictionary[int, int] = {}
## Where each character laid out on the floor stands (relayout()), kept while it stays; those
## fighting, where they fight instead (_fight_at); those the floor had no place for, in the rows
## ahead (_overflow).
var _spot_of: Dictionary[int, Vector3] = {}
var _fight_at: Dictionary[int, Vector3] = {}
## Where the fighter of each place in _fight_at is: the place itself for one on its feet, the saddle for a mount
## carrying a rider that fights (stance_place()).
var _fight_point: Dictionary[int, Vector3] = {}
class FightPlace extends RefCounted:
	var foe: int = -1
	var point := Vector3.ZERO
	var reach: float = 0.0
	var moved: bool = false

const FIGHT_REACH_SLACK: float = 0.1
var _fight_held: Dictionary[int, FightPlace] = {}
## The room round each place (RoomOccupantsFight.room_for()), read once at the start of a layout.
var fight_rooms: Dictionary[int, float] = {}
var _overflow: Dictionary[int, Vector3] = {}
## Where each keyword's group gathers, kept while any of it is in the room.
var _kind_centre: Dictionary[String, Vector3] = {}
## Where two fighting each other stand between, by "lower id:higher id", kept while they fight.
var _pair_centre: Dictionary[String, Vector3] = {}
## The places on the floor the crowd may stand on (floor_spots()), worked out with the viewer.
var _spots: PackedVector3Array = PackedVector3Array()
## The same places by their x and z, to know one again without going through them all (on_floor()).
var _spot_known: Dictionary[Vector2, bool] = {}
## What is known of each of _spots against the places taken so far in a layout (fold_taken()): how far the
## nearest taken place is, and whether one is nearer than its own room; _folded the taken places counted in. A
## layout asks for a free place once for everyone it places, and going through everyone taken for every spot each
## time made a room of thirty cost 15 ms to lay out afresh (tools/crowd_probe.gd, archive: perf/crowd-2026-10-01.md (git tag docs-archive-2026-10-21)).
var _spot_near: PackedFloat64Array = PackedFloat64Array()
var _spot_crowded: PackedByteArray = PackedByteArray()
var _folded: Array[Vector3] = []
## The floor's places beside the view (spare_spots()), by their x and z too, and who stands on which: where the
## view has fewer places than the room has people -- the eyes looking across a corridor, a small room -- the rest
## stand there, and each keeps its place while it has to (lay_floor()).
var _spare: PackedVector3Array = PackedVector3Array()
var _spare_known: Dictionary[Vector2, bool] = {}
var _spare_of: Dictionary[int, Vector3] = {}
## What stands on the room's floor, as (x, z, radius) in world space (NotableMobs.taken_in()).
var obstacles: Array[Vector3] = []
## The view of the room the crowd stands in (Navigator.place_people()), whose stairwells it keeps out of
## (RoomOccupantsFloor.clear_floor()); null where none is drawn, as in the tests' rooms without a map.
var ground_view: MapRoomView = null
## Who fights whom by the text before Room.Chars says so (hint_engaged()): id to the room's id of
## the other, or RoomChars.PLAYER. Room.Chars' `fighting` wins as soon as it names anyone.
var _hint_foe: Dictionary[int, int] = {}
var _kept: Dictionary[int, int] = {}
## Until when (msec) changes to the keepers' spots are walked rather than put (set_spots()): just
## after the room was laid out again for the other view (relay_view()).
var _walk_until: int = 0
## Set while a Set is being built, so that each one added does not lay the whole room out again.
var _batching: bool = false
## Characters MUME has said are dead. They are not walked out when they leave the list, nor to a
## new place when the others move up: a corpse does not get up and go. Nor do they keep a place in
## the rows, since from "R.I.P." on MUME counts a corpse among the room's objects and numbers the
## living without it; where the living's places come to lie on a corpse, that place is left empty
## instead, so that nobody is stood on top of one.
var _dead: Dictionary[int, bool] = {}
## Corpses whose Remove has come, lying until MUME lists the room's objects again, and at least DEAD_LINGER_SECONDS
## (RoomOccupantsDeparture.lie_fallen(), FIX.187). They are no longer anyone in the room, but still nobody is to
## stand on them.
var _fallen: Array[EntityView] = []
var departing: Array[Dictionary] = []
## How near a corpse a place in the rows may come before it is left empty: under half the gap
## between neighbours in the back row, where they stand closest, so that a row merely shifting by
## half a place is not taken for standing on one.
const CORPSE_CLEARANCE: float = 0.4
## The order the keywords were first met in this room -- "uruk", "warg" -- which is how the crowd is
## grouped: by what MUME counts `2.uruk` along, not by the whole name, so that a renegade uruk and a
## dirty uruk stand in one line in their numbered order, and a magpie that becomes an angry magpie
## keeps its place. Kept for as long as the player stays, so that one orc leaving closes up the
## orcs' line without moving every warg: ordering the keywords afresh each time would reshuffle the
## whole crowd whenever the first of a kind left.
var _kind_order: Array[String] = []
const DEAD_LINGER_SECONDS: float = 1.8
## Where the figures that died in this room lie, in world space, in the order they died: {"name" as
## match_name() has it, "title" as its nameplate had it, "place", "yaw"}. From the death on MUME counts
## a corpse among the room's objects and out of Room.Chars, so the corpse drawn for
## MMapper.Room.Contents -- which carries only MUME's own words for it -- stands where its figure fell
## (TODO FIX.138). The body itself goes when that listing comes (FIX.187) and a new room display
## takes the rest, so this is what is left to ask; it is kept while the player stays in the room, and
## for a few rooms after (forget_corpses()).
var _corpses: Array[Dictionary] = []
## The room those corpses lie in, as the explorer last placed the crowd (Navigator.place_people()):
## what died in one room is nothing to the next, whose corpse of the same name is another's.
var corpses_room: String = ""
## The way in or out on each side of the room, in world space, by direction: a wall's doorway
## for the four compass sides and the stairwell for up and down. Set by the explorer with the
## room; a direction missing here falls back to the slot's own bearing.
var doors: Dictionary = {}
## Where the player stands and which way they face, as the explorer says; the crowd stands ahead
## of them. Until it says, or where a hand has placed the room's crowd, everyone stands in rings
## around the anchor instead.
var viewer := Vector3.ZERO
var viewer_facing := Vector3(0.0, 0.0, -1.0)
var ahead: bool = false
## Which way the camera looks, flat: the map camera's way over the player, or the eyes' own. Left to
## right in a group is as seen along it.
var look := Vector3(0.0, 0.0, -1.0)
## Whether the player looks out of their own eyes rather than down from the map camera.
var eyes: bool = false
## The room's floor, which nobody is put outside: its rectangle as the room is drawn, of any width and depth
## (GroundHeight.room_floor()), as x and z about its middle in its own axes -- the world's, for every room drawn
## today, and turned floor_turn about the vertical from them (radians, about the rectangle's middle) for a room
## whose placement is turned (floor_turn_of()).
var room_rect := Rect2()
var floor_turn: float = 0.0
## Which body each creature gets when a hand has chosen one. Optional: without it, the catalogue
## reads the name.
var database: MobDatabase
## Hook: features that know what a creature looks like better than its name does, each
## `func(mob: Dictionary, identity: String) -> Dictionary` giving appearance fields to lay over the
## catalogue's, or nothing when it has no opinion. A hand's choice comes first; the first answer
## after it wins. An `archetype` among the fields is looked up in the catalogue before the rest
## are laid over it.
var appearance_hooks: Array[Callable] = []
## Words about arrivals and departures that came before the change they describe:
## {"way": "in" or "out", "who": the name as match_name() has it, "direction", "at": msec}. Never
## nameless: a line naming nobody is given the one figure it can mean, or dropped (movement_seen()).
var _hints: Array[Dictionary] = []
## Figures that walked in or out before anyone said from where, so they can still be sent the
## right way: {"id" or "view", "names" a line may call them by, "way", "at"}. One leaving also has
## "rider", one carried out on it, "fallback", where it goes if no word comes, and "routed", set
## once a word has sent it.
var _unrouted: Array[Dictionary] = []
## Who has just tried to flee, by match_name(), and when (msec): see FLEE_SECONDS.
var _fleeing: Dictionary[String, int] = {}
## Figures that came in before their body (RoomOccupantsBodies.build_view()), by id, with the side they come from:
## a walk with nothing drawn is no entrance, so it starts when the body comes (body_came()).
var _entering: Dictionary[int, String] = {}

## The player's own figure, which rides the player's own mount where Room.Chars says the player
## rides one (RoomChars.own_mount). That mount is not one of the crowd: it stands where the player
## stands, carries the player through every step, and is kept through the room's Set on each move
## rather than built again, so that it does not vanish from under the player at every door.
var player: EntityView:
	set(value):
		if player != null and is_instance_valid(player) and player.saddle_wanted.is_connected(seat_own):
			player.saddle_wanted.disconnect(seat_own)
		player = value
		if player != null:
			player.saddle_wanted.connect(seat_own)
## The bare name of the mount the player sits on, to know it again in the next room's Set.
var _own_mount_name: String = ""
## When the text last knocked each figure down (msec): see repose().
var _knocked: Dictionary[int, int] = {}
## How long a figure the text has just knocked down stays down through Room.Chars words that still
## call it standing. MUME's Room.Chars may take a moment to say it is on the floor, and a word about
## anything else -- who it is fighting -- often comes first; getting it up on that would undo the bash
## the moment it landed. Past this, any word gets it up, so that a bash Room.Chars never confirms
## does not leave it on the floor for the rest of the visit.
const BASH_HOLD_SECONDS: float = 2.5
## Half of a rider-and-mount pair whose Remove came before the other's, waiting for it: by the id
## of the one still in the room, {"view", "mob", "direction", "at"}. Both leave together once the
## other goes too; if it does not within PAIR_WAIT_SECONDS, the one that went leaves on its own.
var _held: Dictionary[int, Dictionary] = {}
const PAIR_WAIT_SECONDS: float = 1.0
## The words that stand a figure on its feet, which a fresh knockdown holds out against.
const STANDING_WORDS: PackedStringArray = ["standing", "fighting"]

func bind(source: RoomChars) -> void:
	chars = source
	# Named in the long-frame log apart from the session's messages they come in (FrameBudget's scopes): the crowd's.
	chars.occupant_added.connect(func(id: int, mob: Dictionary) -> void:
		FrameBudget.begin(&"crowd")
		add_occupant(id, mob)
		mark_one(id)
		FrameBudget.end(&"crowd"))
	chars.occupant_updated.connect(func(id: int, mob: Dictionary, changed: PackedStringArray) -> void:
		FrameBudget.begin(&"crowd")
		RoomOccupantsBodies.update_occupant(self, id, mob, changed)
		mark_one(id)
		FrameBudget.end(&"crowd"))
	chars.occupant_removed.connect(func(id: int, mob: Dictionary) -> void:
		FrameBudget.begin(&"crowd")
		RoomOccupantsDeparture.remove_occupant(self, id, mob)
		FrameBudget.end(&"crowd"))
	chars.occupants_reset.connect(func() -> void:
		FrameBudget.begin(&"crowd")
		rebuild()
		mark_all()
		FrameBudget.end(&"crowd"))

## FEAT.125: whether `mob` is a creature nobody has examined yet -- no description in any source of the mob database --
## which its nameplate and its row in the room panel mark with a small muted dot, for players to hunt down. Never a
## player; nothing without a database.
func unexamined(mob: Dictionary) -> bool:
	if database == null or mob.is_empty() or RoomChars.is_player(mob):
		return false
	var key: String = MobDatabase.key_of(str(mob.get("name", "")))
	return not key.is_empty() and not database.described(database.filed_under(key))

## The mark on the nameplate of the figure `id`, as unexamined() has it.
func mark_one(id: int) -> void:
	if chars != null and views.has(id) and is_instance_valid(views[id]) and chars.occupants.has(id):
		(views[id] as EntityView).plate.set_marked(unexamined(chars.occupants[id]))

## Every figure's mark again: on a new room, and when the mob database learns a description.
func mark_all() -> void:
	for id: int in views:
		mark_one(id)

## The middle of the ring the room's characters stand in. By default the room centre, which is
## also where the player's own figure stands; a room's layout may move either.
func set_anchor(centre: Vector3) -> void:
	anchor = centre
	for id: int in views:
		place(id)

## How everyone in the room is in its water (EntityView.set_water()): "" on dry ground, "swim" in
## open water, "dive" at the bottom of it. Set by the explorer with the room.
var water: String = ""
func set_water(kind: String) -> void:
	water = kind
	for id: int in views:
		var view: EntityView = views[id]
		view.set_water(water_here(view.target_position))
## How a figure standing at a point (world space) of the room is in its water, by the drawn ground there (R.3 P1:
## Walker.water_at(), GroundField): set by the explorer with the room. Unset: everyone as `water`.
var water_at: Callable = Callable()

## How a figure standing at `spot` (this node's own space, where the figures stand) is in the water: water_at() there,
## or the room's `water`.
func water_here(spot: Vector3) -> String:
	if water_at.is_valid() and is_inside_tree():
		return str(water_at.call(to_global(spot)))
	return water

## How large the room is drawn (MapWindow.drawn_scale(), its scale): 1, but in a smaller room -- a miniature's -- where
## everyone in it stands as much smaller, and so do the rings, the rows and the doors they walk from. Set at once
## as the player goes to a room: the crowd is already in it. The player's own mount is left at the player's
## size: it carries the player through the door, where the explorer changes the size of the pair
## (MapExplorer.fit_to_room()). A figure left at another size -- a mount the player got off before the door --
## takes the room's at the next call.
var crowd_pitch: float = 1.0
var crowd_scale: float = 1.0
var crowd_shown: float = 1.0
var _pitch_for: int = -1

func person_room() -> float:
	return PERSON_ROOM * room_scale * crowd_pitch * crowd_scale

func mount_room() -> float:
	return MOUNT_ROOM * room_scale * crowd_pitch * crowd_scale

func spacing() -> float:
	return room_scale * crowd_pitch * crowd_scale

func figure_scale() -> float:
	return room_scale * crowd_shown

func overflow_count() -> int:
	return _overflow.size()

func spot_count() -> int:
	return _spots.size()

func total_spot_count() -> int:
	return _spots.size() + _spare.size()

func claim_pitch_count(count: int) -> bool:
	if count == _pitch_for:
		return false
	_pitch_for = count
	return true

func ease_crowd(delta: float) -> void:
	if is_equal_approx(crowd_shown, crowd_scale):
		return
	var next: float = lerpf(crowd_shown, crowd_scale, 1.0 - exp(-delta * 3.0 / SHRINK_SECONDS))
	crowd_shown = crowd_scale if absf(next - crowd_scale) < 0.004 else next
	size_views()

func size_views() -> void:
	var own: EntityView = own_mount_view()
	for id: int in views:
		var view: EntityView = views[id]
		if view != own and not is_equal_approx(view.scale.x, figure_scale()):
			view.scale = Vector3.ONE * figure_scale()

var room_scale: float = 1.0
func set_room_scale(value: float) -> void:
	var changed: bool = not is_equal_approx(value, room_scale)
	room_scale = value
	size_views()
	if changed:
		var own: EntityView = own_mount_view()
		for id: int in views:
			if views[id] != own:
				place(id)

## The room's spots for roles, and for the group, in world space. Who keeps to a role's spot and
## who stands on the floor can change with them, so the room is laid out again first, and everyone
## is put in their place at once, as when the player comes in -- except just after the room was laid
## out again for the other view (relay_view()), when the keepers' spots follow the player's new facing
## a frame later (NotableMobs.keep_spots()) and are walked to, as everyone else's are. `by_hand` says whether a hand
## placed the group's spot, which only then is stood at (party_places()); one who passes the spot on as it is
## (NotableMobs) leaves it out, and it stays what it was.
func set_spots(roles: Dictionary, group: Vector3, by_hand: bool = group_anchored) -> void:
	# Where everyone is to stand by the spots given before, read before they are replaced: read after, a keeper's
	# old place was its new spot already, it was not walked there, and it stayed where the other view had it --
	# where the eyes do not look (TODO FIX.37: the ranger of Fornost's Ranger's Guild, left at the west wall).
	var walking: bool = Time.get_ticks_msec() < _walk_until
	var before: Dictionary = {}
	if walking:
		for id: int in views:
			before[id] = stand_point(id, mob_of(id))
	role_spots = roles
	if not group.is_equal_approx(group_anchor) or by_hand != group_anchored:
		RoomOccupantsParty.forget_party(self, Party.PLAYER)
	group_anchor = group
	group_anchored = by_hand
	RoomOccupantsCrowd.take_spots(self)
	if walking:
		relayout(false)
		walk_changed(views.keys(), before)
		return
	relayout(false)
	for id: int in views:
		place(id)

## Where the player stands and faces, which the crowd stands ahead of. `in_front` is false where a
## hand has placed the room's crowd, which then keeps to its rings around that spot. `taken` is what
## stands on the floor, as (x, z, radius) (NotableMobs.taken_in()); `camera_look` the way the camera
## looks, flat, which is `facing` where not given; `from_eyes` whether the player looks out of their
## own eyes; `turn` how far the floor's rectangle is turned from the world's axes about its middle (floor_turn).
## Everyone is laid out afresh and put in their place at once.
func set_viewer(point: Vector3, facing: Vector3, in_front: bool, floor_rect: Rect2,
		taken: Array[Vector3] = [], camera_look: Vector3 = Vector3.ZERO, from_eyes: bool = false, turn: float = 0.0) -> void:
	viewer = point
	viewer_facing = flat_or(facing, Vector3(0.0, 0.0, -1.0))
	look = flat_or(camera_look, viewer_facing)
	eyes = from_eyes
	ahead = in_front
	room_rect = floor_rect
	floor_turn = turn if floor_rect.has_area() and absf(turn) > 0.00001 else 0.0
	obstacles = taken
	forget_places()
	RoomOccupantsCrowd.take_spots(self)
	relayout(false)
	for id: int in views:
		place(id)

## The player has gone to the other view -- into their eyes or back to the map -- facing `facing`,
## the camera looking along `camera_look`: the room is laid out again for what that view sees, and
## whoever's place changed walks to it (MapExplorer.set_first_person()). Turning the camera or the
## head does not: people walking about at every turn of the mouse would read as broken.
func relay_view(facing: Vector3, camera_look: Vector3, from_eyes: bool) -> void:
	var before: Dictionary = {}
	for id: int in views:
		before[id] = stand_point(id, mob_of(id))
	viewer_facing = flat_or(facing, viewer_facing)
	look = flat_or(camera_look, viewer_facing)
	eyes = from_eyes
	forget_places()
	RoomOccupantsCrowd.take_spots(self)
	_walk_until = Time.get_ticks_msec() + 1000
	relayout(false)
	walk_changed(views.keys(), before)

static func flat_or(direction: Vector3, fallback: Vector3) -> Vector3:
	var flat := Vector3(direction.x, 0.0, direction.z)
	return flat.normalized() if flat.length() > 0.01 else fallback

static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func clear_fight() -> void:
	_fight_at.clear()
	_fight_point.clear()

func fight_points() -> Dictionary[int, Vector3]:
	return _fight_point

func stand_fighter(id: int, foe: int, base: Vector3, point: Vector3, place_at: Vector3, moved: bool) -> void:
	_fight_point[id] = point
	_fight_at[id] = place_at
	var held := FightPlace.new()
	held.foe = foe
	held.point = point
	held.reach = flat_distance(point, base)
	held.moved = moved
	_fight_held[id] = held

func held_fight_point(id: int, foe: int, base: Vector3, moved_only: bool) -> Vector3:
	var held: FightPlace = _fight_held.get(id)
	if held == null or held.foe != foe or (moved_only and not held.moved) \
			or flat_distance(held.point, base) > held.reach + FIGHT_REACH_SLACK * room_scale:
		return Vector3(NAN, NAN, NAN)
	return held.point

func forget_held_fight(id: int) -> void:
	_fight_held.erase(id)

func forget_ended_fights() -> void:
	for id: int in _fight_held.keys():
		if not _fight_point.has(id):
			_fight_held.erase(id)

func forget_places() -> void:
	_pitch_for = -1
	_spot_of.clear()
	clear_fight()
	_fight_held.clear()
	_overflow.clear()
	_kind_centre.clear()
	_pair_centre.clear()
	_party_at.clear()
	_party_as.clear()

func stand_point(id: int, mob: Dictionary) -> Vector3:
	var rider: EntityView = views.get(id)
	if rider != null and rider.saddle.mount != null:
		var mount: int = id_of(rider.saddle.mount)
		if mount >= 0 and mount != id:
			return stand_point(mount, mob_of(mount))
	if rider != null and rider == own_mount_view():
		return to_local(player.global_position) if player.is_inside_tree() and is_inside_tree() else player.position
	var role: String = spot_role(id, mob)
	if not role.is_empty():
		return grounded(role_spots[role])
	if ahead and _fight_at.has(id):
		return grounded(_fight_at[id])
	if _party_at.has(id):
		return grounded(_party_at[id])
	if ahead and _spot_of.has(id):
		return grounded(_spot_of[id])
	if _overflow.has(id):
		return grounded(_overflow[id])
	if ahead:
		return grounded(RoomOccupantsFloor.out_of_wells(self, ordered_point(0, 0, 1)))
	return grounded(place_point(int(slots.get(id, 0))))

## What a room line says of one walking about the place rather than keeping it (FIX.186): "A wealthy merchant is slowly
## strolling around here." is no shopkeeper, whatever his name's word.
const WALKER_LINES: Array[String] = ["strolling", "wandering", "wanders", "walks around", "walking around", "roaming",
	"roams", "passing through", "passes through", "milling about"]

## The role whose spot `id` stands on, or "" (FIX.186): one figure to a spot. Its name's word gives the role
## (KeeperRoles.role_of()); one whose room line says it walks about keeps none; of several for one point (an inn's
## innkeeper and shopkeeper roles share theirs, NotableMobs.SHARED_ROLES) the one whose name says the role itself
## ("innkeeper", RoomSpots.ROLES or a role remembered) goes before one with only a trade word ("merchant"), and
## then the first in MUME's order. The rest stand with everyone else. A rider and the player's own mount hold none.
func spot_role(id: int, mob: Dictionary) -> String:
	var role: String = KeeperRoles.role_of(RoomChars.bare_name(mob))
	if not role_spots.has(role):
		return ""
	var rank: int = keeper_rank(mob, role)
	if rank < 0 or chars == null:
		return role if rank >= 0 else ""
	var point: Variant = role_spots[role]
	var mine: int = chars.order.find(id)
	for other: int in chars.order:
		if other == id or not views.has(other) or _dead.has(other):
			continue
		var view: EntityView = views[other]
		if view.saddle.mount != null or view == own_mount_view():
			continue
		var them: Dictionary = mob_of(other)
		var theirs: String = KeeperRoles.role_of(RoomChars.bare_name(them))
		if not role_spots.has(theirs) or role_spots[theirs] != point:
			continue
		var their_rank: int = keeper_rank(them, theirs)
		if their_rank > rank or (their_rank == rank and (mine < 0 or chars.order.find(other) < mine)):
			return ""
	return role

## How surely `mob` keeps `role`'s spot (spot_role()): 2 where its name says the role itself, 1 where only a word of
## the role's trade does, -1 where its room line says it walks about.
static func keeper_rank(mob: Dictionary, role: String) -> int:
	var line: String = str(mob.get("desc", "")).to_lower() if mob.get("desc") is String else ""
	for phrase: String in WALKER_LINES:
		if phrase in line:
			return -1
	var words: PackedStringArray = RoomSpots.name_words(RoomChars.bare_name(mob))
	if role in words or KeeperRoles.known_role(words) == role:
		return 2
	return 1

## The surface query the crowd stands on (GroundField, R.3 P1): set by the explorer with the window's views, the land as
## drawn and the instance sea (Walker.ground_field()); unset, one over the shaped rooms and the decks alone, which is
## what ShapedRooms.surface_at() answered before.
var ground: GroundField = null
func ground_field() -> GroundField:
	if ground == null:
		ground = FigureWalk.shaped_only()
	return ground

## A place stood on the ground as it is drawn there, in this node's space: GroundField.stand_y() from the place's own
## height, which is its room's floor -- the drawn ground of the room whose square holds it (hills, a raised room's
## slopes, the edge eased down to the land, a mild miniature's ground at the land's scale; a level room's floor), or a
## bridge's deck, the one nearest that height; the land as drawn where no room is built there and the land is that near;
## the instance sea's surface. Left as it is where none answers. How a figure there is in the water is water_here()'s
## (Walker.water_at(): the same field's kind). It was ShapedRooms.surface_at(), the shaped rooms and decks alone: on a
## level room's floor drawn a step under its view (a river's) or off every room it kept the place's height, the room
## centre's floor. A height and not a lift, so a place grounded twice stays where it is.
func grounded(point: Vector3) -> Vector3:
	if not is_inside_tree():
		return point
	var at: Vector3 = to_global(point)
	return to_local(Vector3(at.x, ground_field().stand_y(at.x, at.z, at.y, at.y), at.z))

## The height a figure walking over `point` stands at (EntityView.ground_under, set for every figure of the room):
## grounded(), but for the player's own mount, which goes where the player goes and as high. The ground is looked for
## from the room's floor (the crowd's anchor) rather than from the straight line's height, which may stand more than
## half a storey off the floor over a raised room's slope, where no room answers; then from the line's own height, for a
## walk off into a room on another level; else the line.
func walk_ground(point: Vector3, view: EntityView) -> float:
	if view == own_mount_view() or not is_inside_tree():
		return point.y
	for hint: float in [anchor.y, point.y]:
		var at: Vector3 = to_global(Vector3(point.x, hint, point.z))
		var height: float = ground_field().stand_y(at.x, at.z, at.y, NAN)
		if not is_nan(height):
			return to_local(Vector3(at.x, height, at.z)).y
	return point.y

## The window's count of the shaped rooms built, last seen by settle_heights().
var _ground_version: int = -1

func settle_heights() -> void:
	var version: int = ground_field().shaped_version()
	if version == _ground_version:
		return
	_ground_version = version
	var own: EntityView = own_mount_view()
	for id: int in views:
		var view: EntityView = views[id]
		if view == null or view == own or view.saddle.mount != null or view.moving():
			continue
		var height: float = grounded(view.position).y
		if absf(height - view.position.y) > 0.005:
			view.rest_on(height)
	settle_player(own)

var stand_player: Callable = Callable()

func settle_player(own: EntityView) -> void:
	if player == null or not is_instance_valid(player) or not stand_player.is_valid():
		return
	var standing: EntityView = own if own != null else player
	if not standing.is_inside_tree() or standing.moving():
		return
	var stood: Vector3 = stand_player.call(standing.global_position)
	var height: float = parent_space(standing, stood).y
	if absf(height - standing.position.y) > 0.005:
		standing.rest_on(height)

## Lays the crowd out in MUME's order: those answering to one keyword kept together, in the order
## the first of each appears; on the floor (lay_floor()), or in the rings round a hand's crowd spot,
## where a place a corpse lies on is skipped. The dead are left out. Anyone whose place changed walks
## to it, except anyone down on the floor; `except` is the newcomer, whose arrival is walked
## separately.
##
## A name holding another's keyword further forward -- an orc chieftain among orcs -- stands in a
## group of its own though MUME counts it among the orcs too: no one layout can put every creature
## at its number for every word it answers to.
func relayout(animate: bool, except: int = -1) -> void:
	if chars == null or _batching:
		return
	RoomOccupantsParty.take_party(self)
	var by_kind: Dictionary = {}
	for id: int in chars.order:
		if not views.has(id) or _dead.has(id):
			continue
		# A rider takes no place of its own: its mount has the place and it sits on it. The player's
		# own mount has none either, since it stands under the player.
		if views[id].saddle.mount != null or views[id] == own_mount_view():
			continue
		var mob: Dictionary = mob_of(id)
		if not spot_role(id, mob).is_empty():
			continue
		var kind: String = RoomChars.keyword(mob)
		if not by_kind.has(kind):
			by_kind[kind] = []
		if not kind in _kind_order:
			_kind_order.append(kind)
		(by_kind[kind] as Array).append(id)
	var laid: Array[int] = []
	for kind: String in _kind_order:
		for id: Variant in by_kind.get(kind, []):
			laid.append(int(id))

	# Where everyone stood, to tell who has to walk; only asked when anyone will.
	var before: Dictionary = {}
	if animate:
		for id: int in laid:
			before[id] = stand_point(id, mob_of(id))
	if ahead:
		for index: int in range(laid.size()):
			slots[laid[index]] = index
		RoomOccupantsCrowd.lay_floor(self, laid)
	else:
		var taken: Array[Vector3] = []
		for corpse: Vector3 in corpse_points():
			taken.append(Vector3(corpse.x, corpse.z, CORPSE_ROOM * room_scale))
		_fight_at.clear()
		RoomOccupantsParty.party_places(self, laid, taken)
		var ring: Array[int] = []
		for id: int in laid:
			if not _party_at.has(id):
				ring.append(id)
		stand_in_rings(ring, taken)
	if animate:
		walk_changed(laid, before, except)

## Walks each of `ids` whose place is no longer where it stood (`before`, by id) to its new place,
## except `except` and anyone down on the floor, at WALK_PACE.
func walk_changed(ids: Array, before: Dictionary, except: int = -1) -> void:
	for value: Variant in ids:
		var id: int = int(value)
		if id == except or not views.has(id) or not before.has(id) or _dead.has(id) or _kept.has(id) or views[id].is_down():
			continue
		var view: EntityView = views[id]
		if view.saddle.mount != null or view == own_mount_view():
			continue
		var spot: Vector3 = stand_point(id, mob_of(id))
		if (spot - Vector3(before[id])).length() < 0.05:
			continue
		walk_to(view, spot, clampf(flat_distance(mover(view).position, spot) / (WALK_PACE * room_scale),
			WALK_SECONDS, WALK_MOST))

# -- The crowd on the floor ---------------------------------------------------------------



# -- The player's own: the group's players and the followers (TODO 12.1) ------------------------











## Rows of those fighting the player: how far off (x), how many (y), and the bearing between two (z,
## radians). A fourth row and on stand as the third, a unit farther each.
const MELEE_ROWS: Array[Vector3] = [Vector3(2.2, 3, 0.42), Vector3(3.2, 4, 0.3), Vector3(4.2, 5, 0.24)]






## Whether `at` keeps its distance from everything in `taken` (x, z, room), `room` being its own.
static func room_free(at: Vector3, taken: Array[Vector3], room: float) -> bool:
	for other: Vector3 in taken:
		if Vector2(at.x - other.x, at.z - other.y).length() < maxf(room, other.z) - 0.001:
			return false
	return true














## The floor of a room placed by `placement` (MapWindow.placement(): the room's own frame of ±8 into the world): how
## far it is turned from the world's axes about the vertical, 0 for every room the layout draws today (a room of a
## turned miniature is a rectangle of the frame round it, never turned itself); and its rectangle about its
## middle, in its own axes -- for an unturned room the rectangle its corners span in the world's x and z.
static func floor_turn_of(placement: Transform3D) -> float:
	var east: Vector3 = placement.basis * Vector3.RIGHT
	if absf(east.z) <= 0.0001 * absf(east.x) and east.x > 0.0:
		return 0.0
	return atan2(-east.z, east.x)

static func floor_rect_of(placement: Transform3D) -> Rect2:
	var half: float = Grid.SIZE * 0.5
	if floor_turn_of(placement) == 0.0:
		var a: Vector3 = placement * Vector3(-half, 0.0, -half)
		var b: Vector3 = placement * Vector3(half, 0.0, half)
		var low := Vector2(minf(a.x, b.x), minf(a.z, b.z))
		var high := Vector2(maxf(a.x, b.x), maxf(a.z, b.z))
		return Rect2(low, high - low)
	var east: Vector3 = placement.basis * Vector3(half, 0.0, 0.0)
	var south: Vector3 = placement.basis * Vector3(0.0, 0.0, half)
	var size := Vector2(Vector2(east.x, east.z).length(), Vector2(south.x, south.z).length()) * 2.0
	return Rect2(Vector2(placement.origin.x, placement.origin.z) - size * 0.5, size)





## Whether `id` has a place of its own on the floor: on it, by the one it fights, or in the rows beyond it. A
## rider, the player's mount and a keeper have none.
func has_place(id: int) -> bool:
	return _spot_of.has(id) or _fight_at.has(id) or _party_at.has(id) or _overflow.has(id)

## MUME listed this room's objects (MMapper.Room.Contents, ContainerView): the corpses lying out of Room.Chars go
## once their moment is over, the listing's own corpse drawn where each lay (RoomOccupantsDeparture.listing_came()).
func contents_listed() -> void: RoomOccupantsDeparture.listing_came(self)

## Where the dead lie: those MUME has said are dead, and those lingering after their Remove.
func corpse_points() -> Array[Vector3]:
	var corpses: Array[Vector3] = []
	for id: int in _dead:
		if views.has(id):
			corpses.append(views[id].position)
	for fallen: Variant in _fallen:
		if is_instance_valid(fallen):
			corpses.append((fallen as EntityView).position)
	return corpses

## The place and the name of the corpse MUME's line for one is about, as {"place", "title", "yaw"} in
## world space, or an empty Dictionary where no corpse of this room answers to it. MMapper's object
## list carries only MUME's own words for a corpse ("The corpse of a rooster is lying here.", with
## `name` null), so the figure a corpse is of is told by its name being a word of that line -- a name,
## and no reading of the sentence. `used` are the places already given to another corpse of the same
## listing, so that two corpses do not lie in one place.
func corpse_of(line: String, used: Array[Vector3]) -> Dictionary:
	var words: String = line.to_lower()
	for corpse: Dictionary in _corpses:
		var place: Vector3 = corpse["place"]
		if already_taken(place, used):
			continue
		if word_in(words, str(corpse["name"])):
			return corpse
	return {}

## Whether `place`, to within a hair, is one of `used`.
static func already_taken(place: Vector3, used: Array[Vector3]) -> bool:
	for other: Vector3 in used:
		if place.is_equal_approx(other):
			return true
	return false

## Whether `name` is one of the words of `line`: "rooster" is one of the words of "The corpse of a
## rooster is lying here.". MUME's own line for a corpse is all MMapper's list says of it, so a name
## is looked for in it as a word, whole, rather than anywhere in it -- "rat" is not in "crate".
static func word_in(line: String, name: String) -> bool:
	if name.is_empty() or line.is_empty():
		return false
	var from: int = 0
	while true:
		var at: int = line.find(name, from)
		if at < 0:
			return false
		var past: int = at + name.length()
		var whole: bool = (at == 0 or not WORD_LETTERS.contains(line.substr(at - 1, 1))) \
			and (past >= line.length() or not WORD_LETTERS.contains(line.substr(past, 1)))
		if whole:
			return true
		from = at + 1
	return false

## What a word of a line may be made of, so that a name in it is not taken for part of a longer one.
const WORD_LETTERS: String = "abcdefghijklmnopqrstuvwxyz0123456789'"

## A figure has died in this room: its corpse lies where it fell (TODO FIX.138). Said as the figure
## drops and again when its Remove comes -- the same place both times, so only the first is kept.
func note_corpse(view: EntityView, mob: Dictionary) -> void:
	if not is_instance_valid(view):
		return
	var name: String = who(mob)
	if name.is_empty():
		return
	var place: Vector3 = world_of(view.position)
	for corpse: Dictionary in _corpses:
		if str(corpse["name"]) == name and (corpse["place"] as Vector3).is_equal_approx(place):
			return
	_corpses.append({"name": name, "title": RoomChars.plate_title(mob), "place": place,
		"yaw": view.rotation.y})

## Where a point of this node's own space (a figure's, views[id].position) is in the world.
func world_of(spot: Vector3) -> Vector3:
	return to_global(spot) if is_inside_tree() else spot

## The player's own figure has died where it stands: its corpse lies there, as anyone's does
## (note_corpse(), TODO FIX.138). The player is not one of the room's figures, so the figure's name
## is the character's own (RoomChars.own_name).
func note_own_corpse() -> void:
	if player == null or not is_instance_valid(player) or chars == null:
		return
	note_corpse(player, {"name": chars.own_name})

## The crowd is being placed in `room`: where the figures that died in the last one lie is forgotten
## with it (note_corpse(), TODO FIX.138).
##
## Kept for a few rooms left behind (CORPSE_ROOMS_KEPT, FIX.187): stepping out of the room a badger died in and back,
## its corpse is listed again and lies where it fell, not at a loot place.
func forget_corpses(room: String = "") -> void:
	if room.is_empty() or room == corpses_room:
		return
	if not corpses_room.is_empty() and not _corpses.is_empty():
		_corpses_left[corpses_room] = _corpses.duplicate()
		while _corpses_left.size() > CORPSE_ROOMS_KEPT:
			_corpses_left.erase(_corpses_left.keys()[0])
	_corpses.clear()
	_corpses.assign(_corpses_left.get(room, []))
	_corpses_left.erase(room)
	corpses_room = room

## How many rooms left behind keep where their dead lie (forget_corpses()).
const CORPSE_ROOMS_KEPT: int = 8
## Where the dead lie in rooms left behind, by room, as _corpses had it there.
var _corpses_left: Dictionary = {}

## The row, the place in it counted from the left, and how many share it, for the `place`-th of
## `total` places laid out along the rows, each row full before the next is begun.
static func row_of(place: int, total: int) -> Vector3i:
	var first: int = 0
	var row: int = 0
	while first < total:
		var count: int = mini(ROW_SLOTS[mini(row, ROW_SLOTS.size() - 1)], total - first)
		if place < first + count:
			return Vector3i(row, place - first, count)
		first += count
		row += 1
	return Vector3i(0, 0, 1)

func place_point(place_index: int) -> Vector3:
	return anchor + slot_offset(place_index) * room_scale

func stand_in_rings(ring: Array[int], taken: Array[Vector3]) -> void:
	_overflow.clear()
	var corpses: Array[Vector3] = corpse_points()
	var beyond: Array[int] = []
	var slot: int = 0
	for id: int in ring:
		while slot < SLOT_COUNT and (on_corpse(place_point(slot), corpses) or RoomOccupantsFloor.in_well(self, place_point(slot))):
			slot += 1
		slots[id] = mini(slot, SLOT_COUNT - 1)
		if slot >= SLOT_COUNT:
			beyond.append(id)
			continue
		var at: Vector3 = place_point(slot)
		taken.append(Vector3(at.x, at.z, person_room()))
		slot += 1
	for id: int in beyond:
		var at: Vector3 = RoomOccupantsFloor.out_of_wells(self, place_point(SLOT_COUNT - 1), taken)
		_overflow[id] = at
		taken.append(Vector3(at.x, at.z, person_room()))

static func on_corpse(point: Vector3, corpses: Array[Vector3]) -> bool:
	for corpse: Vector3 in corpses:
		if Vector2(point.x - corpse.x, point.z - corpse.z).length() < CORPSE_CLEARANCE:
			return true
	return false

func ordered_point(row: int, index: int, count: int) -> Vector3:
	var right := Vector3(-viewer_facing.z, 0.0, viewer_facing.x)
	var capacity: int = ROW_SLOTS[mini(row, ROW_SLOTS.size() - 1)]
	var step: float = 2.0 * ROW_SPREAD / float(capacity)
	var angle: float = (float(index) - float(count - 1) * 0.5) * step
	var distance: float = ROW_DISTANCE[mini(row, ROW_DISTANCE.size() - 1)] * room_scale
	return inside(viewer + viewer_facing * (cos(angle) * distance) + right * (sin(angle) * distance))

# -- For the fight: finding figures, and picking them ----------------------------------

## MUME has said this character is dead: it drops where it stands and is not walked out.
func mark_dead(id: int) -> void:
	if views.has(id):
		_dead[id] = true
		note_corpse(views[id], mob_of(id))
		# Whoever rode it is on the ground now, the player included, and takes a place of their own.
		var carried: bool = false
		for other: int in views:
			if views[other].saddle.mount == views[id]:
				views[other].saddle.set_mounted(null)
				carried = true
		# Nobody fights the dead: whoever did goes back to its place, or to another fight.
		_hint_foe.erase(id)
		for other: int in _hint_foe.keys():
			if _hint_foe[other] == id:
				_hint_foe.erase(other)
		if views[id] == own_mount_view():
			seat_player(null)
		else:
			relayout(true)

## The text has just knocked this figure down: see BASH_HOLD_SECONDS.
func knocked_down(id: int) -> void:
	if views.has(id):
		_knocked[id] = Time.get_ticks_msec()

## The id of the room's figure `view` is, or -1.
func id_of(view: EntityView) -> int:
	if view == null:
		return -1
	for id: int in views:
		if views[id] == view:
			return id
	return -1

## The mount the player's own figure sits on, while it sits on one of this room's figures.
func own_mount_view() -> EntityView:
	if player == null or not is_instance_valid(player):
		return null
	var mount: EntityView = player.saddle.mount
	return mount if mount != null and is_instance_valid(mount) else null

# -- Riders and mounts ------------------------------------------------------------------

## Seats every rider in the room on its mount, and the player on theirs, as Room.Chars pairs them
## (RoomChars.mount_pairs), and gets anyone no longer paired down. `arriving` is a newcomer being
## fitted in: a mount that comes in after its rider takes up where the rider already is, so that the
## two go on as one rather than each walking in by itself.
func sync_pairs(arriving: int = -1) -> void:
	if chars == null:
		return
	var pairs: Dictionary[int, int] = chars.mount_pairs()
	var own: int = int(pairs.get(RoomChars.PLAYER, -1))
	for id: int in views.keys():
		var view: EntityView = views[id]
		if id == own or view == own_mount_view():
			continue
		var mount: EntityView = null
		var mount_id: int = int(pairs.get(id, -1))
		if mount_id >= 0 and mount_id != own and views.has(mount_id) and not _dead.has(id) \
				and not _dead.has(mount_id):
			mount = views[mount_id]
		if view.saddle.mount == mount:
			continue
		if mount == null:
			if view.saddle.mount != null and is_instance_valid(view.saddle.mount):
				view.saddle.set_mounted(null)
			continue
		if mount_id == arriving:
			mount.snap(view.position)
			mount.rotation.y = view.rotation.y
		view.saddle.set_mounted(mount)
	seat_player(views.get(own) if own >= 0 and not _dead.has(own) else null)

## Seats the player's figure on the mount Room.Chars pairs them with (sync_pairs()), when MUME's word has them riding
## and the figure sits nothing (EntityView.saddle_wanted): up again after a throw, or remounted. One owner for "the
## player's figure sits its mount": this and sync_pairs() both end in seat_player().
func seat_own() -> void:
	if chars == null or player == null or not is_instance_valid(player) or player.saddle.mount != null:
		return
	var own: int = chars.own_mount()
	if own >= 0 and views.has(own) and not _dead.has(own):
		seat_player(views[own])

## Puts the player's own figure on `mount`, or with null back on its feet where the mount stood: the
## mount is then one of the crowd, and it is the mount that goes to a place, not the player.
func seat_player(mount: EntityView) -> void:
	if player == null or not is_instance_valid(player):
		return
	var was: EntityView = own_mount_view()
	if was == mount:
		if mount != null:
			_own_mount_name = who(mob_of(id_of(mount)))
		return
	if mount == null:
		var ground: Vector3 = player.global_position if player.is_inside_tree() else player.position
		if was != null:
			ground = was.global_position if was.is_inside_tree() else was.position
		player.saddle.set_mounted(null)
		player.snap(parent_space(player, ground))
		_own_mount_name = ""
		return
	var walking: bool = player.moving() or (was != null and was.moving())
	var going: Vector3 = player.target_position
	var parent: Node3D = player.get_parent_node_3d()
	var going_world: Vector3 = parent.to_global(going) if parent != null and player.is_inside_tree() else going
	if was != null:
		player.saddle.set_mounted(null)
	var standing: Vector3 = player.global_position if player.is_inside_tree() else player.position
	mount.snap(to_local(standing) if is_inside_tree() and player.is_inside_tree() else standing)
	mount.rotation.y = player.global_rotation.y if player.is_inside_tree() else player.rotation.y
	player.saddle.set_mounted(mount)
	_own_mount_name = who(mob_of(id_of(mount)))
	if walking:
		# Seated half way through a step: the mount finishes it.
		mount.move_to(to_local(going_world) if is_inside_tree() else going, 0.2)

## A point in the world, in the space `node` is placed in: its parent's, or the world's where its
## parent is no 3D node.
static func parent_space(node: Node3D, point: Vector3) -> Vector3:
	var parent: Node3D = node.get_parent_node_3d()
	return parent.to_local(point) if parent != null and node.is_inside_tree() else point

## Whichever of a figure and its mount does the walking: the mount, for a rider.
static func mover(view: EntityView) -> EntityView:
	var mount: EntityView = view.saddle.mount
	return mount if mount != null and is_instance_valid(mount) else view

## The other half of `id`'s rider-and-mount pair among the room's figures, or -1.
func partner_of(id: int) -> int:
	var view: EntityView = views.get(id)
	if view == null:
		return -1
	if view.saddle.mount != null:
		return id_of(view.saddle.mount)
	for other: int in views:
		if views[other].saddle.mount == view:
			return other
	return -1

## The character a line of MUME's text means by `name`. Names are compared without their article,
## player asterisks or group label (match_name()), since MUME writes "A burly orc" where Room.Chars
## has "a burly orc". Where several share the name, `prefer` decides: the one fighting the player,
## the player's opponent, or failing either the first in MUME's order.
func id_named(name: String, prefer: Callable = Callable()) -> int:
	if chars == null:
		return -1
	var wanted: String = match_name(name)
	if wanted.is_empty():
		return -1
	var matches: Array[int] = []
	for id: int in chars.order:
		if views.has(id) and who(mob_of(id)) == wanted:
			matches.append(id)
	if matches.is_empty():
		return -1
	if prefer.is_valid():
		for id: int in matches:
			if bool(prefer.call(mob_of(id))):
				return id
	return matches[0]

## How wide a figure's body is taken on screen to either side of its middle line, as a share of its drawn height there
## (figure_at(), FigurePick.drawn_height()).
const BODY_SHARE: float = 0.22

func view_of(id: int) -> EntityView:
	return views.get(id)

## A click at `screen`: the character there (figure_at()), or -1, said to have been clicked (figure_clicked),
## which for one of the player's own is a click on its frame (GroupFrames.click_figure()). The explorer's click
## does not come through here: InputController asks figure_at() and says the click itself (select_figure(), which
## the room card's rows call too, and which makes the figure the fight's target and opens its card).
func pick(screen: Vector2, camera: Camera3D, reach: float = 42.0) -> int:
	var id: int = figure_at(screen, camera, reach)
	if id >= 0:
		figure_clicked.emit(id)
	return id

## The character nearest `screen` on screen, on its body or within `reach` pixels of it, or -1. Figures carry no
## collision shapes, so this projects each one and compares on screen: its body is the line from its feet to its head,
## as wide as BODY_SHARE of its height on screen to either side. FIX.239 (the user, 2026-10-17: right click on a mob
## "does not work in room view"): the body, not a fixed reach round three points, so that a figure large on screen (the
## Room view's close camera) answers anywhere on it, as a small one does in the normal view.
func figure_at(screen: Vector2, camera: Camera3D, reach: float = 42.0) -> int:
	var best: int = -1
	var best_score: float = 1.0
	for id: int in views:
		var score: float = FigurePick.score(views[id], screen, camera, reach)
		if score < best_score:
			best_score = score
			best = id
	return best

## A point pulled inside the room's walls: onto the floor inside their margin (floor_inner()), along the floor's
## own axes where it is turned.
func inside(point: Vector3) -> Vector3:
	if not room_rect.has_area():
		return point
	var floor_rect: Rect2 = RoomOccupantsFloor.floor_inner(self)
	point = RoomOccupantsFloor.to_floor(self, point)
	point.x = clampf(point.x, floor_rect.position.x, floor_rect.end.x)
	point.z = clampf(point.z, floor_rect.position.y, floor_rect.end.y)
	return RoomOccupantsFloor.from_floor(self, point)

## Where a character walks in from and out to: just inside the wall, on the bearing of where it
## stands, so that an arrival crosses the room towards its place.
func door_point(id: int, mob: Dictionary) -> Vector3:
	var towards: Vector3 = stand_point(id, mob) - anchor
	towards.y = 0.0
	if towards.length() < 0.01:
		return anchor + slot_offset(int(slots.get(id, 0)), ENTRY_RADIUS) * room_scale
	return anchor + towards.normalized() * ENTRY_RADIUS * room_scale

func rebuild() -> void:
	# The player's own mount comes along into the next room, if the next room's Set still has the
	# player riding one by that name; it is not built again under the player at every step.
	var carried: EntityView = own_mount_view()
	var carried_name: String = _own_mount_name
	for view: EntityView in views.values():
		if view != carried:
			view.retire()
	views.clear()
	slots.clear()
	_unrouted.clear()
	_entering.clear()
	_knocked.clear()
	RoomOccupantsDeparture.clear_departing(self)
	for held: Dictionary in _held.values():
		if is_instance_valid(held["view"]):
			(held["view"] as EntityView).retire()
	_held.clear()
	if chars == null:
		if carried != null:
			seat_player(null)
			carried.retire()
		return
	var own: int = chars.own_mount()
	if carried != null:
		if own >= 0 and chars.occupants.has(own) and who(chars.occupants[own]) == carried_name:
			views[own] = carried
			var mob: Dictionary = chars.occupants[own]
			carried.plate.set_title(RoomChars.plate_title(mob))
			carried.plate.set_colour(title_colour(mob))
			carried.set_pose(str(mob.get("position", "standing")))
		else:
			seat_player(null)
			carried.retire()
	forget_places()
	_hint_foe.clear()
	_kept.clear()
	_dead.clear()
	# A corpse still lying is in the room left behind (or, after a `look`, is drawn from the listing that follows,
	# ContainerView), and keeps nobody off a place here: the rooms above and below share its x and z. It fades where
	# it lies (FIX.187: nothing else takes it away now).
	for fallen: EntityView in _fallen:
		if is_instance_valid(fallen) and not fallen.is_queued_for_deletion():
			RoomOccupantsDeparture.fade_away(fallen, UNSEEN_FADE_SECONDS)
	_fallen.clear()
	# Where one that died here lies is kept: a room display sends a whole Set of the room, and MMapper's
	# Room.Contents naming the corpse comes with that display, after it. forget_corpses() forgets them as
	# the body comes to another room (Navigator.place_people()).
	_kind_order.clear()
	# In MUME's order, so that a room is laid out the way its targets are numbered. The room is laid out
	# once, when everyone is in, not once for each one added.
	_batching = true
	for id: int in chars.order:
		if chars.occupants.has(id):
			# Nobody walks in here: a Set is the room as it already was when the player arrived.
			add_occupant(id, chars.occupants[id], false)
	_batching = false
	# Riders are put on their mounts once both are there, which takes them out of the rows.
	sync_pairs()
	relayout(false)
	# Each one added was put where the room as it stood then had them; those added after it may
	# since have taken a place before theirs, so everyone is put in their final place.
	for id: int in views:
		place(id)

func add_occupant(id: int, mob: Dictionary, walk_in: bool = true) -> void:
	if views.has(id) or is_self(mob) or views.size() >= SLOT_COUNT:
		return
	RoomOccupantsDeparture.cancel_departing(self, id, mob)
	var view: EntityView = RoomOccupantsBodies.build_view(self, mob)
	view.ground_under = walk_ground.bind(view)
	views[id] = view
	if walk_in:
		# The second of a rider-and-mount pair to come in joins the first where it is, and the pair
		# goes on to the mount's place as one. The player's own mount comes to the player.
		sync_pairs(id)
	# Everyone after the newcomer in MUME's order moves along to make room.
	relayout(walk_in, id)
	if not walk_in:
		place(id)
		return
	if view == own_mount_view():
		return
	var partner: int = partner_of(id)
	if partner < 0:
		arrive(id, RoomOccupantsHints.take_hint(self, "in", mob))
		return
	var mount: int = id if view.saddle.mount == null else partner
	var direction: String = RoomOccupantsHints.take_hint(self, "in", mob)
	if direction.is_empty():
		direction = RoomOccupantsHints.take_hint(self, "in", mob_of(partner))
	if not direction.is_empty():
		arrive(mount, direction)
	else:
		walk_to(views[mount], stand_point(mount, mob_of(mount)))
		# The line saying where from names the rider, and may still come: it routes the pair.
		var rider: int = partner if mount == id else id
		_unrouted.append({"id": mount, "names": [who(mob_of(rider)), who(mob_of(mount))] as Array[String],
			"way": "in", "at": Time.get_ticks_msec()})

## At most this many figures are given their bodies in one frame. A body takes 20-60 ms to build,
## so a room of six coming in at once held one frame for 170-450 ms and a crowd of thirty for over
## a second. The others are made at once all the same, and stand, pose and are counted in MUME's
## order like everyone else, but with nothing to see yet; they get their bodies over the next
## frames, first come first (give_bodies()).
var bodies_per_frame: int = 2
var _bodies_frame: int = -1
var _bodies_given: int = 0
## Figures still waiting for a body, oldest first: {"view", "mob"}, the mob as it came in, for a
## figure whose occupant has gone by the time its turn comes.
var _unbodied: Array[Dictionary] = []


## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"crowd")
	process_frame_work(_delta)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	RoomOccupantsBodies.give_bodies(self)
	settle_heights()






## Puts what Room.Chars says `mob` wields in its figure's hand: its `weapon`, held in both hands
## where its kind or its name is (Room.Chars says nothing of that), or bare-handed where `weapon` is
## false. Where Room.Chars says nothing of a weapon at all, the creature's usual gear does (`gear`,
## RoomOccupantsBodies.usual_gear(): what players saw it with on MumeDB), and its usual shield and
## held weapon go on its other arm. MUME's own word always wins. See EntityView.set_weapon().
static func arm(view: EntityView, mob: Dictionary, gear: Dictionary = {}) -> void:
	var held: String = RoomChars.weapon(mob)
	var both: bool = WeaponKinds.two_handed_default(held, WeaponKinds.kind_of(held))
	if not mob.has("weapon") and not str(gear.get("weapon", "")).is_empty():
		held = str(gear["weapon"])
		both = bool(gear.get("two_handed", false))
	view.weapons.set_weapon(held, both, RoomChars.unarmed(mob))
	if not gear.is_empty():
		view.weapons.set_shield("" if both else str(gear.get("shield", "")))
		view.weapons.set_offhand("" if both or not str(gear.get("shield", "")).is_empty() else str(gear.get("offhand", "")))


## How many of the room's figures sit on a mount.
func riders() -> int:
	var count: int = 0
	for id: int in views:
		if views[id].saddle.mount != null:
			count += 1
	return count

## Takes the pose Room.Chars gives a figure. One getting up off the floor walks to its place, which
## the rows may have moved while it lay there: nobody down is walked when the others move up. With
## `force` false, a figure knocked down within BASH_HOLD_SECONDS stays down against standing words.
func repose(id: int, force: bool = true) -> void:
	var view: EntityView = views.get(id)
	var mob: Dictionary = mob_of(id)
	if view == null or _dead.has(id) or not mob.has("position"):
		return
	if not force and _knocked.has(id) and str(mob["position"]).to_lower() in STANDING_WORDS \
			and Time.get_ticks_msec() - _knocked[id] < int(BASH_HOLD_SECONDS * 1000.0):
		return
	var was_down: bool = view.is_down()
	view.set_pose(str(mob["position"]))
	if not was_down or view.is_down():
		return
	var spot: Vector3 = stand_point(id, mob)
	if (spot - view.position).length() < 0.05:
		return
	walk_to(view, spot)

## Walks a figure to `spot`, and turns it to the player once there like everyone else in the room --
## or, while it fights, to its opponent (rest_facing()).
func walk_to(view: EntityView, spot: Vector3, seconds: float = WALK_SECONDS) -> void:
	# A rider is walked by its mount.
	var figure: EntityView = view
	view = mover(view)
	face(view, spot - view.position)
	view.move_to(spot, seconds)
	if view.motion != null and view.motion.is_running():
		view.motion.finished.connect(func() -> void:
			if is_instance_valid(view) and is_instance_valid(figure):
				turn_to_rest(figure))

# -- Facing one's opponent -------------------------------------------------------------

## Who the character `id` fights, by Room.Chars' `fighting` -- an id in this room, a name, or "you":
## the room's id, RoomChars.PLAYER for the player, or -1 for nobody found.
func foe_of(id: int) -> int:
	var fighting: Variant = mob_of(id).get("fighting")
	if fighting is float or fighting is int:
		return int(fighting) if views.has(int(fighting)) and int(fighting) != id else -1
	if not fighting is String or (fighting as String).is_empty():
		return -1
	if (fighting as String).to_lower() == "you":
		return RoomChars.PLAYER
	var wanted: String = match_name(fighting as String)
	var found: int = -1
	for other: int in (chars.order if chars != null else []):
		if other != id and views.has(other) and who(mob_of(other)) == wanted:
			# A look-alike fighting back is the one meant.
			if foe_of_is(other, id):
				return other
			if found < 0:
				found = other
	return found

## Whether `id`'s `fighting` names `other` by id or by name, without following names further.
func foe_of_is(id: int, other: int) -> bool:
	var fighting: Variant = mob_of(id).get("fighting")
	if fighting is float or fighting is int:
		return int(fighting) == other
	return fighting is String and match_name(fighting as String) == who(mob_of(other))

## Which way the figure `figure` turns while it stands at `from` (in this node's space): towards the one it
## fights while it fights, the player included, and otherwise to looked_at() like everyone else.
##
## A mount carrying a rider that fights turns its weapon side to the rider's opponent (turn_to_rest()); this
## is the way of anyone else, and of the mount once the fight is over.
func rest_facing(figure: EntityView, from: Vector3) -> Vector3:
	var foe: int = foe_of(id_of(figure))
	if foe == RoomChars.PLAYER and player != null and is_instance_valid(player) and player.is_inside_tree() \
			and is_inside_tree():
		return to_local(player.bound_for()) - from
	if foe >= 0:
		# Where the other is going, if it is still on its way there: the two walk to their places at once.
		var other: EntityView = mover(views[foe])
		if _fight_point.has(id_of(other)) and other != views[foe]:
			# A rider: its saddle, not the mount's middle.
			return _fight_point[id_of(other)] - from
		return (other.target_position if other.moving() else other.position) - from
	# The player's own, by the player, look the way the player does.
	if RoomOccupantsParty.in_formation(self, id_of(mover(figure))):
		return RoomOccupantsParty.party_axis(self)
	return looked_at() - from

## Turns `figure`, or the mount under it, the way it rests where it stands, over `seconds` (at once with 0): a
## mount carrying a rider that fights into its fighting stance, the rider turned in the saddle to the one fought
## (EntityView.face_foe()); anyone else by rest_facing(), a rider with nobody to fight looking ahead again.
func turn_to_rest(figure: EntityView, seconds: float = EntityView.TURN_SECONDS) -> void:
	var mount: EntityView = mover(figure)
	var unit: int = id_of(mount)
	var rider: int = RoomOccupantsFight.rider_of(self, unit) if unit >= 0 else -1
	if rider >= 0 and mount != own_mount_view() and is_inside_tree():
		var foe: int = RoomOccupantsFight.engaged_foe(self, rider)
		if foe == RoomChars.PLAYER and player != null and is_instance_valid(player) and player.is_inside_tree():
			views[rider].saddle.face_foe(player.global_position, player, seconds)
			return
		if foe >= 0:
			var other: EntityView = views[foe]
			var at: Vector3 = other.global_position
			if mover(other).moving() and _fight_point.has(RoomOccupantsFight.unit_of(self, foe)):
				at = to_global(grounded(_fight_point[RoomOccupantsFight.unit_of(self, foe)]))
			views[rider].saddle.face_foe(at, other, seconds)
			return
		views[rider].saddle.face_nobody()
	if seconds <= 0.0:
		face(mount, rest_facing(figure, mount.position))
	else:
		mount.face_towards(rest_facing(figure, mount.position), seconds)

## Turns the character `id` to the one Room.Chars says it now fights, and that one back to it where it
## fights nobody else; the player's own figure is left to the player. A fight ended turns it back to the player.
func face_foe(id: int) -> void:
	var view: EntityView = views.get(id)
	if view == null or _dead.has(id) or _kept.has(id) or view == own_mount_view():
		return
	var mount: EntityView = mover(view)
	if mount.moving():
		# Turned once it has walked to its place (walk_to()).
		return
	turn_to_rest(view)
	var foe: int = foe_of(id)
	if foe < 0 or not views.has(foe) or _dead.has(foe) or _kept.has(foe) or mover(views[foe]).moving():
		return
	var back: int = foe_of(foe)
	if back == -1 or back == id:
		if views[foe].saddle.mount != null and is_inside_tree():
			views[foe].saddle.face_foe(view.global_position, view)
		else:
			var other: EntityView = mover(views[foe])
			other.face_towards((view.position if view.saddle.mount != null else mount.position) - other.position)


func keep_still(id: int) -> void:
	if views.has(id):
		_kept[id] = int(_kept.get(id, 0)) + 1

func let_go(id: int) -> void:
	if not _kept.has(id):
		return
	_kept[id] -= 1
	if _kept[id] > 0:
		return
	_kept.erase(id)
	if not views.has(id) or _dead.has(id) or views[id].is_down():
		return
	var view: EntityView = views[id]
	if view.saddle.mount != null or view == own_mount_view():
		return
	var spot: Vector3 = stand_point(id, mob_of(id))
	if flat_distance(view.position, spot) < 0.05:
		turn_to_rest(view)
	else:
		walk_to(view, spot)

## `id` is no longer in the room: its place, and what the text said it fought, go with it.
func forget(id: int) -> void:
	slots.erase(id)
	_spot_of.erase(id)
	_fight_at.erase(id)
	_fight_held.erase(id)
	_party_at.erase(id)
	_party_as.erase(id)
	_overflow.erase(id)
	_hint_foe.erase(id)
	_kept.erase(id)
	_entering.erase(id)


func is_self(mob: Dictionary) -> bool:
	# MUME is not expected to list the player among the room's characters; this only stops
	# a second body appearing on top of the player's own if it ever does.
	return chars != null and not chars.own_name.is_empty() \
		and RoomChars.bare_name(mob) == chars.own_name

func place(id: int) -> void:
	var view: EntityView = views.get(id)
	if view == null or _dead.has(id):
		return
	# A rider is put wherever its mount is; the player's own mount wherever the player is.
	if view.saddle.mount != null or view == own_mount_view():
		return
	var spot: Vector3 = stand_point(id, mob_of(id))
	view.snap(spot)
	if water_at.is_valid():
		view.set_water(water_here(spot))
	# Facing the player, or while it fights its opponent.
	turn_to_rest(view, 0.0)

## Where the room's people turn to: the player, or with no player placed the middle of the ring.
func looked_at() -> Vector3:
	return viewer if ahead else anchor

## Walks in from the wall on the bearing of the slot, which is the shortest path that still
## reads as coming from outside.
func arrive(id: int, direction: String = "") -> void:
	var view: EntityView = views.get(id)
	if view == null or view == own_mount_view():
		return
	# A rider comes in on its mount: it is the mount that walks, and either name routes the pair.
	var rider_name: String = ""
	if view.saddle.mount != null:
		var mount: int = id_of(view.saddle.mount)
		if mount < 0:
			return
		rider_name = who(mob_of(id))
		id = mount
		view = views[id]
	else:
		var rider: int = partner_of(id)
		if rider >= 0:
			rider_name = who(mob_of(rider))
	var spot: Vector3 = stand_point(id, mob_of(id))
	if not view.has_body():
		# Nothing to see walk in yet: it waits out of sight where it will come from, and comes once its body does.
		_entering[id] = direction
		view.snap(way_point(direction) if doors.has(direction) else spot)
		view.fader.fade_to(1.0, 0.0)
		if direction.is_empty():
			_note_unrouted_arrival(id, rider_name)
		return
	_entering.erase(id)
	if not doors.has(direction):
		# Nobody said from where (yet): it comes into sight where it is to stand, rather than walking in from a side
		# made up for it. The line saying where from usually comes a moment after the Add, and then re-routes it
		# (RoomOccupantsHints.reroute()) from the door it names.
		view.snap(spot)
		view.fader.fade_to(1.0, 0.0)
		view.fader.fade_to(0.0, UNSEEN_FADE_SECONDS)
		turn_to_rest(view, 0.0)
		_note_unrouted_arrival(id, rider_name)
		return
	view.snap(way_point(direction))
	face(view, spot - view.position)
	view.move_to(spot, entrance_seconds(view.position, spot))
	# It steps through the door into sight.
	view.fader.fade_to(1.0, 0.0)
	view.fader.fade_to(0.0, FADE_SECONDS)
	# Arrived, it turns to the player like everyone else in the room -- or, carrying a rider that fights, its
	# weapon side to the rider's opponent.
	if view.motion != null and view.motion.is_running():
		view.motion.finished.connect(func() -> void:
			if is_instance_valid(view):
				turn_to_rest(view))

func entrance_seconds(from: Vector3, to: Vector3) -> float:
	return clampf(flat_distance(from, to) / (ENTRANCE_PACE * maxf(room_scale, 0.01)), ENTRANCE_LEAST, ENTRANCE_MOST)

## The figure `id` came in without a word of where from: a line saying so may still send it the right way.
func _note_unrouted_arrival(id: int, rider_name: String) -> void:
	for walker: Dictionary in _unrouted:
		if walker["way"] == "in" and int(walker.get("id", -1)) == id:
			return
	var names: Array[String] = [who(mob_of(id))]
	if not rider_name.is_empty():
		names.append(rider_name)
	_unrouted.append({"id": id, "names": names, "way": "in", "at": Time.get_ticks_msec()})

## A figure's body has come (RoomOccupantsBodies.give_bodies()): one that came in before it now walks in.
func body_came(view: EntityView) -> void:
	var id: int = id_of(view)
	if id >= 0 and _entering.has(id):
		arrive(id, _entering[id])

## A figure just taken out of the room and not yet sent anywhere, called `name` as a line has it, which MUME's death
## line says is dead: it dies where it stands instead of leaving (RoomOccupantsDeparture.die_leaving()). Null when
## there is none.
func leaving_figure(name: String) -> EntityView:
	var named: String = match_name(name)
	for index: int in range(departing.size() - 1, -1, -1):
		var view: Variant = departing[index].get("view")
		if named in (departing[index].get("names", []) as Array) and is_instance_valid(view) and not (view as EntityView).is_queued_for_deletion():
			return view
	return null

func dying_departure(name: String) -> EntityView: return RoomOccupantsDeparture.die_leaving(self, name)

func cancel_unrouted_out(view: EntityView) -> void:
	for index: int in range(_unrouted.size() - 1, -1, -1):
		var walker: Dictionary = _unrouted[index]
		if walker.get("way") == "out" and walker.get("view") == view:
			walker["routed"] = true
			_unrouted.remove_at(index)

## Where the way out in `direction` is, in the world.
func way_point(direction: String) -> Vector3:
	return doors.get(direction, anchor)

# -- Which way people come and go ------------------------------------------------------------


static func movement_direction(element: Dictionary) -> String:
	var direction: String = XmlStream.attribute(element, "dir")
	if direction.is_empty():
		direction = str(element.get("direction", ""))
	direction = direction.to_lower()
	return direction if direction in ["north", "south", "east", "west", "up", "down"] else ""




## A name as the lines about coming and going are matched by: RoomChars.bare_name() -- no player
## asterisks, no leading article -- with group labels such as "(buh)" or "[K]" taken off first, in
## lower case, so that "*Buh* (buh)" in a line is "buh" as Room.Chars' "Buh" is.
static func match_name(given: String) -> String:
	var plain: String = group_label.sub(given, " ", true)
	plain = " ".join(plain.split(" ", false))
	return RoomChars.bare_name({"name": plain}).to_lower()

static func who(mob: Dictionary) -> String:
	return match_name(str(mob.get("name", "")))

func mob_of(id: int) -> Dictionary:
	return chars.occupants.get(id, {}) if chars != null else {}

static func face(view: EntityView, towards: Vector3) -> void:
	if towards.length() > 0.01:
		# A rider faces wherever its mount does; the mount is the one turned.
		mover(view).rotation.y = atan2(towards.x, towards.z)

## Where a slot stands, or -- with `radius` given -- the point on that same bearing at that
## distance, which is how an arrival and a departure share a slot's direction.
static func slot_offset(slot: int, radius: float = -1.0) -> Vector3:
	var index: int = clampi(slot, 0, SLOT_COUNT - 1)
	for ring: int in range(RING_SLOTS.size()):
		var count: int = RING_SLOTS[ring]
		if index < count:
			# Half a step of rotation per ring, so the rings interleave rather than lining
			# up into spokes.
			var angle: float = TAU * (float(index) + 0.5 * float(ring)) / float(count)
			var distance: float = RING_RADIUS[ring] if radius < 0.0 else radius
			return Vector3(sin(angle) * distance, 0.0, cos(angle) * distance)
		index -= count
	return Vector3.ZERO

## `natural` is what the catalogue says this kind of creature looks like, and is kept unless
## something about this individual matters more.
## Whether a figure wears the ring at its feet (the user, 2026-10-09: rings "only for figures that matter to you"): one
## fighting the player, or one MUME marks an ally or an enemy. A plain mob wears none; the group's, a follower's and the
## target's own rings are drawn apart (BodyMarks) and stay.
static func ring_matters(mob: Dictionary) -> bool:
	return RoomChars.fights_you(mob) or RoomChars.kind(mob) in [RoomChars.TYPE_ALLY, RoomChars.TYPE_ENEMY]

static func tint(mob: Dictionary, natural: Color) -> Color:
	if RoomChars.fights_you(mob):
		return HOSTILE_TINT
	match RoomChars.kind(mob):
		RoomChars.TYPE_ALLY:
			return ALLY_TINT
		RoomChars.TYPE_ENEMY:
			return ENEMY_TINT
		RoomChars.TYPE_NEUTRAL:
			return NEUTRAL_TINT
	if RoomChars.is_player(mob):
		return NEUTRAL_TINT
	return natural

static func title_colour(mob: Dictionary) -> Color:
	if RoomChars.fights_you(mob):
		return HOSTILE_TITLE
	match RoomChars.kind(mob):
		RoomChars.TYPE_ALLY:
			return ALLY_TITLE
		RoomChars.TYPE_ENEMY:
			return ENEMY_TITLE
		RoomChars.TYPE_NEUTRAL:
			return NEUTRAL_TITLE
	return NEUTRAL_TITLE if RoomChars.is_player(mob) else MOB_TITLE
