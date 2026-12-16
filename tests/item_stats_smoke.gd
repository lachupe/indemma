# tier: fast
extends "res://tests/test_support.gd"

# What players wrote down about gear (ItemStats, src/runtime/session/item_stats.gd) and the stats block of the item card
# (ItemTooltip, src/runtime/hud/item_tooltip.gd), TODO 12.7. Synthetic: a small file in data/items/item_stats.json's
# format (tests/fixtures/item_stats.json, made-up values); the project's own file is only read through, where it is
# there, to see that every entry of it can be shown and found.
#   - reading: a file that is not there is an empty store and no error; one without an `items` section says so;
#   - find(): by the whole name, whatever the article and the case; by a name players use for it; by the same
#     words with other punctuation or in another order; by the words the item answers to, where exactly one item
#     answers so; and nothing where two items share a name, where only some of the words are there, and where
#     nothing is known -- never a guess;
#   - the lines: only the fields an entry has, the bonuses with their sign, whole numbers without ".0"; what a
#     weapon's numbers are the numbers of, a bow's damage, the price, the sentences written about an item, the
#     year Faine identified it again and what the wiki has otherwise;
#   - the card: the stats block under the item's own lines with who wrote it named, no block for an item nobody
#     wrote about, the slot left out where the card names it already, what examining it showed (the first line
#     of the description, the words it answers to), and the card as it was for a call without either.
#
#   ./run.sh --headless --script tests/item_stats_smoke.gd

const FIXTURE: String = "res://tests/fixtures/item_stats.json"
const ItemTooltip = preload("res://src/runtime/hud/item_tooltip.gd")

var failed: bool = false

## Every label's text of a card, one under the other.
func text_of(card: Control) -> String:
	var lines: PackedStringArray = []
	for label: Node in card.find_children("*", "Label", true, false):
		lines.append((label as Label).text)
	return "\n".join(lines)

func card_text(item: Dictionary, info: Dictionary, slot_words: String, stats: Dictionary = {},
		examined: Dictionary = {}) -> String:
	var card: PanelContainer = ItemTooltip.build(item, info, slot_words, stats, examined)
	var said: String = text_of(card)
	card.free()
	return said

