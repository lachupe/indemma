class_name IceCoat
extends RefCounted
## The ice of the chasm of Unqalome (TODO FEAT.50; the user, 2026-10-16: "it is icy space. Everything should be either
## ice, or covered in ice. Ground is slippery etc. ... We probably need some sort of special coating / shader running
## here. The deeper the more ice there is.").
##
## A coat, not a new shape: the rooms keep FEAT.16's faces and the map edits of 2026-10-15, and each of their drawn
## pieces -- rock faces, floor, the curtains between the levels (ShaftLiner), props, ways -- gets the ice shader as
## its overlay pass (GeometryInstance3D.material_overlay, shaders/ice_coat.gdshader): Forward+ and Compatibility
## alike. The mobs standing in a room (RoomMobs) and the labels are left alone; a piece that already has an overlay of
## its own keeps it.
##
## Which rooms: every room of the space the chasm is in (the user's look, 2026-10-16: "whole space, but gradually.
## lower rooms most icy, upper rooms only a bit"; the space of Top of the Chasm). How much: by depth, from the space's
## highest floor down to the chasm's floor (the Ice Mound) and below; the words of a few rooms win where they say more
## or less (WORDS). A coat, never a sheet: frost on tops and edges, thin streaks, glossy floor patches, the rock and the
## props showing through (the first coat, all one opaque blue-grey, read "fully glaciar styled").

const SHADER: Shader = preload("res://src/runtime/world/shaders/ice_coat.gdshader")

## What a room's words say of its ice, over the depth's share (rooms not named here: the depth alone):
##   "iced"   -- the floor or the walls are ice by its words ("covered with ice", "coated with ice", "slippery");
##   "solid"  -- made of ice, or buried in it ("a mound of ice", "composed of solid ice", "turned into ice");
##   "spared" -- the words keep the ice out (the crypt, "preserved from the flow of ice"): a frost, no more;
##   "warm"   -- the words say it is sheltered from the cold ("somewhat warm"): a touch of frost at most.
const KINDS: Array[String] = ["iced", "solid", "spared", "warm"]
## The least an "iced" room gets; the most a "spared" and a "warm" one do.
const ICED_LEAST: float = 0.7
const SPARED_MOST: float = 0.25
const WARM_MOST: float = 0.1
## The coat at the space's highest floor and at the chasm's floor; between, by the room's height.
const TOP_AMOUNT: float = 0.1
const FLOOR_AMOUNT: float = 1.0
## The room whose space is iced (Top of the Chasm), and the chasm's floor, where the coat is at its fullest.
const SPACE_KEY: String = "mume:15398628"
const FLOOR_KEY: String = "mume:9049025"

## The rooms whose words win, by overlay key (a MUME id, or the map's id for a room without one). The words are quoted
## in docs/tasks/backlog/features/FEAT.50.md.
const WORDS: Dictionary = {
	"mume:2010589": "iced",    # Chasm Trail (60819): "covered with ice making movement very difficult"
	"mume:7122024": "iced",    # Frozen Waterfall (60235): "stalactites of ice ... the icy floor beneath you"
	"mume:6704734": "iced",    # Dry Stream (60236): "the remainder of the trail is coated with ice"
	"mume:8368279": "solid",   # Silhouettes on the Trail (60220): "packed in a crust of ice ... turned into ice"
	"mume:9049025": "solid",   # Ice Mound (60221): "The trail comes to a sudden end at a mound of ice"
	"60814": "solid",          # Silhouettes on the Trail (under the crypt): as 60220
	"mume:1450601": "spared",  # Crypt Entrance (60222): "preserved from the flow of ice"; "A frosty mist forms"
	"mume:4016555": "iced",    # Cavern (60203): "it begins to freeze, making the floor very slippery"
	"mume:5378584": "iced",    # Cavern (60204): "very narrow and slick"
	"mume:9533089": "iced",    # Tight Cavern Pit (60205): "its walls coated with ice"
	"mume:4226750": "iced",    # Rounded Tunnel (60206): "The floor, covered by ice ... is very slick"
	"mume:14417797": "iced",   # Opening in Rounded Tunnel (60207): "made slippery by a thin pellicle of ice"
	"mume:1015797": "solid",   # Icy Chamber (60811): "This room is composed of solid ice"
	"mume:5335164": "warm",    # Cavern (60202): "somewhat warm, sheltered from the cold"
	"mume:990920": "warm",     # Cavern (60810): "the warmth itself may very well be the lack of coldness"
	"mume:11629300": "warm",   # Dark Cavern (60828): "insulated from the cold ... one could almost call this place warm"
}

