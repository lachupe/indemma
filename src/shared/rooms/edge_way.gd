class_name EdgeWay
extends RefCounted
## One exit's transition, owned once per undirected edge (FEAT.142 package 1, FEAT.141; the study's ADVICE.md §4.1 and
## CONCEPT.md §4.5 in indemma-knowledge proposals/exits-openings-2026-10-28/): what closes each room's face of the edge,
## how the way passes, what opens in the closure, the door and its look, the words' doorway, the Portal, what the player
## must find, and where each of these came from. EdgeWays computes it, once per edge and layout, from what today's
## deciders say; both rooms of the edge get this same object.
##
## Read-only (package 1): no builder reads it yet. tools/edge_ways_census.gd lays it beside what each builder decides
## for its own face today, and the room dossier shows it ("Edges").
##
## Faces: `a` is the room of the two that sorts first (naturalnocasecmp_to(), as EdgeRules.door_called() picks the
## name), `b` the other; `dir_a` is a's direction to b, `dir_b` b's back to a. For a way up or down the faces have no
## closure (a hatch, a stair: RoomWays decides those; `way` holds its answer).

## The edge's key: "a:dir_a|b:dir_b" ("a:dir_a|" for a way that leads off the map).
var key: String = ""
var a: String = ""
var b: String = ""
var dir_a: String = ""
var dir_b: String = ""
## Which faces have an exit of their own on this edge (a two-way exit has both).
var exit_a: bool = false
var exit_b: bool = false
## What closes each face where nothing passes, as today's side owner says it (MapPresentation.boundary() of the face:
## its kind, opening, door, mouth, named, bank, sea; EdgeRules.accent_at() for a dressed rock or hedge side; the
## path the side is drawn on, "land" (the land's border, BarrierOpening) or "bands" (RoomBands, ACCENT_GAP)), and
## the words' named opening (MapPresentation.named_opening()). {} for a way up or down.
var closure_a: Dictionary = {}
var closure_b: Dictionary = {}
## How the way passes: level | climb | water | into-space | vertical | none.
var passage: String = "none"
## The opening in the closure, EdgeRules.kind_of() on the edge (portal, hidden, door, arch, ford, gate, gateway,
## stile, cleft, gap); "open" a way with no barrier and no door (shared floor, a town's open side), "" nothing passes.
var way_kind: String = ""
## The door, or {}: flags (both faces, MapPresentation.side_door_flags()), names [a's, b's] (door_name()), called (the
## one name both rooms hang, EdgeRules.door_called()), family (door_family() of it), look (MapPresentation.door_look(),
## asked ONCE here, of face a), secret (MapPresentation.secret_door()), cover (EdgeRules.cover_of() of the look and
## the name, for a hidden one).
var door: Dictionary = {}
## The words' doorway on the edge (RoomProps.DOORWAY_KINDS: an archway, a portcullis), or {}: kind, look (its
## appearance), room (whose words), dropped (MapOverlay.place_draws_doorway(): a Portal's model draws it), loose_arch
## (neither face is closed and no Portal: the arch stands in nothing, FEAT.97 kind 1-3), with_door (the exit's door
## draws a doorway too).
var doorway_prop: Dictionary = {}
## The Portal at the edge, or {}: face, space, look, icon, model, by (MapLayout.portals_from()).
var portal: Dictionary = {}
## The arch an open way's words name (FEAT.217, the edge bake's EdgeWays.lay_looks(): DoorLook.arch_of()): kind (ruin, timber, elven_open,
## kit, growth), kit, bars, face, by; {} for none.
var arch: Dictionary = {}
## A legend home's way (FEAT.217, lay_looks()): face, doorway (its words make it an open doorway), by; {} for no home's way.
var home: Dictionary = {}
## A way up or down: RoomWays.way_of() of face a (kind, material, origin), or {}.
var way: Dictionary = {}
## What the player must find before the edge shows: secret (a hidden door: DOOR and HIDDEN), hidden (HIDDEN on either
## face). Whether this player found it is the profile's (DiscoveryPolicy), not the layout's.
var discovery: Dictionary = {}
## One-way: an exit on one face only, the way back leading elsewhere or nowhere.
var one_way: bool = false
## The one-way's kind (OneWayKind.KINDS: slide-or-slope, drop-or-ledge, climb-one-side, water-current, trapdoor-or-chute,
## portal-or-magic, guarded-or-door, growth-closes-behind, silent, maze, ...), "" for a way both ways (FEAT.158).
var one_way_kind: String = ""
## The face the one-way leaves from ("a" or "b"), "" for a way both ways.
var high_face: String = ""
## The sentence of the leaving room's text that names the way (the cue to the kind), "" where none does.
var cue: String = ""
## "<class of a>><class of b>/<passage>", the classes of tools/exits_census.py's group() (water, under, indoors, city,
## land, underwater, other): the key the transition pieces will be chosen by (CONCEPT.md §1.4).
var class_pair: String = ""
## Per field, what said it: the function and the face asked, the words, the layer.
var evidence: Dictionary = {}
## The edge's kind (closed | open | opening | drawn | vertical | void), decided once by kind_from() and, since P1.1,
## baked (bake/steps/bake_edges.gd -> data/world/edges.json.gz). `kind_by` says which rule held. `through`: a through-way (R2).
var kind: String = ""
var kind_by: String = ""
var through: bool = false
## A closed side with one face (no `b`) that a room of the drawn layout touches all the same (MapLayout.beside()): that room, whose own
## face across is another record's (several narrow rooms against one wide side, or its side holds a way elsewhere). The side is
## joined to it, never "nothing across" (route A of the land faces, 2026-11-29: the bake composes it with both rooms,
## bake/side_compose.py faces_of()). "" where nobody is drawn beside the face.
var beside: String = ""
## FIX.833 (Fable, 2026-12-03: every exit of the map is exactly one way record naming its far room, fact `exit.record`): a record of one face
## whose exit is its own: `far` the room it leads to (far_of() reads it of a pair too), `bent` where the far room's
## face across is not this exit's mirror (it leads elsewhere, or another room's way holds it), `loop` where it leads back into its own room,
## `unmapped` where it leads to no room of the map (the one VOID with an exit), `also` the further rooms an exit with several leads to.
var far: String = ""
var bent: bool = false
var loop: bool = false
var unmapped: bool = false
var also: PackedStringArray = []
## r8a (FIX.793): the kit facts KitFace.annotate() gave the edge (KitFace.ANNOTATED: its faces' `kit_a`/`kit_b`, its `side_kit`, the `doorway`
## that stands in its way through), and whether they are given (`annotated`): a baked file's edge carries the edge bake's (from_dict()); a
## record made live gets them once from KitFace.side_record(). Read by KitFace.side_record() alone, never decided again.
var kit_facts: Dictionary = {}
var annotated: bool = false

