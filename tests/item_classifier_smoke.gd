# tier: fast
extends "res://tests/test_support.gd"

# The inventory's item classifier on real names: every name below is one MUME printed in the
# powwow logs the inventory survey read. Each must land in its category and slot, draw the icon or
# glyph it is meant to, and be named in commands by the word players typed for it. Also that
# every icon the table names is installed, and that every glyph it names is one the window draws.
#
#   ./run.sh --headless --script tests/item_classifier_smoke.gd

const ItemGlyphs = preload("res://src/runtime/hud/item_glyphs.gd")

## name, category, slot hint, icon or glyph, keyword.
const CASES: Array = [
	["an ornate, steel-shafted warhammer", "weapon", "wielded", "Hammer_Double", "warhammer"],
	["an engraved broadsword", "weapon", "wielded", "Sword", "broadsword"],
	["the Elven shortsword with a runic inscription", "weapon", "wielded", "Sword", "shortsword"],
	["a gem-inlaid knife", "weapon", "wielded", "Dagger", "knife"],
	["a mighty dwarven axe", "weapon", "wielded", "Axe_Small", "axe"],
	["a defiled dwarven shield", "shield", "shield", "glyph:shield", "shield"],
	["a white chain mail coif", "armour", "head", "glyph:helmet", "coif"],
	["a shining breastplate", "armour", "body", "Armor_Metal", "breastplate"],
	["a sturdy chain mail hauberk", "armour", "body", "Armor_Metal", "hauberk"],
	["a leather jerkin", "armour", "body", "Armor_Leather", "jerkin"],
	["a fine grey cloak", "armour", "about", "glyph:cloak", "cloak"],
	["a shining pair of vambraces", "armour", "arms", "Armor_Metal2", "vambraces"],
	["a sturdy pair of chain mail sleeves", "armour", "arms", "Armor_Metal2", "sleeves"],
	["a fine pair of metal gauntlets", "armour", "hands", "Glove", "gauntlets"],
	["a shining pair of greaves", "armour", "legs", "glyph:greaves", "greaves"],
	["a black pair of padded boots", "armour", "feet", "glyph:boots", "boots"],
	["a pair of iron-shod boots", "armour", "feet", "glyph:boots", "boots"],
	["a gleaming belt", "armour", "waist", "glyph:belt", "belt"],
	["an old length of iron chain", "jewel", "neck", "Necklace1", "chain"],
	["a fine silver bracelet", "jewel", "wrist", "Ring6", "bracelet"],
	["a ruby ring", "jewel", "finger", "Ring1", "ring"],
	["a red ruby", "gem", "", "Crystal1", "ruby"],
	["a dark stone", "gem", "", "Crystal1", "stone"],
	["a keyring with several keys and a set of lock picks", "container", "wrist", "Key1", "keyring"],
	["a strange set of lock picks", "lockpick", "", "Padlock", "set"],
	["a crude metal key", "key", "", "Key2", "key"],
	["a leather backpack", "container", "back", "Backpack", "backpack"],
	["a sable pouch", "container", "belt", "Pouch", "pouch"],
	["a small sable", "container", "belt", "Pouch", "sable"],
	["a small pouch", "container", "belt", "Pouch", "pouch"],
	["a fragrant-smelling bag", "container", "belt", "Bag", "bag"],
	["a laced quiver", "container", "across_back", "Arrow", "quiver"],
	["a water skin", "drink", "belt", "glyph:waterskin", "skin"],
	["a waterskin", "drink", "belt", "glyph:waterskin", "waterskin"],
	["a bright torch", "light", "held", "glyph:torch", "torch"],
	["a lantern", "light", "held", "glyph:lantern", "lantern"],
	["a flask of orkish draught", "potion", "", "Potion2_Filled", "flask"],
	["a lembas wafer", "food", "", "glyph:bread", "wafer"],
	["a scroll which reads \"ysafg\"", "scroll", "", "Scroll", "scroll"],
	["a copper penny", "money", "", "Coin", "penny"],
	["a wooden pipe", "pipe", "", "glyph:pipe", "pipe"],
	["a long sword", "weapon", "wielded", "Sword", "sword"],
	["a sturdy weapon harness", "armour", "waist", "glyph:belt", "harness"],
	["a braided dwarven beard", "trophy", "", "Bone", "beard"],
	["a curious whatnot", "misc", "", "glyph:bundle", "whatnot"],
]

