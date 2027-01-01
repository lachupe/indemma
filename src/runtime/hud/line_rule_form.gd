class_name LineRuleForm
extends VBoxContainer

signal changed

const KINDS: Array[String] = ["gag", "level", "mark", "reaction"]
const KIND_LABELS: PackedStringArray = ["Gag (level 0)", "Level (1–10)", "Mark (style)", "Reaction (event)"]
const ATTENTIONS: PackedStringArray = ["Colour only", "Pulse", "Notice"]

var kind_row := HBoxContainer.new()
var kind_picker := OptionButton.new()
var label_row := HBoxContainer.new()
var label_field := LineEdit.new()
var enabled_box := CheckBox.new()
var level_row := HBoxContainer.new()
var level_picker := OptionButton.new()
var mark_row := HFlowContainer.new()
var colour_picker := OptionButton.new()
var bold_box := CheckBox.new()
var attention_picker := OptionButton.new()
var part_row := HBoxContainer.new()
var part_picker := OptionButton.new()
var reaction_row := HFlowContainer.new()
var zone_picker := OptionButton.new()
var sound_field := LineEdit.new()
var off_box := CheckBox.new()
var sample_box := VBoxContainer.new()
var sample_field := LineEdit.new()
var sample_result := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")

var _part_slots: Array[int] = [0]
var _custom_part_text: String = ""
var _filling: bool = false

