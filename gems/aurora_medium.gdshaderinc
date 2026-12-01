#include "res://gems/aurora_bands.gdshaderinc"

// Interior exposure, secondary mirror contrast, neutral panel core and front reflection.
uniform vec4 aster_lighting = vec4(3.10,2.05,0.49,0.26);
uniform float aster_dark_field = 0.70;

float aster_illumination(vec3 reflected) {
	float key = max(0.0,dot(reflected,normalize(studio_key_dir)));
	float fill = max(0.0,dot(reflected,normalize(STUDIO_FILL_DIR)));
	float rim = max(0.0,dot(reflected,normalize(STUDIO_RIM_DIR)));
	return 0.50 + 1.75*pow(key,3.3) + 0.58*pow(fill,4.0) + 0.80*pow(rim,5.0);
}

vec3 aster_ground_face(vec3 matte,vec3 entry,vec3 eye,vec3 normal) {
	vec3 travel = refract(eye,normal,1.0/ior_rgb.g);
	float gap;
	vec4 rear = back_face(entry+0.00016*travel,travel,gap);
	// The rough lap scatters most incident light. The remaining transmission
	// reveals a muted trace of the same sector that will brighten on polish.
	vec3 tint = aster_band(rear.xyz,travel);
	float scatter = 0.17*exp(-0.36*rear.w);
	return clamp(matte + scatter*(tint-dot(tint,vec3(0.25,0.58,0.17))),0.0,1.0);
}

vec3 aster_return(vec3 entry,vec3 eye,vec3 geometric_normal,vec3 normal,float blur,mat4 model) {
	float index = ior_rgb.g;
	vec3 travel = refract(eye,normal,1.0/index);
	if (dot(travel,geometric_normal) >= -0.0001) {
		normal = geometric_normal;
		travel = refract(eye,normal,1.0/index);
	}
	float gap;
	const float epsilon = 0.00016;
	vec4 pavilion = back_face(entry+epsilon*travel,travel,gap);
	vec3 return_ray = reflect(travel,pavilion.xyz);
	vec3 inside = entry + (pavilion.w+epsilon)*travel;
	vec4 exit_face = back_face(inside+epsilon*return_ray,return_ray,gap);
	vec3 exit_point = inside + (exit_face.w+epsilon)*return_ray;
	// A narrow image of the studio nests inside the broader coloured petal.
	// An additional total reflection brings a deeper sector into that image.
	vec3 outgoing = refract(return_ray,-exit_face.xyz,index);
	float studio = 0.0;
	vec3 tint = aster_band(pavilion.xyz,travel);
	float depth = 0.42*pavilion.w+0.15*exit_face.w;
	if (dot(outgoing,outgoing) > 0.01) {
		vec3 source = studio_radiance((model*vec4(exit_point,1.0)).xyz,world_rotation*outgoing,blur);
		studio = dot(source,vec3(0.25,0.58,0.17));
	} else {
		vec3 inner_ray = reflect(return_ray,exit_face.xyz);
		vec4 inner_face = back_face(exit_point+epsilon*inner_ray,inner_ray,gap);
		vec3 inner_exit = refract(inner_ray,-inner_face.xyz,index);
		if (dot(inner_exit,inner_exit) > 0.01) {
			vec3 point = exit_point + (inner_face.w+epsilon)*inner_ray;
			vec3 source = studio_radiance((model*vec4(point,1.0)).xyz,world_rotation*inner_exit,blur);
			studio = 0.75*dot(source,vec3(0.25,0.58,0.17));
			float echo = studio/(1.4+studio);
			tint = mix(tint,aster_band(exit_face.xyz,return_ray),0.50*echo);
			depth += 0.20*inner_face.w;
		}
	}
	vec3 absorption = exp(-absorption_rgb*depth);
	float light = aster_illumination(world_rotation*return_ray);
	float mirror = studio/(0.9+studio);
	float hot = smoothstep(4.0,16.0,studio);
	vec3 interior = vec3(0.022,0.014,0.077) + absorption*(tint*light*
			(0.43*aster_lighting.x+aster_lighting.y*mirror) + vec3(0.30,0.37,0.43)*aster_lighting.z*hot);
	// Deep paths that see black flags or never escape contribute very little
	// except the indigo host. Their outlines are the projected interior facets.
	float dark = (1.0-smoothstep(0.025,0.22,studio)) * smoothstep(0.32,0.76,pavilion.w)
			* smoothstep(0.25,0.71,dot(return_ray,exit_face.xyz));
	interior = mix(interior,vec3(0.040,0.023,0.13)+0.075*tint,aster_dark_field*dark);

	vec3 world_entry = (model*vec4(entry,1.0)).xyz;
	vec3 reflection = world_rotation*reflect(eye,normal);
	float surface = dot(studio_radiance(world_entry,reflection,blur),vec3(0.25,0.58,0.17));
	float fresnel = dielectric_fresnel(1.0,index,max(0.0,-dot(eye,normal)),max(0.0,-dot(travel,normal)));
	float pin = studio_panel(world_entry,reflection,normalize(studio_key_dir),vec2(2.16,0.65),7.0,blur,100.0);
	pin += studio_panel(world_entry,reflection,normalize(STUDIO_FILL_DIR),vec2(2.10,0.35),6.2,blur,100.0);
	pin += studio_panel(world_entry,reflection,normalize(STUDIO_RIM_DIR),vec2(0.42,1.45),6.8,blur,100.0);
	return (1.0-fresnel)*interior + vec3(fresnel*(aster_lighting.w*surface+14.0*aster_lighting.z*pin));
}
