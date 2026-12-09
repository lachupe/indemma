class_name ShippedFonts
extends RefCounted

const SYMBOLS_BOOK: String = "res://assets/ui/fonts/DejaVuSansMono.ttf"
const SYMBOLS_BOLD: String = "res://assets/ui/fonts/DejaVuSansMono-Bold.ttf"
const FILES: Array[String] = [SYMBOLS_BOOK, SYMBOLS_BOLD, "res://assets/fonts/CormorantGaramond-Italic.ttf",
	"res://assets/fonts/CinzelDecorative-Regular.ttf"]

static var _held: Array[Font] = []

static func seal() -> void:
	if not _held.is_empty():
		return
	var book: FontFile = load(SYMBOLS_BOOK)
	var bold: FontFile = load(SYMBOLS_BOLD)
	_close(book, null)
	_close(bold, book)
	_held.append_array([book, bold])
	for path: String in FILES:
		var font: Font = load(path)
		if font != book and font != bold:
			_close(font, book)
			_held.append(font)
	var engine_font: Font = ThemeDB.fallback_font
	_close(engine_font, book)
	_held.append(engine_font)
	var theme: Theme = ThemeDB.get_project_theme()
	if theme != null and theme.has_default_font():
		_close(theme.default_font, book)
		_held.append(theme.default_font)

static func fonts() -> Array[Font]:
	seal()
	return _held.duplicate()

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

static func _close(font: Font, carrier: Font) -> void:
	if font is FontVariation:
		var base: Font = (font as FontVariation).base_font
		_close(base if base != null else ThemeDB.fallback_font, carrier)
	if font is FontFile:
		(font as FontFile).allow_system_fallback = false
	var kept: Array[Font] = []
	for fallback: Font in font.fallbacks:
		if not fallback is SystemFont:
			kept.append(fallback)
	if carrier != null and carrier != font and not carrier in kept:
		kept.append(carrier)
	font.fallbacks = kept
