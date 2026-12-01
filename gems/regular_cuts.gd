extends RefCounted
## Convex cutting diagrams in model space. The same vertices define support
## distances for roughing and the exact planes of the finished material.

var vertices := PackedVector3Array()
var planes := PackedVector4Array()
var facet_rows: Dictionary[StringName, PackedInt32Array] = {}

# Local X/Z are the outline radii. Y is the crown height above the waist.
const CAT_DOME := Vector3(0.81, 0.66, 1.07)
const MALACHITE_DOME := Vector3(0.78, 0.42, 1.14)
const PEAR_TAPER := 0.30


func build(index: int, stock: Vector3, bench_pose: Basis, first_normal: Vector3) -> void:
	var orientation := Basis.IDENTITY
	match index:
		0:
			_truncated_icosahedron()
			var closest := Vector3(planes[0].x, planes[0].y, planes[0].z)
			for plane in planes:
				var normal := Vector3(plane.x, plane.y, plane.z)
				if normal.dot(first_normal) > closest.dot(first_normal):
					closest = normal
			orientation = Basis(Quaternion(closest, first_normal))
		1:
			# Successive homothetic clipped rectangles give parallel emerald steps.
			_tiered(_clipped_rectangle(1.18, 0.80, 0.66, 0.45), [
				Vector3(0.62, 0.56, 0), Vector3(0.82, 0.38, 0),
				Vector3(1, 0.09, 0), Vector3(0.99, -0.05, 0),
				Vector3(0.76, -0.36, 0), Vector3(0.39, -0.55, 0)])
		2:
			# An eight-sided cushion has four longer sides and four corner cuts.
			# Staggered crown and pavilion rings split the broad faces into triangles.
			_tiered(_clipped_rectangle(0.91, 0.91, 0.53, 0.53), [
				Vector3(0.58, 0.61, 0), Vector3(0.80, 0.46, PI / 4),
				Vector3(1, 0.08, 0), Vector3(0.985, -0.07, 0),
				Vector3(0.63, -0.47, PI / 4), Vector3(0.20, -0.66, 0)])
		3:
			_octahedron()
			# The upper apex and nearest girdle vertex share a vertical image line.
			orientation = bench_pose.inverse()
		4:
			# Twelve equally spaced meridians on an elliptical cabochon.
			# The last two rings form the bevel and the flat underside.
			_tiered(_ellipse(12, 1.165, 0.915), [
				Vector3(0.23, 0.736, 0), Vector3(0.60, 0.636, 0),
				Vector3(0.88, 0.363, 0), Vector3(1, 0.035, 0),
				Vector3(0.96, -0.275, 0), Vector3(0.73, -0.535, 0),
				Vector3(0.38, -0.674, 0)])
		5:
			_round_brilliant()
		6:
			_oval_mixed()
		7:
			_long_step_cut()
		8:
			_trilliant()
		9:
			_cabochon(CAT_DOME, 0.0, 0.27)
		10:
			_cabochon(MALACHITE_DOME, PEAR_TAPER, 0.20)
		11:
			_aster_crown()
	# Fit every vertex inside the original ellipsoid, including the corners
	# of rectangular cuts. No rounded stock can break a finished plane.
	var largest := 0.0
	for i in vertices.size():
		vertices[i] = orientation * vertices[i]
		largest = maxf(largest, (vertices[i] / stock).length())
	var fit := minf(1.0, 0.995 / largest)
	for i in vertices.size():
		vertices[i] *= fit
	for i in planes.size():
		var plane := planes[i]
		var n := orientation * Vector3(plane.x, plane.y, plane.z)
		planes[i] = Vector4(n.x, n.y, n.z, plane.w * fit)


func support(normal: Vector3) -> float:
	var distance := -INF
	for p in vertices:
		distance = maxf(distance, normal.dot(p))
	return distance


