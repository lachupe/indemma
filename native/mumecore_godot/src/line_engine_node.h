#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/string.hpp>

#include <memory>

namespace mumeproto {
class LineEngine;
}

namespace godot {

class LineEngineNode : public RefCounted {
	GDCLASS(LineEngineNode, RefCounted)

	std::unique_ptr<mumeproto::LineEngine> engine;

	template <typename R, typename F>
	R guarded(const char *method, R fallback, F &&body) const;
	template <typename F>
	void guarded(const char *method, F &&body) const;

protected:
	static void _bind_methods();

public:
	LineEngineNode();
	~LineEngineNode() override;

	String load_shipped(const String &json);
	Array set_rules(const Array &rules);
	Dictionary evaluate(const Dictionary &input);
	Dictionary explain(const Dictionary &input);
	String clean_line(const String &plain) const;
	String literal_text(const String &text) const;
	bool is_kind_id(const String &text) const;
	Dictionary pattern_info(const String &pattern) const;
	int64_t hits(const String &rule_id) const;
	void clear_hits();
	int64_t rule_count() const;
	int64_t shipped_count() const;
};

} // namespace godot
