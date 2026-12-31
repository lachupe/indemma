class_name BorderSite
extends PlanJob
const LapSpy_border_site = preload("res://tools/lap_spy.gd")
## One side's land border as data (RoomBorders.build_land_border(), FEAT.91 package 13, WP-D4 of
## docs/tasks/natural-separators/ADVICE-DRAWING.md): what its run reads of the room, taken on the main thread
## (RoomBorders.border_site()), and the pieces the run lays out (RoomBorders.plan_border(): `out`), which
## RoomBorders.lay_border() hands to a BarrierBatch on the main thread.
##
## A site reads no node and no kit: the ground is the land through a frozen copy (Placement.frozen_ground(), GroundHeight.frozen():
## images nothing writes once loaded, and the transforms between as values), the frame from the side's holder to the room
## (`to_view`), what the room keeps clear and its ways' spans are copied, and every mesh and kit size the run may ask for is looked
## up before (`meshes`, `sizes`). So its plan runs on RoomPlans' worker for a room built in steps as on the main thread for a room
## built at once, and gives the same pieces either way (contract 7, tests/reach_preload_smoke.gd). `threaded` is false where the
## room's ground is its drawn floor (DrawnGround.in_room() reads the view): that site is planned on the main thread.

## "growth" (GrowthBarrier), "natural" (rocks, a lip, cairns, a hedgerow, reeds) or "built" (a wall, a fence).
var kind: String = ""
var side: int = 0
## The edge layer the side's batches are laid into and the key of the edge (EdgeLayer.adopt(), FEAT.91 package 11, FEAT.132); null:
## into the holder.
var edge_layer: EdgeLayer = null
var edge_key: String = ""
var normal := Vector3.ZERO
## The side's middle line, in the holder's frame.
var line := Vector3.ZERO
var accent: String = ""
var key: String = ""
var opening: bool = false
## The stretches of the side (along it, from its middle, as along()) the land leaves open where it closes the rest by a step
## (RoomBorders.rim_rule()): a rock, cairn or wall piece stands only on one of them. Empty: the whole side is open.
var open: Array[Vector2] = []
## How far from the side's middle the run's pieces keep their middles on an open side (RoomBorders.ACCENT_GAP, or the opening's
## BarrierOpening.run_gap(): the run closes in to its flanks).
var gap: float = 5.6
## The opening a way through the side makes (kinds.way_kind_of(), FEAT.91 package 18), "" none; the width of a road through it
## (BarrierOpening.road_on()) and the run's tallest piece, which its flanks stand over.
var opened: String = ""
var road: float = 0.0
var run_tall: float = 0.0
## The stretch of the side this piece of it stands (RoomBorders.side_cover()).
var cover := Vector2.ZERO
## A point of the holder's frame -> the ground's height there (Placement.frozen_ground()).
var ground: Callable = Callable()
var threaded: bool = false
## The spans along the side a way up or down keeps (RoomTrees.way_spans()).
var kept: Array[Vector2] = []
## The footprints the room keeps clear (MapRoomView.kept_clear), in the room's frame.
var kept_clear: Array[Rect2] = []
## The holder's frame into the room's, and whether the holder leads to the room at all.
var to_view := Transform3D.IDENTITY
var linked: bool = false
## How many shades MapRoomView.SHADES has.
var shades: int = 1
## A built run: a door stands in the side.
var door: bool = false
## A bank's stones: the edge is wet (RoomBorders.bank_wet()).
var wet: bool = false
## A natural or built run: the accent's spec (RoomBorders.ACCENTS) and its pieces present; the pieces an extra may be.
var spec: Dictionary = {}
var pool: Array[String] = []
var extras: Array[String] = []
## Each mesh the run may ask for by name (null where the kit has none), and each kit piece's native height and half width
## ([height, radius], floats: a Vector2's single precision would move a piece by a hair).
var meshes: Dictionary = {}
var sizes: Dictionary = {}
## A growth run (RoomBorders.growth_site()): the look, its words' density, the exit gaps, the light detail, the core's and the
## scrub's mass, the trees (at most two) and the generated pieces' variant.
var look: String = ""
var dense: bool = false
var gaps: Array[Vector2] = []
var light: bool = false
var mass: String = ""
var scrub: String = ""
var trees: Array[String] = []
var variant: int = 0

## The pieces laid out (add()), each [mesh, transform in the holder's frame, shade (-1: a hedge mass's material), colour, lift,
## accent, door, rock (null: by the accent), shadow]; how many stood; whether the plan has run.
var out: Array = []
var stood: int = 0
var planned: bool = false

## As a plan job (PlanJob, RoomPlans; ARCH.15): a growth or natural run reading the land through a frozen copy is left to the
## worker; a built one, or one whose ground is the room's drawn floor, is planned at once.
func deferrable(_plans: RoomPlans) -> bool:
	LapSpy_border_site.lap("border_site:85")
	return kind != "built" and threaded

func compute(_frozen: bool) -> void:
	LapSpy_border_site.lap("border_site:88")
	RoomBorders.plan_border(self)

func usable() -> bool:
	LapSpy_border_site.lap("border_site:91")
	return planned

func lay_order() -> int:
	LapSpy_border_site.lap("border_site:94")
	return 2

func budget() -> StringName:
	LapSpy_border_site.lap("border_site:97")
	return &"room.side.land"

