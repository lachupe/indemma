class_name OverlayRelayout
extends RefCounted


static func reload_window(window: MapWindow, keep_distant: bool, spread_distant: bool) -> void:
	if spread_distant:
		window.spread_distant = true
	window.reload_visuals(keep_distant, true, window.relayout_frames())

static func take_up(ctx: Contexts.EditorContext, overlay: MapOverlay, spread_distant: bool, minimap: bool,
		after_commit: Callable = Callable(), mark: Callable = Callable()) -> void:
	FrameBudget.begin(&"layout.commit")
	overlay.claim()
	overlay.forget_resolved()
	ctx.catalogue().maze.adopt(overlay)
	FrameBudget.end()
	_mark(mark, "commit")
	if after_commit.is_valid():
		after_commit.call()
	var keep_distant: bool = ctx.take_up_ground(null)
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
