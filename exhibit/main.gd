extends Control

const Catalog := preload("res://exhibit/catalog.gd")
const Gem := preload("res://gems/gem.gd")
const Shadow := preload("res://staging/gem_shadow.gd")
const Showcase := preload("res://staging/showcase.gd")
const Glints := preload("res://exhibit/glints.gd")
const ExhibitAudio := preload("res://audio/exhibit_audio.gd")
const GalleryControls := preload("res://exhibit/gallery_controls.gd")
const HOVER_AMPLITUDE := 0.315
const HOVER_ANGULAR_SPEED := TAU / 3.0
const MIN_LIGHT_HEIGHT := sin(deg_to_rad(30.0))
const MAX_LIGHT_HEIGHT := sin(deg_to_rad(82.0))
const LIGHT_RIM_EPSILON := 0.0005

@onready var studio: Node3D = $Picture/Film/Studio
@onready var camera: Camera3D = $Picture/Film/Studio/Camera
@onready var key_light: DirectionalLight3D = $Picture/Film/Studio/KeyLight
@onready var _studio_light_rotation := key_light.rotation
@onready var hud = $LabelsAndControls
@onready var picture: TextureRect = $Picture
@onready var film: SubViewport = $Picture/Film

var single := Node3D.new()
var sample := Gem.new()
var gallery_ui := GalleryControls.new()
var shadow := Shadow.new()
var showcase := Showcase.new()
var highlights := Glints.new()
var sound := ExhibitAudio.new()
var collection: Array[Node3D] = []
var display_shadows: Array[Shadow] = []
var _rest_heights := PackedFloat32Array()
var seconds := 0.0
var clip_index := -1
var _clip_positions := PackedFloat64Array()
var playing := true
var audible := true
var film_rotation := Quaternion.IDENTITY
var last_film_pose := Quaternion.IDENTITY
var showcase_yaw := 0.0
var showcase_tilt := 0.0
var last_showcase_yaw := 0.0
var dragging := false
var dragging_light := false
var _light_depth_sign := 1.0
var scrubbing := false
var _key_direction := Vector3.ZERO
var in_gallery: bool:
	get: return clip_index < 0
var exhibit_index := 0
var gallery_rotating := false
var gallery_rotation := Quaternion.IDENTITY
var gallery_time := 0.0
var gallery_glint_time := 0.0
var gallery_hover_phase := 0.0

func _ready() -> void:
	_clip_positions.resize(Catalog.CLIP_DURATIONS.size())
	studio.add_child(single)
	single.add_child(sample)
	single.add_child(shadow)
	studio.add_child(showcase)
	for index in Catalog.EXHIBIT_COUNT:
		var stone := Gem.new()
		showcase.add_child(stone)
		stone.set_specimen(index)
		stone.set_progress(1.0)
		stone.scale = Vector3.ONE * 0.78
		# The two flat-bottomed cabochons rest on their bases. Tilt the other
		# specimens slightly to show the pavilion, then seat the lowest vertex.
		if index != 9 and index != 10:
			# The star crown faces the camera through the cloche's closing orbit.
			var tilt := 0.80 if index == 11 else 0.23
			stone.rotation = Vector3(tilt, 0, 0.10 * sin(index))
		var local_down := stone.basis.transposed() * Vector3.DOWN
		_rest_heights.append(stone.finished_diagram.support(local_down))
		collection.append(stone)
		var caustic := Shadow.new()
		showcase.add_child(caustic)
		var slot := showcase.get_slot(index)
		var width := Showcase.WIDTH - 0.38
		caustic.set_receiver(slot.y, Rect2(-0.5 * width, slot.z - 0.5 * Showcase.STEP_DEPTH, width, Showcase.STEP_DEPTH))
		caustic.set_specimen(index)
		caustic.set_stock(Gem.ROUGH_RADII[index], stone.tool_planes)
		caustic.set_polish(1.0)
		display_shadows.append(caustic)
	$Picture/Film.add_child(highlights)
	add_child(sound)
	gallery_ui.name = "GalleryUI"
	add_child(gallery_ui)
	gallery_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gallery_ui.select_specimen.connect(show_exhibit)
	gallery_ui.watch_film.connect(open_film)
	gallery_ui.watch_showcase.connect(open_showcase)
	gallery_ui.toggle_rotation.connect(_toggle_rotation)
	gallery_ui.resized.connect(_layout_picture.call_deferred)
	resized.connect(_layout_picture.call_deferred)
	get_window().focus_exited.connect(_end_drag)
	hud.open_gallery.connect(open_gallery)
	hud.toggle_play.connect(_toggle_play)
	hud.toggle_sound.connect(_toggle_sound)
	hud.seek_requested.connect(seek)
	hud.scrub_changed.connect(_set_scrubbing)
	open_gallery()

