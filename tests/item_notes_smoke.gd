# tier: fast
extends "res://tests/test_support.gd"

const ItemTooltip = preload("res://src/runtime/hud/item_tooltip.gd")
const RoomContentsScript = preload("res://src/runtime/session/room_contents.gd")
const ContainerViewScript = preload("res://src/runtime/features/container_view.gd")

class ReadyContainers extends ContainerViewScript:
	func belongs() -> bool:
		return true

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
	var coloured: Dictionary = {"line": "\u001b[32mA dark green, foul-smelling shrub grows to about a foot in height.\u001b[0m"}
	check(ItemNotes.note_for_object(coloured) == "herb: baneberry shrub",
		"room object line with ANSI resolves its herb note")

func check_item_cards_and_hover() -> void:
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
	var loot_hover: String = WorldHover.describe(null, null, null, "item",
		{"loot": {"name": "some white, egg-shaped berries"}})
	check(loot_hover.contains("herb: baneberries"), "world hover names noted herb on the ground: %s" % loot_hover)
	var room_contents: Node = RoomContentsScript.new()
	var room_objects: Array[Dictionary] = [
		{"line": "A dark green, foul-smelling shrub grows to about a foot in height.", "name": "a dark green shrub", "count": 1},
		{"line": "A rigid metal key lies here.", "name": "a rigid metal key", "count": 1},
	]
	room_contents.objects = room_objects
	var cview: ContainerViewScript = ReadyContainers.new()
	cview.contents = room_contents
	var card := ThingCard.new()
	card.containers = cview
	card.kind = ThingCard.THING
	card.key = 0
	var plant_lines: Array[Dictionary] = card.lines()
	var plant_texts: PackedStringArray = []
	for row: Dictionary in plant_lines:
		plant_texts.append(str(row["text"]))
	check("herb: baneberry shrub" in plant_texts, "ThingCard.lines() shows herb note: %s" % str(plant_texts))
	card.key = 1
	var key_lines: Array[Dictionary] = card.lines()
	var key_texts: PackedStringArray = []
	for row: Dictionary in key_lines:
		key_texts.append(str(row["text"]))
	check("opens: Ruin near GH - trapdoor" in key_texts, "ThingCard.lines() shows key note: %s" % str(key_texts))
	var thing_hover: String = WorldHover.describe(null, null, card, "item", {"thing": 0})
	check(thing_hover.contains("herb: baneberry shrub"), "WorldHover.describe() thing branch names noted herb: %s" % thing_hover)
	card.free()
	cview.free()
	room_contents.free()

func check_spell_words_in_log() -> void:
	check(Spells.by_words("pabraw") == "harm", "pabraw maps to harm")
	check(Spells.words_of("harm") == "pabraw", "words_of(harm) returns pabraw")
	check(Spells.words_of("no such spell").is_empty(), "words_of unknown returns empty")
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
	feed.add_line({"plain": "A burly orc utters the words 'pabraw' (harm)",
		"text": "A burly orc utters the words 'pabraw' (harm)", "route": "log"})
	feed.add_line({"plain": "Kili tells you 'A burly orc utters the words 'pabraw''",
		"text": "Kili tells you 'A burly orc utters the words 'pabraw''", "tags": ["comm"], "route": "log"})
	feed.add_local_group_tell("A burly orc utters the words 'pabraw'")
	feed.add_line({"plain": "A burly orc utters the words 'pabraw'",
		"text": "A burly orc utters the words 'pabraw'", "tags": ["echo"], "route": "log"})
	feed.add_line({"text": "\u001b[33mA burly orc utters the words '\u001b[1mpabraw\u001b[0m'\u001b[0m", "route": "log"})
	check(lines.size() == 8, "all eight lines emitted: %d" % lines.size())
	check(str(lines[0]["plain"]) == "A burly orc utters the words 'pabraw' (harm)",
		"cast line plain annotated with spell name: %s" % str(lines[0]["plain"]))
	check(str(lines[0]["text"]) == "\u001b[33mA burly orc utters the words 'pabraw'\u001b[0m (harm)\r\n",
		"cast line text annotated before trailing newline: %s" % str(lines[0]["text"]).c_escape())
	check(str(lines[1]["plain"]) == "*an Elf* utters the words 'diesilla barh'. (lightning bolt)",
		"two-word spell incantation annotated: %s" % str(lines[1]["plain"]))
	check(str(lines[2]["plain"]) == "Pampa (P) utters the words 'cure light'",
		"already-known English spell name is left untouched")
	check(str(lines[3]["plain"]) == "A burly orc utters the words 'pabraw' (harm)",
		"already-annotated line is not double-annotated: %s" % str(lines[3]["plain"]))
	check(str(lines[4]["plain"]) == "Kili tells you 'A burly orc utters the words 'pabraw''",
		"comm tell quoting cast line is not annotated: %s" % str(lines[4]["plain"]))
	check(str(lines[5]["plain"]) == "A burly orc utters the words 'pabraw'",
		"local group tell is not annotated: %s" % str(lines[5]["plain"]))
	check(str(lines[6]["plain"]) == "A burly orc utters the words 'pabraw'",
		"echo line is not annotated: %s" % str(lines[6]["plain"]))
	check(str(lines[7]["text"]).ends_with(" (harm)"),
		"ANSI-only text fallback is stripped and annotated: %s" % str(lines[7]["text"]).c_escape())
	feed.free()

func check_core_template_cleaned() -> void:
	var core: String = FileAccess.get_file_as_string("res://data/config/templates/core.txt")
	check(not core.is_empty(), "core.txt exists")
	check(not core.contains("#action >herb") and not core.contains("#action >key") and not core.contains("#action >spell"),
		"core.txt has no herb, key or spell-word actions left")