func _init() -> void:
	name = "LineRuleForm"
	add_theme_constant_override("separation", HudStyle.GAP_ROW)
	kind_row.add_theme_constant_override("separation", HudStyle.GAP)
	kind_row.add_child(HudStyle.text("Rule type:", HudStyle.SMALL_SIZE, &"text_dim"))
	kind_picker.name = "LineRuleKind"
	for title: String in KIND_LABELS:
		kind_picker.add_item(title)
	kind_picker.item_selected.connect(func(_i: int) -> void:
		_sync_visibility()
		if not _filling:
			changed.emit())
	kind_row.add_child(kind_picker)
	add_child(kind_row)

	label_row.add_theme_constant_override("separation", HudStyle.GAP)
	label_row.add_child(HudStyle.text("Label:", HudStyle.SMALL_SIZE, &"text_dim"))
	label_field.name = "LineRuleLabel"
	label_field.placeholder_text = "Optional label (enables On/Off toggle)"
	label_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_field.text_changed.connect(func(_t: String) -> void:
		if not _filling:
			changed.emit())
	label_row.add_child(label_field)
	enabled_box.name = "LineRuleEnabled"
	enabled_box.text = "Start enabled"
	enabled_box.button_pressed = true
	enabled_box.toggled.connect(func(_on: bool) -> void:
		if not _filling:
			changed.emit())
	label_row.add_child(enabled_box)
	add_child(label_row)

	level_row.add_theme_constant_override("separation", HudStyle.GAP)
	level_row.add_child(HudStyle.text("Log level:", HudStyle.SMALL_SIZE, &"text_dim"))
	level_picker.name = "LineRuleLevel"
	level_picker.add_item("Leave as is", -1)
	level_picker.add_item("0 · Gagged", 0)
	for lvl: int in range(1, 11):
		level_picker.add_item(str(lvl), lvl)
	level_picker.select(level_picker.get_item_index(5))
	level_picker.item_selected.connect(func(_i: int) -> void:
		if not _filling:
			changed.emit())
	level_row.add_child(level_picker)
	add_child(level_row)

	mark_row.add_theme_constant_override("h_separation", HudStyle.GAP)
	mark_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	colour_picker.name = "LineRuleColour"
	colour_picker.add_item("No colour")
	for colour_name: String in LineFates.PALETTE:
		colour_picker.add_item(colour_name)
	colour_picker.item_selected.connect(func(_i: int) -> void:
		if not _filling:
			changed.emit())
	mark_row.add_child(colour_picker)
	bold_box.name = "LineRuleBold"
	bold_box.text = "Bold"
	bold_box.toggled.connect(func(_on: bool) -> void:
		if not _filling:
			changed.emit())
	mark_row.add_child(bold_box)
	attention_picker.name = "LineRuleAttention"
	for words: String in ATTENTIONS:
		attention_picker.add_item(words)
	attention_picker.item_selected.connect(func(_i: int) -> void:
		if not _filling:
			changed.emit())
	mark_row.add_child(attention_picker)
	add_child(mark_row)

	part_row.add_theme_constant_override("separation", HudStyle.GAP)
	part_row.add_child(HudStyle.text("Highlight:", HudStyle.SMALL_SIZE, &"text_dim"))
	part_picker.name = "LineRulePart"
	part_picker.add_item("Whole line")
	part_picker.item_selected.connect(func(_i: int) -> void:
		if not _filling:
			changed.emit())
	part_row.add_child(part_picker)
	add_child(part_row)

	reaction_row.add_theme_constant_override("h_separation", HudStyle.GAP)
	reaction_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	reaction_row.add_child(HudStyle.text("Zone:", HudStyle.SMALL_SIZE, &"text_dim"))
	zone_picker.name = "ReactionZone"
	zone_picker.add_item("Default")
	for z: String in Reactions.ZONES:
		zone_picker.add_item(z)
	zone_picker.item_selected.connect(func(_i: int) -> void:
		if not _filling:
			changed.emit())
	reaction_row.add_child(zone_picker)
	reaction_row.add_child(HudStyle.text("Sound:", HudStyle.SMALL_SIZE, &"text_dim"))
	sound_field.name = "ReactionSound"
	sound_field.placeholder_text = "default, off, or sound id"
	sound_field.custom_minimum_size.x = 140.0
	sound_field.text_changed.connect(func(_t: String) -> void:
		if not _filling:
			changed.emit())
	reaction_row.add_child(sound_field)
	off_box.name = "ReactionOff"
	off_box.text = "Silence event (off)"
	off_box.toggled.connect(func(_on: bool) -> void:
		_sync_visibility()
		if not _filling:
			changed.emit())
	reaction_row.add_child(off_box)
	add_child(reaction_row)

	sample_box.name = "LineRuleSampleBox"
	sample_box.add_theme_constant_override("separation", 4)
	var sample_line := HBoxContainer.new()
	sample_line.add_theme_constant_override("separation", HudStyle.GAP)
	sample_line.add_child(HudStyle.text("Test line:", HudStyle.TINY_SIZE, &"text_dim"))
	sample_field.name = "LineRuleSample"
	sample_field.placeholder_text = "Paste a sample MUME line to test pattern…"
	sample_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sample_field.text_changed.connect(func(_t: String) -> void:
		if not _filling:
			changed.emit())
	sample_line.add_child(sample_field)
	sample_box.add_child(sample_line)
	sample_result.name = "LineRuleSampleResult"
	sample_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sample_box.add_child(sample_result)
	add_child(sample_box)

	for ctrl: Control in [kind_picker, enabled_box, level_picker, colour_picker, bold_box, attention_picker, part_picker, zone_picker, off_box]:
		ctrl.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(ctrl)
	for edit_ctrl: Control in [label_field, sound_field, sample_field]:
		edit_ctrl.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	_sync_visibility()

func current_kind() -> String:
	return KINDS[clampi(kind_picker.selected, 0, KINDS.size() - 1)]

func set_kind(kind: String) -> void:
	var idx: int = KINDS.find(kind)
	if idx >= 0:
		kind_picker.select(idx)
	_sync_visibility()

func reset_for_new(default_kind: String = "gag") -> void:
	_filling = true
	set_kind(default_kind if default_kind in KINDS else "gag")
	label_field.text = ""
	enabled_box.set_pressed_no_signal(true)
	level_picker.select(level_picker.get_item_index(5 if current_kind() == "level" else -1))
	_reset_colour_items()
	colour_picker.select(0)
	bold_box.set_pressed_no_signal(false)
	attention_picker.select(0)
	_custom_part_text = ""
	update_parts("")
	zone_picker.select(0)
	sound_field.text = ""
	off_box.set_pressed_no_signal(false)
	sample_field.text = ""
	sample_result.text = ""
	_sync_visibility()
	_filling = false

