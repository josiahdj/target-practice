shader_type spatial;
render_mode cull_disabled;
// Pine branches and grass blades. They sway, and light shines through them.

uniform sampler2D card : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform float sway = 0.03;
uniform float sway_height = 8.0;
uniform vec3 through : source_color = vec3(0.10, 0.14, 0.04);

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float bend = pow(max(VERTEX.y, 0.0) / sway_height, 1.5) * sway;
	VERTEX.x += sin(TIME * 1.4 + root.x * 0.7 + root.z * 0.4 + VERTEX.y * 0.3) * bend;
	VERTEX.z += cos(TIME * 1.1 + root.x * 0.5) * bend * 0.6;
}

void fragment() {
	vec4 leaf = texture(card, UV);
	ALBEDO = leaf.rgb * COLOR.rgb;
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	BACKLIGHT = through;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
