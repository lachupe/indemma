class_name MobPanel
extends PanelContainer

# The creatures in the room, what is known about each, and the body each is drawn with -- where
# a hand can choose another one. F7, or Game > Mobs in the menu.
#
# The list starts with who is standing in the room now; typing in the filter searches everything
# the database has met. A creature nobody has decided about is drawn from the creature
# catalogue's match on its name words, and the panel says so, together with the words that
# matched; a body chosen here is marked as chosen by hand, and "Automatic" gives the decision
# back to the catalogue. Examine puts a look at the creature on the command line, to be sent
# with Enter, and its reply becomes the creature's description. tests/mob_panel_smoke.gd.
#
# The database saves itself (a minute after a change, and at the end of the session); "Save database" writes it at once
# (FEAT.386, the user 2026-11-28: the button stays here, the menu entry went; #savemobs does the same).

signal examine_requested(command: String)
signal assignment_changed(key: String)

const WIDTH: float = 330.0

var database: MobDatabase
var creatures: CreatureCatalogue
var chars: RoomChars
var filter := LineEdit.new()
## How many the list shows, and of what (FEAT.438 slice 3): "3 in the room", "12 found of 840 met".
var count_label := Label.new()
var list := ItemList.new()
var facts := RichTextLabel.new()
var provenance := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var archetypes := OptionButton.new()
var models := OptionButton.new()
var assign_button := Button.new()
var examine_button := Button.new()
var save_button := Button.new()
var close_button := Button.new()
var _keys: Array[String] = []
## Each row's note ("here" or ""), beside _keys.
var _notes: Array[String] = []
var _archetype_names: Array[String] = []
var _model_paths: Array[String] = []
var selected: String = ""

