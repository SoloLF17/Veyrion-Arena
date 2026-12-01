extends Control

@onready var panel: PanelContainer = $Center/Panel
@onready var title: Label = $Center/Panel/VBox/Title
@onready var subtitle: Label = $Center/Panel/VBox/Subtitle
@onready var btn_1p: Button = $Center/Panel/VBox/Btn1P
@onready var btn_2p: Button = $Center/Panel/VBox/Btn2P
@onready var btn_opcoes: Button = $Center/Panel/VBox/BtnOpcoes
@onready var btn_sair: Button = $Center/Panel/VBox/BtnSair
@onready var melhor_row: HBoxContainer = $Center/Panel/VBox/MelhorRow
@onready var btn_md1: Button = $Center/Panel/VBox/MelhorRow/MD1
@onready var btn_md3: Button = $Center/Panel/VBox/MelhorRow/MD3
@onready var btn_md5: Button = $Center/Panel/VBox/MelhorRow/MD5
@onready var btn_efeitos: Button = $Center/Panel/VBox/BtnEfeitos
@onready var btn_janela: Button = $Center/Panel/VBox/BtnJanela
@onready var preview_left: AnimatedSprite2D = $PreviewLeft
@onready var preview_right: AnimatedSprite2D = $PreviewRight

func _ready() -> void:
	UIStyle.make_bg(self)
	UIStyle.style_panel(panel)
	UIStyle.style_title(title)
	title.text = "DUELO DE VEYRION"
	UIStyle.style_subtitle(subtitle)
	subtitle.text = "RPG de Turnos - Escolha seu modo de batalha"
	UIStyle.style_button(btn_1p, true)
	UIStyle.style_button(btn_2p, true)
	UIStyle.style_button(btn_opcoes)
	UIStyle.style_button(btn_sair)
	UIStyle.style_button(btn_efeitos)
	UIStyle.style_button(btn_janela)
	for b in [btn_1p, btn_2p, btn_opcoes, btn_sair, btn_md1, btn_md3, btn_md5, btn_efeitos, btn_janela]:
		UIStyle.wire_button_animations(b)

	btn_1p.pressed.connect(func(): _iniciar(false))
	btn_2p.pressed.connect(func(): _iniciar(true))
	btn_opcoes.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/opcoes.tscn"))
	btn_sair.pressed.connect(func(): get_tree().quit())
	btn_md1.pressed.connect(func(): _set_melhor_de(1))
	btn_md3.pressed.connect(func(): _set_melhor_de(3))
	btn_md5.pressed.connect(func(): _set_melhor_de(5))
	btn_efeitos.pressed.connect(_toggle_efeitos)
	btn_janela.pressed.connect(_ciclar_janela)
	btn_2p.grab_focus()

	_setup_preview(preview_left, "mago", false)
	_setup_preview(preview_right, "guerreiro", true)
	_refresh_toggles()
	_posicionar_previews()
	get_viewport().size_changed.connect(_posicionar_previews)
	_animate_in()

func _iniciar(dois_jogadores: bool) -> void:
	GameSession.modo_1_jogador = not dois_jogadores
	get_tree().change_scene_to_file("res://scenes/nomes.tscn")

func _set_melhor_de(v: int) -> void:
	ConfigLoader.melhor_de = v
	ConfigLoader.salvar()
	_refresh_toggles()

func _toggle_efeitos() -> void:
	ConfigLoader.menos_efetos = not ConfigLoader.menos_efetos
	ConfigLoader.salvar()
	_refresh_toggles()

func _ciclar_janela() -> void:
	var presets := ConfigLoader.JANELAS
	var idx := presets.find(ConfigLoader.janela_preset)
	if idx == -1:
		idx = 0
	idx = (idx + 1) % presets.size()
	ConfigLoader.janela_preset = presets[idx]
	ConfigLoader.salvar()
	ConfigLoader.aplicar_janela()
	_refresh_toggles()

func _refresh_toggles() -> void:
	for pair in [[btn_md1, 1], [btn_md3, 3], [btn_md5, 5]]:
		var btn: Button = pair[0]
		var v: int = pair[1]
		var active = ConfigLoader.melhor_de == v
		UIStyle.style_button(btn, active)
		btn.text = "Melhor de %d" % v
	btn_efeitos.text = "Efeitos reduzidos: %s" % ("ON" if ConfigLoader.menos_efetos else "OFF")
	UIStyle.style_button(btn_efeitos, ConfigLoader.menos_efetos)
	btn_janela.text = "Tamanho: %s" % ConfigLoader.janela_preset

func _setup_preview(sprite: AnimatedSprite2D, personagem: String, flip: bool) -> void:
	var path := "res://resources/%s_frames.tres" % personagem
	var frames = load(path)
	if frames is SpriteFrames:
		sprite.sprite_frames = frames
		sprite.play("idle")
	sprite.flip_h = flip
	sprite.modulate = Color(1, 1, 1, 0.85)

func _animate_in() -> void:
	panel.modulate.a = 0.0
	panel.position.y += 20
	var t := create_tween().set_parallel(true)
	t.tween_property(panel, "modulate:a", 1.0, 0.35)
	t.tween_property(panel, "position:y", panel.position.y - 20, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	title.pivot_offset = title.size / 2.0
	title.resized.connect(func(): title.pivot_offset = title.size / 2.0)
	var float_t := create_tween().set_loops()
	float_t.tween_property(title, "scale", Vector2(1.02, 1.02), 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	float_t.tween_property(title, "scale", Vector2.ONE, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _posicionar_previews() -> void:
	var vp := get_viewport_rect().size
	if preview_left:
		preview_left.position = Vector2(vp.x * 0.15, vp.y * 0.67)
	if preview_right:
		preview_right.position = Vector2(vp.x * 0.85, vp.y * 0.67)
