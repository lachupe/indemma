class_name RuleHelpers
extends RefCounted

const BUILTIN_VAR_SPECS: Array[Array] = [
	["target", "Current Red Target word (mob, player, room item, or door)"],
	["selected", "Current Blue Selection word (ally, item, or door)"],
	["selected_kind", "Kind of Blue Selection (self, figure, room_item, inventory, equipment, container_item, door)"],
	["door", "Current door word and direction (e.g. gate east)"],
	["effort", "Client-local spellcasting speed (quick, fast, normal, careful, thorough)"],
	["cast_effort", "Spellcasting word prepended inline (empty when normal/server default)"],
	["tell", "Name of the last player who sent you a tell"],
	["tellers", "Recent tell partners"],
	["me", "Your character name"],
	["follower", "Picked follower word"],
	["gmcp.hp", "Live GMCP vitals / character values (gmcp.*)"],
	["map.door.north", "Map door name in a direction (map.door.DIR)"],
]

static func test_action_pattern(pattern: String, sample: String, fates: LineFates = null) -> Dictionary:
	var clean_pat: String = pattern.strip_edges()
	if clean_pat.is_empty():
		return {"matched": false, "error": "Enter a pattern.", "captures": {}}
	var err: String = fates.error_of(clean_pat) if fates != null else LineFates.pattern_error(clean_pat)
	if not err.is_empty():
		return {"matched": false, "error": err, "captures": {}}
	if sample.strip_edges().is_empty():
		return {"matched": false, "error": "", "captures": {}}
	var native: RefCounted = fates.checker() if fates != null else LineFates.make_engine()
	if native == null:
		return {"matched": false, "error": "", "captures": {}}
	native.call(&"set_rules", [{"kind": "action", "id": "trial", "pattern": clean_pat}])
	var fate: Dictionary = native.call(&"evaluate", {"plain": sample, "want_fate": false})
	for hit: Variant in fate.get("actions", []):
		if hit is Dictionary and str((hit as Dictionary).get("id", "")) == "trial":
			var raw_caps: Variant = (hit as Dictionary).get("captures", {})
			return {"matched": true, "error": "", "captures": raw_caps if raw_caps is Dictionary else {}}
	return {"matched": false, "error": "", "captures": {}}

static func format_captures(captures: Dictionary) -> String:
	if captures.is_empty():
		return ""
	var keys: Array = captures.keys()
	keys.sort()
	var parts: PackedStringArray = []
	for key: Variant in keys:
		var k: String = str(key)
		if k == "0":
			continue
		parts.append("$%s=%s" % [k, str(captures[key])])
	return ", ".join(parts)

static func preview_alias(engine: CommandEngine, body: String, args_text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	if engine == null or body.strip_edges().is_empty():
		return out
	var trimmed_args: String = args_text.strip_edges()
	var words: PackedStringArray = CommandEngine.arguments(trimmed_args)
	var context: Dictionary = {"0": trimmed_args}
	for i: int in range(words.size()):
		context[str(i + 1)] = words[i]
	for step: String in CommandEngine.split_commands(body, true):
		var clean_step: String = step.strip_edges()
		if clean_step.is_empty():
			continue
		out.append(engine.substitute(clean_step, context, false))
	return out

static func alias_usages(alias_name: String, engine: CommandEngine, rows: Array[ActionButtons]) -> PackedStringArray:
	var needle: String = alias_name.strip_edges().to_lower()
	var out: PackedStringArray = []
	if needle.is_empty():
		return out
	for row: ActionButtons in rows:
		if row == null:
			continue
		for entry: Dictionary in row.entries:
			var cmd: String = str(entry.get("command", "")).strip_edges()
			if _uses_alias_word(cmd, needle):
				out.append("Slot %d" % (row.first_slot + row.place_of(entry)))
	if engine != null:
		var all_binds: Dictionary = engine.effective_bindings()
		var keys: Array = all_binds.keys()
		keys.sort()
		for k: Variant in keys:
			var key_str: String = str(k)
			var bound: Array = all_binds[k]
			var cmd: String = str(bound[0]).strip_edges()
			if _uses_alias_word(cmd, needle):
				out.append(InputBindings.shown_key(key_str))
	return out

static func _uses_alias_word(command: String, needle: String) -> bool:
	if command.is_empty():
		return false
	for part: String in CommandEngine.split_commands(command, true):
		var first: String = part.strip_edges().get_slice(" ", 0).to_lower()
		if first == needle:
			return true
	return false

static func resolve_binding_command(command: String, rows: Array[ActionButtons]) -> String:
	var trimmed: String = command.strip_edges()
	if not trimmed.begins_with("#slot "):
		return command
	var rest: String = trimmed.trim_prefix("#slot ").strip_edges()
	if not rest.is_valid_int():
		return command
	var slot_num: int = rest.to_int()
	var slot_label: String = slot_name_of(slot_num, rows)
	if slot_label.is_empty():
		return command
	return "%s → %s" % [trimmed, slot_label]

static func slot_name_of(slot_num: int, rows: Array[ActionButtons]) -> String:
	for row: ActionButtons in rows:
		if row == null:
			continue
		if slot_num >= row.first_slot and slot_num < row.first_slot + row.places:
			var entry: Dictionary = row.entry_at(slot_num - row.first_slot)
			if entry.is_empty():
				return "(empty)"
			return str(entry.get("name", entry.get("label", "")))
	return ""

static func builtin_var_rows(engine: CommandEngine) -> Array[Array]:
	var out: Array[Array] = []
	for spec: Array in BUILTIN_VAR_SPECS:
		var var_name: String = str(spec[0])
		var desc: String = str(spec[1])
		var live_val: String = ""
		if engine != null:
			var raw: Variant = engine.value_of(var_name, {})
			if raw != null:
				live_val = str(raw)
		out.append([var_name, live_val if not live_val.is_empty() else "—", desc])
	return out

static func files_summary(engine: CommandEngine) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if engine == null:
		return out
	for layer: InputProfile in RuleRows.files(engine):
		var path: String = engine.tree.own_path(layer) if layer in [engine.core, engine.character] else layer.path
		out.append({
			"name": layer.name,
			"path": path,
			"count": layer.keys().size(),
			"includes": PackedStringArray(layer.includes.keys()),
			"editable": layer == engine.core or layer == engine.character,
		})
	return out
