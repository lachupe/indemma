class_name RenderPath
extends RefCounted

## The RenderingDevice renderers' sun against Compatibility's: without Compatibility's separately encoded sun pass a
## sunlit floor came out about a quarter darker (P1's captures). Tuned off screen (2026-09-30, CHANGELOG) between
## the plains room band (2.2 matched it, 2.4 was 2 % over) and the Bree street's (2.4 matched, 2.2 was 4 % under).
## One gain cannot match every surface: the premium it stands for grows as the sun falls more aslant and as the colour
## gets lighter (about 1.7 to 3.6 by the sRGB curve), so foliage and walls turned from the sun stay a little darker.
const SUN_GAIN_RD: float = 2.3

static var _method: String = ""

## The rendering method the engine runs, asked once: "forward_plus", "mobile", or "gl_compatibility" (also on the
## OpenGL fallback and the web). Headless, where the dummy renderer draws nothing, 4.7.2 reports the project's
## method ("forward_plus", checked 2026-09-30), not "dummy" as the design expected.
static func method() -> String:
	if _method.is_empty():
		_method = RenderingServer.get_current_rendering_method()
	return _method

## Whether the renderer hands the fragment shader sRGB-encoded output (Compatibility only). False headless
## (method() is "forward_plus" there), so the tests go through the linear (Forward+) path.
static func srgb_output() -> bool:
	return method() == "gl_compatibility"

## What the sun's energy is multiplied by: 1 on Compatibility, SUN_GAIN_RD on Forward+ and Mobile (and headless).
static func sun_gain() -> float:
	return 1.0 if srgb_output() else SUN_GAIN_RD
