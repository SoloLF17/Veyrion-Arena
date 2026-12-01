extends HBoxContainer

@export var personagem: String = "mago"

const SLOT_SIZE := Vector2(56, 56)
const ICON_COLOR := Color(0.95, 0.95, 1.0, 1.0)

# Mapeamento de teclas para paths do addon Controller Icons (GDScript)
const KEY_ICON_PATHS := {
	"LMB": "mouse/left",
	"RMB": "mouse/right",
	"MMB": "mouse/middle",
	"E": "key/e",
	"F": "key/f",
	"SPACE": "key/space",
	"ESC": "key/esc",
}

var _slots := [
	{"tipo": "ataque", "key": "LMB"},
	{"tipo": "especial", "key": "RMB"},
	{"tipo": "cura", "key": "E"},
]

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rebuild()

func set_personagem(p: String) -> void:
	if personagem == p:
		return
	personagem = p
	_rebuild()

func _rebuild() -> void:
	for c in get_children():
		c.queue_free()
	for slot in _slots:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = SLOT_SIZE
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.11, 0.2, 0.85)
		sb.border_color = Color(0.7, 0.8, 1.0, 0.35)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		panel.add_theme_stylebox_override("panel", sb)

		var content := Control.new()
		content.custom_minimum_size = SLOT_SIZE
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(content)

		var icon := Control.new()
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_meta("tipo", slot["tipo"])
		icon.set_meta("key", slot["key"])
		icon.draw.connect(_draw_icon.bind(icon))
		content.add_child(icon)

		# Hint de tecla (Controller Icons) no canto inferior direito
		var hint := TextureRect.new()
		hint.name = "KeyHint"
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.anchor_left = 1.0
		hint.anchor_top = 1.0
		hint.anchor_right = 1.0
		hint.anchor_bottom = 1.0
		hint.offset_left = -20
		hint.offset_top = -20
		hint.offset_right = -2
		hint.offset_bottom = -2
		hint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hint.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var tex := ControllerIconTexture.new()
		tex.path = KEY_ICON_PATHS.get(str(slot["key"]), "")
		hint.texture = tex
		content.add_child(hint)

		add_child(panel)

func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		for p in get_children():
			if p is PanelContainer:
				for content in p.get_children():
					for ic in content.get_children():
						if ic is Control and not (ic is TextureRect):
							ic.queue_redraw()

func _draw_icon(icon: Control) -> void:
	var tipo: String = icon.get_meta("tipo", "ataque")
	var s := icon.size
	var c := s * 0.5
	var col := _color_for(personagem, tipo)

	match tipo:
		"ataque":
			_draw_attack(icon, c, s, col)
		"especial":
			_draw_special(icon, c, s, col)
		"cura":
			_draw_heal(icon, c, s, col)

func _color_for(p: String, tipo: String) -> Color:
	if tipo == "cura":
		return Color(0.4, 1.0, 0.55)
	if p == "mago":
		return Color(0.65, 0.45, 1.0) if tipo == "ataque" else Color(0.9, 0.4, 1.0)
	if p == "guerreiro":
		return Color(0.9, 0.9, 0.95) if tipo == "ataque" else Color(1.0, 0.75, 0.3)
	if p == "arqueiro":
		return Color(0.7, 0.95, 0.6) if tipo == "ataque" else Color(0.4, 0.9, 1.0)
	return ICON_COLOR

