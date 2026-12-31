#include "window_hide.h"

#if defined(_WIN32)
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#else
#include <dlfcn.h>
#endif

namespace {

#if defined(_WIN32)

bool hide_window(int64_t, int64_t window) {
	const HWND handle = reinterpret_cast<HWND>(static_cast<intptr_t>(window));
	if (!IsWindow(handle)) {
		return false;
	}
	ShowWindow(handle, SW_HIDE);
	return !IsWindowVisible(handle);
}

#elif defined(__APPLE__)

constexpr long ACTIVATION_POLICY_ACCESSORY = 1;

template <typename Function>
Function symbol(const char *name) {
	return reinterpret_cast<Function>(dlsym(RTLD_DEFAULT, name));
}

bool hide_window(int64_t, int64_t window) {
	const auto name_of = symbol<void *(*)(const char *)>("sel_registerName");
	const auto class_of = symbol<void *(*)(const char *)>("objc_getClass");
	void *const send = dlsym(RTLD_DEFAULT, "objc_msgSend");
	if (window == 0 || name_of == nullptr || class_of == nullptr || send == nullptr) {
		return false;
	}
	void *const handle = reinterpret_cast<void *>(static_cast<intptr_t>(window));
	const auto send_object = reinterpret_cast<void (*)(void *, void *, void *)>(send);
	const auto ask = reinterpret_cast<signed char (*)(void *, void *)>(send);
	send_object(handle, name_of("orderOut:"), nullptr);
	if (ask(handle, name_of("isVisible")) != 0) {
		return false;
	}
	if (void *const application_class = class_of("NSApplication")) {
		const auto get = reinterpret_cast<void *(*)(void *, void *)>(send);
		const auto set_policy = reinterpret_cast<signed char (*)(void *, void *, long)>(send);
		if (void *const application = get(application_class, name_of("sharedApplication"))) {
			set_policy(application, name_of("setActivationPolicy:"), ACTIVATION_POLICY_ACCESSORY);
		}
	}
	return true;
}

#elif defined(__linux__)

struct WindowAttributes {
	int x, y;
	int width, height;
	int border_width;
	int depth;
	void *visual;
	unsigned long root;
	int window_class;
	int bit_gravity;
	int win_gravity;
	int backing_store;
	unsigned long backing_planes;
	unsigned long backing_pixel;
	int save_under;
	unsigned long colormap;
	int map_installed;
	int map_state;
	long all_event_masks;
	long your_event_mask;
	long do_not_propagate_mask;
	int override_redirect;
	void *screen;
};

constexpr int IS_UNMAPPED = 0;

bool hide_window(int64_t display, int64_t window) {
	if (display == 0 || window == 0) {
		return false;
	}
	void *const library = dlopen("libX11.so.6", RTLD_LAZY | RTLD_LOCAL);
	if (library == nullptr) {
		return false;
	}
	const auto default_screen = reinterpret_cast<int (*)(void *)>(dlsym(library, "XDefaultScreen"));
	const auto withdraw = reinterpret_cast<int (*)(void *, unsigned long, int)>(dlsym(library, "XWithdrawWindow"));
	const auto sync = reinterpret_cast<int (*)(void *, int)>(dlsym(library, "XSync"));
	const auto attributes_of =
			reinterpret_cast<int (*)(void *, unsigned long, WindowAttributes *)>(dlsym(library, "XGetWindowAttributes"));
	bool hidden = false;
	if (default_screen != nullptr && withdraw != nullptr && sync != nullptr && attributes_of != nullptr) {
		void *const connection = reinterpret_cast<void *>(static_cast<intptr_t>(display));
		const auto handle = static_cast<unsigned long>(window);
		WindowAttributes attributes = {};
		if (withdraw(connection, handle, default_screen(connection)) != 0) {
			sync(connection, 0);
			hidden = attributes_of(connection, handle, &attributes) != 0 && attributes.map_state == IS_UNMAPPED;
		}
	}
	dlclose(library);
	return hidden;
}

#else

bool hide_window(int64_t, int64_t) {
	return false;
}

#endif

} // namespace

namespace godot {

bool WindowHide::hide(int64_t display, int64_t window) {
	return hide_window(display, window);
}

void WindowHide::_bind_methods() {
	ClassDB::bind_method(D_METHOD("hide", "display", "window"), &WindowHide::hide);
}

} // namespace godot
