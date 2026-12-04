// TtLanguage: the client language's reader (indemma-libs mumeproto TtScript.h, TtKeys.h; ADR 0214, FEAT.457) for
// GDScript. Stateless and static: nothing is kept between calls, any thread may call. What the rules do (aliases'
// expansion, #window, #target, sends) stays the client's command registry's (ADR 0214 item 7).
//
//   TtLanguage.read(text) -> {rules: Array[Dictionary], classes: Array[Dictionary], diagnostics: Array[Dictionary]}
//   TtLanguage.normalize_key(name) -> String     the canonical #macro key name, "" when it is no keyboard key
//   TtLanguage.check_verb(name) -> String        "" when `name` may be an Indemma verb, else why not
//
// A rule: {kind ("action", "alias", "gag", "highlight", "substitute", "variable", "macro", "route", "sound"), name,
// group, enabled, priority (float), priority_text, order, line, commands, style, replace, places, sound, value,
// patterns: Array of {kind ("text", "key", "name"), source, key, anchor_start, anchor_end, case_insensitive, max_arg,
// literal (the prefilter's), regex (one PCRE2 regex, Godot's RegEx syntax), group_args (group i's argument at index i;
// index 0 is the whole match)}}.
// A class: {name, line, open}. A diagnostic: {line, column, severity ("info", "warning", "error"), message}.
//
// No exception leaves a call (FIX.823, ADR 0223): one that throws pushes one error and answers as for bad input (read: no
// rules and an error diagnostic; normalize_key: ""; check_verb: why not).
#pragma once

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include <godot_cpp/variant/string.hpp>

namespace godot {

class TtLanguage : public RefCounted {
	GDCLASS(TtLanguage, RefCounted)

protected:
	static void _bind_methods();

public:
	static Dictionary read(const String &text);
	static String normalize_key(const String &name);
	static String check_verb(const String &name);

private:
	static Dictionary read_unguarded(const String &text);
};

} // namespace godot
