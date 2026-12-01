// Dimensions and pear taper come from the same cutting diagram as the laps.
uniform vec3 cabochon_axes = vec3(1.0);
uniform float cabochon_taper = 0.0;

vec3 polished_dome_normal(vec3 p, vec3 face, float polish) {
	if (p.y <= 0.0 || face.y < -0.05) { return face; }
	float height = clamp(p.y / cabochon_axes.y, 0.0, 1.0);
	float ring = sqrt(max(0.00001, 1.0-height*height));
	float w = clamp(p.z/(cabochon_axes.z*ring), -1.0, 1.0);
	float width = 1.0 + cabochon_taper*w;
	float u = clamp(p.x/(cabochon_axes.x*ring*width), -1.0, 1.0);
	float tilt = cabochon_taper*u*u/width;
	float jacobian = max(0.7,1.0-w*tilt);
	vec3 dome = vec3(ring*u/(cabochon_axes.x*width*jacobian),
			height/cabochon_axes.y, ring*(w-tilt)/(cabochon_axes.z*jacobian));
	return normalize(mix(face,normalize(dome),polish));
}

// Mineral layers are nested growth shells with a centre beyond the broad
// end. Cutting down into the stock exposes a new section through the layers.
vec3 malachite_albedo(vec3 p) {
	vec3 field = vec3(0.87*p.x + 0.09*p.z, 0.98*p.y + 0.26, p.z-1.48);
	float depth = length(field);
	float phase = 3.70*depth + 0.29*sin(7.1*depth) + 0.33*sin(3.8*depth) + 0.06*p.x;
	float broad = 0.5+0.5*cos(6.28318*phase);
	float fine = 0.5+0.5*cos(6.28318*(2.0*phase + 0.22*sin(5.0*depth)));
	float stripe = pow(broad,1.85)*mix(0.42,1.0,0.5+0.5*sin(8.4*depth));
	float narrow = smoothstep(0.73,0.98,fine)*mix(0.15,0.45,broad);
	float growth = clamp(0.14 + 0.30*(0.5+0.5*sin(5.35*depth+0.5)) + 0.64*stripe + 0.31*narrow,0.0,1.0);
	vec3 albedo = mix(vec3(0.0008,0.012,0.004),vec3(0.073,0.65,0.255),growth*growth);
	float dark_layer = smoothstep(0.65,0.98,1.0-broad)*(0.76+0.24*cos(4.3*depth));
	return albedo*(1.0-0.63*dark_layer);
}

// Dome photography uses a compact, diffused source and a low bounce card.
// Sample their angular sizes from the actual reflecting position.
vec3 cabochon_studio(vec3 position, vec3 direction, float roughness, float reflector) {
	vec3 key = normalize(STUDIO_CENTER + normalize(studio_key_dir)*6.3 - position);
	vec3 bounce = normalize(STUDIO_CENTER + vec3(1.4,-4.4,4.6) - position);
	float key_angle = max(0.0,1.0-dot(direction,key));
	float source = exp(-key_angle/(0.012+roughness*roughness));
	vec3 across = normalize(cross(vec3(0.0,1.0,0.0),bounce));
	vec2 card_uv = vec2(dot(direction,across),dot(direction,cross(bounce,across)));
	card_uv /= vec2(0.66,0.145)+roughness;
	float card = exp(-dot(card_uv,card_uv))*smoothstep(0.1,0.6,dot(direction,bounce));
	float room = 0.11+0.12*max(direction.y,0.0)+0.78*pow(abs(direction.x),3.0);
	return vec3(room) + vec3(9.8,9.6,9.1)*source + reflector*vec3(8.5,8.8,8.4)*card;
}

vec3 opaque_malachite(vec3 p, vec3 normal, vec3 ray, vec3 key, float polish, mat4 pose) {
	float diffuse = 0.52 + 0.66*max(dot(normal,key),0.0) + 0.13*max((world_rotation*normal).y,0.0);
	float cosine = clamp(-dot(ray,normal),0.0,1.0);
	float fresnel = 0.074 + 0.926*pow(1.0-cosine,5.0);
	vec3 room = cabochon_studio((pose*vec4(p,1.0)).xyz,world_rotation*reflect(ray,normal),
			mix(0.17,0.03,polish),1.0);
	return malachite_albedo(p)*diffuse*(1.0-fresnel) + fresnel*room;
}

// Parallel microscopic fibres lie almost across the cut (a five-degree dip).
// Their cylindrical surfaces
// return light when the two refracted directions cancel along that axis.
vec3 chatoyant_return(vec3 p, vec3 normal, vec3 ray, vec3 key, float polish, mat4 pose) {
	float ior = ior_rgb.g;
	vec3 inside_eye = -refract(ray,normal,1.0/ior);
	vec3 inside_key = -refract(-key,normal,1.0/ior);
	const vec3 FIBRE = vec3(0.9962,0.0872,0.0);
	float mismatch = 0.5*dot(inside_eye+inside_key,FIBRE);
	float radius = mix(0.035,0.013,polish);
	float line = exp(-0.5*mismatch*mismatch/(radius*radius));
	float halo = exp(-0.5*mismatch*mismatch/(0.085*0.085));
	float gap;
	float path = max(0.0,back_face(p-0.0003*inside_eye,-inside_eye,gap).w);
	vec3 scatter = vec3(1.25,1.07,0.54);
	vec3 extinction = absorption_rgb + scatter;
	vec3 collected = (1.0-exp(-extinction*path)) * scatter/extinction;
	float lit = max(dot(normal,key),0.0);
	float facing = clamp(-dot(ray,normal),0.0,1.0);
	float surface_f = 0.075 + 0.925*pow(1.0-facing,5.0);
	vec3 ambient = collected * (0.18+0.40*lit+0.18*facing)*(0.78+0.22*facing);
	ambient *= 1.0-0.18*smoothstep(-0.04,0.30,mismatch);
	float core = (1.55*line+0.57*halo)*(0.57+0.43*lit)
			*smoothstep(-0.10,0.34,normal.y)*(1.0-exp(-2.5*path));
	vec3 return_light = core*vec3(1.0,0.94,0.71);
	vec3 room = cabochon_studio((pose*vec4(p,1.0)).xyz,world_rotation*reflect(ray,normal),
			mix(0.23,0.07,polish),0.075);
	return (1.0-surface_f)*(ambient+return_light) + 0.20*surface_f*room;
}
