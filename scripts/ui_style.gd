class_name UIStyle
extends RefCounted

# Paleta - fantasia medieval / cartoon RPG
const COL_BG := Color("0a1022")          # azul-marinho profundo
const COL_BG2 := Color("141c33")
const COL_PANEL := Color(0.08, 0.11, 0.20, 0.94)
const COL_PANEL_ALT := Color(0.11, 0.15, 0.27, 0.96)
const COL_PANEL_BORDER := Color("d4af37") # dourado
const COL_PANEL_BORDER_SOFT := Color(0.83, 0.69, 0.22, 0.45)
const COL_TEXT := Color("f5f0e1")
const COL_MUTED := Color("b8c3d9")
const COL_ACCENT := Color("d4af37")      # dourado
const COL_ACCENT2 := Color("7b4fd6")     # roxo
const COL_NAVY := Color("1a2f5a")
const COL_SUCCESS := Color("3ecf8e")     # verde
const COL_DANGER := Color("e74c3c")      # vermelho
const COL_CYAN := Color("5fd3ff")        # ciano

# Cores por personagem
const COL_MAGO := Color("8b5cf6")
const COL_GUERREIRO := Color("e0a84b")
const COL_ARQUEIRO := Color("4ade80")

static func style_root(control: Control) -> void:
	control.anchor_right = 1.0
	control.anchor_bottom = 1.0
	control.grow_horizontal = Control.GROW_DIRECTION_BOTH
	control.grow_vertical = Control.GROW_DIRECTION_BOTH

static func make_bg(parent: Control, _title_hint: String = "") -> Control:
	var bg := ColorRect.new()
	bg.name = "BG"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = COL_BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	parent.move_child(bg, 0)

	# gradiente mágico/atmosfera
	var glow := ColorRect.new()
	glow.name = "Glow"
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.color = Color(0.35, 0.22, 0.60, 0.12)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(glow)

	var top := ColorRect.new()
	top.name = "TopBand"
	top.anchor_right = 1.0
	top.offset_bottom = 220.0
	top.color = Color(0.83, 0.69, 0.22, 0.06)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(top)

	var floor := ColorRect.new()
	floor.name = "Floor"
	floor.anchor_top = 1.0
	floor.anchor_right = 1.0
	floor.anchor_bottom = 1.0
	floor.offset_top = -180.0
	floor.color = Color(0.01, 0.02, 0.05, 0.55)
	floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(floor)
	return bg

static func style_panel(panel: PanelContainer, accent: Color = COL_PANEL_BORDER) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_PANEL
	sb.border_color = Color(accent, 0.85)
	sb.set_border_width_all(2)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)

static func style_ornate_panel(panel: PanelContainer, accent: Color = COL_PANEL_BORDER) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = COL_PANEL
	sb.border_color = accent
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = 3
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.shadow_color = Color(accent, 0.18)
	sb.shadow_size = 8
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)

static func style_title(label: Label, size: int = 38) -> void:
	label.add_theme_color_override("font_color", COL_ACCENT)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_font_size_override("font_size", size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

static func style_subtitle(label: Label) -> void:
	label.add_theme_color_override("font_color", COL_MUTED)
	label.add_theme_font_size_override("font_size", 15)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

static func style_label(label: Label, size: int = 20, color: Color = COL_TEXT) -> void:
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)

static func style_button(btn: Button, primary: bool = false, accent: Color = COL_ACCENT) -> void:
	btn.custom_minimum_size = Vector2(200, 44)
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(accent, 0.22) if primary else Color(0.12, 0.16, 0.28, 0.95)
	normal.border_color = accent if primary else Color(accent, 0.45)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(accent, 0.35) if primary else Color(0.18, 0.24, 0.38, 0.98)
	hover.border_color = Color(accent.lightened(0.2))
	hover.shadow_color = Color(accent, 0.22)
	hover.shadow_size = 6

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(accent, 0.15) if primary else Color(0.08, 0.11, 0.20, 1.0)

	var focus := hover.duplicate() as StyleBoxFlat
	focus.border_color = Color("fff2cc")
	focus.set_border_width_all(3)

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.1, 0.1, 0.12, 0.6)
	disabled.border_color = Color(0.4, 0.4, 0.4, 0.4)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_stylebox_override("disabled", disabled)

static func style_line_edit(edit: LineEdit) -> void:
	edit.custom_minimum_size = Vector2(0, 40)
	edit.add_theme_font_size_override("font_size", 16)
	edit.add_theme_color_override("font_color", COL_TEXT)
	edit.add_theme_color_override("font_placeholder_color", COL_MUTED)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.95)
	sb.border_color = Color(COL_ACCENT, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	edit.add_theme_stylebox_override("normal", sb)
	var focus := sb.duplicate() as StyleBoxFlat
	focus.border_color = COL_ACCENT
	focus.shadow_color = Color(COL_ACCENT, 0.2)
	focus.shadow_size = 4
	edit.add_theme_stylebox_override("focus", focus)

static func style_option(opt: OptionButton) -> void:
	opt.custom_minimum_size = Vector2(0, 40)
	opt.add_theme_font_size_override("font_size", 16)
	opt.add_theme_color_override("font_color", COL_TEXT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.95)
	sb.border_color = Color(COL_ACCENT, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	opt.add_theme_stylebox_override("normal", sb)
	opt.add_theme_stylebox_override("hover", sb)
	opt.add_theme_stylebox_override("pressed", sb)
	opt.add_theme_stylebox_override("focus", sb)

static func style_progress(bar: ProgressBar, fill_color: Color = COL_ACCENT, bg_color: Color = Color(0.08,0.1,0.16,0.9)) -> void:
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.set_corner_radius_all(6)
	bg.border_color = Color(COL_ACCENT, 0.35)
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)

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
	var ml = Engine.get_main_loop()
	if ml is SceneTree:
		var pl = ml.root.get_node_or_null("PulseLiteUI")
		if pl and pl.has_method("wire_buttons"):
			pl.wire_buttons(btn, true)

static func char_color(personagem: String) -> Color:
	match personagem:
		"mago": return COL_MAGO
		"guerreiro": return COL_GUERREIRO
		"arqueiro": return COL_ARQUEIRO
		_: return COL_ACCENT
