extends Control
class_name ControlsHUD

## HUD de controles contextual - mostra dicas de teclas de forma inteligente
## Segue princípios: safe zone, progressive disclosure, contextual visibility, readability

signal controls_visibility_changed(visible: bool)

@export var auto_hide_delay: float = 4.0  # segundos para auto-esconder
@export var fade_duration: float = 0.25  # duração do fade in/out
@export var hold_to_show_key: String = "ui_cancel"  # tecla para mostrar (ESC)

var _visible: bool = false
var _target_alpha: float = 0.0
var _current_alpha: float = 0.0
var _hide_timer: float = 0.0
var _holding_show: bool = false

@onready var container: PanelContainer = get_node_or_null("Container")
@onready var p1_container: VBoxContainer = get_node_or_null("Container/HBox/P1Controls")
@onready var p2_container: VBoxContainer = get_node_or_null("Container/HBox/P2Controls")
@onready var hint_label: Label = get_node_or_null("Container/HintLabel")

# Estilos de cores por jogador
const P1_COLOR = Color(0.3, 0.6, 1.0, 1)
const P2_COLOR = Color(1.0, 0.5, 0.3, 1)
const TEXT_COLOR = Color(0.95, 0.95, 1.0, 1)
const TEXT_DIM = Color(0.7, 0.75, 0.85, 1)
const PANEL_BG = Color(0.02, 0.03, 0.06, 0.85)
const PANEL_BORDER = Color(0.2, 0.4, 0.7, 0.6)

func _ready() -> void:
	if not container:
		return
	_setup_styles()
	container.modulate.a = 0.0
	container.visible = false
	
	# Conecta sinais de input para detectar hold
	# (o input real é tratado no _unhandled_input do ArenaManager)

func _process(delta: float) -> void:
	if not container:
		return
	# Animação suave de alpha
	if abs(_current_alpha - _target_alpha) > 0.01:
		_current_alpha = lerp(_current_alpha, _target_alpha, min(1.0, delta / fade_duration))
		container.modulate.a = _current_alpha
		if _target_alpha <= 0.01 and _current_alpha <= 0.01:
			container.visible = false
	
	# Timer de auto-hide
	if _visible and not _holding_show:
		_hide_timer -= delta
		if _hide_timer <= 0.0:
			_hide()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		# Segurar tecla para mostrar controles
		if event.keycode == KEY_ESCAPE and event.pressed and not event.echo:
			_holding_show = true
			_show()
		elif event.keycode == KEY_ESCAPE and not event.pressed:
			_holding_show = false
			# Se não estava visível antes, esconde depois do delay
			if not _visible:
				_hide_timer = auto_hide_delay
			_start_hide_timer()

func _show() -> void:
	if not container:
		return
	if not _visible:
		_visible = true
		container.visible = true
		controls_visibility_changed.emit(true)
		_start_hide_timer()
	_target_alpha = 1.0

func _hide() -> void:
	if _visible:
		_visible = false
		controls_visibility_changed.emit(false)
	_target_alpha = 0.0

func _start_hide_timer() -> void:
	_hide_timer = auto_hide_delay

func set_player_names(p1_name: String, p2_name: String) -> void:
	if not p1_container or not p2_container:
		return
	var p1_title = p1_container.get_node_or_null("Title")
	var p2_title = p2_container.get_node_or_null("Title")
	if p1_title:
		p1_title.text = p1_name.to_upper()
	if p2_title:
		p2_title.text = p2_name.to_upper()

func set_characters(p1_char: String, p2_char: String) -> void:
	# Atualiza ícones ou textos específicos do personagem se necessário
	pass

func _setup_styles() -> void:
	if not container:
		return
	
	# Container principal
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = PANEL_BG
	panel_style.border_color = PANEL_BORDER
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 24
	panel_style.content_margin_right = 24
	panel_style.content_margin_top = 16
	panel_style.content_margin_bottom = 16
	container.add_theme_stylebox_override("panel", panel_style)
	
	# Hint label
	if hint_label:
		hint_label.add_theme_font_size_override("font_size", 14)
		hint_label.add_theme_color_override("font_color", Color(0.5, 0.55, 0.65, 1))
		hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
		hint_label.add_theme_constant_override("outline_size", 2)
		hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	# Estiliza labels dos controles
	_setup_control_labels(p1_container, P1_COLOR)
	_setup_control_labels(p2_container, P2_COLOR)

