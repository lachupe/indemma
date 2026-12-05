class_name FrameMarks
extends Node

# One of the two nodes that mark where the nodes' _process begins and ends in a frame, for FrameBudget's phases
# (src/runtime/core/frame_budget.gd, "Attribution"): the first to process in the whole tree and the last, by process_priority,
# which orders every node of the tree whatever its parent. Whoever owns the budget adds the pair (FrameMarks.pair())
# while it is in the tree. Nothing else: no state of its own.

## Lower and higher than any node's process_priority in the game.
const FIRST: int = -(1 << 24)
const LAST: int = 1 << 24

var budget: FrameBudget
var last: bool = false

## The two marks for `budget`: [first, last], to be added to the tree by the caller.
static func pair(budget: FrameBudget) -> Array[FrameMarks]:
	var marks: Array[FrameMarks] = []
	for is_last: bool in [false, true]:
		var mark := FrameMarks.new()
		mark.name = "FrameMarkLast" if is_last else "FrameMarkFirst"
		mark.budget = budget
		mark.last = is_last
		mark.process_priority = LAST if is_last else FIRST
		# The frames go on while the tree is paused (a dialog): so do the marks.
		mark.process_mode = Node.PROCESS_MODE_ALWAYS
		marks.append(mark)
	return marks

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"core.frame_marks")
	process_frame_work(_delta)
	FrameBudget.end(&"core.frame_marks")

func process_frame_work(_delta: float) -> void:
	if budget == null:
		return
	if last:
		budget.mark_nodes_end()
	else:
		budget.mark_nodes_begin()
