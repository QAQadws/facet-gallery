extends Node3D
## The base sits on y = 0. get_slot returns a point on the top surface.

const SURFACE := preload("res://staging/showcase_surface.gdshader")
const GLASS := preload("res://staging/display_glass.gdshader")
const GROUND_SHADOW := preload("res://staging/plinth_shadow.gdshader")
const WIDTH := 8.64
const DEPTH := 7.38
const BASE_TOP := 1.34
const COVER_TOP := 5.17
const STEP_DEPTH := 2.30
const HEIGHTS := [2.97, 2.21, 1.45]

var _cover := Node3D.new()
var _closure := 0.0
var _opaque_blocks: Array[AABB] = []
var _ground_patch := MeshInstance3D.new()
var _ground_mesh := PlaneMesh.new()
var _ground_material := ShaderMaterial.new()
var _last_light := Vector3.ZERO

func get_slot(index: int) -> Vector3:
	# Offset the middle three stones by half a seat so they show between the
	# four stones of the front and back rows when viewed through the glass.
	var row := 0
	var column := clampi(index, 0, 10)
	if column >= 7:
		row = 2
		column -= 7
	elif column >= 4:
		row = 1
		column -= 4
	var center := 1.0 if row == 1 else 1.5
	return Vector3((column - center) * 2.03, HEIGHTS[row], (row - 1) * STEP_DEPTH)

func _ready() -> void:
	var plinth := _surface("e9e7e7", "c7c5c9", "a8a6ac")
	var porcelain := _surface("f7f6f3", "e5e4e1", "cecfd0")
	var ledge := _surface("f4f3ef", "e1dedf", "cbcbce")
	var stroke := _ink(Color("#aaa9b0"))
	_block(self, "Pedestal", Vector3(0.0, BASE_TOP / 2.0, 0.0), Vector3(WIDTH, BASE_TOP, DEPTH), plinth)
	_block(self, "Lip", Vector3(0.0, BASE_TOP + 0.027, 0.0), Vector3(WIDTH - 0.06, 0.054, DEPTH - 0.06), ledge)
	for row in 3:
		var height: float = HEIGHTS[row] - BASE_TOP - 0.054
		var z := (row - 1) * STEP_DEPTH
		_block(self, "Tread%d" % row, Vector3(0.0, HEIGHTS[row] - height * 0.5, z),
			Vector3(WIDTH - 0.38, height, STEP_DEPTH), porcelain)
	# A rebate along the rim locates the removable lid.
	_rim(self, BASE_TOP + 0.057, WIDTH * 0.5 - 0.08, DEPTH * 0.5 - 0.08, 0.011, stroke)
	_make_cast_shadow()
	_make_cover()
	set_cover(_closure)

func _make_cover() -> void:
	_cover.name = "GlassCloche"
	add_child(_cover)
	var glass := ShaderMaterial.new()
	glass.shader = GLASS
	glass.render_priority = 4
	var foot := BASE_TOP + 0.062
	var rx := WIDTH * 0.5 - 0.09
	var rz := DEPTH * 0.5 - 0.09
	_block(_cover, "Glass", Vector3(0.0, (COVER_TOP + foot) / 2.0, 0.0),
		Vector3(rx * 2.0, COVER_TOP - foot, rz * 2.0), glass)
	var seam := _ink(Color("#a5a8b1"))
	_rim(_cover, COVER_TOP, rx, rz, 0.012, seam)
	_rim(_cover, foot, rx, rz, 0.011, seam)
	for x in [-rx, rx]:
		for z in [-rz, rz]:
			_line(_cover, Vector3(x, foot, z), Vector3(x, COVER_TOP, z), 0.011, seam)

## The caller drives easing and can reverse or seek this operation.
func set_cover(value: float) -> void:
	_closure = clampf(value, 0.0, 1.0)
	_cover.visible = _closure > 0.0001
	_cover.position.y = (1.0 - _closure) * 5.5

func _surface(top: String, front: String, side: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("top_color", Color(top))
	material.set_shader_parameter("front_color", Color(front))
	material.set_shader_parameter("side_color", Color(side))
	return material

func _ink(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material

func _block(parent: Node3D, label: String, center: Vector3, size: Vector3, material: Material) -> void:
	if parent == self:
		_opaque_blocks.append(AABB(center - 0.5 * size, size))
	var box := BoxMesh.new()
	box.size = size
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = box
	instance.position = center
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.material_override = material
	parent.add_child(instance)

func _rim(parent: Node3D, y: float, rx: float, rz: float, radius: float, material: Material) -> void:
	for x in [-rx, rx]:
		_line(parent, Vector3(x, y, -rz), Vector3(x, y, rz), radius, material)
	for z in [-rz, rz]:
		_line(parent, Vector3(-rx, y, z), Vector3(rx, y, z), radius, material)

func _line(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var segment := CylinderMesh.new()
	segment.radial_segments = 6
	segment.rings = 0
	segment.height = a.distance_to(b)
	segment.bottom_radius = radius
	segment.top_radius = radius
	var instance := MeshInstance3D.new()
	instance.mesh = segment
	instance.position = (a + b) * 0.5
	instance.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)

func _make_cast_shadow() -> void:
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for box in _opaque_blocks:
		low.append(box.position)
		high.append(box.end)
	_ground_material.shader = GROUND_SHADOW
	_ground_material.render_priority = -9
	_ground_material.set_shader_parameter("box_min", low)
	_ground_material.set_shader_parameter("box_max", high)
	_ground_patch.name = "CastShadow"
	_ground_patch.mesh = _ground_mesh
	_ground_patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground_patch.material_override = _ground_material
	_ground_patch.visible = false
	add_child(_ground_patch)

func set_light_direction(to_light: Vector3) -> void:
	if _last_light.is_equal_approx(to_light):
		return
	_last_light = to_light
	_ground_patch.visible = to_light.y > 0.05
	if not _ground_patch.visible:
		return
	var low := Vector2(INF, INF)
	var high := -low
	var slope := Vector2(to_light.x, to_light.z) / to_light.y
	for box in _opaque_blocks:
		for i in 8:
			var corner := box.get_endpoint(i)
			var landing := Vector2(corner.x, corner.z) - slope * corner.y
			# Bound the softbox projection as well as its central ray. The
			# fragment shader tests which parts of this ground patch are obscured.
			var margin := Vector2.ONE * 0.11 * corner.y / maxf(0.02, to_light.y * (to_light.y - 0.10))
			low = low.min(landing - margin)
			high = high.max(landing + margin)
	var center := (low + high) * 0.5
	_ground_mesh.size = high - low
	_ground_patch.position = Vector3(center.x, 0.004, center.y)
	_ground_material.set_shader_parameter("patch_center", center)
	_ground_material.set_shader_parameter("to_light", to_light)
