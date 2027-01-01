# tier: fast timeout=120
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	check_markers_left()
	check_abandoned_task()
	check_owed_task_left()
	leave_a_task_to_the_end_of_the_process()
	print("Quit pool smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)

func check_markers_left() -> void:
	var wait := CompileWait.new()
	wait.begin(Time.get_ticks_msec(), 0, Time.get_ticks_msec(), false, false, CompileWait.Proof.STILL)
	check(wait.markers_out() == 2, "a begun wait holds its two markers: %d" % wait.markers_out())
	wait.finish()
	Workers.end_all()
	check(wait.markers_out() == 0, "the quit leaves no marker with the pool: %d" % wait.markers_out())
	var rounds := CompileWait.new()
	rounds.begin_rounds(2, Time.get_ticks_msec(), 0)
	rounds.finish()
	Workers.end_all()
	check(Workers.let_go_out() == 0, "the quit leaves no let-go task with the pool")

func check_abandoned_task() -> void:
	var ran: Array[bool] = [false]
	var task: int = Workers.start(func() -> void: ran[0] = true, null, false, "abandoned task")
	Workers.let_go(task)
	Workers.end_all()
	check(ran[0] and not Workers.was_waited(task), "a task given up by its owner finishes without leaving a wait record at quit")

func check_owed_task_left() -> void:
	var task: int = Workers.start(func() -> void: OS.delay_msec(20), null, false, "owed task")
	Workers.owe(task)
	Workers.end_all()
	check(Workers.was_waited(task), "the quit collects a task its owner had not")
	Workers.wait(task)
	check(Workers.was_waited(task), "another wait can still use the record before the owner gives it up")
	Workers.wait_and_forget(task)
	check(not Workers.was_waited(task), "the owner releases the owed task's record")

func leave_a_task_to_the_end_of_the_process() -> void:
	var held: Array[WallColumns.Records] = [WallColumns.Records.new()]
	Workers.let_go(Workers.start(empty_records.bind(held), null, false, "left to the end"))

static func empty_records(gone: Array[WallColumns.Records]) -> void:
	for records: WallColumns.Records in gone:
		records.clear()
