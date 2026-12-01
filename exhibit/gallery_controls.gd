extends Control
## Exhibition chrome is outside the stone's viewing area. On small windows the
## same catalogue becomes a scrollable overlay, keeping all specimens reachable.
signal select_specimen(index: int)
signal watch_film
signal watch_showcase
signal toggle_rotation

const Catalog := preload("res://exhibit/catalog.gd")
const PAPER := Color("#f3f1e9")
const RAIL := Color("#ebece2")
const INK := Color("#162e28")
const QUIET := Color("#52635a")
const GREEN := Color("#245345")
const RULE := Color("#c6cdc0")
const THUMBNAILS := preload("res://exhibit/specimens.webp")

class CutEmblem extends Control:
	func _draw() -> void:
		var cut := PackedVector2Array([Vector2(3, 8), Vector2(8, 3), Vector2(19, 3), Vector2(24, 8), Vector2(14, 23), Vector2(3, 8)])
		draw_polyline(cut, GREEN, 1.5, true)
		draw_line(Vector2(3, 8), Vector2(24, 8), GREEN, 1.2, true)
		draw_polyline(PackedVector2Array([Vector2(9, 4), Vector2(8, 8), Vector2(14, 22), Vector2(18, 8), Vector2(17, 4)]), GREEN, 1, true)

var face := SystemFont.new()
var heading_face := SystemFont.new()
var latin_face := SystemFont.new()
var header := Panel.new()
var rail := Panel.new()
var footer := Panel.new()
var masthead := Label.new()
var emblem := CutEmblem.new()
var section_name := Label.new()
var showcase_button := Button.new()
var film_button := Button.new()
var menu_button := Button.new()
var rail_heading := Label.new()
var drawer_close := Button.new()
var rail_scroll := ScrollContainer.new()
var rows := VBoxContainer.new()
var entries: Array[Button] = []
var titles: Array[Label] = []
var subtitles: Array[Label] = []
var veil := Button.new()
var specimen_name := Label.new()
var english_name := Label.new()
var cut_name := Label.new()
var note := Label.new()
var rotate_button := Button.new()
var previous := Button.new()
var following := Button.new()
var touch_hint := Label.new()
var chosen := 0
var spinning := false
var menu_open := false
var _built := false
var _view := Rect2()
var _wide := false
var _entry_normal: StyleBoxFlat
var _entry_active: StyleBoxFlat

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.font_names = PackedStringArray(["Microsoft YaHei UI", "PingFang SC", "Noto Sans CJK SC", "Segoe UI"])
	heading_face.font_names = PackedStringArray(["Noto Serif CJK SC", "Songti SC", "SimSun", "Microsoft YaHei"])
	heading_face.font_weight = 650
	latin_face.font_names = PackedStringArray(["Instrument Sans", "Segoe UI", "Arial"])
	var ui_theme := Theme.new()
	ui_theme.default_font = face
	ui_theme.default_font_size = 15
	theme = ui_theme

	_panel(self, header, PAPER)
	header.add_child(emblem)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(header, masthead, 28, INK, heading_face)
	masthead.text = "琢光"
	_label(header, section_name, 14, QUIET)
	section_name.text = "宝石展览"
	_action(header, showcase_button, "查看展柜  ›", func(): watch_showcase.emit())
	_action(self, menu_button, "标本目录  ▾", func(): _open_menu(not menu_open))
	_panel(self, footer, PAPER)
	_label(footer, english_name, 13, QUIET, latin_face)
	_label(footer, specimen_name, 31, INK, heading_face)
	_label(footer, cut_name, 14, GREEN)
	_label(footer, note, 15, QUIET)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_action(footer, film_button, "", func(): watch_film.emit())
	film_button.add_theme_stylebox_override("normal", _style(GREEN, GREEN, 3))
	film_button.add_theme_stylebox_override("hover", _style(INK, INK, 3))
	film_button.add_theme_stylebox_override("pressed", _style(INK, INK, 3))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		film_button.add_theme_color_override(state, PAPER)
	_action(footer, rotate_button, "", func(): toggle_rotation.emit())
	_action(footer, previous, "‹", _cycle.bind(-1))
	_action(footer, following, "›", _cycle.bind(1))
	previous.tooltip_text = "上一件标本"
	following.tooltip_text = "下一件标本"
	for b in [previous, following]:
		b.add_theme_font_override("font", latin_face)
		b.add_theme_font_size_override("font_size", 24)
	_label(self, touch_hint, 12, QUIET)
	touch_hint.text = "拖动旋转  ·  Shift + 拖动调光"

	add_child(veil)
	veil.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "pressed", "hover", "hover_pressed"]:
		veil.add_theme_stylebox_override(state, _style(Color(0.10, 0.16, 0.13, 0.19)))
	veil.pressed.connect(_open_menu.bind(false))
	_panel(self, rail, RAIL)
	_label(rail, rail_heading, 17, GREEN, heading_face)
	rail_heading.text = "标本目录"
	_action(rail, drawer_close, "收起", _open_menu.bind(false))
	rail.add_child(rail_scroll)
	rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rail_scroll.follow_focus = true
	rail_scroll.get_v_scroll_bar().changed.connect(_reveal_selection, CONNECT_DEFERRED)
	rail_scroll.add_child(rows)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	_entry_normal = _style(Color.TRANSPARENT)
	_entry_active = _style(GREEN, Color.TRANSPARENT, 3)
	for index in Catalog.EXHIBIT_COUNT:
		_entry(index)
	_built = true
	resized.connect(_layout)
	visibility_changed.connect(func():
		if not visible and menu_open:
			_open_menu(false))
	_refresh()
	_layout()

