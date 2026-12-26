# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

class ReadyJob extends PlanJob:
	func on_worker() -> bool:
		return false

	func usable() -> bool:
		return true

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i.ZERO)
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	window.settle_now()
	check_replacement(window, false)
	check_replacement(window, true)
	window.set_grid_mode("full")
	window.guides.set_side("1", 0, true)
	window.guides.follow()
	check(window.guides.count() > 0 and not window.guides.dirty, "the only room has a settled guide batch")
	window.mark_stale("1")
	window.drop_stale_rooms()
	window.guides.follow()
	check(not window.guides.shows("1", 0) and window.guides.count() == 0, "dropping the last room clears its side and the drawn batch")
	window.queue_free()
	await process_frame
	print("Window guides smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_replacement(window: MapWindow, reload_all: bool) -> void:
	var old: MapRoomView = window.view_of("1")
	var id: int = old.get_instance_id()
	var calls: Array[int] = []
	var plans: RoomPlans = window.plans
	plans.begin(old)
	plans.enter(old)
	plans.collect(ReadyJob.new())
	check(plans.end(old, func() -> void: calls.append(id)) and plans.made(old), "the old view has a ready plan")
	if reload_all:
		window.reload_visuals()
	else:
		window.rebuild_rooms(["1"])
	check(not plans.waiting.has(id), "replacement drops the old plan immediately")
	plans.finish_ready()
	check(calls.is_empty(), "a ready plan cannot finish against a detached view before queued deletion")
	window.settle_now()
	check(window.view_of("1") != null and window.view_of("1").get_instance_id() != id, "the replacement room settles")
