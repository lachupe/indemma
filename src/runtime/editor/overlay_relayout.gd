class_name OverlayRelayout
extends RefCounted

# The one place that says how the catalogue is laid out again after an edit of the overlay: OverlayDocument (a change on
# disk, an overlay adopted: src/runtime/app/overlay_document.gd; the typed geometry editor that also called it was retired,
# FEAT.364). The document keeps what is its own (its disk jobs and notices); the options the worker lays out with, and the
# take-up of what it laid out (the commit and every step after it, take_up()), are here (ARCH.17, part 3 and the ports
# slice). What differs between callers is an explicit argument, never a copy of the block.

## The options of a layout made again (LayoutPipeline.relayout()) from the layout in use, its caches, its counts of
## changes and its land: the decks, the spaces, the raised rooms and the water's way. The hand's changes are not checked
## by the pipeline here (check_edits off): the caller says which positions no longer apply (off_lines(), stale_notice()).
## `prepare_vertical` asks for the ways into the spaces entered by a way up or down to be worked out on the worker for
## the new layout as a load's are; the document turns it off with Discovery mode on, whose exits as the character knows
## them change the ways and are the main thread's to ask. Read on the main thread: the ground floor's table is made on
## the worker from what is read here.
static func options(catalogue: MapCatalogue, window: MapWindow, prepare_vertical: bool) -> LayoutPipeline.Options:
	var opts := LayoutPipeline.Options.new()
	opts.share_from = catalogue.layout
	opts.check_edits = false
	# The edited layer's statements over found.json are worked out live here, the editor's feedback (TODO 2.22).
	opts.live_edits = true
	opts.prepare_vertical = prepare_vertical
	# The ground floor's table too, where it would be made whole again (level 0 resident, step 7): what the ground kept
	# stands for is read here, on the main thread, and the look and the table made on the worker. None where no
	# ground is kept: it is made when next wanted, as before.
	opts.ground_prep = GroundModel.relayout_prep(window.horizon.ground_layout(), window.horizon.ground_overlay())
	return opts

## The window built again over its frames after a layout was committed: only the frames the change touched
## (MapWindow.relayout_frames()), nearest first, each room shown until its replacement stands, the distant map kept or
## made over frames. `spread_distant` is the document's: the distant map made over frames; the editor's step leaves it
## as it was.
static func reload_window(window: MapWindow, keep_distant: bool, spread_distant: bool) -> void:
	if spread_distant:
		window.spread_distant = true
	window.reload_visuals(keep_distant, true, window.relayout_frames())

## The one take-up of a layout made again (ARCH.17), for both callers, through the editors' port: the layout committed
## (the catalogue's from now, the spaces entered by a way up or down seated where their two ways meet), the ground floor
## kept taking up only the rooms it changed (WorldTerrain.take_relayout(); a large change falls back to making it
## whole), the window built again (reload_window()), the minimap where `minimap` asks, the room panel told of the
## body's room and of the room looked at, and the land giving way to the rooms where they now stand. The document asks
## for the minimap and the distant map spread over frames; the editor's step leaves both as they were (its per-part
## timing, FIX.146). `after_commit` runs right after the commit (the editor's ops learn the new layout there), and
## `mark(part)` after each part ("commit" before `after_commit`, "ground", "window", "room", "follow"), the editor's timing.
static func take_up(ctx: Contexts.EditorContext, laid: LayoutPipeline.LayoutResult, spread_distant: bool, minimap: bool,
		after_commit: Callable = Callable(), mark: Callable = Callable()) -> void:
	FrameBudget.begin(&"layout.commit")
	LayoutPipeline.commit(laid)
	FrameBudget.end()
	_mark(mark, "commit")
	if after_commit.is_valid():
		after_commit.call()
	var keep_distant: bool = ctx.take_up_ground(laid.ground)
	_mark(mark, "ground")
	reload_window(ctx.window(), keep_distant, spread_distant)
	_mark(mark, "window")
	if minimap:
		ctx.show_minimap()
	ctx.room_changed(ctx.body_room())
	if ctx.current() != ctx.body_room():
		ctx.room_changed(ctx.current())
	_mark(mark, "room")
	ctx.follow_ground()
	_mark(mark, "follow")

static func _mark(mark: Callable, part: String) -> void:
	if mark.is_valid():
		mark.call(part)