func load_rule(action: Dictionary) -> void:
	_filling = true
	var rule: String = InputProfile.rule_of(action)
	set_kind(rule if rule in KINDS else "gag")
	label_field.text = str(action.get("label", ""))
	enabled_box.set_pressed_no_signal(bool(action.get("on", true)))
	_reset_colour_items()
	colour_picker.select(0)
	bold_box.set_pressed_no_signal(false)
	attention_picker.select(0)
	zone_picker.select(0)
	sound_field.text = ""
	off_box.set_pressed_no_signal(false)
	_custom_part_text = ""
	var pattern: String = str(action.get("pattern", ""))
	update_parts(pattern)
	match rule:
		"level":
			level_picker.select(level_picker.get_item_index(clampi(int(action.get("level", 1)), 1, 10)))
		"mark":
			_load_style(action)
			var slot: int = int(action.get("part_slot", 0))
			_custom_part_text = str(action.get("part_text", ""))
			var slot_idx: int = _part_slots.find(slot)
			part_picker.select(slot_idx if slot_idx >= 0 else 0)
		"reaction":
			if action.has("level"):
				level_picker.select(level_picker.get_item_index(clampi(int(action["level"]), 0, 10)))
			else:
				level_picker.select(level_picker.get_item_index(-1))
			off_box.set_pressed_no_signal(bool(action.get("off", false)))
			var z: String = str(action.get("zone", ""))
			var z_idx: int = Reactions.ZONES.find(z)
			zone_picker.select(z_idx + 1 if z_idx >= 0 else 0)
			if action.has("sound"):
				var s: String = str(action["sound"])
				sound_field.text = "off" if s.is_empty() else s
			_load_style(action)
	_sync_visibility()
	_filling = false

func _reset_colour_items() -> void:
	while colour_picker.item_count > LineFates.PALETTE.size() + 1:
		colour_picker.remove_item(colour_picker.item_count - 1)

func _load_style(action: Dictionary) -> void:
	var named: String = str(action.get("colour", ""))
	var idx: int = LineFates.PALETTE.keys().find(named)
	if idx < 0 and not named.is_empty():
		colour_picker.add_item(named)
		idx = colour_picker.item_count - 2
	colour_picker.select(idx + 1 if idx >= 0 else 0)
	bold_box.set_pressed_no_signal(bool(action.get("bold", false)))
	attention_picker.select(clampi(int(action.get("attention", 1)) - 1, 0, 2))

func update_parts(pattern: String) -> void:
	var prev_slot: int = selected_part_slot()
	part_picker.clear()
	_part_slots = [0]
	part_picker.add_item("Whole line")
	for slot: int in LineFates.slots_of(pattern):
		_part_slots.append(slot)
		part_picker.add_item("Capture $%d" % slot)
	var at: int = _part_slots.find(prev_slot)
	part_picker.select(at if at >= 0 else 0)

func selected_part_slot() -> int:
	if part_picker.selected >= 0 and part_picker.selected < _part_slots.size():
		return _part_slots[part_picker.selected]
	return 0

func _sync_visibility() -> void:
	var kind: String = current_kind()
	var react_off: bool = kind == "reaction" and off_box.button_pressed
	level_row.visible = kind == "level" or (kind == "reaction" and not react_off)
	level_picker.set_item_disabled(level_picker.get_item_index(-1), kind == "level")
	level_picker.set_item_disabled(level_picker.get_item_index(0), kind == "level")
	if kind == "level" and level_picker.get_selected_id() < 1:
		level_picker.select(level_picker.get_item_index(5))
	mark_row.visible = kind == "mark" or (kind == "reaction" and not react_off)
	part_row.visible = kind == "mark"
	reaction_row.visible = kind == "reaction"
	sample_box.visible = kind != "reaction"

