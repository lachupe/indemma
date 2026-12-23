shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform sampler2D mark : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 colour : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	ALBEDO = colour.rgb;
	ALPHA = texture(mark, UV).a * colour.a;
	ROUGHNESS = 1.0;
}