## -- The kind (borders design §1, slice P1.1) --------------------------------------------------------------------------------
## The one function that says what a side is, in the design's order, the first that holds winning. Pure: it reads a plain
## dictionary of facts (EdgeWays gathers them), so the rule is tested on made-up facts and the bake and the client cannot decide
## it twice.
##   1. a hand layer ("hand": "none" switches the side's border off, "closed" stands it)  -> OPEN | CLOSED
##   2. a way up or down ("vertical")                                                      -> VERTICAL
##   3. a Portal's way in or a legend home ("drawn")                                       -> DRAWN
##   4. no destination, a fall ("void")                                                    -> VOID
##   5. a through-way ("through": a ROAD, water, RANDOM or open-space exit, FEAT.155/R2)  -> OPEN
##   6. a door, a named opening, a doorway prop, a ford or an enclosure the words name ("opening") -> OPENING
##   7. any other exit ("exit")                                                            -> OPEN
##   8. no exit                                                                            -> CLOSED
## `through` is the rule R2 predicate: a way through open ground that nobody named a barrier or a door on. EdgeWays sets it so;
## a door, a named opening, a ford or a hidden door on the side keeps the side an OPENING.

const CLOSED: String = "closed"
const OPEN: String = "open"
const OPENING: String = "opening"
const DRAWN: String = "drawn"
const VERTICAL: String = "vertical"
const VOID: String = "void"
const KINDS: Array[String] = [CLOSED, OPEN, OPENING, DRAWN, VERTICAL, VOID]

## {"kind", "by"} of the facts: hand ("", "none", "closed"), vertical, drawn, void, through, opening, exit (bools).
static func kind_from(facts: Dictionary) -> Dictionary:
	var hand: String = str(facts.get("hand", ""))
	if hand == "none":
		return {"kind": OPEN, "by": "hand layer: border off"}
	if hand == "closed":
		return {"kind": CLOSED, "by": "hand layer: border stood"}
	if bool(facts.get("vertical", false)):
		return {"kind": VERTICAL, "by": "a way up or down"}
	if bool(facts.get("drawn", false)):
		return {"kind": DRAWN, "by": "a Portal's way in"}
	if bool(facts.get("void", false)):
		return {"kind": VOID, "by": "no destination"}
	if bool(facts.get("through", false)):
		return {"kind": OPEN, "by": "through-way (R2)"}
	if bool(facts.get("opening", false)):
		return {"kind": OPENING, "by": "door, named opening, doorway, ford or named enclosure"}
	if bool(facts.get("exit", false)):
		return {"kind": OPEN, "by": "exit with nothing on the line"}
	return {"kind": CLOSED, "by": "no exit"}

