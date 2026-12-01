extends Control

signal toggle_play
signal toggle_sound
signal seek_requested(seconds: float)
signal scrub_changed(active: bool)
signal open_gallery

const Catalog := preload("res://exhibit/catalog.gd")
const INK := Color("#302c31")
const QUIET := Color("#686367")

var face := SystemFont.new()
var title_card := SubViewportContainer.new()
var title := Label.new()
var english := Label.new()
var formula := Label.new()
var rule := ColorRect.new()
var player := Panel.new()
var notes := Panel.new()
var note_title := Label.new()
var note_body := Label.new()
var timer_label := Label.new()
var timeline := HSlider.new()
var play_button: Button
var sound_button: Button
var note_button: Button
var close_notes: Button
var gallery_button: Button
var last_clip := -1
var shown_at := 0.0
var running := true
var manually_hidden := false
var scrubbing := false

func _ready() -> void:
	face.font_names = PackedStringArray(["Microsoft YaHei UI", "Noto Sans CJK SC", "PingFang SC", "DejaVu Sans"])
	var ui_theme := Theme.new()
	ui_theme.default_font = face
	ui_theme.default_font_size = 16
	theme = ui_theme
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_title_card()
	gallery_button = _button(self, "返回展览", 0, 0, 94, 36, func(): open_gallery.emit())
	gallery_button.flat = false
	gallery_button.focus_mode = Control.FOCUS_ALL
	gallery_button.add_theme_stylebox_override("normal", _panel_style())
	_add(self, player, Vector2(18, 807), Vector2(504, 74))
	player.add_theme_stylebox_override("panel", _panel_style())
	play_button = _button(player, "暂停", 12, 7, 65, 35, func(): toggle_play.emit())
	sound_button = _button(player, "声音开", 81, 7, 82, 35, func(): toggle_sound.emit())
	note_button = _button(player, "切面笔记", 170, 7, 108, 35, toggle_notes)
	_label(player, timer_label, Vector2(306, 8), Vector2(178, 34), 17)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	timer_label.add_theme_color_override("font_color", QUIET)
	_add(player, timeline, Vector2(18, 47), Vector2(468, 24))
	timeline.min_value = 0.0
	timeline.step = 0.025
	timeline.focus_mode = Control.FOCUS_NONE
	timeline.add_theme_stylebox_override("slider", _bar(Color("#d4d0cb")))
	timeline.add_theme_stylebox_override("grabber_area", _bar(Color("#756974")))
	timeline.add_theme_stylebox_override("grabber_area_highlight", _bar(INK))
	timeline.add_theme_icon_override("grabber", _knob())
	timeline.add_theme_icon_override("grabber_highlight", _knob())
	timeline.drag_started.connect(_begin_scrub)
	timeline.drag_ended.connect(_end_scrub)
	timeline.value_changed.connect(func(value: float): seek_requested.emit(value))
	_add(self, notes, Vector2(28, 570), Vector2(484, 224))
	notes.add_theme_stylebox_override("panel", _panel_style())
	_label(notes, note_title, Vector2(20, 12), Vector2(350, 39), 22)
	_label(notes, note_body, Vector2(20, 59), Vector2(443, 134), 21)
	note_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	close_notes = _button(notes, "收起", 392, 13, 70, 35, toggle_notes)
	notes.hide()
	shown_at = Time.get_ticks_msec() * 0.001
	resized.connect(_layout)
	_layout()

func _build_title_card() -> void:
	_add(self, title_card, Vector2(34, 64), Vector2(220, 62))
	title_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var view := SubViewport.new()
	view.size = Vector2i(220, 62)
	view.transparent_bg = true
	view.disable_3d = true
	view.gui_disable_input = true
	title_card.add_child(view)
	var ink_font := face.duplicate() as SystemFont
	ink_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	ink_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	ink_font.oversampling = 1.0
	var letters := Control.new()
	view.add_child(letters)
	letters.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label(letters, title, Vector2(0, -2), Vector2(100, 15), 11)
	title.scale = Vector2(2, 2)
	_add(letters, rule, Vector2(0, 25), Vector2(62, 1))
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(letters, english, Vector2(0, 29), Vector2(210, 16), 11)
	_label(letters, formula, Vector2(0, 42), Vector2(210, 17), 11)
	for line: Label in [title, english, formula]:
		line.add_theme_font_override("font", ink_font)

func _rect(item: Control, x: float, y: float, w: float, h: float) -> void:
	item.position = Vector2(roundf(x), roundf(y))
	item.size = Vector2(maxf(1, roundf(w)), maxf(1, roundf(h)))

