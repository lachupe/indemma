# tier: fast
extends "res://tests/test_support.gd"

# The money widget (src/runtime/hud/money_view.gd, FEAT.185): money as numbers with coin pictures, over the one breaking of copper into coins
# (TradeState.coin_parts(), 1 gold = 20 silver = 2000 copper, 1 silver = 100 copper). The rules: the zero denominations are left
# out, nothing is one copper coin of 0, an unknown amount is a dash, the "up to" mark stays, the coins carried are shown as stated;
# and no other file of src/ breaks copper into coins or writes the money letters itself (a ratchet: the count only goes down).
#
#   ./run.sh --headless --script tests/money_view_smoke.gd

## Files of src/ (besides trade_state.gd) that may still write an amount's letters or the copper rates themselves: none.
const FORMATTER_ALLOWED: Dictionary = {}

var failed: bool = false

func run() -> void:
	check_parts()
	check_widget()
	check_coins_as_carried()
	check_one_formatter()
	check_exact_price()
	end_test(1 if failed else 0)

func names_of(parts: Array[Dictionary]) -> PackedStringArray:
	var names: PackedStringArray = []
	for part: Dictionary in parts:
		names.append("%d %s" % [part["count"], part["coin"]])
	return names

func check_parts() -> void:
	check(names_of(TradeState.coin_parts(8703)) == PackedStringArray(["4 gold", "7 silver", "3 copper"]), "8703 copper is 4 gold 7 silver 3 copper: %s" % [names_of(TradeState.coin_parts(8703))])
	check(names_of(TradeState.coin_parts(2000)) == PackedStringArray(["1 gold"]), "a round gold leaves the zero ones out")
	check(names_of(TradeState.coin_parts(100)) == PackedStringArray(["1 silver"]), "100 copper is a silver")
	check(names_of(TradeState.coin_parts(99)) == PackedStringArray(["99 copper"]), "99 copper stays copper")
	check(names_of(TradeState.coin_parts(0)) == PackedStringArray(["0 copper"]), "nothing is a copper coin with 0")
	check(TradeState.coin_parts(-1).is_empty(), "unknown has no coins")
	check(TradeState.money(8703) == "4g 7s 3c" and TradeState.money(0) == "0c" and TradeState.money(-1) == "—", "the text is made of the same parts")
	check(TradeState.money(24594) == "12g 5s 94c", "the inn's 12 gold, 5 silver, 94 copper")

func labels_of(view: MoneyView) -> PackedStringArray:
	var words: PackedStringArray = []
	for child: Node in view.get_children():
		if child is Label:
			words.append((child as Label).text)
		elif child is TextureRect:
			words.append("[%s]" % str(child.name).trim_prefix("Coin").to_lower())
	return words

func check_widget() -> void:
	var view := MoneyView.new()
	root.add_child(view)
	view.set_copper(8703)
	check(labels_of(view) == PackedStringArray(["4", "[gold]", "7", "[silver]", "3", "[copper]"]), "numbers and coin pictures: %s" % [labels_of(view)])
	check(view.words() == "4g 7s 3c" and view.tooltip_text == "4g 7s 3c", "the text of the same amount")
	view.set_copper(2000)
	check(labels_of(view) == PackedStringArray(["1", "[gold]"]), "the zero denominations are left out: %s" % [labels_of(view)])
	view.set_copper(0)
	check(labels_of(view) == PackedStringArray(["0", "[copper]"]), "nothing is a copper coin with 0: %s" % [labels_of(view)])
	view.set_copper(-1)
	check(labels_of(view) == PackedStringArray(["—"]) and view.words() == "—", "unknown is a dash: %s" % [labels_of(view)])
	view.set_copper(229, true)
	check(labels_of(view) == PackedStringArray(["≤", "2", "[silver]", "29", "[copper]"]) and view.words() == "≤ 2s 29c", "the ceiling keeps its mark: %s" % [labels_of(view)])
	check(MoneyView.leading_coin(8703) == "gold" and MoneyView.leading_coin(150) == "silver" and MoneyView.leading_coin(5) == "copper" and MoneyView.leading_coin(-1) == "",
		"a cell with room for one picture gets the largest denomination")
	# The coins are small, flat and muted: not a bright cartoon yellow.
	for kind: String in ["gold", "silver", "copper"]:
		var texture: ImageTexture = MoneyView.coin_texture(kind)
		var image: Image = texture.get_image()
		var middle: Color = image.get_pixel(MoneyView.COIN_PX / 2, MoneyView.COIN_PX / 2)
		check(texture.get_width() == MoneyView.COIN_PX and middle.a == 1.0 and middle.s < 0.65, "the %s coin is a muted disc: %s" % [kind, middle])
		check(image.get_pixel(0, 0).a == 0.0, "and round: its corner is clear")
	view.queue_free()

