class_name EarlyPicture
extends Node

const SCOPE: StringName = &"picture.early"
const TEXT_SCOPE: StringName = &"picture.text"

var link: MumeLink
var budget: FrameBudget
var may_draw: Callable
var drawn: int = 0

func _init(from: MumeLink, frame_budget: FrameBudget, allowed: Callable) -> void:
	name = "EarlyPicture"
	link = from
	budget = frame_budget
	may_draw = allowed
	FrameMarks.place(self, FrameMarks.FIRST + 1)

func _process(_delta: float) -> void:
	if not is_instance_valid(link) or not link.placed:
		return
	link.placed = false
	FrameBudget.begin(TEXT_SCOPE)
	var allowed: bool = may_draw.call()
	if allowed and CompileStall.window_draws():
		draw_now()
		FrameBudget.begin(KeyLook.SCOPE)
		KeyLook.look()
		FrameBudget.end(KeyLook.SCOPE)
	link.late.catch_up()
	FrameBudget.end(TEXT_SCOPE)

func draw_now() -> void:
	drawn += 1
	FrameBudget.begin(SCOPE)
	budget.draws_early = true
	RenderingServer.force_draw(true, 0.0)
	budget.draws_early = false
	FrameBudget.end(SCOPE)
