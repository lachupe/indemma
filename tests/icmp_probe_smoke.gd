# tier: fast
extends "res://tests/test_support.gd"

# FEAT.466: the native ICMP probe (IcmpProbe, native/mumecore_godot/src/icmp_probe.h) on this machine, against 127.0.0.1
# only (nothing leaves the machine):
#
#   - a refused socket (refuse_for_test: EACCES through the same path) is the state "not_allowed", quietly: no result,
#     no error, and stop() returns at once;
#   - a host with no address is "unresolved";
#   - echoes to 127.0.0.1 come back as {rtt_ms} where the system allows ping sockets (Linux: net.ipv4.ping_group_range
#     covers the user); where it does not, that part is skipped with a line.
#
# Skipped where the extension is not built (tools/build_native.sh --only=mumecore_godot).
#
#   ./run.sh --headless --script tests/icmp_probe_smoke.gd

var failed: bool = false

func run() -> void:
	if not ClassDB.class_exists(LinkQuality.PROBE_CLASS):
		skip("IcmpProbe is not built here (libmumecore_godot)")
		return
	# The refusal: the C++ path of EACCES/EPERM, forced.
	var refused: Object = LinkQuality.native_probe()
	refused.call(&"refuse_for_test", true)
	refused.call(&"start", "127.0.0.1", 100)
	if not await await_until(func() -> bool: return str(refused.call(&"state")) != "ok", 5.0, "the refused probe's state"):
		return
	check(str(refused.call(&"state")) == "not_allowed", "a refused socket is not_allowed: %s" % refused.call(&"state"))
	check((refused.call(&"take_results") as Array).is_empty(), "a refused probe measures nothing")
	var began: int = Time.get_ticks_msec()
	refused.call(&"stop")
	check(Time.get_ticks_msec() - began < 500, "stop() returns at once")

	# No address.
	var nowhere: Object = LinkQuality.native_probe()
	nowhere.call(&"start", "no-such-host.invalid", 100)
	if not await await_until(func() -> bool: return str(nowhere.call(&"state")) != "ok", 15.0, "the unresolved probe's state"):
		return
	check(str(nowhere.call(&"state")) == "unresolved", "a host with no address is unresolved: %s" % nowhere.call(&"state"))
	nowhere.call(&"stop")

	# Echoes to this machine.
	var probe: Object = LinkQuality.native_probe()
	probe.call(&"start", "127.0.0.1", 100)
	var got: Array = []
	var collect := func() -> bool:
		got.append_array(probe.call(&"take_results"))
		return got.size() >= 3 or str(probe.call(&"state")) != "ok"
	if not await await_until(collect, 10.0, "three echoes to 127.0.0.1"):
		return
	if str(probe.call(&"state")) == "not_allowed":
		print("icmp_probe: this system does not allow ping sockets to this user; the echo part is skipped")
	else:
		for sample: Variant in got:
			var fields: Dictionary = sample
			check(fields.has("rtt_ms") and float(fields["rtt_ms"]) >= 0.0 and float(fields["rtt_ms"]) < 1000.0,
				"127.0.0.1 answers: %s" % str(fields))
		print("icmp_probe: %d echoes, first %.3f ms" % [got.size(), float((got[0] as Dictionary).get("rtt_ms", -1.0))])
	began = Time.get_ticks_msec()
	probe.call(&"stop")
	check(Time.get_ticks_msec() - began < 500, "stop() joins at once")

	if not failed:
		print("PASS: icmp probe")
	end_test(1 if failed else 0)
