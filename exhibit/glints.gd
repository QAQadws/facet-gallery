extends ColorRect
## Lens diffraction from compact highlights on the resolved optical image.
const FILTER := preload("res://exhibit/glints.gdshader")
const Gem := preload("res://gems/gem.gd")
const Catalog := preload("res://exhibit/catalog.gd")
const STUDIO_CENTER := Vector3(0.0, 2.1, 0.0)
const RIM := Vector3(0.76, 0.40, -0.51)
const FILL := Vector3(0.18, 0.13, 0.98)
const STRIP := Vector3(-0.81, 0.30, -0.51)
## Points on the finished solids where the moving lap first uncovers a
## stable studio reflection. Measured over the first fifteen polished frames.
const LAP_HIGHLIGHTS: Array[Vector3] = [
	Vector3(-0.3228, 0.7524, 0.5094), Vector3(-0.62734, 0.31459, 0.68848),
	Vector3(-0.3610, 0.5594, 0.4650), Vector3(-0.65716, 0.03653, 0.66049),
	Vector3(-0.54899, 0.15207, 0.75094), Vector3(0.0450, 0.2327, 0.7917),
	Vector3(-0.35302, 0.37900, 0.37452),
	Vector3(-0.61547, 0.39903, -0.42900), Vector3(-0.59345, 0.29420, -0.06473),
	Vector3(0.07969, 0.63703, -0.17884), Vector3(-0.07866, 0.19317, -0.97911),
	Vector3(-0.38996, 0.39486, -0.30500)]

@onready var _key_light: DirectionalLight3D = get_parent().get_node("Studio/KeyLight")
@onready var _bench_key := _key_light.global_basis.z.normalized()
var _filter := ShaderMaterial.new()
var _spots := PackedVector4Array([Vector4.ZERO, Vector4.ZERO])
var _wings := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_filter.shader = FILTER
	material = _filter

func subject(camera: Camera3D, stone: Gem, t: float, index: int) -> void:
	var age: float = t - Catalog.POLISH_AT[index]
	if age < 0.0:
		visible = false
		return
	if age < 0.60:
		var candidates: Array[Dictionary] = []
		var opening := _envelope(age, 0.20, 0.17, 0.40)
		# Keep the opening flash close to the reflected spot on these smooth domes.
		var pulse := Vector2(opening * 0.73, 12.5) if index == 9 or index == 10 else Vector2(opening, 18.3)
		_add_candidate(candidates, _lap_reflection(camera, stone), pulse)
		_display(candidates)
		return
	turning(camera, stone, age - 0.60)

func turning(camera: Camera3D, stone: Gem, elapsed: float) -> void:
	var candidates: Array[Dictionary] = []
	var primary := _turn_pulse(elapsed, stone.specimen)
	if primary.x > 0.0:
		var first := _reflection(camera, stone, int(primary.z))
		_add_candidate(candidates, first, Vector2(primary.x, primary.y))
	# A second card can cross another facet independently of the first card.
	var secondary := _turn_pulse(elapsed - 0.39, stone.specimen + 11)
	var secondary_exposure := 0.78 * smoothstep(0.35, 1.0, secondary.x)
	if secondary_exposure > 0.0:
		var another := _reflection(camera, stone, int(secondary.z))
		_add_candidate(candidates, another, Vector2(secondary_exposure, secondary.y * 0.76))
	_display(candidates)

func gallery(camera: Camera3D, collection: Array[Node3D], t: float) -> void:
	var candidates: Array[Dictionary] = []
	for stone: Gem in collection:
		if stone.visible:
			var pulse := _turn_pulse(t, stone.specimen + 23)
			var exposure := 0.93 * smoothstep(0.36, 1.0, pulse.x)
			if exposure > 0.0:
				var reflection := _reflection(camera, stone, int(pulse.z))
				_add_candidate(candidates, reflection, Vector2(exposure, pulse.y * 0.73))
	_display(candidates)

func _envelope(t: float, peak: float, rise: float, decay: float) -> float:
	if t < peak:
		return smoothstep(peak - rise, peak, t)
	return 1.0 - smoothstep(peak, peak + decay, t)

func _turn_pulse(age: float, index: int) -> Vector3:
	if age < 0.0:
		return Vector3.ZERO
	# Leave a quiet interval between reflections, even on a brightly lit facet.
	var span := 1.20
	var cell := floori(age / span)
	var seed_a := fposmod(sin(float(cell * 13 + index * 29 + 1) * 2.371) * 943.237, 1.0)
	var seed_b := fposmod(sin(float(cell * 19 + index * 43 + 3) * 0.731) * 131.429, 1.0)
	var peak := lerpf(0.32, 0.61, seed_a) * span
	# The light returns to zero before the next card can take its place.
	var rise := minf(peak, lerpf(0.24, 0.36, seed_b))
	var decay := minf(span - peak, lerpf(0.32, 0.48, seed_a))
	var pulse := _envelope(age - cell * span, peak, rise, decay)
	return Vector3(pulse, lerpf(3.1, 5.2, seed_b), posmod(cell + 3 * index, 4))

