shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
#include "res://staging/light_path.gdshaderinc"
#include "res://gems/opal_medium.gdshaderinc"
#include "res://gems/aurora_bands.gdshaderinc"

uniform mat3 stone_basis;
uniform vec3 ior_rgb;
uniform float aperture = 2.7;
uniform int grid_width = 28;
uniform float scattering = 0.0;
uniform bool is_opal = false;
varying vec3 spectrum;
varying float beam_energy;
varying vec2 ground_point;

float fresnel(float cosine, float ior) {
	float r = (ior-1.0)/(ior+1.0);
	return r*r + (1.0-r*r)*pow(1.0-clamp(cosine,0.0,1.0),5.0);
}

bool landing(vec2 cell, vec2 source_disk, int band, out vec2 spot, out float power,
		out float distance_out, out vec3 exit_direction, out float mean_scattering) {
	// One equal-power beam per source cell. Use a common grid for the three
	// wavelengths so dispersion comes only from the material's refractive index.
	vec3 axis_x = normalize(cross(to_light, vec3(0.0,0.0,1.0)));
	vec3 axis_y = cross(to_light, axis_x);
	// Sample the source center and its shoulders. The splat integrates the
	// remaining source extent so the floor does not resolve individual beams.
	vec3 source = normalize(to_light + 0.45*SOFTBOX_SLOPE*(source_disk.x*axis_x + source_disk.y*axis_y));
	vec3 target = aperture * (cell.x*axis_x + cell.y*axis_y);
	vec3 origin = to_stone * (target + aperture*source);
	vec3 incoming = normalize(to_stone * -source);
	vec2 span;
	ivec2 faces;
	if (!trace_stock(origin,incoming,span,faces)) { return false; }
	vec3 entry = origin + span.x*incoming;
	vec3 n = stock_normal(entry,faces.x);
	float ior = ior_rgb[band];
	vec3 travel = refract(incoming,n,1.0/ior);
	float energy = 1.0-fresnel(-dot(incoming,n),ior);
	vec3 p = entry;
	float path = 0.0;
	float absorption_depth = 0.0;
	float scatter_depth = 0.0;
	// Diamond's smaller critical angle produces longer total-reflection paths.
	int max_interfaces = ior > 2.0 ? 8 : 3;
	for (int bounce = 0; bounce < max_interfaces; bounce++) {
		vec3 inside = p + 0.0003*travel;
		if (!trace_stock(inside,travel,span,faces)) { return false; }
		path += span.y;
		vec3 midpoint = (inside + travel * (0.5 * span.y)) / stock_radius;
		float sigma_s = is_opal ? opal_scattering_coefficient(midpoint) : scattering;
		float sigma_a = directional_absorption(medium_index,absorption,travel)[band]
				+ (is_opal ? opal_host_absorption(midpoint) : 0.0);
		absorption_depth += sigma_a * span.y;
		scatter_depth += sigma_s * span.y;
		p = inside + span.y*travel;
		n = stock_normal(p,faces.y);
		if (medium_index == 11 && bounce == 0) {
			// Light selected by the layers is redirected into the stone. The
			// complementary part stays in the beam traced toward the plinth.
			energy *= 1.0 - 0.46*aster_band(n,travel)[band];
		}
		vec3 outgoing = refract(travel,-n,ior);
		if (dot(outgoing,outgoing) > 0.01) {
			vec3 exit_point = stone_basis*p + stone_here;
			vec3 outgoing_world = normalize(stone_basis*outgoing);
			if (outgoing_world.y >= -0.04 || exit_point.y <= 0.0) { return false; }
			distance_out = -exit_point.y / outgoing_world.y;
			spot = exit_point.xz + outgoing_world.xz*distance_out;
			exit_direction = outgoing_world;
			energy *= 1.0-fresnel(dot(travel,n),ior);
			power = energy * exp(-absorption_depth - scatter_depth);
			mean_scattering = scatter_depth / max(path, 0.0001);
			return true;
		}
		travel = reflect(travel,n);
	}
	return false;
}

void vertex() {
	int sample_id = INSTANCE_ID / 3;
	int band = INSTANCE_ID % 3;
	vec2 index = vec2(float(sample_id % grid_width), float(sample_id / grid_width));
	vec2 jitter = fract(vec2(index.x*0.7548777+index.y*0.5698403, index.x*0.4301597+index.y*0.2451223)) - 0.5;
	vec2 cell = (index + 0.5 + 0.5*jitter)/float(grid_width) - 0.5;
	float azimuth = 2.39996323*float(sample_id);
	float source_radius = sqrt(fract(dot(index,vec2(0.618034,0.414214))+0.5));
	vec2 source_disk = source_radius*vec2(cos(azimuth),sin(azimuth));
	vec2 spot = vec2(0.0);
	float power = 0.0;
	float distance_out = 0.0;
	float mean_scattering = 0.0;
	vec3 exit_direction = vec3(0.0,-1.0,0.0);
	spectrum = vec3(0.0);
	beam_energy = 0.0;
	VERTEX = vec3(0.0);
	ground_point = vec2(0.0);
	if (landing(cell,source_disk,band,spot,power,distance_out,exit_direction,mean_scattering)) {
		float pitch = aperture/float(grid_width);
		// Source divergence and the finite input cell both broaden this footprint.
		// Normalize area so a broader footprint conserves integrated beam energy.
		float spread = (0.78 + 0.35*mean_scattering)*SOFTBOX_SLOPE*distance_out;
		float radius = sqrt(3.0*pitch*pitch + spread*spread);
		radius = min(radius, 0.60*aperture);
		// Project the beam cross-section obliquely onto the receiver. Grazing
		// rays illuminate a longer ellipse at proportionally lower irradiance.
		float along = radius/max(-exit_direction.y,0.08);
		vec2 axis = normalize(exit_direction.xz + vec2(0.000001,0.0));
		vec2 q = 2.0*UV-1.0;
		ground_point = spot + axis*q.x*along + vec2(-axis.y,axis.x)*q.y*radius;
		VERTEX = vec3(ground_point.x,0.002,ground_point.y);
		spectrum[band] = 1.0;
		beam_energy = power * pitch*pitch/(radius*along);
	}
}

void fragment() {
	vec2 q = 2.0*UV-1.0;
	float r2 = dot(q,q);
	if (r2 >= 1.0 || outside_receiver(ground_point)) { discard; }
	float kernel = (exp(-3.0*r2)-0.049787) * 1.193;
	// Accumulate power as an additive blend weight. A display-color channel
	// would apply its transfer curve separately to each small contribution.
	ALBEDO = spectrum;
	ALPHA = polish * 0.34 * kernel * beam_energy;
}
