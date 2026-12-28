class_name NativeLoader
extends RefCounted

const BANDS: String = "res://native/band_body.gdextension"
const BANDS_ENV: String = "INDEMMA_NATIVE_LIBRARY"

## The one way a native (GDExtension) library is loaded (ARCH.6): the platform test, the environment override, the load, the class
## check, and the reason when it did not. Both twins use it (BandBodies' NativeBands, LineFates' LineEngineNode), so a
## drift between them is not possible. Nothing is printed: where a library is simply not there, the default must not warn; the
## caller keeps the reason and says it once.

## "" where `native_class` is there (loaded now or before), else why not, in a few words. `library` is the .gdextension to load;
## the environment variable `env` (if any) names another one instead (a test hook: a path that is not there is the missing
## library, tests/native_fallback_smoke.gd).
static func load_library(library: String, native_class: StringName, env: String = "") -> String:
	var named_by: String = OS.get_environment(env) if not env.is_empty() else ""
	var named: bool = not named_by.is_empty()
	if named:
		library = named_by
	if not built_here():
		return "the native library is built for Linux and Windows x86_64 and macOS only"
	if not named and ClassDB.class_exists(native_class):
		return ""
	if not FileAccess.file_exists(library):
		return "%s is missing" % library
	var status: GDExtensionManager.LoadStatus = GDExtensionManager.load_extension(library)
	if status != GDExtensionManager.LOAD_STATUS_OK and status != GDExtensionManager.LOAD_STATUS_ALREADY_LOADED:
		return "%s did not load, status %d; tools/build_native.sh builds it" % [library, status]
	if not ClassDB.class_exists(native_class):
		return "%s loaded without %s" % [library, native_class]
	return ""


static func built_here() -> bool:
	if OS.has_feature("web"):
		return false
	return OS.has_feature("macos") or ((OS.has_feature("linux") or OS.has_feature("windows")) and OS.has_feature("x86_64"))