func update_sample(pattern: String, fates: LineFates) -> void:
	var kind: String = current_kind()
	if kind == "reaction":
		sample_result.text = ""
		return
	var clean_pat: String = pattern.strip_edges()
	var sample: String = sample_field.text
	if sample.strip_edges().is_empty():
		sample_result.text = ""
		return
	if clean_pat.is_empty():
		sample_result.text = "Enter a pattern first."
		HudStyle.tint(sample_result, &"text_dim")
		return
	if kind == "level" and LineFates.is_kind_id(clean_pat):
		sample_result.text = "Matches event kind id '%s'." % clean_pat
		HudStyle.tint(sample_result, &"text_dim")
		return
	var err: String = fates.error_of(clean_pat) if fates != null else LineFates.pattern_error(clean_pat)
	if not err.is_empty():
		sample_result.text = "Invalid pattern: %s" % err
		HudStyle.tint(sample_result, &"warning")
		return
	var matched: bool = fates.matches_in(clean_pat, sample) if fates != null else LineFates.pattern_matches(clean_pat, sample)
	sample_result.text = "Matches sample line." if matched else "Does not match sample line."
	HudStyle.tint(sample_result, &"good" if matched else &"text_dim")

func selected_colour() -> String:
	return "" if colour_picker.selected <= 0 else colour_picker.get_item_text(colour_picker.selected)

func header_prefix() -> String:
	var lbl: String = label_field.text.strip_edges()
	var on: bool = enabled_box.button_pressed
	if lbl.is_empty() and on:
		return ""
	return ">%s%s " % ["" if on else "-", lbl]

func build_line(pattern_text: String, layer_flag: String = "") -> String:
	var kind: String = current_kind()
	var pat: String = pattern_text.strip_edges()
	if pat.is_empty():
		return ""
	var head: String = header_prefix()
	match kind:
		"gag":
			return "#gag %s%s%s" % [layer_flag, head, pat]
		"level":
			var lvl: int = clampi(level_picker.get_selected_id(), 1, 10)
			return "#level %s%s%s=%d" % [layer_flag, head, pat.replace("\\=", "=").replace("=", "\\="), lvl]
		"mark":
			var rule: Dictionary = {
				"rule": "mark",
				"colour": selected_colour(),
				"bold": bold_box.button_pressed,
				"attention": attention_picker.selected + 1,
				"part_slot": selected_part_slot(),
				"part_text": _custom_part_text,
			}
			var words: String = InputProfile.mark_words(rule)
			return "#mark %s%s%s=%s" % [layer_flag, head, pat.replace("\\=", "=").replace("=", "\\="), words]
		"reaction":
			var parts: PackedStringArray = []
			if off_box.button_pressed:
				parts.append("off")
			else:
				var selected_lvl: int = level_picker.get_selected_id()
				if selected_lvl >= 0:
					parts.append("level=%d" % selected_lvl)
				if zone_picker.selected > 0:
					parts.append("zone=%s" % Reactions.ZONES[zone_picker.selected - 1])
				var snd: String = sound_field.text.strip_edges()
				if not snd.is_empty() and snd.to_lower() != "default":
					parts.append("sound=%s" % snd)
				var col: String = selected_colour()
				if not col.is_empty():
					parts.append("colour=%s" % col)
				if bold_box.button_pressed:
					parts.append("bold")
				if attention_picker.selected == 1:
					parts.append("pulse")
				elif attention_picker.selected == 2:
					parts.append("notice")
			if parts.is_empty():
				parts.append("on")
			var rhs: String = " ".join(parts)
			return "#reaction %s%s%s %s" % [layer_flag, head, pat, rhs]
	return ""

func validation_problems(pattern_text: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var lbl: String = label_field.text.strip_edges()
	if not lbl.is_empty() and not CommandEngine.valid_name(lbl):
		found.append("the label must use letters, digits, _ . or - (no spaces)")
	var pat: String = pattern_text.strip_edges()
	if pat.is_empty():
		return found
	var kind: String = current_kind()
	if kind == "mark" and selected_colour().is_empty() and not bold_box.button_pressed:
		found.append("mark needs a colour or bold")
	elif kind == "reaction":
		var line: String = build_line(pat, "")
		var parsed: Dictionary = InputProfile.parse_reaction(line.trim_prefix("#reaction "))
		if parsed.has("error"):
			found.append(str(parsed["error"]))
	elif kind == "gag" or (kind == "level" and not LineFates.is_kind_id(pat)) or kind == "mark":
		var err: String = LineFates.pattern_error(pat)
		if not err.is_empty():
			found.append(err)
	return found
