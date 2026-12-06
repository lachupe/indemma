class_name MusicFade
extends RefCounted

const QUICK: float = 2.0
const LOAD: StringName = &"load"
const STOP: StringName = &"stop"

class Slot:
	var key: String = ""
	var level: float = 0.0
	var loading: bool = false

class Order:
	var verb: StringName
	var slot: int
	var key: String
	var at: float

	func _init(what: StringName, index: int, track: String, place: float = 0.0) -> void:
		verb = what
		slot = index
		key = track
		at = place

var slots: Array[Slot] = [Slot.new(), Slot.new()]
var wanted: String = ""
var places: Dictionary[String, float] = {}
var missing: Dictionary[String, bool] = {}

func want(key: String) -> void:
	wanted = key

func loaded(index: int, ok: bool) -> void:
	var slot: Slot = slots[index]
	slot.loading = false
	if ok:
		return
	missing[slot.key] = true
	slot.key = ""
	slot.level = 0.0

func keep(key: String, at: float) -> void:
	if not key.is_empty():
		places[key] = at

func gain(index: int) -> float:
	return sin(clampf(slots[index].level, 0.0, 1.0) * PI * 0.5)

func holding(key: String) -> int:
	for index: int in slots.size():
		if not key.is_empty() and slots[index].key == key:
			return index
	return -1

func free_slot() -> int:
	for index: int in slots.size():
		if slots[index].key.is_empty():
			return index
	return -1

func step(delta: float, fade_seconds: float) -> Array[Order]:
	var orders: Array[Order] = []
	if missing.has(wanted):
		return orders
	var rate: float = delta / fade_seconds
	var rising: int = holding(wanted)
	var hurry: int = -1
	if rising < 0 and not wanted.is_empty():
		rising = free_slot()
		if rising >= 0:
			var slot: Slot = slots[rising]
			slot.key = wanted
			slot.level = 0.0
			slot.loading = true
			orders.append(Order.new(LOAD, rising, wanted, places[wanted] if places.has(wanted) else 0.0))
		else:
			hurry = 0 if slots[0].level <= slots[1].level else 1
	if rising >= 0 and slots[rising].loading:
		return orders
	for index: int in slots.size():
		var slot: Slot = slots[index]
		if slot.key.is_empty():
			continue
		if index == rising:
			slot.level = minf(slot.level + rate, 1.0)
			continue
		slot.level = maxf(slot.level - (delta / QUICK if index == hurry else rate), 0.0)
		if slot.level <= 0.0:
			orders.append(Order.new(STOP, index, slot.key))
			slot.key = ""
			slot.loading = false
	return orders