func _truncated_icosahedron() -> void:
	var tips := PackedVector3Array()
	var golden := (1.0 + sqrt(5.0)) / 2.0
	for a: float in [-1.0, 1.0]:
		for b: float in [-golden, golden]:
			tips.append(Vector3(0, a, b).normalized())
			tips.append(Vector3(a, b, 0).normalized())
			tips.append(Vector3(b, 0, a).normalized())
	for a in tips:
		for b in tips:
			if a.dot(b) > 0.40 and a.dot(b) < 0.50:
				vertices.append((2.0 * a + b).normalized() * 0.99)
	for i in tips.size():
		_support_plane(tips[i])
		for j in range(i + 1, tips.size()):
			for k in range(j + 1, tips.size()):
				if minf(tips[i].dot(tips[j]), minf(tips[j].dot(tips[k]), tips[k].dot(tips[i]))) > 0.40:
					_support_plane((tips[i] + tips[j] + tips[k]).normalized())


func _octahedron() -> void:
	for axis in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		vertices.append(axis * 1.13)
		vertices.append(-axis * 1.13)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				_support_plane(Vector3(x, y, z).normalized())


func _round_brilliant() -> void:
	# 1 table + 8 stars + 8 bezels + 16 upper halves + 8 pavilion mains
	# + 16 lower halves. The sixteen girdle vertices and single culet are shared.
	var radius := 1.025
	var table_height := 0.46
	var culet_depth := 0.71
	var table_fraction := 0.55
	var star_fraction := 0.79
	var lower_fraction := 0.59
	var half_sector := PI / 8.0
	# These heights place the off-axis vertices exactly in the bezel/main planes.
	var star_height := table_height * (1.0 - star_fraction * cos(half_sector)) / (1.0 - table_fraction)
	var lower_y := -culet_depth * (1.0 - lower_fraction * cos(half_sector))
	var circle := _ellipse(8, radius, radius)
	var table := _ring(circle, Vector3(table_fraction, table_height, 0))
	var stars := _ring(circle, Vector3(star_fraction, star_height, half_sector))
	var girdle := _ring(_ellipse(16, radius, radius), Vector3(1, 0, 0))
	var lowers := _ring(circle, Vector3(lower_fraction, lower_y, half_sector))
	var culet := vertices.size()
	vertices.append(Vector3.DOWN * culet_depth)
	_support_plane(Vector3.UP)
	for i in 8:
		var j := (i + 1) % 8
		var g := girdle[2 * i]
		var mid := girdle[2 * i + 1]
		var next := girdle[2 * j]
		_face(table[i], table[j], stars[i])
		_face(table[i], g, stars[i])
		_face(g, mid, stars[i])
		_face(mid, next, stars[i])
		_face(culet, g, lowers[i])
		_face(g, mid, lowers[i])
		_face(mid, next, lowers[i])


func _oval_mixed() -> void:
	# Ten crown sectors meet a twenty-sided girdle. The pavilion terminates
	# on a short keel along the long axis, with a separate fan at each end.
	var rx := 1.15
	var rz := 0.84
	var crown := 0.355
	var belt := 0.024
	var depth := 0.72
	var table_fraction := 0.64
	var star_fraction := 0.82
	var star_y := belt + crown * (1.0 - star_fraction * cos(PI / 10)) / (1.0 - table_fraction)
	var rim := _ellipse(20, rx, rz)
	var top := _ring(rim, Vector3(1, belt, 0))
	var bottom := _ring(rim, Vector3(1, -belt, 0))
	var table := PackedInt32Array()
	var stars := PackedInt32Array()
	for i in 10:
		var t := rim[2 * i] * table_fraction
		var s := rim[2 * i + 1] * star_fraction
		table.append(vertices.size())
		vertices.append(Vector3(t.x, belt + crown, t.y))
		stars.append(vertices.size())
		vertices.append(Vector3(s.x, star_y, s.y))
	var keel := vertices.size()
	vertices.append(Vector3(0.31, -depth, 0))
	vertices.append(Vector3(-0.31, -depth, 0))
	_indexed_face(&"table", table[0], table[3], table[6])
	for i in 10:
		var j := (i + 1) % 10
		var g := top[2 * i]
		var mid := top[2 * i + 1]
		var next := top[2 * j]
		_indexed_face(&"stars", table[i], table[j], stars[i])
		_indexed_face(&"bezels", table[i], g, stars[i])
		_indexed_face(&"halves", g, mid, stars[i])
		_indexed_face(&"halves", mid, next, stars[i])
	for i in 20:
		var j := (i + 1) % 20
		_indexed_face(&"girdle", top[i], bottom[i], bottom[j])
		var end := keel if rim[i].x + rim[j].x > 0.0 else keel + 1
		_indexed_face(&"pavilion", bottom[i], bottom[j], end)
	_indexed_face(&"keel", bottom[5], keel, keel + 1)
	_indexed_face(&"keel", bottom[15], keel, keel + 1)


