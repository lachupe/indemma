# tier: fast
extends "res://tests/test_support.gd"

const Answers = preload("res://tests/command_answer_support.gd")

var failed: bool = false

func run() -> void:
	root.size = Vector2i(1280, 720)
	await check_anatomy_and_header()
	await check_tabs_and_controls()
	await check_responsive_split_and_fold()
	if not failed:
		print("PASS: WindowShell enforces 5-region anatomy, header utilities, tabs, responsive split and zero leaks")
	end_test(1 if failed else 0)

func check_anatomy_and_header() -> void:
	var panel := PanelContainer.new()
	HudStyle.window_ground(panel, HudStyle.WINDOW_MARGIN)
	var shell := WindowShell.new()
	panel.add_child(shell)
	root.add_child(panel)
	shell.configure("People", &"workspace", true)
	await settle(2)

	var children: Array[Node] = shell.get_children()
	check(children.size() == 5
		and children[0] == shell.head_row
		and children[1] == shell.tab_bar
		and children[2] == shell.controls_row
		and children[3] == shell.body_box
		and children[4] == shell.foot_row,
		"WindowShell maintains the exact 5-region order")

	var head_children: Array[Node] = shell.head_row.get_children()
	var idx_title: int = head_children.find(shell.title_label)
	var idx_refresh: int = head_children.find(shell.refresh_button)
	var idx_reset: int = head_children.find(shell.reset_position_button)
	var idx_close: int = head_children.find(shell.close_button)
	check(idx_title >= 0 and idx_title < idx_refresh and idx_refresh < idx_reset and idx_reset < idx_close,
		"header order is title, Refresh, ResetPosition, Close: %d < %d < %d < %d" % [idx_title, idx_refresh, idx_reset, idx_close])
	check(shell.refresh_button.text == "↻" and shell.reset_position_button.text == "↺" and shell.close_button.text == "×",
		"header utility glyphs match specification")
	check(not shell.reset_position_button.visible, "reset position button is hidden until saved placement exists")
	shell.set_reset_visible(true)
	check(shell.reset_position_button.visible, "reset position button shows when saved placement exists")

	shell.set_refresh_state("Refresh online players")
	check(shell.refresh_button.get_meta(HudStyle.ROLE, &"") != &"primary"
		and shell.refresh_button.theme_type_variation != UiTheme.PRIMARY_VARIATION,
		"Refresh button never takes primary treatment")
	check(shell.refresh_button.tooltip_text == "Refresh online players", "Refresh tooltip names the operation")

	var refreshed: Array[int] = [0]
	var closed: Array[int] = [0]
	var reset_hits: Array[int] = [0]
	shell.refresh_requested.connect(func() -> void: refreshed[0] += 1)
	shell.close_requested.connect(func() -> void: closed[0] += 1)
	shell.reset_position_requested.connect(func() -> void: reset_hits[0] += 1)

	shell.refresh_button.pressed.emit()
	shell.refresh_button.pressed.emit()
	check(refreshed[0] == 1, "rapid double-click on Refresh is debounced to 1 signal: %d" % refreshed[0])

	shell.reset_refresh_debounce()
	shell.set_status("12 players")
	var enrol := func() -> void: Answers.enrol("who")
	shell.refresh_requested.connect(enrol)
	shell.refresh_button.pressed.emit()
	check(refreshed[0] == 2 and shell.refresh_button.disabled and CommandButton.awaits(shell.refresh_button), "Refresh waits with its command")
	shell.set_refresh_state("Refresh online players")
	shell.reset_refresh_debounce()
	shell.refresh_button.pressed.emit()
	check(refreshed[0] == 2 and shell.refresh_button.disabled, "and emits nothing meanwhile, whatever the window says of it: %d" % refreshed[0])
	Answers.answer(shell, CommandLine.UNCLEAR)
	check(not shell.refresh_button.disabled and shell.status_label.text == "No clear answer. MUME may have done it.", "no clear answer: free, and said in the foot: %s" % shell.status_label.text)
	shell.set_status("13 players")
	check(shell.status_label.text.begins_with("No clear answer"), "the window's own words wait behind it")
	var late: CommandPress = CommandButton.joined(shell.refresh_button).press
	Answers.end(late)
	check(shell.status_label.text == "13 players", "a late answer takes the words back: %s" % shell.status_label.text)
	shell.refresh_requested.disconnect(enrol)

	shell.reset_position_button.pressed.emit()
	shell.close_button.pressed.emit()
	check(reset_hits[0] == 1 and closed[0] == 1, "reset and close signals fire cleanly")

	shell.set_status("42 online · 4 shown")
	shell.set_footer_hint("↑↓ Select · Enter to look up")
	check(shell.status_label.text == "42 online · 4 shown" and shell.footer_hint_label.visible,
		"footer shows status left and keyboard hint right")

	panel.queue_free()
	await settle(2)

