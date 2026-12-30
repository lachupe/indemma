class_name BodyStage
extends FigureStage

var _making: BodyMaking
var _look: Dictionary = {}
var _stood: Callable


func stand(look: Dictionary, stood: Callable) -> void:
	drop_coming()
	_look = look
	_stood = stood
	_making = BodyMaking.new(ModelTextures.resolve(str(look["model"]), true), self, true)
	set_process(true)


func drop_coming() -> void:
	if _making != null:
		_making.drop()
	_making = null
	super()


func waiting() -> bool:
	return _making != null or super()


func _enter_tree() -> void:
	if _making != null:
		_making = BodyMaking.new(_making.path, self, true)


func _exit_tree() -> void:
	if _making != null:
		_making.close()


func _step() -> void:
	if _making == null:
		super()
		return
	_making.step()
	if not _making.ended():
		return
	var figure := EntityView.new()
	figure.high_quality_preview = true
	figure.made = _making.take()
	if figure.made == null:
		push_warning("BodyStage: no body could be made in steps from %s; its figure is built at once" % _making.path)
	_making = null
	present(figure)
	figure.configure_creature(_look, "")
	_stood.call(figure)
