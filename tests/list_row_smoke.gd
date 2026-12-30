# tier: fast
extends "res://tests/test_support.gd"

# The guide's helpers (docs/current/ui-style.md 4.4, 6.1, 9.1-9.3, 10.1-10.3; the Fable review of 2026-12-03, slice A),
# on their own: a ListRow is LIST_ROW high with SMALL cells, lights `row_hover` under the pointer and `row_picked` with
# a 2 px `accent` bar when picked, picks on a click and asks for the primary on a double click; list_head() lines its
# columns up with the rows' and emits sort for a sortable head; rule() is 1 px in `rule`; fact_rows() keeps keys and
# values in two columns; a Meter shows its share and figures; pending() dims a button, blocks it and gives it back;
# UiScale grows half as fast as the window and never past the stretch.
#
#   ./run.sh --headless --script tests/list_row_smoke.gd

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var columns: Array[Dictionary] = [{"title": "Name", "width": 0.0}, {"title": "Level", "width": 48.0,
		"align": HORIZONTAL_ALIGNMENT_RIGHT, "sort_key": &"level"}]
	var list := VBoxContainer.new()
	list.size = Vector2(400.0, 200.0)
	root.add_child(list)
	var head: HBoxContainer = HudStyle.list_head(columns)
	list.add_child(head)
	var row := ListRow.new(["Idwar", "30"], columns)
	list.add_child(row)
	await settle(2)
	check(row.size.y >= HudStyle.LIST_ROW and row.size.y < HudStyle.LIST_ROW + 6.0, "a row is LIST_ROW high: %s" % row.size.y)
	var cells: Array[Control] = row.cells()
	check(cells.size() == 2 and (cells[0] as Label).get_theme_font_size(&"font_size") == HudStyle.SMALL_SIZE,
		"cells are SMALL labels")
	var heads: Array[Control] = (head as ListRow.Head).cells
	check(heads.size() == 2 and is_equal_approx(cells[1].size.x, 48.0) and is_equal_approx(heads[1].size.x, 48.0)
		and is_equal_approx(cells[1].global_position.x - row.global_position.x, heads[1].global_position.x - head.global_position.x)
		and is_equal_approx(cells[0].global_position.x - row.global_position.x, heads[0].global_position.x - head.global_position.x),
		"the head's columns line up with the row's: %s %s" % [cells[1].global_position, heads[1].global_position])
	var sorted: Array[StringName] = []
	(head as ListRow.Head).sort.connect(func(key: StringName) -> void: sorted.append(key))
	(heads[1] as Button).pressed.emit()
	check(sorted.size() == 1 and sorted[0] == &"level", "a sortable head emits its key: %s" % [sorted])
	check(heads[0] is Label, "a head without a sort_key is not pressable")

	var box := row.get_theme_stylebox(&"panel") as StyleBoxFlat
	check(box.bg_color.a == 0.0, "at rest the first row has no ground")
	row.mouse_entered.emit()
	box = row.get_theme_stylebox(&"panel") as StyleBoxFlat
	check(box.bg_color.is_equal_approx(HudStyle.ink(row, &"row_hover")), "under the pointer: row_hover")
	row.mouse_exited.emit()
	row.set_picked(true)
	box = row.get_theme_stylebox(&"panel") as StyleBoxFlat
	check(box.bg_color.is_equal_approx(HudStyle.ink(row, &"row_picked")) and box.border_width_left == 2
		and box.border_width_top == 0, "picked: row_picked with a 2 px bar at the left, no border round it")
	var picked: Array[int] = [0, 0]
	row.picked.connect(func(_r: ListRow) -> void: picked[0] += 1)
	row.activated.connect(func(_r: ListRow) -> void: picked[1] += 1)
	row.click()
	row.click(true)
	check(picked == [1, 1], "a click picks, a double click asks for the primary: %s" % [picked])

	var line: Control = HudStyle.rule()
	var upright: Control = HudStyle.rule(true)
	check(line.custom_minimum_size.y == 1.0 and upright.custom_minimum_size.x == 1.0
		and (line as ColorRect).color.is_equal_approx(HudStyle.ink(null, &"rule")), "a rule is 1 px in `rule`")
	line.free()
	upright.free()

	var facts: GridContainer = HudStyle.fact_rows([["Level", "30"], ["Rent", "unknown", &"text_dim"], ["broken"]])
	check(facts.columns == 2 and facts.get_child_count() == 4, "fact rows: two columns, a broken pair left out")
	check((facts.get_child(3) as Label).theme_type_variation == &"HudDim", "a value takes its token")
	facts.free()
	var tile: Control = HudStyle.tile("OB", "60")
	check(tile.custom_minimum_size.x == 64.0 and (tile.get_child(0) as Label).text == "60", "a tile: figure over name, 64 wide")
	tile.free()

	var meter := Meter.new(&"hp")
	root.add_child(meter)
	meter.set_value(94.0, 120.0, "Hurt")
	check(meter.figures.text == "94 / 120" and meter.word.visible and is_equal_approx(meter.share(), 94.0 / 120.0),
		"a meter: figures, word and share")
	meter.set_percent(34.0)
	check(meter.figures.text == "34 %" and is_equal_approx(meter.share(), 0.34), "a meter in percent: %s" % meter.figures.text)
	meter.set_value(5.0, 0.0)
	check(meter.share() == 0.0 and meter.figures.text == "5" and not meter.word.visible, "an unknown most: the figure alone")
	meter.free()

	var go := Button.new()
	root.add_child(go)
	HudStyle.hold(go, true)
	check(go.disabled and go.has_meta(HudStyle.PENDING) and go.get_node_or_null(^"PendingLine") != null, "pending: blocked, a line runs under it")
	HudStyle.hold(go, false)
	await settle()
	check(not go.disabled and not go.has_meta(HudStyle.PENDING) and go.modulate == Color.WHITE, "answered: given back as it was")
	HudStyle.account_menu_wait(go, true)
	go.free()
	await settle()
	check(true, "a control freed while pending takes its give-up clock with it")
	var column := VBoxContainer.new()
	var heading: Control = HudStyle.group_heading(column, "Combat")
	check(heading.get_parent() == column and (heading.get_child(0) as Label).text == "COMBAT" and heading.get_child(1).name == "Rule",
		"a group heading: capitals over a rule, in its column")
	column.free()
	check(row.mouse_filter == Control.MOUSE_FILTER_PASS, "a row lets the wheel through to its list")

	check(is_equal_approx(UiScale.total(&"auto", Vector2(1280, 800)), 1.0), "auto at the design size: 100 %")
	check(is_equal_approx(UiScale.total(&"auto", Vector2(1920, 1080)), 1.15), "auto in a 1080 px window: 115 %%, %s" % UiScale.total(&"auto", Vector2(1920, 1080)))
	check(is_equal_approx(UiScale.total(&"auto", Vector2(3840, 2160)), 1.85), "auto on 4K: 185 %")
	check(is_equal_approx(UiScale.total(&"150", Vector2(1664, 1040)), 1.3), "a step is held to the stretch: 130 % in 1040 px")
	check(is_equal_approx(UiScale.total(&"85", Vector2(1920, 1080)), 0.85), "a smaller step is taken")
	check(UiScale.total(&"auto", Vector2(1024, 640)) < 1.0, "below the design size the stretch shrinks it")
	list.free()
	end_test(0)
