class_name StandInRenew
extends RefCounted

var window: MapWindow
var _waiting: Array[int] = []
var _unheld: Array[int] = []

func _init(owner_window: MapWindow) -> void:
	window = owner_window
	window.child_entered_tree.connect(_entered)

func _entered(node: Node) -> void:
	if KitLoad.mode == KitLoad.Mode.PLAY and (node is MapRoomView or node is MapRoof or node is LocalSpaceRoot):
		if node is MapRoomView:
			(node as MapRoomView).queue_prop = window.ladder.queue_prop.bind(node.get_instance_id())
		_waiting.append(node.get_instance_id())

func waiting() -> int:
	return _waiting.size() + _unheld.size()

func step(until: int) -> void:
	var unfinished: Array[int] = []
	while not _waiting.is_empty() and (until < 0 or Time.get_ticks_usec() < until):
		var id: int = _waiting.pop_front()
		var node: Node = instance_from_id(id) as Node
		if node is MapRoomView and (node as MapRoomView).rung < RoomRung.PROPS:
			unfinished.append(id)
		elif node != null and node.is_inside_tree():
			var paths: PackedStringArray = ModelMeshes.under(node, false)
			if node is MapRoomView:
				paths.append_array((node as MapRoomView).dressing.stand_ins())
			KitLoad.when_in(paths, _arrived.bind(id))
	_waiting.append_array(unfinished)
	for index: int in _unheld.size():
		if until >= 0 and Time.get_ticks_usec() >= until:
			break
		var id: int = _unheld.pop_front()
		var node: Node = instance_from_id(id) as Node
		if node != null and node.is_inside_tree() and not window.renew_stand_ins(node):
			_unheld.append(id)

func _arrived(id: int) -> void:
	var node: Node = instance_from_id(id) as Node
	if node != null and node.is_inside_tree() and not window.renew_stand_ins(node) and not id in _unheld:
		_unheld.append(id)
