class_name KitDarken

## `source` with each surface's colour multiplied by the entry's `albedo` and `gain` (a copy; the model's own material untouched): a ruin wall's
## weathered stone, darker than the model's fresh one, by the catalogue and not a new texture.
static func of(source: Mesh, entry: Dictionary) -> Mesh:
	if not (entry.has("albedo") or entry.has("gain")):
		return source
	var copy: Mesh = GpuReadback.copy(source)
	var by: Color = Color(str(entry.get("albedo", "ffffff"))) * float(entry.get("gain", 1.0))
	by.a = 1.0
	for surface: int in range(copy.get_surface_count()):
		var own := source.surface_get_material(surface) as StandardMaterial3D
		if own != null:
			var made := own.duplicate() as StandardMaterial3D
			made.albedo_color = Color(made.albedo_color.r * by.r, made.albedo_color.g * by.g, made.albedo_color.b * by.b, made.albedo_color.a)
			copy.surface_set_material(surface, made)
	return copy
