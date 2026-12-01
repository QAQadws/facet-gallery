shader_type canvas_item;
render_mode unshaded;

uniform sampler2D film : hint_screen_texture, repeat_disable, filter_nearest;
uniform int count = 0;
uniform vec4 spots[2]; // projected focus in pixels, support radius, exposure
uniform vec2 wings[2]; // maximum arm length and vertical/horizontal ratio

vec3 film_color(ivec2 p) {
	return texelFetch(film,clamp(p,ivec2(0),textureSize(film,0)-1),0).rgb;
}

float reflectance(vec3 color) {
	return mix(dot(color,vec3(0.2126,0.7152,0.0722)),max(color.r,max(color.g,color.b)),0.27);
}

float reflected_light(vec2 focus, float radius) {
	ivec2 base = ivec2(floor(focus));
	float reach = 7.05+0.25*radius;
	float weight_sum = 0.0;
	vec3 moments = vec3(0.0);
	vec3 gradient_tensor = vec3(0.0);
	float ridge_flux = 0.0;
	float tint_sum = 0.0;
	for (int y=-8; y<=8; y++) {
		for (int x=-8; x<=8; x++) {
			ivec2 p = base+ivec2(x,y);
			vec2 d = (vec2(p)+0.5-focus)/reach;
			float window = 1.0-dot(d,d);
			if (window <= 0.0) { continue; }
			float w = window*window;
			vec3 color = film_color(p);
			float light = reflectance(color);
			float high = max(color.r,max(color.g,color.b));
			float low = min(color.r,min(color.g,color.b));
			tint_sum += w*smoothstep(0.042,0.090,(high-low)/max(high,0.10));
			float left = reflectance(film_color(p-ivec2(3,0)));
			float right = reflectance(film_color(p+ivec2(3,0)));
			float top = reflectance(film_color(p-ivec2(0,3)));
			float bottom = reflectance(film_color(p+ivec2(0,3)));
			float ridge = max(0.0,light-min(max(left,right),max(top,bottom)));
			ridge_flux += w*ridge*smoothstep(0.07,0.26,light);
			vec2 g = vec2(right-left,bottom-top);
			gradient_tensor += w*vec3(g.x*g.x,g.x*g.y,g.y*g.y);
			moments += w*vec3(light,light*light,light*light*light);
			weight_sum += w;
		}
	}
	moments /= weight_sum;
	gradient_tensor /= weight_sum;
	float variance = max(0.0,moments.y-moments.x*moments.x);
	float deviation = sqrt(variance);
	// A broad reflected facet can span many pixels. The smaller eigenvalue
	// measures contrast in a second direction, excluding a flat field or an
	// edge with one common normal. Subpixel translation preserves this area.
	float axis_difference = length(vec2(gradient_tensor.x-gradient_tensor.z,2.0*gradient_tensor.y));
	float variation = sqrt(max(0.0,0.5*(gradient_tensor.x+gradient_tensor.z-axis_difference)));
	float facet = smoothstep(0.045,0.33,moments.x+0.3*deviation)*smoothstep(0.001,0.023,variation);
	float compact = pow(smoothstep(0.006,0.28,ridge_flux),0.56);
	float reflection = facet+(1.0-facet)*compact;
	// A wide tinted face can return a little light before its first small,
	// bright texel resolves. Neutral surroundings and black receive no base.
	float tinted_face = (tint_sum/weight_sum)*smoothstep(0.045,0.13,moments.x)
			*(1.0-smoothstep(0.65,0.84,moments.x))*(1.0-smoothstep(0.020,0.115,deviation));
	float tint_return = 0.37*smoothstep(0.045,0.20,moments.x);
	// The sign of the third central moment distinguishes newly entering light
	// from a dark facet edge entering an otherwise level coloured reflection.
	float third = moments.z-3.0*moments.x*moments.y+2.0*moments.x*moments.x*moments.x;
	float bright_detail = smoothstep(0.012,0.10,third/max(variance,0.00001))*smoothstep(0.001,0.018,deviation);
	return mix(reflection,tint_return+0.34*reflection*bright_detail,tinted_face);
}
float arm(vec2 d, float span) {
	// The integral of a one-pixel-wide straight ray across one pixel cell.
	float transverse = max(1.0-d.y,0.0);
	float tip = clamp(span+0.5-d.x,0.0,1.0);
	float taper = sqrt(max(0.0,1.0-d.x/(span+0.75)));
	return transverse*tip*taper;
}

float diagonal_cdf(float x) {
	// Distribution of x-y inside a square pixel. Its difference at the two
	// strip edges gives the exact pixel coverage of a 45-degree ray.
	float tail = max(1.0-abs(x),0.0);
	return x < 0.0 ? 0.5*tail*tail : 1.0-0.5*tail*tail;
}

float star(vec2 d, float exposure, vec2 wing) {
	bool opening = wing.x > 10.0;
	float span = wing.x*(opening ? exposure : pow(exposure,0.62));
	float core = max(0.0,1.0-length(d)/mix(0.8,1.85,exposure));
	float horizontal = arm(d,span)*smoothstep(0.03,0.52,exposure);
	float vertical_span = span*(opening ? 0.98 : wing.y);
	float vertical = arm(d.yx,vertical_span)*smoothstep(0.06,0.64,exposure);
	float ink = max(core*smoothstep(0.02,0.56,exposure), horizontal+vertical-horizontal*vertical);
	if (opening) {
		float offset = abs(d.x-d.y);
		float coverage = diagonal_cdf(offset+0.5)-diagonal_cdf(offset-0.5);
		float reach = 8.6*smoothstep(0.35,0.95,exposure);
		float distance_along = (d.x+d.y)*0.5;
		float fade = max(0.0,1.0-distance_along/(reach+0.6));
		ink = max(ink,coverage*fade*0.95*smoothstep(0.28,0.85,exposure));
	}
	return ink;
}

void fragment() {
	vec2 pixel_center = floor(SCREEN_UV/SCREEN_PIXEL_SIZE)+0.5;
	float ink = 0.0;
	for (int i=0; i<count; i++) {
		vec4 spot = spots[i];
		vec2 wing = wings[i];
		vec2 d = abs(pixel_center-spot.xy);
		if (max(d.x,d.y) > wing.x+1.0) { continue; }
		// Only sample the film for pixels that can receive one of the rays.
		if (star(d,spot.w,wing) <= 0.0) { continue; }
		float exposure = spot.w*reflected_light(spot.xy,spot.z);
		ink = max(ink,star(d,exposure,wing));
	}
	if (ink <= 0.0) { discard; }
	COLOR = vec4(1.0,0.985,0.955,ink);
}
