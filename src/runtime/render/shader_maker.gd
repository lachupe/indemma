class_name ShaderMaker
extends RefCounted

var _task: int = -1
var _made: Array[Resource] = []
var _out: Array[Resource] = []

func start(asked: Array) -> void:
	assert(_task < 0, "ShaderMaker: one batch at a time")
	var out: Array[Resource] = []
	_out = out
	_task = Workers.start(func() -> void: ShaderMaker.make_all(asked, out), null, false, "ShaderMaker")

func running() -> bool:
	if _task < 0:
		return false
	if not Workers.is_done(_task):
		return true
	_settle()
	return false

func take() -> Array[Resource]:
	var made: Array[Resource] = _made
	_made = []
	return made

func finish() -> void:
	if _task >= 0:
		_settle()
	_made = []

func _settle() -> void:
	Workers.wait(_task)
	Workers.forget(_task)
	_task = -1
	_made.append_array(_out)
	_out = []

static func make_all(asked: Array, out: Array[Resource]) -> void:
	for item: Variant in asked:
		if item is Shader:
			(item as Shader).get_rid()
			out.append(item as Shader)
			continue
		var made: Resource = load(str(item))
		if made is Shader:
			(made as Shader).get_rid()
		if made != null:
			out.append(made)
