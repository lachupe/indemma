class_name ShippedFonts
extends RefCounted

const BOOK: FontFile = preload("res://assets/ui/fonts/DejaVuSansMono.ttf")
const BOLD: FontFile = preload("res://assets/ui/fonts/DejaVuSansMono-Bold.ttf")
const FACES: Array[FontFile] = [BOOK, BOLD, preload("res://assets/fonts/CormorantGaramond-Italic.ttf"),
	preload("res://assets/fonts/CinzelDecorative-Regular.ttf")]

static func seal() -> void:
	_close(ThemeDB.fallback_font)
	var theme: Theme = ThemeDB.get_project_theme()
	if theme != null and theme.has_default_font():
		_close(theme.default_font)

static func fonts() -> Array[Font]:
	var out: Array[Font] = [ThemeDB.fallback_font]
	out.append_array(FACES)
	var theme: Theme = ThemeDB.get_project_theme()
	if theme != null and theme.has_default_font():
		out.append(theme.default_font)
	return out

static func asks_the_system(font: Font) -> bool:
	if font is SystemFont:
		return true
	if font is FontFile and (font as FontFile).allow_system_fallback:
		return true
	if font is FontVariation and (font as FontVariation).base_font != null and asks_the_system((font as FontVariation).base_font):
		return true
	for fallback: Font in font.fallbacks:
		if asks_the_system(fallback):
			return true
	return false

static func _close(font: Font) -> void:
	if font is FontVariation:
		var base: Font = (font as FontVariation).base_font
		_close(base if base != null else ThemeDB.fallback_font)
	if font is FontFile and (font as FontFile).allow_system_fallback:
		(font as FontFile).allow_system_fallback = false
	var kept: Array[Font] = []
	for fallback: Font in font.fallbacks:
		if not fallback is SystemFont:
			kept.append(fallback)
	if BOOK != font and not BOOK in kept:
		kept.append(BOOK)
	if kept != font.fallbacks:
		font.fallbacks = kept
