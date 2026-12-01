// Single-scattering coefficient per model unit. Both the viewing rays and
// the light cast onto the plinth sample the same silica suspension.
float opal_scattering_coefficient(vec3 q) {
	vec3 vein = (q-vec3(-0.32,0.24,0.14))/vec3(0.65,0.28,0.52);
	vec3 lens = (q-vec3(0.38,-0.28,-0.42))/vec3(0.55,0.35,0.43);
	float milk = max(exp(-dot(vein,vein)),0.82*exp(-dot(lens,lens)));
	float stratum = 0.5+0.5*sin(4.8*q.y+2.0*q.z+0.9*sin(2.8*q.x));
	return 0.22 + 0.91*milk*milk + 0.085*smoothstep(0.36,0.89,stratum);
}

// A thin, imperfect seam of neutral host material behind the upper domains
// selectively darkens longer paths. Its shoulders and discontinuities are
// transparent, so light can still pass from the table to the camera.
float opal_host_absorption(vec3 q) {
	float bed=q.y+0.46*q.z-0.15*q.x;
	float depth=(bed+0.27+0.11*sin(3.6*q.x-1.9*q.z))/0.30;
	float islands=smoothstep(-0.80,0.43,sin(3.2*q.x+1.9*q.z)+0.5*cos(4.4*q.z));
	return 2.10*exp(-depth*depth)*islands;
}
