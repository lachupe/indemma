class_name BodyView
extends RefCounted

# Where the player's body stands and what the eyes look at (ARCH.17): the one writer of the four
# values every controller used to assign on the explorer (`explorer.current =`, `.body_room =`,
# `.body_confirmed =`, `.peeking =`). The explorer exposes them read-only (map_explorer.gd), so a
# write that bypasses this owner does not compile. It only holds and changes the values; the work a
# change brings (the light, the minimap, the room panel, the body's look) stays with the caller
# (Navigator.view_room, SessionController.update_body_look), as it did.

## The room being looked at: what is built in detail, lit, named in the room panel and centred on the
## minimap. The same room as the body's except while a ghost is out looking around.
var current: String:
	get: return _current
## Where the player's body stands. MMapper's confirmed position while a session is attached, and the
## explorer's own steps while none is.
var body_room: String:
	get: return _body_room
## True while body_room is MMapper's word for where the player is. The body is drawn solid then and
## with no session attached, and as a spirit while a session is attached that has not said where the
## player is, or after the explorer's own move there.
var body_confirmed: bool:
	get: return _body_confirmed
## How the body's room is known while a session is attached (ADR 0176, MapMatch.place()): "confirmed" (MUME named it:
## body_confirmed), "tracked" (the built-in core's position sync: the one room that fits since), "guess" (several fit:
## the best shown, as a spirit), or "" (the explorer's own step, or nothing known). Only "confirmed" makes lasting
## records (visits, the profile, the corpse's room, doors learnt): they read body_confirmed.
var body_how: String:
	get: return _body_how
## True while Alt holds a ghost away from the body.
var peeking: bool:
	get: return _peeking

var _current: String = ""
var _body_room: String = ""
var _body_confirmed: bool = false
var _body_how: String = ""
var _peeking: bool = false

## The eyes move to `id` (the caller lights it and moves the panel and the minimap).
func view(id: String) -> void:
	_current = id

## The body stands in `id`.
func stand(id: String) -> void:
	_body_room = id

## Whether body_room is MMapper's word.
func confirm_body(confirmed: bool) -> void:
	_body_confirmed = confirmed
	_body_how = "confirmed" if confirmed else ""

## How the position sync knows body_room (body_how's words); body_confirmed only for "confirmed".
func place_synced(how: String) -> void:
	_body_confirmed = how == "confirmed"
	_body_how = how

## Whether the body stands where the game says the character is: MUME named the room, or the sync tracks one room
## since. Drawn solid then, and the room's people and things are this room's (Navigator.body_observed()).
func body_placed() -> bool:
	return _body_confirmed or _body_how == "tracked"

## A ghost leaves the body (Alt) or comes back.
func set_peeking(value: bool) -> void:
	_peeking = value

## A map is being loaded: the eyes and the body are nowhere, the ghost is in.
func forget() -> void:
	_peeking = false
	_current = ""
	_body_room = ""
