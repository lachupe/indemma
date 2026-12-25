struct LandWeather {
	float wet;
	float puddle;
	float lying;
	float ice;
	float frost;
};

struct LandLook {
	vec3 colour;
	vec3 normal;
	float rough;
	float spec;
};

const vec3 ROAD_POOL_SKY = vec3(0.6, 0.67, 0.76);

vec3 road_pool_sheen(vec3 c, float pool, vec3 to_eye) {
	if (pool <= 0.001) {
		return c;
	}
	float facing = clamp(to_eye.y, 0.0, 1.0);
	float fresnel = mix(0.5, 0.95, pow(1.0 - facing, 3.0));
	return mix(c, ROAD_POOL_SKY, pool * fresnel);
}

vec3 lit_sheen(vec3 colour, vec3 normal, vec3 sheen) {
	vec3 albedo = lit_linear(colour);
	vec3 sun = albedo * lit_sun * max(dot(normal, lit_sun_way), 0.0) + sheen;
	vec3 sky = albedo * lit_ambient;
	vec3 one = lit_split > 0.5 ? sky : sky + sun;
	vec3 out_colour = vec3(0.0);
	for (int k = 0; k < 2 + KEEP_LOOP; k++) {
		out_colour += lit_encoded(one);
		one = lit_split > 0.5 ? sun : vec3(0.0);
	}
	return out_colour;
}

LandLook land_light(vec3 color, vec3 lit_bump, float flat_water, float road_pool, float marsh_here, LandWeather w, float cut_rim, vec3 camera) {
	vec3 to_eye = normalize(camera - world_at);
	color = road_pool_sheen(color, road_pool, to_eye);
	color = road_pool_sheen(color, max(w.wet, w.ice) * LAND_WET_SKY, to_eye);
	float land_rough = mix(LAND_ROUGH_DRY, LAND_ROUGH_MARSH, marsh_here);
	float land_spec = mix(LAND_SPEC_DRY, 0.3, marsh_here);
	float high_snow = smoothstep(snow_line - 30.0, snow_line, ground) * smoothstep(0.55, 0.72, dot(color, COVER_LUMA));
	land_rough = mix(land_rough, LAND_ROUGH_SNOW, high_snow);
	land_spec = mix(land_spec, 0.35, high_snow);
	land_rough = mix(mix(land_rough, 0.45, w.wet), 0.05, w.puddle);
	land_spec = mix(land_spec, 0.6, w.puddle);
	land_rough = mix(land_rough, 0.7, w.frost * 0.5);
	land_rough = mix(land_rough, 0.85, w.lying);
	land_spec = mix(land_spec, 0.3, w.lying);
	land_rough = mix(land_rough, 0.15, w.ice);
	land_spec = mix(land_spec, 0.5, w.ice);
	land_rough = mix(land_rough, 0.08, road_pool);
	land_spec = mix(land_spec, 0.55, road_pool);
	vec3 shaded_normal = normalize(mix(lit_bump, vec3(0.0, 1.0, 0.0), flat_water));
	vec3 lit_normal = slope_sun_normal(shaded_normal);
	float level_light = SLOPE_LIGHT_FILL + SLOPE_LIGHT_GAIN * normalize(SLOPE_LIGHT_FROM).y;
	float sheen_near = 1.0 - smoothstep(0.25, 1.2, max(length(dFdx(world_xz)), length(dFdy(world_xz))));
	LandLook look;
#ifdef LAND_LIT
	color *= mix(1.0, slope_light(shaded_normal) / level_light, relief_share * (1.0 - flat_water));
	float away = smoothstep(reach * 0.35, reach, distance(world_xz, focus));
	color = mix(color, vec3(0.025, 0.026, 0.028), darkness * mix(0.5, 1.0, away));
	color = mix(color, srgb_in(cut_color), cut_rim * 0.7);
	look.spec = land_spec * sheen_near + LAND_SPEC_DRY * (1.0 - sheen_near);
#else
	vec3 sheen = land_sheen(lit_normal, to_eye, land_rough, land_spec) * sheen_near;
	color *= slope_light(shaded_normal);
	color = mix(color * mix(level_light, 1.0, flat_water) * sky_tint, lit_sheen(color, lit_normal, sheen), lit_share);
	float away = smoothstep(reach * 0.35, reach, distance(world_xz, focus));
	color = mix(color, vec3(0.025, 0.026, 0.028), darkness * mix(0.5, 1.0, away));
	color = mix(color, srgb_in(cut_color), cut_rim * 0.7);
	look.spec = land_spec;
#endif
	look.colour = color;
	look.normal = shaded_normal;
	look.rough = land_rough;
	return look;
}