## Its batches at `at` among `holder`'s children, `shift` more for those laid before it in the same holder; how many it added.
func lay(view: MapRoomView, shift: int) -> int:
	LapSpy_border_site.lap("border_site:101")
	if not is_instance_valid(holder):
		LapSpy_border_site.lap("border_site:102")
		return 0
	LapSpy_border_site.lap("border_site:103")
	var added: int = RoomBorders.lay_border(view, holder, self, at + shift)
	LapSpy_border_site.lap("border_site:104")
	MaterialLibrary.keep_under(holder)
	LapSpy_border_site.lap("border_site:105")
	return added

func reset(_kit: Dictionary) -> PlanJob:
	LapSpy_border_site.lap("border_site:108")
	return fresh()

## A site of the same inputs with nothing planned: for the main thread while the worker may still read this one.
func fresh() -> BorderSite:
	LapSpy_border_site.lap("border_site:112")
	var copy := BorderSite.new()
	LapSpy_border_site.lap("border_site:113")
	for property: Dictionary in get_property_list():
		LapSpy_border_site.lap("border_site:114")
		var name: String = property["name"]
		LapSpy_border_site.lap("border_site:115")
		if (int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 and not name in ["out", "stood", "planned"]:
			LapSpy_border_site.lap("border_site:116")
			copy.set(name, get(name))
	LapSpy_border_site.lap("border_site:117")
	return copy

## A piece laid: its mesh, transform and lift, its shade of MapRoomView.SHADES (or -1, a hedge mass), its colour (the tone; a
## mass's whole colour), its accent and metas.
func add(mesh: Mesh, place: Transform3D, shade: int, colour: Color, lift: float, piece_accent: String, at_door: bool = false,
		rock: Variant = null, shadow: int = 0) -> void:
	LapSpy_border_site.lap("border_site:123")
	out.append([mesh, place, shade, colour, lift, piece_accent, at_door, rock, shadow])

## The mesh looked up for `name` (null where there is none).
func mesh(name: String) -> Mesh:
	LapSpy_border_site.lap("border_site:127")
	return meshes.get(name, null) as Mesh

## A kit piece's native height and half width (NatureKit.height_of(), radius_of()), and the scale that stands it `height` tall.
func height_of(piece: String) -> float:
	LapSpy_border_site.lap("border_site:131")
	return float((sizes.get(piece, [1.0, 0.5]) as Array)[0])

func radius_of(piece: String) -> float:
	LapSpy_border_site.lap("border_site:134")
	return float((sizes.get(piece, [1.0, 0.5]) as Array)[1])

func scale_for(piece: String, height: float) -> float:
	LapSpy_border_site.lap("border_site:137")
	var native: float = height_of(piece)
	LapSpy_border_site.lap("border_site:138")
	return height / native if native > 0.0 else 1.0

## How far along the side from its middle `at` (holder's frame) stands, in the room's own frame; INF where the holder does not
## lead to the room.
func along(at: Vector3) -> float:
	LapSpy_border_site.lap("border_site:143")
	if not linked:
		LapSpy_border_site.lap("border_site:144")
		return INF
	LapSpy_border_site.lap("border_site:145")
	var local: Vector3 = to_view * at
	LapSpy_border_site.lap("border_site:146")
	return local.z if side % 2 == 0 else local.x

## Whether a piece whose middle stands `along_at` along the side (along()) stands on a stretch the land leaves open (`open`).
func open_at(along_at: float) -> bool:
	LapSpy_border_site.lap("border_site:150")
	if open.is_empty():
		LapSpy_border_site.lap("border_site:151")
		return true
	LapSpy_border_site.lap("border_site:152")
	for span: Vector2 in open:
		LapSpy_border_site.lap("border_site:153")
		if along_at >= span.x and along_at <= span.y:
			LapSpy_border_site.lap("border_site:154")
			return true
	LapSpy_border_site.lap("border_site:155")
	return false

## Whether `at` (holder's frame), grown by `radius`, falls on a footprint the room keeps clear, read in the room's own frame.
func in_kept_clear(at: Vector3, radius: float) -> bool:
	LapSpy_border_site.lap("border_site:159")
	if kept_clear.is_empty() or not linked:
		LapSpy_border_site.lap("border_site:160")
		return false
	LapSpy_border_site.lap("border_site:161")
	var local: Vector3 = to_view * at
	LapSpy_border_site.lap("border_site:162")
	for rect: Rect2 in kept_clear:
		LapSpy_border_site.lap("border_site:163")
		if rect.grow(radius).has_point(Vector2(local.x, local.z)):
			LapSpy_border_site.lap("border_site:164")
			return true
	LapSpy_border_site.lap("border_site:165")
	return false

## `at` (holder's frame) kept off every cell line of the room: at least `least` and half the piece's reach up to a unit more
## inside each of the room's four sides, read in the room's own frame.
func off_the_lines(at: Vector3, reach: float, least: float) -> Vector3:
	LapSpy_border_site.lap("border_site:170")
	if not linked:
		LapSpy_border_site.lap("border_site:171")
		return at
	LapSpy_border_site.lap("border_site:172")
	var local: Vector3 = to_view * at
	LapSpy_border_site.lap("border_site:173")
	var most: float = Grid.SIZE * 0.5 - least - minf(reach * 0.5, 1.0)
	LapSpy_border_site.lap("border_site:174")
	local.x = clampf(local.x, -most, most)
	LapSpy_border_site.lap("border_site:175")
	local.z = clampf(local.z, -most, most)
	LapSpy_border_site.lap("border_site:176")
	return to_view.affine_inverse() * local
