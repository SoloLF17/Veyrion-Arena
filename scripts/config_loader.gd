extends Node

const CONFIG_PATH := "user://arena_config.json"
const JANELAS := ["960x640", "1440x960", "1920x1280", "Tela cheia"]
const DIFICULDADES := ["facil", "media", "dificil"]
const ACOES_ATALHO := ["attack", "special", "heal", "jump", "extra"]
const ATALHOS_PADRAO := ["f", "g", "h", "space", "j"]

# Ações remapeáveis do modo 3D (P1)
const CONTROLES_P1 := [
	{"acao": "p1_forward", "label": "Mover Frente"},
	{"acao": "p1_back", "label": "Mover Trás"},
	{"acao": "p1_left", "label": "Mover Esquerda"},
	{"acao": "p1_right", "label": "Mover Direita"},
	{"acao": "p1_jump", "label": "Pular"},
	{"acao": "p1_dash", "label": "Dash"},
	{"acao": "p1_dodge", "label": "Dodge (F)"},
	{"acao": "p1_heal", "label": "Cura (E)"},
	{"acao": "p1_lockon", "label": "Lock-on"},
	{"acao": "p1_attack", "label": "Ataque (teclado opc.)"},
	{"acao": "p1_special", "label": "Especial (teclado opc.)"},
]

var menos_efetos: bool = false
var janela_preset: String = "960x640"
var melhor_de: int = 3
var dificuldade: String = "media"
var atalhos: Array = ATALHOS_PADRAO.duplicate()
var mouse_sensibilidade: float = 0.003
var camera_distancia: float = 7.0
var camera_modo: String = "terceira_pessoa" # "terceira_pessoa" | "primeira_pessoa"
var camera_fov: float = 75.0
var controles_p1: Dictionary = {} # acao -> physical_keycode (int)
var crosshair_tamanho: float = 12.0
var crosshair_cor: Color = Color(1, 1, 1, 0.9)

func _ready() -> void:
	carregar()
	aplicar_janela()
	aplicar_controles()

func carregar() -> void:
	if not FileAccess.file_exists(CONFIG_PATH):
		return
	var f := FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	menos_efetos = bool(parsed.get("menos_efetos", menos_efetos))
	if parsed.has("efeitos_reduzidos"):
		menos_efetos = bool(parsed.get("efeitos_reduzidos", menos_efetos))
	janela_preset = str(parsed.get("janela", janela_preset))
	if not JANELAS.has(janela_preset):
		janela_preset = "960x640"
	melhor_de = int(parsed.get("melhor_de", melhor_de))
	if not [1, 3, 5].has(melhor_de):
		melhor_de = 3
	dificuldade = str(parsed.get("dificuldade", dificuldade))
	if not DIFICULDADES.has(dificuldade):
		dificuldade = "media"
	var lidos = parsed.get("atalhos", [])
	if typeof(lidos) == TYPE_ARRAY:
		atalhos = []
		for i in range(ATALHOS_PADRAO.size()):
			var v = lidos[i] if i < lidos.size() else ATALHOS_PADRAO[i]
			atalhos.append(str(v))
	else:
		atalhos = ATALHOS_PADRAO.duplicate()
	mouse_sensibilidade = clampf(float(parsed.get("mouse_sensibilidade", mouse_sensibilidade)), 0.0005, 0.02)
	camera_distancia = clampf(float(parsed.get("camera_distancia", camera_distancia)), 3.0, 14.0)
	var cc = parsed.get("controles_p1", {})
	if typeof(cc) == TYPE_DICTIONARY:
		controles_p1 = {}
		for k in cc.keys():
			controles_p1[str(k)] = int(cc[k])
	crosshair_tamanho = clampf(float(parsed.get("crosshair_tamanho", crosshair_tamanho)), 4.0, 40.0)
	var cc_cor = str(parsed.get("crosshair_cor", ""))
	if cc_cor != "":
		crosshair_cor = Color.from_string(cc_cor, crosshair_cor)
	camera_modo = str(parsed.get("camera_modo", camera_modo))
	if not ["terceira_pessoa", "primeira_pessoa"].has(camera_modo):
		camera_modo = "terceira_pessoa"
	camera_fov = clampf(float(parsed.get("camera_fov", camera_fov)), 60.0, 110.0)

