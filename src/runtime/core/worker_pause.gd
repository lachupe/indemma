class_name WorkerPause
extends RefCounted

static func usec(amount: int) -> bool:
	if Threads.main():
		push_error("WorkerPause.usec: the main thread never pauses")
		return false
	OS.delay_usec(amount)
	return true
