extends SceneTree

# Whether GDScript runs on several cores in the Godot binary that runs this (TODO P.11, docs/current/world-streaming.md, "How to verify"; archive: performance.md, "Release
# builds and threads"). Package 1.11 measured in the editor binary that 8 threads of a GDScript loop took 8 times
# as long as one; this is that measurement as a tool, to be run by the editor binary and by exported builds (debug and
# release templates), which answer differently.
#
#   ./run.sh --headless --script tools/thread_bench.gd [-- --threads=8 --reps=5 --only=arith,calls]
#   <exported binary> --headless --script res://tools/thread_bench.gd        (tools/export_bench.sh exports one)
#
# Each workload runs on one Thread, then on --threads Threads at once, each thread doing the same work as the one did.
# One `BENCH` line per workload: one_ms and many_ms are the medians of --reps wall times; ratio = many_ms / one_ms is
# 1 where the threads run side by side and --threads where they take turns; speedup = threads / ratio is how many
# times the work of one thread got done in the time of one. More threads than physical cores cannot reach
# speedup = threads: the user's machine has 6 cores and 12 hardware threads.
#
# The workloads:
#   arith          a loop of typed integer arithmetic with a `%` in it: no call, no allocation (1.11's loop)
#   arith_plain    the same without `%` or `/`: in a debug build every `/` and `%` writes into the function's
#                  bytecode, which the threads running that function share
#   arith_untyped  the same on untyped variables (the operators that look their evaluator up, godot#124010's ones)
#   calls          a loop calling a small GDScript function
#   member         a loop reading and writing, from outside, a member of an object of the thread's own (`counter.total`)
#   member_read    the same, reading only (`sum += counter.total`)
#   own            that object's own method running the loop over its own member (`total`)
#   method         a loop calling a method of that object (`counter.bump()`)
#   dictionary     a loop writing and reading a Dictionary of the thread's own
#   array          a loop writing and reading an Array[int] of the thread's own
#   packed         the same on a PackedInt64Array
#   strings        a loop making short Strings (a format, a concatenation, a comparison)
#   native_sha     one native call per line that computes (SHA-256 of 2 kB)
#   native_split   one native call per line that allocates (String.split() and a join)
#   native_xml     XMLParser.read() over a small document: a native call and a `match` per node, the map parse's shape
#
# The script keeps to what an exported build has: nothing of the project is loaded, so it also runs in an empty project.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ARITH_ROUNDS: int = 3000000
const CALL_ROUNDS: int = 1000000
const MEMBER_ROUNDS: int = 1000000
const STRING_ROUNDS: int = 200000
const SHA_ROUNDS: int = 4000
const SPLIT_ROUNDS: int = 30000
const XML_ROUNDS: int = 60

var text: String = ""
var line: String = ""
var document: PackedByteArray = PackedByteArray()

class Counter:
	extends RefCounted
	var total: int = 0
	func run(rounds: int) -> int:
		for index: int in range(rounds):
			total += index & 7
		return total
	func bump(by: int) -> void:
		total += by

func _initialize() -> void:
	var threads: int = 8
	var reps: int = 5
	var only: PackedStringArray = PackedStringArray()
	threads = maxi(1, int(HeadlessWorld.argument("threads", str(threads))))
	reps = maxi(1, int(HeadlessWorld.argument("reps", str(reps))))
	only = HeadlessWorld.list("only", only)
	for index: int in range(200):
		text += "room %d of the map, " % index
	line = "north,east,south,west,up,down,road,door,hidden,climb,swim,flow"
	var xml: String = "<?xml version=\"1.0\"?>\n<map>\n"
	for index: int in range(400):
		xml += "<room id=\"%d\" name=\"A road\"><coord x=\"%d\" y=\"2\" z=\"0\"/><exit dir=\"north\"><to>%d</to></exit><description>The road runs on.</description></room>\n" % [index, index, index + 1]
	xml += "</map>\n"
	document = xml.to_utf8_buffer()
	print("BENCH build=%s debug=%s editor=%s version=%s processors=%d threads=%d reps=%d load=%s" % [
		"template" if OS.has_feature("template") else "editor", OS.is_debug_build(), OS.has_feature("editor"),
		Engine.get_version_info()["string"], OS.get_processor_count(), threads, reps, HeadlessWorld.load_average()])
	var workloads: Dictionary[String, Callable] = {
		"arith": arith, "arith_plain": arith_plain, "arith_untyped": arith_untyped, "calls": calls, "member": member, "member_read": member_read, "own": own, "method": method,
		"dictionary": dictionary,
		"array": array, "packed": packed, "strings": strings,
		"native_sha": native_sha, "native_split": native_split, "native_xml": native_xml,
	}
	for name: String in workloads:
		if not only.is_empty() and not only.has(name):
			continue
		var work: Callable = workloads[name]
		# Once on this thread first: every operator's evaluator is cached before two threads meet in it (godot#124010).
		work.call()
		var one: Array[float] = []
		var many: Array[float] = []
		for rep: int in range(reps):
			one.append(timed(work, 1))
			many.append(timed(work, threads))
		one.sort()
		many.sort()
		var one_ms: float = one[one.size() / 2]
		var many_ms: float = many[many.size() / 2]
		var ratio: float = many_ms / maxf(one_ms, 0.001)
		print("BENCH workload=%s one_ms=%.1f many_ms=%.1f ratio=%.2f speedup=%.2f" % [
			name, one_ms, many_ms, ratio, threads / ratio])
	quit(0)

