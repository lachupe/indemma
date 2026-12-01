// NativeGagIndex: the Gag matcher in C++ (FEAT.34), GagIndex (src/runtime/session/gags/gag_index.gd) line for line.
#pragma once

#include <godot_cpp/classes/reg_ex.hpp>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/string.hpp>

#include <cstdint>
#include <map>
#include <unordered_map>
#include <vector>

namespace godot {

class NativeGagIndex : public RefCounted {
	GDCLASS(NativeGagIndex, RefCounted)

public:
	enum Kind { KIND_EXACT = 0, KIND_WORD = 1, KIND_GENERAL = 2 };

private:
	struct StringHash {
		size_t operator()(const String &text) const { return text.hash(); }
	};
	struct Rule {
		Ref<RegEx> regex;
		int kind = KIND_GENERAL;
		String key;
	};
	std::map<int64_t, Rule> rules;
	std::unordered_map<String, std::vector<int64_t>, StringHash> exact;
	std::unordered_map<String, std::vector<int64_t>, StringHash> words;
	std::vector<int64_t> general;

protected:
	static void _bind_methods();

public:
	// Adds (or replaces) rule `id`; false, and nothing added, where the regex does not compile or the id is negative.
	bool add_rule(int64_t id, const String &regex);
	bool remove_rule(int64_t id);
	// The smallest id among the rules matching `line`, or -1.
	int64_t match_line(const String &line) const;
	void clear();
	int64_t rule_count() const;
	// GagIndex.analyse(): [kind, key].
	static Array analyse(const String &regex);
	String version() const;
};

} // namespace godot
