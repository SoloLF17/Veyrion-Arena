extends Node3D
class_name OverheadHealthBar

@export var fighter_path: NodePath
@export var y_offset: float = 2.35

var fighter: Node = null
var _vp: SubViewport
var _bg: ColorRect
var _fill: ColorRect
var _label: Label
var _sprite: Sprite3D

func _ready() -> void:
	if fighter_path != NodePath():
		fighter = get_node_or_null(fighter_path)
	_build()
	_atualizar()

func set_fighter(f: Node) -> void:
	fighter = f
	_atualizar()

func _build() -> void:
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.size = Vector2i(160, 28)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)

	var root := Control.new()
	root.size = Vector2(160, 28)
	_vp.add_child(root)

	_bg = ColorRect.new()
	_bg.size = Vector2(160, 16)
	_bg.position = Vector2(0, 12)
	_bg.color = Color(0.1, 0.12, 0.18, 0.85)
	root.add_child(_bg)

	_fill = ColorRect.new()
	_fill.size = Vector2(160, 16)
	_fill.position = Vector2(0, 12)
	_fill.color = Color(0.2, 0.9, 0.4, 1.0)
	root.add_child(_fill)

	_label = Label.new()
	_label.size = Vector2(160, 14)
	_label.position = Vector2(0, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color(1,1,1,0.95))
	root.add_child(_label)

	_sprite = Sprite3D.new()
	_sprite.texture = _vp.get_texture()
	_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sprite.pixel_size = 0.0055
	_sprite.no_depth_test = true
	_sprite.render_priority = 10
	_sprite.position = Vector3(0, y_offset, 0)
	add_child(_sprite)

func _process(_delta: float) -> void:
	_atualizar()

func _atualizar() -> void:
	if not fighter or not is_instance_valid(fighter):
		visible = false
		return
	visible = bool(fighter.get("vivo"))
	if not visible:
		return
	# seguir a cabeça do lutador
	if fighter is Node3D:
		global_position = fighter.global_position

	var dano_atual := float(fighter.call("get_dano_atual"))
	var dano_max := float(fighter.call("get_dano_max"))
	if dano_max <= 0:
		dano_max = 100.0
	var vida_pct: float = clampf(100.0 - (dano_atual / dano_max) * 100.0, 0.0, 100.0)
	var dano_pct: float = (dano_atual / dano_max) * 100.0
	var cor := _cor_dano(dano_pct)

	if _fill:
		_fill.size.x = 160.0 * (vida_pct / 100.0)
		_fill.color = cor
	if _label:
		var pnome := ""
		if fighter.has_method("get_player_number"):
			var pn = fighter.call("get_player_number")
			var gs = get_node_or_null("/root/GameSession")
			if gs:
				pnome = str(gs.nome_jogador1) if pn == 1 else str(gs.nome_jogador2)
		_label.text = pnome if pnome != "" else ""

func _cor_dano(pct: float) -> Color:
	if pct < 50.0:
		return Color(1.0, 1.0, 1.0)
	elif pct < 100.0:
		return Color(1.0, 1.0, 0.0)
	elif pct < 150.0:
		return Color(1.0, 0.6, 0.0)
	elif pct < 200.0:
		return Color(1.0, 0.0, 0.0)
	elif pct < 250.0:
		return Color(0.75, 0.0, 0.0)
	elif pct < 300.0:
		return Color(0.55, 0.0, 0.0)
	else:
		return Color(0.29, 0.0, 0.0)