func _setup_control_labels(container: VBoxContainer, accent: Color) -> void:
	if not container:
		return
	
	for child in container.get_children():
		if child is Label:
			child.add_theme_font_size_override("font_size", 15)
			child.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
			child.add_theme_constant_override("outline_size", 2)
			
			if child.name == "Title":
				child.add_theme_color_override("font_color", accent)
				child.add_theme_font_size_override("font_size", 18)
			else:
				child.add_theme_color_override("font_color", TEXT_COLOR)
			
			child.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# Método estático para criar labels de controle padronizados
static func create_control_label(text: String, is_title: bool = false, accent: Color = Color.WHITE) -> Label:
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	
	if is_title:
		label.add_theme_font_size_override("font_size", 18)
		label.add_theme_color_override("font_color", accent)
	else:
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", TEXT_COLOR)
	
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", 2)
	
	return label

# Método para atualizar textos baseados no input_map real (rebind support)
func refresh_from_input_map(p1_group: String, p2_group: String) -> void:
	# Pega as teclas reais do InputMap
	var p1_attack = _get_action_text(p1_group, "attack")
	var p1_special = _get_action_text(p1_group, "special")
	var p1_heal = _get_action_text(p1_group, "heal")
	var p1_jump = _get_action_text(p1_group, "jump")
	var p1_dash = _get_action_text(p1_group, "dash")
	var p1_dodge = _get_action_text(p1_group, "dodge")
	var p1_down = _get_action_text(p1_group, "down")
	var p1_left = _get_action_text(p1_group, "left")
	var p1_right = _get_action_text(p1_group, "right")
	
	var p2_attack = _get_action_text(p2_group, "attack")
	var p2_special = _get_action_text(p2_group, "special")
	var p2_heal = _get_action_text(p2_group, "heal")
	var p2_jump = _get_action_text(p2_group, "jump")
	var p2_dash = _get_action_text(p2_group, "dash")
	var p2_dodge = _get_action_text(p2_group, "dodge")
	var p2_down = _get_action_text(p2_group, "down")
	var p2_left = _get_action_text(p2_group, "left")
	var p2_right = _get_action_text(p2_group, "right")
	
	# Atualiza labels (busca por texto parcial)
	_update_label_text(p1_container, "Attack", "LMB  →  Ataque Leve", "LMB  →  Ataque Leve")
	_update_label_text(p1_container, "Special", "RMB  →  Especial/Bloqueio", "RMB  →  Especial / Bloqueio (Guerreiro)")
	_update_label_text(p1_container, "Heal", "E  →  Curar", "%s  →  Curar" % [p1_heal])
	_update_label_text(p1_container, "Jump", "Space  →  Pular", "%s  →  Pular (2x no ar)" % [p1_jump])
	_update_label_text(p1_container, "Dash", "Shift  →  Dash", "%s  →  Dash" % [p1_dash])
	_update_label_text(p1_container, "Dodge", "F  →  Dodge", "%s  →  Dodge" % [p1_dodge])
	
	var p2_attack_btn = _get_action_text(p2_group, "attack")
	var p2_special_btn = _get_action_text(p2_group, "special")
	var p2_heal_btn = _get_action_text(p2_group, "heal")
	var p2_jump_btn = _get_action_text(p2_group, "jump")
	var p2_dash_btn = _get_action_text(p2_group, "dash")
	var p2_dodge_btn = _get_action_text(p2_group, "dodge")
	
	_update_label_text(p2_container, "Attack", "1  →  Ataque", "%s  →  Ataque Leve" % [p2_attack_btn])
	_update_label_text(p2_container, "Special", "2  →  Especial", "%s  →  Especial" % [p2_special_btn])
	_update_label_text(p2_container, "Heal", "3  →  Curar", "%s  →  Curar" % [p2_heal_btn])
	_update_label_text(p2_container, "Jump", "↑  →  Pular", "%s  →  Pular (2x no ar)" % [p2_jump_btn])
	_update_label_text(p2_container, "Dash", "Shift  →  Dash", "%s  →  Dash / Dash-Jump" % [p2_dash_btn])
	_update_label_text(p2_container, "Dodge", "Ctrl  →  Dodge", "%s  →  Dodge / Chase Dodge" % [p2_dodge_btn])

