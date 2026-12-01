shader_type sky;
// Fog is applied here, as `haze`, rather than by the environment (sky.gdshader). The half-resolution pass draws the
// ray-marched clouds alone; the full pass draws the dome sharp and lays them over it.
render_mode disable_fog, use_half_res_pass;

// The sky over open ground with volumetric clouds (Game > Graphics > Sky clouds: Volumetric, FEAT.378): the same body
// as sky.gdshader, the flat cloud layer replaced by a ray march wherever `volume` says. Forward+ and Mobile only.
#define VOLUMETRIC_CLOUDS
#include "res://src/runtime/world/shaders/sky_dome.gdshaderinc"
