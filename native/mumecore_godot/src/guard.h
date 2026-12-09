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
