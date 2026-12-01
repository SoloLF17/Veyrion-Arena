extends Control

signal close_requested

@onready var panel: PanelContainer = $Center/Panel
@onready var title: Label = $Center/Panel/VBox/Title
@onready var sens_slider: HSlider = $Center/Panel/VBox/SensBox/SensSlider
@onready var sens_value: Label = $Center/Panel/VBox/SensBox/SensValue
@onready var controls_list: VBoxContainer = $Center/Panel/VBox/Scroll/ControlsList
@onready var btn_reset: Button = $Center/Panel/VBox/BottomRow/BtnReset
@onready var btn_voltar: Button = $Center/Panel/VBox/BottomRow/BtnVoltar
@onready var lbl_sens: Label = $Center/Panel/VBox/SensBox/LblSens
@onready var lbl_info: Label = $Center/Panel/VBox/LblInfo

var _waiting_action: String = ""
var _waiting_button: Button = null
var _action_buttons: Dictionary = {} # acao -> Button

func _ready() -> void:
	if Engine.has_singleton("MusicManager") or get_node_or_null("/root/MusicManager"):
		get_node("/root/MusicManager").play_menu()
	UIStyle.make_bg(self)
	UIStyle.style_panel(panel)
	UIStyle.style_title(title)
	UIStyle.style_label(lbl_sens, 16, UIStyle.COL_MUTED)
	UIStyle.style_label(sens_value, 14, UIStyle.COL_TEXT)
	UIStyle.style_label(lbl_info, 14, UIStyle.COL_MUTED)
	UIStyle.style_button(btn_reset)
	UIStyle.style_button(btn_voltar)
	UIStyle.wire_button_animations(btn_reset)
	UIStyle.wire_button_animations(btn_voltar)

	# Reduzir menu em 50%
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.5, 0.5)
	panel.resized.connect(func():
		panel.pivot_offset = panel.size / 2.0
	)

	sens_slider.value = ConfigLoader.mouse_sensibilidade
	_atualizar_sens_label()
	sens_slider.value_changed.connect(_on_sens)

	btn_reset.pressed.connect(_on_reset)
	btn_voltar.pressed.connect(_on_voltar)

	_construir_lista()
	btn_voltar.grab_focus()

func _construir_lista() -> void:
	for c in controls_list.get_children():
		c.queue_free()
	_action_buttons.clear()
	for item in ConfigLoader.CONTROLES_P1:
		var acao: String = str(item.get("acao", ""))
		var label_text: String = str(item.get("label", acao))
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var lbl := Label.new()
		lbl.text = label_text
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.custom_minimum_size = Vector2(220, 0)
		UIStyle.style_label(lbl, 16, UIStyle.COL_TEXT)
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(160, 36)
		btn.text = ConfigLoader.get_key_label_for_action(acao)
		UIStyle.style_button(btn)
		UIStyle.wire_button_animations(btn)
		btn.pressed.connect(_on_rebind_pressed.bind(acao, btn))
		row.add_child(btn)

		controls_list.add_child(row)
		_action_buttons[acao] = btn

func _on_rebind_pressed(acao: String, btn: Button) -> void:
	if _waiting_button and is_instance_valid(_waiting_button):
		_waiting_button.text = ConfigLoader.get_key_label_for_action(_waiting_action)
	_waiting_action = acao
	_waiting_button = btn
	btn.text = "Pressione uma tecla..."
	btn.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if _waiting_action == "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		accept_event()
		if event.keycode == KEY_ESCAPE:
			_cancelar_espera()
			return
		var keycode: int = int(event.physical_keycode) if int(event.physical_keycode) != 0 else int(event.keycode)
		if keycode == 0:
			return
		ConfigLoader.set_controle_p1(_waiting_action, keycode)
		if _waiting_button and is_instance_valid(_waiting_button):
			_waiting_button.text = ConfigLoader.get_key_label_for_action(_waiting_action)
		_waiting_action = ""
		_waiting_button = null
	elif event is InputEventMouseButton and event.pressed:
		# Ignora clique esquerdo/direito para não capturar acidentalmente durante UI; permite botões extras
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			return
		accept_event()
		# Não suportamos remap de mouse por enquanto; cancela
		_cancelar_espera()

func _cancelar_espera() -> void:
	if _waiting_button and is_instance_valid(_waiting_button) and _waiting_action != "":
		_waiting_button.text = ConfigLoader.get_key_label_for_action(_waiting_action)
	_waiting_action = ""
	_waiting_button = null

func _on_sens(v: float) -> void:
	ConfigLoader.mouse_sensibilidade = v
	_atualizar_sens_label()
	ConfigLoader.salvar()
	_aplicar_camera_config()

func _atualizar_sens_label() -> void:
	if sens_value:
		sens_value.text = "%.4f" % ConfigLoader.mouse_sensibilidade

func _aplicar_camera_config() -> void:
	var cam = get_tree().get_first_node_in_group("camera_3d")
	if cam and "sensibilidade_mouse" in cam:
		cam.sensibilidade_mouse = ConfigLoader.mouse_sensibilidade

func _on_reset() -> void:
	ConfigLoader.reset_controles_p1()
	_construir_lista()

func _on_voltar() -> void:
	if GameSession.pause_overlay_mode:
		close_requested.emit()
		queue_free()
		return
	get_tree().change_scene_to_file("res://scenes/opcoes.tscn")
