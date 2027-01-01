# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var app := (load("res://scenes/world.tscn") as PackedScene).instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(4)

	var dialogs: TextDialogs = null
	for feature: Node in app.features:
		if feature is TextDialogs:
			dialogs = feature as TextDialogs
			break
	var trade: TradeWindows = app.trade_windows
	var menu: MainMenu = app.main_menu

	check(dialogs != null and trade != null and menu != null, "features and MainMenu exist")
	check(dialogs.global_reader == null and dialogs.room_reader == null and dialogs.comms_drawer == null and dialogs.skill_intel == null,
		"TextDialogs lazy windows are null after startup")
	check(not dialogs.is_news_open() and not dialogs.is_reader_open() and not dialogs.is_comms_open() and not dialogs.is_intel_open(),
		"TextDialogs open checks return false while null")
	check(trade.shop == null and trade.guild == null and trade.inn == null and trade.trophies == null,
		"TradeWindows lazy windows are null after startup")
	check(trade.windows().is_empty() and not trade.any_open() and not trade.typing(),
		"TradeWindows queries are safe while null")
	check(menu.settings == null and menu.graphics == null and menu.input_page == null and menu.connection_page == null and app.commands.bindings_page == null,
		"MainMenu SettingsWindow and its embedded pages are null after startup")

	app.hud.palette.set_preset(UiTheme.names()[1] if UiTheme.names().size() > 1 else UiTheme.DEFAULT)
	app.hud.layout()
	dialogs.forget()
	trade.close_all()
	trade.forget()
	await settle(1)
	check(dialogs.global_reader == null and trade.shop == null and menu.settings == null,
		"palette change, layout, close_all and forget do not instantiate lazy windows")

	var nodes_before: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

	dialogs.open_news_section("news")
	await settle(1)
	check(dialogs.global_reader != null and dialogs.is_news_open() and dialogs.global_reader.is_inside_tree(),
		"GlobalReaderWindow lazily instantiates on open_news_section")
	dialogs.global_reader.close()

	dialogs.open_reader()
	await settle(1)
	check(dialogs.room_reader != null and dialogs.is_reader_open() and dialogs.room_reader.is_inside_tree(),
		"RoomReaderWindow lazily instantiates on open_reader")
	dialogs.room_reader.close()

	dialogs.open_comms()
	await settle(1)
	check(dialogs.comms_drawer != null and dialogs.is_comms_open() and app.hud.comms_drawer == dialogs.comms_drawer,
		"CommsDrawer lazily instantiates and registers on Hud")
	dialogs.comms_drawer.close()

	dialogs.open_intel("track")
	await settle(1)
	check(dialogs.skill_intel != null and dialogs.is_intel_open() and app.hud.skill_intel == dialogs.skill_intel,
		"SkillIntelWindow lazily instantiates and registers on Hud")
	check(DialogStack.top(root.get_tree()) == dialogs.skill_intel, "Close dialog reaches the information window")
	dialogs.skill_intel.tell_requested.emit("Kwarin")
	await settle(1)
	check(app.commands.prompt.visible and app.commands.prompt.pick.text == "Kwarin", "Tell in the list opens the tell prompt on that name")
	app.commands.prompt.cancel()
	dialogs.skill_intel.close()

	trade.open_shop("Merchant")
	await settle(1)
	check(trade.shop != null and trade.shop.visible and trade.shop.is_inside_tree() and trade.any_open(),
		"ShopWindow lazily instantiates on open_shop")
	trade.close(trade.shop)

	trade.open_guild("Trainer")
	await settle(1)
	check(trade.guild != null and trade.guild.visible and trade.guild.is_inside_tree(),
		"GuildWindow lazily instantiates on open_guild")
	trade.close(trade.guild)

	trade.open_inn("Innkeeper")
	await settle(1)
	check(trade.inn != null and trade.inn.visible and trade.inn.is_inside_tree(),
		"InnDialog lazily instantiates on open_inn")
	trade.close(trade.inn)

	trade.open_trophies()
	await settle(1)
	check(trade.trophies != null and trade.trophies.visible and trade.trophies.is_inside_tree(),
		"TrophiesWindow lazily instantiates on open_trophies")
	trade.close(trade.trophies)

	menu.open_settings(SettingsWindow.GRAPHICS)
	await settle(1)
	check(menu.settings != null and menu.settings.visible and menu.graphics != null and menu.graphics.is_visible_in_tree()
		and menu.input_page != null and menu.connection_page != null and app.commands.bindings_page != null,
		"SettingsWindow and its embedded pages lazily instantiate on open_settings")
	menu.settings.close()
	await settle(1)

	var nodes_after: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var saved_nodes: int = nodes_after - nodes_before
	check(saved_nodes > 50, "lazy-building avoids eager startup nodes: saved %d nodes (%d -> %d)" % [saved_nodes, nodes_before, nodes_after])

	dialogs = null
	trade = null
	menu = null
	link = null
	app.queue_free()
	app = null
	await settle(3)
	if not failed:
		print("PASS: lazy HUD windows (%d nodes deferred from startup: %d -> %d)" % [saved_nodes, nodes_before, nodes_after])
	end_test(1 if failed else 0)
