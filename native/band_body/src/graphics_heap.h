#pragma once

#include "heap_abi.h"

#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_int64_array.hpp>

#include <cstring>
#include <iterator>
#include <vector>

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

namespace godot::heap_driver {

inline PFN_vkGetInstanceProcAddr loader() {
#if defined(_WIN32)
	const auto module = GetModuleHandleW(L"vulkan-1.dll");
	return module ? reinterpret_cast<PFN_vkGetInstanceProcAddr>(GetProcAddress(module, "vkGetInstanceProcAddr")) : nullptr;
#else
	void *module = dlopen("libvulkan.so.1", RTLD_NOW | RTLD_NOLOAD);
	if (!module) {
		return nullptr;
	}
	const auto address = reinterpret_cast<PFN_vkGetInstanceProcAddr>(dlsym(module, "vkGetInstanceProcAddr"));
	dlclose(module);
	return address;
#endif
}

inline bool supports_budget(PFN_vkEnumerateDeviceExtensionProperties enumerate, VkPhysicalDevice device) {
	uint32_t count = 0;
	if (!enumerate || enumerate(device, nullptr, &count, nullptr) != VK_SUCCESS || count == 0) {
		return false;
	}
	std::vector<VkExtensionProperties> extensions(count);
	if (enumerate(device, nullptr, &count, extensions.data()) != VK_SUCCESS) {
		return false;
	}
	for (uint32_t index = 0; index < count; ++index) {
		if (std::strcmp(extensions[index].extensionName, "VK_EXT_memory_budget") == 0) {
			return true;
		}
	}
	return false;
}

class GraphicsHeap : public RefCounted {
	GDCLASS(GraphicsHeap, RefCounted)

	VkPhysicalDevice device = nullptr;
	PFN_vkGetPhysicalDeviceMemoryProperties2 read_budget = nullptr;
	uint32_t heap = 0;
	int64_t capacity = 0;

protected:
	static void _bind_methods() {
		ClassDB::bind_method(D_METHOD("configure", "instance", "physical"), &GraphicsHeap::configure);
		ClassDB::bind_method(D_METHOD("sample"), &GraphicsHeap::sample);
	}

public:
	bool configure(int64_t instance, int64_t physical) {
		capacity = 0;
		read_budget = nullptr;
		if (!instance || !physical) {
			return false;
		}
		const auto resolve = loader();
		if (!resolve) {
			return false;
		}
		const auto context = reinterpret_cast<VkInstance>(instance);
		device = reinterpret_cast<VkPhysicalDevice>(physical);
		const auto properties = reinterpret_cast<PFN_vkGetPhysicalDeviceMemoryProperties>(resolve(context, "vkGetPhysicalDeviceMemoryProperties"));
		if (!properties) {
			return false;
		}
		VkPhysicalDeviceMemoryProperties memory{};
		properties(device, &memory);
		if (memory.memoryHeapCount > std::size(memory.memoryHeaps)) {
			return false;
		}
		for (uint32_t i = 0; i < memory.memoryHeapCount; ++i) {
			const auto &candidate = memory.memoryHeaps[i];
			if ((candidate.flags & VK_MEMORY_HEAP_DEVICE_LOCAL_BIT) && candidate.size > uint64_t(capacity) && candidate.size <= INT64_MAX) {
				heap = i;
				capacity = int64_t(candidate.size);
			}
		}
		if (!capacity) {
			return false;
		}
		const auto extensions = reinterpret_cast<PFN_vkEnumerateDeviceExtensionProperties>(resolve(context, "vkEnumerateDeviceExtensionProperties"));
		if (supports_budget(extensions, device)) {
			read_budget = reinterpret_cast<PFN_vkGetPhysicalDeviceMemoryProperties2>(resolve(context, "vkGetPhysicalDeviceMemoryProperties2"));
			if (!read_budget) {
				read_budget = reinterpret_cast<PFN_vkGetPhysicalDeviceMemoryProperties2>(resolve(context, "vkGetPhysicalDeviceMemoryProperties2KHR"));
			}
		}
		return true;
	}

	PackedInt64Array sample() const {
		PackedInt64Array result;
		if (!capacity) {
			return result;
		}
		int64_t limit = -1;
		int64_t usage = -1;
		if (read_budget) {
			VkPhysicalDeviceMemoryBudgetPropertiesEXT budget{};
			budget.sType = VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_MEMORY_BUDGET_PROPERTIES_EXT;
			VkPhysicalDeviceMemoryProperties2 memory{};
			memory.sType = VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_MEMORY_PROPERTIES_2;
			memory.pNext = &budget;
			read_budget(device, &memory);
			if (budget.heapBudget[heap] > 0 && budget.heapBudget[heap] <= uint64_t(capacity) && budget.heapUsage[heap] <= INT64_MAX) {
				limit = int64_t(budget.heapBudget[heap]);
				usage = int64_t(budget.heapUsage[heap]);
			}
		}
		result.push_back(capacity);
		result.push_back(limit);
		result.push_back(usage);
		return result;
	}
};

}
