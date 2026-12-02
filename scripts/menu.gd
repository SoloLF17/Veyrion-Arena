extends Control

@onready var logo_label: Label = $NavPanel/Margin/VBox/Logo
@onready var subtitle: Label = $NavPanel/Margin/VBox/Subtitle
@onready var nav_panel: PanelContainer = $NavPanel
@onready var btn_1p: Button = $NavPanel/Margin/VBox/Btn1P
@onready var btn_2p: Button = $NavPanel/Margin/VBox/Btn2P
@onready var btn_opcoes: Button = $NavPanel/Margin/VBox/BtnOpcoes
@onready var btn_sair: Button = $NavPanel/Margin/VBox/BtnSair

func _ready() -> void:
	if get_node_or_null("/root/MusicManager"):
		get_node("/root/MusicManager").play_menu()
	UIStyle.make_bg(self)
	UIStyle.style_ornate_panel(nav_panel)

	UIStyle.style_title(logo_label, 38)
	logo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo_label.text = "ARENA\nDE VEYRION"
	UIStyle.style_subtitle(subtitle)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	UIStyle.style_button(btn_1p, true, UIStyle.COL_ACCENT)
	btn_1p.text = "⚔  JOGAR 1P"
	UIStyle.style_button(btn_2p, true, UIStyle.COL_ACCENT2)
	btn_2p.text = "🌐  1V1 ONLINE"
	UIStyle.style_button(btn_opcoes, false, UIStyle.COL_ACCENT)
	btn_opcoes.text = "⚙  CONFIGURAÇÕES"
	UIStyle.style_button(btn_sair, false, UIStyle.COL_DANGER)
	btn_sair.text = "✕  SAIR"

	for b in [btn_1p, btn_2p, btn_opcoes, btn_sair]:
		if b:
			UIStyle.wire_button_animations(b)

	btn_1p.pressed.connect(func(): _iniciar_1p())
	btn_2p.pressed.connect(func(): _iniciar_online())
	btn_opcoes.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/opcoes.tscn"))
	btn_sair.pressed.connect(func(): get_tree().quit())
	btn_1p.grab_focus()

	_refresh_toggles()
	_animate_in()

func _iniciar_1p() -> void:
	GameSession.modo_1_jogador = true
	GameSession.modo_online = false
	NetworkManager.reset_connection()
	get_tree().change_scene_to_file("res://scenes/nomes.tscn")

func _iniciar_online() -> void:
	GameSession.modo_1_jogador = false
	GameSession.modo_online = true
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")

func _refresh_toggles() -> void:
	pass

func _animate_in() -> void:
	nav_panel.modulate.a = 0.0
	nav_panel.scale = Vector2(0.98, 0.98)
	nav_panel.pivot_offset = nav_panel.size / 2.0
	var t := create_tween().set_parallel(true)
	t.tween_property(nav_panel, "modulate:a", 1.0, 0.3)
	t.tween_property(nav_panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
