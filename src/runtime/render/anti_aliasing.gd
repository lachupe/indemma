class_name AntiAliasing
extends RefCounted

const ARGUMENT: String = "--anti-aliasing="
const NAMES: Dictionary[String, String] = {"off": "Off", "fxaa": "FXAA", "smaa": "SMAA"}
const MODES: Dictionary[String, int] = {"off": Viewport.SCREEN_SPACE_AA_DISABLED, "fxaa": Viewport.SCREEN_SPACE_AA_FXAA,
	"smaa": Viewport.SCREEN_SPACE_AA_SMAA}
const AUTO: Dictionary[String, String] = {"forward_plus": "smaa", "mobile": "fxaa"}

static func offered(method: String) -> bool:
	return AUTO.has(method)

static func drawn(choice: String, method: String) -> String:
	if not offered(method):
		return "off"
	return choice if MODES.has(choice) else AUTO[method]

static func lay(target: Viewport, choice: String, method: String = RenderPath.method()) -> void:
	if target == null:
		return
	target.screen_space_aa = MODES[drawn(choice, method)] as Viewport.ScreenSpaceAA
	target.use_debanding = offered(method)

static func shown(target: Viewport) -> String:
	return str(MODES.find_key(int(target.screen_space_aa)))

static func flagged(arguments: PackedStringArray) -> String:
	for argument: String in arguments:
		if argument.begins_with(ARGUMENT):
			var word: String = argument.trim_prefix(ARGUMENT)
			if word in GraphicsSettings.ANTI_ALIASING_CHOICES:
				return word
	return ""

static func for_run(arguments: PackedStringArray, cfg: String = GraphicsSettings.CFG) -> String:
	var word: String = flagged(arguments)
	if not word.is_empty():
		return word
	return GraphicsSettings.live_anti_aliasing() if cfg == GraphicsSettings.CFG else GraphicsSettings.anti_aliasing_in(cfg)
