extends RefCounted

## Dark, midtone and lit diffuse colours shared by every ground face of a mineral.
## Samples are sRGB, in the specimen order used by the exhibit catalog.
const COLORS := [
	[Color("#530531"), Color("#a70a3c"), Color("#eb3149")], # Ruby
	[Color("#083620"), Color("#14683c"), Color("#2aa65e")], # Emerald
	[Color("#0c1750"), Color("#1b3696"), Color("#3564d6")], # Sapphire
	[Color("#4a2282"), Color("#3b5d94"), Color("#2c98a6")], # Fluorite
	[Color("#8a9db5"), Color("#b4c9d9"), Color("#d3e2e8")], # Opal
	[Color("#252936"), Color("#595f6f"), Color("#9ea7bc")], # Diamond
	[Color("#694022"), Color("#a97535"), Color("#caa563")], # Beer quartz
]
