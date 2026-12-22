extends RefCounted

const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]

static func way_to(catalogue: MapCatalogue, from: String, to: String, mapped_only: bool = false) -> Array[String]:
	var came: Dictionary[String, String] = {from: ""}
	var queue: Array[String] = [from]
	var head: int = 0
	while head < queue.size() and not came.has(to):
		var here: String = queue[head]
		head += 1
		for direction: String in DIRECTIONS:
			for target: String in ExitRule.of_room(catalogue.rooms, here, direction):
				if mapped_only and not catalogue.mapped(target):
					continue
				if not came.has(target) and not MapPresentation.is_deathtrap(catalogue, target):
					came[target] = here
					queue.append(target)
	var path: Array[String] = []
	if not came.has(to):
		return path
	var at: String = to
	while at != from:
		path.push_front(at)
		at = came[at]
	return path

static func pipelines() -> int:
	var total: int = 0
	for kind: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		total += RenderingServer.get_rendering_info(kind)
	return total
