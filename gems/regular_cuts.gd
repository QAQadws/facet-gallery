extends RefCounted
## Convex cutting diagrams in model space. The same vertices define support
## distances for roughing and the exact planes of the finished material.

var vertices := PackedVector3Array()
var planes := PackedVector4Array()
var facet_rows: Dictionary[StringName, PackedInt32Array] = {}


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
	_oval_face(&"table", table[0], table[3], table[6])
	for i in 10:
		var j := (i + 1) % 10
		var g := top[2 * i]
		var mid := top[2 * i + 1]
		var next := top[2 * j]
		_oval_face(&"stars", table[i], table[j], stars[i])
		_oval_face(&"bezels", table[i], g, stars[i])
		_oval_face(&"halves", g, mid, stars[i])
		_oval_face(&"halves", mid, next, stars[i])
	for i in 20:
		var j := (i + 1) % 20
		_oval_face(&"girdle", top[i], bottom[i], bottom[j])
		var end := keel if rim[i].x + rim[j].x > 0.0 else keel + 1
		_oval_face(&"pavilion", bottom[i], bottom[j], end)
	_oval_face(&"keel", bottom[5], keel, keel + 1)
	_oval_face(&"keel", bottom[15], keel, keel + 1)


func _oval_face(row: StringName, i: int, j: int, k: int) -> void:
	var index := planes.size()
	_face(i, j, k)
	assert(planes.size() == index + 1)
	if not facet_rows.has(row):
		facet_rows[row] = PackedInt32Array()
	facet_rows[row].append(index)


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