func _panel(parent: Control, panel: Panel, color: Color) -> void:
	parent.add_child(panel)
	panel.add_theme_stylebox_override("panel", _style(color))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP

func _label(parent: Control, label: Label, pixels: int, color: Color, font: Font = null) -> void:
	parent.add_child(label)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", color)
	if font:
		label.add_theme_font_override("font", font)

func _style(background: Color, border := Color.TRANSPARENT, radius := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.set_corner_radius_all(radius)
	if border.a > 0.0:
		box.border_color = border
		box.set_border_width_all(1)
	return box

func _action(parent: Control, button: Button, caption: String, pressed: Callable) -> void:
	parent.add_child(button)
	button.text = caption
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", GREEN)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_stylebox_override("normal", _style(PAPER, RULE, 3))
	button.add_theme_stylebox_override("hover", _style(Color("#e0e7db"), RULE, 3))
	button.add_theme_stylebox_override("pressed", _style(Color("#cad9c7"), RULE, 3))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, GREEN, 3))
	button.pressed.connect(pressed)

func _entry(index: int) -> void:
	var button := Button.new()
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", _entry_normal)
	button.add_theme_stylebox_override("hover", _style(Color("#dbe4d6"), Color.TRANSPARENT, 3))
	button.add_theme_stylebox_override("pressed", _style(Color("#c9dac8"), Color.TRANSPARENT, 3))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, Color("#76a48a"), 3))
	button.pressed.connect(_choose.bind(index))
	rows.add_child(button)
	var icon := AtlasTexture.new()
	icon.atlas = THUMBNAILS
	icon.region = Rect2(index * 48, 0, 48, 48)
	var glyph := TextureRect.new()
	glyph.texture = icon
	glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	glyph.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(glyph)
	glyph.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	glyph.offset_left = 6
	glyph.offset_right = 47
	glyph.offset_top = -20
	glyph.offset_bottom = 21
	var name_label := Label.new()
	_label(button, name_label, 16, INK)
	name_label.text = Catalog.exhibit_name(index)
	name_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	name_label.offset_left = 53
	name_label.offset_right = 183
	name_label.offset_top = -21
	name_label.offset_bottom = 3
	var sub := Label.new()
	_label(button, sub, 12, QUIET, latin_face)
	sub.text = Catalog.exhibit_english(index)
	sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	sub.offset_left = 54
	sub.offset_right = 184
	sub.offset_top = 2
	sub.offset_bottom = 21
	button.tooltip_text = name_label.text
	entries.append(button)
	titles.append(name_label)
	subtitles.append(sub)

func _choose(index: int) -> void:
	_open_menu(false)
	select_specimen.emit(index)

func _cycle(direction: int) -> void:
	_choose(posmod(chosen + direction, Catalog.EXHIBIT_COUNT))

