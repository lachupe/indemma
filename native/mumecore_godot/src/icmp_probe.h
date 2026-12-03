// IcmpProbe: the link to MUME's packet loss, measured by ICMP echo (FEAT.466; the user, 2026-12-03: "Are there no
// available statically linkable ping libraries? C++?" ... "Ok, do it this way then"). LinkQuality
// (src/runtime/session/link_quality.gd) owns one while the link to MUME is connected and reads it each frame.
//
//   start(host, interval_ms)  a worker thread resolves `host`, sends one echo every interval_ms and waits up to 2 s for
//                             its reply (icmp_echo.h: the platform's own way, no privileges, no third-party library)
//   stop()                    stops and joins the thread (POSIX at once; Windows waits out an echo already sent)
//   take_results() -> Array   what was measured since the last call, oldest first: {rtt_ms: float} or {lost: true}
//   state() -> String         "ok"; "not_allowed" (the system refuses ICMP to this user: loss is n/a); "unresolved"
//                             (the host has no address yet; tried again every interval)
//   refuse_for_test(on)       the next start() acts as if the system refused the socket (EACCES), through the same path
//
// Nothing blocks the caller but stop(); the results are a queue under a mutex. Nothing is printed: a refused socket is a
// state, never an error.
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/string.hpp>

#include <atomic>
#include <condition_variable>
#include <deque>
#include <memory>
#include <mutex>
#include <string>
#include <thread>

namespace godot {

class IcmpProbe : public RefCounted {
	GDCLASS(IcmpProbe, RefCounted)

protected:
	static void _bind_methods();

public:
	// How long an echo waits for its reply.
	static constexpr int TIMEOUT_MS = 2000;

	IcmpProbe() = default;
	~IcmpProbe() override;

	void start(const String &host, int interval_ms);
	void stop();
	Array take_results();
	String state() const;
	void refuse_for_test(bool on);

private:
	void run(std::string host, int interval_ms);
	void run_loop(std::string host, int interval_ms);

	std::thread worker_;
	std::atomic<bool> stopping_{false};
	std::mutex mutex_;
	std::condition_variable wake_;
	// Under mutex_: the samples not yet taken (a negative number is lost) and the state's word.
	std::deque<double> results_;
	std::string state_ = "ok";
	bool refuse_ = false;
};

} // namespace godot
