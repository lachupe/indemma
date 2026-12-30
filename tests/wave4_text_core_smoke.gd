# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func run() -> void:
	check_text_feed()
	check_reader_state()
	check_unanswered_read()
	check_comms_feed()
	check_comms_copies()
	check_system_channel()
	check_group_tell_evening()
	check_skill_intel()
	end_test(1 if failed else 0)

func check_text_feed() -> void:
	var feed := TextFeed.new()
	var t: Array[float] = [100.0]
	feed.clock = func() -> float: return t[0]
	feed.limit = 3
	feed.push({"ch": "tell", "text": "one"}, true)
	t[0] = 105.0
	feed.push({"ch": "room", "text": "two"}, true)
	feed.push({"ch": "tell", "text": "three"}, false)
	feed.push({"ch": "group", "text": "four"}, true)
	check(feed.count() == 3 and str(feed.entries[0]["text"]) == "two" and int(feed.unread) == 3,
		"TextFeed caps entries and counts unread")
	check(feed.filtered(func(item: Dictionary) -> bool: return str(item["ch"]) == "tell").size() == 1,
		"TextFeed.filtered narrows by predicate")
	feed.mark_read()
	check(feed.unread == 0, "TextFeed.mark_read clears unread")
	feed.clear()
	check(feed.count() == 0, "TextFeed.clear empties buffer")