func _open_menu(open: bool) -> void:
	menu_open = open and not _wide
	_layout()
	if menu_open:
		entries[chosen].grab_focus()

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and menu_open and event.is_action_pressed("ui_cancel"):
		_open_menu(false)
		menu_button.grab_focus()
		get_viewport().set_input_as_handled()

func present_specimen(index: int, rotating: bool) -> void:
	index = clampi(index, 0, Catalog.EXHIBIT_COUNT - 1)
	if chosen == index and spinning == rotating:
		return
	chosen = index
	spinning = rotating
	if _built:
		_refresh()
		_layout()

func _refresh() -> void:
	specimen_name.text = Catalog.exhibit_name(chosen)
	english_name.text = Catalog.exhibit_english(chosen)
	cut_name.text = Catalog.exhibit_cut(chosen)
	note.text = Catalog.exhibit_note(chosen)
	film_button.text = "%s切磨" % Catalog.exhibit_name(chosen)
	film_button.tooltip_text = "观看%s的切磨影片" % Catalog.exhibit_name(chosen)
	rotate_button.text = "暂停自转" if spinning else "开启自转"
	for i in entries.size():
		var active: bool = i == chosen
		entries[i].add_theme_stylebox_override("normal", _entry_active if active else _entry_normal)
		entries[i].add_theme_stylebox_override("hover", _entry_active if active else _style(Color("#dbe4d6"), Color.TRANSPARENT, 3))
		entries[i].add_theme_stylebox_override("pressed", _entry_active if active else _style(Color("#c9dac8"), Color.TRANSPARENT, 3))
		titles[i].add_theme_color_override("font_color", PAPER if active else INK)
		subtitles[i].add_theme_color_override("font_color", Color("#c4d9c8") if active else QUIET)

func _put(control: Control, x: float, y: float, w: float, h: float) -> void:
	control.position = Vector2(roundf(x), roundf(y))
	control.size = Vector2(maxf(1, roundf(w)), maxf(1, roundf(h)))

