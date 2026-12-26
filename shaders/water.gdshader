shader_type spatial;
// Open water. The three waves must match wave() in scripts/levels/water.gd,
// so that floating things sit on the surface.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float clock = 0.0;
uniform float swell = 1.0;
uniform vec3 deep : source_color = vec3(0.005, 0.09, 0.14);
uniform vec3 shallow : source_color = vec3(0.03, 0.32, 0.36);

varying vec3 place;

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float a = p.x * 0.11 + p.y * 0.16 + clock * 0.9;
	float b = -p.x * 0.21 + p.y * 0.13 + clock * 1.3;
	float c = p.x * 0.37 + p.y * 0.31 + clock * 1.9;
	float h = 0.45 * sin(a) + 0.30 * sin(b) + 0.15 * sin(c);
	vec2 slope = 0.45 * cos(a) * vec2(0.11, 0.16) + 0.30 * cos(b) * vec2(-0.21, 0.13) + 0.15 * cos(c) * vec2(0.37, 0.31);
	VERTEX.y += h * swell;
	NORMAL = normalize(vec3(-slope.x * swell, 1.0, -slope.y * swell));
	place = vec3(p.x, h * swell, p.y);
}

float ripple(vec2 p) {
	return texture(noise_tex, p * 0.035 + clock * vec2(0.012, 0.009)).r * 0.6
		+ texture(noise_tex, p * 0.11 - clock * vec2(0.02, 0.013)).r * 0.4;
}

void fragment() {
	vec2 p = place.xz;
	float h = ripple(p);
	float far = clamp(length(VERTEX) / 160.0, 0.0, 1.0);
	vec2 slope = vec2(ripple(p + vec2(0.15, 0.0)) - h, ripple(p + vec2(0.0, 0.15)) - h) / 0.15 * mix(1.4, 0.35, far);
	vec3 up = normalize((inverse(VIEW_MATRIX) * vec4(NORMAL, 0.0)).xyz + vec3(-slope.x, 0.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	float crest = smoothstep(0.3, 0.85, place.y + (h - 0.5) * 1.6);
	float foam = smoothstep(0.55, 0.75, texture(noise_tex, p * 0.09 + clock * 0.006).r) * crest * (1.0 - far);
	ALBEDO = mix(mix(deep, shallow, crest), vec3(0.75, 0.8, 0.8), foam * 0.7);
	ROUGHNESS = mix(mix(0.12, 0.3, far), 0.8, foam);
	SPECULAR = 0.6;
}