func _process(delta: float) -> void:
	if in_gallery:
		gallery_glint_time += delta
		gallery_hover_phase = fmod(gallery_hover_phase + delta * HOVER_ANGULAR_SPEED, TAU)
		if gallery_rotating and not dragging:
			gallery_time += delta
			var spin := delta * 0.27 * smoothstep(0.7, 1.7, gallery_time)
			gallery_rotation = (Quaternion(Vector3.UP, spin) * gallery_rotation).normalized()
	elif playing and not scrubbing:
		var duration := Catalog.clip_duration(clip_index)
		seconds = minf(seconds + delta, duration)
		if seconds >= duration:
			playing = false
			hud.show_controls()
	_present()

func seek(to_seconds: float) -> void:
	if in_gallery:
		open_film()
	var duration := Catalog.clip_duration(clip_index)
	seconds = clampf(to_seconds, 0.0, duration)
	if seconds >= duration and not scrubbing:
		playing = false
		hud.show_controls()
	_present()

func _set_scrubbing(active: bool) -> void:
	scrubbing = active
	if in_gallery:
		return
	if not active and seconds >= Catalog.clip_duration(clip_index):
		playing = false
	sound.sync(clip_index, seconds, playing and not active, audible)

func open_gallery() -> void:
	show_exhibit(exhibit_index, false)

func show_exhibit(index: int, reset_view := true) -> void:
	if index < 0 or index >= Catalog.EXHIBIT_COUNT:
		return
	if index != exhibit_index:
		gallery_glint_time = 0.0
	if reset_view or index != exhibit_index:
		gallery_rotation = Quaternion.IDENTITY
		gallery_time = 0.0
	if not in_gallery:
		_clip_positions[clip_index] = seconds
		sound.sync(clip_index, seconds, false, audible)
	exhibit_index = index
	clip_index = -1
	_end_drag()
	scrubbing = false
	showcase.hide()
	single.show()
	sample.set_specimen(index)
	sample.set_progress(1.0)
	shadow.set_specimen(index)
	shadow.set_stock(Gem.ROUGH_RADII[index], sample.tool_planes)
	shadow.set_polish(1.0)
	hud.hide()
	gallery_ui.show()
	gallery_ui.present_specimen(index, gallery_rotating)
	_layout_picture()
	_present()

func open_film() -> void:
	_open_clip(exhibit_index)

func open_showcase() -> void:
	_open_clip(Catalog.SHOWCASE_INDEX)

func _open_clip(index: int) -> void:
	if not in_gallery:
		_clip_positions[clip_index] = seconds
	clip_index = index
	seconds = _clip_positions[index]
	if seconds >= Catalog.clip_duration(index):
		seconds = 0.0
	playing = true
	scrubbing = false
	_end_drag()
	film_rotation = Quaternion.IDENTITY
	showcase_yaw = 0.0
	showcase_tilt = 0.0
	single.visible = index != Catalog.SHOWCASE_INDEX
	showcase.visible = index == Catalog.SHOWCASE_INDEX
	if single.visible:
		sample.set_specimen(index)
		shadow.set_specimen(index)
		shadow.set_stock(Gem.ROUGH_RADII[index], sample.tool_planes)
	gallery_ui.hide()
	hud.show()
	hud.reset_for_clip()
	_layout_picture()
	_present()

func _toggle_rotation() -> void:
	gallery_rotating = not gallery_rotating
	gallery_ui.present_specimen(exhibit_index, gallery_rotating)

