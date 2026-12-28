#include "heap_trim.h"

#include <cstdlib>
#ifdef __GLIBC__
#include <malloc.h>
#endif

namespace godot {

bool HeapTrim::is_supported() const {
#ifdef __GLIBC__
	return true;
#else
	return false;
#endif
}

bool HeapTrim::trim() {
#ifdef __GLIBC__
	return malloc_trim(0) != 0;
#else
	return false;
#endif
}

void HeapTrim::_bind_methods() {
	ClassDB::bind_method(D_METHOD("is_supported"), &HeapTrim::is_supported);
	ClassDB::bind_method(D_METHOD("trim"), &HeapTrim::trim);
}

} // namespace godot
