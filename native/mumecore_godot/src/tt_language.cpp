#include "tt_language.h"

#include "mumeproto/TtKeys.h"
#include "mumeproto/TtScript.h"

#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#include <exception>
#include <string>

namespace godot {

namespace {
std::string utf8(const String &text) {
	const CharString chars = text.utf8();
	return std::string(chars.get_data(), static_cast<size_t>(chars.length()));
}

String from_utf8(const std::string &text) {
	return String::utf8(text.data(), static_cast<int64_t>(text.size()));
}

const char *severity_name(mumeproto::TtSeverity severity) {
	switch (severity) {
		case mumeproto::TtSeverity::Info:
			return "info";
		case mumeproto::TtSeverity::Warning:
			return "warning";
		case mumeproto::TtSeverity::Error:
			return "error";
	}
	return "info";
}

const char *pattern_kind_name(mumeproto::TtPatternKind kind) {
	switch (kind) {
		case mumeproto::TtPatternKind::Text:
			return "text";
		case mumeproto::TtPatternKind::Key:
			return "key";
		case mumeproto::TtPatternKind::Name:
			return "name";
	}
	return "text";
}

Dictionary pattern_of(const mumeproto::TtRulePattern &pattern) {
	Dictionary out;
	out["kind"] = String(pattern_kind_name(pattern.kind));
	out["source"] = from_utf8(pattern.source);
	out["key"] = from_utf8(pattern.key);
	const mumeproto::TtPattern &compiled = pattern.compiled;
	const bool text = pattern.kind == mumeproto::TtPatternKind::Text;
	out["anchor_start"] = text && compiled.anchorStart;
	out["anchor_end"] = text && compiled.anchorEnd;
	out["case_insensitive"] = text && compiled.caseInsensitive;
	out["max_arg"] = text ? compiled.maxArg : 0;
	out["literal"] = text ? from_utf8(compiled.requiredLiteral) : String();
	out["regex"] = text ? from_utf8(compiled.regexSource()) : String();
	PackedInt32Array groups;
	if (text) {
		for (const int arg : compiled.groupArgs()) {
			groups.push_back(arg);
		}
	}
	out["group_args"] = groups;
	return out;
}

// Runs `body`; an exception pushes one error and gives `fallback(why)` instead (FIX.823: nothing escapes into Godot).
template <typename F, typename G>
auto guarded(const char *method, F &&body, G &&fallback) -> decltype(body()) {
	String why;
	try {
		return body();
	} catch (const std::exception &e) {
		why = String::utf8(e.what());
	} catch (...) {
		why = "an exception of an unknown type";
	}
	UtilityFunctions::push_error("TtLanguage.", method, " failed: ", why);
	return fallback(why);
}

Dictionary rule_of(const mumeproto::TtRule &rule) {
	Dictionary out;
	out["kind"] = String(mumeproto::ttRuleVerb(rule.kind));
	out["name"] = from_utf8(rule.name);
	out["group"] = from_utf8(rule.group);
	out["enabled"] = rule.enabled;
	out["priority"] = rule.priority;
	out["priority_text"] = from_utf8(rule.priorityText);
	out["order"] = rule.order;
	out["line"] = rule.line;
	out["commands"] = from_utf8(rule.commands);
	out["style"] = from_utf8(rule.style);
	out["replace"] = from_utf8(rule.replace);
	out["places"] = from_utf8(rule.places);
	out["sound"] = from_utf8(rule.sound);
	out["value"] = from_utf8(rule.value);
	Array patterns;
	for (const auto &pattern : rule.patterns) {
		patterns.push_back(pattern_of(pattern));
	}
	out["patterns"] = patterns;
	return out;
}
} // namespace

void TtLanguage::_bind_methods() {
	ClassDB::bind_static_method("TtLanguage", D_METHOD("read", "text"), &TtLanguage::read);
	ClassDB::bind_static_method("TtLanguage", D_METHOD("normalize_key", "name"), &TtLanguage::normalize_key);
	ClassDB::bind_static_method("TtLanguage", D_METHOD("check_verb", "name"), &TtLanguage::check_verb);
}

Dictionary TtLanguage::read(const String &text) {
	return guarded("read", [&text]() { return read_unguarded(text); }, [](const String &why) {
		Dictionary failed;
		failed["line"] = 0;
		failed["column"] = 0;
		failed["severity"] = String("error");
		failed["message"] = "the reader failed: " + why;
		Array diagnostics;
		diagnostics.push_back(failed);
		Dictionary out;
		out["rules"] = Array();
		out["classes"] = Array();
		out["diagnostics"] = diagnostics;
		return out;
	});
}

Dictionary TtLanguage::read_unguarded(const String &text) {
	const mumeproto::TtRuleSet set = mumeproto::readTtRules(utf8(text));
	Array rules;
	for (const auto &rule : set.rules) {
		rules.push_back(rule_of(rule));
	}
	Array classes;
	for (const auto &named : set.classes) {
		Dictionary one;
		one["name"] = from_utf8(named.name);
		one["line"] = named.line;
		one["open"] = named.open;
		classes.push_back(one);
	}
	Array diagnostics;
	for (const auto &said : set.diagnostics) {
		Dictionary one;
		one["line"] = said.line;
		one["column"] = said.column;
		one["severity"] = String(severity_name(said.severity));
		one["message"] = from_utf8(said.message);
		diagnostics.push_back(one);
	}
	Dictionary out;
	out["rules"] = rules;
	out["classes"] = classes;
	out["diagnostics"] = diagnostics;
	return out;
}

String TtLanguage::normalize_key(const String &name) {
	return guarded(
			"normalize_key", [&name]() {
				const auto key = mumeproto::normalizeTtKey(utf8(name));
				return key ? from_utf8(*key) : String();
			},
			[](const String &) { return String(); });
}

String TtLanguage::check_verb(const String &name) {
	return guarded(
			"check_verb", [&name]() {
				const auto why = mumeproto::checkIndemmaVerbName(utf8(name));
				return why ? from_utf8(*why) : String();
			},
			[](const String &why) { return "the check failed: " + why; });
}

} // namespace godot
