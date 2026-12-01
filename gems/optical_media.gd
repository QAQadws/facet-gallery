extends RefCounted
## Isotropic RGB approximations for a red, green and blue sample of the visible
## spectrum. Birefringent crystals use a single effective index per channel.
## Ruby, emerald, sapphire, fluorite, opal, diamond and beer quartz follow the exhibit order.
const IOR_RGB: Array[Vector3] = [
	Vector3(1.760, 1.769, 1.781),
	Vector3(1.572, 1.580, 1.591),
	Vector3(1.760, 1.769, 1.781),
	Vector3(1.432, 1.435, 1.439),
	Vector3(1.441, 1.450, 1.461),
	Vector3(2.407, 2.424, 2.451),
	Vector3(1.546, 1.550, 1.555),
]

## Absorption in inverse model units. These specimen concentrations are art
## parameters. Transmitted linear radiance is multiplied by exp(-sigma * d).
const ABSORPTION_RGB: Array[Vector3] = [
	Vector3(0.36, 2.65, 1.32),
	Vector3(2.12, 0.57, 1.26),
	Vector3(2.45, 1.67, 0.35),
	Vector3(0.77, 1.68, 0.38),
	Vector3(0.56, 0.41, 0.32),
	Vector3(0.013, 0.010, 0.008),
	Vector3(0.65, 1.12, 3.55),
]
