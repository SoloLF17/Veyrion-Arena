extends Control

signal close_requested

@onready var panel: PanelContainer = $Center/Panel
@onready var title: Label = $Center/Panel/VBox/Title
@onready var chk_menos_efeitos: CheckButton = $Center/Panel/VBox/MenosEfeitos
@onready var opt_melhor_de: OptionButton = $Center/Panel/VBox/MelhorDe
@onready var opt_dificuldade: OptionButton = $Center/Panel/VBox/Dificuldade
@onready var opt_janela: OptionButton = $Center/Panel/VBox/Janela
@onready var dist_slider: HSlider = $Center/Panel/VBox/DistSlider
@onready var dist_value: Label = $Center/Panel/VBox/DistValue
@onready var opt_cam_mode: OptionButton = $Center/Panel/VBox/CamMode
@onready var fov_slider: HSlider = $Center/Panel/VBox/FovBox/FovSlider
@onready var fov_value: Label = $Center/Panel/VBox/FovBox/FovValue
@onready var mira_size_slider: HSlider = $Center/Panel/VBox/MiraSizeBox/MiraSizeSlider
@onready var mira_size_value: Label = $Center/Panel/VBox/MiraSizeBox/MiraSizeValue
@onready var mira_color_picker: ColorPickerButton = $Center/Panel/VBox/MiraColorBox/MiraColorPicker
@onready var btn_controles: Button = $Center/Panel/VBox/BtnControles
@onready var btn_voltar: Button = $Center/Panel/VBox/BtnVoltar

const MELHOR_DE_VALORES := [1, 3, 5]

func _ready() -> void:
	UIStyle.make_bg(self)
	UIStyle.style_panel(panel)
	UIStyle.style_title(title)
	for opt in [opt_melhor_de, opt_dificuldade, opt_janela, opt_cam_mode]:
		UIStyle.style_option(opt)
	UIStyle.style_button(btn_controles)
	UIStyle.style_button(btn_voltar)
	UIStyle.wire_button_animations(btn_controles)
	UIStyle.wire_button_animations(btn_voltar)
	for lbl in [
		$Center/Panel/VBox/LblMelhor, $Center/Panel/VBox/LblDificuldade, $Center/Panel/VBox/LblJanela,
		$Center/Panel/VBox/LblDist, $Center/Panel/VBox/LblCamMode, $Center/Panel/VBox/LblFov,
		$Center/Panel/VBox/LblMira,
		$Center/Panel/VBox/MiraSizeBox/MiraSizeLabel, $Center/Panel/VBox/MiraColorBox/MiraColorLabel
	]:
		UIStyle.style_label(lbl, 16, UIStyle.COL_MUTED)
	UIStyle.style_label(dist_value, 14, UIStyle.COL_TEXT)
	UIStyle.style_label(fov_value, 14, UIStyle.COL_TEXT)
	UIStyle.style_label(mira_size_value, 14, UIStyle.COL_TEXT)
	chk_menos_efeitos.add_theme_font_size_override("font_size", 18)
	chk_menos_efeitos.add_theme_color_override("font_color", UIStyle.COL_TEXT)

	chk_menos_efeitos.button_pressed = ConfigLoader.menos_efetos
	for v in MELHOR_DE_VALORES:
		opt_melhor_de.add_item("Melhor de %d" % v)
	opt_melhor_de.selected = max(0, MELHOR_DE_VALORES.find(int(ConfigLoader.melhor_de)))
	for d in ConfigLoader.DIFICULDADES:
		opt_dificuldade.add_item(d.capitalize())
	opt_dificuldade.selected = max(0, ConfigLoader.DIFICULDADES.find(ConfigLoader.dificuldade))
	for j in ConfigLoader.JANELAS:
		opt_janela.add_item(j)
	opt_janela.selected = max(0, ConfigLoader.JANELAS.find(ConfigLoader.janela_preset))
	dist_slider.value = ConfigLoader.camera_distancia
	_atualizar_dist_label()
	opt_cam_mode.clear()
	opt_cam_mode.add_item("Terceira Pessoa")
	opt_cam_mode.add_item("Primeira Pessoa")
	opt_cam_mode.selected = 1 if ConfigLoader.camera_modo == "primeira_pessoa" else 0
	fov_slider.value = ConfigLoader.camera_fov
	_atualizar_fov_label()
	mira_size_slider.value = ConfigLoader.crosshair_tamanho
	mira_color_picker.color = ConfigLoader.crosshair_cor
	_atualizar_mira_size_label()

	chk_menos_efeitos.toggled.connect(_on_menos_efeitos)
	opt_melhor_de.item_selected.connect(_on_melhor_de)
	opt_dificuldade.item_selected.connect(_on_dificuldade)
	opt_janela.item_selected.connect(_on_janela)
	dist_slider.value_changed.connect(_on_dist)
	opt_cam_mode.item_selected.connect(_on_cam_mode)
	fov_slider.value_changed.connect(_on_fov)
	mira_size_slider.value_changed.connect(_on_mira_size)
	mira_color_picker.color_changed.connect(_on_mira_color)
	btn_controles.pressed.connect(_on_controles)
	btn_voltar.pressed.connect(_on_voltar)
	btn_voltar.grab_focus()

