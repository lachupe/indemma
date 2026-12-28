#include "line_engine_node.h"

#include "guard.h"

#include "mumeproto/LineEngine.h"

#include <godot_cpp/variant/packed_string_array.hpp>
#include <godot_cpp/variant/utility_functions.hpp>

#include <QString>

#include <algorithm>
#include <vector>

namespace godot {

namespace {

QString qt(const String &text) {
	const CharString chars = text.utf8();
	return QString::fromUtf8(chars.get_data(), static_cast<qsizetype>(chars.length()));
}

String gd(const QString &text) {
	const QByteArray bytes = text.toUtf8();
	return String::utf8(bytes.constData(), bytes.size());
}

String text_of(const Dictionary &fields, const StringName &key) {
	return fields.has(key) ? String(fields[key]) : String();
}

bool flag_of(const Dictionary &fields, const StringName &key, bool otherwise) {
	return fields.has(key) ? bool(fields[key]) : otherwise;
}

int number_of(const Dictionary &fields, const StringName &key, int otherwise) {
	return fields.has(key) ? int(fields[key]) : otherwise;
}

mumeproto::FateRuleSpec spec_of(const Dictionary &fields) {
	using namespace mumeproto;
	FateRuleSpec spec;
	const String kind = text_of(fields, "kind");
	if (kind == "mark") {
		spec.kind = FateRuleKindEnum::MARK;
	} else if (kind == "reaction") {
		spec.kind = FateRuleKindEnum::REACTION;
	} else if (kind == "action") {
		spec.kind = FateRuleKindEnum::ACTION;
	} else {
		spec.kind = FateRuleKindEnum::LEVEL;
	}
	spec.layer = static_cast<FateLayerEnum>(std::clamp(number_of(fields, "layer", 1), 0, 2));
	spec.id = qt(text_of(fields, "id"));
	spec.source = qt(text_of(fields, "source"));
	spec.pattern = qt(text_of(fields, "pattern"));
	spec.kindId = qt(text_of(fields, "kind_id"));
	if (fields.has("level")) {
		spec.level = number_of(fields, "level", 0);
	}
	if (fields.has("zone")) {
		spec.zone = qt(text_of(fields, "zone"));
	}
	if (fields.has("colour")) {
		spec.colour = qt(text_of(fields, "colour"));
	}
	if (fields.has("sound")) {
		spec.sound = qt(text_of(fields, "sound"));
	}
	spec.off = flag_of(fields, "off", false);
	spec.bold = flag_of(fields, "bold", false);
	spec.attention = number_of(fields, "attention", 1);
	spec.partSlot = number_of(fields, "part_slot", 0);
	spec.partText = qt(text_of(fields, "part_text"));
	spec.enabled = flag_of(fields, "enabled", true);
	return spec;
}

Dictionary decision_of(const mumeproto::FateDecision &decision) {
	Dictionary out;
	out["field"] = gd(decision.field);
	out["layer"] = static_cast<int>(decision.layer);
	out["rule_id"] = gd(decision.ruleId);
	out["source"] = gd(decision.source);
	out["shipped"] = decision.shipped;
	out["reaction"] = decision.reaction;
	return out;
}

Dictionary fate_of(const mumeproto::LineFate &fate) {
	Dictionary out;
	out["cleaned"] = gd(fate.cleaned);
	out["kind_id"] = gd(fate.kindId);
	out["level"] = fate.level;
	out["route"] = gd(logRouteName(fate.route));
	out["zone"] = gd(fate.zone);
	out["sound"] = gd(fate.sound);
	if (fate.mark.has_value()) {
		Dictionary mark;
		mark["colour"] = gd(fate.mark->colour);
		mark["bold"] = fate.mark->bold;
		mark["attention"] = fate.mark->attention;
		mark["start"] = fate.mark->start;
		mark["end"] = fate.mark->end;
		out["mark"] = mark;
	}
	Array actions;
	for (const mumeproto::FiredAction &fired : fate.actions) {
		Dictionary one;
		one["id"] = gd(fired.id);
		Dictionary captures;
		for (size_t i = 0; i < fired.captures.size(); ++i) {
			captures[String::num_int64(static_cast<int64_t>(i))] = gd(fired.captures[i]);
		}
		one["captures"] = captures;
		actions.push_back(one);
	}
	out["actions"] = actions;
	Array decisions;
	for (const mumeproto::FateDecision &decision : fate.decisions) {
		decisions.push_back(decision_of(decision));
	}
	out["decisions"] = decisions;
	Array matched;
	for (const mumeproto::FateDecision &decision : fate.matched) {
		matched.push_back(decision_of(decision));
	}
	out["matched"] = matched;
	return out;
}

mumeproto::LineInput input_of(const Dictionary &fields) {
	mumeproto::LineInput input;
	input.plain = qt(text_of(fields, "plain"));
	input.ansi = qt(text_of(fields, "ansi"));
	input.own = flag_of(fields, "own", false);
	if (fields.has("about")) {
		input.about = qt(text_of(fields, "about"));
	}
	if (fields.has("tags")) {
		const PackedStringArray names = fields["tags"];
		for (const String &name : names) {
			const auto tag = lineTagFromName(qt(name));
			if (tag.has_value()) {
				input.tags.insert(*tag);
			}
		}
	}
	if (fields.has("xml")) {
		const Array places = fields["xml"];
		for (int64_t i = 0; i < places.size(); ++i) {
			const Dictionary place = places[i];
			XmlSpan span;
			span.element = i + 1;
			span.name = text_of(place, "tag").utf8().get_data();
			span.start = number_of(place, "start", 0);
			span.end = number_of(place, "end", 0);
			span.continued = flag_of(place, "continued", false);
			if (span.start >= 0 && span.start < span.end && span.end <= input.plain.size()) {
				input.xml.push_back(span);
			}
		}
	}
	if (fields.has("given")) {
		const Dictionary given = fields["given"];
		mumeproto::LineGiven pre;
		pre.level = number_of(given, "level", 2);
		pre.route = text_of(given, "route") == "screen" ? LogRouteEnum::SCREEN : LogRouteEnum::LOG;
		pre.ruleId = qt(text_of(given, "rule"));
		pre.kindId = mumeproto::LineEngine::kindIdOfRuleId(pre.ruleId);
		input.given = pre;
	}
	input.wantFate = flag_of(fields, "want_fate", true);
	input.wantActions = flag_of(fields, "want_actions", true);
	return input;
}

} // namespace

template <typename R, typename F>
R LineEngineNode::guarded(const char *method, R fallback, F &&body) const {
	return guarded_call([&body]() -> R { return body(); }, [method, &fallback](const String &why) -> R {
		UtilityFunctions::push_error("LineEngineNode: ", method, ": ", why);
		return fallback;
	});
}

template <typename F>
void LineEngineNode::guarded(const char *method, F &&body) const {
	guarded(method, true, [&body]() {
		body();
		return true;
	});
}

LineEngineNode::LineEngineNode() : engine(std::make_unique<mumeproto::LineEngine>()) {}

LineEngineNode::~LineEngineNode() = default;

void LineEngineNode::_bind_methods() {
	ClassDB::bind_method(D_METHOD("load_shipped", "json"), &LineEngineNode::load_shipped);
	ClassDB::bind_method(D_METHOD("set_rules", "rules"), &LineEngineNode::set_rules);
	ClassDB::bind_method(D_METHOD("evaluate", "input"), &LineEngineNode::evaluate);
	ClassDB::bind_method(D_METHOD("explain", "input"), &LineEngineNode::explain);
	ClassDB::bind_method(D_METHOD("clean_line", "plain"), &LineEngineNode::clean_line);
	ClassDB::bind_method(D_METHOD("literal_text", "text"), &LineEngineNode::literal_text);
	ClassDB::bind_method(D_METHOD("is_kind_id", "text"), &LineEngineNode::is_kind_id);
	ClassDB::bind_method(D_METHOD("pattern_info", "pattern"), &LineEngineNode::pattern_info);
	ClassDB::bind_method(D_METHOD("hits", "rule_id"), &LineEngineNode::hits);
	ClassDB::bind_method(D_METHOD("clear_hits"), &LineEngineNode::clear_hits);
	ClassDB::bind_method(D_METHOD("rule_count"), &LineEngineNode::rule_count);
	ClassDB::bind_method(D_METHOD("shipped_count"), &LineEngineNode::shipped_count);
}

String LineEngineNode::load_shipped(const String &json) {
	return guarded("load_shipped", String("the engine failed"), [&]() -> String {
		QString error;
		const CharString chars = json.utf8();
		const QByteArray bytes(chars.get_data(), static_cast<qsizetype>(chars.length()));
		if (engine->loadShipped(bytes, &error)) {
			return String();
		}
		return error.isEmpty() ? String("the shipped rules could not be read") : gd(error);
	});
}

Array LineEngineNode::set_rules(const Array &rules) {
	return guarded("set_rules", Array(), [&]() -> Array {
		std::vector<mumeproto::FateRuleSpec> specs;
		specs.reserve(static_cast<size_t>(rules.size()));
		for (int64_t i = 0; i < rules.size(); ++i) {
			specs.push_back(spec_of(rules[i]));
		}
		Array out;
		for (const mumeproto::LineEngine::RuleStatus &status : engine->setRules(specs)) {
			Dictionary one;
			one["id"] = gd(status.id);
			one["error"] = gd(status.error);
			out.push_back(one);
		}
		return out;
	});
}

Dictionary LineEngineNode::evaluate(const Dictionary &input) {
	return guarded("evaluate", Dictionary(), [&]() -> Dictionary { return fate_of(engine->evaluate(input_of(input))); });
}

Dictionary LineEngineNode::explain(const Dictionary &input) {
	return guarded("explain", Dictionary(), [&]() -> Dictionary { return fate_of(engine->explain(input_of(input))); });
}

String LineEngineNode::clean_line(const String &plain) const {
	return guarded("clean_line", plain, [&]() -> String { return gd(mumeproto::cleanLine(qt(plain))); });
}

String LineEngineNode::literal_text(const String &text) const {
	return guarded("literal_text", text, [&]() -> String { return gd(mumeproto::PowwowPattern::literalText(qt(text))); });
}

bool LineEngineNode::is_kind_id(const String &text) const {
	return guarded("is_kind_id", false, [&]() -> bool { return mumeproto::LineEngine::isKindId(qt(text)); });
}

Dictionary LineEngineNode::pattern_info(const String &pattern) const {
	return guarded("pattern_info", Dictionary(), [&]() -> Dictionary {
		const mumeproto::PowwowPattern compiled = mumeproto::PowwowPattern::compile(qt(pattern));
		Dictionary out;
		out["error"] = gd(compiled.error());
		PackedInt32Array order;
		for (const int slot : compiled.slotOrder()) {
			order.push_back(slot);
		}
		out["slots"] = order;
		return out;
	});
}

int64_t LineEngineNode::hits(const String &rule_id) const {
	return guarded("hits", int64_t(0), [&]() -> int64_t { return engine->hits(qt(rule_id)); });
}

void LineEngineNode::clear_hits() {
	guarded("clear_hits", [&]() { engine->clearHits(); });
}

int64_t LineEngineNode::rule_count() const {
	return guarded("rule_count", int64_t(0), [&]() -> int64_t { return static_cast<int64_t>(engine->ruleCount()); });
}

int64_t LineEngineNode::shipped_count() const {
	return guarded("shipped_count", int64_t(0), [&]() -> int64_t { return static_cast<int64_t>(engine->shippedCount()); });
}

} // namespace godot
