class_name FrameMarks
extends Node


const FIRST: int = -(1 << 24)
const LINK: int = -1000
const STREAMS: int = -1
const STREAMS_LAST: int = 1 << 20
const LAST: int = 1 << 24

var budget: FrameBudget
var last: bool = false

static func pair(budget: FrameBudget) -> Array[FrameMarks]:
	var marks: Array[FrameMarks] = []
	for is_last: bool in [false, true]:
		var mark := FrameMarks.new()
		mark.name = "FrameMarkLast" if is_last else "FrameMarkFirst"
		mark.budget = budget
		mark.last = is_last
		place(mark, LAST if is_last else FIRST)
		mark.process_mode = Node.PROCESS_MODE_ALWAYS
		marks.append(mark)
	return marks

static func place(node: Node, slot: int) -> void:
	node.process_priority = slot

func _process(_delta: float) -> void:
	if budget == null:
		return
	if last:
		budget.mark_nodes_end()
	else:
		budget.mark_nodes_begin()