func check_tabs_and_controls() -> void:
	var panel := PanelContainer.new()
	HudStyle.window_ground(panel, HudStyle.WINDOW_MARGIN)
	var shell := WindowShell.new()
	panel.add_child(shell)
	root.add_child(panel)

	shell.set_tabs([{"id": "only", "label": "Only"}])
	check(not shell.tab_bar.visible, "single-page window hides TabBar")

	var selected: Array[String] = []
	shell.tab_selected.connect(func(id: String) -> void: selected.append(id))
	shell.set_tabs([
		{"id": "who", "label": "Who"},
		{"id": "where", "label": "Where"},
		{"id": "whois", "label": "Whois"},
	], "who")
	check(shell.tab_bar.visible and shell.tab_bar.tab_count == 3 and shell.active_tab_id() == "who",
		"multi-tab window shows TabBar with active tab selected")
	shell.tab_bar.current_tab = 1
	check(selected == ["where"] and shell.active_tab_id() == "where",
		"selecting a tab emits tab_selected with its id: %s" % [selected])

	check(not shell.controls_row.visible, "empty controls strip is hidden")
	var input := LineEdit.new()
	var opt := Button.new()
	opt.text = "Filter"
	shell.set_controls(input, [opt] as Array[Control])
	await settle(1)
	check(shell.controls_row.visible and input.size_flags_horizontal == Control.SIZE_EXPAND_FILL,
		"controls strip shows with expanding primary input left")
	check(shell.focus_primary() and input.has_focus(), "focus_primary focuses the primary input")

	panel.queue_free()
	await settle(2)

func check_responsive_split_and_fold() -> void:
	var panel := PanelContainer.new()
	HudStyle.window_ground(panel, HudStyle.WINDOW_MARGIN)
	var shell := WindowShell.new()
	panel.add_child(shell)
	root.add_child(panel)

	var master := VBoxContainer.new()
	var detail := VBoxContainer.new()
	shell.set_body_split(master, detail, 320.0)

	panel.size = Vector2(900.0, 560.0)
	shell.fit_width(900.0)
	await settle(1)
	check(shell.is_split_side_by_side() and detail.custom_minimum_size.x >= WindowShell.DETAIL_MIN_WIDTH
		and detail.custom_minimum_size.x <= WindowShell.DETAIL_MAX_WIDTH,
		"at >=720px master-detail splits side-by-side with 280-360px detail pane")

	panel.size = Vector2(600.0, 560.0)
	shell.fit_width(600.0)
	await settle(1)
	check(not shell.is_split_side_by_side() and detail.custom_minimum_size.x == 0.0,
		"below 720px master-detail folds vertically")

	var single := VBoxContainer.new()
	shell.set_body_single(single)
	await settle(1)
	check(single.get_parent() == shell.body_box and master.get_parent() == null and detail.get_parent() == null,
		"set_body_single swaps cleanly without freeing caller-owned split panes")

	master.queue_free()
	detail.queue_free()
	panel.queue_free()
	await settle(2)
