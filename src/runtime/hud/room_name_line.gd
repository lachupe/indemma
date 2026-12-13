class_name RoomNameLine
extends RefCounted

# The room card's name line laid out by hand (InfoBar._place_name_line(); FEAT.27): the name, its symbols, the room's
# number, the copy icon, the place mark and Details, in that order, the name cut before the rest gives way. Each icon
# stands in a HudStyle.HIT slot round its picture (FIX.452). Split out of info_bar.gd for its size.

static func place(bar: InfoBar) -> void:
	var font: Font = bar.title.get_theme_font("font")
	var height: float = font.get_height(InfoBar.NAME_SIZE) + 2.0
	if not is_equal_approx(bar.name_line.custom_minimum_size.y, height):
		bar.name_line.custom_minimum_size.y = height
	var icon: float = InfoBar.DETAILS_ICON
	# Each icon stands in a HudStyle.HIT slot (its picture in the middle, FIX.452): the slots touch, so the pictures
	# keep a gap of twice the padding between them and the targets never overlap.
	var pad: Vector2 = bar.icon_pad
	var slot: float = icon + pad.x * 2.0
	bar.details_button.size = Vector2(slot, icon + pad.y * 2.0)
	bar.settings_button.size = Vector2(slot, icon + pad.y * 2.0)
	# The copy icon: its slot, or its word's width (at least a target's) where the artwork is missing.
	var copy_width: float = InfoBar.COPY_ICON + pad.x * 2.0 if bar.copy_id.icon != null else maxf(ceilf(bar.copy_id.get_theme_font("font").get_string_size(
		bar.copy_id.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, HudStyle.TINY_SIZE).x) + 1.0, HudStyle.HIT)
	# The number, at its word's width in the small type.
	var number_width: float = 0.0
	if bar.room_id_label.visible:
		number_width = ceilf(bar.room_id_label.get_theme_font("font").get_string_size(bar.room_id_label.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, HudStyle.TINY_SIZE).x) + 1.0
		bar.room_id_label.size = Vector2(number_width, height)
	var marks: float = 0.0 if bar.flags.text.is_empty() else ceilf(bar.flags.get_theme_font("font").get_string_size(bar.flags.text,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, HudStyle.SMALL_SIZE).x) + 1.0
	var gap: float = 0.0 if bar.flags.text.is_empty() else InfoBar.ID_GAP
	# The gap before the first slot, less the padding its picture already has.
	var to_slot: float = maxf(InfoBar.ID_GAP - pad.x, 0.0)
	var to_first: float = maxf(InfoBar.COPY_GAP - pad.x, 0.0)
	# What follows the name: its symbols, the number, the copy icon and the Details icon.
	var after: float = gap + marks
	if bar.room_id_label.visible:
		after += InfoBar.ID_GAP + number_width
	if bar.copy_id.visible:
		after += (to_slot if bar.room_id_label.visible else to_first) + copy_width
	if bar.place_mark.visible:
		after += slot
	after += slot * 2.0
	var natural: float = ceilf(font.get_string_size(bar.title.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, InfoBar.NAME_SIZE).x) + 1.0
	var title_width: float = clampf(natural, 0.0, maxf(bar.name_line.size.x - after, 0.0))
	bar.title.position = Vector2.ZERO
	bar.title.size = Vector2(title_width, height)
	bar.flags.visible = not bar.flags.text.is_empty()
	bar.flags.position = Vector2(title_width + gap, font.get_ascent(InfoBar.NAME_SIZE) - bar.flags.get_theme_font("font").get_ascent(HudStyle.SMALL_SIZE))
	bar.flags.size = Vector2(marks, height)
	var left: float = title_width + gap + marks
	if bar.room_id_label.visible:
		left += InfoBar.ID_GAP
		bar.room_id_label.position = Vector2(left, 0.0)
		left += number_width
	if bar.copy_id.visible:
		left += to_slot if bar.room_id_label.visible else to_first
		if bar.copy_id.icon != null:
			bar.copy_id.size = Vector2(copy_width, InfoBar.COPY_ICON + pad.y * 2.0)
			bar.copy_id.position = Vector2(left, (height - InfoBar.COPY_ICON) * 0.5 - pad.y)
		else:
			bar.copy_id.size = Vector2(copy_width, maxf(height, HudStyle.HIT))
			bar.copy_id.position = Vector2(left, (height - bar.copy_id.size.y) * 0.5)
		left += copy_width
	elif not bar.room_id_label.visible:
		left += to_first
	if bar.place_mark.visible:
		bar.place_mark.size = Vector2(icon, icon)
		bar.place_mark.position = Vector2(minf(left + pad.x, maxf(bar.name_line.size.x - slot * 2.0 - icon - pad.x, 0.0)), maxf((height - icon) * 0.5, 0.0))
		left += slot
	bar.details_button.position = Vector2(minf(left, maxf(bar.name_line.size.x - slot * 2.0, 0.0)), (height - icon) * 0.5 - pad.y)
	left = bar.details_button.position.x + slot
	bar.settings_button.position = Vector2(minf(left, maxf(bar.name_line.size.x - slot, 0.0)), (height - icon) * 0.5 - pad.y)
