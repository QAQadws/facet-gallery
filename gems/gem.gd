extends Node3D
## Roughing passes and final facets clip one ellipsoid. The current boundary
## also supplies the interfaces used to trace internal light paths.

const CUT_SHADER := preload("res://gems/gem.gdshader")
const Recipes := preload("res://gems/cutting_recipes.gd")
const Matte := preload("res://gems/matte_palette.gd")
const RegularCut := preload("res://gems/regular_cuts.gd")
const Media := preload("res://gems/optical_media.gd")
const Catalog := preload("res://exhibit/catalog.gd")
const MAX_STRIKES := 96
const MATTE_UNIFORMS := [&"matte_dark", &"matte_mid", &"matte_light"]
const CAMERA_DIRECTION := Vector3(0.0, 5.15, 8.2)
const START_ANGLES := [0.35, 0.17, 0.26, 0.54, -0.216, 0.38, -0.24, -0.3343, 0.0972, -0.025, 0.035, 0.11]
const TILTS := [0.13, 0.09, 0.18, 0.02, 0.020, -0.29, 0.935, 0.8471, 0.8035, 1.15, 1.12, 1.0]
const ROLLS := [0.035, 0.035, 0.035, 0.035, 0.028, 0.035, 0.035, -0.3254, -0.0428, -0.035, 0.065, -0.04]
const ROUGH_RADII: Array[Vector3] = [
	Vector3(1.04, 1.04, 1.04), Vector3(1.30, 0.74, 1.04),
	Vector3(1.04, 0.86, 0.98), Vector3(1.16, 1.16, 1.16),
	Vector3(1.195, 0.80, 0.93), Vector3(1.23, 1.23, 1.23),
	Vector3(1.27, 0.90, 1.01),
	Vector3(1.43, 0.85, 1.05), Vector3(1.26, 0.88, 1.29),
	Vector3(0.95, 0.81, 1.20), Vector3(0.99, 0.65, 1.29),
	Vector3(1.18, 0.94, 1.28),
]

static func cutting_pose(index: int) -> Vector3:
	return Vector3(TILTS[index], START_ANGLES[index], ROLLS[index])

var specimen := 0
var progress := 0.0
var active_strikes := 0
var tool_planes := PackedVector4Array()
var finished_diagram: RegularCut
var _body: MeshInstance3D
var _cut: ShaderMaterial
var _strike_frames := PackedInt32Array()
var _last_frame := -1
var _key_direction := Vector3(-0.38, 0.82, 0.45).normalized()


func _ready() -> void:
	_body = MeshInstance3D.new()
	_body.name = "CutCrystal"
	_body.mesh = BoxMesh.new()
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cut = ShaderMaterial.new()
	_cut.shader = CUT_SHADER
	_body.material_override = _cut
	add_child(_body)
	_prepare_cuts()


func set_specimen(index: int) -> void:
	var next := clampi(index, 0, ROUGH_RADII.size() - 1)
	if specimen != next:
		specimen = next
		if _cut:
			_prepare_cuts()


func set_key_direction(direction: Vector3) -> void:
	if direction.is_zero_approx():
		return
	_key_direction = direction.normalized()
	if _cut:
		_cut.set_shader_parameter("studio_key_dir", _key_direction)


