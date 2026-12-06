class_name MusicFade
extends RefCounted

const QUICK: float = 2.0
const LOAD: StringName = &"load"
const STOP: StringName = &"stop"

class Slot:
	var key: String = ""
	var level: float = 0.0
	var loading: bool = false

var slots: Array[Slot] = [Slot.new(), Slot.new()]
var wanted: String = ""
var places: Dictionary[String, float] = {}
var missing: Dictionary[String, bool] = {}

func want(key: String) -> void:
	wanted = key

func loaded(index: int, ok: bool) -> void:
	var slot: Slot = slots[index]
	if ok:
		slot.loading = false
		return
	missing[slot.key] = true
	slot.key = ""
	slot.level = 0.0
	slot.loading = false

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

func step(delta: float, fade_seconds: float) -> Array[Dictionary]:
	var orders: Array[Dictionary] = []
	if missing.has(wanted):
		return orders
	var rate: float = delta / maxf(fade_seconds, 0.001)
	var rising: int = holding(wanted)
	var hurry: int = -1
	if rising < 0 and not wanted.is_empty():
		var free: int = holding_nothing()
		if free >= 0:
			slots[free].key = wanted
			slots[free].level = 0.0
			slots[free].loading = true
			orders.append({"do": LOAD, "slot": free, "key": wanted, "at": places.get(wanted, 0.0)})
			rising = free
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
			orders.append({"do": STOP, "slot": index, "key": slot.key})
			slot.key = ""
			slot.loading = false
	return orders

func holding_nothing() -> int:
	for index: int in slots.size():
		if slots[index].key.is_empty():
			return index
	return -1