## The wall time in ms of `count` threads each running `work` once.
func timed(work: Callable, count: int) -> float:
	var threads: Array[Thread] = []
	for index: int in range(count):
		threads.append(Thread.new())
	var started: int = Time.get_ticks_usec()
	for thread: Thread in threads:
		thread.start(work)
	for thread: Thread in threads:
		thread.wait_to_finish()
	return (Time.get_ticks_usec() - started) / 1000.0

func arith() -> int:
	var sum: int = 0
	for index: int in range(ARITH_ROUNDS):
		sum += (index * 3) % 7
		sum ^= index >> 2
	return sum

func arith_plain() -> int:
	var sum: int = 0
	for index: int in range(ARITH_ROUNDS):
		sum += (index * 3) & 7
		sum ^= index >> 2
	return sum

func arith_untyped() -> Variant:
	var sum: Variant = 0
	for index in range(ARITH_ROUNDS):
		sum += (index * 3) % 7
		sum ^= index >> 2
	return sum

func step(value: int, index: int) -> int:
	return value + (index & 3)

func calls() -> int:
	var sum: int = 0
	for index: int in range(CALL_ROUNDS):
		sum = step(sum, index)
	return sum

func member() -> int:
	var counter := Counter.new()
	for index: int in range(MEMBER_ROUNDS):
		counter.total += index & 7
	return counter.total

func member_read() -> int:
	var counter := Counter.new()
	counter.total = 3
	var sum: int = 0
	for index: int in range(MEMBER_ROUNDS):
		sum += counter.total
	return sum

func own() -> int:
	var counter := Counter.new()
	return counter.run(MEMBER_ROUNDS)

func method() -> int:
	var counter := Counter.new()
	for index: int in range(MEMBER_ROUNDS):
		counter.bump(index & 7)
	return counter.total

func dictionary() -> int:
	var seen: Dictionary = {}
	var sum: int = 0
	for index: int in range(MEMBER_ROUNDS):
		seen[index & 255] = index
		sum += seen[(index >> 1) & 255]
	return sum

func array() -> int:
	var kept: Array[int] = []
	kept.resize(64)
	var sum: int = 0
	for index: int in range(MEMBER_ROUNDS):
		kept[index & 63] = index
		sum += kept[(index >> 1) & 63]
	return sum

func packed() -> int:
	var kept := PackedInt64Array()
	kept.resize(64)
	var sum: int = 0
	for index: int in range(MEMBER_ROUNDS):
		kept[index & 63] = index
		sum += kept[(index >> 1) & 63]
	return sum

func strings() -> int:
	var sum: int = 0
	for index: int in range(STRING_ROUNDS):
		var name: String = "room %d" % (index & 1023)
		if name + "!" != "room 7!":
			sum += name.length()
	return sum

func native_sha() -> int:
	var sum: int = 0
	for index: int in range(SHA_ROUNDS):
		sum += text.sha256_text().length()
	return sum

func native_split() -> int:
	var sum: int = 0
	for index: int in range(SPLIT_ROUNDS):
		var parts: PackedStringArray = line.split(",")
		sum += " ".join(parts).length()
	return sum

func native_xml() -> int:
	var nodes: int = 0
	for index: int in range(XML_ROUNDS):
		var parser := XMLParser.new()
		if parser.open_buffer(document) != OK:
			return -1
		while parser.read() == OK:
			match parser.get_node_type():
				XMLParser.NODE_ELEMENT:
					nodes += parser.get_attribute_count()
					if parser.get_node_name() == "room":
						nodes += parser.get_named_attribute_value_safe("id").length()
				XMLParser.NODE_TEXT:
					nodes += parser.get_node_data().length()
				XMLParser.NODE_ELEMENT_END:
					nodes += 1
	return nodes
