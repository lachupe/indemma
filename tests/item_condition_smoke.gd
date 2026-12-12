# tier: fast
extends "res://tests/test_support.gd"


const ItemCondition = preload("res://src/runtime/hud/item_condition.gd")
const ItemSlot = preload("res://src/runtime/hud/item_slot.gd")

func run() -> void:
	var host := Control.new()
	for word: String in ["flawless", "brand new", "new"]:
		check(ItemCondition.tier(word) == 0, "%s is new" % word)
	for word: String in ["well-maintained", "sound"]:
		check(ItemCondition.tier(word) == 1, "%s is well-maintained" % word)
	for word: String in ["used", "satisfactory", "old"]:
		check(ItemCondition.tier(word) == 2, "%s is used" % word)
	for word: String in ["worn", "neglected", "marred", "battered", "ruined"]:
		check(ItemCondition.tier(word) == 3, "%s is worn" % word)
	check(ItemCondition.tier("Worn") == 3 and ItemCondition.tier(" used ") == 2, "case and spaces do not matter")
	check(ItemCondition.tier("glowing") == -1 and ItemCondition.meaning("glowing").is_empty(), "an unknown word has no step and no meaning")
	check(ItemCondition.torn("ruined") and ItemCondition.torn("tattered") and not ItemCondition.torn("worn") and not ItemCondition.torn("used"), "torn is the worst of the worn")
	var seen: Dictionary = {}
	for word: String in ["new", "well-maintained", "used", "worn", "ruined"]:
		seen[ItemCondition.colour(host, word)] = true
	check(seen.size() == 5, "five looks, four steps and the torn")
	check(not ItemCondition.meaning("used").is_empty() and ItemCondition.meaning("ruined") != ItemCondition.meaning("worn") and ItemCondition.meaning("worn") != ItemCondition.meaning("used"), "the card says what each step costs")
	check(ItemCondition.tone("ruined") == &"danger" and ItemCondition.tone("worn") == &"warning" and ItemCondition.tone("used") == &"text", "the card line follows the dot")
	check(ItemCondition.is_poor("worn") and not ItemCondition.is_poor("used"), "only the worn step is poor")
	var row := ItemSlot.new(28.0)
	host.add_child(row)
	row.size = Vector2(300.0, 28.0)
	row.set_list_mode(true)
	row.show_item({"name": "a loaf of bread", "count": 5, "condition": "worn"}, 0)
	check(row.row_count.position.x + row.row_count.size.x <= row.size.x - ItemSlot.DOT_ROOM, "the count stops short of the condition dot")
	host.free()
	end_test(0 if checks_run > 0 else 1)
