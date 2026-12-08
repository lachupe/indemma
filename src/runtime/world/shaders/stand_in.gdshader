shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

instance uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	ALBEDO = COLOR.rgb * tint.rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
