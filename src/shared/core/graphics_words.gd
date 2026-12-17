class_name GraphicsWords
extends RefCounted

const PREFIX: String = "indemma/"
const DETAIL_KEY: String = "prop_detail"
const DETAILS: Array[String] = ["near", "normal", "far"]
const DETAIL_DEFAULT: String = "normal"
const KIT_KEY: String = "tree_kit"
const KIT_SETTING: String = PREFIX + KIT_KEY
const KIT_CHOICES: Array[String] = ["light", "full"]
const KIT_DEFAULT: String = "full"
const KIT_WORDS_BEFORE: Dictionary[String, String] = {"classic": "light", "2k": "full", "high": "full"}

static func detail_word(value: Variant) -> String:
	var word: String = str(value)
	return word if word in DETAILS else DETAIL_DEFAULT

static func live_detail() -> String:
	return detail_word(ProjectSettings.get_setting(PREFIX + DETAIL_KEY, DETAIL_DEFAULT))

static func kit_word(value: Variant) -> String:
	var word: String = str(KIT_WORDS_BEFORE.get(str(value), value))
	return word if word in KIT_CHOICES else ""

static func live_kit() -> String:
	var word: String = kit_word(ProjectSettings.get_setting(KIT_SETTING, ""))
	return word if not word.is_empty() else KIT_DEFAULT

static func light() -> bool:
	return live_kit() == "light"
