shader_type spatial;
// Damp cobblestones: rounded stones in offset rows, with puddles in low spots.

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 stone_a : source_color = vec3(0.17, 0.17, 0.19);
uniform vec3 stone_b : source_color = vec3(0.33, 0.31, 0.30);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 stone(vec2 p) {
	p += (texture(noise_tex, p * 0.35).rg - 0.5) * 0.12;
	vec2 cell = p / vec2(0.34, 0.24);
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	vec2 f = abs(fract(cell) - 0.5) * 2.0;
	float dome = 1.0 - smoothstep(0.55, 1.0, pow(pow(f.x, 4.0) + pow(f.y, 4.0), 0.25));
	return vec3(dome, floor(cell));
}

void fragment() {
	vec2 p = world.xz;
	vec3 here = stone(p);
	float e = 0.015;
	vec2 slope = vec2(stone(p + vec2(e, 0.0)).x - here.x, stone(p + vec2(0.0, e)).x - here.x) * 0.02 / e;
	float broad = texture(noise_tex, p * 0.045).r;
	float puddle = smoothstep(0.56, 0.64, broad);
	float fade = clamp(1.0 - length(VERTEX) / 45.0, 0.0, 1.0);
	float each = texture(noise_tex, here.yz * 0.137).r;
	vec3 color = mix(stone_a, stone_b, smoothstep(0.3, 0.7, each));
	color *= mix(1.0, mix(0.35, 1.0, here.x), fade);
	ALBEDO = color * mix(1.0, 0.45, puddle);
	ROUGHNESS = mix(mix(0.72, 0.5, here.x), 0.08, puddle);
	slope *= fade * (1.0 - puddle * 0.9);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(-slope.x, 0.0, -slope.y, 0.0)).xyz);
}
