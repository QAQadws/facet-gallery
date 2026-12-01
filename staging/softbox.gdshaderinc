// Angular radius of the key light, shared by all the floor receivers.
const float SOFTBOX_SLOPE = 0.095;

vec3 softbox_sample(vec3 center, float index, float count) {
	vec3 tangent = normalize(cross(center, vec3(0.0,0.0,1.0)));
	vec3 bitangent = cross(center,tangent);
	float theta = index*2.39996323;
	float radius = SOFTBOX_SLOPE*sqrt((index+0.5)/count);
	return center + radius*(cos(theta)*tangent + sin(theta)*bitangent);
}
