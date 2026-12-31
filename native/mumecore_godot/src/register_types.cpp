#include "heap_trim.h"
#include "line_engine_node.h"
#include "mumecore_godot_node.h"
#include "window_hide.h"

#include <gdextension_interface.h>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

static void initialize_mumecore_godot(ModuleInitializationLevel level) {
	if (level != MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}
	ClassDB::register_class<MumeCoreGodot>();
	ClassDB::register_class<LineEngineNode>();
	ClassDB::register_class<HeapTrim>();
	ClassDB::register_class<WindowHide>();
}

static void uninitialize_mumecore_godot(ModuleInitializationLevel level) {
}

extern "C" {
GDExtensionBool GDE_EXPORT mumecore_godot_init(GDExtensionInterfaceGetProcAddress get_proc_address, const GDExtensionClassLibraryPtr library,
		GDExtensionInitialization *initialization) {
	GDExtensionBinding::InitObject init(get_proc_address, library, initialization);
	init.register_initializer(initialize_mumecore_godot);
	init.register_terminator(uninitialize_mumecore_godot);
	init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return init.init();
}
}
