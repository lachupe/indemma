class_name Threads
extends RefCounted

# Which thread a call runs on (ARCH.27): the one place the thread's id is asked. The main thread owns Nodes, scene resources and
# every unlocked static (docs/current/architecture.md, "Rules a change keeps" 6); a call that is the main thread's alone asserts
# it (`assert(Threads.main(), ...)`, which a release build strips whole, as the inline test it replaces was) or, where another
# thread may ask and is to be answered afresh, tests it (`if not Threads.main(): ...`). `OS.get_thread_caller_id(` elsewhere in
# src/ and tools/ is counted by tests/architecture_smoke.gd ("thread_id", allowlist 0).

## Whether the caller is the main thread.
static func main() -> bool:
	return OS.get_thread_caller_id() == OS.get_main_thread_id()

## The calling thread's id, for a thread that tells itself from the others (IoQueue's writer) or names a file by it.
static func current() -> int:
	return Threads.id()

## The calling thread's id: what a memo owner is compared with (MapOverlay.claim(), ARCH.27 S2). The only place that asks.
static func id() -> int:
	return OS.get_thread_caller_id()

## Whether `thread_id` is the main thread's (a memo owner's id, MapOverlay._owns_memo()).
static func is_main_id(thread_id: int) -> bool:
	return thread_id == OS.get_main_thread_id()

## Fails loudly (a debug build) when the caller is not the main thread: `what` says whose rule it is.
static func assert_main(what: String) -> void:
	assert(Threads.main(), what)

static func pause_usec(usec: int) -> bool:
	if Threads.main():
		push_error("Threads.pause_usec: the main thread never pauses")
		return false
	OS.delay_usec(usec)
	return true