func _on_menos_efeitos(v: bool) -> void:
	ConfigLoader.menos_efetos = v
	ConfigLoader.salvar()

func _on_melhor_de(idx: int) -> void:
	ConfigLoader.melhor_de = MELHOR_DE_VALORES[idx]
	ConfigLoader.salvar()

func _on_dificuldade(idx: int) -> void:
	ConfigLoader.dificuldade = ConfigLoader.DIFICULDADES[idx]
	ConfigLoader.salvar()

func _on_janela(idx: int) -> void:
	ConfigLoader.janela_preset = ConfigLoader.JANELAS[idx]
	ConfigLoader.salvar()
	ConfigLoader.aplicar_janela()

func _on_dist(v: float) -> void:
	ConfigLoader.camera_distancia = v
	_atualizar_dist_label()
	ConfigLoader.salvar()
	_aplicar_camera_config()

func _atualizar_dist_label() -> void:
	if dist_value:
		dist_value.text = "%.1f" % ConfigLoader.camera_distancia

func _aplicar_camera_config() -> void:
	var cam = get_tree().get_first_node_in_group("camera_3d")
	if cam:
		if "distancia" in cam:
			cam.distancia = ConfigLoader.camera_distancia

func _on_controles() -> void:
	if GameSession.pause_overlay_mode:
		var scene = load("res://scenes/controles.tscn")
		if scene is PackedScene:
			var inst = scene.instantiate()
			inst.set_meta("pause_overlay_sub", true)
			get_parent().add_child(inst)
			inst.tree_exited.connect(func(): visible = true; btn_voltar.grab_focus())
			visible = false
		return
	get_tree().change_scene_to_file("res://scenes/controles.tscn")

func _on_voltar() -> void:
	if GameSession.pause_overlay_mode:
		close_requested.emit()
		queue_free()
		return
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _on_mira_size(v: float) -> void:
	ConfigLoader.crosshair_tamanho = v
	_atualizar_mira_size_label()
	ConfigLoader.salvar()

func _on_mira_color(c: Color) -> void:
	ConfigLoader.crosshair_cor = c
	ConfigLoader.salvar()

func _on_cam_mode(idx: int) -> void:
	ConfigLoader.camera_modo = "primeira_pessoa" if idx == 1 else "terceira_pessoa"
	ConfigLoader.salvar()

func _on_fov(v: float) -> void:
	ConfigLoader.camera_fov = v
	_atualizar_fov_label()
	ConfigLoader.salvar()

func _atualizar_fov_label() -> void:
	if fov_value:
		fov_value.text = "%d" % int(ConfigLoader.camera_fov)

func _atualizar_mira_size_label() -> void:
	if mira_size_value:
		mira_size_value.text = "%d" % int(ConfigLoader.crosshair_tamanho)
