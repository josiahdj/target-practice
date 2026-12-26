shader_type sky;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform vec3 cloud_light : source_color;
uniform vec3 cloud_dark : source_color;
uniform float cover = 0.5; // lower means more cloud
uniform float stars = 0.0;

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 color = mix(horizon, top, pow(up, 0.5));
	float facing = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	color += LIGHT0_COLOR * (pow(facing, 5.0) * 0.12 + pow(facing, 80.0) * 0.35);
	if (stars > 0.0 && EYEDIR.y > 0.0) {
		vec2 grid = EYEDIR.xz / (EYEDIR.y + 0.6) * 70.0;
		vec2 cell = floor(grid);
		float pick = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
		vec2 middle = vec2(fract(pick * 91.7), fract(pick * 47.3)) * 0.6 + 0.2;
		float spot = smoothstep(0.09, 0.0, distance(fract(grid), middle));
		color += vec3(0.8, 0.88, 1.0) * spot * step(0.82, pick) * stars * smoothstep(0.02, 0.25, EYEDIR.y);
	}
	if (EYEDIR.y > 0.0) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.18) * 0.11;
		float body = texture(noise_tex, p).r * 0.6 + texture(noise_tex, p * 2.9 + 0.2).r * 0.28 + texture(noise_tex, p * 8.0).r * 0.12;
		float lit = texture(noise_tex, p + LIGHT0_DIRECTION.xz * 0.025).r;
		float amount = smoothstep(cover, cover + 0.2, body) * smoothstep(0.0, 0.14, EYEDIR.y);
		vec3 cloud = mix(cloud_light, cloud_dark, smoothstep(0.35, 0.7, lit * 0.6 + body * 0.4));
		color = mix(color, cloud, amount * 0.85);
	}
	COLOR = color;
}
