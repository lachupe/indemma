global uniform sampler2D sea_noise;
vec4 sea_noise_at(vec2 uv) {
	return textureGrad(sea_noise, fract(uv), dFdx(uv), dFdy(uv));
}
