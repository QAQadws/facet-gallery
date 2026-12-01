extends RefCounted
## Isotropic RGB approximations for a red, green and blue sample of the visible
## spectrum. Birefringent crystals use a single effective index per channel.
## Entries follow the specimen order in the exhibit catalog.
const IOR_RGB: Array[Vector3] = [
	Vector3(1.760, 1.769, 1.781),
	Vector3(1.572, 1.580, 1.591),
	Vector3(1.760, 1.769, 1.781),
	Vector3(1.432, 1.435, 1.439),
	Vector3(1.441, 1.450, 1.461),
	Vector3(2.407, 2.424, 2.451),
	Vector3(1.546, 1.550, 1.555),
	Vector3(1.659, 1.666, 1.677), # Kunzite
	Vector3(1.688, 1.695, 1.708), # Tanzanite
	Vector3(1.745, 1.752, 1.764), # Olive cat's-eye cabochon
	Vector3(1.78, 1.81, 1.85), # Effective polished malachite interface
	Vector3(1.727, 1.742, 1.766), # Imaginary layered aurora crystal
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
	Vector3(0.32, 0.78, 0.37),
	Vector3(1.67, 1.00, 0.24),
	Vector3(0.82, 1.05, 3.60),
	Vector3(80.0, 80.0, 80.0),
	Vector3(0.74, 0.99, 0.43),
]
