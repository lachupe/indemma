class_name FigureWalk
extends RefCounted

## The ground the figures stand and walk on (ARCH.13, part 2): the one place outside the height files that makes a
## GroundField, and the one reader of its floor offset. A file of HEIGHT_IMPL (tests/architecture_smoke.gd): what the
## walker, the crowd, the covers, the falls and the particles ask of the ground goes through here, so that the lint
## counts the files that work a height out and not the ones that only need a field.
##
## The walker's two cached fields live here: the one a walk stands on, over the land as the last walk worked it out,
## and the one the screen reads (the click, the map camera), over the land as drawn, read once a frame.

## The field over the land of the last walk (Walker.ground_field()): its land is `land`, the one a walk under way and the
## figures' ground keep.
var _walk_field: GroundField = null
## The field over the land as it is drawn now, a field of its own (the click reads it: FIX.92).
var _drawn_field: GroundField = null
var _drawn_frame: int = -1

func walk_field(catalogue: MapCatalogue, window: MapWindow, land: LandHeight) -> GroundField:
	if _walk_field == null or _walk_field.catalogue != catalogue or not is_same(_walk_field.views, window.views):
		_walk_field = GroundField.new(catalogue, land, window.views, window.surround.waters.sea_at_world, window.shaped)
		_walk_field.banks = window.surround.waters.bank_at_world
	_walk_field.land = land
	_walk_field.origin = window.origin
	return _walk_field

## `land_now` is asked once a frame, not at every call.
func drawn(catalogue: MapCatalogue, window: MapWindow, land_now: Callable) -> GroundField:
	if _drawn_field == null or _drawn_field.catalogue != catalogue or not is_same(_drawn_field.views, window.views):
		_drawn_field = GroundField.new(catalogue, null, window.views, window.surround.waters.sea_at_world, window.shaped)
		_drawn_field.banks = window.surround.waters.bank_at_world
		_drawn_frame = -1
	var frame: int = Engine.get_process_frames()
	if frame != _drawn_frame:
		_drawn_frame = frame
		_drawn_field.land = land_now.call()
		_drawn_field.origin = window.origin
	return _drawn_field

## A field over the window's built rooms alone, no land and no instance sea (the covers' and the falls' reads).
static func over_rooms(window: MapWindow) -> GroundField:
	var field := GroundField.new(window.catalogue, null, window.views, Callable(), window.shaped)
	field.banks = window.surround.waters.bank_at_world
	return field

## The crowd's field where the explorer hands none in: no window's shaped rooms (nothing to stand on but the land of the caller).
static func shaped_only() -> GroundField:
	return GroundField.new()

## Where a view's floor stands over its own origin (GroundField.floor_offset()).
static func offset_of(view: Node3D) -> float:
	return GroundField.floor_offset(view)
