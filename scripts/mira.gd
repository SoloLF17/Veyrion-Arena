extends Control

signal close_requested

@onready var panel: PanelContainer = $Center/Panel
@onready var title: Label = $Center/Panel/VBox/Title
@onready var mira_size_slider: HSlider = $Center/Panel/VBox/Content/MiraSizeBox/MiraSizeSlider
@onready var mira_size_value: Label = $Center/Panel/VBox/Content/MiraSizeBox/MiraSizeValue
@onready var mira_color_picker: ColorPickerButton = $Center/Panel/VBox/Content/MiraColorBox/MiraColorPicker
@onready var btn_voltar: Button = $Center/Panel/VBox/BtnVoltar

func _ready() -> void:
	if get_node_or_null("/root/MusicManager"):
		get_node("/root/MusicManager").play_menu()
	UIStyle.make_bg(self)
	UIStyle.style_panel(panel)
	UIStyle.style_title(title)
	title.text = "MIRA"
	UIStyle.style_button(btn_voltar)
	UIStyle.wire_button_animations(btn_voltar)
	for lbl in [
		$Center/Panel/VBox/Content/MiraSizeBox/MiraSizeLabel,
		$Center/Panel/VBox/Content/MiraColorBox/MiraColorLabel,
	]:
		UIStyle.style_label(lbl, 16, UIStyle.COL_MUTED)
	UIStyle.style_label(mira_size_value, 14, UIStyle.COL_TEXT)

	mira_size_slider.value = ConfigLoader.crosshair_tamanho
	mira_color_picker.color = ConfigLoader.crosshair_cor
	_atualizar_mira_size_label()

	mira_size_slider.value_changed.connect(_on_mira_size)
	mira_color_picker.color_changed.connect(_on_mira_color)
	btn_voltar.pressed.connect(_on_voltar)
	btn_voltar.grab_focus()

func _on_mira_size(v: float) -> void:
	ConfigLoader.crosshair_tamanho = v
	_atualizar_mira_size_label()
	ConfigLoader.salvar()

func _on_mira_color(c: Color) -> void:
	ConfigLoader.crosshair_cor = c
	ConfigLoader.salvar()

func _atualizar_mira_size_label() -> void:
	if mira_size_value:
		mira_size_value.text = "%d" % int(ConfigLoader.crosshair_tamanho)

func _on_voltar() -> void:
	if GameSession.pause_overlay_mode:
		close_requested.emit()
		queue_free()
		return
	get_tree().change_scene_to_file("res://scenes/opcoes.tscn")
