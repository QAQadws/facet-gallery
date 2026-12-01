shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, fog_disabled;

uniform vec4 clear_tint : source_color = vec4(0.84, 0.91, 0.97, 1.0);
uniform vec4 highlight : source_color = vec4(1.0, 1.0, 0.995, 1.0);
varying vec3 pane_normal;

void vertex() {
	pane_normal = NORMAL;
}

float stripe(float x, float center, float width) {
	float aa = max(fwidth(x), 0.002);
	return 1.0 - smoothstep(width - aa, width + aa, abs(x - center));
}

void fragment() {
	float direction = dot(normalize(VIEW), normalize(NORMAL));
	float rim = pow(1.0 - abs(direction), 2.5);
	// BoxMesh packs all six faces into a single UV atlas.
	vec2 pane_uv = fract(UV * vec2(3.0, 2.0));
	float drift = dot(normalize(VIEW_MATRIX[0].xz + vec2(0.0001)), vec2(0.20, 0.04));
	float diagonal = pane_uv.x + (1.0 - pane_uv.y) * 0.46 + drift;
	float bands = stripe(diagonal, 0.27, 0.038) + stripe(diagonal, 0.42, 0.076);
	bands += stripe(diagonal, 1.24, 0.053) + stripe(diagonal, 1.37, 0.02);
	float is_top = max(pane_normal.y, 0.0);
	float reflection = clamp(bands, 0.0, 1.0) * mix(0.37, 0.5, is_top);
	ALBEDO = mix(clear_tint.rgb, highlight.rgb, step(0.001, reflection));
	ALPHA = 0.023 + rim * 0.06 + reflection;
}
