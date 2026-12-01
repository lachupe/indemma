shader_type sky;
// Fog is applied here, as `haze`, rather than by the environment: the backdrop below the
// horizon has always been a plain colour, and a roof's or rock's haze must not change it.
render_mode disable_fog;

// The sky over open ground with the flat cloud layer (Game > Graphics > Sky clouds: Flat); the body is shared with
// sky_volumetric.gdshader.
#include "res://src/runtime/world/shaders/sky_dome.gdshaderinc"
