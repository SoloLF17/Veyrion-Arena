extends Control

signal close_requested

@onready var panel: PanelContainer = $Center/Panel
@onready var title: Label = $Center/Panel/VBox/Title
@onready var chk_menos_efeitos: CheckButton = $Center/Panel/VBox/MenosEfeitos
@onready var btn_tela: Button = $Center/Panel/VBox/BtnTela
@onready var btn_mira: Button = $Center/Panel/VBox/BtnMira
@onready var btn_controles: Button = $Center/Panel/VBox/BtnControles
@onready var btn_voltar: Button = $Center/Panel/VBox/BtnVoltar

func _ready() -> void:
	if get_node_or_null("/root/MusicManager"):
		get_node("/root/MusicManager").play_menu()
	UIStyle.make_bg(self)
	UIStyle.style_panel(panel)
	UIStyle.style_title(title)
	title.text = "CONFIGURAÇÕES"

	UIStyle.style_button(btn_tela)
	UIStyle.style_button(btn_mira)
	UIStyle.style_button(btn_controles)
	UIStyle.style_button(btn_voltar)
	for b in [btn_tela, btn_mira, btn_controles, btn_voltar]:
		UIStyle.wire_button_animations(b)

	chk_menos_efeitos.add_theme_font_size_override("font_size", 18)
	chk_menos_efeitos.add_theme_color_override("font_color", UIStyle.COL_TEXT)
	chk_menos_efeitos.button_pressed = ConfigLoader.menos_efetos
	chk_menos_efeitos.toggled.connect(func(v: bool):
		ConfigLoader.menos_efetos = v
		ConfigLoader.salvar()
	)

	btn_tela.pressed.connect(func(): _abrir_subscene("res://scenes/tela.tscn"))
	btn_mira.pressed.connect(func(): _abrir_subscene("res://scenes/mira.tscn"))
	btn_controles.pressed.connect(func(): _abrir_subscene("res://scenes/controles.tscn"))
	btn_voltar.pressed.connect(_on_voltar)
	btn_voltar.grab_focus()

func _abrir_subscene(path: String) -> void:
	if GameSession.pause_overlay_mode:
		var scene = load(path)
		if scene is PackedScene:
			var inst = scene.instantiate()
			inst.set_meta("pause_overlay_sub", true)
			get_parent().add_child(inst)
			inst.tree_exited.connect(func():
				visible = true
				btn_voltar.grab_focus()
			)
			visible = false
		return
	get_tree().change_scene_to_file(path)

func _on_voltar() -> void:
	if GameSession.pause_overlay_mode:
		close_requested.emit()
		queue_free()
		return
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