func check_coins_as_carried() -> void:
	var view := MoneyView.new()
	root.add_child(view)
	view.set_coins(262, 14, 59)
	check(labels_of(view) == PackedStringArray(["262", "[gold]", "14", "[silver]", "59", "[copper]"]), "the sheet's coins as stated: %s" % [labels_of(view)])
	view.set_coins(0, null, null)
	check(labels_of(view) == PackedStringArray(["0", "[copper]"]), "only a zero gold said: a copper coin of 0")
	view.set_coins(null, null, null)
	check(labels_of(view) == PackedStringArray(["—"]), "nothing said is a dash")
	view.set_coins(12, null, 340)
	check(labels_of(view) == PackedStringArray(["12", "[gold]", "340", "[copper]"]), "340 copper stays 340 copper, as MUME carries it (not made into silver): %s" % [labels_of(view)])
	view.queue_free()

## The files of src/ other than trade_state.gd that write an amount as "4g 17s" or know the copper rates: none may.
func check_one_formatter() -> void:
	var found: Dictionary = {}
	var pattern := RegEx.create_from_string("\"[^\"\\n]*%d[gsc]\\b[^\"\\n]*\"|\\b(?:GOLD|SILVER)\\b\\s*[*/%]|[/%*]\\s*(?:2000|100)\\b\\s*\\)")
	for path: String in source_files("res://src"):
		if path.ends_with("src/runtime/session/trade_state.gd") or path.ends_with("src/runtime/hud/money_view.gd"):
			continue
		var text: String = FileAccess.get_file_as_string(path)
		var hits: int = 0
		for line: String in text.split("\n"):
			var code: String = line.strip_edges()
			if code.begins_with("#") or code.begins_with("##"):
				continue
			if pattern.search(code) != null and (code.contains("silver") or code.contains("copper") or code.contains("gold") or code.contains("money") or code.contains("GOLD") or code.contains("SILVER")):
				hits += 1
		if hits > 0:
			found[path] = hits
	for path: String in found:
		var allowed: int = int(FORMATTER_ALLOWED.get(path, 0))
		check(int(found[path]) <= allowed, "%s writes or breaks money itself (%d); use TradeState.money()/coin_parts() or MoneyView" % [path, found[path]])
	check(true, "one money formatter")

func source_files(directory: String) -> PackedStringArray:
	var files: PackedStringArray = []
	for name: String in DirAccess.get_files_at(directory):
		if name.ends_with(".gd"):
			files.append(directory.path_join(name))
	for folder: String in DirAccess.get_directories_at(directory):
		files.append_array(source_files(directory.path_join(folder)))
	return files

## An item's own price (a single item, a piece) has no ceiling mark; a stack's keeps it (the shop's price words, shop_window.gd).
func check_exact_price() -> void:
	var shop: GDScript = load("res://src/runtime/hud/shop_window.gd")
	check(shop.price_words({"price_copper": 125, "price_exact": true}) == "1s 25c" and shop.price_words({"price_copper": 125}) == "≤ 1s 25c",
		"an item's own price has no ceiling mark (FIX.355's single items), a stack's keeps it")