func set_progress(value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	var polish_at: float = Catalog.POLISH_AT[specimen]
	var duration := Catalog.clip_duration(specimen)
	if value < 0.78:
		set_local_time(remap(value, 0.0, 0.78, 0.0, polish_at))
	else:
		set_local_time(remap(value, 0.78, 1.0, polish_at, duration))


func set_local_time(seconds: float) -> void:
	var polish_at: float = Catalog.POLISH_AT[specimen]
	var duration := Catalog.clip_duration(specimen)
	if seconds < polish_at:
		progress = remap(seconds, 0.0, polish_at, 0.0, 0.78)
	else:
		progress = remap(seconds, polish_at, duration, 0.78, 1.0)
	var frame := floori(seconds * 30.0 + 0.0001)
	if _cut and frame != _last_frame:
		_last_frame = frame
		_cut.set_shader_parameter("local_frame", frame)
		active_strikes = _strike_frames.bsearch(frame, false)
		_cut.set_shader_parameter("active_strikes", active_strikes)


func _prepare_measured_cuts(radius: Vector3, pose: Basis) -> void:
	var inverse_pose := pose.inverse()
	var right := (radius * (inverse_pose * Vector3.RIGHT)).normalized()
	var front := ((inverse_pose * CAMERA_DIRECTION) / radius).normalized()
	var bench := Basis(right, front.cross(right).normalized(), front)
	var first := _to_model_plane(Recipes.BLOWS[specimen][0][1], bench, radius)
	var diagram := finished_diagram
	diagram.build(specimen, radius, pose, Vector3(first.x, first.y, first.z))

	var schedule: Array = []
	var frames := PackedInt32Array()
	var readings := PackedVector4Array()
	for blow: Array in Recipes.BLOWS[specimen]:
		var frame: int = blow[0]
		# One measured impulse may include extra estimates of its hidden rim.
		# The symmetric cutting diagram supplies that rim and its return facets.
		if not frames.is_empty() and frames[-1] == frame:
			continue
		frames.append(frame)
		readings.append(_to_model_plane(blow[1], bench, radius))
		schedule.append([])

	var assigned := PackedByteArray()
	assigned.resize(diagram.planes.size())
	for i in frames.size():
		var measured := readings[i]
		var normal := Vector3(measured.x, measured.y, measured.z)

		var match_index := _closest_face(diagram.planes, assigned, normal)
		var face := diagram.planes[match_index] if match_index >= 0 else Vector4.ZERO
		var axis := Vector3(face.x, face.y, face.z)
		var agreement := normal.dot(axis)
		var tangent := (normal * radius).length()
		var direct := agreement > 0.93 and absf(measured.w - face.w) < tangent * 0.085
		if specimen == 3 and match_index >= 0:
			# Each cleavage of a regular octahedron exposes one of eight equal faces.
			direct = agreement > 0.64
		if direct:
			schedule[i].append(face)
			assigned[match_index] = 1
			continue

		# A roughing blow cannot cross any vertex of the finished stone. Most
		# temporary faces disappear completely when their adjacent laps arrive.
		var offset := maxf(measured.w, diagram.support(normal) + 0.004)
		if offset < tangent - 0.002:
			schedule[i].append(Vector4(normal.x, normal.y, normal.z, offset))
		if match_index >= 0 and agreement > 0.78:
			var lag := maxi(2, roundi(frames.size() * 0.19))
			var pass_index := mini(i + lag, frames.size() - 1)
			schedule[pass_index].append(face)
			assigned[match_index] = 1

	# The hidden pavilion is lapped during the quicker tail of the sequence.
	# Finish the remaining shoulders on the last recorded blows, before polish.
	var remaining: Array[Vector4] = []
	for i in diagram.planes.size():
		if assigned[i] == 0:
			remaining.append(diagram.planes[i])
	var eye := (inverse_pose * CAMERA_DIRECTION).normalized()
	remaining.sort_custom(func(a: Vector4, b: Vector4) -> bool:
		return Vector3(a.x, a.y, a.z).dot(eye) < Vector3(b.x, b.y, b.z).dot(eye))
	var start := frames.bsearch(roundi(frames[-1] * 0.66))
	for i in remaining.size():
		var at := start + roundi(float(i) / maxi(1, remaining.size() - 1) * (frames.size() - 1 - start))
		schedule[at].append(remaining[i])
	for i in frames.size():
		for plane: Vector4 in schedule[i]:
			tool_planes.append(plane)
			_strike_frames.append(frames[i])


func _prepare_cuts() -> void:
	var radius := ROUGH_RADII[specimen]
	var pose := Basis.from_euler(cutting_pose(specimen))
	finished_diagram = RegularCut.new()
	tool_planes.clear()
	_strike_frames.clear()
	if specimen >= 6:
		var diagram := finished_diagram
		diagram.build(specimen, radius, pose, Vector3.UP)
		var passes: Array[PackedInt32Array]
		var frames: Array
		if specimen == 6:
			passes = Recipes.oval_passes(diagram.facet_rows)
			frames = Recipes.OVAL_FRAMES
		else:
			passes = Recipes.indexed_passes(specimen, diagram.facet_rows, diagram.planes)
			frames = Recipes.INDEXED_FRAMES[specimen]
		for beat in passes.size():
			for index in passes[beat]:
				tool_planes.append(diagram.planes[index])
				_strike_frames.append(frames[beat])
	else:
		_prepare_measured_cuts(radius, pose)
	assert(tool_planes.size() <= MAX_STRIKES)
	var times := _strike_frames.duplicate()
	times.resize(MAX_STRIKES)
	tool_planes.resize(MAX_STRIKES)
	_cut.set_shader_parameter("rough_radii", radius)
	_cut.set_shader_parameter("stone", specimen)
	if specimen == 9 or specimen == 10:
		_cut.set_shader_parameter("cabochon_axes", RegularCut.CAT_DOME if specimen == 9 else RegularCut.MALACHITE_DOME)
		_cut.set_shader_parameter("cabochon_taper", 0.0 if specimen == 9 else RegularCut.PEAR_TAPER)
	_cut.set_shader_parameter("rough_planes", tool_planes)
	_cut.set_shader_parameter("strike_frames", times)
	var tones: Array = Matte.COLORS[specimen]
	for i in 3:
		var tone: Color = tones[i]
		_cut.set_shader_parameter(MATTE_UNIFORMS[i], Vector3(tone.r, tone.g, tone.b))
	_cut.set_shader_parameter("ior_rgb", Media.IOR_RGB[specimen])
	_cut.set_shader_parameter("absorption_rgb", Media.ABSORPTION_RGB[specimen])
	_cut.set_shader_parameter("studio_key_dir", _key_direction)
	_cut.set_shader_parameter("lap_axis", pose.inverse() * Vector3(-0.38, 0.82, 0.45).normalized())
	_cut.set_shader_parameter("finish_frame", roundi(Catalog.POLISH_AT[specimen] * 30.0))
	(_body.mesh as BoxMesh).size = radius * 2.04
	_last_frame = -1
	set_progress(progress)


func _closest_face(planes: PackedVector4Array, assigned: PackedByteArray, normal: Vector3) -> int:
	var closest := -1
	var score := -2.0
	for i in planes.size():
		if assigned[i] != 0:
			continue
		var plane := planes[i]
		var cosine := normal.dot(Vector3(plane.x, plane.y, plane.z))
		if cosine > score:
			closest = i
			score = cosine
	return closest


func _to_model_plane(plane: Vector4, bench: Basis, radius: Vector3) -> Vector4:
	var normal := (bench * Vector3(plane.x, plane.y, plane.z)) / radius
	return Vector4(normal.x, normal.y, normal.z, plane.w) / normal.length()
