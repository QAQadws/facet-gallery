// Effective unpolarised absorption in model axes. A refracted ray can cross
// different crystal directions at successive internal reflections.
vec3 directional_absorption(int specimen, vec3 base, vec3 travel) {
	if (specimen == 7) {
		float along = travel.x * travel.x;
		return base + along * vec3(0.09, 0.56, 0.24);
	}
	if (specimen == 8) {
		float along = dot(travel, vec3(0.0,0.8,0.6));
		return base + along * along * vec3(-0.69, 0.56, 0.12);
	}
	return base;
}
