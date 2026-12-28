extends RefCounted

static func open() -> RefCounted:
	if RenderingServer.get_current_rendering_driver_name() != "vulkan" or not (OS.has_feature("linux") or OS.has_feature("windows")):
		return null
	var device: RenderingDevice = RenderingServer.get_rendering_device()
	if device == null or not NativeLoader.load_library(NativeLoader.BANDS, &"NativeBands", NativeLoader.BANDS_ENV).is_empty() or not ClassDB.class_exists(&"GraphicsHeap"):
		return null
	var probe := ClassDB.instantiate(&"GraphicsHeap") as RefCounted
	if probe == null:
		return null
	var instance: int = device.get_driver_resource(RenderingDevice.DRIVER_RESOURCE_TOPMOST_OBJECT, RID(), 0)
	var physical: int = device.get_driver_resource(RenderingDevice.DRIVER_RESOURCE_PHYSICAL_DEVICE, RID(), 0)
	if instance == 0 or physical == 0 or not bool(probe.call(&"configure", instance, physical)):
		return null
	return probe