func _layout() -> void:
	var w := size.x
	var h := size.y
	var pad := clampf(minf(w, h) * 0.035, 10, 25)
	var width := minf(w - 2 * pad, 620)
	var tight := width < 415
	var panel_h := 74.0
	_rect(player, (w - width) / 2, h - pad - panel_h, width, panel_h)
	title_card.position = Vector2(roundf(clampf(w * 0.063, 15, 62)), roundf(clampf(h * 0.067, 18, 66)))
	title_card.scale = Vector2.ONE * clampf(minf(h / 465.0, w / 245.0), 1.0, 2.0)
	_rect(gallery_button, w - pad - 92, pad, 92, 35)
	var button_w := 46.0 if tight else 66.0
	var sound_w := 58.0 if tight else 85.0
	var notes_w := 76.0 if tight else 108.0
	_rect(play_button, 8, 5, button_w, 32)
	_rect(sound_button, 11 + button_w, 5, sound_w, 32)
	_rect(note_button, 14 + button_w + sound_w, 5, notes_w, 32)
	var time_x := 19 + button_w + sound_w + notes_w
	timer_label.add_theme_font_size_override("font_size", 13 if tight else 16)
	for button in [play_button, sound_button, note_button]:
		button.add_theme_font_size_override("font_size", 13 if tight else 16)
	if width < 305:
		_rect(timer_label, width - 108, 38, 96, 28)
		_rect(timeline, 14, 40, width - 132, 24)
	else:
		_rect(timer_label, time_x, 4, width - time_x - 13, 32)
		_rect(timeline, 14, 40, width - 28, 24)
	var note_w := minf(w - 2 * pad, 574)
	var note_h := clampf(h * 0.24, 126, 206)
	_rect(notes, (w - note_w) / 2, maxf(pad, player.position.y - note_h - 9), note_w, note_h)
	_rect(note_title, 14, 9, note_w - 104, 33)
	note_title.add_theme_font_size_override("font_size", 17 if tight else 21)
	_rect(close_notes, note_w - 72, 7, 60, 32)
	_rect(note_body, 15, 49, note_w - 30, note_h - 54)
	note_body.add_theme_font_size_override("font_size", 15 if tight else 18)

func _add(parent: Control, item: Control, pos: Vector2, extent: Vector2) -> void:
	parent.add_child(item)
	item.position = pos
	item.size = extent

func _label(parent: Control, label: Label, pos: Vector2, extent: Vector2, pixels: int) -> void:
	_add(parent, label, pos, extent)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", pixels)

func _button(parent: Control, caption: String, x: int, y: int, w: int, h: int, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	_add(parent, button, Vector2(x, y), Vector2(w, h))
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_color_override("font_color", QUIET)
	button.add_theme_color_override("font_hover_color", Color("#120f14"))
	button.add_theme_color_override("font_pressed_color", Color("#120f14"))
	button.add_theme_stylebox_override("hover", _bar(Color("#e8e3df")))
	button.pressed.connect(action)
	return button

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.967, 0.952, 0.93, 0.97)
	style.border_color = Color("#c4bebb")
	style.set_border_width_all(1)
	style.set_corner_radius_all(9)
	return style

func _bar(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	style.set_corner_radius_all(3)
	return style

func _knob() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([INK, INK, Color(0, 0, 0, 0)])
	gradient.offsets = PackedFloat32Array([0.0, 0.84, 1.0])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 14
	texture.height = 14
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture

func _begin_scrub() -> void:
	scrubbing = true
	scrub_changed.emit(true)

func _end_scrub(_value_changed: bool) -> void:
	if not scrubbing:
		return
	scrubbing = false
	scrub_changed.emit(false)
	show_controls()

func toggle_notes() -> void:
	notes.visible = not notes.visible
	if notes.visible and running:
		toggle_play.emit()
	show_controls()

func show_controls() -> void:
	manually_hidden = false
	shown_at = Time.get_ticks_msec() * 0.001
	player.visible = true

func reset_for_clip() -> void:
	last_clip = -1
	notes.hide()
	if scrubbing:
		scrubbing = false
		scrub_changed.emit(false)
	show_controls()

func toggle_controls() -> void:
	if player.visible:
		manually_hidden = true
		player.hide()
		notes.hide()
	else:
		show_controls()

func is_over_ui(point: Vector2) -> bool:
	return (gallery_button.visible and gallery_button.get_rect().has_point(point)) or (player.visible and player.get_rect().has_point(point)) or (notes.visible and notes.get_rect().has_point(point))

func present(t: float, index: int, playing: bool, audible: bool) -> void:
	running = playing
	gallery_button.visible = not manually_hidden
	var duration := Catalog.clip_duration(index)
	if index != last_clip:
		last_clip = index
		timeline.set_value_no_signal(0.0)
		timeline.max_value = duration
		_title_card(index)
	title.visible_characters = mini(title.text.length(), 1 + int(t * 9))
	english.visible_ratio = clampf((t - 0.12) * 2.8, 0, 1)
	formula.visible_ratio = clampf((t - 0.25) * 2.8, 0, 1)
	rule.scale.x = smoothstep(0.10, 0.50, t)
	play_button.text = "暂停" if playing else ("重播" if t >= duration else "播放")
	sound_button.text = "声音开" if audible else "静音"
	if not scrubbing:
		timeline.set_value_no_signal(t)
	timer_label.text = "%.1f / %.1f 秒" % [t, duration]
	var idle := Time.get_ticks_msec() * 0.001 - shown_at
	if playing and idle > 3.6 and not notes.visible and not scrubbing:
		if not player.get_rect().has_point(get_local_mouse_position()):
			player.hide()
	elif not manually_hidden:
		player.show()

func _title_card(index: int) -> void:
	var ink := Color(Catalog.INKS[index])
	title.text = Catalog.NAMES[index]
	rule.size.x = title.text.length() * 22.0
	rule.color = ink
	var is_specimen := index < Catalog.EXHIBIT_COUNT
	english.visible = is_specimen
	formula.visible = is_specimen
	if is_specimen:
		english.text = Catalog.ENGLISH[index]
		formula.text = Catalog.FORMULAS[index]
		formula.add_theme_color_override("font_color", ink)
	note_button.text = "切面笔记" if is_specimen else "展柜笔记"
	note_title.text = "%s · 观察笔记" % Catalog.NAMES[index]
	note_body.text = Catalog.NOTES[index]
