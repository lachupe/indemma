#ifndef ATLAS_TONES_INCLUDED
#define ATLAS_TONES_INCLUDED

uniform float atlas_amount = 0.0;

const vec3 ATLAS_WATER = vec3(0.045, 0.212, 0.335);
const vec3 ATLAS_MARSH = vec3(0.72, 1.16, 0.98);
const float ATLAS_POOL_LIGHTNESS = 0.31;

vec3 atlas_open_water(vec3 untinted) {
	return mix(untinted, ATLAS_WATER, 0.92);
}

vec3 atlas_wetland(float lightness, float wet) {
	return mix(lightness * ATLAS_MARSH, ATLAS_WATER, wet);
}

vec3 atlas_sheet(vec3 untinted, float marsh_share) {
	return mix(atlas_open_water(untinted), atlas_wetland(ATLAS_POOL_LIGHTNESS, 0.35), marsh_share);
}

#endif
