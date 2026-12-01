// NativeGagIndex (FEAT.34): GagIndex (src/runtime/session/gags/gag_index.gd) in C++, line for line. The header there says what
// the index is; tests/gag_engine_smoke.gd holds the two to the same answers.
#include "gag_index.h"

#include <godot_cpp/classes/reg_ex_match.hpp>

#include <algorithm>
#include <string>
#include <unordered_set>

namespace godot {

namespace {

void insert_sorted(std::vector<int64_t> &sorted, int64_t id) {
	sorted.insert(std::lower_bound(sorted.begin(), sorted.end(), id), id);
}

void remove_sorted(std::vector<int64_t> &sorted, int64_t id) {
	auto at = std::lower_bound(sorted.begin(), sorted.end(), id);
	if (at != sorted.end() && *at == id) {
		sorted.erase(at);
	}
}

// The ids of `sorted` below `limit` (all where limit < 0), appended to `out`.
void append_below(const std::vector<int64_t> &sorted, int64_t limit, std::vector<int64_t> &out) {
	auto end = limit < 0 ? sorted.end() : std::lower_bound(sorted.begin(), sorted.end(), limit);
	out.insert(out.end(), sorted.begin(), end);
}

bool is_alnum(char32_t c) {
	return (c >= U'0' && c <= U'9') || (c >= U'A' && c <= U'Z') || (c >= U'a' && c <= U'z');
}

int64_t class_end(const String &regex, int64_t start) {
	const int64_t size = regex.length();
	int64_t index = start + 1;
	if (index < size && regex[index] == U'^') {
		index += 1;
	}
	if (index < size && regex[index] == U']') {
		index += 1;
	}
	while (index < size && regex[index] != U']') {
		index += regex[index] == U'\\' ? 2 : 1;
	}
	return index + 1;
}

int64_t group_end(const String &regex, int64_t start) {
	const int64_t size = regex.length();
	int64_t depth = 0;
	int64_t index = start;
	while (index < size) {
		const char32_t c = regex[index];
		if (c == U'\\') {
			index += 2;
			continue;
		}
		if (c == U'[') {
			index = class_end(regex, index);
			continue;
		}
		if (c == U'(') {
			depth += 1;
		} else if (c == U')') {
			depth -= 1;
			if (depth == 0) {
				return index + 1;
			}
		}
		index += 1;
	}
	return -1;
}

Array result(int kind, const String &key) {
	Array out;
	out.push_back(kind);
	out.push_back(key);
	return out;
}

String joined(const std::vector<char32_t> &items, size_t start, size_t end) {
	std::u32string text(items.begin() + start, items.begin() + end);
	return String(text.c_str());
}

} // namespace

void NativeGagIndex::_bind_methods() {
	ClassDB::bind_method(D_METHOD("add_rule", "id", "regex"), &NativeGagIndex::add_rule);
	ClassDB::bind_method(D_METHOD("remove_rule", "id"), &NativeGagIndex::remove_rule);
	ClassDB::bind_method(D_METHOD("match_line", "line"), &NativeGagIndex::match_line);
	ClassDB::bind_method(D_METHOD("clear"), &NativeGagIndex::clear);
	ClassDB::bind_method(D_METHOD("rule_count"), &NativeGagIndex::rule_count);
	ClassDB::bind_static_method("NativeGagIndex", D_METHOD("analyse", "regex"), &NativeGagIndex::analyse);
	ClassDB::bind_method(D_METHOD("version"), &NativeGagIndex::version);
}

String NativeGagIndex::version() const {
	return "gag_index 1 (GagIndex of 2026-10-15)";
}

bool NativeGagIndex::add_rule(int64_t id, const String &regex) {
	if (id < 0) {
		return false;
	}
	Ref<RegEx> compiled;
	compiled.instantiate();
	if (compiled->compile(regex, false) != OK) {
		return false;
	}
	remove_rule(id);
	const Array found = analyse(regex);
	Rule rule;
	rule.regex = compiled;
	rule.kind = int(found[0]);
	rule.key = found[1];
	switch (rule.kind) {
		case KIND_EXACT:
			insert_sorted(exact[rule.key], id);
			break;
		case KIND_WORD:
			insert_sorted(words[rule.key], id);
			break;
		default:
			insert_sorted(general, id);
			break;
	}
	rules[id] = rule;
	return true;
}

bool NativeGagIndex::remove_rule(int64_t id) {
	auto at = rules.find(id);
	if (at == rules.end()) {
		return false;
	}
	const Rule &rule = at->second;
	switch (rule.kind) {
		case KIND_EXACT: {
			auto bucket = exact.find(rule.key);
			remove_sorted(bucket->second, id);
			if (bucket->second.empty()) {
				exact.erase(bucket);
			}
		} break;
		case KIND_WORD: {
			auto bucket = words.find(rule.key);
			remove_sorted(bucket->second, id);
			if (bucket->second.empty()) {
				words.erase(bucket);
			}
		} break;
		default:
			remove_sorted(general, id);
			break;
	}
	rules.erase(at);
	return true;
}

void NativeGagIndex::clear() {
	rules.clear();
	exact.clear();
	words.clear();
	general.clear();
}

int64_t NativeGagIndex::rule_count() const {
	return int64_t(rules.size());
}

int64_t NativeGagIndex::match_line(const String &line) const {
	int64_t best = -1;
	auto hit = exact.find(line);
	if (hit != exact.end() && !hit->second.empty()) {
		best = hit->second.front();
	}
	std::vector<int64_t> candidates;
	append_below(general, best, candidates);
	if (!words.empty()) {
		std::unordered_set<String, StringHash> seen;
		const int64_t size = line.length();
		const char32_t *text = line.ptr();
		int64_t start = 0;
		while (start < size) {
			if (text[start] == U' ') {
				start += 1;
				continue;
			}
			int64_t end = start;
			while (end < size && text[end] != U' ') {
				end += 1;
			}
			const String word = line.substr(start, end - start);
			start = end;
			if (!seen.insert(word).second) {
				continue;
			}
			auto bucket = words.find(word);
			if (bucket != words.end()) {
				append_below(bucket->second, best, candidates);
			}
		}
	}
	if (candidates.empty()) {
		return best;
	}
	std::sort(candidates.begin(), candidates.end());
	for (const int64_t id : candidates) {
		if (best >= 0 && id >= best) {
			break;
		}
		if (rules.at(id).regex->search(line).is_valid()) {
			return id;
		}
	}
	return best;
}

Array NativeGagIndex::analyse(const String &regex) {
	const int64_t size = regex.length();
	int64_t index = 0;
	bool anchored_start = false;
	bool anchored_end = false;
	if (size > 0 && regex[0] == U'^') {
		anchored_start = true;
		index = 1;
	}
	// The items: a literal character, or 0 for a break.
	std::vector<char32_t> items;
	while (index < size) {
		const char32_t c = regex[index];
		if (c == U'\\') {
			if (index + 1 >= size) {
				return result(KIND_GENERAL, String());
			}
			const char32_t next = regex[index + 1];
			items.push_back(is_alnum(next) ? 0 : next);
			index += 2;
		} else if (c == U'[') {
			index = class_end(regex, index);
			items.push_back(0);
		} else if (c == U'(') {
			index = group_end(regex, index);
			if (index < 0) {
				return result(KIND_GENERAL, String());
			}
			items.push_back(0);
		} else if (c == U'*' || c == U'+' || c == U'?') {
			if (!items.empty()) {
				items.back() = 0;
			}
			items.push_back(0);
			index += 1;
		} else if (c == U'{') {
			const int64_t close = regex.find("}", index);
			if (!items.empty()) {
				items.back() = 0;
			}
			items.push_back(0);
			index = close > index ? close + 1 : index + 1;
		} else if (c == U'|' || c == U')') {
			return result(KIND_GENERAL, String());
		} else if (c == U'$') {
			if (index == size - 1) {
				anchored_end = true;
			} else {
				items.push_back(0);
			}
			index += 1;
		} else if (c == U'^' || c == U'.') {
			items.push_back(0);
			index += 1;
		} else {
			items.push_back(c);
			index += 1;
		}
	}
	const bool any_break = std::find(items.begin(), items.end(), char32_t(0)) != items.end();
	if (anchored_start && anchored_end && !any_break) {
		return result(KIND_EXACT, joined(items, 0, items.size()));
	}
	const size_t count = items.size();
	size_t start = 0;
	while (start < count) {
		if (items[start] == 0 || items[start] == U' ') {
			start += 1;
			continue;
		}
		size_t end = start;
		while (end < count && items[end] != 0 && items[end] != U' ') {
			end += 1;
		}
		const bool left = (start == 0 && anchored_start) || (start > 0 && items[start - 1] == U' ');
		const bool right = (end == count && anchored_end) || (end < count && items[end] == U' ');
		if (left && right) {
			return result(KIND_WORD, joined(items, start, end));
		}
		start = end;
	}
	return result(KIND_GENERAL, String());
}

} // namespace godot
