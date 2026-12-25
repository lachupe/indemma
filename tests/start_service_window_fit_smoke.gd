# tier: fast
extends "res://tests/test_support.gd"

const Account = preload("res://src/runtime/hud/account_screen.gd")
const Guild = preload("res://src/runtime/hud/guild_window.gd")
const Inn = preload("res://src/runtime/hud/inn_dialog.gd")
const Shop = preload("res://src/runtime/hud/shop_window.gd")
const Trophies = preload("res://src/runtime/hud/trophies_window.gd")
const ROW_COUNT: int = 40
const PROFILE_SIZES: Array[Vector2i] = [Vector2i(UiScale.DESIGN), Vector2i(1280, 720), Vector2i(1536, 864)]

class CarriedItems extends Node:
	var items: Array[Dictionary] = []

	func carried() -> Array[Dictionary]:
		return items

	func inventory_known() -> bool:
		return true

	func purse_state() -> String:
		return "never"

	func purse_copper() -> int:
		return -1

var failed: bool = false
var hud: Hud

func run() -> void:
	var original_size: Vector2i = root.size
	var original_scale: StringName = UiScale.setting_of(root)
	root.size = Vector2i(UiScale.DESIGN)
	UiScale.apply(root, UiScale.DEFAULT)
	hud = Hud.new()
	root.add_child(hud)
	hud.attach(ConsolePanel.new(), [] as Array[Control])
	hud.base.hide()
	WindowPlace.set_bottom_band(LoadingPanel.LINE + LoadingPanel.MARGIN)
	hud.layout()
	await settle()
	await start_windows()
	await service_windows()
	hud.queue_free()
	root.size = original_size
	UiScale.apply(root, original_scale)
	await settle()
	end_test(1 if failed else 0)

func start_windows() -> void:
	var profiles := ProfileStore.new(test_path("start-service-window-fit"), false)
	var races := ProfileRaces.new()
	var characters: Array[Dictionary] = []
	for index: int in ROW_COUNT:
		var character: String = "Findel%s%s" % [char(97 + floori(index / 26.0)), char(97 + index % 26)]
		profiles.create({"name": character, "race": "elf", "class": "scout"})
		profiles.create_offline({"name": character, "race": "elf", "class": "scout"})
		characters.append({"name": character, "race": "elf", "class": "S", "level": index})

	var start := StartScreen.new()
	hud.add_popup(start)
	start.open()
	await measure(start)
	start.hide()

	var login := LoginDialog.new()
	hud.add_popup(login)
	login.show_prompt({"kind": LoginDialog.KIND_PASSWORD, "text": "Password:"}, false)
	await measure(login)
	login.hide()

	var account := Account.new()
	hud.add_popup(account)
	WindowPlace.lift(account, MapGate.CHARACTER_LIFT)
	account.on_session_state({"game": "menu"})
	account.on_package(Protocol.MMAPPER_ACCOUNT_CHARS, {"account": "Test", "chars": characters, "more": true})
	account.select(str(characters[0]["name"]))
	account.show_info_text("Character details\n".repeat(ROW_COUNT))
	await measure(account, [account.rows_scroll, account.info_scroll])
	account.hide()

	var offline := OfflineScreen.new()
	hud.add_popup(offline)
	WindowPlace.lift(offline, MapGate.CHARACTER_LIFT)
	offline.bind(profiles, races)
	offline.open()
	await measure(offline, [offline.rows_scroll])
	offline.hide()

	var profile := ProfileScreen.new()
	profile.bind(profiles, races)
	hud.add_popup(profile, true)
	WindowPlace.lift(profile, MapGate.CHARACTER_LIFT)
	profile.open()
	await measure(profile, [profile.list])
	profile.show_creation()
	profile.start_from.select(ProfileScreen.STARTS.find(ProfileStore.START_OTHER))
	profile.start_from.item_selected.emit(profile.start_from.selected)
	for display_size: Vector2i in PROFILE_SIZES:
		root.size = display_size
		await measure(profile)
		check(profile.discovery.is_visible_in_tree() and profile.avatar_picker.is_visible_in_tree()
			and profile.start_from.is_visible_in_tree() and profile.other_profile.is_visible_in_tree(),
			"the creation form shows Appearance, Discovery and the chosen profile to copy")
		check(profile.discovery.get_global_rect().position.x >= profile.preview.get_global_rect().end.x,
			"Discovery stands beside the figure preview")
	profile.show_picker()
	profile.edit_selected()
	WindowPlace.set_bottom_band(0.0)
	hud.base.show()
	hud.layout()
	for display_size: Vector2i in PROFILE_SIZES:
		root.size = display_size
		await measure(profile)
		check(profile.editing_slug != "" and profile.discovery.is_visible_in_tree() and profile.avatar_picker.is_visible_in_tree(),
			"the editor shows both Discovery and Appearance")
	var strip_edge: float = hud.menu_back.get_rect().end.y + LoadingPanel.LINE + LoadingPanel.MARGIN
	WindowPlace.set_top_band(strip_edge)
	for display_size: Vector2i in [Vector2i(UiScale.DESIGN), Vector2i(1280, 720)]:
		root.size = display_size
		hud.layout()
		await measure(profile)
		check(WindowPlace.bottom_band() == 0.0 and hud.window_top() >= strip_edge + Hud.MARGIN,
			"%s: a line at the top takes no band at the bottom and the windows start under it: top %.0f" % [display_size, hud.window_top()])
		check(profile.get_global_rect().position.y >= strip_edge,
			"%s: the profile window stands under the top line: %s" % [display_size, profile.get_global_rect()])
	WindowPlace.set_top_band(0.0)
	profile.close()
	root.size = Vector2i(UiScale.DESIGN)
	await settle()

