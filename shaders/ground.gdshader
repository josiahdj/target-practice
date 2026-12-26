shader_type spatial;
// Terrain: grass and bare earth, blended by noise. COLOR.r adds earth.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 grass_a : source_color = vec3(0.12, 0.17, 0.06);
uniform vec3 grass_b : source_color = vec3(0.30, 0.30, 0.13);
uniform vec3 earth : source_color = vec3(0.26, 0.19, 0.13);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float detail(vec2 p) {
	return texture(noise_tex, p * 0.31).r * 0.6 + texture(noise_tex, p * 1.7).r * 0.4;
}

void fragment() {
	vec2 p = world.xz;
	float broad = texture(noise_tex, p * 0.017).r;
	float fine = detail(p);
	float e = 0.03;
	vec2 slope = vec2(detail(p + vec2(e, 0.0)) - fine, detail(p + vec2(0.0, e)) - fine) * 0.05 / e;
	float bare = smoothstep(0.52, 0.66, broad * 0.6 + fine * 0.4 + COLOR.r * 0.5);
	ALBEDO = mix(mix(grass_a, grass_b, smoothstep(0.3, 0.7, broad * 0.5 + fine * 0.5)), earth * (0.6 + fine * 0.8), bare);
	ROUGHNESS = 0.95;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(-slope.x, 0.0, -slope.y, 0.0)).xyz);
}