## A listed group: the name as MMapper splits it off the count, the count, and the keyword.
const GROUPED: Array = [
	["azure scrolls", 2, "scroll"],
	["flasks of orkish draught", 12, "flask"],
	["narrow leaves", 3, "leaves"],
	["small metal flasks", 4, "flask"],
]

var failed: bool = false

func _initialize() -> void:
	var sorter := ItemClassifier.new()
	check(sorter.error.is_empty() and sorter.rules.size() > 30, "the table loads: %s" % sorter.error)
	for entry: Array in CASES:
		var name: String = entry[0]
		var info: Dictionary = sorter.classify(name)
		var drawn: String = str(info.icon) if not str(info.icon).is_empty() else "glyph:" + str(info.glyph)
		check(info.category == entry[1], "%s is %s, not %s" % [name, entry[1], info.category])
		check(info.slot == entry[2], "%s goes to '%s', not '%s'" % [name, entry[2], info.slot])
		check(drawn == entry[3], "%s is drawn as %s, not %s" % [name, entry[3], drawn])
		check(sorter.keyword(name) == entry[4], "%s is named '%s', not '%s'" % [name, entry[4], sorter.keyword(name)])
	for entry: Array in GROUPED:
		check(sorter.keyword(str(entry[0]), int(entry[1])) == entry[2],
			"%d %s are named '%s', not '%s'" % [entry[1], entry[0], entry[2], sorter.keyword(str(entry[0]), int(entry[1]))])
	# MUME's N.keyword: the second ring worn is 2.ring; a keyring is no ring; a grouped line counts
	# as many as it holds.
	var worn: Array = [{"name": "a ruby ring"}, {"name": "a keyring with several keys"}, {"name": "a diamond ring"}]
	check(sorter.target_in(worn, 0) == "ring" and sorter.target_in(worn, 2) == "2.ring",
		"rings are counted among rings: %s, %s" % [sorter.target_in(worn, 0), sorter.target_in(worn, 2)])
	var held: Array = [{"name": "azure scrolls", "count": 2}, {"name": "a black pair of padded boots", "count": 1},
		{"name": "a scroll which reads \"ysafg\"", "count": 1}]
	check(sorter.target_in(held, 2) == "3.scroll", "a grouped line takes as many places as it counts: %s" % sorter.target_in(held, 2))
	check(sorter.target_in(held, 1) == "boots", "a lone pair of boots is plain boots: %s" % sorter.target_in(held, 1))
	# Every icon named is installed, and every glyph named is drawn.
	for rule: Dictionary in sorter.rules:
		var icon: String = str(rule.get("icon", ""))
		if not icon.is_empty():
			check(FileAccess.file_exists(ItemClassifier.ICON_FOLDER + icon + ".png"), "the icon %s is installed" % icon)
			check(sorter.icon_texture(icon) != null, "the icon %s loads" % icon)
		var glyph: String = str(rule.get("glyph", ""))
		check(glyph.is_empty() or glyph in ItemGlyphs.KINDS, "the glyph %s is one the window draws" % glyph)
		check(not icon.is_empty() or not glyph.is_empty(), "every rule is drawn somehow: %s" % str(rule.get("kind", "")))
	var installed: PackedStringArray = DirAccess.get_files_at(ItemClassifier.ICON_FOLDER)
	var pngs: int = 0
	for file: String in installed:
		if file.ends_with(".png"):
			pngs += 1
	check(pngs == 107, "the pack's 107 icons are installed: %d" % pngs)
	check(FileAccess.file_exists(ItemClassifier.ICON_FOLDER + "License.txt"), "with the pack's licence beside them")
	if failed:
		print("item classifier smoke FAILED")
		end_test(1)
	else:
		print("item classifier smoke OK (%d names)" % CASES.size())
		end_test(0)
