# tier: fast
extends "res://tests/shop_window_smoke.gd"

# The shop window's Mend and resize tab and the one rule behind it and the inventory's menus (ShopWindow.repair_verbs(),
# FEAT.188): what is offered for which item in which shop, the requests, the keeper's words, the receipt, a mending quote
# from an Offer, and closed. On tests/shop_window_smoke.gd's explorer and helpers, split from it to keep it in its size.
#
#   ./run.sh --headless --script tests/shop_mend_smoke.gd

func run() -> void:
	build()
	await settle(2)
	purse(1, 0, 0) # a purse MUME stated, which a paid mend puts in doubt
	check_mend()
	app.queue_free()
	await settle(2)
	print("shop_mend_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "all passed"])
	end_test(1 if failed else 0)

func check_mend() -> void:
	# The rule the Mend tab and the inventory's menus share (FEAT.188): Mend for what is worn and of the trade's kind, Resize
	# for armour at an armourer, nothing where the shop does not mend.
	var cracked_helm: Dictionary = {"name": "a great helm", "condition": "cracked"}
	check(ShopWindowScript.repair_verbs(cracked_helm, "armour", "armour", true) == ["mend", "resize"], "a cracked helm at an armourer: Mend and Resize")
	check(ShopWindowScript.repair_verbs({"condition": "flawless"}, "armour", "armour", true) == ["resize"], "a whole one: Resize only")
	check(ShopWindowScript.repair_verbs(cracked_helm, "armour", "weapon", true).is_empty(), "a weaponsmith neither mends nor resizes a helm")
	check(ShopWindowScript.repair_verbs({"condition": "dented"}, "weapon", "weapon", true) == ["mend"], "but mends a dented sword")
	check(ShopWindowScript.repair_verbs({"condition": ""}, "food", "armour", true).is_empty(), "an apple is never offered")
	check(ShopWindowScript.repair_verbs(cracked_helm, "armour", "armour", false).is_empty(), "nothing where the shop does not mend")
	check(ShopWindowScript.repair_verbs({"condition": "cracked"}, "", "weapon", true) == ["mend"], "a thing the classifier cannot name may be mended")
	check(ShopWindowScript.repair_verbs({"condition": "flawless"}, "armour", "armour", true, true) == ["mend", "resize"],
		"a keeper's mending quote offers Mend whatever the condition says (the flawless jerkin, 2026-11-11)")

	carry([{"name": "a great helm", "count": 1, "condition": "cracked", "flags": []},
		{"name": "a pot helm", "count": 1, "condition": "flawless", "flags": []}, "a long sword", "an apple"])
	app.body_room = "market"
	open_with(HELMS)
	var mend_index: int = ShopWindowScript.TAB_IDS.find("mend")
	check(shop.tabs.is_tab_hidden(mend_index), "a shop that does not mend has no Mend tab")
	shop.show_tab("mend")
	check(shop.tab == "sale" and shop.sale_pane.visible and not shop.mend_pane.visible, "and asking for it leaves For sale")
	check(shop.mend_rows.get_child_count() == 0, "with no row made")
	app.body_room = "armoury"
	feature.open_shop("Angdil")
	finish()
	check(not shop.tabs.is_tab_hidden(mend_index), "an armoury has the tab")
	shop.tabs.current_tab = mend_index
	check(shop.tab == "mend" and shop.mend_pane.visible and not shop.sale_pane.visible, "the tab bar shows Mend and resize")
	check(shop.mend_rows.get_child_count() == 2, "only what the keeper could mend or resize: no sword, no apple (%d)" % shop.mend_rows.get_child_count())
	var cracked: Dictionary = shop.yours_controls["helm"]
	var whole: Dictionary = shop.yours_controls["2.helm"]
	check(cracked["verbs"] == ["mend", "resize"] and whole["verbs"] == ["resize"], "Mend only on what is damaged, Resize on armour")
	check(shop.mend_rows.get_child(0) is ListRow and (shop.mend_rows.get_child(0).find_child("ItemCondition", true, false) as Label).text == "cracked",
		"ListRows (SH6), the condition beside the name")
	check(shop.mend_button.disabled and shop.mend_button.get_parent() == shop.foot, "Mend in the foot, waiting for a picked row")
	shop.pick_mend("2.helm")
	check(shop.mend_button.disabled and not shop.resize_button.disabled, "a whole helm: Resize, no Mend")
	var before: int = mark()
	shop.pick_mend("helm")
	shop.mend_button.pressed.emit()
	# FEAT.435: Mend asks first, a step in the foot (guide 8.6), then goes; its receipt stands at the foot's left.
	check(requests(before).is_empty() and shop.mend_confirm.visible and shop.mend_confirm_text.text.begins_with("Mend a great helm"),
		"Mend asks first: %s" % shop.mend_confirm_text.text)
	shop.mend_confirm_yes.pressed.emit()
	check(requests(before) == [{"action": "shop.mend", "item": "helm"}], "Mend names the item: %s" % str(requests(before)))
	check(not shop.mend_confirm.visible and shop.mend_receipt.is_pending() and shop.mend_receipt.get_parent() == shop.foot,
		"the confirmation goes and the receipt in the foot waits for the answer")
	check(not shop.receipts_label.visible, "no receipt before the keeper took it")
	# The reply as the user's logs show it (keep/info/logs, Angdil at the Grand Hallway).
	var billed: String = "Angdil tells you 'That will be three silver, please.'\nAngdil tells you 'It should be done shortly. If you don't come back after ten hours, I'll be forced to sell it!'"
	feed("MMapper.Shop.Deal", {"kind": "mend", "keeper": "Angdil", "amount_copper": 300, "item": "helm", "request": trade.current,
		"said": "That will be three silver, please.\nIt should be done shortly. If you don't come back after ten hours, I'll be forced to sell it!", "text": billed})
	finish()
	check(shop.words.text == "That will be three silver, please.\nIt should be done shortly. If you don't come back after ten hours, I'll be forced to sell it!",
		"the keeper's words as MMapper read them, a line each: %s" % shop.words.text)
	check(shop.receipts_label.visible and shop.receipts_label.text == "Receipt for helm: ready in 2:00.", "the receipt counts down from two minutes: %s" % shop.receipts_label.text)
	check(shop.purse_words().contains("(stale)"), "and the purse is in doubt")
	trade.receipts[0]["at"] = trade.now() - 130.0
	shop.update_receipts()
	check(shop.receipts_label.text.begins_with("Receipt for helm: ready; collect it here within 9:5"), "then ready, with the ten minutes left: %s" % shop.receipts_label.text)
	trade.receipts[0]["at"] = trade.now() - 800.0
	shop.update_receipts()
	check(shop.receipts_label.text == "Receipt for helm: not collected in time, sold.", "and at last sold: %s" % shop.receipts_label.text)
	trade.receipts.clear()
	check(shop.yours_controls.is_empty() and shop.mend_button.disabled, "the helm is with the keeper: nothing is offered until the next listing")
	carry([{"name": "a great helm", "count": 1, "condition": "cracked", "flags": []},
		{"name": "a pot helm", "count": 1, "condition": "flawless", "flags": []}, "a long sword", "an apple"])
	# A mend answered with no money took nothing: no receipt.
	shop.pick_mend("helm")
	shop.mend_button.pressed.emit()
	shop.mend_confirm_yes.pressed.emit()
	feed("MMapper.Shop.Deal", {"kind": "mend", "item": "helm", "request": trade.current, "text": "You don't have that."})
	finish()
	check(trade.receipts.is_empty() and shop.words.text == "You don't have that.", "words without money make no receipt; MUME's line is shown: %s" % shop.words.text)
	shop.pick_mend("2.helm")
	shop.resize_button.pressed.emit()
	check(shop.mend_confirm_yes.text == "Resize" and shop.mend_confirm_text.text.ends_with("for the keeper's price?"),
		"Resize asks too, naming no price it does not know: %s" % shop.mend_confirm_text.text)
	shop.mend_confirm_yes.pressed.emit()
	check(last_request() == {"action": "shop.resize", "item": "2.helm"}, "Resize names the item: %s" % last_request())
	finish()
	# An Offer's mending quote stands on the Mend row as coins, and offers Mend on a whole piece too.
	feed("MMapper.Shop.Deal", {"kind": "value", "keeper": "Angdil", "item": "helm", "amount_copper": 40, "mend_copper": 6, "said": "Forty copper."})
	var quote: MoneyView = shop.mend_rows.get_child(0).find_child("MendQuote", true, false)
	check(quote.visible and quote.copper == 6, "the mending quote of the last Offer stands on the Mend row")
	feed("MMapper.Shop.Deal", {"kind": "value", "keeper": "Angdil", "item": "2.helm", "amount_copper": 90, "mend_copper": 2, "said": "Ninety copper."})
	check("mend" in shop.yours_controls["2.helm"]["verbs"], "a flawless helm the keeper quoted for gets Mend")
	# A new inventory listing: the answers asked by the old selectors go.
	carry([{"name": "a great helm", "count": 1, "condition": "cracked", "flags": []},
		{"name": "a pot helm", "count": 1, "condition": "flawless", "flags": []}, "a long sword", "an apple"])
	check(trade.values.is_empty() and not "mend" in shop.yours_controls["2.helm"]["verbs"], "a new listing forgets the Offers' answers")
	feed("MMapper.Shop.Deal", {"kind": "closed", "keeper": "Angdil", "said": "Sorry, we are closed."})
	shop.pick_mend("helm")
	check(shop.mend_button.text == "Mend" and shop.mend_button.disabled, "closed turns Mend off, after a value's answer as well")
	check(shop.resize_button.disabled, "and Resize")
	trade.receipts.clear()
	feature.close_all()