## The record as plain data: for the census, the dossier and the tests' comparisons.
func to_dict() -> Dictionary:
	return {"key": key, "a": a, "b": b, "dir_a": dir_a, "dir_b": dir_b, "exit_a": exit_a, "exit_b": exit_b,
		"closure_a": closure_a, "closure_b": closure_b, "passage": passage, "way_kind": way_kind, "door": door,
		"doorway_prop": doorway_prop, "portal": portal, "arch": arch, "home": home, "way": way, "discovery": discovery, "one_way": one_way,
		"one_way_kind": one_way_kind, "high_face": high_face, "cue": cue, "class_pair": class_pair, "evidence": evidence,
		"kind": kind, "kind_by": kind_by, "through": through}.merged({"beside": beside} if not beside.is_empty() else {}) \
		.merged({"far": far, "bent": bent, "loop": loop} if not far.is_empty() else {}).merged({"unmapped": true} if unmapped else {}) \
		.merged({"also": Array(also)} if not also.is_empty() else {})

## The record made from to_dict()'s data (the baked file's edge).
static func from_dict(data: Dictionary) -> EdgeWay:
	var edge := EdgeWay.new()
	edge.key = str(data.get("key", ""))
	edge.a = str(data.get("a", ""))
	edge.b = str(data.get("b", ""))
	edge.dir_a = str(data.get("dir_a", ""))
	edge.dir_b = str(data.get("dir_b", ""))
	edge.exit_a = bool(data.get("exit_a", false))
	edge.exit_b = bool(data.get("exit_b", false))
	edge.closure_a = data.get("closure_a", {})
	edge.closure_b = data.get("closure_b", {})
	edge.passage = str(data.get("passage", "none"))
	edge.way_kind = str(data.get("way_kind", ""))
	edge.door = data.get("door", {})
	edge.doorway_prop = data.get("doorway_prop", {})
	edge.portal = data.get("portal", {})
	edge.arch = data.get("arch", {})
	edge.home = data.get("home", {})
	edge.way = data.get("way", {})
	edge.discovery = data.get("discovery", {})
	edge.one_way = bool(data.get("one_way", false))
	edge.one_way_kind = str(data.get("one_way_kind", ""))
	edge.high_face = str(data.get("high_face", ""))
	edge.cue = str(data.get("cue", ""))
	edge.class_pair = str(data.get("class_pair", ""))
	edge.evidence = data.get("evidence", {})
	edge.kind = str(data.get("kind", ""))
	edge.kind_by = str(data.get("kind_by", ""))
	edge.through = bool(data.get("through", false))
	edge.beside = str(data.get("beside", ""))
	edge.far = str(data.get("far", ""))
	edge.bent = bool(data.get("bent", false))
	edge.loop = bool(data.get("loop", false))
	edge.unmapped = bool(data.get("unmapped", false))
	edge.also = PackedStringArray(data.get("also", []))
	# The edge bake annotated every edge it wrote (bake/steps/bake_edges.gd, a patch's too): its kit facts are the record's, read as they are.
	for field: String in KitFace.ANNOTATED:
		if data.has(field):
			edge.kit_facts[field] = data[field]
	edge.annotated = true
	return edge

## The room face `id`'s exit on this record leads to ("" for none): `b` of a pair whose face a is `id` and leads there, `a` of one whose face b
## is, a one-face record's `far`.
func far_of(id: String) -> String:
	if id == a and exit_a:
		return far if b.is_empty() else b
	if id == b and exit_b:
		return a
	return ""

## The face of room `id` ("a" or "b"), "" for neither.
func face_of(id: String) -> String:
	if id == a:
		return "a"
	if id == b:
		return "b"
	return ""

## The closure of room `id`'s face.
func closure_of(id: String) -> Dictionary:
	return closure_a if id == a else (closure_b if id == b else {})

## Whether a face is closed: something stands across it where nothing passes (a wall, rock, a hedge, a fence).
static func closed(closure: Dictionary) -> bool:
	return not closure.is_empty() and str(closure.get("kind", "none")) != "none"

## This edge's record in a baked table (`baked`: "room:dir" -> EdgeWay), whose looks a record made live carries
## (EdgeWays._carry_looks()): the one of the same two faces; where a way leads to two rooms (117097 east to 117094 and
## 117096, Bree's way in) the bake may have paired a face with the other room, so then the one at either face that holds
## a portal, else the first there is. FIX.601: the record at face `a` was taken, 117094's own west way with no `piece`,
## and Bree's way in stood as a hut or a waymark by which face was asked first; the frame cache kept the other.
func baked_in(baked: Dictionary) -> EdgeWay:
	var found: Array[EdgeWay] = []
	for key: String in [a + ":" + dir_a, b + ":" + dir_b]:
		if baked.get(key) is EdgeWay:
			found.append(baked[key])
	for held: EdgeWay in found:
		if (held.a == a and held.b == b) or (held.a == b and held.b == a):
			return held
	for held: EdgeWay in found:
		if not held.portal.is_empty():
			return held
	return found[0] if not found.is_empty() else null
