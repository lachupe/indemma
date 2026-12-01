# tier: fast
extends "res://tests/test_support.gd"

const Tooltip = preload("res://src/runtime/hud/item_tooltip.gd")
const Shop = preload("res://src/runtime/hud/shop_window.gd")

# The shop's feature as TradeWindows offers it (carried(), inventory_known(), the purse). The flask is worn, so that the
# Mend list holds it: since FIX.351/FIX.363 that list shows only what the keeper could mend.
class CarriedItems extends Node:
	func carried() -> Array[Dictionary]:
		return [{"name": "a flask of orkish draught", "target": "flask", "count": 1, "index": 0, "condition": "worn"}]

	func inventory_known() -> bool:
		return true

	func purse_copper() -> int:
		return -1

	func purse_state() -> String:
		return "never"

func picture_in(node: Node) -> Texture2D:
	var picture := node.find_child("ItemPicture", true, false) as TextureRect
	return picture.texture if picture != null else null

var failed: bool = false

func _initialize() -> void:
	var classifier := ItemClassifier.new()
	var ring: Texture2D = classifier.item_texture("a sapphire ring", "Ring")
	check(ring != null, "generated sapphire ring loads")
	check(ring == classifier.item_texture("the Sapphire ring!", "Ring"), "article and punctuation match exact item identity")
	check(ring != classifier.icon_texture("Ring"), "specific artwork overrides generic ring")
	check(classifier.item_texture("an unfamiliar bronze ring", "Ring") == classifier.default_texture({"category": "jewel", "kind": "ring"}), "other rings use generic ring art")
	check(classifier.item_texture("a sapphire ring fragment", "Ring") == classifier.default_texture({"category": "jewel", "kind": "ring"}), "no substring matching of unique item art")
	check(classifier.item_texture("unrecognised object", "", false) == null, "specific-only lookup does not return a generic image")
	for item_name: String in ["axe of durin", "black sword", "broad elven blade", "black runed sceptre", "ancient dwarven shield", "fine grey cloak"]:
		check(classifier.item_texture(item_name) != null, "generated image loads: " + item_name)
	check(classifier.item_texture("Glamdring") == classifier.item_texture("the broad elven blade"), "explicit named-item alias uses the same image")
	var artwork: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/items/generated/index.json"))
	for alias: String in artwork.items:
		var texture: Texture2D = classifier.item_texture(alias)
		check(texture != null and texture.resource_path == str(artwork.items[alias].path), "indexed item and alias load specific artwork: " + alias)
	var defaults: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/items/defaults/index.json"))
	check(defaults.kinds.size() == 48 and defaults.categories.size() == 21, "every existing kind and category has a default")
	for pending_fur: String in ["fine lion pelt", "huge black bear fur", "soot-black bear hide", "black warg fur", "cave-bear fur", "soft, thick, white fur", "scorched, grisly fur", "tawny bear fur", "majestic, golden fur", "brown bear fur", "warg fur", "brown fur"]:
		var fur_rule: Dictionary = classifier.classify(pending_fur)
		check(str(fur_rule.get("kind", "")) == "cloak", "back-worn fur has cloak classification: " + pending_fur)
		var fur_image: Texture2D = classifier.item_texture(pending_fur)
		check(fur_image != null, "back-worn fur image loads: " + pending_fur)
		if classifier.item_texture(pending_fur, "", false) == null:
			check(fur_image.resource_path == str(defaults.kinds["armour/cloak"].path), "unfinished back-worn fur uses cloak default: " + pending_fur)
	var art_plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items/artwork-plan.json"))
	for book_name: String in art_plan.items:
		if str(art_plan.items[book_name].get("image_policy", "")) == "generic_book":
			var book_image: Texture2D = classifier.item_texture(book_name)
			check(book_image != null and book_image.resource_path == str(defaults.kinds["book/book"].path), "generic-only book uses book art: " + book_name)
	# A kind added after the defaults were drawn shows its category's default until its own is adopted
	# (tools/item_defaults.py). tool/oil came with FEAT.25 step 3 (0b7de8b55, oil fills the lantern).
	var awaiting_art: Array[String] = []
	for rule: Dictionary in classifier.rules:
		var identity: String = str(rule.category) + "/" + str(rule.kind)
		var texture: Texture2D = classifier.default_texture(rule)
		if not defaults.kinds.has(identity):
			awaiting_art.append(identity)
			check(texture != null and texture.resource_path == str(defaults.categories[str(rule.category)].path), "kind awaiting its default shows its category's: " + identity)
			continue
		check(texture != null and texture.resource_path == str(defaults.kinds[identity].path), "kind default loads: " + identity)
	check(awaiting_art == ["tool/oil"], "the kinds awaiting their own default are the known ones (tool/oil): %s" % [awaiting_art])
	for category: String in classifier.categories:
		var texture: Texture2D = classifier.default_texture({"category": category, "kind": "new kind"})
		check(texture != null and texture.resource_path == str(defaults.categories[category].path), "category covers future kinds: " + category)
	check(classifier.item_texture("") == null, "empty item names stay empty")
	var generic: Texture2D = classifier.item_texture("unrecognised object")
	check(generic != null and generic.resource_path == str(defaults.fallback.path), "unknown items use miscellaneous art")
	var broken := ItemClassifier.new()
	broken.item_texture("warmup")
	broken._artwork["new sword"] = {"path": "res://assets/items/generated/missing.png"}
	check(broken.item_texture("a new sword").resource_path == str(defaults.kinds["weapon/sword"].path), "missing named file falls back to kind")
	broken._defaults = defaults.duplicate(true)
	broken._defaults.kinds["jewel/ring"] = {"path": "res://assets/items/defaults/missing.png"}
	check(broken.item_texture("an unfamiliar ring").resource_path == str(defaults.categories.jewel.path), "missing kind file falls back to category")
	broken._defaults.categories.jewel = {"path": "res://assets/items/defaults/../generated/missing.png"}
	check(broken.item_texture("an unfamiliar ring") == generic, "invalid category path falls back to miscellaneous")
	var window: Variant = load("res://src/runtime/hud/inventory_window.gd").new()
	var cell: Variant = load("res://src/runtime/hud/item_slot.gd").new()
	window.put(cell, {"name": "a sapphire ring"}, 0)
	check(cell.texture != null and cell.texture.resource_path == ring.resource_path, "inventory cell receives specific art")
	window.put(cell, {"name": "a newly discovered belt"}, 0)
	check(cell.texture != null and cell.texture.resource_path == str(defaults.kinds["armour/belt"].path), "new item receives kind default in inventory")
	var default_card: Control = window.tooltip_for(cell)
	check(picture_in(default_card) == cell.texture, "new item hover card receives default")
	default_card.free()
	var draught: Texture2D = classifier.item_texture("a flask of orkish draught")
	check(draught != null, "orkish draught image is available")
	for role: String in ["inventory", "equipment", "container", "ground"]:
		cell.role = role
		window.put(cell, {"name": "a flask of orkish draught"}, 0)
		check(cell.texture == draught, "orkish draught art in " + role)
		var card: Control = window.tooltip_for(cell)
		check(picture_in(card) == draught, "generated art on " + role + " hover card")
		card.free()
	var old_path: String = ring.resource_path
	var fallback := Tooltip.build({"name": "an unknown ring"}, {}, "", {"picture": old_path})
	check(picture_in(fallback) != null and picture_in(fallback).resource_path == old_path, "older picture remains where generated art is absent")
	fallback.free()
	var preferred := Tooltip.build({"name": "a flask of orkish draught"}, {}, "", {"picture": old_path}, {}, draught)
	check(picture_in(preferred) == draught, "generated art wins over an older picture")
	preferred.free()
	var shop := Shop.new()
	var trade := TradeState.new()
	var carried := CarriedItems.new()
	shop.bind(trade)
	shop.feature = carried
	shop.mends = true
	trade.on_shop_list({"rows": [{"number": 1, "name": "flasks of orkish draught", "singular": "flask of orkish draught", "count": 2, "group": 0}]})
	trade.pieces[1] = [{"condition": "new", "price_copper": 10}]
	shop.rebuild_stock()
	var stock_item: TreeItem = shop.stock_item(1)
	check(stock_item != null and stock_item.get_icon(1) == draught, "shop stock resolves singular name to art")
	var piece: TreeItem = shop.stock_item(1, 0)
	check(piece != null and piece.get_icon(1) == draught, "individual shop piece keeps its item's artwork")
	shop.rebuild_yours()
	check(picture_in(shop.yours_rows) == draught, "sell rows show carried item art")
	shop.rebuild_mend()
	check(picture_in(shop.mend_rows) == draught, "repair rows show carried item art")
	trade.on_shop_list({"rows": [{"number": 2, "name": "unfamiliar rings", "singular": "unfamiliar ring", "count": 2, "group": 0}]})
	shop.rebuild_stock()
	check(shop.stock_item(2).get_icon(1).resource_path == str(defaults.kinds["jewel/ring"].path), "new shop stock receives generic kind art")
	shop.free()
	trade.free()
	carried.free()
	cell.free()
	window.free()
	end_test(1 if failed else 0)
