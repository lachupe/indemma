# tier: fast
extends "res://tests/test_support.gd"

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const WorldScene = preload("res://scenes/world.tscn")

var failed: bool = false

func _initialize() -> void: run.call_deferred()

func run() -> void:
	for freed_after: int in [0, 8]:
		var app: MapExplorer = WorldScene.instantiate()
		app.auto_load = false
		app.persist_settings = false
		app.link.free()
		app.link = OfflineLink.new()
		root.add_child(app)
		app.window.pending.append("1")
		HeadlessWorld.settle_ground(self, app)
		for _frame: int in freed_after:
			await process_frame
		check(not app.window.pending.is_empty(), "the ground is still unsettled after %d frames" % freed_after)
		app.free()
		await create_timer(0.5).timeout
		check(not is_instance_valid(app), "settling is over once the app freed after %d frames is gone" % freed_after)
	end_test(1 if failed else 0)
