extends SceneTree

const FoundTool = preload("res://tools/found_gd/steps/found_tool.gd")

func _initialize() -> void:
	var tool := FoundTool.new()
	var answer: Dictionary = tool.main(OS.get_cmdline_user_args())
	if not str(answer.get("out", "")).is_empty():
		printraw(str(answer["out"]))
	if not str(answer.get("err", "")).is_empty():
		printerr(str(answer["err"]))
	quit(int(answer.get("code", FoundTool.USAGE)))
