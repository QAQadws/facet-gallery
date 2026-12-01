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
	[Color("#765a75"), Color("#ba96b8"), Color("#dec4d8")], # Kunzite
	[Color("#283758"), Color("#596ea9"), Color("#9daada")], # Tanzanite
	[Color("#564830"), Color("#97834b"), Color("#c2ae76")], # Cat's eye
	[Color("#173e32"), Color("#326b50"), Color("#6b9580")], # Malachite
	[Color("#30244f"), Color("#645682"), Color("#ac9bc0")], # Aurora Aster
]
