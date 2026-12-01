extends Node3D
## Receives the current polished or opaque solid on a horizontal studio surface.

const UMBRA := preload("res://staging/caustic.gdshader")
const PHOTONS := preload("res://staging/photon.gdshader")
const Media := preload("res://gems/optical_media.gd")
const FULL_GRID := 33
const DISPLAY_GRID := 19
const RECEIVER_OFFSET := 0.006

static var _meshes: Dictionary[int, MultiMesh] = {}
var _shadow := ShaderMaterial.new()
var _light := ShaderMaterial.new()
var _passes: Array[ShaderMaterial] = [_shadow, _light]
var _photons := MultiMeshInstance3D.new()
var _height := 0.0
var _bounds := Rect2(-100.0, -100.0, 200.0, 200.0)
var _radius := Vector3.ONE
var _polish := 0.0
var _opaque := false

func _ready() -> void:
	_shadow.shader = UMBRA
	_shadow.render_priority = -8
	_light.shader = PHOTONS
	_light.render_priority = -7
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var patch := MeshInstance3D.new()
	patch.name = "Penumbra"
	patch.mesh = plane
	patch.custom_aabb = AABB(Vector3(-5, -0.02, -5), Vector3(10, 0.04, 10))
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.material_override = _shadow
	add_child(patch)
	_photons.name = "TransmittedLight"
	_photons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_photons.material_override = _light
	add_child(_photons)
	_set_grid(FULL_GRID)
	set_polish(0.0)

func _set_grid(width: int) -> void:
	if not _meshes.has(width):
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.mesh = QuadMesh.new()
		mesh.instance_count = width * width * 3
		# Beam vertices move on the GPU. Share the static instances across specimens.
		mesh.custom_aabb = AABB(Vector3(-30, -0.02, -30), Vector3(60, 0.06, 60))
		for index in mesh.instance_count:
			mesh.set_instance_transform(index, Transform3D.IDENTITY)
		_meshes[width] = mesh
	_photons.multimesh = _meshes[width]
	_light.set_shader_parameter("grid_width", width)

func set_receiver(height: float, bounds: Rect2) -> void:
	_height = height
	_bounds = bounds
	_set_grid(DISPLAY_GRID)

func set_specimen(index: int) -> void:
	_opaque = index == 10
	for material in _passes:
		material.set_shader_parameter("absorption", Media.ABSORPTION_RGB[index])
		material.set_shader_parameter("medium_index", index)
	_light.set_shader_parameter("ior_rgb", Media.IOR_RGB[index])
	_light.set_shader_parameter("is_opal", index == 4)
	var scattering := 1.12 if index == 9 else 0.048
	_light.set_shader_parameter("scattering", 0.0 if index == 5 else scattering)
	set_polish(_polish)

func set_polish(value: float) -> void:
	_polish = clampf(value, 0.0, 1.0)
	_photons.visible = not _opaque and _polish > 0.001
	for material in _passes:
		material.set_shader_parameter("polish", _polish)

func set_stock(radius: Vector3, planes: PackedVector4Array) -> void:
	_radius = radius
	for material in _passes:
		material.set_shader_parameter("stock_radius", radius)
		material.set_shader_parameter("stock_planes", planes)

## Pose, receiver and light share studio coordinates. Keep the full basis, which
## includes the display specimens' scale as well as their viewing rotation.
func project_stock(pose: Transform3D, active_strikes: int, to_light: Vector3) -> void:
	var floor_y := _height + RECEIVER_OFFSET
	var drop := (pose.origin.y - floor_y) / to_light.y
	position = pose.origin - to_light * drop
	var offset := Vector2(position.x, position.z)
	var low := _bounds.position - offset
	var high := _bounds.end - offset
	var clip := Vector4(low.x, low.y, high.x, high.y)
	var to_model := pose.basis.inverse()
	var axes := _radius * pose.basis.get_scale().abs()
	var largest_radius := axes[axes.max_axis_index()]
	var aperture := 2.02 * largest_radius
	_shadow.set_shader_parameter("patch_width", 2.1 * (largest_radius + 0.15 * maxf(drop, 0.0)) / to_light.y)
	_light.set_shader_parameter("stone_basis", pose.basis)
	_light.set_shader_parameter("aperture", aperture)
	for material in _passes:
		material.set_shader_parameter("active_strikes", active_strikes)
		material.set_shader_parameter("to_stone", to_model)
		material.set_shader_parameter("stone_here", pose.origin - position)
		material.set_shader_parameter("to_light", to_light)
		material.set_shader_parameter("receiver_bounds", clip)
