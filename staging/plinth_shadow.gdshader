shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
#include "res://staging/softbox.gdshaderinc"

uniform vec3 to_light;
uniform vec2 patch_center;
uniform vec3 box_min[5];
uniform vec3 box_max[5];
varying vec2 floor_point;

void vertex() {
	floor_point = VERTEX.xz + patch_center;
}

bool blocked(vec3 origin, vec3 direction) {
	// Intersect the actual pedestal, ledge and three treads. A ray hidden by
	// any number of these blocks counts just once against the key light.
	vec3 inverse_direction = 1.0/mix(vec3(0.000001),direction,greaterThan(abs(direction),vec3(0.000001)));
	for (int i = 0; i < 5; i++) {
		vec3 t0 = (box_min[i]-origin)*inverse_direction;
		vec3 t1 = (box_max[i]-origin)*inverse_direction;
		vec3 near_t = min(t0,t1);
		vec3 far_t = max(t0,t1);
		float first = max(0.0,max(near_t.x,max(near_t.y,near_t.z)));
		float last = min(far_t.x,min(far_t.y,far_t.z));
		if (last > first) { return true; }
	}
	return false;
}

void fragment() {
	vec3 origin = vec3(floor_point.x,0.0,floor_point.y);
	float coverage = 0.0;
	for (int i = 0; i < 19; i++) {
		if (blocked(origin,softbox_sample(to_light,float(i),19.0))) {
			coverage += 1.0/19.0;
		}
	}
	if (coverage <= 0.0) { discard; }
	ALBEDO = vec3(0.41,0.44,0.49);
	ALPHA = 0.44*coverage;
}
