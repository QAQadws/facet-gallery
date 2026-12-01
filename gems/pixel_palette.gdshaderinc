// One display palette for the whole collection. The incoming sRGB value
// already contains the result of the optical calculation.
const uint PIXEL_INKS[] = {
	0x0b0912u, 0x252430u, 0x454557u, 0x596078u, 0x747d96u,
	0x8b9db7u, 0xa9b6cbu, 0xc5d5dfu, 0xe5edf0u, 0xfffcffu,
	0x4c414cu, 0x827884u, 0xa49aa4u,
	0x192b25u, 0x496759u,
	0x310d22u, 0x550533u, 0x85092fu, 0xa70a3cu, 0xeb3149u,
	0x953656u, 0xb85458u, 0xfe5772u, 0xe9789cu, 0xf4b6c1u, 0xfd6a3bu, 0xff983fu,
	0xffc45cu, 0xffeca7u, 0xfff3dbu,
	0x07170eu, 0x093721u, 0x16693du, 0x2aa65eu, 0x53f190u,
	0x9af76bu, 0xb4fbdeu, 0xf2fee0u, 0x2d8e8bu, 0x61c6c5u,
	0x090d2fu, 0x0d1750u, 0x1e3698u, 0x3564d6u, 0x5298fbu,
	0xace1ffu, 0xeef6ffu, 0x241037u, 0x4c2283u, 0x733f9eu,
	0xb570f3u, 0xce9ef6u, 0xefdfffu
};

vec3 display_coordinates(vec3 rgb) {
	float luma = dot(rgb, vec3(0.28, 0.57, 0.15));
	return vec3(luma * 1.65, (rgb.r-rgb.g)*0.65, (rgb.b-luma)*0.90);
}

vec3 pixel_ink(vec3 color) {
	vec3 target = display_coordinates(clamp(color, 0.0, 1.0));
	vec3 ink = vec3(0.0);
	float nearest = 10.0;
	for (int i = 0; i < PIXEL_INKS.length(); i++) {
		uint packed = PIXEL_INKS[i];
		vec3 rgb = vec3(float(packed >> 16u), float((packed >> 8u) & 255u), float(packed & 255u)) / 255.0;
		vec3 delta = display_coordinates(rgb) - target;
		float d = dot(delta,delta);
		if (d < nearest) {
			nearest = d;
			ink = rgb;
		}
	}
	return ink;
}
