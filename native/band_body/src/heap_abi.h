#pragma once

#include <cstddef>
#include <cstdint>

#if __has_include(<vulkan/vulkan_core.h>)
#include <vulkan/vulkan_core.h>
#endif

namespace godot::heap_driver {

#ifndef VK_EXT_memory_budget
using VkPhysicalDevice = struct PhysicalDevice *;
using VkInstance = struct Instance *;
using PFN_vkVoidFunction = void (*)();
using PFN_vkGetInstanceProcAddr = PFN_vkVoidFunction (*)(VkInstance, const char *);

struct VkExtensionProperties {
	char extensionName[256];
	uint32_t specVersion;
};

struct VkMemoryType {
	uint32_t propertyFlags;
	uint32_t heapIndex;
};

struct VkMemoryHeap {
	uint64_t size;
	uint32_t flags;
};

struct VkPhysicalDeviceMemoryProperties {
	uint32_t memoryTypeCount;
	VkMemoryType memoryTypes[32];
	uint32_t memoryHeapCount;
	VkMemoryHeap memoryHeaps[16];
};

struct VkPhysicalDeviceMemoryProperties2 {
	uint32_t sType;
	void *pNext;
	VkPhysicalDeviceMemoryProperties memoryProperties;
};

struct VkPhysicalDeviceMemoryBudgetPropertiesEXT {
	uint32_t sType;
	void *pNext;
	uint64_t heapBudget[16];
	uint64_t heapUsage[16];
};

using PFN_vkEnumerateDeviceExtensionProperties = int32_t (*)(VkPhysicalDevice, const char *, uint32_t *, VkExtensionProperties *);
using PFN_vkGetPhysicalDeviceMemoryProperties = void (*)(VkPhysicalDevice, VkPhysicalDeviceMemoryProperties *);
using PFN_vkGetPhysicalDeviceMemoryProperties2 = void (*)(VkPhysicalDevice, VkPhysicalDeviceMemoryProperties2 *);
constexpr uint32_t VK_MEMORY_HEAP_DEVICE_LOCAL_BIT = 1;
constexpr uint32_t VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_MEMORY_PROPERTIES_2 = 1000059006;
constexpr uint32_t VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_MEMORY_BUDGET_PROPERTIES_EXT = 1000237000;
constexpr int32_t VK_SUCCESS = 0;
#endif

static_assert(sizeof(void *) == 8);
static_assert(sizeof(VkExtensionProperties) == 260);
static_assert(sizeof(VkMemoryHeap) == 16);
static_assert(offsetof(VkPhysicalDeviceMemoryProperties, memoryHeapCount) == 260);
static_assert(offsetof(VkPhysicalDeviceMemoryProperties, memoryHeaps) == 264);
static_assert(sizeof(VkPhysicalDeviceMemoryProperties) == 520);
static_assert(offsetof(VkPhysicalDeviceMemoryProperties2, memoryProperties) == 16);
static_assert(sizeof(VkPhysicalDeviceMemoryProperties2) == 536);
static_assert(offsetof(VkPhysicalDeviceMemoryBudgetPropertiesEXT, heapBudget) == 16);
static_assert(offsetof(VkPhysicalDeviceMemoryBudgetPropertiesEXT, heapUsage) == 144);
static_assert(sizeof(VkPhysicalDeviceMemoryBudgetPropertiesEXT) == 272);

}
