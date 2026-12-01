extends Control

signal close_requested

@onready var panel: PanelContainer = $Center/Panel
@onready var title: Label = $Center/Panel/VBox/Title
@onready var opt_janela: OptionButton = $Center/Panel/VBox/Content/Janela
@onready var opt_cam_mode: OptionButton = $Center/Panel/VBox/Content/CamMode
@onready var dist_slider: HSlider = $Center/Panel/VBox/Content/DistSlider
@onready var dist_value: Label = $Center/Panel/VBox/Content/DistValue
@onready var fov_slider: HSlider = $Center/Panel/VBox/Content/FovBox/FovSlider
@onready var fov_value: Label = $Center/Panel/VBox/Content/FovBox/FovValue
@onready var btn_voltar: Button = $Center/Panel/VBox/BtnVoltar

func _ready() -> void:
	if get_node_or_null("/root/MusicManager"):
		get_node("/root/MusicManager").play_menu()
	UIStyle.make_bg(self)
	UIStyle.style_panel(panel)
	UIStyle.style_title(title)
	title.text = "TELA"
	for opt in [opt_janela, opt_cam_mode]:
		UIStyle.style_option(opt)
	UIStyle.style_button(btn_voltar)
	UIStyle.wire_button_animations(btn_voltar)
	for lbl in [
		$Center/Panel/VBox/Content/LblJanela,
		$Center/Panel/VBox/Content/LblCamMode,
		$Center/Panel/VBox/Content/LblDist,
		$Center/Panel/VBox/Content/LblFov,
	]:
		UIStyle.style_label(lbl, 16, UIStyle.COL_MUTED)
	UIStyle.style_label(dist_value, 14, UIStyle.COL_TEXT)
	UIStyle.style_label(fov_value, 14, UIStyle.COL_TEXT)

	for j in ConfigLoader.JANELAS:
		opt_janela.add_item(j)
	opt_janela.selected = max(0, ConfigLoader.JANELAS.find(ConfigLoader.janela_preset))
	opt_cam_mode.clear()
	opt_cam_mode.add_item("Terceira Pessoa")
	opt_cam_mode.add_item("Primeira Pessoa")
	opt_cam_mode.selected = 1 if ConfigLoader.camera_modo == "primeira_pessoa" else 0
	dist_slider.value = ConfigLoader.camera_distancia
	_atualizar_dist_label()
	fov_slider.value = ConfigLoader.camera_fov
	_atualizar_fov_label()

	opt_janela.item_selected.connect(_on_janela)
	opt_cam_mode.item_selected.connect(_on_cam_mode)
	dist_slider.value_changed.connect(_on_dist)
	fov_slider.value_changed.connect(_on_fov)
	btn_voltar.pressed.connect(_on_voltar)
	btn_voltar.grab_focus()

func _on_janela(idx: int) -> void:
	ConfigLoader.janela_preset = ConfigLoader.JANELAS[idx]
	ConfigLoader.salvar()
	ConfigLoader.aplicar_janela()

func _on_cam_mode(idx: int) -> void:
	ConfigLoader.camera_modo = "primeira_pessoa" if idx == 1 else "terceira_pessoa"
	ConfigLoader.salvar()

func _on_dist(v: float) -> void:
	ConfigLoader.camera_distancia = v
	_atualizar_dist_label()
	ConfigLoader.salvar()
	var cam = get_tree().get_first_node_in_group("camera_3d")
	if cam and "distancia" in cam:
		cam.distancia = ConfigLoader.camera_distancia

func _atualizar_dist_label() -> void:
	if dist_value:
		dist_value.text = "%.1f" % ConfigLoader.camera_distancia

func _on_fov(v: float) -> void:
	ConfigLoader.camera_fov = v
	_atualizar_fov_label()
	ConfigLoader.salvar()

func _atualizar_fov_label() -> void:
	if fov_value:
		fov_value.text = "%d" % int(ConfigLoader.camera_fov)

func _on_voltar() -> void:
	if GameSession.pause_overlay_mode:
		close_requested.emit()
		queue_free()
		return
	get_tree().change_scene_to_file("res://scenes/opcoes.tscn")