func _layout_picture() -> void:
	var area := Rect2(Vector2.ZERO, size)
	if in_gallery:
		area = gallery_ui.view_rect()
	if area.size.x < 1.0 or area.size.y < 1.0:
		return
	picture.position = area.position
	picture.size = area.size
	# Preserve square art pixels in both orientations. Limit render cost on very wide windows.
	var short_side := 180.0 if in_gallery else 135.0
	var scale_factor := minf(1.0, minf(short_side / minf(area.size.x, area.size.y), 720.0 / maxf(area.size.x, area.size.y)))
	film.size = Vector2i((area.size * scale_factor).round()).maxi(1)

func _frame_camera(min_width: float, min_height: float) -> void:
	# KEEP_WIDTH gives the orthographic projection's horizontal extent.
	camera.size = maxf(min_width, min_height * float(film.size.x) / float(film.size.y))

func _present() -> void:
	var key_direction := key_light.global_basis.z.normalized()
	if not key_direction.is_equal_approx(_key_direction):
		_key_direction = key_direction
		sample.set_key_direction(key_direction)
		for gem in collection:
			gem.set_key_direction(key_direction)
	if in_gallery:
		_present_exhibit()
		return
	if clip_index == Catalog.SHOWCASE_INDEX:
		_present_collection(seconds)
	else:
		_present_sample(seconds)
	hud.present(seconds, clip_index, playing, audible)
	sound.sync(clip_index, seconds, playing and not scrubbing, audible)

func _present_exhibit() -> void:
	sample.position = Vector3(0, 1.57 + HOVER_AMPLITUDE * sin(gallery_hover_phase), 0)
	sample.quaternion = gallery_rotation * Quaternion.from_euler(Gem.cutting_pose(exhibit_index))
	shadow.project_stock(sample.transform, sample.active_strikes, _key_direction)
	_frame_camera(2.92, 3.22)
	var focus := Vector3(0, 1.36, 0)
	camera.position = focus + Vector3(0, 3.6, 9.0)
	camera.look_at(focus)
	highlights.turning(camera, sample, gallery_glint_time)

func _present_sample(t: float) -> void:
	var polish_at: float = Catalog.POLISH_AT[clip_index]
	sample.set_local_time(t)
	var elapsed := t - polish_at
	# Hold the cutting view while the reflections resolve, then ease into the turn.
	var turn_time := maxf(elapsed - 0.40, 0.0)
	var ramp := minf(turn_time, 0.65)
	var spin := ramp * ramp / 1.30 + maxf(turn_time - 0.65, 0.0)
	var pose := Gem.cutting_pose(clip_index)
	var phase := t * HOVER_ANGULAR_SPEED
	var bob := HOVER_AMPLITUDE * sin(phase)
	sample.position = Vector3(-0.205, 1.96 + bob, 0)
	if clip_index == 4:
		pose.y += spin * 0.411
		pose.z += 0.034 * sin(phase) - 0.082 * cos(phase)
	elif clip_index == 5:
		# Keep the shallow crown facing the viewer as the pavilion reflections turn.
		pose.y += 0.29 * spin
		pose.x += 0.08 * sin(spin * 1.45)
		pose.z += 0.09 * sin(spin * 1.12)
	elif clip_index == 6:
		# Show the pavilion in three-quarter view, then turn back toward the table.
		pose.y += 0.78 * sin(spin * 0.78)
		pose.x += 0.14 * sin(spin * 0.95)
	elif clip_index == 7:
		# Rock across the long steps so each one catches the studio card in turn.
		pose.x += 0.32 * sin(spin * 1.12)
		pose.y += 0.50 * sin(spin * 0.77)
	elif clip_index == 8:
		pose.y += 0.72 * sin(spin * 0.88)
		pose.x -= 0.18 * sin(spin * 1.27)
	elif clip_index == 9:
		# A slow roll carries the cat's eye across the curved face.
		pose.y += 0.54 * sin(spin * 1.18)
	elif clip_index == 10:
		# Follow the bands around the belly of the drop and back to its point.
		pose.y += 0.93 * sin(spin * 0.78)
		pose.x -= 0.15 * sin(spin * 0.94)
	elif clip_index == 11:
		# Show the radial crown first, rock to the pavilion and return to the star.
		pose.x -= 0.48 * sin(spin * 0.71)
		pose.y += 0.64 * sin(spin * 0.88)
		pose.z += 0.14 * sin(spin * 1.14)
	else:
		pose.y += spin * (0.44 if clip_index == 1 else 0.69)
		pose.x += sin(spin * 1.3) * 0.16
		pose.z += sin(spin * 1.35) * 0.09
	var authored_pose := Quaternion.from_euler(pose)
	if dragging:
		# Keep the viewing angle steady while inspecting or moving the light.
		film_rotation = (film_rotation * last_film_pose * authored_pose.inverse()).normalized()
	last_film_pose = authored_pose
	sample.quaternion = film_rotation * authored_pose
	var shine := smoothstep(-0.02, 0.64, elapsed)
	shadow.project_stock(sample.transform, sample.active_strikes, key_light.basis.z.normalized())
	shadow.set_polish(shine)
	_frame_camera(3.48, 3.65)
	var focus := Vector3(0.06, 1.52, 0.0)
	camera.position = focus + Vector3(0.0, 5.15, 8.2)
	camera.look_at(focus)
	highlights.subject(camera, sample, t, clip_index)