func _indexed_face(row: StringName, i: int, j: int, k: int) -> void:
	var index := planes.size()
	_face(i, j, k)
	assert(planes.size() == index + 1)
	if not facet_rows.has(row):
		facet_rows[row] = PackedInt32Array()
	facet_rows[row].append(index)


func _long_step_cut() -> void:
	# The pavilion narrows much faster across the width than along the length.
	# Its broad parallel facets return the long light and dark bands under the table.
	var levels: Array[Vector3] = [Vector3(0.61, 0.405, 0.61), Vector3(0.76, 0.34, 0.76),
		Vector3(0.90, 0.205, 0.90), Vector3(1.0, 0.035, 1.0), Vector3(0.995, -0.035, 0.995),
		Vector3(0.90, -0.299, 0.84), Vector3(0.685, -0.52, 0.56), Vector3(0.48, -0.65, 0.19)]
	var rows := [&"crown", &"crown", &"crown", &"waist", &"pavilion", &"pavilion", &"pavilion"]
	var rings: Array[PackedInt32Array] = []
	for level in levels:
		var rx := 1.18 * level.x
		var rz := 0.73 * level.z
		# Keep the diagonal corner cuts parallel between successive octagons.
		var outline := _clipped_rectangle(rx, rz, 1.0 - 0.236 * level.z / rx, 0.68)
		rings.append(_ring(outline, Vector3(1, level.y, 0)))
	for i in rows.size():
		var ring := rings[i]
		for j in ring.size():
			_indexed_face(rows[i], ring[j], ring[(j + 1) % ring.size()], rings[i + 1][j])
	_support_plane(Vector3.UP)
	facet_rows[&"table"] = PackedInt32Array([planes.size() - 1])
	_support_plane(Vector3.DOWN)
	facet_rows[&"base"] = PackedInt32Array([planes.size() - 1])


func _trilliant() -> void:
	# Three bowed flanks and small rounded tips retain the triangular table.
	var corners := [Vector2(0, -1.16), Vector2(sqrt(3.0) * 0.58, 0.58), Vector2(-sqrt(3.0) * 0.58, 0.58)]
	var rim := PackedVector2Array()
	for i in 3:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 3]
		var middle := (a + b) * 0.5
		var control := middle + middle.normalized() * 0.42
		for t: float in [0.035, 0.22, 0.50, 0.78, 0.965]:
			var point := a.lerp(control, t).lerp(control.lerp(b, t), t)
			rim.append(Vector2(point.x * 0.92, point.y))
	var mains := PackedVector2Array()
	var stars := PackedVector2Array()
	for i in 3:
		for j in [0, 2, 4]:
			mains.append(rim[5 * i + j])
		for j in [1, 3]:
			stars.append(rim[5 * i + j])
	var table := _ring(mains, Vector3(0.59, 0.405, 0))
	var crown := _ring(stars, Vector3(0.80, 0.31, 0))
	var waist := _ring(rim, Vector3(1, 0.025, 0))
	var belt := _ring(rim, Vector3(0.995, -0.025, 0))
	var lower := _ring(stars, Vector3(0.60, -0.36, 0))
	var culet := vertices.size()
	vertices.append(Vector3.DOWN * 0.69)
	_support_plane(Vector3.UP)
	facet_rows[&"table"] = PackedInt32Array([planes.size() - 1])
	for side in 3:
		var first := 5 * side
		var previous := posmod(first - 1, 15)
		var a := table[3 * side]
		var mid := table[3 * side + 1]
		var b := table[3 * side + 2]
		var left := crown[2 * side]
		var right := crown[2 * side + 1]
		# A pair of stars and a tip bezel flank each bowed side of the table.
		_indexed_face(&"crown", a, mid, left)
		_indexed_face(&"crown", mid, b, right)
		_indexed_face(&"crown", mid, left, right)
		_indexed_face(&"crown", a, table[posmod(3 * side - 1, 9)], waist[first])
		_indexed_face(&"crown", a, left, waist[first])
		_indexed_face(&"crown", b, right, waist[first + 4])
		_indexed_face(&"crown", left, right, waist[first + 2])
		for j in 5:
			var g := first + j
			var next := (g + 1) % 15
			_indexed_face(&"waist", waist[g], waist[next], belt[g])
			if j < 4:
				var wing := 2 * side + (0 if j < 2 else 1)
				_indexed_face(&"crown", waist[g], waist[next], crown[wing])
				_indexed_face(&"pavilion", belt[g], belt[next], lower[wing])
		left = lower[2 * side]
		right = lower[2 * side + 1]
		_indexed_face(&"pavilion", belt[first + 2], left, right)
		_indexed_face(&"pavilion", belt[first], belt[previous], culet)
		_indexed_face(&"pavilion", belt[first], left, culet)
		_indexed_face(&"pavilion", belt[first + 4], right, culet)
		_indexed_face(&"pavilion", left, right, culet)


