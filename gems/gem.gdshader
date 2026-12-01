shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform int stone = 0;
uniform vec3 rough_radii = vec3(1.0);
uniform vec4 rough_planes[96];
uniform vec3 matte_dark = vec3(0.33, 0.02, 0.19);
uniform vec3 matte_mid = vec3(0.65, 0.04, 0.24);
uniform vec3 matte_light = vec3(0.92, 0.19, 0.29);
uniform vec3 lap_axis;
uniform int strike_frames[96];
uniform int active_strikes = 0;
uniform int local_frame = 0;
uniform int finish_frame = 180;

varying vec3 local_pos;
varying flat vec3 local_forward;
varying flat vec3 camera_local;
varying flat mat3 world_rotation;
varying flat mat4 clip_from_local;

void vertex() {
	local_pos = VERTEX;
	mat4 from_view = inverse(MODELVIEW_MATRIX);
	local_forward = normalize(-from_view[2].xyz);
	camera_local = from_view[3].xyz;
	world_rotation = mat3(normalize(MODEL_MATRIX[0].xyz),
			normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	clip_from_local = PROJECTION_MATRIX * MODELVIEW_MATRIX;
}

float hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

vec3 rind_color() {
	if (stone == 0) { return vec3(0.52, 0.43, 0.46); }
	if (stone == 1) { return vec3(0.48, 0.54, 0.48); }
	if (stone == 2) { return vec3(0.49, 0.51, 0.58); }
	if (stone == 3) { return vec3(0.63, 0.60, 0.68); }
	if (stone == 4) { return vec3(0.49, 0.37, 0.28); }
	if (stone == 6) { return vec3(0.62, 0.54, 0.43); }
	if (stone == 7) { return vec3(0.64,0.56,0.62); }
	if (stone == 8) { return vec3(0.45,0.46,0.56); }
	if (stone == 9) { return vec3(0.56,0.52,0.35); }
	if (stone == 10) { return vec3(0.28,0.42,0.35); }
	if (stone == 11) { return vec3(0.45,0.41,0.52); }
	return vec3(0.70, 0.70, 0.73);
}

vec3 body_color() {
	if (stone == 0) { return vec3(0.90, 0.055, 0.27); }
	if (stone == 1) { return vec3(0.13, 0.73, 0.39); }
	if (stone == 2) { return vec3(0.21, 0.36, 0.80); }
	if (stone == 3) { return vec3(0.41, 0.17, 0.64); }
	if (stone == 4) { return vec3(0.84, 0.91, 0.93); }
	if (stone == 6) { return vec3(0.75, 0.59, 0.24); }
	if (stone == 7) { return vec3(0.80,0.60,0.76); }
	if (stone == 8) { return vec3(0.42,0.48,0.75); }
	if (stone == 9) { return vec3(0.61,0.52,0.29); }
	if (stone == 10) { return vec3(0.18,0.43,0.32); }
	if (stone == 11) { return vec3(0.52,0.42,0.75); }
	return vec3(0.64, 0.68, 0.77);
}

vec2 sphere_interval(vec3 start, vec3 ray, vec3 radius) {
	vec3 p = start / radius;
	vec3 d = ray / radius;
	float a = dot(d, d);
	float b = dot(p, d);
	float discriminant = b * b - a * (dot(p, p) - 1.0);
	if (discriminant < 0.0) { return vec2(100.0, -100.0); }
	float span = sqrt(discriminant);
	return vec2(-b-span, -b+span) / a;
}

// Intersect the ray with the whole cut stone, tracking the runner-up face so
// junctions between adjacent facets can catch a narrow highlight.
vec2 cut_interval(vec3 start, vec3 ray, inout vec3 entry_normal,
		inout int face_index, inout float runner_up, vec2 interval) {
	for (int i = 0; i < active_strikes; i++) {
		vec4 plane = rough_planes[i];
		float h = plane.w;
		float facing = dot(ray, plane.xyz);
		float room = h - dot(plane.xyz, start);
		if (abs(facing) < 0.00001) {
			if (room < 0.0) { interval.y = -100.0; }
		} else {
			float t = room / facing;
			if (facing < 0.0) {
				if (t > interval.x) {
					runner_up = interval.x;
					interval.x = t;
					entry_normal = plane.xyz;
					face_index = i;
				} else { runner_up = max(runner_up, t); }
			} else { interval.y = min(interval.y, t); }
		}
	}
	return interval;
}

// The back of a transparent stone is a collection of polygonal mirrors.
// Solving for the actual exit plane makes the bright windows slide, split,
// and disappear at the right edges as the stone turns.
vec4 back_face(vec3 p, vec3 d, out float adjacent_gap) {
	float ellipsoid_exit = max(sphere_interval(p, d, rough_radii).y, 0.0);
	vec3 exit_point = p + ellipsoid_exit * d;
	vec4 hit = vec4(normalize(exit_point / (rough_radii * rough_radii)), ellipsoid_exit);
	float second = 100.0;
	for (int i = 0; i < active_strikes; i++) {
		vec4 plane = rough_planes[i];
		float denom = dot(plane.xyz, d);
		if (denom > 0.0001) {
			float t = (plane.w - dot(plane.xyz, p)) / denom;
			if (t >= -0.00005) {
				t = max(t, 0.0);
				if (t < hit.w) {
					second = hit.w;
					hit = vec4(plane.xyz, t);
				} else { second = min(second,t); }
			}
		}
	}
	adjacent_gap = second - hit.w;
	return hit;
}

// Approximate three visible wavelengths. Values and absorption are shared with
// the transmitted-light calculation on the plinth (see optical_media.gd).
uniform vec3 ior_rgb = vec3(1.760,1.769,1.781);
uniform vec3 absorption_rgb = vec3(0.36,2.65,1.32);
const vec3 STUDIO_CENTER = vec3(0.0,2.1,0.0);
const vec3 STUDIO_FILL_DIR = vec3(0.18,0.13,0.98);
const vec3 STUDIO_RIM_DIR = vec3(0.76,0.40,-0.51);
uniform vec3 studio_key_dir = vec3(-0.373,0.927,0.033);

// A finite rectangular emitter or black flag in world space. Surface and
// internal exit rays see the same room from their respective points.
float studio_panel(vec3 start, vec3 direction, vec3 axis, vec2 half_size,
		float distance_to_card, float roughness, float max_distance) {
	float facing = dot(direction,axis);
	if (facing <= 0.001) { return 0.0; }
	vec3 centre = STUDIO_CENTER + axis*distance_to_card;
	float t = dot(centre-start,axis)/facing;
	if (t <= 0.0 || t >= max_distance) { return 0.0; }
	vec3 reference = abs(axis.y)>0.999 ? vec3(0.0,0.0,1.0) : vec3(0.0,1.0,0.0);
	vec3 u = normalize(cross(reference,axis));
	vec3 hit = start + t*direction-centre;
	vec2 delta = abs(vec2(dot(hit,u),dot(hit,cross(axis,u))))-half_size;
	float width = max(0.002,roughness*t);
	return 1.0-smoothstep(-width,width,max(delta.x,delta.y));
}

vec3 studio_radiance(vec3 start, vec3 direction, float blur) {
	// Linear radiance. Black flags provide a dark field beside the emitters,
	// while the warm tabletop and diffuse ceiling fill the remaining directions.
	float ceiling = smoothstep(-0.12,0.87,direction.y);
	vec3 room = mix(vec3(0.010,0.011,0.016),vec3(0.105,0.12,0.15),ceiling);
	float far_limit = 100000.0;
	vec3 floor_hit = vec3(0.0);
	if (direction.y < -0.0001 && start.y > 0.0) {
		far_limit = -start.y/direction.y;
		floor_hit = start+far_limit*direction;
		vec2 light_pool = floor_hit.xz-vec2(0.72,0.36);
		float lit = 0.33+2.45*exp(-0.26*dot(light_pool,light_pool));
		room = vec3(0.85,0.82,0.78)*lit;
		// Matte black cards flank the white shooting surface off camera.
		vec2 card = abs(floor_hit.xz-vec2(-3.7,0.3))-vec2(2.0,3.8);
		vec2 card_back = abs(floor_hit.xz-vec2(0.9,-4.1))-vec2(2.3,2.3);
		float mask = min(max(card.x,card.y),max(card_back.x,card_back.y));
		float penumbra = max(0.015,blur*far_limit);
		room *= mix(0.027,1.0,smoothstep(-penumbra,penumbra,mask));
	}
	float flag = studio_panel(start,direction,normalize(vec3(-0.69,0.12,0.72)),vec2(3.5,2.3),6.4,blur,far_limit);
	flag = max(flag,studio_panel(start,direction,normalize(vec3(0.35,0.27,-0.89)),vec2(2.3,3.6),6.7,blur,far_limit));
	room *= mix(1.0,0.07,flag);
	if (stone == 6) {
		// Broad, neutral bounce from a diffuse shooting tent. It brightens what
		// the table sees through the pavilion; long paths still absorb the fill.
		float tent_radiance = 0.69 + 0.12 * dot(direction, normalize(studio_key_dir));
		room += vec3(1.0,0.985,0.955) * tent_radiance * mix(1.0,0.55,flag);
	} else if (stone == 7 || stone == 8) {
		float bounce_fill = stone == 7 ? 0.68 : 0.59;
		room += vec3(bounce_fill) * (0.88+0.12*direction.y) * mix(1.0,0.22,flag);
	}
	if (stone == 7 && far_limit < 1000.0) {
		// The long step cut faces a white bounce card with a black strip on it.
		// Adjacent pavilion steps show different parts of the same card.
		float offset = abs(floor_hit.z+2.05-0.15*floor_hit.x);
		float softness = max(0.04,blur*far_limit);
		float ends = 1.0-smoothstep(2.0,3.5,abs(floor_hit.x));
		float paper = ends*(1.0-smoothstep(2.0,5.0,offset));
		float strip = ends*(1.0-smoothstep(0.44-softness,0.44+softness,offset));
		room = mix(room,vec3(1.38,1.34,1.38),0.76*paper);
		room = mix(room,vec3(0.017,0.016,0.019),strip);
	}
	float key = studio_panel(start,direction,normalize(studio_key_dir),vec2(3.10,1.72),7.0,blur,far_limit);
	float rim = studio_panel(start,direction,normalize(STUDIO_RIM_DIR),vec2(0.95,3.05),6.8,blur,far_limit);
	float strip = studio_panel(start,direction,normalize(vec3(-0.81,0.30,-0.51)),vec2(1.12,0.25),6.0,blur,far_limit);
	float fill = studio_panel(start,direction,normalize(STUDIO_FILL_DIR),vec2(4.7,1.25),6.2,blur,far_limit);
	float bounce = studio_panel(start,direction,normalize(vec3(-0.68,0.20,-0.70)),vec2(2.7,1.35),6.85,blur,far_limit);
	vec3 key_radiance = key*vec3(22.5,21.75,20.8);
	vec3 illuminated = room + key_radiance+rim*vec3(17.0,18.1,19.0)+strip*vec3(15.5,15.3,15.1)
			+ fill*vec3(13.4,13.1,12.9)+bounce*vec3(7.5,7.5,7.6);
	if (stone == 4) {
		// A stronger key than fill leaves a readable window in the milky dome.
		// The same exposure reaches both the surface and the colour domains.
		return room + 0.77*key_radiance + 0.37*(illuminated-room-key_radiance);
	}
	// The tent fabric transmits about half the direct softbox radiance.
	if (stone == 6) { return mix(room,illuminated,0.52); }
	if (stone == 7 || stone == 8) { return mix(room,illuminated,stone == 7 ? 0.68 : 0.46); }
	return illuminated;
}

// The matte lap sees broad highlights from those same studio lights.
float softbox(vec3 direction,float blur) {
	vec3 light = studio_radiance(STUDIO_CENTER,direction,blur);
	return smoothstep(0.8,5.2,dot(light,vec3(0.2126,0.7152,0.0722)));
}

// Unpolarised dielectric interface reflectance from the two Snell cosines.
float dielectric_fresnel(float n1,float n2,float c1,float c2) {
	float rs = (n1*c1-n2*c2)/max(0.00001,n1*c1+n2*c2);
	float rp = (n2*c1-n1*c2)/max(0.00001,n2*c1+n1*c2);
	return min(1.0,0.5*(rs*rs+rp*rp));
}

float transmitted_studio(vec3 local_exit,vec3 outgoing,float blur,int band,mat4 world_from_stone) {
	vec3 world_exit=(world_from_stone*vec4(local_exit,1.0)).xyz;
	return studio_radiance(world_exit,world_rotation*outgoing,blur)[band];
}

#include "res://gems/opal.gdshaderinc"
#include "res://gems/directional_absorption.gdshaderinc"
#include "res://gems/cabochon.gdshaderinc"
#include "res://gems/aurora_medium.gdshaderinc"

float trace_wavelength(vec3 entry, vec3 incident, vec3 geometric_normal, vec3 surface_normal,
		int band, float blur, mat4 world_from_stone) {
	float index = ior_rgb[band];
	// One weak single-scattering event represents inclusions. Light reaching
	// it is filtered by its actual path from the primary through the crystal.
	// Diamond is optically clear on this scale.
	float scattering = stone == 5 ? 0.0 : 0.048;
	vec3 travel = refract(incident,surface_normal,1.0/index);
	// A micro-bevel shades over a planar entry. Keep its ray inside the actual
	// stock if the bevel normal diverges excessively at a grazing silhouette.
	if (dot(travel,geometric_normal)>=-0.0001) {
		surface_normal=geometric_normal;
		travel=refract(incident,surface_normal,1.0/index);
	}
	float first_f = dielectric_fresnel(1.0,index,max(0.0,-dot(incident,surface_normal)),
			max(0.0,-dot(travel,surface_normal)));
	vec3 world_entry = (world_from_stone*vec4(entry,1.0)).xyz;
	vec3 reflected = world_rotation*reflect(incident,surface_normal);
	float radiance = first_f*studio_radiance(world_entry,reflected,blur)[band];
	float energy = 1.0-first_f;
	vec3 origin = entry;
	// Spawn the transmitted branch into the studio at every interface and
	// continue tracing its reflected remainder. No light is credited to a ray
	// that stays trapped at the work budget. Absorbed tails terminate early.
	int limit = stone == 5 ? 12 : (stone == 4 ? 5 : 8);
	for (int bounce=0;bounce<12;bounce++) {
		if (bounce>=limit || energy<0.002) { break; }
		float gap;
		const float epsilon = 0.00016;
		vec4 hit = back_face(origin+travel*epsilon,travel,gap);
		float length_in_material = hit.w+epsilon;
		if (hit.w < 0.000001 || length_in_material>6.0) { break; }
		float extinction = directional_absorption(stone,absorption_rgb,travel)[band] + scattering;
		float segment_transmit = exp(-extinction*length_in_material);
		if (stone == 4) {
			opal_segment(origin,travel,length_in_material,band,index,blur,world_from_stone,radiance,energy);
		} else if (bounce == 0 && scattering > 0.0) {
			vec3 midpoint = origin + travel*(0.5*length_in_material);
			vec3 key = transpose(world_rotation)*normalize(studio_key_dir);
			float key_gap;
			vec4 source = back_face(midpoint,key,key_gap);
			float direct = 1.7*exp(-extinction*source.w)*max(0.0,dot(source.xyz,key));
			radiance += energy*(1.0-segment_transmit)*(scattering/extinction)*direct;
		}
		origin += travel*length_in_material;
		if (stone != 4) { energy *= segment_transmit; }
		float c1 = clamp(dot(travel,hit.xyz),0.0,1.0);
		float sin2_out = index*index*(1.0-c1*c1);
		if (sin2_out < 1.0) {
			vec3 outgoing = refract(travel,-hit.xyz,index);
			float f = dielectric_fresnel(index,1.0,c1,sqrt(max(0.0,1.0-sin2_out)));
			float external = transmitted_studio(origin,outgoing,blur,band,world_from_stone);
			radiance += energy*(1.0-f)*external;
			energy *= f;
		}
		// Beyond the critical angle there is no outgoing branch: all remaining
		// energy travels to the next actual facet or ellipsoidal patch.
		travel = reflect(travel,hit.xyz);
	}
	return radiance;
}

vec3 optical_srgb(vec3 linear) {
	// Roll off bright emitters before transferring to the exhibit's palette.
	vec3 shoulder = vec3(0.70)+0.30*(1.0-exp(-max(vec3(0.0),linear-0.70)/0.30));
	linear = min(linear,shoulder);
	return mix(12.92*linear,1.055*pow(linear,vec3(1.0/2.4))-0.055,
			step(vec3(0.0031308),linear));
}

vec3 crystal(vec3 p, vec3 ray, vec3 normal, vec4 bevel, float polish, mat4 world_from_stone) {
	vec3 surface = normal;
	if (stone == 9 || stone == 10) {
		surface = polished_dome_normal(p,normal,polish);
		if (dot(surface,ray) >= 0.0) { surface=normal; }
		vec3 key = transpose(world_rotation)*normalize(studio_key_dir);
		if (stone == 10) { return optical_srgb(opaque_malachite(p,surface,ray,key,polish,world_from_stone)); }
		return optical_srgb(chatoyant_return(p,surface,ray,key,polish,world_from_stone));
	}
	if (stone == 4) {
		// The central cap takes a continuous polish. Out toward the shoulder,
		// each shallow lap still makes a small turn in the reflected softbox.
		vec3 dome=normalize(p/(rough_radii*rough_radii));
		float radius=length(p.xz/rough_radii.xz);
		float crown=mix(0.80,0.35,smoothstep(0.28,0.82,radius));
		float rounded=polish*mix(0.19,crown,smoothstep(-0.66,0.12,normal.y));
		surface=normalize(mix(normal,dome,rounded));
	}
	if (dot(surface,ray)>=0.0) { surface=normal; }
	float blur = mix(0.20,0.012,polish*polish);
	// A subpixel bevel contributes only its share of the pixel's linear light.
	float bevel_fraction = bevel.w*polish;
	int sample_count = bevel_fraction > 0.0 ? 2 : 1;
	vec3 linear = vec3(0.0);
	for (int i=0; i<sample_count; i++) {
		vec3 interface_normal = i == 0 ? surface : bevel.xyz;
		float weight = i == 0 ? 1.0-bevel_fraction : bevel_fraction;
		if (stone == 11) {
			linear += weight*aster_return(p,ray,normal,interface_normal,blur,world_from_stone);
		} else {
			for (int band=0; band<3; band++) {
				linear[band] += weight*trace_wavelength(p,ray,normal,interface_normal,band,blur,world_from_stone);
			}
		}
	}
	return optical_srgb(linear);
}
// Width on each side of a polished junction, measured along the face in model units.
const float FACET_BEVEL_WIDTH = 0.0025;

vec2 edge_pixels(vec3 p, vec3 ray, vec3 normal, vec3 screen_x, vec3 screen_y, out vec4 bevel) {
	// Project one screen pixel onto the current facet. Each other cutting
	// plane gives an edge distance in pixels, invariant under zoom.
	float facing = min(dot(normal,ray),-0.005);
	vec3 dx = screen_x-ray*dot(normal,screen_x)/facing;
	vec3 dy = screen_y-ray*dot(normal,screen_y)/facing;
	vec2 closest = vec2(100.0);
	vec3 neighbor = normal;
	float nearest_jacobian = 1.0;
	for (int i=0; i<active_strikes; i++) {
		vec4 plane = rough_planes[i];
		if (dot(normal,plane.xyz) < 0.9999) {
			float delta = plane.w-dot(plane.xyz,p);
			float jacobian = length(vec2(dot(plane.xyz,dx),dot(plane.xyz,dy)));
			float pixels = max(0.0,delta) / max(jacobian,0.00001);
			if (pixels < closest.x) {
				closest.x = pixels;
				neighbor = plane.xyz;
				nearest_jacobian = jacobian;
			}
			if (dot(plane.xyz,ray)>-0.0001) { closest.y = min(closest.y,pixels); }
		}
	}
	bevel = vec4(normal,0.0);
	float cosine = dot(normal,neighbor);
	if (stone != 4 && cosine < 0.997 && cosine > -0.8) {
		float width_px = FACET_BEVEL_WIDTH*sqrt(max(0.0,1.0-cosine*cosine))/max(nearest_jacobian,0.00001);
		float overlap = min(closest.x+0.5,width_px) - max(closest.x-0.5,0.0);
		if (overlap > 0.0) {
			vec3 rim_normal = normalize(normal + normalize(normal+neighbor));
			if (dot(rim_normal,ray) < 0.0) { bevel = vec4(rim_normal,overlap); }
		}
	}
	return closest;
}


#include "res://gems/pixel_palette.gdshaderinc"

bool outside_stone(vec3 origin, vec3 ray) {
	vec2 span = sphere_interval(origin, ray, rough_radii);
	if (span.y <= span.x) { return true; }
	vec3 unused_normal = vec3(0.0);
	int unused_id = -1;
	float unused_depth = -100.0;
	span = cut_interval(origin, ray, unused_normal, unused_id, unused_depth, span);
	return span.y <= span.x;
}

void fragment() {
	vec3 ray = local_forward;
	if (PROJECTION_MATRIX[3][3] < 0.5) { ray = normalize(local_pos - camera_local); }
	int finish_age = local_frame - finish_frame;
	vec2 sphere_hit = sphere_interval(local_pos, ray, rough_radii);
	vec3 plane_normal = vec3(0.0);
	int face_index = -1;
	float runner_up = -100.0;
	vec2 interval = cut_interval(local_pos, ray, plane_normal, face_index, runner_up, sphere_hit);
	float thickness = interval.y - interval.x;
	float depth_per_pixel = max(length(vec2(dFdx(thickness),dFdy(thickness))), 0.0001);
	vec3 scaled_ray = normalize(ray / rough_radii);
	vec3 closest = local_pos / rough_radii;
	closest -= scaled_ray * dot(scaled_ray, closest);
	float sphere_margin = 1.0 - dot(closest,closest);
	float ellipse_pixels = sphere_margin / max(length(vec2(dFdx(sphere_margin),dFdy(sphere_margin))),0.0001);
	float seam_gap = interval.x - runner_up;
	float seam = 1.0-smoothstep(0.0, clamp(fwidth(seam_gap)*0.8,0.002,0.032),seam_gap);
	vec3 screen_x = dFdx(local_pos);
	vec3 screen_y = dFdy(local_pos);
	if (thickness <= 0.0) { discard; }
	vec3 p = local_pos + ray*interval.x;
	bool facet = face_index >= 0;
	vec3 curved_normal = normalize(p/(rough_radii*rough_radii));
	vec3 n = facet ? plane_normal : curved_normal;
	vec3 world_n = world_rotation*n;
	float day = dot(world_n,normalize(studio_key_dir));
	vec4 bevel;
	vec2 edges = edge_pixels(p, ray, n, screen_x, screen_y, bevel);
	vec3 color = rind_color();
	if (!facet) {
		float tile = hash3(floor(p*6.8 + 0.20*sin(p.zxy*4.2)));
		float value = 0.71 + 0.13*step(-0.08,day) + 0.16*step(0.46,day);
		color *= value - step(0.81,tile)*0.075;
	} else {
		// The rough lap scatters the light. All faces share this diffuse
		// response; each face's normal decides which band of light reaches it.
		color = mix(matte_dark, matte_mid, smoothstep(-0.15,0.23,day));
		color = mix(color, matte_light, smoothstep(0.39,0.79,day));
		color += seam * 0.035;
	}
	if (stone == 10) {
		vec3 layers = optical_srgb(malachite_albedo(p)*(0.62+0.40*max(day,0.0)));
		color = mix(color,layers,facet ? 0.74 : 0.40);
	} else if (stone == 11 && facet && finish_age < 17) {
		color = aster_ground_face(color,p,ray,n);
	}
	// A blow removes the cap in a single frame. Only the freshly exposed face
	// catches the contact light; its plane stays at the same depth afterwards.
	if (facet) {
		if (stone != 4 && stone != 9 && stone != 10) {
			float edge = (1.0 - step(0.52, edges.x)) * max(0.0, day);
			color = mix(color, mix(body_color(), vec3(1.0), 0.45), edge * 0.64);
		}
		int age = local_frame - strike_frames[face_index];
		vec3 flash = mix(vec3(1.0), body_color(), 0.055);
		if (stone == 0) { flash = vec3(1.0, 0.974, 0.862); }
		if (stone == 4) { flash = vec3(1.0); }
		if (age < 2) { color = flash; }
		else if (age == 2) { color = mix(color, flash, 0.43); }
	}
	// The lap first clears high facets, then reaches the shoulder and the
	// last islands of rind. Its contact stays attached to the stone on seek/drag.
	float contact = dot(n, lap_axis) * 0.48 + dot(p / rough_radii, vec3(-0.30, 0.52, 0.21));
	if (stone == 4) { contact = dot(p / rough_radii, vec3(-0.16, -0.86, 0.48)) - 0.20 * n.y; }
	float arrival = mix(5.0, -4.0, smoothstep(-0.86, 0.94, contact));
	float pass_duration = stone == 4 ? 7.0 : 11.0;
	float polish = smoothstep(arrival, arrival + pass_duration, float(finish_age));
	if (!facet && finish_age >= -3) {
		// The thin skin comes off before a clean facet can transmit light.
		vec3 exposed = stone == 4 ? opal_lapped(day) : body_color() * (0.61 + 0.18*day);
		float scoured = smoothstep(-3.0, 2.0, float(finish_age));
		color = mix(color, exposed, scoured);
	}
	if (polish > 0.0) {
		vec3 optical = crystal(p, ray, n, bevel, polish, MODEL_MATRIX);
		float reflection = softbox(world_rotation * reflect(ray, n), mix(0.42, 0.12, polish));
		float satin = 0.25 * 4.0 * polish * (1.0-polish) * reflection;
		color = mix(color, vec3(0.99,0.98,0.95), satin);
		color = mix(color, optical, polish * polish * (2.0 - polish));
	}
	float margin = min(min(ellipse_pixels, edges.y), thickness / depth_per_pixel);
	bool boundary = false;
	if (margin < 3.0) {
		// Ink the last occupied logical pixel. A distance threshold by itself
		// leaves holes along the diagonals of a shallow brilliant.
		boundary = outside_stone(local_pos-screen_x,ray) || outside_stone(local_pos+screen_x,ray)
				|| outside_stone(local_pos-screen_y,ray) || outside_stone(local_pos+screen_y,ray);
	}
	vec3 contour = rind_color()*0.11+vec3(0.012);
	if (stone == 4) { contour = mix(contour, vec3(0.29, 0.34, 0.43), polish); }
	if (boundary) { color = contour; }
	if (facet || polish > 0.0) { color = pixel_ink(color, stone); }
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(max(color,vec3(0.0)),vec3(2.2));
	vec4 clip = clip_from_local * vec4(p,1.0);
	float ndc = clip.z / clip.w;
	DEPTH = CLIP_SPACE_FAR < -0.5 ? ndc*0.5+0.5 : ndc;
}