func _present_collection(t: float) -> void:
	showcase.set_light_direction(key_light.basis.z.normalized())
	# The camera passes the front face as the cover descends.
	var authored_yaw := deg_to_rad(lerpf(-36.0, 33.0, smoothstep(2.2, 8.7, t)))
	if dragging:
		showcase_yaw += last_showcase_yaw - authored_yaw
	last_showcase_yaw = authored_yaw
	var yaw := authored_yaw + showcase_yaw
	var arm := Vector2(12.0, 8.9).rotated(showcase_tilt)
	var focus := Vector3.UP * (0.5 * Showcase.COVER_TOP)
	camera.position = focus + Vector3(sin(yaw) * arm.x, arm.y, cos(yaw) * arm.x)
	camera.look_at(focus)
	# Fit the closed case at every azimuth. Using its diagonal keeps the
	# framing steady through the orbit, including on narrow windows.
	var diagonal := Vector2(Showcase.WIDTH, Showcase.DEPTH).length()
	var view_arm := arm.normalized()
	_frame_camera(diagonal + 0.72, Showcase.COVER_TOP * view_arm.x + diagonal * view_arm.y + 0.72)
	showcase.set_cover(smoothstep(110.0 / 30.0, 140.0 / 30.0, t))
	for index in collection.size():
		var stone := collection[index]
		# First contact is frame 22, then every seventh frame (30 fps).
		var landing_frame := 22 + 7 * index
		var landing := landing_frame / 30.0
		var delay := (landing_frame - 16) / 30.0
		var arrival := clampf((t - delay) / (landing - delay), 0.0, 1.0)
		var drop := pow(1.0 - arrival, 2.0) * 5.0
		var settled := maxf(0.0, t - landing)
		var bounce := absf(sin(settled * 13.0)) * exp(-settled * 9.0) * 0.20
		stone.position = showcase.get_slot(index) + Vector3.UP * (_rest_heights[index] + drop + bounce)
		stone.rotation.y = 0.45 * index + 0.23 * t
		stone.visible = t >= delay
		var caustic := display_shadows[index]
		caustic.visible = stone.visible
		if stone.visible:
			caustic.project_stock(stone.transform, stone.active_strikes, key_light.basis.z.normalized())
	highlights.gallery(camera, collection, t)

func _toggle_play() -> void:
	if seconds >= Catalog.clip_duration(clip_index):
		seconds = 0.0
	playing = not playing
	hud.show_controls()
	_present()

func _toggle_sound() -> void:
	audible = not audible
	_present()

func _end_drag() -> void:
	dragging = false
	dragging_light = false

func _drag_view(motion: Vector2) -> void:
	# The orthographic camera's width is displayed across the full picture.
	var travel := motion * (camera.size / picture.size.x)
	if clip_index == Catalog.SHOWCASE_INDEX:
		var orbit := travel / (Showcase.DEPTH * 0.5)
		showcase_yaw -= orbit.x / camera.global_basis.y.y
		showcase_tilt = clampf(showcase_tilt + orbit.y, deg_to_rad(-22), deg_to_rad(28))
		return
	# Screen Y points down. Rotating toward the mouse uses camera right for
	# vertical drags and camera up for horizontal drags, at every stone pose.
	var axis := camera.global_basis.x * travel.y + camera.global_basis.y * travel.x
	if axis.is_zero_approx():
		return
	var turn := Quaternion(axis.normalized(), axis.length())
	if in_gallery:
		gallery_rotation = (turn * gallery_rotation).normalized()
	else:
		film_rotation = (turn * film_rotation).normalized()

