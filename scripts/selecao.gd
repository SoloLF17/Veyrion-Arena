extends Control

const PERSONAGENS := ["mago", "guerreiro", "arqueiro"]
const NOMES := {"mago": "Mago", "guerreiro": "Guerreiro", "arqueiro": "Arqueiro"}
const DESCS := {
	"mago": "Especial arcano poderoso.\nControle e dano à distância.",
	"guerreiro": "Ataques pesados e resistência.\nDomina o corpo a corpo.",
	"arqueiro": "Ágil e preciso.\nPressiona com velocidade."
}

@onready var panel: PanelContainer = $Center/Panel
@onready var title: Label = $Center/Panel/VBox/Title
@onready var p1_card: PanelContainer = $Center/Panel/VBox/Cards/P1Card
@onready var p2_card: PanelContainer = $Center/Panel/VBox/Cards/P2Card
@onready var p1_label: Label = $Center/Panel/VBox/Cards/P1Card/VBox/P1Label
@onready var p2_label: Label = $Center/Panel/VBox/Cards/P2Card/VBox/P2Label
@onready var p1_name: Label = $Center/Panel/VBox/Cards/P1Card/VBox/Name
@onready var p2_name: Label = $Center/Panel/VBox/Cards/P2Card/VBox/Name
@onready var p1_desc: Label = $Center/Panel/VBox/Cards/P1Card/VBox/Desc
@onready var p2_desc: Label = $Center/Panel/VBox/Cards/P2Card/VBox/Desc
@onready var p1_opt: OptionButton = $Center/Panel/VBox/Cards/P1Card/VBox/P1Opt
@onready var p2_opt: OptionButton = $Center/Panel/VBox/Cards/P2Card/VBox/P2Opt
@onready var p1_preview: AnimatedSprite2D = $Center/Panel/VBox/Cards/P1Card/VBox/PreviewWrap/Preview
@onready var p2_preview: AnimatedSprite2D = $Center/Panel/VBox/Cards/P2Card/VBox/PreviewWrap/Preview
@onready var btn_iniciar: Button = $Center/Panel/VBox/Actions/BtnIniciar
@onready var btn_voltar: Button = $Center/Panel/VBox/Actions/BtnVoltar

func _ready() -> void:
	UIStyle.make_bg(self)
	UIStyle.style_panel(panel)
	UIStyle.style_title(title)
	_style_card(p1_card, UIStyle.COL_ACCENT)
	_style_card(p2_card, UIStyle.COL_ACCENT2)
	UIStyle.style_label(p1_label, 16, UIStyle.COL_ACCENT)
	UIStyle.style_label(p2_label, 16, UIStyle.COL_ACCENT2)
	p1_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p2_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for lbl in [p1_name, p2_name]:
		UIStyle.style_label(lbl, 28, UIStyle.COL_TEXT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for lbl in [p1_desc, p2_desc]:
		UIStyle.style_label(lbl, 16, UIStyle.COL_MUTED)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIStyle.style_option(p1_opt)
	UIStyle.style_option(p2_opt)
	UIStyle.style_button(btn_iniciar, true)
	UIStyle.style_button(btn_voltar)
	UIStyle.wire_button_animations(btn_iniciar)
	UIStyle.wire_button_animations(btn_voltar)

	for p in PERSONAGENS:
		p1_opt.add_item(NOMES[p])
		p2_opt.add_item(NOMES[p])
	p1_opt.selected = max(0, PERSONAGENS.find(GameSession.personagem1))
	p2_opt.selected = max(0, PERSONAGENS.find(GameSession.personagem2))
	if GameSession.modo_1_jogador:
		p2_card.visible = false
		title.text = "ESCOLHA SEU PERSONAGEM"
		p1_label.text = GameSession.nome_jogador1
	p1_opt.item_selected.connect(func(_i): _refresh())
	p2_opt.item_selected.connect(func(_i): _refresh())
	btn_iniciar.pressed.connect(_iniciar)
	btn_voltar.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/nomes.tscn"))
	btn_iniciar.grab_focus()
	_refresh()
	_animate_in()

func _refresh() -> void:
	var p1 = PERSONAGENS[p1_opt.selected]
	var p2 = PERSONAGENS[p2_opt.selected]
	p1_name.text = NOMES[p1]
	p2_name.text = NOMES[p2]
	p1_desc.text = DESCS[p1]
	p2_desc.text = DESCS[p2]
	_set_preview(p1_preview, p1, false)
	_set_preview(p2_preview, p2, true)

func _set_preview(sprite: AnimatedSprite2D, personagem: String, flip: bool) -> void:
	var frames = load("res://resources/%s_frames.tres" % personagem)
	if frames is SpriteFrames:
		sprite.sprite_frames = frames
		sprite.play("idle")
	sprite.flip_h = flip
	sprite.scale = Vector2(2.0, 2.0)
	var t := create_tween()
	t.tween_property(sprite, "scale", Vector2(2.2, 2.2), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _animate_in() -> void:
	panel.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(panel, "modulate:a", 1.0, 0.3)

func _iniciar() -> void:
	GameSession.personagem1 = PERSONAGENS[p1_opt.selected]
	if GameSession.modo_1_jogador:
		var choices = PERSONAGENS.filter(func(p): return p != GameSession.personagem1)
		GameSession.personagem2 = choices[randi() % choices.size()]
	else:
		GameSession.personagem2 = PERSONAGENS[p2_opt.selected]
	get_tree().change_scene_to_file("res://scenes/3d/main_3d.tscn")

func _style_card(card: PanelContainer, accent: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.22, 0.9)
	sb.border_color = Color(accent, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	card.add_theme_stylebox_override("panel", sb)
