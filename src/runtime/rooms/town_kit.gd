class_name TownKit
extends RefCounted

# Semantic access to the built world: houses, fences, town walls and the things a
# settlement leaves standing in the street.
#
# The third kit, beside CaveKit underground and NatureKit outdoors, and it fills the gap
# both of them left. A town was a floor with a dressed wall around it, because no pack in
# the project contained a building. Room code asks for a "cottage" or a "well"; nothing
# outside this file knows the pack or the file name.
#
# Two things differ from the other kits and are handled here rather than by the caller:
#
# Each model ships three levels of detail as sibling meshes named `_LOD0`, `_LOD1` and
# `_LOD2`, all at the origin. Instancing the scene as it comes stacks all three in the same
# space. A room takes one, and by default the middle one: the town hall's finest is fifty
# thousand vertices and a neighbourhood holds a hundred rooms.
#
# The pack drives every object from one shared palette texture, but its own FBX files name
# a colour sheet that is not the one it ships, so most materials import flat white. The
# texture is therefore bound here, once, and every piece is drawn through the palette from
# it -- which is also what puts a Bree street in the same colours as the fields outside it.
#
# Source: EmacEArt "Slavic World Free" (Maciej EmacArt). Free for use in a project,
# including commercially; redistributing the assets themselves is not allowed, so the pack
# is installed rather than committed. See data/asset-provenance.json and README.

const ROOT: String = "res://assets/emaceart/models/%s.fbx"

## The one texture every object's UVs index into.
const PALETTE_TEXTURE: String = "res://assets/emaceart/EA03_FREE_Slavica.png"

## Which level of detail a room uses. LOD0 exists for close-up work this map never does.
const DETAIL: String = "LOD1"