func _init() -> void:
	name = "MobPanel"
	visible = false
	custom_minimum_size.x = WIDTH
	add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 8.0, true))
	# Scrolls rather than running over the bottom window when the window is short.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.custom_minimum_size.x = WIDTH - 24
	scroll.add_child(column)
	# Closed with its ×, Escape or the key that opened it (the user, 2026-10-18: "cannot get rid of the dialog").
	var header := HBoxContainer.new()
	column.add_child(header)
	var title: Label = HudStyle.label("Mobs", HudStyle.TITLE_SIZE, &"title")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	close_button.name = "Close"
	# The one "×", a HIT x HIT target round a small glyph (FIX.452; a card keeps its TITLE head, decided by Fable 2026-11-12).
	HudStyle.close_button(close_button)
	close_button.add_theme_color_override("font_color", HudStyle.ink(null, &"text_dim"))
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(close)
	header.add_child(close_button)
	filter.placeholder_text = "Search everything met by name or tag"
	filter.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	filter.keep_editing_on_text_submit = true
	filter.text_changed.connect(func(_text: String) -> void: refresh())
	column.add_child(filter)
	count_label.name = "Count"
	count_label.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.tint(count_label, &"text_dim")
	column.add_child(count_label)
	list.custom_minimum_size.y = 110
	list.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(list)
	list.item_selected.connect(func(index: int) -> void: select(_keys[index]))
	column.add_child(list)
	facts.bbcode_enabled = true
	facts.scroll_active = true
	facts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	facts.custom_minimum_size.y = 120
	facts.add_theme_font_size_override("normal_font_size", HudStyle.SMALL_SIZE)
	facts.add_theme_font_size_override("bold_font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(facts)
	column.add_child(facts)
	provenance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(provenance)
	for dropdown: OptionButton in [archetypes, models]:
		dropdown.clip_text = true
		dropdown.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(dropdown)
		column.add_child(dropdown)
	var buttons := HBoxContainer.new()
	column.add_child(buttons)
	for pair: Array in [[assign_button, "Use this body", assign_selected], [examine_button, "Examine", examine_selected],
			[save_button, "Save database", save_now]]:
		var control: Button = pair[0]
		control.text = str(pair[1])
		control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(control)
		control.pressed.connect(pair[2])
		buttons.add_child(control)

## The database written now, where it is kept; the note under the facts says where, or why not.
func save_now() -> void:
	if database == null:
		return
	provenance.text = ("Mob database saved to " + database.path) if database.save_file() == OK else database.error

func bind(source: MobDatabase, catalogue: CreatureCatalogue, room_chars: RoomChars) -> void:
	database = source
	creatures = catalogue
	chars = room_chars
	database.changed.connect(on_changed)
	chars.occupants_reset.connect(refresh_if_visible)
	chars.occupant_added.connect(func(_id: int, _mob: Dictionary) -> void: refresh_if_visible())
	chars.occupant_removed.connect(func(_id: int, _mob: Dictionary) -> void: refresh_if_visible())
	archetypes.clear()
	_archetype_names.clear()
	archetypes.add_item("Automatic, from the name")
	_archetype_names.append("")
	var names: Array = catalogue.archetypes.keys()
	names.sort()
	for archetype: Variant in names:
		archetypes.add_item(str(archetype))
		_archetype_names.append(str(archetype))
	models.clear()
	_model_paths.clear()
	models.add_item("The archetype's own model")
	_model_paths.append("")
	# The townsfolk are among model_paths, so they are listed once, with every other body.
	for model: String in catalogue.model_paths:
		models.add_item(model.trim_prefix("res://assets/"))
		_model_paths.append(model)

## The database learned something about `key` (examined, a body chosen, met): its row's marks and, where it is
## the one selected, its facts are brought up to date. Only the row: a search runs over the whole database.
func on_changed(key: String) -> void:
	if not visible:
		return
	var index: int = _keys.find(key)
	if index >= 0:
		list.set_item_text(index, row_text(key, _notes[index]))
	if key == database.primary(selected):
		show_selected()

## Whether Discovery mode is on: then what players wrote down of a creature is left out, since it names
## the areas and rooms it lives in, discovered or not (docs/current/hud-and-input.md, "Discovery mode").
var discovery_mode: bool = false

func toggle() -> void:
	visible = not visible
	if visible:
		refresh()

func close() -> void:
	visible = false
	if filter.has_focus():
		filter.release_focus()

func refresh_if_visible() -> void:
	if visible:
		refresh()

## The count line: the room's creatures without a search, else how many the search found.
static func count_words(in_room: int, shown: int, wanted: String) -> String:
	if wanted.is_empty():
		return "%d in the room · type to search everything met" % in_room
	return "%d found" % shown if shown > 0 else "Nothing met matches \"%s\"" % wanted

## The room's creatures first, then, with a filter typed, everything else that matches it.
func refresh() -> void:
	if database == null:
		return
	_keys.clear()
	_notes.clear()
	list.clear()
	var here: Array[String] = []
	if chars != null:
		for id: int in chars.occupants:
			var mob: Dictionary = chars.occupants[id]
			if RoomChars.is_player(mob):
				continue
			var key: String = MobDatabase.key_of(str(mob.get("name", "")))
			var filed: String = database.primary(key) if not database.primary(key).is_empty() else key
			if not filed.is_empty() and not filed in here:
				here.append(filed)
	var wanted: String = filter.text.strip_edges().to_lower()
	for key: String in here:
		# By its tags and keywords too, as the search below finds it: one standing here is marked so either way.
		if wanted.is_empty() or database.matches(key, wanted):
			add_row(key, "here")
	if not wanted.is_empty():
		for key: String in database.search(wanted):
			if not key in _keys:
				add_row(key, "")
	count_label.text = count_words(here.size(), _keys.size(), wanted)
	if selected.is_empty() or not selected in _keys:
		selected = _keys[0] if not _keys.is_empty() else ""
	var index: int = _keys.find(selected)
	if index >= 0:
		list.select(index)
	show_selected()

func add_row(key: String, note: String) -> void:
	list.add_item(row_text(key, note))
	_keys.append(key)
	_notes.append(note)

## A row of the list: the creature's entry, then what is to be said of it ("here", "by hand", "examined", "not met").
func row_text(key: String, note: String) -> String:
	var record: Dictionary = database.entry(key)
	var marks: PackedStringArray = []
	if not note.is_empty():
		marks.append(note)
	if record.has("model"):
		marks.append("by hand")
	if record.has("description"):
		marks.append("examined")
	if not bool(record.get("met", false)):
		marks.append("not met")
	return key + ("   · " + ", ".join(marks) if not marks.is_empty() else "")

func select(key: String) -> void:
	selected = key
	show_selected()

func show_selected() -> void:
	var enabled: bool = not selected.is_empty()
	for control: Control in [archetypes, models, assign_button, examine_button]:
		control.set("disabled", not enabled)
	# A line nobody could name has no word to look at it by, unless one was written down.
	examine_button.disabled = examine_word(selected).is_empty()
	if not enabled:
		facts.text = "[color=#8a9bb0]No creature here. Type in the filter to search everything met so far.[/color]"
		provenance.text = ""
		return
	var record: Dictionary = database.entry(selected)
	var lines: PackedStringArray = ["[b]%s[/b]" % AnsiText.escape(selected)]
	# The strings it shows up with in a room, whoever recorded them.
	add_fact(lines, "Tags", record.get("tags", []))
	add_fact(lines, "Keywords", record.get("keywords", []))
	add_fact(lines, "MUME labels", record.get("labels", []))
	add_fact(lines, "MUME flags", record.get("flags", []))
	if bool(record.get("met", false)):
		lines.append("[color=#8a9bb0]Met in %d rooms; first on %s[/color]" % [(record.get("rooms", []) as Array).size(),
			str(record.get("first_seen", "?"))])
	if record.has("description"):
		var examined: Dictionary = record.get("examined", {})
		lines.append("[color=#8a9bb0]Examined with \"%s\":[/color]" % AnsiText.escape(str(examined.get("with", "?"))))
		lines.append(AnsiText.escape(str(record["description"])))
	else:
		lines.append("[color=#8a9bb0]Not examined yet.[/color]" if bool(record.get("met", false))
			else "[color=#8a9bb0]Not met yet.[/color]")
	if not discovery_mode:
		add_written(lines, record.get("sources", {}))
	facts.text = "\n".join(lines)
	facts.scroll_to_line(0)
	var choice: Dictionary = database.assignment(selected)
	var matched: String = creatures.match_archetype(selected)
	if choice.has("made_for"):
		provenance.text = "Body made for it: %s%s" % [str(choice["made_for"]).get_file(),
			(", the hand's archetype: %s" % choice["archetype"]) if choice.has("archetype") else ""]
	elif not choice.is_empty():
		provenance.text = "Body chosen by hand: %s" % describe_choice(choice)
	elif not matched.is_empty():
		provenance.text = "Body from the name: \"%s\" matched the %s archetype." % [selected, matched]
	else:
		provenance.text = "No archetype matches this name, so it is drawn with a stand-in body."
	archetypes.select(maxi(0, _archetype_names.find(str(choice.get("archetype", "")))))
	models.select(maxi(0, _model_paths.find(str(choice.get("model", "")))))

## What each imported source says about the creature, each under its own name.
static func add_written(lines: PackedStringArray, sources: Variant) -> void:
	if not sources is Dictionary or (sources as Dictionary).is_empty():
		return
	var written: PackedStringArray = []
	for source: Variant in sources:
		for facts_given: Variant in (sources as Dictionary)[source]:
			if not facts_given is Dictionary:
				continue
			var parts: PackedStringArray = []
			for field: Variant in facts_given:
				if str(field) in ["name_from", "gear", "description", "url"]:
					continue
				var value: Variant = (facts_given as Dictionary)[field]
				var shown: String = ", ".join(PackedStringArray(value)) if value is Array else str(value)
				parts.append("%s %s" % [field, shown])
			if not parts.is_empty():
				written.append("[color=#8a9bb0]%s:[/color] %s" % [AnsiText.escape(str(source)),
					AnsiText.escape(" · ".join(parts))])
			if (facts_given as Dictionary).has("description"):
				written.append(AnsiText.escape(str((facts_given as Dictionary)["description"])))
			var gear: Variant = (facts_given as Dictionary).get("gear")
			if gear is Array:
				written.append("[color=#8a9bb0]Gear:[/color] %s" % ("none" if (gear as Array).is_empty() else ""))
				for piece: Variant in gear:
					if piece is Dictionary:
						written.append("  %s" % AnsiText.escape(gear_line(piece)))
	# No heading over nothing: most of the importer's unnamed lines carry an empty record.
	if written.is_empty():
		return
	lines.append("")
	lines.append("[color=#c9b27a]Written down by players:[/color]")
	lines.append_array(written)

## "wielded two-handed: a two-handed axe (satisfactory)", one piece of gear as a line.
static func gear_line(piece: Dictionary) -> String:
	var line: String = "%s: %s" % [str(piece.get("slot", "?")), str(piece.get("item", "?"))]
	if not str(piece.get("condition", "")).is_empty():
		line += " (%s)" % str(piece["condition"])
	return line

static func add_fact(lines: PackedStringArray, title: String, values: Variant) -> void:
	if (values is Array or values is PackedStringArray) and not (values as Array).is_empty():
		var shown: PackedStringArray = []
		for value: Variant in values:
			shown.append(AnsiText.escape(str(value)))
		lines.append("[color=#8a9bb0]%s:[/color] %s" % [title, ", ".join(shown)])

static func describe_choice(choice: Dictionary) -> String:
	var parts: PackedStringArray = []
	if choice.has("archetype"):
		parts.append(str(choice["archetype"]))
	if choice.has("model"):
		parts.append(str(choice["model"]).get_file())
	return ", ".join(parts) if not parts.is_empty() else "?"

func assign_selected() -> void:
	if selected.is_empty():
		return
	var archetype: String = _archetype_names[maxi(0, archetypes.selected)]
	var model: String = _model_paths[maxi(0, models.selected)]
	if archetype.is_empty() and model.is_empty():
		database.unassign(selected)
	else:
		database.assign(selected, archetype, model)
	assignment_changed.emit(selected)
	refresh()

## A look at the creature, by its keyword -- the last word of its name, which is the word MUME most
## often answers to, taken as RoomChars takes it for a target. Put on the command line rather than
## sent, so it can be corrected first.
func examine_selected() -> void:
	var word: String = examine_word(selected)
	if word.is_empty():
		return
	examine_requested.emit("look " + word)

## The word a look at `key` goes by, or "" where there is none. A room line the importer could not name
## ("line:...") has no name to take a last word from, and the last word of the line is no keyword ("here"):
## it goes by the first keyword written down or examined for it, and without one Examine is disabled.
func examine_word(key: String) -> String:
	if key.is_empty():
		return ""
	if MobDatabase.is_line(key):
		var keywords: Array = database.entry(key).get("keywords", []) if database != null else []
		return str(keywords[0]).strip_edges().to_lower() if not keywords.is_empty() else ""
	return RoomChars.keyword({"name": key})

## Whether the filter is being typed into, so that the hotkeys stay out of it.
func typing() -> bool:
	return filter.is_editing()