func service_windows() -> void:
	var trade := TradeState.new()
	hud.add_child(trade)
	var stock: Array[Dictionary] = []
	var skills: Array[Dictionary] = []
	var slain: Array[Dictionary] = []
	var loot: Array[Dictionary] = []
	var carried := CarriedItems.new()
	hud.add_child(carried)
	for index: int in ROW_COUNT:
		stock.append({"name": "a fine sword %d" % index, "number": index + 1, "price_copper": 100})
		skills.append({"name": "A spell %d" % index, "used": 2, "most": 8, "advice": "Hard to improve"})
		slain.append({"name": "a creature %d" % index, "kills": index})
		loot.append({"name": "an item %d" % index, "count": 1})
		trade.receipts.append({"item": "a shield %d" % index, "at": trade.now()})
		carried.items.append({"name": "a worn shield", "count": 1, "target": "shield%d" % index,
			"condition": "worn", "category": "shield", "matched": true})
	trade.on_shop_list({"keeper": "A smith", "rows": stock})
	trade.on_teacher({"teacher": "A guildmaster", "kind": "spells", "rows": skills, "sessions_left": 10})
	trade.on_trophies({"rows": slain})

	var shop := Shop.new()
	shop.bind(trade)
	shop.feature = carried
	hud.add_popup(shop)
	shop.open_for("A smith", "armour", true)
	shop.choose(1)
	shop.shown_for(1, "The smith describes the item.\n".repeat(ROW_COUNT))
	await measure(shop, [shop.stock, shop.show_scroll])
	shop.show_tab("yours")
	await measure(shop, [shop.yours_scroll])
	shop.show_tab("mend")
	await measure(shop, [shop.mend_scroll, shop.receipts_scroll])
	shop.hide()

	var guild := Guild.new()
	guild.bind(trade)
	hud.add_popup(guild)
	guild.open_for("A guildmaster")
	guild.choose(str(skills[0]["name"]))
	await measure(guild, [guild.body])
	guild.hide()

	var trophies := Trophies.new()
	trophies.bind(trade)
	hud.add_popup(trophies)
	trophies.open()
	await measure(trophies, [trophies.list])
	trophies.hide()

	var inn := Inn.new()
	inn.bind(trade)
	hud.add_popup(inn)
	inn.open_for("An innkeeper")
	await measure(inn)
	inn.hide()

	var ground := LootDialog.new()
	hud.add_popup(ground)
	ground.show_rows("On the ground", loot)
	ground.show()
	await measure(ground, [ground.scroll])

func measure(window: Control, data_views: Array[Control] = []) -> void:
	await settle()
	check(window.is_visible_in_tree(), "%s opens at %s" % [window.name, root.size])
	var bounds: Rect2 = window.get_global_rect()
	var area: Rect2 = hud.window_area(bounds.size, true)
	check(bounds.position.y >= area.position.y - 0.5 and bounds.end.y <= area.end.y + 0.5,
		"%s at %s stands inside its vertical room: %s in %s" % [window.name, root.size, bounds, area])
	for view: Control in data_views:
		check(view.is_visible_in_tree() and view.size.y > 0.0, "%s has room for its data" % view.get_path())
	check_controls(window, bounds, data_views)

func check_controls(parent: Control, bounds: Rect2, data_views: Array[Control]) -> void:
	for node: Node in parent.get_children():
		var child := node as Control
		if child == null or not child.is_visible_in_tree():
			continue
		var rect: Rect2 = child.get_global_rect()
		check(rect.position.y >= bounds.position.y - 0.5 and rect.end.y <= bounds.end.y + 0.5,
			"%s at %s fits within the window: %s in %s" % [child.get_path(), root.size, rect, bounds])
		if data_views.has(child):
			continue
		check(not child is ScrollContainer, "%s cannot hide window sections in a scroller" % child.get_path())
		check_controls(child, bounds, data_views)