## Semantic name -> the file that expresses it and the piece's own size, measured from the
## chosen level of detail. `base` is where its lowest point sits relative to its origin,
## which is what lets a piece be stood on the ground rather than through it.
##
## `face` is the yaw that turns the piece's front towards +Z, and it is read off a render
## rather than guessed: the models do not agree on which way they were built. A barn shows
## its long side along Z and needs none; the lean-to has its door on -X and needs a quarter
## turn. Getting this wrong gives a street of houses showing their back walls, which is
## the same mistake the cave pieces cost two rounds to find.
const PIECES: Dictionary = {
	# Buildings, smallest first. A room's closed side takes one of these as its frontage.
	"hovel": {"file": "EA03_Village_AnimalBreeding_Hovel_01a", "width": 2.22, "depth": 2.35, "height": 2.21, "base": 0.00},
	"outhouse": {"file": "EA03_Village_OutBuilding_Convenience_01a", "width": 2.64, "depth": 2.91, "height": 4.76, "base": -0.02},
	"woodshed": {"file": "EA03_Village_OutBuilding_WoodRoof_01b", "width": 5.18, "depth": 3.21, "height": 4.16, "base": 0.00},
	"cubby": {"file": "EA03_Village_OutBuilding_Cubby_01d", "width": 8.98, "depth": 7.35, "height": 8.09, "base": -0.03},
	"house": {"file": "EA03_Village_OutBuilding_PentHouse_01a", "width": 10.37, "depth": 9.26, "height": 8.82, "base": 0.00, "face": 90.0},
	"cottage": {"file": "EA03_Village_OutBuilding_Shed_01a", "width": 11.14, "depth": 8.06, "height": 7.38, "base": 0.00},
	"cottage_long": {"file": "EA03_Village_OutBuilding_Shed_03b", "width": 24.46, "depth": 15.45, "height": 9.51, "base": 0.00, "face": 90.0},
	"tower": {"file": "EA03_Village_Tover_01a", "width": 8.12, "depth": 8.80, "height": 10.85, "base": -0.50},
	"hall": {"file": "EA03_Town_Building_Administrative _01a", "width": 20.65, "depth": 11.90, "height": 11.28, "base": -0.36},
	# Two-storey cottages of our own (Meshy community models, the user's imports of 2026-10-10: "a few more 2 storey
	# cottages"), drawn in their own textures; their front is the file's +Z.
	"meshy_cozy_cottage": {"path": "res://assets/town/meshy-mannish/Cozy_Cottage.glb", "own": true, "width": 1.9, "depth": 1.2, "height": 1.36, "base": 0.0},
	"meshy_timbered_house": {"path": "res://assets/town/meshy-mannish/Timbered_House.glb", "own": true, "width": 1.9, "depth": 1.9, "height": 1.87, "base": 0.0},
	# Enclosure, in rising order of how much someone meant it.
	"fence_wattle": {"file": "EA03_Village_Fence_01a", "width": 5.19, "depth": 0.26, "height": 1.76, "base": 0.00, "turned": true},
	"fence_plank": {"file": "EA03_Fence_Plank_02a", "width": 4.00, "depth": 0.28, "height": 3.04, "base": 0.00},
	"fence_plank_gap": {"file": "EA03_Fence_Plank_02c", "width": 4.00, "depth": 0.47, "height": 3.05, "base": -0.01},
	"fence_cobble": {"file": "EA03_Fence_Cobble_01a", "width": 3.80, "depth": 0.78, "height": 1.64, "base": 0.00},
	"fence_cobble_end": {"file": "EA03_Fence_Cobble_End_01a", "width": 1.42, "depth": 1.55, "height": 2.29, "base": 0.01},
	"wall_stone": {"file": "EA03_Fence_Wall_01b", "width": 5.01, "depth": 1.72, "height": 3.56, "base": 0.01},
	"wall_post": {"file": "EA03_Fence_Wall_01d", "width": 1.50, "depth": 1.60, "height": 3.54, "base": 0.00},
	"wall_gate": {"file": "EA03_Fence_WallGate_01a", "width": 4.97, "depth": 1.72, "height": 4.88, "base": 0.00},
	"rock_gate": {"file": "EA03_Fence_RockGate_01a", "width": 4.34, "depth": 1.53, "height": 3.65, "base": -0.01},
	# What a settlement leaves lying about.
	"well": {"file": "EA03_Prop_Village_Whell_01d", "width": 5.58, "depth": 4.70, "height": 4.93, "base": 0.00},
	"shrine": {"file": "EA03_Prop_Sign_Chapel_01", "width": 1.95, "depth": 1.78, "height": 4.01, "base": 0.00},
	"firewood": {"file": "EA03_Items_House_Firewood_01a", "width": 3.50, "depth": 1.20, "height": 2.36, "base": 0.00},
	"cart": {"file": "EA03_Prop_Forester_wooden_01d", "width": 2.17, "depth": 1.58, "height": 0.64, "base": 0.00},
	"bench": {"file": "EA03_Prop_Town_Bench_01a", "width": 1.36, "depth": 0.50, "height": 0.42, "base": 0.00, "turned": true},
	"chest": {"file": "EA03_Prop_Container_Chest_02a", "width": 1.69, "depth": 0.95, "height": 0.70, "base": 0.00},
	"ladder": {"file": "EA03_Prop_Village_Ladder_02a", "width": 0.86, "depth": 0.17, "height": 2.03, "base": 0.00},
	"chopping_block": {"file": "EA03_Prop_Tool_Stump_02a", "width": 0.91, "depth": 0.61, "height": 1.23, "base": 0.00},
	"town_crate": {"file": "EA03_Prop_Container_Crate_01a", "width": 0.87, "depth": 0.81, "height": 0.64, "base": 0.00},
	"town_crates": {"file": "EA03_Prop_Container_Crate_03a", "width": 0.87, "depth": 0.82, "height": 0.74, "base": 0.00},
	"town_basket": {"file": "EA03_Prop_Container_Basket_01a", "width": 0.47, "depth": 0.47, "height": 0.46, "base": 0.00},
	"town_sack": {"file": "EA03_Prop_Container_Bag_02a", "width": 0.81, "depth": 0.62, "height": 0.72, "base": -0.05},
	"hay_bale": {"file": "EA03_Prop_Container_Bale_01a", "width": 0.36, "depth": 0.60, "height": 0.37, "base": 0.00},
	"pier": {"file": "EA03_Prop_Pier_03d", "width": 6.60, "depth": 2.56, "height": 2.49, "base": 0.01},
	# A black cauldron of red soup on three stub legs (the `cauldron` room prop, TODO 3.10); built from primitives
	# (RoomObjectView "cauldron") where the pack is not installed.
	"cauldron": {"file": "EA_Items_House_cauldron_soup_01a", "width": 0.53, "depth": 0.47, "height": 0.43, "base": 0.00},
}

const MESH_KEY: String = "town|"
static var _source: StandardMaterial3D = null

## True when the pack is installed. It is licensed for use but not for redistribution, so
## it is not in the repository and a checkout without it must still build a town -- as
## dressed stone, the way one was built before this kit existed.
static func available() -> bool:
	return ResourceLoader.exists(path_of("cottage")) and ResourceLoader.exists(PALETTE_TEXTURE)