func _layout() -> void:
	if not _built:
		return
	var w := size.x
	var h := size.y
	if w <= 0 or h <= 0:
		return
	_wide = w >= 720 and w >= h * 1.12
	if _wide:
		menu_open = false
	var pad := clampf(w * 0.028, 14, 38)
	var header_h := clampf(h * 0.092, 48, 73)
	var rail_w := clampf(w * 0.224, 192, 276) if _wide else 0.0
	var content_w := w - rail_w
	var inside := clampf(content_w * 0.037, 14, 42)
	var title_size := 31 if _wide else 27
	var note_size := 15 if _wide else 14
	specimen_name.add_theme_font_size_override("font_size", title_size)
	note.add_theme_font_size_override("font_size", note_size)
	var name_width := specimen_name.get_minimum_size().x
	var nav_w := 30.0
	var switch_w := 84.0 if _wide else 68.0
	var film_w := ceilf(film_button.get_minimum_size().x) + 16
	var available := content_w - 2 * inside
	var has_arrows := not _wide and available >= english_name.get_minimum_size().x + film_w + switch_w + 2 * nav_w + 23
	var right := content_w - inside
	var switch_x := right - switch_w - (2 * nav_w + 10 if has_arrows else 0.0)
	var film_x := switch_x - 6 - film_w
	var title_offset := 10.0 if inside + name_width + 4.0 > film_x else 0.0
	var can_share := inside * 2 + name_width + 16 + cut_name.get_minimum_size().x <= content_w
	var copy_top := (78.0 if can_share else 99.0) + title_offset
	var word_wrap := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var copy_size := face.get_multiline_string_size(note.text, HORIZONTAL_ALIGNMENT_LEFT,
			content_w - 2 * inside, note_size, -1, word_wrap)
	var info_h := clampf(h * 0.218, 122, 167) if _wide else clampf(h * 0.225, 143, 170)
	info_h = maxf(info_h, copy_top + copy_size.y + 17)
	var info_y := maxf(header_h + 60, h - info_h)
	_put(header, 0, 0, w, header_h)
	emblem.visible = w >= 430
	var wordmark_x := pad + 34 if emblem.visible else pad
	_put(emblem, pad, (header_h - 26) / 2, 26, 26)
	_put(masthead, wordmark_x, 0, 68, header_h)
	var showcase_w := ceilf(showcase_button.get_minimum_size().x) + 24
	var showcase_x := w - pad - showcase_w
	var section_x := wordmark_x + 74
	section_name.visible = showcase_x - section_x >= section_name.get_minimum_size().x + 6
	_put(section_name, section_x, 1, section_name.get_minimum_size().x, header_h)
	_put(showcase_button, showcase_x, (header_h - 35) / 2, showcase_w, 35)
	_put(footer, rail_w, info_y, w - rail_w, h - info_y)
	previous.visible = has_arrows
	following.visible = has_arrows
	_put(following, right - nav_w, 10, nav_w, 32)
	_put(previous, right - 2 * nav_w - 4, 10, nav_w, 32)
	_put(rotate_button, switch_x, 10, switch_w, 32)
	_put(film_button, film_x, 10, film_w, 32)
	english_name.visible = film_x - inside - 6 >= english_name.get_minimum_size().x
	_put(english_name, inside, 10, film_x - inside - 6, 21)
	_put(specimen_name, inside, 34 + title_offset, minf(content_w - 2 * inside, name_width + 2), 39)
	if can_share:
		_put(cut_name, inside + name_width + 16, 39 + title_offset, content_w - 2 * inside - name_width - 16, 32)
	else:
		_put(cut_name, inside, 73 + title_offset, content_w - 2 * inside, 20)
	_put(note, inside, copy_top, content_w - 2 * inside, maxf(32, h - info_y - copy_top - 7))

	menu_button.visible = not _wide
	_put(menu_button, pad, header_h + 10, 102, 33)
	touch_hint.visible = not _wide or h >= 490
	touch_hint.text = "拖动旋转  ·  Shift + 拖动调光" if _wide else "拖动旋转标本"
	touch_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _wide else HORIZONTAL_ALIGNMENT_RIGHT
	if _wide:
		_put(touch_hint, rail_w + inside, info_y - 32, 270, 24)
	else:
		_put(touch_hint, pad + 110, header_h + 10, w - 2 * pad - 110, 33)
	var view_top := header_h if _wide else header_h + 47
	var view_bottom := info_y - (30 if _wide and touch_hint.visible else 2)
	_view = Rect2(rail_w, view_top, maxf(1, w - rail_w), maxf(1, view_bottom - view_top))
	rail.visible = _wide or menu_open
	veil.visible = menu_open
	_put(veil, 0, header_h, w, h - header_h)
	var drawer_w := rail_w if _wide else minf(w - 2 * pad, 293.0)
	var drawer_h := h - header_h if _wide else minf(h - header_h - 18, 448)
	_put(rail, 0 if _wide else pad, header_h if _wide else header_h + 6, drawer_w, drawer_h)
	var rail_pad := clampf(drawer_w * 0.068, 10, 20)
	_put(rail_heading, rail_pad + 4, 9, drawer_w - 2 * rail_pad, 38)
	drawer_close.visible = not _wide
	_put(drawer_close, drawer_w - rail_pad - 55, 12, 55, 28)
	_put(rail_scroll, rail_pad, 49, drawer_w - 2 * rail_pad, maxf(30, drawer_h - 58))
	var gaps := rows.get_theme_constant("separation") * (entries.size() - 1)
	var row_height := clampf(floorf((rail_scroll.size.y - gaps) / entries.size()), 42, 64)
	for button in entries:
		button.custom_minimum_size = Vector2(0, row_height)
	_reveal_selection.call_deferred()
	queue_redraw()

func _reveal_selection() -> void:
	if _built and rail.is_visible_in_tree():
		rail_scroll.ensure_control_visible(entries[chosen])

func _draw() -> void:
	if not _built:
		return
	draw_rect(Rect2(0, 0, size.x, _view.position.y), PAPER)
	draw_rect(Rect2(0, _view.end.y, size.x, maxf(0, size.y - _view.end.y)), PAPER)
	draw_line(Vector2(0, header.size.y), Vector2(size.x, header.size.y), RULE, 1)
	draw_line(footer.position, Vector2(size.x, footer.position.y), RULE, 1)

func view_rect() -> Rect2:
	return _view

func is_over_ui(point: Vector2) -> bool:
	if menu_open:
		return true
	return not _view.has_point(point)
