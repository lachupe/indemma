class_name FilesIncludesPopup
extends PopupPanel

signal path_requested(path: String)
signal reload_requested

var list_box := VBoxContainer.new()
var empty_label := HudStyle.text("No config files loaded.", HudStyle.SMALL_SIZE, &"text_dim")
var reload_button := Button.new()
var close_button := Button.new()

func _init() -> void:
	name = "FilesIncludesPopup"
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var card := PanelContainer.new()
	HudStyle.window_ground(card, 10.0)
	add_child(card)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 380.0
	col.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	card.add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", HudStyle.GAP)
	var heading := HudStyle.text("Files & Includes", HudStyle.BODY_SIZE, &"title")
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(heading)
	HudStyle.close_button(close_button)
	close_button.name = "Dismiss"
	close_button.pressed.connect(hide)
	head.add_child(close_button)
	col.add_child(head)
	col.add_child(HudStyle.text("Later files override earlier ones: built-in < core < includes < character.", HudStyle.TINY_SIZE, &"text_dim"))
	col.add_child(HudStyle.rule())
	list_box.name = "FilesList"
	list_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	col.add_child(list_box)
	col.add_child(empty_label)
	col.add_child(HudStyle.rule())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", HudStyle.GAP)
	HudStyle.window_button(reload_button, "Reload files", &"", func() -> void:
		hide()
		reload_requested.emit())
	reload_button.name = "PopupReload"
	foot.add_child(reload_button)
	col.add_child(foot)

func open_for(engine: CommandEngine, anchor: Control, label_fn: Callable) -> void:
	for child: Node in list_box.get_children():
		list_box.remove_child(child)
		child.queue_free()
	var rows: Array[Dictionary] = RuleHelpers.files_summary(engine)
	empty_label.visible = rows.is_empty()
	for info: Dictionary in rows:
		var item_col := VBoxContainer.new()
		item_col.add_theme_constant_override("separation", 2)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", HudStyle.GAP)
		var raw_name: String = str(info["name"])
		var shown: String = str(label_fn.call(raw_name)) if label_fn.is_valid() else raw_name
		var title := HudStyle.text("%s (%d rules)" % [shown, int(info["count"])], HudStyle.SMALL_SIZE, &"text")
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title)
		var path: String = str(info["path"])
		if not path.is_empty():
			var copy_btn: Button = HudStyle.window_button(null, "Copy path", &"", func() -> void:
				path_requested.emit(path))
			copy_btn.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
			top.add_child(copy_btn)
		item_col.add_child(top)
		var includes: PackedStringArray = info["includes"] as PackedStringArray
		if not includes.is_empty():
			var inc_label := HudStyle.text("  includes: %s" % ", ".join(includes), HudStyle.TINY_SIZE, &"accent")
			inc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			item_col.add_child(inc_label)
		list_box.add_child(item_col)
	reset_size()
	if anchor != null and anchor.is_inside_tree():
		var rect: Rect2 = anchor.get_global_rect()
		var wanted: Vector2 = Vector2(get_contents_minimum_size())
		var area: Rect2 = anchor.get_viewport_rect()
		var at: Vector2 = WindowPlace.flipped(Vector2(rect.position.x, rect.position.y - wanted.y - 4.0), wanted, area)
		if not is_embedded():
			at = anchor.get_viewport().get_screen_transform() * at
		popup(Rect2i(Vector2i(at), Vector2i(wanted)))
	else:
		var fallback := Vector2i(get_contents_minimum_size())
		popup(Rect2i(Vector2i(24, 24), fallback))