func salvar() -> void:
	var data := {
		"janela": janela_preset,
		"atalhos": atalhos,
		"melhor_de": melhor_de,
		"efeitos_reduzidos": menos_efetos,
		"menos_efetos": menos_efetos,
		"dificuldade": dificuldade,
		"mouse_sensibilidade": mouse_sensibilidade,
		"camera_distancia": camera_distancia,
		"controles_p1": controles_p1,
		"crosshair_tamanho": crosshair_tamanho,
		"crosshair_cor": crosshair_cor.to_html(true),
		"camera_modo": camera_modo,
		"camera_fov": camera_fov,
	}
	var f := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))

func aplicar_controles() -> void:
	for item in CONTROLES_P1:
		var acao: String = str(item.get("acao", ""))
		if acao == "" or not InputMap.has_action(acao):
			continue
		if not controles_p1.has(acao):
			continue
		var keycode := int(controles_p1[acao])
		if keycode <= 0:
			continue
		# Remove eventos de teclado existentes e adiciona o novo
		var to_remove: Array = []
		for ev in InputMap.action_get_events(acao):
			if ev is InputEventKey:
				to_remove.append(ev)
		for ev in to_remove:
			InputMap.action_erase_event(acao, ev)
		var new_ev := InputEventKey.new()
		new_ev.physical_keycode = keycode as Key
		new_ev.keycode = keycode as Key
		InputMap.action_add_event(acao, new_ev)

func get_key_label_for_action(acao: String) -> String:
	if not InputMap.has_action(acao):
		return "-"
	for ev in InputMap.action_get_events(acao):
		if ev is InputEventKey:
			var kc: int = int(ev.physical_keycode) if int(ev.physical_keycode) != 0 else int(ev.keycode)
			if kc != 0:
				return OS.get_keycode_string(kc)
		if ev is InputEventMouseButton:
			match ev.button_index:
				MOUSE_BUTTON_LEFT: return "Mouse Esq."
				MOUSE_BUTTON_RIGHT: return "Mouse Dir."
				MOUSE_BUTTON_MIDDLE: return "Mouse Meio"
				_: return "Mouse %d" % ev.button_index
	return "-"

func set_controle_p1(acao: String, keycode: int) -> void:
	controles_p1[acao] = keycode
	salvar()
	aplicar_controles()

func reset_controles_p1() -> void:
	controles_p1.clear()
	salvar()
	# Recarrega defaults do InputMap do projeto é complicado em runtime; 
	# solução simples: recarregar do project.godot não é trivial. Em vez disso,
	# guardamos defaults na primeira carga. Para simplicidade, apenas limpamos e aplicamos defaults conhecidos.
	_aplicar_defaults_p1()

func _aplicar_defaults_p1() -> void:
	var defaults := {
		"p1_forward": KEY_W,
		"p1_back": KEY_S,
		"p1_left": KEY_A,
		"p1_right": KEY_D,
		"p1_jump": KEY_SPACE,
		"p1_dash": KEY_SHIFT,
		"p1_dodge": KEY_Q,
		"p1_lockon": KEY_TAB,
		"p1_attack": KEY_F,
		"p1_special": KEY_G,
		"p1_heal": KEY_H,
		"p1_slot1": KEY_1,
		"p1_slot2": KEY_2,
		"p1_slot3": KEY_3,
		"p1_slot4": KEY_4,
	}
	for acao in defaults.keys():
		if InputMap.has_action(acao):
			var to_remove: Array = []
			for ev in InputMap.action_get_events(acao):
				if ev is InputEventKey:
					to_remove.append(ev)
			for ev in to_remove:
				InputMap.action_erase_event(acao, ev)
			var new_ev := InputEventKey.new()
			new_ev.physical_keycode = defaults[acao]
			new_ev.keycode = defaults[acao]
			InputMap.action_add_event(acao, new_ev)

func aplicar_janela() -> void:
	var window := get_window()
	if window == null:
		push_warning("ConfigLoader: get_window() returned null")
		return
	print("ConfigLoader: Aplicando janela: %s" % janela_preset)
	if janela_preset == "Tela cheia":
		window.mode = Window.MODE_FULLSCREEN
		print("ConfigLoader: Modo tela cheia aplicado")
		return
	window.mode = Window.MODE_WINDOWED
	var parts := janela_preset.split("x")
	if parts.size() == 2:
		var w := int(parts[0])
		var h := int(parts[1])
		window.size = Vector2i(w, h)
		print("ConfigLoader: Tamanho aplicado: %dx%d" % [w, h])
	else:
		push_warning("ConfigLoader: Formato de janela inválido: %s" % janela_preset)