func _aster_crown() -> void:
	# Eight long kite faces meet a small octagonal table. Each point of the
	# star reaches the girdle, with two small shoulder facets in each gap.
	var rim := _ellipse(16, 1.0, 1.14)
	var tips := PackedVector2Array()
	var gaps := PackedVector2Array()
	var lower := PackedVector2Array()
	for i in 8:
		tips.append(rim[2 * i])
		gaps.append(rim[2 * i + 1])
		# Clip the eight corners of an octagon lightly to keep its silhouette.
		rim[2 * i + 1] *= 0.957
		var angle := TAU * i / 8.0 + 0.25
		lower.append(Vector2(cos(angle), 1.14 * sin(angle)))
	var table_fraction := 0.22
	var shoulder_fraction := 0.64
	var table_y := 0.555
	var belt_y := 0.045
	# Both shoulders on a kite belong to the plane through its inner and outer tips.
	var shoulder_y := belt_y + (table_y - belt_y) * (1.0 - shoulder_fraction * cos(PI / 8.0)) / (1.0 - table_fraction)
	var table := _ring(tips, Vector3(table_fraction, table_y, 0))
	var shoulder := _ring(gaps, Vector3(shoulder_fraction, shoulder_y, 0))
	var top := _ring(rim, Vector3(1, belt_y, 0))
	var bottom := _ring(rim, Vector3(1, -0.035, 0))
	# Offset the pavilion ring from the star. Its mirrors return light along
	# a different azimuth than the crown facets directly above them.
	var mirrors := _ring(lower, Vector3(0.61, -0.45, 0))
	var culet := vertices.size()
	vertices.append(Vector3.DOWN * 0.82)
	_indexed_face(&"table", table[0], table[2], table[4])
	for i in 8:
		var next := (i + 1) % 8
		var tip := 2 * i
		var mid := tip + 1
		var next_tip := 2 * next
		_indexed_face(&"stars", table[i], table[next], shoulder[i])
		_indexed_face(&"kites", table[i], top[tip], shoulder[i])
		_indexed_face(&"wings", shoulder[i], top[tip], top[mid])
		_indexed_face(&"wings", shoulder[i], top[mid], top[next_tip])
		_indexed_face(&"waist", top[tip], bottom[tip], bottom[mid])
		_indexed_face(&"waist", top[mid], bottom[mid], bottom[next_tip])
		_indexed_face(&"pavilion", mirrors[i], bottom[tip], bottom[mid])
		_indexed_face(&"pavilion", mirrors[i], bottom[mid], bottom[next_tip])
		_indexed_face(&"pavilion", mirrors[i], bottom[next_tip], mirrors[next])
		_indexed_face(&"culet", culet, mirrors[i], mirrors[next])


