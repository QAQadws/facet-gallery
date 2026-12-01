// Effective band centre, spacing variation and twin-axis azimuth.
uniform vec3 aster_layers = vec3(617.0,104.0,-0.70);

// The paired reflection bands of this fictional multilayer are sampled as RGB
// radiance. Each pavilion sector exposes a different effective layer spacing.
vec3 aster_band(vec3 normal, vec3 travel) {
	vec2 axis = normal.xz / max(0.001, length(normal.xz));
	float incidence = clamp(dot(travel,normal),0.0,1.0);
	float period = aster_layers.x + aster_layers.y*dot(axis,vec2(cos(aster_layers.z),sin(aster_layers.z)))
			+ 12.0*(axis.x*axis.x-axis.y*axis.y);
	float peak_nm = period * sqrt(1.0-0.32*(1.0-incidence*incidence));
	vec3 band = mix(vec3(0.039,0.083,0.74),vec3(0.007,0.98,1.0),
			smoothstep(433.0,488.0,peak_nm));
	band = mix(band,vec3(0.02,0.94,0.73),smoothstep(502.0,526.0,peak_nm));
	band = mix(band,vec3(1.0,0.67,0.105),smoothstep(531.0,556.0,peak_nm));
	band = mix(band,vec3(1.0,0.31,0.115),smoothstep(585.0,613.0,peak_nm));
	band = mix(band,vec3(0.97,0.045,0.38),smoothstep(615.0,648.0,peak_nm));
	return mix(band,vec3(0.44,0.040,0.52),smoothstep(655.0,704.0,peak_nm));
}
