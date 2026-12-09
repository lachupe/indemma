class_name SoundPlace
extends RefCounted

const TOWARDS: float = 1.2
const CHEST: float = 1.1
const NEAR: float = 0.05

class Place:
	var at: Vector3 = Vector3.ZERO
	var placed: bool = false

static func none() -> Place:
	return Place.new()

static func point(at: Vector3) -> Place:
	var place := Place.new()
	place.at = at
	place.placed = true
	return place

static func figure(view: Node3D) -> Place:
	if view == null or not is_instance_valid(view) or not view.is_inside_tree():
		return none()
	return point(view.global_position + Vector3.UP * CHEST)

static func of_contact(ear: Vector3, on_listener: bool, attacker: Place, defender: Place) -> Place:
	if on_listener:
		if not attacker.placed:
			return none()
		var towards: Vector3 = attacker.at - ear
		towards.y = 0.0
		if towards.length() < NEAR:
			return none()
		return point(ear + towards.normalized() * TOWARDS)
	if defender.placed:
		return defender
	return attacker
