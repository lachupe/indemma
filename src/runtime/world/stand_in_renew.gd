class_name StandInRenew
extends RefCounted

var window: MapWindow
var _waiting: Array[int] = []

func _init(owner_window: MapWindow) -> void:
	window = owner_window
	window.child_entered_tree.connect(_entered)

func _entered(node: Node) -> void:
	if KitLoad.mode == KitLoad.Mode.PLAY and (node is MapRoomView or node is MapRoof or node is LocalSpaceRoot):
		_waiting.append(node.get_instance_id())

func waiting() -> int:
	return _waiting.size()

func step(until: int) -> void:
	var unfinished: Array[int] = []
	while not _waiting.is_empty() and (until < 0 or Time.get_ticks_usec() < until):
		var id: int = _waiting.pop_front()
		var node: Node = instance_from_id(id) as Node
		if node is MapRoomView and (node as MapRoomView).rung < MapRoomView.RUNG_PROPS:
			unfinished.append(id)
		elif node != null and node.is_inside_tree():
			KitLoad.when_in(ModelMeshes.under(node), _arrived.bind(id))
	_waiting.append_array(unfinished)

func _arrived(id: int) -> void:
	var node: Node = instance_from_id(id) as Node
	if node != null and node.is_inside_tree():
		window.renew_stand_ins(node)
