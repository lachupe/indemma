// The one guard of the core's binding (FIX.823, ADR 0223): no exception leaves a method Godot calls. Every bound method
// runs its body through guarded_call() (by its class's guarded()); what throws is caught here and only here, and
// `on_fault(why)` decides what the caller gets instead: MumeCoreGodot turns it into a core fault that closes the link
// with its reason, TtLanguage into an answer that says the reader failed. tests/test_native_guards.py forbids a bound
// method that does not start with guarded() and a catch anywhere else in the binding.
#pragma once

#include <godot_cpp/variant/string.hpp>

#include <exception>

namespace godot {

template <typename F, typename G>
auto guarded_call(F &&body, G &&on_fault) -> decltype(body()) {
	String why;
	try {
		return body();
	} catch (const std::exception &e) {
		why = String::utf8(e.what());
	} catch (...) {
		why = "an exception of an unknown type";
	}
	return on_fault(why);
}

} // namespace godot
