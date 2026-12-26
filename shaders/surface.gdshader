shader_type spatial;
// Wood, stone, paint and metal. UVs are in meters, so grain is true to scale.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 color_a : source_color = vec3(0.3);
uniform vec3 color_b : source_color = vec3(0.5);
uniform vec3 wear_color : source_color = vec3(0.35);
uniform vec2 scale = vec2(0.4, 4.0);
uniform float bump = 0.004;
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform float wear = 0.0;       // 0 is fresh, 1 is badly chipped
uniform float course = 0.0;     // height of each board or shingle row, 0 for none
uniform float course_width = 0.0; // width of each shingle or brick, 0 for none
uniform float glow = 0.0;

float height(vec2 uv) {
	vec2 p = uv * scale;
	return texture(noise_tex, p).r * 0.5
		+ texture(noise_tex, p * 2.7 + 0.31).r * 0.3
		+ texture(noise_tex, p * 7.3 + 0.77).r * 0.2;
}

void fragment() {
	float h = height(UV);
	float e = 0.006;
	vec2 slope = vec2(height(UV + vec2(e, 0.0)) - h, height(UV + vec2(0.0, e)) - h) * bump / e;
	float near_fade = clamp(1.0 - length(VERTEX) / 70.0, 0.0, 1.0);
	vec3 tint = mix(color_a, color_b, smoothstep(0.32, 0.68, h));
	float shade = 1.0;
	if (course > 0.0) {
		float row = UV.y / course;
		float f = fract(row);
		slope.y -= 0.22;
		shade *= mix(1.0, mix(0.35, 1.0, smoothstep(0.0, 0.14, 1.0 - f)), near_fade);
		tint *= 0.9 + 0.2 * texture(noise_tex, vec2(floor(row) * 0.37, 0.5)).r;
		if (course_width > 0.0) {
			float across = UV.x / course_width + 0.5 * mod(floor(row), 2.0);
			float edge = min(fract(across), 1.0 - fract(across));
			shade *= mix(1.0, smoothstep(0.0, 0.06, edge) * 0.6 + 0.4, near_fade);
			tint *= 0.75 + 0.5 * texture(noise_tex, vec2(floor(across) * 0.173, floor(row) * 0.291)).r;
		}
	}
	float chipped = smoothstep(0.02, 0.06, wear * 0.5 - h + 0.12) * step(0.001, wear);
	tint = mix(tint * COLOR.rgb, wear_color, chipped);
	ALBEDO = tint * shade;
	ROUGHNESS = clamp(rough + (h - 0.5) * 0.3 + chipped * 0.2, 0.05, 1.0);
	METALLIC = metal * (1.0 - chipped * 0.5);
	EMISSION = tint * glow;
	AO = mix(0.75, 1.0, h) * shade;
	NORMAL_MAP = normalize(vec3(-slope * near_fade, 1.0)) * 0.5 + 0.5;
}
