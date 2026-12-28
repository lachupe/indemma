class_name RenderSnapshot
extends RefCounted

const Costs = preload("res://src/runtime/render/feature_costs.gd")

static func preferences(root: Window) -> Dictionary:
	var owner: RenderScale = RenderScale.owner_of(root)
	return {"render_pixels": Costs.surface_pixels(root.size, root.scaling_3d_scale), "dynamic": owner != null and owner.dynamic,
		"anti_aliasing": GraphicsSettings.live_anti_aliasing(), "anti_aliasing_drawn": AntiAliasing.shown(root),
		"scale_ceiling": owner.ceiling if owner != null else root.scaling_3d_scale,
		"window_name": GraphicsSettings.mode_word(root.mode) if root.mode in GraphicsSettings.WINDOW_MODES.values() else str(root.mode)}

static func scene_settings(environment: Environment, sun: DirectionalLight3D) -> Dictionary:
	var switches: Dictionary = {}
	for row: Dictionary in PerformanceSwitches.SWITCHES:
		var key: String = row["key"]
		switches[key] = PerformanceSwitches.live(key)
	return {"switches": switches, "vsync_requested": RendererChoice.requested_vsync(),
		"chosen_words": FeatureGroups.live_words(false), "shown_words": FeatureGroups.live_words(),
		"lighting": GraphicsSettings.live_lighting(), "shadows": GraphicsSettings.live_shadows(),
		"model_textures": GraphicsSettings.live_model_textures(), "character_textures": GraphicsSettings.live_character_textures(),
		"full_textures": GraphicsSettings.live_full_textures(), "land_mesh": GraphicsSettings.live_land_mesh(),
		"applied": {"ssao": environment.ssao_enabled, "ssil": environment.ssil_enabled,
			"ssr": environment.ssr_enabled, "sdfgi": environment.sdfgi_enabled,
			"shadows": sun.shadow_enabled, "shadow_mode": sun.directional_shadow_mode}}
