# tier: slow
extends "res://tests/test_support.gd"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 800)
	var holder := Control.new()
	holder.size = Vector2(700, 400)
	root.add_child(holder)
	var console := ConsolePanel.new()
	holder.add_child(console)
	console.size = holder.size
	await settle(5)
	var fed: int = 0
	for goal: int in [2400, 12800]:
		console.scrollback_lines = 1000 if goal < 3000 else 10000
		var spent: PackedInt64Array = []
		var quiet: PackedInt64Array = []
		while fed < goal:
			for turn: int in 4:
				console.write("A \u001b[1mmountain mule %d\u001b[0m is here, waiting to \u001b[32mserve\u001b[0m.\r\n" % fed)
				fed += 1
			var from: int = Time.get_ticks_usec()
			console.flush_render()
			if fed <= goal - 400:
				if fed % 200 == 0:
					await process_frame
				continue
			spent.append(Time.get_ticks_usec() - from)
			for rest: int in (6 if fed > goal - 400 else 0):
				await process_frame
				from = Time.get_ticks_usec()
				console.inputs.look(0.0)
				quiet.append(Time.get_ticks_usec() - from)
		spent = spent.slice(spent.size() / 2)
		spent.sort()
		quiet.sort()
		print("BENCH %d lines fed, %d in the log: 4 new lines %.3f ms, p90 %.3f, max %.3f; a quiet frame %.3f, p90 %.3f" % [fed, console.transcript.get_paragraph_count(),
			spent[spent.size() / 2] / 1000.0, spent[spent.size() * 9 / 10] / 1000.0, spent[-1] / 1000.0, quiet[quiet.size() / 2] / 1000.0, quiet[quiet.size() * 9 / 10] / 1000.0])
	end_test(0)