func _get_action_text(group: String, action: String) -> String:
	var action_name = "%s_%s" % [group, action]
	if InputMap.has_action(action_name):
		var events = InputMap.action_get_events(action_name)
		for evt in events:
			if evt is InputEventKey:
				return _keycode_to_text(evt.keycode)
			elif evt is InputEventJoypadButton:
				return _joypad_button_to_text(evt.button_index)
	return "?"

func _keycode_to_text(keycode: int) -> String:
	match keycode:
		KEY_A: return "A"
		KEY_B: return "B"
		KEY_C: return "C"
		KEY_D: return "D"
		KEY_E: return "E"
		KEY_F: return "F"
		KEY_G: return "G"
		KEY_H: return "H"
		KEY_I: return "I"
		KEY_J: return "J"
		KEY_K: return "K"
		KEY_L: return "L"
		KEY_M: return "M"
		KEY_N: return "N"
		KEY_O: return "O"
		KEY_P: return "P"
		KEY_Q: return "Q"
		KEY_R: return "R"
		KEY_S: return "S"
		KEY_T: return "T"
		KEY_U: return "U"
		KEY_V: return "V"
		KEY_W: return "W"
		KEY_X: return "X"
		KEY_Y: return "Y"
		KEY_Z: return "Z"
		KEY_SPACE: return "ESPACO"
		KEY_ENTER: return "ENTER"
		KEY_ESCAPE: return "ESC"
		KEY_TAB: return "TAB"
		KEY_SHIFT: return "SHIFT"
		KEY_CTRL: return "CTRL"
		KEY_ALT: return "ALT"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		KEY_0: return "0"
		KEY_1: return "1"
		KEY_2: return "2"
		KEY_3: return "3"
		KEY_4: return "4"
		KEY_5: return "5"
		KEY_6: return "6"
		KEY_7: return "7"
		KEY_8: return "8"
		KEY_9: return "9"
		KEY_F1: return "F1"
		KEY_F2: return "F2"
		KEY_F3: return "F3"
		KEY_F4: return "F4"
		KEY_F5: return "F5"
		KEY_F6: return "F6"
		KEY_F7: return "F7"
		KEY_F8: return "F8"
		KEY_F9: return "F9"
		KEY_F10: return "F10"
		KEY_F11: return "F11"
		KEY_F12: return "F12"
		KEY_SHIFT: return "SHIFT"
		KEY_CTRL: return "CTRL"
		KEY_ALT: return "ALT"
		KEY_META: return "META"
		_:
			return "?"

func _joypad_button_to_text(button: int) -> String:
	# Mapeamento padrão gamepad
	match button:
		0: return "[A]"      # A / Cross
		1: return "[B]"      # B / Circle
		2: return "[X]"      # X / Square
		3: return "[Y]"      # Y / Triangle
		4: return "[LB]"     # LB / L1
		5: return "[RB]"     # RB / R1
		6: return "[LT]"     # LT / L2
		7: return "[RT]"     # RT / R2
		8: return "[BACK]"   # Back / Select
		9: return "[START]"  # Start / Options
		10: return "[L3]"    # L3
		11: return "[R3]"    # R3
		12: return "[↑]"     # D-pad Up
		13: return "[↓]"     # D-pad Down
		14: return "[←]"     # D-pad Left
		15: return "[→]"     # D-pad Right
		_: return "[?]"

func _update_label_text(container: VBoxContainer, search: String, old_pattern: String, new_text: String) -> void:
	if not container:
		return
	for child in container.get_children():
		if child is Label and child.text.contains(search):
			child.text = new_text
			break