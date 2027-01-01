class_name OutsideHouse
extends HouseDraft

var unseen: float = 0.0


static func of_plan(path: String, name: String, hidden: float, at_hand: bool = false) -> OutsideHouse:
	var none: Array[Dictionary] = []
	var made := OutsideHouse.new(name, none, false, at_hand)
	made.fitted = path
	made.unseen = hidden
	return made


static func laid_for(ahead: OutsideHouse, path: String, name: String, hidden: float) -> OutsideHouse:
	if ahead != null and ahead.ready() and ahead.fitted == path and ahead.anchor == name and ahead.unseen == hidden:
		return ahead
	var made := of_plan(path, name, hidden, true)
	made.lay()
	made.laid = true
	return made


func lay() -> void:
	pour = HouseKitCrown.Pour.new()
	pour.unseen = unseen
	foot = pour
	panes = HouseKitCrown.Panes.new(anchor, true)
	HouseKitCrown.append_plan(TypedRead.dict_of(JsonFile.fixed(fitted)), Vector3.ZERO, pour, HouseKitCrown.Pour.new(), panes, true, stock)
	if stock.complete():
		pour.press()
