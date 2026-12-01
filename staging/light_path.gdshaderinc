#include "res://staging/softbox.gdshaderinc"
// Intersect the same ellipsoid and half-spaces as the stone's surface shader.
uniform vec3 stock_radius = vec3(1.0);
uniform vec4 stock_planes[96];
uniform int active_strikes = 0;
uniform mat3 to_stone;
uniform vec3 stone_here;
uniform vec3 to_light = vec3(-0.320, 0.839, 0.441);
uniform vec4 receiver_bounds = vec4(-100.0, -100.0, 100.0, 100.0);
uniform float polish = 0.0;
uniform vec3 absorption = vec3(1.0);
uniform int medium_index = 0;
#include "res://gems/directional_absorption.gdshaderinc"

bool outside_receiver(vec2 p) {
	return any(lessThan(p, receiver_bounds.xy)) || any(greaterThan(p, receiver_bounds.zw));
}

bool trace_stock(vec3 origin, vec3 dir, out vec2 span, out ivec2 faces) {
	vec3 q = origin / stock_radius;
	vec3 d = dir / stock_radius;
	float a = dot(d, d);
	float b = dot(q, d);
	float disc = b*b - a*(dot(q,q)-1.0);
	if (disc <= 0.0) { return false; }
	float root = sqrt(disc);
	span = (vec2(-root, root) - b) / a;
	faces = ivec2(-1);
	for (int i = 0; i < active_strikes; i++) {
		vec4 plane = stock_planes[i];
		float along = dot(plane.xyz, dir);
		float margin = plane.w - dot(plane.xyz, origin);
		if (abs(along) < 0.00001) {
			if (margin < 0.0) { return false; }
		} else {
			float t = margin / along;
			if (along < 0.0 && t > span.x) { span.x = t; faces.x = i; }
			if (along > 0.0 && t < span.y) { span.y = t; faces.y = i; }
		}
		if (span.x >= span.y || span.y < 0.0) { return false; }
	}
	return span.y > 0.0 && span.y > span.x;
}

vec3 stock_normal(vec3 p, int face) {
	if (face >= 0) { return normalize(stock_planes[face].xyz); }
	return normalize(p / (stock_radius * stock_radius));
}
