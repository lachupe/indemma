extends RefCounted

const ROWS: Dictionary[String, Array] = {
	"renderer": ["device", "Renderer support controls available passes and shader variants."],
	"preset": ["policy", "Applies the selected group of settings before loading."],
	"scale": ["pixels", "Render surface area follows the square of render scale."],
	"dynamic_scale": ["pixels", "Adjusts resolution within the scale ceiling according to frame time."],
	"fps": ["time", "Frame time in ms is 1000 divided by the cap. Zero removes the cap."],
	"vsync": ["time", "Presentation follows the display and driver."],
	"window": ["display", "Fullscreen and borderless modes depend on display support."],
	"size": ["pixels", "Output surfaces depend on drawable width and height."],
	"display_driver": ["display", "The display backend must be installed and available on the host."],
	"warm_up": ["pipelines", "Preparing shader variants at startup trades loading time for fewer compilation stalls."],
	"warm_scope": ["pipelines", "The chosen set of variants matters only with warm-up enabled."],
	"shadows": ["geometry", "Sun shadow maps and caster passes. Mobile can release separate shadow meshes when off."],
	"cascades": ["passes", "More shadow splits can redraw casters. Requires sun shadows."],
	"props": ["geometry", "Longer range increases the number of prop instances and their visible textures."],
	"trees": ["geometry", "Detailed crowns add foliage geometry and overdraw."],
	"tree_shadows": ["passes", "Tree casters add work to the enabled sun shadow passes."],
	"land": ["geometry", "Terrain tiles add geometry and material data while active."],
	"land_mesh": ["geometry", "Terrain mesh density changes vertex and index counts when land is drawn."],
	"fine": ["geometry", "Additional ground detail depends on local cover."],
	"water": ["pixels", "Water reflection steps depend on the quality setting. Compatibility uses plain water."],
	"house_detail": ["geometry", "Extra pieces depend on the buildings in view."],
	"atmosphere": ["passes", "Enhanced atmosphere selects related lighting features. Compatibility uses classic."],
	"anti_aliasing": ["pixels", "FXAA and SMAA operate on screen pixels, MSAA 4x on four samples of each. Auto follows renderer support."],
	"model_textures": ["mips", "Each unique visible texture pays its chosen mip chain minus the base. Replacement temporarily needs both."],
	"character_textures": ["mips", "Visible actors take priority up to the installed tier. Presets request Medium."],
	"full_textures": ["mips", "Uncompressed textures bypass streaming and require enough space for the full images."],
	"land_light": ["passes", "Natural lighting depends on renderer support. Compatibility uses map lighting."],
	"barrier": ["geometry", "Detail scales with barriers in view. Auto prefers light outside Forward+."],
	"cache_max": ["ram", "An explicit limit bounds the constructed rooms kept in available memory."],
	"atlas": ["parameter", "Atlas contrast changes with world zoom without an extra pass."],
	"dim_unused": ["time", "Caps the frame rate when the game is unused. It does not release the active scene."],
	"culture_floors": ["mips", "Floor material demand depends on room culture."],
	"land_features": ["geometry", "The terrain features present determine instance demand."],
	"ssao": ["pixels", "Forward+ screen-space ambient occlusion uses depth and normals."],
	"ssr": ["pixels", "Forward+ reflections share normal and roughness inputs."],
	"ssil": ["pixels", "Forward+ indirect lighting needs screen-space buffers."],
	"sdfgi": ["volume", "Forward+ global illumination uses a volume around the camera."],
	"sdfgi_occlusion": ["volume", "Occlusion work requires active SDFGI."],
	"sdfgi_sky": ["volume", "Sky contribution requires active SDFGI."],
	"sdfgi_energy": ["parameter", "Changes SDFGI intensity while it is active."],
	"lantern_warmth": ["parameter", "Changes the carried lantern colour without an extra pass."],
	"ambient_fill": ["parameter", "Changes ambient illumination."],
}

const ALIASES: Dictionary[String, String] = {"textures": "model_textures", "characters": "character_textures", "dim": "dim_unused", "features": "land_features"}

static func basis(key: String) -> Array:
	return ROWS.get(ALIASES.get(key, key), [])

static func surface_pixels(size: Vector2i, scale: float) -> int:
	return roundi(size.x * scale) * roundi(size.y * scale)
