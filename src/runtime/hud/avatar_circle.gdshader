// The portrait's circle (src/runtime/hud/avatar_portrait.gd): the whole square picture, masked to the circle inside it with
// a soft edge one pixel wide; nothing cropped, nothing stretched.
shader_type canvas_item;

void fragment() {
	float d = length(UV - vec2(0.5));
	float aa = max(fwidth(d), 0.001);
	// Fragment COLOR already contains the texture and CanvasItem modulation.
	// Sampling and multiplying it again squares RGB and alpha, darkening the portrait.
	COLOR.a *= 1.0 - smoothstep(0.5 - aa, 0.5, d);
}
