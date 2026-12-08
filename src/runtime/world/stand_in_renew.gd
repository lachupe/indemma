class_name StandInRenew
extends RefCounted

const SLICE_USEC: int = 1000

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
	while not _waiting.is_empty():
		var id: int = _waiting.pop_front()
		var node: Node = instance_from_id(id) as Node
		if node is MapRoomView and (node as MapRoomView).plan_pending:
			unfinished.append(id)
		elif node != null and node.is_inside_tree():
			KitLoad.when_in(ModelMeshes.under(node), _arrived.bind(id))
		if until >= 0 and Time.get_ticks_usec() >= until:
			break
	_waiting.append_array(unfinished)

func _arrived(id: int) -> void:
	var node: Node = instance_from_id(id) as Node
	if node != null and node.is_inside_tree():
		window.renew_stand_ins(node)