## The coat's amounts go in steps of STEP: a material each, shared by the rooms (MaterialLibrary.shaded_with()).
const STEP: float = 0.05
## The view's meta that holds its amount.
const META: StringName = &"ice_coat"

## The space whose rooms are iced (that of Top of the Chasm), or "" where the map has no such room.
static func space_of(catalogue: MapCatalogue) -> StringName:
	if catalogue == null or catalogue.layout == null:
		return &""
	var top: String = SpaceNesting.resolve_key(catalogue.layout, SPACE_KEY)
	return catalogue.layout.frame_of(top) if not top.is_empty() else &""

## What a room's words say of its ice (KINDS), or "" for a room of the depth alone, or of no ice.
static func kind_of(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or catalogue.layout == null or not catalogue.rooms.has(id):
		return ""
	return str(WORDS.get(SpaceNesting.key_of(catalogue.layout, id), ""))

## How much ice a room has, 0 to 1 (0 for a room outside the space): by its height between the space's highest floor
## and the chasm's floor, then by its words.
static func amount_of(catalogue: MapCatalogue, id: String) -> float:
	if catalogue == null or catalogue.layout == null or not catalogue.rooms.has(id):
		return 0.0
	var layout: MapLayout = catalogue.layout
	var space: StringName = space_of(catalogue)
	if space.is_empty() or space == MapLayout.WORLD or layout.frame_of(id) != space:
		return 0.0
	var kind: String = kind_of(catalogue, id)
	if kind == "solid":
		return FLOOR_AMOUNT
	var top: float = -INF
	for member: String in SpaceNesting.members_of(layout, space):
		top = maxf(top, layout.ground.stand_height(member))
	var floor_id: String = SpaceNesting.resolve_key(layout, FLOOR_KEY)
	var bottom: float = layout.ground.stand_height(floor_id) if not floor_id.is_empty() else top - 1.0
	var depth: float = clampf((top - layout.ground.stand_height(id)) / maxf(top - bottom, 0.01), 0.0, 1.0)
	var amount: float = lerpf(TOP_AMOUNT, FLOOR_AMOUNT, depth)
	if kind == "iced":
		amount = maxf(amount, ICED_LEAST)
	elif kind == "spared":
		amount = minf(amount, SPARED_MOST)
	elif kind == "warm":
		amount = minf(amount, WARM_MOST)
	return maxf(snappedf(amount, STEP), STEP)

## The coat's material for an amount (amount_of()).
static func material(amount: float) -> ShaderMaterial:
	return MaterialLibrary.shaded_with(SHADER, {"amount": snappedf(clampf(amount, 0.0, 1.0), STEP)})

## Coats every drawn piece of a room of the space (a no-op for any other), once the room is built with its props
## (MapWindow.make_room()). The amount is kept on the view (meta "ice_coat"), for again() and the tests.
static func coat(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if view == null or view.id.is_empty():
		return
	var amount: float = amount_of(catalogue, view.id)
	if amount <= 0.0:
		return
	view.set_meta(META, amount)
	again(view)

## Coats what was laid in a coated room since (RoomPlans.finish(): the bands and the skirt a worker made); the view no
## longer holds its map then, so the amount is the one coat() kept.
static func again(view: MapRoomView) -> void:
	if view == null or not view.has_meta(META):
		return
	_coat_under(view, material(float(view.get_meta(META))))

## The holder of a room's mobs (RoomMobs.GROUP_NAME, of the world's layer above this one).
const MOBS_GROUP: String = "Mobs"

static func _coat_under(node: Node, over: ShaderMaterial) -> void:
	for child: Node in node.get_children():
		# The mobs of the room, its labels and marks: not the room's.
		if str(child.name) == MOBS_GROUP or child is Label3D or child is SpriteBase3D:
			continue
		var shape := child as GeometryInstance3D
		if shape != null and shape.material_overlay == null:
			shape.material_overlay = over
		_coat_under(child, over)

## Whether a piece wears the coat (for the tests).
static func coated(shape: GeometryInstance3D) -> bool:
	var over := shape.material_overlay as ShaderMaterial
	return over != null and over.shader == SHADER