func check_reader_state() -> void:
	var reader := TextReaderState.new()
	var t: Array[float] = [1000.0]
	reader.clock = func() -> float: return t[0]
	var notices: Array = []
	var opened: Array = []
	var updated: Array = []
	var boards: Array = []
	var pagers: Array = []
	reader.login_unread_noticed.connect(func(summary: String, counts: Dictionary, primary: String) -> void:
		notices.append([summary, counts, primary]))
	reader.document_opened.connect(func(scope: String, doc: Dictionary) -> void:
		opened.append([scope, doc]))
	reader.document_updated.connect(func(scope: String, doc: Dictionary) -> void:
		updated.append([scope, doc]))
	reader.board_list_updated.connect(func(scope: String, section: String, posts: Array[Dictionary], title: String) -> void:
		boards.append([scope, section, posts, title]))
	reader.pager_changed.connect(func(active: bool, prompt: String, pct: int, narrow: bool) -> void:
		pagers.append([active, prompt, pct, narrow]))

	reader.feed_terminal("Welcome to MUME!\nUnread messages:\n  News of Arda (3)\n  Justice (1)\n  FAQ (2)\n", true)
	check(reader.total_global_unread() == 6 and notices.size() == 1 and str(notices[0][2]) == "news",
		"login unread block captures News/Justice/FAQ counts and primary board: %s" % [notices])

	reader.note_command("news")
	reader.feed_terminal("News of Arda\n142* : Autumn changes (Manwe) [Oct 10]\n141 : Rules update (Varda)\n", true)
	check(boards.size() == 1 and boards[0][0] == "global" and boards[0][1] == "news" and (boards[0][2] as Array).size() == 2,
		"global board list parsed cleanly: %s" % [boards])

	reader.note_command("news read 142")
	reader.feed_terminal("Page 1 title line\nFirst paragraph.\n*** Ret:cont, b:back, r:redisp, q:quit (74%) ***\n", true)
	check(reader.pager_active and reader.pager_narrow and reader.pager_pct == 74 and opened.size() == 1,
		"narrow pager prompt detected with 74%% and page 1 opened: pct=%d narrow=%s" % [reader.pager_pct, reader.pager_narrow])
	reader.note_command("")
	reader.feed_terminal("Second paragraph.\n*** Return: continue, b: back, r: redisplay, q: quit (100%) ***\n", true)
	check(reader.pager_active and not reader.pager_narrow and reader.pager_pct == 100 and updated.size() == 1,
		"wide pager prompt updates active doc cleanly")
	reader.feed_terminal("Final line.\no HP:Fine Mana:Warm>", true)
	check(not reader.pager_active and updated.size() == 2 and str((updated[1][1] as Dictionary)["body"]).contains("Final line."),
		"final chunk finishes pager and appends tail to document")

	reader.on_viewed("Help on Tracking", "Tracking reveals trails.\n\nSee also: hunt, stalk.\n")
	check(opened.size() == 2 and str(opened[1][0]) == "global" and str((opened[1][1] as Dictionary)["section"]) == "help"
		and Array((opened[1][1] as Dictionary)["see_also"]) == ["hunt", "stalk"],
		"ViewedTexts Help routes to help section and extracts See also topics")

	reader.note_command("look board")
	reader.on_viewed("Board of Bree", "12 : Lost pony (Barliman)")
	check(str(opened[2][0]) == "room" and str((opened[2][1] as Dictionary)["section"]) == "board",
		"room board viewing routes to room scope")

	var seen_row: Dictionary = TextReaderState.parse_board_post_line("21840+ : Rule clarification (Ilmarin) [Dec 1]")
	var arch_row: Dictionary = TextReaderState.parse_board_post_line("21001- : Old event (Varda) [2024]")
	var kept_arch_row: Dictionary = TextReaderState.parse_board_post_line("21002-# : Kept archive (Manwe)")
	var dash_row: Dictionary = TextReaderState.parse_board_post_line("141 - Re: Legacy hunt topic (Huntar)")
	check(int(seen_row.get("number", 0)) == 21840 and bool(seen_row.get("seen", false)) and not bool(seen_row.get("unread", false))
		and int(arch_row.get("number", 0)) == 21001 and bool(arch_row.get("archived", false))
		and int(kept_arch_row.get("number", 0)) == 21002 and bool(kept_arch_row.get("kept", false)) and bool(kept_arch_row.get("archived", false))
		and int(dash_row.get("number", 0)) == 141 and str(dash_row.get("title", "")) == "Re: Legacy hunt topic" and str(dash_row.get("author", "")) == "Huntar",
		"parse_board_post_line extracts seen, archived, kept, and legacy dash formats")

	var opened_before_historic: int = opened.size()
	reader.global_unread["news"] = 4
	reader.note_command("news tail 20")
	reader.feed_terminal("News of Arda\n21004+ : Recent note (Estel)\n", true)
	check(int(reader.global_unread["news"]) == 4 and str(reader.list_meta_for("global", "news").get("mode", "")) == "tail"
		and reader.posts_for("global", "news").size() == 1 and opened.size() == opened_before_historic,
		"news tail parses index without clobbering unread count or creating fake docs")

	reader.note_command("news tail 20")
	reader.feed_terminal("*#>", true)
	check(reader.posts_for("global", "news").is_empty() and str(reader.list_meta_for("global", "news").get("empty_note", "")) == "No posts"
		and int(reader.global_unread["news"]) == 4 and opened.size() == opened_before_historic,
		"a reply that is only the prompt empties the list and keeps the prompt out: %s" % [reader.list_meta_for("global", "news")])

	reader.note_command("news whole")
	reader.feed_terminal("News of Arda\n21000- : First old (Varda)\n21001-# : Second old (Manwe)\n*** Return: continue, b: back, r: redisplay, q: quit (50%) ***\n", true)
	check(reader.pager_active and reader.pager_kind == "board_list" and reader.pager_scope == "global" and reader.pager_section == "news"
		and bool(reader.list_meta_for("global", "news").get("paging", false))
		and reader.posts_for("global", "news").size() == 2 and opened.size() == opened_before_historic,
		"paged news whole streams page 1 rows while board pager stays active")
	reader.note_command("")
	reader.feed_terminal("21001-# : Second old (Manwe)\n21002+ : Third entry (Estel)\no HP:Fine Mana:Warm>", true)
	check(not reader.pager_active and not bool(reader.list_meta_for("global", "news").get("paging", true))
		and reader.posts_for("global", "news").size() == 3 and opened.size() == opened_before_historic,
		"paged news whole deduplicates and completes list across pages: %s" % [reader.posts_for("global", "news")])

	reader.note_command("news search ranger")
	reader.feed_terminal("21005+ : Ranger paths (Halbarad)\n*** Ret:cont, b:back, r:redisp, q:quit (40%) ***\n", true)
	check(reader.pager_active and reader.posts_for("global", "news").size() == 1,
		"news search enters paged list capture cleanly")
	reader.note_command("q")
	check(not reader.pager_active and not bool(reader.list_meta_for("global", "news").get("paging", true))
		and reader.posts_for("global", "news").size() == 1,
		"quitting paged list mid-stream keeps rows loaded so far")

	reader.note_command("news 21005")
	reader.feed_terminal("Ranger paths body text.\no HP:Fine>", true)
	check(int(reader.docs_for("global", "news")[0].get("post_number", -1)) == 21005,
		"reading historic news post stores its post_number on opened document")

	var opened_before_catchup: int = opened.size()
	reader.note_command("news catchup")
	reader.feed_terminal("All news messages marked read.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 0 and opened.size() == opened_before_catchup,
		"news catchup clears unread count without opening a dummy document")

	reader.note_command("look whole board")
	reader.feed_terminal("Bree Board\n10- : Old Bree notice (Butterbur)\n12+ : Pony sale (Barliman)\n", true)
	check(str(reader.list_meta_for("room").get("mode", "")) == "all" and reader.posts_for("room").size() == 2,
		"look whole board parses room historic listing")
	reader.note_command("search board pony")
	reader.feed_terminal("12+ : Pony sale (Barliman)\n", true)
	check(str(reader.list_meta_for("room").get("mode", "")) == "search" and reader.posts_for("room").size() == 1,
		"search board updates room list mode and matching posts")

	reader.global_unread["news"] = 2
	reader.note_command("news")
	reader.feed_terminal("News of Arda\n300* : Solstice patrol (Elrond)\n301+ : Roads clear (Manwe)\n", true)
	check(int(reader.global_unread["news"]) == 1, "news listing updates unread count to 1")
	reader.note_command("news 300")
	reader.feed_terminal("\u001b[32mGreen patrol report\u001b[0m\nSecond line.\no HP:Fine>", true)
	var green_doc: Dictionary = reader.docs_for("global", "news")[0]
	check(int(reader.global_unread["news"]) == 0
		and bool(reader.posts_for("global", "news")[0].get("seen", false))
		and not bool(reader.posts_for("global", "news")[0].get("unread", true)),
		"reading unread post #300 ticks global_unread down in real time and marks post seen")
	check(str(green_doc.get("ansi", "")).contains("\u001b[32m") and str(green_doc.get("body", "")) == "Green patrol report\nSecond line.",
		"reader preserves raw ANSI escapes while keeping plain body text clean")

	reader.global_unread["news"] = 3
	reader.note_command("news")
	reader.feed_terminal("News of Arda\n403 : Made-up roads (Elrond)\n402 : Made-up bridges (Manwe)\n401 : Made-up rivers (Varda)\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 3 and reader.posts_for("global", "news").all(func(row: Dictionary) -> bool: return bool(row["unread"])),
		"every post of MUME's own unread list is unread, without a star too: %s" % [reader.posts_for("global", "news")])
	reader.note_command("news 402")
	reader.feed_terminal("Message 402 : Made-up bridges (Manwe)\nBody.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 2 and bool(reader.posts_for("global", "news")[1]["seen"])
		and bool(reader.posts_for("global", "news")[0]["unread"]) and bool(reader.posts_for("global", "news")[2]["unread"]),
		"reading a post without a star takes it, and only it, off the unread count")
	reader.note_command("news 402")
	reader.feed_terminal("Message 402 : Made-up bridges (Manwe)\nBody.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 2, "reading the same post again does not count twice")
	check(reader.next_unread("news") == 401, "the next unread post is the oldest one not read yet: %d" % reader.next_unread("news"))
	reader.note_command("news 401")
	reader.feed_terminal("Message 401 : Made-up rivers (Varda)\nBody.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 1 and bool(reader.posts_for("global", "news")[2]["seen"]) and reader.next_unread("news") == 403,
		"once read, the next one is the one left")
	reader.note_command("news tail 20")
	reader.feed_terminal("News of Arda\n403 : Made-up roads (Elrond)\n402 : Made-up bridges (Manwe)\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 1 and bool(reader.posts_for("global", "news")[0]["unread"])
		and not bool(reader.posts_for("global", "news")[1]["unread"]),
		"the recent list still knows which posts are unread")
	reader.note_command("news 403")
	reader.feed_terminal("Message 403 : Made-up roads (Elrond)\nBody.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 0, "a post read from the recent list leaves the unread count")

	reader.global_unread["news"] = 5
	reader.note_command("news")
	reader.feed_terminal("News of Arda\n503 : Made-up one (Elrond)\n502 : Made-up two (Manwe)\n*** Return: continue, b: back, r: redisplay, q: quit (50%) ***\n", true)
	check(reader.pager_active and int(reader.global_unread["news"]) == 5, "half an unread list does not lower the count")
	check(reader.next_unread("news") == -1, "half an unread list does not say which post is next")
	reader.note_command("q")
	reader.note_command("news tail 20")
	reader.feed_terminal("News of Arda\n503 : Made-up one (Elrond)\n450 : Made-up old one (Varda)\no HP:Fine>", true)
	check(bool(reader.posts_for("global", "news")[0]["unread"]) and not bool(reader.posts_for("global", "news")[1]["unread"]),
		"what half an unread list showed is still known to be unread in the recent list")
	reader.note_command("news catchup")
	reader.feed_terminal("All news messages marked read.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 0 and not reader.posts_for("global", "news").any(func(row: Dictionary) -> bool: return bool(row["unread"])),
		"catching up leaves no listed post unread")

	reader.note_command("news")
	reader.feed_terminal("News of Arda\n602 : Made-up north (Elrond)\n601 : Made-up south (Manwe)\no HP:Fine>", true)
	reader.note_command("news next")
	reader.feed_terminal("Made-up body.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 1 and reader.next_unread("news") == -1, "after a typed next, MUME says which post is next")
	reader.note_command("news 601")
	reader.feed_terminal("Made-up body.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 1 and reader.next_unread("news") == 602, "the post read that way is not counted twice")

	reader.global_unread["news"] = 1
	reader.note_command("news next")
	reader.feed_terminal("Next post body.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 0, "news next ticks global_unread down cleanly")

	var sync_requests: Array[String] = []
	reader.unread_sync_needed.connect(func(sec: String) -> void: sync_requests.append(sec))
	reader.forget()
	reader.global_unread["news"] = 2
	reader.note_command("news")
	reader.feed_terminal("News of Arda\n701 : First (Elrond)\n702 : Second (Manwe)\no HP:Fine>", true)
	reader.note_command("news next")
	reader.feed_terminal("Message 701 : First (Elrond)\nBody text.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 1 and reader.next_unread("news") == 702 and sync_requests.is_empty(),
		"news next parses Message N header and keeps next_unread accurate without extra sync: %d %s" % [reader.next_unread("news"), sync_requests])

	reader.note_command("news next")
	reader.feed_terminal("There are no unread messages.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 0 and sync_requests == ["news"],
		"news next with unknown post number requests quiet unread sync without prose heuristic: %s" % [sync_requests])

	reader.forget()
	sync_requests.clear()
	reader.global_unread["news"] = 3
	reader.note_command("news 801")
	reader.feed_terminal("Message 801 : Direct (Elrond)\nBody.\no HP:Fine>", true)
	check(sync_requests == ["news"], "reading a post by number before listing queues unread sync: %s" % [sync_requests])

	reader.forget()
	reader.global_unread["news"] = 2
	reader.note_command("news")
	reader.feed_terminal("News of Arda\n810 : Old (Elrond)\n*** Return: continue, b: back, r: redisplay, q: quit (50%) ***\n", true)
	reader.note_command("q")
	reader.note_command("news")
	reader.feed_terminal("News of Arda\n820 : New (Manwe)\n*** Return: continue, b: back, r: redisplay, q: quit (50%) ***\n", true)
	reader.feed_terminal("821 : Newer (Varda)\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 2 and reader.next_unread("news") == 820,
		"restarted paged unread list resets stale unread numbers: %d %d" % [int(reader.global_unread["news"]), reader.next_unread("news")])

	var list_updates: Array[int] = []
	reader.board_list_updated.connect(func(_s: String, _sec: String, posts: Array[Dictionary], _t: String) -> void: list_updates.append(posts.size()))
	list_updates.clear()
	reader.note_command("news catchup")
	check(not list_updates.is_empty() and int(reader.global_unread["news"]) == 0,
		"catchup emits board_list_updated and clears unread count")

	sync_requests.clear()
	reader.note_command("news catchup -5")
	reader.feed_terminal("Marked caught up.\no HP:Fine>", true)
	reader.note_command("news reset")
	reader.feed_terminal("Reset done.\no HP:Fine>", true)
	check(sync_requests == ["news", "news"], "partial catchup and reset queue unread sync after prompt: %s" % [sync_requests])

	reader.global_unread["news"] = 1
	reader.note_command("map global")
	reader.feed_terminal("Map legend mentions unread news 99 here.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 1 and str(reader.docs_for("global", "viewed")[0].get("body", "")).contains("unread news 99"),
		"doc capture does not consume lines matching unread news text")

	var fake_time: Array[float] = [100.0]
	reader.clock = func() -> float: return fake_time[0]
	var expired_events: Array[String] = []
	reader.reply_expired.connect(func(scope: String, sec: String) -> void: expired_events.append(scope + ":" + sec))
	reader.note_command("news")
	fake_time[0] = 100.0 + TextReaderState.REPLY_WAIT + 1.0
	check(not reader.awaiting_reply() and expired_events == ["global:news"],
		"unanswered board_list expires and emits reply_expired: %s" % [expired_events])
	reader.clock = reader.default_clock.wall

	reader.forget()
	sync_requests.clear()
	reader.global_unread["news"] = 2
	reader.note_command("news")
	reader.feed_terminal("News of Arda\n701 : First (Elrond)\n702 : Second (Manwe)\no HP:Fine>", true)
	reader.note_command("news tail 20")
	reader.feed_terminal("News of Arda\n600 : Old post (Varda)\n701 : First (Elrond)\no HP:Fine>", true)
	reader.note_command("news 600")
	reader.feed_terminal("Message 600 : Old post (Varda)\nOld body.\no HP:Fine>", true)
	check(sync_requests.is_empty() and int(reader.global_unread["news"]) == 2,
		"reading an old post when unread list matches count triggers no sync: %s" % [sync_requests])

	reader.global_unread["news"] = 1
	reader.note_command("news next")
	reader.feed_terminal("No new events this week.\no HP:Fine>", true)
	check(not reader.docs_for("global", "news").is_empty() and str(reader.docs_for("global", "news")[0].get("body", "")) == "No new events this week.",
		"short post containing 'no new' is not swallowed as missing")

	reader.forget()
	reader.global_unread["news"] = 2
	reader.note_command("news")
	reader.feed_terminal("News of Arda\n701 : First (Elrond)\n702 : Second (Manwe)\no HP:Fine>", true)
	reader.note_command("news next")
	reader.feed_terminal("1) intro line\nBody.\no HP:Fine>", true)
	check(int(reader.global_unread["news"]) == 1 and reader.next_unread("news") == -1,
		"numbered body line is not mistaken for a post header")
	reader.note_command("news next")
	reader.feed_terminal("Post 1st edition\nBody.\no HP:Fine>", true)
	check(reader.next_unread("news") == -1 and int(reader.global_unread["news"]) == 0,
		"ordinal after Post is not mistaken for a post number")

	check(ReaderPane.has_box_drawing("─── ═══ ┼") and not ReaderPane.has_box_drawing("A normal prose paragraph."),
		"Unicode box-drawing characters trigger monospace detection")

	reader.note_command("help subjects")
	reader.feed_terminal("The following help topics are available:\n  ACCOUNT   ARCHERY   TRACK\n  WEATHER   BOARDS\no HP:Fine>", true)
	check(Array(reader.help_subjects) == ["account", "archery", "track", "weather", "boards"],
		"help subjects parses topic tokens: %s" % [reader.help_subjects])

	reader.note_command("help -v track")
	reader.on_viewed("Help on track", "Tracking notes.")
	check(str(reader.docs_for("global", "help")[0].get("title", "")) == "Help on track",
		"help -v strips -v and routes cleanly to help section")

	reader.note_command("rules pk")
	reader.feed_terminal("No bot fighting allowed.\no HP:Fine>", true)
	check(str(reader.docs_for("global", "help")[0].get("section", "")) == "help",
		"rules routes into help section")

	reader.note_command("map global")
	reader.feed_terminal("~~~ Misty Mountains ~~~\n### Mirkwood ###\no HP:Fine>", true)
	var map_doc: Dictionary = reader.docs_for("global", "viewed")[0]
	check(bool(map_doc.get("mono", false)) and str(map_doc.get("title", "")) == "Map: global",
		"map global routes to Viewed in monospace mode")

	reader.note_command("weather local")
	reader.feed_terminal("Clouds drift east.\no HP:Fine>", true)
	check(bool(reader.docs_for("global", "viewed")[0].get("mono", false)),
		"weather forces monospace alignment")

	reader.note_command("read leather book")
	reader.feed_terminal("Chapter I of the Kings.\no HP:Fine>", true)
	check(str(reader.docs_for("global", "viewed")[0].get("title", "")) == "Leather Book",
		"carried book read routes to Viewed when no room sign matches")

	reader.note_command("look threads")
	reader.feed_terminal("24* : Root topic (Nob)\n  25+ : Re: Root topic (Strider)\no HP:Fine>", true)
	check(str(reader.list_meta_for("room").get("mode", "")) == "threads"
		and int(reader.posts_for("room")[1].get("indent", 0)) >= 2,
		"look threads records reply indentation")
	reader.note_command("read 24")
	reader.feed_terminal("Root topic body.\no HP:Fine>", true)
	check(not bool(reader.posts_for("room")[0].get("unread", true))
		and not bool(reader.posts_for("room")[0].get("marked", true))
		and bool(reader.posts_for("room")[0].get("seen", false)),
		"reading unread room post clears both unread and marked flags")
	var docs_before_mark: int = reader.docs_for("room").size()
	reader.note_command("mark 24")
	check(bool(reader.posts_for("room")[0].get("marked", false)) and reader.docs_for("room").size() == docs_before_mark,
		"mark toggles local row flag without opening fake document")

	check(TextReaderState.is_monospace_text("+---+\n| X |\n+---+") and not TextReaderState.is_monospace_text("A normal prose paragraph."),
		"monospace auto-detection distinguishes ASCII maps from prose")

	var ground := GroundItems.new()
	ground.fixed = FixedObjects.new()
	ground.take_contents([{"line": "A large bulletin board is mounted here.", "name": "a bulletin board"}])
	reader.update_room_fixtures(ground)
	check(bool(reader.room_fixture["available"]) and reader.refresh_command_for_room() == "look board",
		"room fixture notice board prepares look board command: %s" % reader.refresh_command_for_room())
	ground.take_contents([{"line": "A brass mailbox stands here.", "name": "a mailbox"}])
	reader.update_room_fixtures(ground)
	check(bool(reader.room_fixture["available"]) and reader.refresh_command_for_room() == "check",
		"room fixture mailbox prepares check command")
	ground.take_contents([{"line": "A large sign is posted upon the wall.", "name": "a sign"}])
	reader.update_room_fixtures(ground)
	for command: String in ["search quick", "search exit"]:
		reader.note_command(command)
		check(str(reader.room_fixture["kind"]) == "sign" and not reader.awaiting_reply(),
			"a search that names no board is not read as a board's: %s" % command)
	ground.free()
	reader.free()

func check_unanswered_read() -> void:
	var reader := TextReaderState.new()
	var t: Array[float] = [1000.0]
	reader.clock = func() -> float: return t[0]
	var opened: Array = []
	reader.document_opened.connect(func(_scope: String, doc: Dictionary) -> void:
		opened.append(doc))
	reader.note_command("map")
	reader.feed_terminal("o HP:Fine>", true)
	t[0] += 1.0
	reader.feed_terminal("   ###\n\n  #\no HP:Fine>", true)
	check(opened.size() == 1 and str(opened[0]["body"]) == "   ###\n\n  #",
		"a reply after an empty prompt is kept whole: %s" % [opened])

	reader.note_command("map global")
	reader.feed_terminal("o HP:Fine>", true)
	check(reader.awaiting_reply(), "a read just asked is still waited for after an empty prompt")
	t[0] += TextReaderState.REPLY_WAIT + 1.0
	check(not reader.awaiting_reply(), "a read with no reply frees the next command in a quiet room")
	reader.note_command("map global")
	reader.feed_terminal("o HP:Fine>", true)
	t[0] += TextReaderState.REPLY_WAIT + 1.0
	reader.feed_terminal("Alder tells you 'hello'\no HP:Fine>", true)
	check(not reader.awaiting_reply() and opened.size() == 1 and reader.docs_for("global", "viewed").size() == 1,
		"a read with no reply takes no later text: %s" % [opened])

	reader.note_command("map global", true)
	reader.feed_terminal("Are you sure you want to leave retirement? [yes/no]\n", true)
	check(reader.awaiting_reply() and opened.size() == 1, "a window's read does not take a lone line that is no prompt as its reply: %s" % [opened])
	reader.feed_terminal("  ##\no HP:Fine>", true)
	check(opened.size() == 2 and str(opened[1]["body"]) == "  ##", "and takes the reply that follows alone: %s" % [opened])
	opened.pop_back()
	reader.forget()

	var readers := SessionReaders.new()
	readers.text_reader = reader
	for reason: String in [SessionReaders.LINK_DOWN, SessionReaders.LEFT_GAME]:
		reader.note_command("map")
		readers.forget(reason)
		check(not reader.awaiting_reply(), "%s ends a read at once" % reason)
		reader.feed_terminal("Alder tells you 'hello'\no HP:Fine>", true)
		check(opened.size() == 1 and reader.docs_for("global", "viewed").is_empty(), "nothing is stored after %s" % reason)
	reader.free()

func check_comms_feed() -> void:
	var comms := CommsFeed.new(ReactionRules.shipped())
	var t: Array[float] = [1734115200.0]
	comms.clock = func() -> float: return t[0]
	comms.on_speech({
		"tag": "tell",
		"category": "communication",
		"text": "*Elrond* tells you 'Meet at the bridge.'",
		"children": [{"tag": "player", "text": "*Elrond*"}],
	})
	comms.on_speech({
		"tag": "say",
		"category": "communication",
		"text": "*an Orc* says 'Fresh meat!'",
		"children": [{"tag": "enemy", "text": "*an Orc*"}],
	})
	comms.on_speech({
		"tag": "emote",
		"category": "communication",
		"text": "Barliman nods solemnly.",
		"children": [{"tag": "character", "text": "Barliman"}],
	})
	comms.on_group_tell({"speaker": "Gandalf", "text": "Move east now"})
	comms.on_watch_line("watch", {"text": "A wolf howls nearby."})
	check(comms.total_unread() == 5 and int(comms.unread_by_channel.get("tell", 0)) == 1
		and int(comms.unread_by_channel.get("group", 0)) == 1,
		"CommsFeed counts unread per channel while drawer closed: %s" % [comms.unread_by_channel])
	check(bool(comms.messages_for("room", true, "Orc")[0]["enemy"]),
		"CommsFeed flags nested <enemy> tags in room speech")
	check(comms.messages_for("room", false).size() == 1 and comms.messages_for("room", true).size() == 2,
		"CommsFeed emote filter hides emotes when off")
	check(CommsFeed.reply_command("tell", "Elrond", "on my way") == "tell Elrond on my way"
		and CommsFeed.reply_command("group", "", "ready") == "tell group ready",
		"CommsFeed formats channel-specific quick replies")
	comms.set_drawer_open(true)
	check(comms.total_unread() == 0 and comms.unread_by_channel.is_empty(),
		"CommsFeed clears unread counts when drawer opens")
	comms.set_drawer_open(false)
	comms.on_speech({
		"tag": "tell",
		"category": "communication",
		"text": "Thorin tells the group 'works'",
		"children": [{"tag": "player", "text": "Thorin"}],
	})
	comms.on_group_tell({"speaker": "Thorin", "text": "works"})
	comms.on_speech({
		"tag": "tell",
		"category": "communication",
		"text": "You tell the group 'ready now'",
	})
	comms.on_group_tell({"speaker": "you", "text": "ready now"})
	var group_rows: Array[Dictionary] = comms.messages_for("group")
	var tell_rows: Array[Dictionary] = comms.messages_for("tell")
	check(group_rows.size() == 3 and tell_rows.size() == 1,
		"group tells in <tell> markup land once in group tab and never in tells: group=%d tell=%d" % [group_rows.size(), tell_rows.size()])
	check(str(group_rows[1]["speaker"]) == "Thorin" and str(group_rows[2]["speaker"]).is_empty()
		and bool(group_rows[2]["self"]),
		"incoming group tell names speaker and outgoing self group tell has empty speaker")
	check(int(comms.unread_by_channel.get("group", 0)) == 1 and int(comms.unread_by_channel.get("tell", 0)) == 0,
		"incoming group tell increments group unread while own group tell does not: %s" % [comms.unread_by_channel])
	check(CommsFeed.group_tell_command_text("tell group hello all") == "hello all"
		and CommsFeed.group_tell_command_text("gtell watch west") == "watch west"
		and CommsFeed.group_tell_command_text("tg omw") == "omw"
		and CommsFeed.group_tell_command_text("tell groupie hi").is_empty()
		and CommsFeed.group_tell_command_text("tell thorin hi").is_empty(),
		"group_tell_command_text extracts outgoing group tell bodies cleanly")
	comms.on_speech({"tag": "tell", "category": "communication", "text": "You tell Elrond 'On my way.'"})
	comms.on_channel_text({"channel": "tells", "talker": "you", "destination": "Beren", "text": "Wait at the gate."})
	comms.on_speech({"tag": "tell", "category": "communication", "text": "You tell Beren 'Coming.'"})
	var with_elrond: Array[Dictionary] = comms.messages_for("all", true, "Elrond")
	var plains: PackedStringArray = []
	for row: Dictionary in with_elrond:
		plains.append(str(row["plain"]))
	check(plains.size() == 2 and plains[0].contains("Meet at the bridge") and plains[1].begins_with("You tell Elrond"),
		"a speaker filter keeps that speaker's lines and the player's own lines to them: %s" % [plains])
	check(comms.messages_for("tell", true, "beren").size() == 2,
		"the player's lines to a speaker are matched by GMCP destination and by the echoed tell")
	check(CommsFeed.addressee_of("You tell the group 'go'").is_empty() and CommsFeed.addressee_of("You ask Gimli 'why?'") == "Gimli",
		"addressee_of reads the named player of an own tell or ask, never the group")
	check(CommsDrawer.SWITCH_ITEMS.map(func(item: Array) -> String: return str(item[1])) == ["listen tales", "listen songs", "ignore"],
		"the channel switches send MUME's own listen and ignore commands")
	check(comms.all_shown() and comms.messages_shown().size() == comms.messages_for("all").size(),
		"every channel is shown at first")
	check(comms.show_command("only tales").is_empty() and comms.shown == PackedStringArray(["narrate"])
		and comms.show_command("group").is_empty() and comms.show_command("tells").is_empty()
		and comms.shown == PackedStringArray(["tell", "group", "narrate"])
		and comms.show_command("tales").is_empty() and comms.shown == PackedStringArray(["tell", "group"]),
		"only CHANNEL shows one channel and CHANNEL adds another, in the chips' order: %s" % [comms.shown])
	var mixed: Array[Dictionary] = comms.messages_shown()
	var mixed_ok: bool = not mixed.is_empty()
	for row: Dictionary in mixed:
		mixed_ok = mixed_ok and str(row["channel"]) in ["tell", "group"]
	check(mixed_ok and mixed.size() == comms.messages_for("tell").size() + comms.messages_for("group").size(),
		"several chips on show their channels' lines together and no others")
	check(comms.messages_shown(true, "Elrond").size() == 2,
		"the speaker filter narrows within the chips shown")
	check(comms.show_command("tell").is_empty() and comms.shown == PackedStringArray(["group"])
		and comms.messages_for("tell").size() == 4,
		"a chip turned off hides its lines without losing them")
	check(not comms.show_command("bogus").is_empty() and not comms.show_command("").is_empty()
		and comms.shown == PackedStringArray(["group"]), "a word that names no channel changes nothing and says why")
	check(comms.reply_channel("") == "group", "one chip shown is where a quick reply goes")
	comms.show_command("all")
	check(comms.reply_channel("") == "all" and comms.reply_channel("Elrond") == "tell",
		"with several chips a reply is a say, or a tell back to a narrowed teller")
	comms.restore_shown({"comms_channels": ["songs", "pray", "nonsense", "-system"]})
	check(comms.shown == PackedStringArray(["song", "pray"]) and comms.shown_settings() == {"comms_channels": ["song", "pray", "-system"]},
		"the chips a profile kept come back, unknown names dropped")
	comms.forget()
	check(comms.shown == PackedStringArray(["song", "pray"]), "a session reset keeps the chips")
	comms.restore_shown({})
	check(comms.all_shown(), "a profile with no chips kept shows every channel")
	comms.free()

func check_system_channel() -> void:
	var comms := CommsFeed.new(ReactionRules.shipped())
	var button := Button.new()
	var badge := SystemButtons.BadgeOverlay.new()
	button.add_child(badge)
	comms.unread_changed.connect(func(total: int, _by_channel: Dictionary) -> void:
		SystemButtons.badge_on(button, total, comms.system_unread()))
	check(not badge.shows(), "with nothing new the button has no dot")
	comms.on_system("Overlay [saved].")
	check(badge.shows() and badge.ink_token() == &"text_dim" and comms.total_unread() == 0,
		"a client message alone gives the grey dot")
	comms.on_speech({"tag": "tell", "text": "Elrond tells you 'Wait!'"})
	comms.on_system("Position unknown.")
	check(badge.ink_token() == &"partial", "a tell beside client messages gives the dot of a new message")
	comms.forget()
	check(badge.shows() and badge.ink_token() == &"text_dim" and comms.messages_for("system").size() == 2,
		"leaving the game forgets what was said and keeps the client's messages")
	comms.set_drawer_open(true)
	check(not badge.shows(), "opening the window clears the grey dot too")
	comms.set_drawer_open(false)
	comms.on_speech({"tag": "say", "text": "Beren says 'Hello'"})
	comms.on_system("Overlay saved.")
	var plains: PackedStringArray = []
	for row: Dictionary in comms.messages_shown():
		plains.append(str(row["plain"]))
	check(plains == PackedStringArray(["Overlay [saved].", "Position unknown.", "Beren says 'Hello'", "Overlay saved."]),
		"client messages and speech stand in the order they came: %s" % [plains])
	for index: int in range(TextFeed.DEFAULT_LIMIT + 5):
		comms.on_system("Told %d." % index)
	check(comms.messages_for("room").size() == 1, "many client messages push no speech out")
	comms.set_drawer_open(true)
	comms.set_drawer_open(false)
	comms.restore_shown({"comms_channels": ["tell"]})
	check(comms.is_shown("system") and comms.reply_channel("") == "tell",
		"a set kept before the System channel shows it, and a reply beside it still goes to the tells")
	comms.on_system("Before.")
	check(badge.shows(), "a client message before the switch gives the dot")
	comms.show_command("system")
	check(not badge.shows(), "switching System off takes the dot away")
	comms.on_system("Unseen.")
	check(not badge.shows(), "with System switched off a client message gives no dot")
	comms.restore_shown(comms.shown_settings())
	check(comms.shown == PackedStringArray(["tell"]), "System switched off stays off")
	var kept: Dictionary = comms.shown_settings()
	comms.set_shown(CommsFeed.SHOWN_CHANNELS)
	comms.on_system("Before the character's own set.")
	comms.restore_shown(kept)
	check(not badge.shows(), "a set restored with System off takes the dot away too")
	button.free()
	comms.free()

func check_comms_copies() -> void:
	var comms := CommsFeed.new(ReactionRules.shipped())
	var now: Array[float] = [1734115200.0]
	comms.clock = func() -> float: return now[0]
	var spoken: Array[Array] = [
		["tell", "tells", "tell", "Fredegar", "Fredegar tells you 'don't go'"],
		["say", "says", "room", "an Orc", "an Orc says 'Fresh meat!'"],
		["narrate", "tales", "narrate", "Gandalf", "Gandalf narrates 'hail'"],
		["song", "songs", "song", "Bilbo", "Bilbo sings 'the road goes on'"],
		["yell", "yells", "yell", "Sam", "Sam yells 'help'"],
		["pray", "prayers", "pray", "Beren", "Beren prays 'mercy'"],
		["tell", "whispers", "tell", "Olly", "Olly whispers to you 'this way'"],
		["say", "says", "room", "Sam's gardener", "Sam's gardener says 'it's 'quoted''"],
		["emote", "emotes", "room", "Barliman", "Barliman nods solemnly."],
		["social", "socials", "room", "Barliman", "Barliman smiles at you."],
	]
	for channel_first: bool in [false, true]:
		for row: Array in spoken:
			now[0] += 10.0
			var before: int = comms.feed.count()
			var markup: Dictionary = {"tag": row[0], "category": "communication", "text": row[4],
				"children": [{"tag": "character", "text": row[3]}]}
			var channel: Dictionary = {"channel": row[1], "talker": row[3], "text": "\u001b[32m" + str(row[4]) + "\u001b[0m"}
			if channel_first:
				comms.on_channel_text(channel)
				comms.on_speech(markup)
			else:
				comms.on_speech(markup)
				comms.on_channel_text(channel)
			var entry: Dictionary = comms.feed.entries[-1]
			check(comms.feed.count() == before + 1 and str(entry["channel"]) == row[2] and str(entry["plain"]) == row[4]
				and bool(entry["emote"]) == (row[0] in ["emote", "social"]),
				"%s heard as markup and on its channel is one line of %s (channel first: %s): %s" % [row[0], row[2], channel_first, entry])
	now[0] += 10.0
	var start: int = comms.feed.count()
	var again: Dictionary = {"tag": "say", "category": "communication", "text": "Sam says 'hi'", "children": [{"tag": "character", "text": "Sam"}]}
	var again_channel: Dictionary = {"channel": "says", "talker": "Sam", "text": "Sam says 'hi'"}
	comms.on_speech(again)
	comms.on_speech(again)
	comms.on_channel_text(again_channel)
	comms.on_channel_text(again_channel)
	check(comms.feed.count() == start + 2, "the same words said twice are two lines, each heard twice")
	comms.on_channel_text({"channel": "says", "talker": "Pippin", "text": "Pippin says 'hi'"})
	check(comms.feed.count() == start + 3, "the same words from another speaker are another line")
	for said: String in ["Coming.", "it's 'quoted' so", "you coming?", "don\u2019t \u2013 wait"]:
		for channel_first: bool in [false, true]:
			for whole: bool in [false, true]:
				now[0] += 10.0
				var before: int = comms.feed.count()
				var markup: Dictionary = {"tag": "tell", "category": "communication", "text": AnsiText.folded("You tell Beren '%s'" % said)}
				var channel: Dictionary = {"channel": "tells", "talker": "you", "destination": "Beren",
					"text": "You tell Beren '%s'" % said if whole else said}
				if channel_first:
					comms.on_channel_text(channel)
					comms.on_speech(markup)
				else:
					comms.on_speech(markup)
					comms.on_channel_text(channel)
				check(comms.feed.count() == before + 1, "the player's own tell <%s> is one line (channel first: %s, whole: %s): %s"
					% [said, channel_first, whole, comms.feed.entries[-1]])
	now[0] += 10.0
	var wrapped: int = comms.feed.count()
	comms.on_speech({"tag": "tell", "category": "communication", "text": "Olly tells you 'a long way\r\n   to go'", "children": [{"tag": "character", "text": "Olly"}]})
	comms.on_channel_text({"channel": "tells", "talker": "Olly", "text": "Olly tells you 'a long way to go'"})
	check(comms.feed.count() == wrapped + 1, "a line MUME wrapped and its channel copy are one line")
	now[0] += 10.0
	var group_start: int = comms.feed.count()
	comms.on_group_tell_sent("it's ready")
	comms.on_group_tell({"speaker": "you", "text": "it's ready"})
	comms.on_speech({"tag": "tell", "category": "communication", "text": "You tell the group 'it's ready'"})
	check(comms.feed.count() == group_start + 1, "the player's own group tell is one line from its echo, its package and its markup")
	now[0] += 10.0
	comms.on_group_tell_sent("help")
	comms.on_speech({"tag": "yell", "category": "communication", "text": "You yell 'help'"})
	comms.on_channel_text({"channel": "yells", "talker": "you", "text": "help"})
	check(comms.feed.count() == group_start + 3 and str(comms.feed.entries[-1]["channel"]) == "yell",
		"a yell with the words of a group tell just sent is its own line: %s" % comms.feed.entries[-1])
	now[0] += 10.0
	comms.on_group_tell_sent("ready")
	comms.on_channel_text({"channel": "says", "talker": "you", "text": "ready"})
	comms.on_speech({"tag": "say", "category": "communication", "text": "You say 'ready'"})
	comms.on_channel_text({"channel": "tells", "talker": "you", "destination": "group", "text": "ready"})
	comms.on_speech({"tag": "tell", "category": "communication", "text": "You tell the group 'ready'"})
	comms.on_group_tell({"speaker": "you", "text": "ready"})
	check(comms.feed.count() == group_start + 5, "the same words said and told to the group are one line each")
	comms.on_channel_text({"channel": "questions", "talker": "Olly", "text": "Olly asks you 'where?'"})
	check(str(comms.feed.entries[-1]["channel"]) == "tell", "a question goes with the tells")
	group_start = comms.feed.count() - 1
	comms.on_watch_line("Olly", {"text": "Olly says 'hm'"})
	comms.on_speech({"tag": "say", "category": "communication", "text": "Olly says 'hm'", "children": [{"tag": "character", "text": "Olly"}]})
	check(comms.feed.count() == group_start + 3, "a watched line and the same line in the room are two lines")
	comms.free()

func group_tell_markup(speaker: String, words: String) -> Dictionary:
	var named: String = "\u001b[32;1m%s" % speaker
	return {"tag": "tell", "category": "communication",
		"text": "%s\u001b[0;32m tells the group '%s'\u001b[0m" % [named, words],
		"children": [{"tag": "character", "category": "entity", "text": named + "\u001b[0;32m",
			"children": [{"tag": "player", "category": "entity", "text": named}]}]}

func check_group_tell_evening() -> void:
	var comms := CommsFeed.new(ReactionRules.shipped())
	var t: Array[float] = [1734115200.0]
	comms.clock = func() -> float: return t[0]
	var link := OfflineLink.new()
	link.package_received.connect(func(package: String, payload: Variant) -> void:
		if package == Protocol.MMAPPER_COMM_GROUP:
			comms.on_group_tell(TypedRead.dict_of(payload)))
	link.channel_text.connect(comms.on_channel_text)
	var coloured: String = "\u001b[32;1mThorin\u001b[0;32m"
	comms.on_group_tell_sent(CommsFeed.group_tell_command_text("tell group test"))
	t[0] += 7.5
	var heard: PackedStringArray = ["works", "wolves go east", "east", "east"]
	for words: String in heard:
		comms.on_speech(group_tell_markup("Thorin", words))
		link.feed([ProtocolFrames.comm_group(coloured, words)])
		t[0] += 0.4
	var rows: Array[Dictionary] = comms.messages_for("group")
	var plains: PackedStringArray = []
	for row: Dictionary in rows:
		plains.append(str(row["plain"]))
	check(plains == PackedStringArray(["You tell the group 'test'", "Thorin tells the group 'works'", "Thorin tells the group 'wolves go east'",
			"Thorin tells the group 'east'", "Thorin tells the group 'east'"]),
		"every group tell stands once in Communications, a short one after a longer one that holds its words and a repeated one too: %s" % [plains])
	check(comms.messages_for("tell").is_empty() and str(rows.back()["speaker"]) == "Thorin" and comms.last_tell_speaker.is_empty(),
		"MUME's coloured, nested markup of a group tell names the speaker and never lands in Tells")
	comms.on_speech({"tag": "tell", "category": "communication", "text": "Thorin tells you 'Balin tells the group 'east''",
		"children": [{"tag": "player", "text": "Thorin"}]})
	check(comms.messages_for("tell").size() == 1 and comms.messages_for("group").size() == rows.size(), "a private tell that quotes a group tell stays in Tells")
	comms.on_group_tell_sent("ready")
	comms.on_speech({"tag": "tell", "category": "communication", "text": "You tell the group 'ready'"})
	link.feed([ProtocolFrames.comm_group("you", "ready")])
	check(comms.messages_for("group").size() == rows.size() + 1, "an own group tell MUME does echo still stands once")
	link.feed([[Protocol.COMM_CHANNEL_TEXT, {"channel": "tells", "talker": coloured, "text": "%s tells the group 'don't wait'\u001b[0m" % coloured}]])
	comms.on_speech(group_tell_markup("Thorin", "don't wait"))
	check(comms.messages_for("group").size() == rows.size() + 2, "the channel's whole line and the markup after it are one group tell")
	link.free()
	comms.free()

func check_skill_intel() -> void:
	var intel := SkillIntelState.new()
	var room_updates: Array = []
	var hunt_updates: Array = []
	var locate_updates: Array = []
	var scout_updates: Array = []
	intel.track_room_updated.connect(func(tracks: Array[Dictionary], raw: PackedStringArray) -> void:
		room_updates.append([tracks, raw]))
	intel.hunting_changed.connect(func(active: bool, info: Dictionary) -> void:
		hunt_updates.append([active, info]))
	intel.locate_updated.connect(func(rows: Array[Dictionary], disc: String) -> void:
		locate_updates.append([rows, disc]))
	intel.scout_updated.connect(func(dir: String, lines: PackedStringArray) -> void:
		scout_updates.append([dir, lines]))

	intel.note_command("track")
	intel.feed_terminal("You smell some tracks of an Orc leading east (fresh).\nTracks of a wild boar leading west.\no HP:Fine>", true)
	check(room_updates.size() == 1 and (room_updates[0][0] as Array).size() == 2
		and bool((room_updates[0][0] as Array)[0]["smell"])
		and str((room_updates[0][0] as Array)[0]["keyword"]) == "orc"
		and str((room_updates[0][0] as Array)[1]["keyword"]) == "boar",
		"bare track parses first-room tracks including Troll smell")

	intel.note_command("track orc")
	intel.feed_terminal("You sense a trail leading north from here!\n", true)
	check(room_updates.size() == 1 and hunt_updates.size() == 1 and str((hunt_updates[0][1] as Dictionary)["direction"]) == "north",
		"targeted track updates hunting pill without reopening room track list")
	intel.note_command("pursue")
	intel.feed_terminal("Your quarry is right here!\n", true)
	check(bool(intel.hunting["arrived"]), "pursue notes arrival in quarry room")

	intel.note_command("cast 'locate life'")
	intel.feed_terminal("An Orcish scout - East Road\nBill Ferny is in Bree.\n", true)
	check(locate_updates.size() == 1 and (locate_updates[0][0] as Array).size() == 2
		and str((locate_updates[0][0] as Array)[0]["keyword"]) == "scout",
		"locate life extracts target name, keyword and location")

	intel.note_command("cast 'locate' ring")
	intel.feed_terminal("   +---+\n   | * |\n   +---+\n", true)
	check(not intel.locate_disc.is_empty() and locate_updates.size() == 2,
		"locate object captures ASCII vision disc")

	intel.note_command("scout n")
	intel.feed_terminal("To the north you see two riders.\n", true)
	check(scout_updates.size() == 1 and scout_updates[0][0] == "north",
		"scout captures direction output")

	intel.note_command("scout n")
	intel.feed_terminal("To the north you see two riders.\n*#>", true)
	check(scout_updates.size() == 2 and Array(scout_updates[1][1]) == ["To the north you see two riders."],
		"a scout reply ends before MUME's prompt: %s" % [scout_updates[-1][1]])

	intel.set_custom_pattern("ringwraith")
	intel.feed_terminal("You shiver as a Ringwraith passes nearby.\n", true)
	check(intel.custom_feed.count() == 1, "custom substring filter collects matching lines")

	intel.shown = func() -> bool: return true
	intel.note_command("track", true)
	check(intel.holds({"tags": ["combat.skill"], "plain": "You carefully examine the ground around you, looking for tracks..."}),
		"dialog track holds the combat.skill track-start line out of Log")
	check(not intel.holds({"tags": ["combat.skill"], "plain": "You attempt to hide yourself."})
		and not intel.holds({"tags": ["comm", "comm.tell"], "plain": "Elrond tells you 'hi'"}),
		"dialog track does not hold unrelated skill or tell lines")
	var before_no_tracks: int = room_updates.size()
	var track_link := OfflineLink.new()
	intel.listen(track_link)
	track_link.feed([[Protocol.MMAPPER_CHAR_TRACK, {"kind": "none"}]])
	check(room_updates.size() == before_no_tracks + 1 and (room_updates[-1][0] as Array).is_empty() and intel.room_tracks.is_empty(),
		"Char.Track kind none clears room tracks")
	track_link.free()
	intel.note_command("track", false)
	check(not intel.holds({"tags": ["combat.skill"], "plain": "You carefully examine the ground around you, looking for tracks..."}),
		"typed track does not hold the combat.skill line")
	intel.free()

	var reader := TextReaderState.new()
	var opened_docs: Array[Dictionary] = []
	reader.document_opened.connect(func(_scope: String, doc: Dictionary) -> void: opened_docs.append(doc))
	reader.note_command("view war", true)
	reader.feed_terminal("The War of the Ring rages across Middle-earth with long prose paragraphs describing the struggle.\no HP:Fine>", true)
	check(not opened_docs.is_empty() and not bool(opened_docs[-1].get("mono", true)),
		"view war prose is not forced into monospace")
	reader.note_command("view conquerors", true)
	reader.feed_terminal("Rank  Name    Points\n1     Hero    100\no HP:Fine>", true)
	check(bool(opened_docs[-1].get("mono", false)), "view conquerors stays monospace")
	reader.note_command("weather global", true)
	reader.feed_terminal("Arda Weather Map\no HP:Fine>", true)
	check(bool(opened_docs[-1].get("mono", false)), "weather global stays monospace")
	reader.free()