static func has(piece: String) -> bool:
	return PIECES.has(piece)

static func path_of(piece: String) -> String:
	var entry: Dictionary = PIECES.get(piece, {})
	if entry.has("path"):
		return str(entry["path"])
	return "" if entry.is_empty() else ROOT % entry["file"]

## True for a piece drawn with its own texture rather than through the pack's palette (a piece of our own, "own").
static func own_material(piece: String) -> bool:
	return bool(PIECES.get(piece, {}).get("own", false))


static func width_of(piece: String) -> float:
	return float(PIECES.get(piece, {}).get("width", 1.0))

static func depth_of(piece: String) -> float:
	return float(PIECES.get(piece, {}).get("depth", 1.0))

static func height_of(piece: String) -> float:
	return float(PIECES.get(piece, {}).get("height", 1.0))

## How far below its own origin a piece reaches, so it can be set on the ground.
static func base_of(piece: String) -> float:
	return float(PIECES.get(piece, {}).get("base", 0.0))

## The yaw that turns a piece so its front looks along +Z and its width runs along X.
##
## Recorded per piece because the models disagree: `width` and `depth` above are already
## stated in those turned axes, so everything a room places can be treated the same way.
static func facing(piece: String) -> float:
	var entry: Dictionary = PIECES.get(piece, {})
	if entry.has("face"):
		return deg_to_rad(float(entry["face"]))
	return PI / 2.0 if bool(entry.get("turned", false)) else 0.0

static func cached(piece: String) -> bool:
	return ModelMeshes.has(MESH_KEY + piece)

static func mesh(piece: String) -> Mesh:
	var found: Mesh = ModelMeshes.found(MESH_KEY + piece)
	if found != null:
		return found
	var path: String = path_of(piece)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return ModelMeshes.of(MESH_KEY + piece, _make_mesh.bind(piece, path))

static func from_scene(scene: PackedScene, piece: String) -> Mesh:
	if scene == null:
		return null
	var node: Node3D = scene.instantiate()
	var found: Mesh = null
	var wanted: String = "*" if PIECES[piece].has("path") else "*_" + DETAIL
	for child: Node in node.find_children(wanted, "MeshInstance3D", true, false):
		found = (child as MeshInstance3D).mesh
		break
	node.free()
	return found

static func _make_mesh(piece: String, path: String) -> Mesh:
	return from_scene(KitLoad.scene(path), piece)

static func adopt(meshes: Dictionary) -> int:
	var taken: int = 0
	for piece: String in meshes:
		taken += 1 if ModelMeshes.adopt(MESH_KEY + piece, meshes[piece]) else 0
	return taken

## The material every piece is drawn from, before the room's palette is applied to it.
##
## Built here rather than taken off the mesh: the pack's models name a colour sheet it does
## not ship, so their imported materials are flat white and carry no texture at all. The
## one sheet it does ship is what every object's UVs were laid out against.
static func source_material() -> StandardMaterial3D:
	if _source != null:
		return _source
	_source = StandardMaterial3D.new()
	_source.albedo_texture = load(PALETTE_TEXTURE)
	_source.roughness = 0.92
	_source.metallic_specular = 0.15
	return _source

## What a settlement leaves standing in the street, and what is found in a room indoors.
## Kept apart because a cart in a bedroom reads as badly as a bed in a market square. No chest
## indoors: a chest in a room means something now -- the room's words name one, or MUME lists a
## container there that can be looked in and looted -- and one set down at random would look
## like either.
##
## Off since 2026-09-29 (FIX.23): the user found them "randomly pop up" in town and indoor rooms,
## covering exits and not editable, since they are plain meshes rather than props. Street and
## indoor rooms get nothing at random now; the pieces are kept below. Bringing them back means
## making them props (MapOverlay's seeded items, which the editor can move and remove) that keep
## clear of the approaches, not setting the lists again.
const STREET_PROPS: Array[String] = []
const INDOOR_PROPS: Array[String] = []
const STREET_PIECES: Array[String] = [
	"town_crate", "town_crates", "town_basket", "town_sack", "cart", "firewood",
	"bench", "chopping_block", "hay_bale", "ladder",
]
const INDOOR_PIECES: Array[String] = [
	"town_basket", "town_sack", "firewood", "bench", "ladder", "town_crate",
]

## The landmark a settlement builds once: a well in a village square, a wayside shrine.
const LANDMARKS: Array[String] = ["well", "shrine"]
