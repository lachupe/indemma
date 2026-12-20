uniform bool has_frontage = false;
uniform vec4 house_fronts[4];
uniform vec4 entry_centres = vec4(0.0);
uniform vec4 entry_half_widths = vec4(0.0);

uniform vec4 alley_plot_a = vec4(0.0);
uniform vec4 alley_plot_b = vec4(0.0);

float plot_contact(vec2 point, vec4 plot, float variation) {
	if (plot.z <= 0.0) {
		return 0.0;
	}
	vec2 gap = abs(point - plot.xy) - plot.zw;
	float distance_to_wall = length(max(gap, vec2(0.0)));
	return 1.0 - smoothstep(0.04, 0.68, distance_to_wall + variation * 0.6);
}

vec2 frontage_wear(vec2 point, vec2 scale, float variation, float pixel) {
	vec2 extent = 8.0 * scale;
	vec4 depths = vec4(extent + point, extent - point);
	float margin = max(plot_contact(point, alley_plot_a, variation), plot_contact(point, alley_plot_b, variation));
	float steps = 0.0;
	for (int side = 0; side < 4; side++) {
		vec4 runs = house_fronts[side];
		float depth = depths[side];
		if (runs.y <= runs.x || depth > 5.5) {
			continue;
		}
		float along = side % 2 == 0 ? point.y : point.x;
		float outside = min(max(runs.x - along, along - runs.y), max(runs.z - along, along - runs.w));
		float width = entry_half_widths[side];
		float reach = 1.0 - smoothstep(-0.3, 0.0, outside);
		float edge = 1.0 - smoothstep(0.05, 0.95, depth + variation);
		if (width > 0.0) {
			float across = abs(along - entry_centres[side]);
			float fan = width + 0.27 * depth;
			steps = max(steps, reach * (1.0 - smoothstep(fan * 0.48, fan + 0.38, across + variation)) *
				(1.0 - smoothstep(0.65, 5.1, depth + variation)));
			edge *= smoothstep(width, width + 0.48, across);
		}
		margin = max(margin, reach * edge);
	}
	return vec2(margin, steps) * (1.0 - smoothstep(0.10, 0.28, pixel));
}
