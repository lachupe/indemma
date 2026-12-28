#include "native_bands.h"

#include <gdextension_interface.h>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>

#if defined(__linux__) || defined(_WIN32)
#include "graphics_heap.h"
using godot::heap_driver::GraphicsHeap;
#endif

using namespace godot;

static void initialize_band_body(ModuleInitializationLevel level) {
	if (level != MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}
	GDREGISTER_CLASS(NativeBands);
#if defined(__linux__) || defined(_WIN32)
	GDREGISTER_CLASS(GraphicsHeap);
#endif
}

static void uninitialize_band_body(ModuleInitializationLevel level) {
}

extern "C" {
GDExtensionBool GDE_EXPORT band_body_init(GDExtensionInterfaceGetProcAddress get_proc_address, const GDExtensionClassLibraryPtr library,
		GDExtensionInitialization *initialization) {
	GDExtensionBinding::InitObject init(get_proc_address, library, initialization);
	init.register_initializer(initialize_band_body);
	init.register_terminator(uninitialize_band_body);
	init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init.init();
}
}
