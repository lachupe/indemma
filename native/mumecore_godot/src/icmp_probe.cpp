// IcmpProbe (icmp_probe.h; FEAT.466).
#include "icmp_probe.h"

#include "icmp_echo.h"

#include <godot_cpp/variant/dictionary.hpp>

#include <chrono>

namespace godot {

namespace {
// At most this many samples wait to be taken (a reader that stopped reading loses the oldest).
constexpr size_t KEEP = 600;
} // namespace

void IcmpProbe::_bind_methods() {
	ClassDB::bind_method(D_METHOD("start", "host", "interval_ms"), &IcmpProbe::start);
	ClassDB::bind_method(D_METHOD("stop"), &IcmpProbe::stop);
	ClassDB::bind_method(D_METHOD("take_results"), &IcmpProbe::take_results);
	ClassDB::bind_method(D_METHOD("state"), &IcmpProbe::state);
	ClassDB::bind_method(D_METHOD("refuse_for_test", "on"), &IcmpProbe::refuse_for_test);
}

IcmpProbe::~IcmpProbe() {
	stop();
}

void IcmpProbe::start(const String &host, int interval_ms) {
	stop();
	const CharString chars = host.utf8();
	std::string name(chars.get_data(), static_cast<size_t>(chars.length()));
	{
		std::lock_guard<std::mutex> lock(mutex_);
		results_.clear();
		state_ = "ok";
	}
	stopping_.store(false);
	// ADR 0223: nothing at this edge may end the game. A thread the system will not give (std::system_error) leaves the
	// probe off, as a refused socket does: loss reads n/a.
	try {
		worker_ = std::thread(&IcmpProbe::run, this, std::move(name), interval_ms < 100 ? 100 : interval_ms);
	} catch (...) {
		std::lock_guard<std::mutex> lock(mutex_);
		state_ = "not_allowed";
	}
}

void IcmpProbe::stop() {
	if (!worker_.joinable()) {
		return;
	}
	{
		std::lock_guard<std::mutex> lock(mutex_);
		stopping_.store(true);
	}
	wake_.notify_all();
	worker_.join();
}

Array IcmpProbe::take_results() {
	std::deque<double> taken;
	{
		std::lock_guard<std::mutex> lock(mutex_);
		taken.swap(results_);
	}
	Array out;
	for (const double rtt : taken) {
		Dictionary sample;
		if (rtt < 0.0) {
			sample["lost"] = true;
		} else {
			sample["rtt_ms"] = rtt;
		}
		out.push_back(sample);
	}
	return out;
}

String IcmpProbe::state() const {
	std::lock_guard<std::mutex> lock(const_cast<std::mutex &>(mutex_));
	return String(state_.c_str());
}

void IcmpProbe::refuse_for_test(bool on) {
	std::lock_guard<std::mutex> lock(mutex_);
	refuse_ = on;
}

// ADR 0223: an exception escaping a std::thread calls std::terminate and ends the game; the worker catches all and
// leaves the probe off.
void IcmpProbe::run(std::string host, int interval_ms) {
	try {
		run_loop(std::move(host), interval_ms);
	} catch (...) {
		std::lock_guard<std::mutex> lock(mutex_);
		state_ = "not_allowed";
	}
}

void IcmpProbe::run_loop(std::string host, int interval_ms) {
	using Clock = std::chrono::steady_clock;
	std::unique_ptr<icmp::Echo> echo;
	uint16_t sequence = 0;
	Clock::time_point next = Clock::now();
	while (!stopping_.load()) {
		if (!echo) {
			bool refuse;
			{
				std::lock_guard<std::mutex> lock(mutex_);
				refuse = refuse_;
			}
			const icmp::Opened opened = icmp::open(host, refuse, echo);
			if (opened == icmp::Opened::NotAllowed) {
				std::lock_guard<std::mutex> lock(mutex_);
				state_ = "not_allowed";
				return; // the system will not change its mind while we run
			}
			std::lock_guard<std::mutex> lock(mutex_);
			state_ = opened == icmp::Opened::Ok ? "ok" : "unresolved";
		}
		if (echo) {
			const double rtt = echo->ping(++sequence, TIMEOUT_MS, stopping_);
			if (stopping_.load()) {
				return;
			}
			std::lock_guard<std::mutex> lock(mutex_);
			results_.push_back(rtt);
			while (results_.size() > KEEP) {
				results_.pop_front();
			}
		}
		next += std::chrono::milliseconds(interval_ms);
		const Clock::time_point now = Clock::now();
		if (next < now) {
			next = now;
		}
		std::unique_lock<std::mutex> lock(mutex_);
		wake_.wait_until(lock, next, [this] { return stopping_.load(); });
	}
}

} // namespace godot
