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

static var _held: Dictionary[int, bool] = {}
static var _held_lock: Mutex = Mutex.new()

static func live_kit() -> String:
	var word: String = kit_word(ProjectSettings.get_setting(KIT_SETTING, ""))
	return word if not word.is_empty() else KIT_DEFAULT

static func light() -> bool:
	var thread: int = OS.get_thread_caller_id()
	_held_lock.lock()
	var held: Variant = _held.get(thread)
	_held_lock.unlock()
	if held is bool:
		return held
	return live_kit() == "light"

static func with_kit(kit_light: bool, call: Callable) -> Variant:
	var thread: int = OS.get_thread_caller_id()
	_held_lock.lock()
	var before: Variant = _held.get(thread)
	_held[thread] = kit_light
	_held_lock.unlock()
	var result: Variant = call.call()
	_held_lock.lock()
	if before == null:
		_held.erase(thread)
	else:
		_held[thread] = before
	_held_lock.unlock()
	return result
