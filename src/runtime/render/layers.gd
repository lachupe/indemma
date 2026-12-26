class_name RenderLayers
extends RefCounted

# The visual layers and node groups the light reads the drawn world by (docs/current/architecture.md, "Core services").
# They were MapLighting's, and the room view and the instance's surround reached into MapLighting for them,
# which tied the drawing to the light both ways. They are here so that what draws and what lights share a leaf;
# MapLighting keeps aliases of the same names until its callers are repointed.

## The visual layer everything standing under rock is drawn on (set_rock()): the rooms under rock, and
## the people in the room the character stands in when that is one. At a cave's mouth the sun keeps its
## strength for the world outside -- "It is bright day outside" -- and leaves out this layer, which
## MapLighting's `rock_sun` lights instead as the sun lit it before: fading out as the character goes in
## under the rock. Everywhere else the two are the same light and the sun lights every layer, shadows and all.
const ROCK_LAYER: int = 1 << 10
## The visual layer the ground outside is drawn on in an instance (InstanceSurround): the land past a
## house's door, round an open hall of Moria, past a cave's way out. The character may stand under a roof
## or rock, whose light is dim, and that ground was lit as the room was -- "a flat grey-green haze where
## you cannot tell ground from fog" -- so MapLighting's `open_sun_light` and `open_fill_light` light this
## layer with what the open sky gives over what the character's sky does.
const OUTSIDE_LAYER: int = 1 << 11
const EVERY_LAYER: int = (1 << 20) - 1
## The layer of what is in the tree and visible but left undrawn (MapHorizon.apply_land_over()): over the twenty layers
## a camera draws by default, so no camera draws it, and inside the thirty-two a light lights by default, so every omni
## and spot light still "sees" it. Never layers 0 for this: Godot 4.7 pairs a geometry with a light only while their
## masks meet, and does not unpair them when the geometry's layers change under Forward+ (#121989, fixed in 4.8), so a
## geometry taken off every layer while a light reached it stayed in that light's list, and the light said "BUG,
## indexing did not unpair geometries from light" twice when it left the tree (the lantern, as the game closed).
const UNDRAWN_LAYER: int = 1 << 20
const PAINTED_ROCK_LAYER: int = 1 << 21
## The sun's shadow_caster_mask while it has any strength, which is the renderer's own default
## (MapLighting.apply()). Kept on every renderer: a sun at no strength casting from no layer saves its
## shadow pass wherever it is drawn.
const EVERY_CASTER: int = 0xFFFFFFFF
## The group every room's lamp joins, so that the light can fade the lamps by distance (MapLighting's
## LAMP_NEAR and LAMP_FAR say why).
const LAMP_GROUP: StringName = &"map_room_lamps"

## Puts `node` and everything drawn under it on the rock's layer, or back on the ordinary one: whatever
## stands under rock, which the sun leaves to MapLighting's `rock_sun` at a cave's mouth.
static func set_rock(node: Node, on: bool) -> void:
	var wanted: int = ROCK_LAYER if on else 1
	var drawn: Array[Node] = node.find_children("*", "GeometryInstance3D", true, false)
	if node is GeometryInstance3D:
		drawn.append(node)
	for part: Node in drawn:
		var shape := part as GeometryInstance3D
		if shape.layers != wanted:
			shape.layers = wanted