func _light_on_height_limit(frame: Basis, target: Vector2, direction: Vector3, height: float) -> Vector3:
	# A constant elevation projects to an ellipse. Slide along its tangent
	# toward the pointer, starting on the side of the dome we already occupy.
	var ring := Vector3(direction.x, 0, direction.z).normalized() * sqrt(1.0 - height * height)
	var to_view := frame.transposed()
	for i in 4:
		var point := to_view * (ring + Vector3.UP * height)
		var tangent := to_view * Vector3.UP.cross(ring)
		var along := Vector2(tangent.x, tangent.y)
		if along.is_zero_approx():
			break
		var angle := (target - Vector2(point.x, point.y)).dot(along) / along.length_squared()
		ring = ring.rotated(Vector3.UP, clampf(angle, -0.25, 0.25))
	return ring + Vector3.UP * height

func _drag_light(motion: Vector2) -> void:
	var frame := camera.global_basis.orthonormalized()
	var to_view := frame.transposed()
	var direction := key_light.global_basis.z.normalized()
	var travel := Vector2(motion.x, -motion.y) * (2.0 / minf(picture.size.x, picture.size.y))
	# Trace long mouse events in short steps so they respect both elevation limits.
	var steps := clampi(ceili(travel.length() / 0.05), 1, 64)
	for i in steps:
		var local := to_view * direction
		if absf(local.z) > LIGHT_RIM_EPSILON:
			_light_depth_sign = signf(local.z)
		var target := Vector2(local.x, local.y) + travel / float(steps)
		var point := target.limit_length(1.0)
		var depth := _light_depth_sign * sqrt(maxf(0.0, 1.0 - point.length_squared()))
		var next := frame * Vector3(point.x, point.y, depth)
		var height := clampf(next.y, MIN_LIGHT_HEIGHT, MAX_LIGHT_HEIGHT)
		if height != next.y:
			next = _light_on_height_limit(frame, target, direction, height)
		direction = next
	key_light.look_at(key_light.global_position - direction, Vector3.UP)

func _input(event: InputEvent) -> void:
	if not is_node_ready():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_G:
				if in_gallery: open_film()
				else: open_gallery()
			KEY_SPACE:
				if in_gallery: _toggle_rotation()
				else: _toggle_play()
			KEY_LEFT, KEY_RIGHT:
				var step := -1 if event.keycode == KEY_LEFT else 1
				if in_gallery: show_exhibit(posmod(exhibit_index + step, Catalog.EXHIBIT_COUNT))
				else:
					seek(seconds + step)
					hud.show_controls()
			KEY_HOME, KEY_END:
				if in_gallery: show_exhibit(0 if event.keycode == KEY_HOME else Catalog.EXHIBIT_COUNT - 1)
				else:
					seek(0.0 if event.keycode == KEY_HOME else Catalog.clip_duration(clip_index))
					hud.show_controls()
			KEY_I:
				if not in_gallery: hud.toggle_notes()
			KEY_H:
				if not in_gallery: hud.toggle_controls()
			KEY_M:
				if not in_gallery: _toggle_sound()
			KEY_R:
				key_light.rotation = _studio_light_rotation
				_present()
			_: return
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var on_ui: bool = gallery_ui.is_over_ui(event.position) if in_gallery else hud.is_over_ui(event.position)
		if event.pressed and picture.get_rect().has_point(event.position) and not on_ui:
			dragging = true
			dragging_light = event.shift_pressed
			if dragging_light and absf(key_light.global_basis.z.dot(camera.global_basis.z)) <= LIGHT_RIM_EPSILON:
				# Regrabbing at the silhouette allows a continuous move onto the far side.
				_light_depth_sign = -_light_depth_sign
			if not in_gallery: hud.show_controls()
		elif not event.pressed:
			_end_drag()
	elif event is InputEventMouseMotion:
		if dragging:
			if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
				_end_drag()
			elif dragging_light:
				_drag_light(event.relative)
			else:
				_drag_view(event.relative)
		elif not in_gallery and get_local_mouse_position().y > size.y * 0.81:
			hud.show_controls()
