shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
#include "res://staging/light_path.gdshaderinc"

uniform float patch_width = 4.0;
varying vec2 ground_point;

void vertex() {
	VERTEX.xz *= patch_width;
	ground_point = VERTEX.xz;
}

void fragment() {
	if (outside_receiver(ground_point)) { discard; }
	vec3 origin = to_stone * (vec3(ground_point.x, 0.0, ground_point.y) - stone_here);
	float coverage = 0.0;
	float thickness = 0.0;
	// Equal-area quadrature of the studio softbox, seen from this receiver point.
	for (int i = 0; i < 13; i++) {
		vec3 dir = to_stone * softbox_sample(to_light, float(i),13.0);
		vec2 span;
		ivec2 faces;
		if (trace_stock(origin, dir, span, faces)) {
			coverage += 1.0/13.0;
			thickness += (span.y - max(span.x,0.0)) * length(dir) / 13.0;
		}
	}
	if (coverage <= 0.0) { discard; }
	// Ambient/fill remains in the umbra. A little diffuse transmission survives
	// surface polish; the separately traced beams supply the focused light.
	vec3 direction = normalize(to_stone * to_light);
	vec3 sigma = directional_absorption(medium_index,absorption,direction);
	vec3 transmission = medium_index == 10 ? vec3(0.0) : exp(-sigma * thickness/max(coverage,0.001));
	ALBEDO = mix(vec3(0.39, 0.41, 0.46), vec3(0.35,0.36,0.40) + 0.30*transmission, polish);
	ALPHA = coverage * mix(0.43, 0.53, polish);
}