func _draw_attack(icon: Control, c: Vector2, s: Vector2, col: Color) -> void:
	if personagem == "mago":
		# magic orb + spark
		icon.draw_circle(c + Vector2(0, -2), 10.0, Color(col, 0.25))
		icon.draw_arc(c + Vector2(0, -2), 10.0, 0, TAU, 24, col, 2.5, true)
		icon.draw_circle(c + Vector2(0, -2), 4.0, col)
		for i in range(4):
			var a := i * TAU / 4.0
			var p1 := c + Vector2(0,-2) + Vector2(cos(a), sin(a)) * 12.0
			var p2 := c + Vector2(0,-2) + Vector2(cos(a), sin(a)) * 17.0
			icon.draw_line(p1, p2, col, 2.0, true)
	elif personagem == "arqueiro":
		# arrow
		var tip := c + Vector2(10, -10)
		var tail := c + Vector2(-10, 10)
		icon.draw_line(tail, tip, col, 2.5, true)
		icon.draw_line(tip, tip + Vector2(-7, 2), col, 2.5, true)
		icon.draw_line(tip, tip + Vector2(-2, 7), col, 2.5, true)
		# fletch
		icon.draw_line(tail, tail + Vector2(-4, -1), col, 2.0, true)
		icon.draw_line(tail, tail + Vector2(1, 4), col, 2.0, true)
	else:
		# sword (guerreiro default)
		var tip := c + Vector2(0, -16)
		var guard_l := c + Vector2(-8, 2)
		var guard_r := c + Vector2(8, 2)
		var handle := c + Vector2(0, 14)
		icon.draw_line(tip, c + Vector2(0, 2), col, 3.0, true)
		icon.draw_line(guard_l, guard_r, col, 3.0, true)
		icon.draw_line(c + Vector2(0, 2), handle, Color(0.6,0.45,0.3), 3.0, true)
		icon.draw_circle(handle, 2.5, Color(0.9,0.75,0.3))

func _draw_special(icon: Control, c: Vector2, s: Vector2, col: Color) -> void:
	if personagem == "mago":
		# burst
		icon.draw_circle(c + Vector2(0,-2), 5, col)
		for i in range(8):
			var a := i * TAU / 8.0
			var r1 := 7.0 if i % 2 == 0 else 9.0
			var r2 := 16.0 if i % 2 == 0 else 13.0
			icon.draw_line(c + Vector2(0,-2) + Vector2(cos(a),sin(a))*r1, c + Vector2(0,-2) + Vector2(cos(a),sin(a))*r2, col, 2.2, true)
	elif personagem == "arqueiro":
		# triple arrows
		for off in [-8.0, 0.0, 8.0]:
			var tip := c + Vector2(8 + off*0.3, -10 + off)
			var tail := c + Vector2(-8 + off*0.3, 6 + off)
			icon.draw_line(tail, tip, col, 2.0, true)
			icon.draw_line(tip, tip + Vector2(-5, 1), col, 2.0, true)
			icon.draw_line(tip, tip + Vector2(-1, 5), col, 2.0, true)
	else:
		# shield/bash for guerreiro
		var pts := PackedVector2Array([
			c + Vector2(0, -14),
			c + Vector2(12, -8),
			c + Vector2(12, 4),
			c + Vector2(0, 14),
			c + Vector2(-12, 4),
			c + Vector2(-12, -8),
		])
		icon.draw_colored_polygon(pts, Color(col, 0.2))
		for i in range(pts.size()):
			icon.draw_line(pts[i], pts[(i+1) % pts.size()], col, 2.2, true)
		icon.draw_line(c + Vector2(0,-8), c + Vector2(0,8), col, 2.0, true)
		icon.draw_line(c + Vector2(-6,0), c + Vector2(6,0), col, 2.0, true)

func _draw_heal(icon: Control, c: Vector2, s: Vector2, col: Color) -> void:
	# cross / plus
	var t := 4.0
	var l := 12.0
	var cc := c + Vector2(0, -2)
	var v := PackedVector2Array([cc+Vector2(-t,-l), cc+Vector2(t,-l), cc+Vector2(t,-t), cc+Vector2(l,-t), cc+Vector2(l,t), cc+Vector2(t,t), cc+Vector2(t,l), cc+Vector2(-t,l), cc+Vector2(-t,t), cc+Vector2(-l,t), cc+Vector2(-l,-t), cc+Vector2(-t,-t)])
	icon.draw_colored_polygon(v, Color(col, 0.25))
	for i in range(v.size()):
		icon.draw_line(v[i], v[(i+1)%v.size()], col, 2.0, true)
