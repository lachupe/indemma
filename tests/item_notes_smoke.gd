# tier: fast
extends "res://tests/test_support.gd"

const ItemTooltip = preload("res://src/runtime/hud/item_tooltip.gd")

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func text_of(card: Control) -> String:
	var lines: PackedStringArray = []
	for label: Node in card.find_children("*", "Label", true, false):
		lines.append((label as Label).text)
	return "\n".join(lines)

func run() -> void:
	check_item_notes_table()
	check_item_cards_and_hover()
	check_spell_words_in_log()
	check_core_template_cleaned()
	end_test(1 if failed else 0)

func check_item_notes_table() -> void:
	check(ItemNotes.rows().size() >= 200, "item_notes.json holds key and herb notes: %d" % ItemNotes.rows().size())
	check(ItemNotes.note_for("a rigid metal key") == "opens: Ruin near GH - trapdoor",
		"key lookup strips article and case")
	check(ItemNotes.source_for("a rigid metal key") == "powwow", "source is recorded")
	check(ItemNotes.note_for("some white, egg-shaped berries") == "herb: baneberries",
		"herb lookup strips article")
	check(ItemNotes.note_for("an engraved broadsword").is_empty(), "unnoted item returns empty")
	var plant: Dictionary = {"line": "A dark green, foul-smelling shrub grows to about a foot in height."}
	check(ItemNotes.note_for_object(plant) == "herb: baneberry shrub",
		"room object plant line resolves its herb note")

func check_item_cards_and_hover() -> void:
	var feed := ImportantLog.new()
	var key_card: PanelContainer = ItemTooltip.build({"name": "a rigid metal key"}, {"label": "Key"}, "")
	var key_text: String = text_of(key_card)
	key_card.free()
	check(key_text.begins_with("a rigid metal key\nopens: Ruin near GH - trapdoor"),
		"key note shows under item name on card: %s" % key_text.c_escape())
	var herb_card: PanelContainer = ItemTooltip.build({"name": "some white, egg-shaped berries"}, {"label": "Herb"}, "")
	var herb_text: String = text_of(herb_card)
	herb_card.free()
	check(herb_text.begins_with("some white, egg-shaped berries\nherb: baneberries"),
		"herb note shows under item name on card: %s" % herb_text.c_escape())
	var plain_card: PanelContainer = ItemTooltip.build({"name": "a water skin"}, {"label": "Drink"}, "")
	var plain_text: String = text_of(plain_card)
	plain_card.free()
	check(plain_text == "a water skin\nDrink", "unnoted item card has no note line: %s" % plain_text.c_escape())
	var hover: String = WorldHover.describe(null, null, null, "item",
		{"loot": {"name": "some white, egg-shaped berries"}})
	check(hover.contains("herb: baneberries"), "world hover names noted herb on the ground: %s" % hover)
	check(feed.entries().is_empty(), "item cards and lookups print nothing to the Log")
	feed.free()

func check_spell_words_in_log() -> void:
	check(Spells.by_words("pabraw") == "harm", "pabraw maps to harm")
	check(Spells.by_words("diesilla barh") == "lightning bolt", "diesilla barh maps to lightning bolt")
	check(Spells.by_words("bfzahp ay bfugtizgg") == "breath of briskness", "bob maps to breath of briskness")
	check(Spells.by_words("judicandus noselacri") == "cure blindness", "cure blind maps to cure blindness")
	check(Spells.by_words("cure light").is_empty(), "plain spell name is not matched as arcane words")
	var feed := ImportantLog.new()
	var lines: Array[Dictionary] = []
	feed.line_added.connect(func(entry: Dictionary) -> void: lines.append(entry))
	feed.add_line({"plain": "A burly orc utters the words 'pabraw'",
		"text": "\u001b[33mA burly orc utters the words 'pabraw'\u001b[0m\r\n", "route": "log"})
	feed.add_line({"plain": "*an Elf* utters the words 'diesilla barh'.",
		"text": "*an Elf* utters the words 'diesilla barh'.", "route": "log"})
	feed.add_line({"plain": "Pampa (P) utters the words 'cure light'",
		"text": "Pampa (P) utters the words 'cure light'", "route": "log"})
	check(lines.size() == 3, "all three lines emitted")
	check(str(lines[0]["plain"]) == "A burly orc utters the words 'pabraw' (harm)",
		"cast line plain annotated with spell name: %s" % str(lines[0]["plain"]))
	check(str(lines[0]["text"]) == "\u001b[33mA burly orc utters the words 'pabraw'\u001b[0m (harm)\r\n",
		"cast line text annotated before trailing newline: %s" % str(lines[0]["text"]).c_escape())
	check(str(lines[1]["plain"]) == "*an Elf* utters the words 'diesilla barh'. (lightning bolt)",
		"two-word spell incantation annotated: %s" % str(lines[1]["plain"]))
	check(str(lines[2]["plain"]) == "Pampa (P) utters the words 'cure light'",
		"already-known English spell name is left untouched")
	feed.free()

func check_core_template_cleaned() -> void:
	var core: String = FileAccess.get_file_as_string("res://data/config/templates/core.txt")
	check(not core.is_empty(), "core.txt exists")
	check(not core.contains("#action >herb") and not core.contains("#action >key") and not core.contains("#action >spell"),
		"core.txt has no herb, key or spell-word actions left")