func _cabochon(axes: Vector3, taper: float, heel_depth: float) -> void:
	# The polishing normal uses this same elliptical dome and pear profile.
	# A bevel below the waist meets a flat seat, distinct from the domed crown.
	var outline := _ellipse(16, axes.x, axes.z)
	if taper > 0.0:
		# Two extra meridians round off the narrow nose of the pear.
		for j: int in [1, -1]:
			var angle := -PI * 0.5 + j * PI / 16.0
			outline.insert(13 if j > 0 else 12, Vector2(axes.x * cos(angle), axes.z * sin(angle)))
	for i in outline.size():
		outline[i].x *= 1.0 + taper * outline[i].y / axes.z
	var tip := PackedInt32Array([vertices.size()])
	vertices.append(Vector3.UP * axes.y)
	var last := tip
	var rows := [&"summit", &"crown", &"crown", &"shoulder"]
	for i in rows.size():
		var latitude := deg_to_rad([70.0, 46.0, 23.0, 0.0][i])
		var ring := _ring(outline, Vector3(cos(latitude), axes.y * sin(latitude), 0))
		for j in ring.size():
			var k := (j + 1) % ring.size()
			var upper := last[0] if last.size() == 1 else last[j]
			_indexed_face(rows[i], ring[j], ring[k], upper)
		last = ring
	var seat := _ring(outline, Vector3(0.87, -heel_depth, 0))
	for j in seat.size():
		_indexed_face(&"waist", last[j], last[(j + 1) % seat.size()], seat[j])
	_support_plane(Vector3.DOWN)
	facet_rows[&"base"] = PackedInt32Array([planes.size() - 1])


func _clipped_rectangle(rx: float, rz: float, a: float, b: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(rx, rz * b), Vector2(rx * a, rz), Vector2(-rx * a, rz), Vector2(-rx, rz * b),
		Vector2(-rx, -rz * b), Vector2(-rx * a, -rz), Vector2(rx * a, -rz), Vector2(rx, -rz * b)])


func _ellipse(sides: int, rx: float, rz: float) -> PackedVector2Array:
	var loop := PackedVector2Array()
	for i in sides:
		var angle := TAU * i / sides
		loop.append(Vector2(rx * cos(angle), rz * sin(angle)))
	return loop


func _ring(outline: PackedVector2Array, level: Vector3) -> PackedInt32Array:
	var ring := PackedInt32Array()
	for p in outline:
		var q := p.rotated(level.z) * level.x
		ring.append(vertices.size())
		vertices.append(Vector3(q.x, level.y, q.y))
	return ring


func _tiered(outline: PackedVector2Array, profile: Array) -> void:
	var rings: Array[PackedInt32Array] = []
	for level: Vector3 in profile:
		var band_outline := outline
		if level.z != 0.0:
			# Centre the cushion's star vertices on the mirror axes of the belt.
			var radius := outline[0].length()
			band_outline = _ellipse(outline.size(), radius, radius)
		rings.append(_ring(band_outline, level))
	_support_plane(Vector3.UP)
	_support_plane(Vector3.DOWN)
	for band in range(rings.size() - 1):
		var upper := rings[band]
		var lower := rings[band + 1]
		for i in outline.size():
			var j := (i + 1) % outline.size()
			# Only supporting triangles survive on a staggered ring. Coplanar
			# triangles merge into a single facet on the rectangular step cuts.
			_face(upper[i], upper[j], lower[i])
			_face(upper[i], upper[j], lower[j])
			_face(lower[i], lower[j], upper[i])
			_face(lower[i], lower[j], upper[j])


func _face(i: int, j: int, k: int) -> void:
	var a := vertices[i]
	var n := (vertices[j] - a).cross(vertices[k] - a).normalized()
	if n.dot(a) < 0.0:
		n = -n
	var distance := n.dot(a)
	if distance <= 0.0 or support(n) > distance + 0.0001:
		return
	var equation := Vector4(n.x, n.y, n.z, distance)
	for existing in planes:
		if existing.distance_squared_to(equation) < 0.000001:
			return
	planes.append(equation)


func _support_plane(n: Vector3) -> void:
	planes.append(Vector4(n.x, n.y, n.z, support(n)))
