// The incoming sRGB value already contains the result of the optical calculation.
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

// Additional inks resolve the beer quartz's umber pavilion and straw-gold table.
const uint AMBER_INKS[] = {
	0x291b15u, 0x462718u, 0x694022u, 0x85502au, 0xa86927u,
	0xa97535u, 0xa77d32u, 0xb9923bu, 0xc9a747u, 0xddba61u,
	0xd48e37u, 0xe5a848u, 0xecc979u, 0xcaa563u, 0xc3ab91u, 0xe5d7bcu,
	0x4f443bu, 0x655c50u, 0x897e6eu, 0xa69c8eu
};

// Ordered ramps for the low-chroma body colours and narrow highlights that
// would otherwise fall between the saturated inks of the brilliant cuts.
const uint MINERAL_INKS[] = {
	// Kunzite: wine shadows, cool lilac and rose reflections.
	0x221c28u,0x423344u,0x614b61u,0x7b627cu,0x976f91u,0xb284aau,
	0xc39abcu,0xd4adcdu,0xe4c2dcu,0xeddae9u,0xfceff7u,0x966491u,
	0xb46ca7u,0xd88ec7u,0xf2aee0u,0xf9d1eau,
	// Tanzanite: smoky slate through periwinkle, indigo and violet.
	0x151833u,0x232944u,0x343f67u,0x475985u,0x6276a1u,0x8299c0u,
	0xa8b8d7u,0xd4ddedu,0x242d78u,0x3446a4u,0x4b63bfu,0x7789dau,
	0x454086u,0x6560a7u,0x9388c7u,0xc0b5e2u,
	// Cat's eye: honey-olive host, straw halo and warm white returning light.
	0x35301du,0x473c23u,0x5b4d2au,0x705f32u,0x82713bu,0x948245u,
	0xa59151u,0xb6a263u,0xc5b37au,0xd1c18bu,0xe0d19fu,0xede2b6u,
	0xf6edc9u,0xfff7dcu,0xe9dec7u,0x9a8f64u,
	// Malachite: neighbouring layers of green and soft neutral returns.
	0x042217u,0x073b23u,0x084a2du,0x0d5634u,0x166540u,0x22774cu,
	0x31855au,0x46996bu,0x59a47bu,0x75b398u,0x8abea7u,0xa4c9b7u,
	0x47695cu,0x688779u,0xa7b8adu,0xd8e4dcu
};

// Deep blue-violet anchors and saturated intermediate inks for the layered star cut.
const uint AURORA_INKS[] = {
	0x17152eu,0x292349u,0x34306au,0x47418fu,0x645cbeu,0x8b83e7u,
	0x123651u,0x125976u,0x137d97u,0x15a9b7u,0x30d5d4u,0x8bf0e5u,
	0x602456u,0x963071u,0xc34087u,0xeb5a9bu,0xfe90b1u,0xffc4ccu,
	0xa14b51u,0xd46d55u,0xf79965u,0xffbe76u,0xffdf9cu,0xffedcbu,
	0x986a4cu,0xba8652u,0xd3a35bu,0xeabd78u,0x66e5e6u,0xb9f6f3u,
	0xd74099u,0xfb75b5u,0xffb1d8u,0x526c8du,0x797394u,0x927286u,0xc5a8a0u
};

vec3 display_coordinates(vec3 rgb) {
	float luma = dot(rgb, vec3(0.28, 0.57, 0.15));
	return vec3(luma * 1.65, (rgb.r-rgb.g)*0.65, (rgb.b-luma)*0.90);
}

void compare_ink(uint packed, vec3 target, inout float nearest, inout vec3 ink) {
	vec3 rgb = vec3(float(packed >> 16u), float((packed >> 8u) & 255u), float(packed & 255u)) / 255.0;
	vec3 delta = display_coordinates(rgb) - target;
	float d = dot(delta,delta);
	if (d < nearest) {
		nearest = d;
		ink = rgb;
	}
}

vec3 pixel_ink(vec3 color, int specimen) {
	vec3 target = display_coordinates(clamp(color, 0.0, 1.0));
	vec3 ink = vec3(0.0);
	float nearest = 10.0;
	if (specimen == 7 || specimen == 9 || specimen == 10) {
		compare_ink(PIXEL_INKS[0],target,nearest,ink);
		compare_ink(PIXEL_INKS[9],target,nearest,ink);
		if (specimen == 7) {
			for (int i=10; i<=12; i++) {
				compare_ink(PIXEL_INKS[i],target,nearest,ink);
			}
		}
	} else {
		for (int i = 0; i < PIXEL_INKS.length(); i++) {
			compare_ink(PIXEL_INKS[i],target,nearest,ink);
		}
	}
	if (specimen == 6) {
		for (int i = 0; i < AMBER_INKS.length(); i++) {
			compare_ink(AMBER_INKS[i],target,nearest,ink);
		}
	} else if (specimen >= 7 && specimen <= 10) {
		int first = (specimen-7)*16;
		for (int i = 0; i < 16; i++) {
			compare_ink(MINERAL_INKS[first+i],target,nearest,ink);
		}
	} else if (specimen == 11) {
		for (int i = 0; i < AURORA_INKS.length(); i++) {
			compare_ink(AURORA_INKS[i],target,nearest,ink);
		}
	}
	return ink;
}
