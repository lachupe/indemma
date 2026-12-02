#include "mumecore_godot_node.h"
#include "tt_language.h"
#include "icmp_probe.h"

#include <gdextension_interface.h>
#include <godot_cpp/core/defs.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

static void initialize_mumecore_godot(ModuleInitializationLevel level) {
	if (level != MODULE_INITIALIZATION_LEVEL_SCENE) {
		return;
	}
	// godot::MumeCoreGodot, the Node; mmapper::MumeCore is the core it owns.
	ClassDB::register_class<MumeCoreGodot>();
	// The client language's reader (ADR 0214, FEAT.457): static calls, no state.
	ClassDB::register_class<TtLanguage>();
	// The link's packet loss by ICMP echo on its own thread (FEAT.466).
	ClassDB::register_class<IcmpProbe>();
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