func run() -> void:
	# -- Reading.
	var none := ItemStats.new()
	check(not none.load_file("res://tests/fixtures/no_such_file.json") and none.error.is_empty() and none.items.is_empty(),
		"a file that is not there is an empty store and no error")
	check(none.find("an engraved broadsword").is_empty(), "an empty store finds nothing")
	var wrong := ItemStats.new()
	check(not wrong.load_file("res://tests/tiers.txt") and not wrong.error.is_empty() and wrong.items.is_empty(),
		"a file that is not an item stats file is refused and says why: %s" % wrong.error)
	var stats := ItemStats.new()
	check(stats.load_file(FIXTURE) and stats.items.size() == 14 and stats.sources.size() == 2,
		"the fixture is read: %d items" % stats.items.size())

	# -- find(): the whole name.
	check(str(stats.find("an engraved broadsword").get("name")) == "Engraved broadsword", "found by the name MUME gives")
	check(str(stats.find("An Engraved Broadsword.").get("name")) == "Engraved broadsword", "whatever the case and the full stop")
	check(str(stats.find("an ancient, jewelled helmet").get("name")) == "Ancient, jewelled helmet", "a name with a comma, as filed")
	# -- By a name players use.
	check(stats.key_for("Biter") == "engraved broadsword" and stats.key_for("orc-cleaver") == "engraved broadsword",
		"an alias written with others in one entry finds the item")
	check(stats.key_for("a brd") == "black runed dagger", "an alias finds the item")
	check(stats.find("a band").is_empty(), "an alias two items share finds neither")
	# -- The same words, other punctuation or order.
	check(stats.key_for("a black, runed dagger") == "black runed dagger", "the same words with a comma")
	check(stats.key_for("an ancient jewelled helmet") == "ancient, jewelled helmet", "the same words without the comma")
	check(stats.key_for("a runed black dagger") == "black runed dagger", "the same words in another order")
	check(stats.key_for("a pair of soft leather boots") == "soft leather boots", "'a pair of' says nothing of which item")
	# -- By the words it answers to.
	check(stats.key_for("a cloak", ["cloak", "elven"]) == "elven cloak",
		"a name short of a word finds the one item that answers to the rest")
	check(stats.key_for("a cloak", ["cloak"]).is_empty(), "and nothing where it does not answer to the rest")
	check(stats.key_for("a cloak").is_empty(), "nor without any keywords")
	check(stats.key_for("a ring", ["ring", "gold", "ruby"]).is_empty(), "two items answering alike: neither")
	check(stats.key_for("a ring", ["ring", "gold"]) == "gold ring", "one answering: that one")
	# -- Never a guess.
	check(stats.find("a broadsword").is_empty(), "part of a name is not the item")
	check(stats.find("a plain engraved broadsword").is_empty(), "a name with a word more is another item")
	check(stats.find("a broadsword", ["sword"]).is_empty(), "a keyword that is not among the item's words does not help")
	check(stats.find("a sable pouch").is_empty() and stats.find("").is_empty() and stats.find("the").is_empty(),
		"nothing known, an empty name, an article alone: nothing")

	# -- The lines.
	var sword: Dictionary = stats.find("an engraved broadsword")
	var lines: PackedStringArray = []
	for line: Dictionary in ItemStats.lines(sword):
		lines.append(str(line["text"]))
	check(lines == PackedStringArray(["OB +15 · PB 0", "Damage 12.2 · delay 125% · relative 9.8", "Weight 265",
		"Magic · Eff vs spell", "Slashing Weapons"]), "a weapon's lines: %s" % str(lines))
	lines.clear()
	for line: Dictionary in ItemStats.lines(stats.find("a fine chain mail shirt")):
		lines.append(str(line["text"]))
	check(lines == PackedStringArray(["OB -3 · DB -1", "Absorbs 80%, at most 11", "Weight 705", "Body"]),
		"an armour's lines, the bonuses signed: %s" % str(lines))
	lines.clear()
	for line: Dictionary in ItemStats.lines(stats.find("a water skin")):
		lines.append(str(line["text"]))
	check(lines == PackedStringArray(["Weight 15"]), "an entry with one field has one line: %s" % str(lines))
	check(ItemStats.source_words(sword) == "Faine" and ItemStats.source_words(stats.find("a water skin")) == "MUME wiki"
		and ItemStats.source_words(stats.find("soft leather boots")) == "scribbles" and ItemStats.source_words({}) == "",
		"the sources by their names; one not known as the file names it")
	# What Faine's files brought: the basis of a weapon's numbers, a bow's damage, the price, his sentences.
	var hammer: Dictionary = stats.find("a heavy warhammer")
	lines.clear()
	for line: Dictionary in ItemStats.lines(hammer):
		lines.append(str(line["text"]))
	check(lines == PackedStringArray(["OB +15 · PB -10", "Damage 15 · delay 135% · relative 11.1",
		"As fully enchanted (+10 OB, +2 damage)", "Weight 390", "Eff vs plate mail", "Two-Handed Weapons"]),
		"a weapon listed at its best says so under its numbers: %s" % str(lines))
	check(ItemStats.source_words(hammer) == "Faine, identified 2022", "the year Faine identified it again: %s" % ItemStats.source_words(hammer))
	check(ItemStats.other_words(hammer) == "MUME wiki: PB -5 · damage 14.5" and ItemStats.other_words(stats.find("a water skin")) == "",
		"the wiki's other numbers, the weight and the flags left out: %s" % ItemStats.other_words(hammer))
	lines.clear()
	for line: Dictionary in ItemStats.lines(stats.find("a yew longbow")):
		lines.append(str(line["text"]))
	check(lines.slice(0, 3) == PackedStringArray(["OB +30", "Delay 75% · missile's damage ×1.7 +2", "As fully enchanted (+10 OB, +2 damage)"]),
		"a bow's lines: %s" % str(lines))
	check(not ItemStats.lines(sword).any(func(line: Dictionary) -> bool: return line["kind"] == ItemStats.BASIS),
		"an entry without a basis says nothing of one")
	var eye: String = card_text({"name": "a tiger's eye"}, {"label": "Treasure"}, "", stats.find("a tiger's eye"))
	check(eye == "a tiger's eye\nTreasure\nWeight 6 · worth ~7g\n[major] for embedding - a small gem, twinkling in shades of gold, red, and brown.\nOne\nTwo\nThree\nand 2 more written of it\nFaine, identified 2022",
		"the price beside the weight, four of the sentences and the rest counted, the kind not said twice: %s" % eye.c_escape())
	check(ItemStats.shown(7.0) == "7" and ItemStats.shown(12.2) == "12.2" and ItemStats.signed(0) == "0"
		and ItemStats.signed(-10.0) == "-10" and ItemStats.signed("+5 vs orcs") == "+5 vs orcs", "numbers as a card shows them")

	# -- The card.
	var item: Dictionary = {"name": "an engraved broadsword", "condition": "brand new", "flags": ["it glows blue"],
		"label": "wielded"}
	var info: Dictionary = {"label": "Weapon", "kind": "sword"}
	var before: String = card_text(item, info, "")
	check(before.begins_with("an engraved broadsword\n") and before.contains("It glows blue")
		and not (before.contains("OB ") or before.contains("Weight") or before.contains("MUME wiki") or before.contains("Faine")),
		"without stats the card holds the item's own lines and no stat block: %s" % before.c_escape())
	var with: String = card_text(item, info, "", sword)
	check(with.begins_with(before + "\n") and with.contains("OB +15 · PB 0\nDamage 12.2 · delay 125% · relative 9.8\nWeight 265\nMagic · Eff vs spell\nSlashing Weapons\nFaine\nMUME wiki: OB +14"),
		"with stats the block follows, the source last: %s" % with.c_escape())
	for absent: String in ["DB", "Absorbs", "null", "<null>"]:
		check(not with.contains(absent), "a field the entry lacks is not on the card: %s" % absent)
	var skin: String = card_text({"name": "a water skin"}, {"label": "Drink"}, "", stats.find("a water skin"))
	check(skin == "a water skin\nDrink\nWeight 15\nMUME wiki", "an entry with the weight alone: %s" % skin.c_escape())
	var helmet: String = card_text({"name": "an ancient, jewelled helmet"}, {"label": "Armour"}, "head",
		stats.find("an ancient, jewelled helmet"))
	check(helmet.contains("Goes on head") and helmet.contains("Absorbs 92%, at most 14") and not helmet.contains("\nHead"),
		"the slot the card names already is not said twice: %s" % helmet.c_escape())
	var cloak: String = card_text({"name": "a grey elven cloak"}, {"label": "Armour"}, "", stats.find("a grey elven cloak"))
	check(cloak.contains("DB +8\nWeight 35\nAbout body\nMUME wiki"), "the slot is said where the card does not name it: %s" % cloak.c_escape())
	var twice: String = card_text({"name": "a bastard sword"}, {"label": "Weapon"}, "", stats.find("a bastard sword"))
	check(twice.contains("MUME wiki · one of 2 written down under this name"), "an entry with variants says so: %s" % twice.c_escape())
	var unknown: String = card_text({"name": "a sable pouch"}, {"label": "Container"}, "", stats.find("a sable pouch"))
	check(unknown == "a sable pouch\nContainer", "nothing written about it: no block: %s" % unknown.c_escape())
	# What examining it showed.
	var examined: Dictionary = {"description": "\nThe broad blade is engraved with running horses, and its edge is keen.\nIt is in good repair.",
		"keywords": ["broadsword", "sword"]}
	var seen: String = card_text(item, info, "", sword, examined)
	check(seen.ends_with("Faine\nMUME wiki: OB +14\nThe broad blade is engraved with running horses, and its edge is keen.\nAnswers to broadsword, sword"),
		"what examining it showed comes last: the first line and the keywords: %s" % seen.c_escape())
	var long_line: String = "A blade " + "of the far eastern marches ".repeat(12)
	var cut: String = card_text(item, info, "", {}, {"description": long_line})
	check(cut.ends_with("…") and cut.length() < before.length() + 150 and not cut.contains("Answers to"),
		"a long first line is cut short; no keywords, no line for them")
	check(card_text(item, info, "", {}, {"description": "An engraved broadsword."}) == before,
		"a description that only repeats the name is not shown")

	# -- The project's own file, where it is there: read whole, and every entry gives its lines.
	var own := ItemStats.new()
	if FileAccess.file_exists(ItemStats.DEFAULT_PATH):
		check(own.load_file() and own.error.is_empty(), "data/items/item_stats.json is read: %d items" % own.items.size())
		var with_lines: int = 0
		var found_again: int = 0
		for key: String in own.items:
			with_lines += 1 if not ItemStats.lines(own.items[key]).is_empty() and not ItemStats.source_words(own.items[key]).is_empty() else 0
			found_again += 1 if own.key_for("a " + str(own.items[key].get("name", ""))) == key else 0
		check(with_lines == own.items.size(), "every entry of it has lines to show and a source: %d of %d" % [with_lines, own.items.size()])
		check(found_again == own.items.size(), "and is found by its own name with an article: %d of %d" % [found_again, own.items.size()])
		var axe: Dictionary = own.find("a two-handed axe")
		check(axe.get("mumedb") is Dictionary and not ItemStats.picture_of(axe).is_empty(),
			"MumeDB's identify and picture are in the project's file: %s" % ItemStats.picture_of(axe))
	else:
		print("(no data/items/item_stats.json here: the fixture alone)")

	# -- MumeDB (tools/merge_mumedb.py): the picture heads the card, and a weapon's numbers say they are one identify's.
	var identified: Dictionary = {"name": "two-handed axe", "ob": 5, "pb": -10, "source": "mumedb", "basis": "as_identified",
		"picture": "res://assets/items/pictures/two-handed-axe.png", "mumedb": {"updated": "2026-07-08"}}
	check(ItemStats.source_words(identified) == "MumeDB, identified 2026", "MumeDB is named, with the year it was identified")
	var pictured: PanelContainer = ItemTooltip.build({"name": "a two-handed axe"}, {"label": "Weapon"}, "", identified)
	var picture: Node = pictured.find_child("ItemPicture", true, false)
	check(picture is TextureRect and (picture as TextureRect).texture != null, "the item's picture heads its card")
	var written_text: String = text_of(pictured)
	pictured.free()
	check(written_text.contains(ItemStats.AS_IDENTIFIED), "and its numbers say they are one identify's: %s" % written_text.c_escape())
	var no_file: Dictionary = identified.duplicate()
	no_file["picture"] = "res://assets/items/pictures/no-such-picture.png"
	var plain: PanelContainer = ItemTooltip.build({"name": "a two-handed axe"}, {"label": "Weapon"}, "", no_file)
	check(plain.find_child("ItemPicture", true, false) == null, "a picture not in this build is left out")
	plain.free()

	# -- Nothing in the card takes the pointer but the card itself, as before.
	var card: PanelContainer = ItemTooltip.build(item, info, "", sword, examined)
	root.add_child(card)
	await process_frame
	check(card.size.x <= ItemTooltip.WIDTH + 16.0 and card.size.y > 0.0, "the card keeps its width: %s" % str(card.size))
	card.free()
	end_test(1 if failed else 0)
