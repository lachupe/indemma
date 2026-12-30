class_name AntiAliasing
extends RefCounted

const ARGUMENT: String = "--anti-aliasing="
const MSAA: String = "msaa"
const NAMES: Dictionary[String, String] = {"off": "Off", "fxaa": "FXAA", "smaa": "SMAA", MSAA: "MSAA 4x"}
const MODES: Dictionary[String, int] = {"off": Viewport.SCREEN_SPACE_AA_DISABLED, "fxaa": Viewport.SCREEN_SPACE_AA_FXAA,
	"smaa": Viewport.SCREEN_SPACE_AA_SMAA}
const AUTO: Dictionary[String, String] = {"forward_plus": "smaa", "mobile": "fxaa"}

static func offered(method: String) -> bool:
	return AUTO.has(method)

static func drawn(choice: String, method: String) -> String:
	if not offered(method):
		return "off"
	return choice if NAMES.has(choice) else AUTO[method]

static func lay(target: Viewport, choice: String, method: String = RenderPath.method()) -> void:
	if target == null:
		return
	var word: String = drawn(choice, method)
	target.screen_space_aa = MODES.get(word, Viewport.SCREEN_SPACE_AA_DISABLED) as Viewport.ScreenSpaceAA
	target.msaa_3d = Viewport.MSAA_4X if word == MSAA else Viewport.MSAA_DISABLED
	target.use_debanding = offered(method)

static func shown(target: Viewport) -> String:
	return MSAA if target.msaa_3d != Viewport.MSAA_DISABLED else str(MODES.find_key(int(target.screen_space_aa)))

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