func _lap_reflection(camera: Camera3D, stone: Gem) -> Vector4:
	# Attach the polish flash to the stone. Rotating the lamp moves the return
	# along its visible surface; the image still has to contain reflected light.
	var eye := camera.global_basis.z.normalized()
	var basis := stone.global_basis.orthonormalized()
	var bench := (eye + (STUDIO_CENTER + _bench_key * 7.0 - stone.global_position).normalized()).normalized()
	var light := (STUDIO_CENTER + _key_light.global_basis.z.normalized() * 7.0 - stone.global_position).normalized()
	var lamp := (eye + light).normalized()
	var site := LAP_HIGHLIGHTS[stone.specimen].normalized()
	var direction := basis.inverse() * (Quaternion(bench, lamp) * (basis * site))
	var surface := _cut_surface(stone, direction)
	var screen := camera.unproject_position(stone.to_global(Vector3(surface.x, surface.y, surface.z)))
	return Vector4(screen.x, screen.y, 3.5, smoothstep(0.0, 0.24, eye.dot(basis * direction)))

func _reflection(camera: Camera3D, stone: Gem, card_index: int) -> Vector4:
	# Hold the same physical studio card for the entire pulse. Its half-vector
	# intersects the body continuously as the stone, camera or lamp turns.
	var cards: Array[Vector3] = [_key_light.global_basis.z.normalized() * 7.0, RIM.normalized() * 6.8,
		FILL.normalized() * 6.2, STRIP.normalized() * 6.0]
	if stone.specimen == 3:
		# The lower cleavage planes return the bright pool on the shooting table.
		# Use its actual world centre and one point within the lit footprint.
		cards[2] = Vector3(0.72, 0.0, 0.36) - STUDIO_CENTER
		cards[3] = Vector3(-0.10, 0.0, 0.85) - STUDIO_CENTER
	var eye := camera.global_basis.z.normalized()
	var light := (STUDIO_CENTER + cards[card_index] - stone.global_position).normalized()
	var half_direction := stone.global_basis.orthonormalized().inverse() * (eye + light).normalized()
	var surface := _cut_surface(stone, half_direction)
	var screen := camera.unproject_position(stone.to_global(Vector3(surface.x, surface.y, surface.z)))
	var center := camera.unproject_position(stone.global_position)
	var unit_px := center.distance_to(camera.unproject_position(stone.global_position + camera.global_basis.x))
	var scale_px := unit_px * stone.global_basis.get_scale().x
	return Vector4(screen.x, screen.y, clampf(scale_px * 0.15, 2.4, 3.3), smoothstep(0.38, 0.92, surface.w))

func _cut_surface(stone: Gem, direction: Vector3) -> Vector4:
	var rough_distance := 1.0 / (direction / Gem.ROUGH_RADII[stone.specimen]).length()
	var distance := rough_distance
	for i in stone.active_strikes:
		var plane := stone.tool_planes[i]
		var cosine := direction.dot(Vector3(plane.x, plane.y, plane.z))
		if cosine > 0.0 and plane.w < distance * cosine:
			distance = plane.w / cosine
	var point := direction * distance
	# The reflected patch spans neighboring faces as its center crosses an edge.
	const PATCH_WIDTH := 0.04
	var weights := 1.0 - smoothstep(0.0, PATCH_WIDTH, rough_distance - distance)
	var agreement := 0.0
	for i in stone.active_strikes:
		var plane := stone.tool_planes[i]
		var normal := Vector3(plane.x, plane.y, plane.z)
		var cosine := direction.dot(normal)
		if cosine > 0.0:
			var weight := 1.0 - smoothstep(0.0, PATCH_WIDTH, plane.w - point.dot(normal))
			agreement += weight * cosine
			weights += weight
	return Vector4(point.x, point.y, point.z, agreement / maxf(weights, 0.0001))

func _add_candidate(candidates: Array[Dictionary], reflection: Vector4, pulse: Vector2) -> void:
	var strength := pulse.x * reflection.w
	if strength > 0.0:
		var spot := Vector4(reflection.x, reflection.y, reflection.z, strength)
		candidates.append({"spot": spot, "wing": Vector2(pulse.y, 0.81 + 0.12 * strength)})

func _display(candidates: Array[Dictionary]) -> void:
	visible = not candidates.is_empty()
	if not visible:
		return
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.spot.w > b.spot.w)
	var count := mini(candidates.size(), _spots.size())
	var cutoff: float = candidates[count].spot.w if candidates.size() > count else 0.0
	for i in count:
		var spot: Vector4 = candidates[i].spot
		# As a third exhibit competes for a slot, fade at the crossover.
		spot.w *= smoothstep(0.0, 0.18, spot.w - cutoff)
		_spots[i] = spot
		_wings[i] = candidates[i].wing
	_filter.set_shader_parameter("count", count)
	_filter.set_shader_parameter("spots", _spots)
	_filter.set_shader_parameter("wings", _wings)
