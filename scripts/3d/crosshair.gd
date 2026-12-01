extends Control

var _size: float = 12.0
var _color: Color = Color(1, 1, 1, 0.9)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_atualizar_do_config()
	queue_redraw()

func _process(_delta: float) -> void:
	var changed := _atualizar_do_config()
	if changed:
		queue_redraw()

func _atualizar_do_config() -> bool:
	var cfg = get_node_or_null("/root/ConfigLoader")
	if not cfg:
		return false
	var ns: float = float(cfg.crosshair_tamanho)
	var nc: Color = cfg.crosshair_cor
	if ns != _size or nc != _color:
		_size = ns
		_color = nc
		return true
	return false

func _draw() -> void:
	var center := size * 0.5
	var s := _size
	var gap := maxf(2.0, s * 0.25)
	var thickness := maxf(2.0, s * 0.15)
	var col := _color
	# Linhas horizontais
	draw_rect(Rect2(center.x - s - gap, center.y - thickness * 0.5, s, thickness), col)
	draw_rect(Rect2(center.x + gap, center.y - thickness * 0.5, s, thickness), col)
	# Linhas verticais
	draw_rect(Rect2(center.x - thickness * 0.5, center.y - s - gap, thickness, s), col)
	draw_rect(Rect2(center.x - thickness * 0.5, center.y + gap, thickness, s), col)
	# Ponto central
	var dot := maxf(1.5, thickness * 0.6)
	draw_rect(Rect2(center.x - dot * 0.5, center.y - dot * 0.5, dot, dot), col)