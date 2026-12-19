class_name LayoutOnce
extends RefCounted

# One layout pass asked by a layout signal (resized, minimum_size_changed), run once at the end of the frame however
# many times it was asked, and never more than LAPS_PER_FRAME times in one frame (FIX.818). Godot runs a deferred call
# queued by a deferred call in the same flush, and frees the queue only when the flush ends: a handler that defers a
# layout which changes what fired the handler again never lets the frame end, and fills the message queue
# (memory/limits/message_queue/max_size_mb) until the engine crashes reporting it. The inventory's doll did that after a
# loot (fit_doll(): a 1-pixel rounding flip of the columns' widths). Every layout signal's handler that defers goes
# through one of these (tests/test_layout_signals_contract.py); a cycle then costs a few laps and one warning, not the game.
#
#   var _fit := LayoutOnce.new(fit_doll, "inventory doll")
#   body.resized.connect(_fit.request)

## The most laps of one layout in one frame; past it the frame's further requests are dropped (and said once).
const LAPS_PER_FRAME: int = 8

var _work: Callable
var _name: String
var _queued: bool = false
var _frame: int = -1
var _laps: int = 0
var _warned: bool = false

func _init(work: Callable, what: String) -> void:
	_work = work
	_name = what

## Asks for the layout: one deferred lap, whatever else asked this frame.
func request() -> void:
	if _queued:
		return
	var frame: int = Engine.get_process_frames()
	if frame != _frame:
		_frame = frame
		_laps = 0
	if _laps >= LAPS_PER_FRAME:
		if not _warned:
			_warned = true
			push_warning("LayoutOnce %s: still asked after %d laps in one frame; a layout loop, stopped (FIX.818)" % [_name, LAPS_PER_FRAME])
		return
	_queued = true
	_run.call_deferred()

func _run() -> void:
	_queued = false
	_laps += 1
	if _work.is_valid():
		FrameBudget.begin(&"hud.layout", _name)
		_work.call()
		FrameBudget.end(&"hud.layout")
