# tier: fast
extends "res://tests/test_support.gd"

const FONT_EXTENSIONS: PackedStringArray = ["ttf", "otf", "woff", "woff2", "pfb", "pfm", "fnt"]
const SCANNED: PackedStringArray = ["res://src", "res://scenes", "res://assets/ui"]
const FORBIDDEN: PackedStringArray = ["SystemFont.new(", "allow_system_fallback = true", "type=\"SystemFont\""]

var failed: bool = false

func files_under(folder: String, extensions: PackedStringArray, into: Array[String]) -> void:
	for name: String in DirAccess.get_files_at(folder):
		if name.get_extension().to_lower() in extensions:
			into.append(folder.path_join(name))
	for sub: String in DirAccess.get_directories_at(folder):
		if not sub.begins_with("."):
			files_under(folder.path_join(sub), extensions, into)

func literal_characters(path: String, into: Dictionary) -> void:
	var text: String = FileAccess.get_file_as_string(path)
	var quoted: RegEx = RegEx.create_from_string("\"(?:[^\"\\\\\\n]|\\\\.)*\"")
	for line: String in text.split("\n"):
		if line.strip_edges().begins_with("#"):
			continue
		for found: RegExMatch in quoted.search_all(line):
			for character: String in found.get_string():
				if character.unicode_at(0) > 127 and not into.has(character):
					into[character] = path

func run() -> void:
	ShippedFonts.seal()
	for font: Font in ShippedFonts.fonts():
		check(not ShippedFonts.asks_the_system(font), "a font the game draws with never asks the system for a glyph: %s" % font.resource_path)
		check(font == ShippedFonts.SYMBOLS or ShippedFonts.SYMBOLS in font.fallbacks,
			"and falls back on the shipped symbols face: %s" % font.resource_path)
	check(not ShippedFonts.asks_the_system(ThemeDB.fallback_font), "nor the engine's own face, which every Label without a font of its own uses")
	check(not ShippedFonts.asks_the_system(HudStyle.monospace()) and not ShippedFonts.asks_the_system(HudStyle.monospace(true)),
		"nor the room flow's monospace, book and bold")

	var font_files: Array[String] = []
	files_under("res://assets", FONT_EXTENSIONS, font_files)
	files_under("res://src", FONT_EXTENSIONS, font_files)
	var sealed: Array[String] = []
	for face: FontFile in ShippedFonts.FACES:
		sealed.append(face.resource_path)
	for path: String in font_files:
		check(path in sealed, "every shipped font is sealed by ShippedFonts: %s" % path)

	var sources: Array[String] = []
	for folder: String in SCANNED:
		files_under(folder, PackedStringArray(["gd", "tres", "tscn"]), sources)
	for path: String in sources:
		if path == "res://src/runtime/hud/shipped_fonts.gd":
			continue
		var text: String = FileAccess.get_file_as_string(path)
		for way: String in FORBIDDEN:
			check(not text.contains(way), "no font asks the system for glyphs (%s): %s" % [way, path])

	var characters: Dictionary = {}
	var scripts: Array[String] = []
	files_under("res://src/runtime", PackedStringArray(["gd"]), scripts)
	for path: String in scripts:
		literal_characters(path, characters)
	for code: int in range(0xA0, 0x100):
		characters[char(code)] = "MUME's Latin-1 text"
	for character: String in characters:
		check(ThemeDB.fallback_font.has_char(character.unicode_at(0)) and HudStyle.monospace().has_char(character.unicode_at(0)),
			"the shipped fonts carry U+%04X '%s' (%s)" % [character.unicode_at(0), character, characters[character]])

	if not failed:
		print("PASS: shipped fonts")
	end_test(1 if failed else 0)
