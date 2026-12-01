class_name UIStyle
extends RefCounted

const COL_BG := Color("0b1020")
const COL_BG2 := Color("141b2d")
const COL_PANEL := Color(0.10, 0.14, 0.24, 0.92)
const COL_PANEL_BORDER := Color("4ea1ff")
const COL_TEXT := Color("eef4ff")
const COL_MUTED := Color("9fb3d1")
const COL_ACCENT := Color("4ea1ff")
const COL_ACCENT2 := Color("ff7a45")
const COL_SUCCESS := Color("62d26f")
const COL_DANGER := Color("ff5d73")

static func style_root(control: Control) -> void:
	control.anchor_right = 1.0
	control.anchor_bottom = 1.0
	control.grow_horizontal = Control.GROW_DIRECTION_BOTH
	control.grow_vertical = Control.GROW_DIRECTION_BOTH

static func make_bg(parent: Control, title_hint: String = "") -> Control:
	var bg := ColorRect.new()
	bg.name = "BG"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = COL_BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	parent.move_child(bg, 0)

	var glow := ColorRect.new()
	glow.name = "Glow"
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.color = Color(0.18, 0.35, 0.70, 0.10)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(glow)

	var top := ColorRect.new()
	top.name = "TopBand"
	top.anchor_right = 1.0
	top.offset_bottom = 180.0
	top.color = Color(0.30, 0.58, 1.0, 0.08)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(top)

	var floor := ColorRect.new()
	floor.name = "Floor"
	floor.anchor_top = 1.0
	floor.anchor_right = 1.0
	floor.anchor_bottom = 1.0
	floor.offset_top = -140.0
	floor.color = Color(0.02, 0.03, 0.06, 0.55)
	floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(floor)
	return bg

static func style_panel(panel: PanelContainer) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_PANEL
	sb.border_color = Color(COL_PANEL_BORDER, 0.45)
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 16
	sb.corner_radius_top_right = 16
	sb.corner_radius_bottom_left = 16
	sb.corner_radius_bottom_right = 16
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 12
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", sb)

static func style_title(label: Label) -> void:
	label.add_theme_color_override("font_color", COL_TEXT)
	label.add_theme_font_size_override("font_size", 52)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

static func style_subtitle(label: Label) -> void:
	label.add_theme_color_override("font_color", COL_MUTED)
	label.add_theme_font_size_override("font_size", 20)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

static func style_label(label: Label, size: int = 20, color: Color = COL_TEXT) -> void:
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)

static func style_button(btn: Button, primary: bool = false) -> void:
	btn.custom_minimum_size = Vector2(220, 52)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)

	var normal := StyleBoxFlat.new()
	normal.bg_color = COL_ACCENT if primary else Color(0.16, 0.22, 0.34, 0.95)
	normal.border_color = COL_ACCENT if primary else Color(COL_ACCENT, 0.35)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("68b5ff") if primary else Color(0.22, 0.30, 0.46, 0.98)
	hover.border_color = Color("8dc8ff")
	hover.shadow_color = Color(COL_ACCENT, 0.25)
	hover.shadow_size = 8

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("2f7fd6") if primary else Color(0.12, 0.17, 0.28, 1.0)

	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = Color.WHITE
	focus.set_border_width_all(3)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_stylebox_override("disabled", normal)

static func style_line_edit(edit: LineEdit) -> void:
	edit.custom_minimum_size = Vector2(0, 46)
	edit.add_theme_font_size_override("font_size", 18)
	edit.add_theme_color_override("font_color", COL_TEXT)
	edit.add_theme_color_override("font_placeholder_color", COL_MUTED)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.20, 0.95)
	sb.border_color = Color(COL_ACCENT, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	edit.add_theme_stylebox_override("normal", sb)
	var focus := sb.duplicate() as StyleBoxFlat
	focus.border_color = COL_ACCENT
	edit.add_theme_stylebox_override("focus", focus)

static func style_option(opt: OptionButton) -> void:
	opt.custom_minimum_size = Vector2(0, 46)
	opt.add_theme_font_size_override("font_size", 18)
	opt.add_theme_color_override("font_color", COL_TEXT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.20, 0.95)
	sb.border_color = Color(COL_ACCENT, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	opt.add_theme_stylebox_override("normal", sb)
	opt.add_theme_stylebox_override("hover", sb)
	opt.add_theme_stylebox_override("pressed", sb)
	opt.add_theme_stylebox_override("focus", sb)

static func wire_button_animations(btn: Button) -> void:
	btn.pivot_offset = btn.size / 2.0
	btn.resized.connect(func(): btn.pivot_offset = btn.size / 2.0)
	btn.mouse_entered.connect(func():
		var t := btn.create_tween()
		t.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.08)
	)
	btn.mouse_exited.connect(func():
		var t := btn.create_tween()
		t.tween_property(btn, "scale", Vector2.ONE, 0.08)
	)
	btn.focus_entered.connect(func():
		var t := btn.create_tween()
		t.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.08)
	)
	btn.focus_exited.connect(func():
		var t := btn.create_tween()
		t.tween_property(btn, "scale", Vector2.ONE, 0.08)
	)
