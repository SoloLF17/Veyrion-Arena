extends Control

@onready var panel: PanelContainer = $Center/Panel
@onready var title: Label = $Center/Panel/VBox/Title
@onready var p1_label: Label = $Center/Panel/VBox/P1Label
@onready var p1: LineEdit = $Center/Panel/VBox/P1
@onready var p2_label: Label = $Center/Panel/VBox/P2Label
@onready var p2: LineEdit = $Center/Panel/VBox/P2
@onready var btn_confirmar: Button = $Center/Panel/VBox/Actions/BtnConfirmar
@onready var btn_voltar: Button = $Center/Panel/VBox/Actions/BtnVoltar

func _ready() -> void:
	if Engine.has_singleton("MusicManager") or get_node_or_null("/root/MusicManager"):
		get_node("/root/MusicManager").play_menu()
	UIStyle.make_bg(self)
	UIStyle.style_panel(panel)
	UIStyle.style_title(title)
	UIStyle.style_line_edit(p1)
	UIStyle.style_line_edit(p2)
	UIStyle.style_button(btn_confirmar, true)
	UIStyle.style_button(btn_voltar)
	UIStyle.wire_button_animations(btn_confirmar)
	UIStyle.wire_button_animations(btn_voltar)
	for lbl in [p1_label, p2_label]:
		UIStyle.style_label(lbl, 16, UIStyle.COL_MUTED)

	p1.text = GameSession.nome_jogador1
	p2.text = GameSession.nome_jogador2 if not GameSession.modo_1_jogador else "CPU"
	var um_jogador := GameSession.modo_1_jogador
	p2.visible = not um_jogador
	p2_label.visible = not um_jogador
	title.text = "NOME DO JOGADOR" if um_jogador else "NOMES DOS LUTADORES"

	btn_confirmar.pressed.connect(_confirmar)
	btn_voltar.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	p1.grab_focus()

func _confirmar() -> void:
	GameSession.nome_jogador1 = p1.text.strip_edges() if p1.text.strip_edges() != "" else "Jogador 1"
	if GameSession.modo_1_jogador:
		GameSession.nome_jogador2 = "CPU"
	else:
		GameSession.nome_jogador2 = p2.text.strip_edges() if p2.text.strip_edges() != "" else "Jogador 2"
	get_tree().change_scene_to_file("res://scenes/selecao.tscn")
