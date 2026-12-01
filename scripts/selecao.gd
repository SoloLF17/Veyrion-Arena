extends Control

const PERSONAGENS := ["guerreiro", "mago", "arqueiro"]
const NOMES := {"mago": "Mago", "guerreiro": "Guerreiro", "arqueiro": "Arqueiro"}
const DESCS := {
	"mago": "Especialista arcano. Alto dano mágico, mas frágil.",
	"guerreiro": "Tanque de combate corpo a corpo. Resistente e forte.",
	"arqueiro": "Caçador ágil à distância. Rápido e preciso."
}
const STATS := {
	"guerreiro": {"Vida": 95, "Ataque": 85, "Defesa": 90, "Especial": 60},
	"mago":      {"Vida": 70, "Ataque": 90, "Defesa": 45, "Especial": 95},
	"arqueiro":  {"Vida": 80, "Ataque": 70, "Defesa": 65, "Especial": 75},
}

@onready var panel: PanelContainer = $Center/Panel
@onready var title: Label = $Center/Panel/VBox/Title
@onready var status_label: Label = $Center/Panel/VBox/Status
@onready var btn_confirmar: Button = $Center/Panel/VBox/Actions/BtnConfirmar
@onready var btn_voltar: Button = $Center/Panel/VBox/Actions/BtnVoltar
@onready var match_settings: VBoxContainer = $Center/Panel/VBox/MatchSettings
@onready var lbl_match: Label = $Center/Panel/VBox/MatchSettings/LblMatch
@onready var lbl_md: Label = $Center/Panel/VBox/MatchSettings/MDRow/LblMD
@onready var btn_md1: Button = $Center/Panel/VBox/MatchSettings/MDRow/MD1
@onready var btn_md3: Button = $Center/Panel/VBox/MatchSettings/MDRow/MD3
@onready var btn_md5: Button = $Center/Panel/VBox/MatchSettings/MDRow/MD5
@onready var diff_row: HBoxContainer = $Center/Panel/VBox/MatchSettings/DiffRow
@onready var lbl_diff: Label = $Center/Panel/VBox/MatchSettings/DiffRow/LblDiff
@onready var opt_dificuldade: OptionButton = $Center/Panel/VBox/MatchSettings/DiffRow/Dificuldade

@onready var cards: Array[PanelContainer] = [
	$Center/Panel/VBox/Cards/Card0,
	$Center/Panel/VBox/Cards/Card1,
	$Center/Panel/VBox/Cards/Card2,
]

var _selecting_p1 := true
var _settings_step := false
var _p1_idx := 0
var _p2_idx := 1

func _ready() -> void:
	if get_node_or_null("/root/MusicManager"):
		get_node("/root/MusicManager").play_menu()
	UIStyle.make_bg(self)
	UIStyle.style_ornate_panel(panel)
	UIStyle.style_title(title, 40)
	UIStyle.style_subtitle(status_label)
	UIStyle.style_button(btn_confirmar, true, UIStyle.COL_ACCENT)
	UIStyle.style_button(btn_voltar, false, UIStyle.COL_MUTED)
	UIStyle.wire_button_animations(btn_confirmar)
	UIStyle.wire_button_animations(btn_voltar)
	btn_confirmar.text = "✓  CONFIRMAR"
	btn_voltar.text = "←  VOLTAR"

	# Configuração da partida (após escolha do personagem)
	UIStyle.style_label(lbl_match, 16, UIStyle.COL_ACCENT)
	lbl_match.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(lbl_md, 14, UIStyle.COL_MUTED)
	UIStyle.style_label(lbl_diff, 14, UIStyle.COL_MUTED)
	UIStyle.style_option(opt_dificuldade)
	for b in [btn_md1, btn_md3, btn_md5]:
		UIStyle.wire_button_animations(b)
	btn_md1.pressed.connect(func(): _set_melhor_de(1))
	btn_md3.pressed.connect(func(): _set_melhor_de(3))
	btn_md5.pressed.connect(func(): _set_melhor_de(5))
	opt_dificuldade.clear()
	for d in ConfigLoader.DIFICULDADES:
		opt_dificuldade.add_item(d.capitalize())
	opt_dificuldade.selected = max(0, ConfigLoader.DIFICULDADES.find(ConfigLoader.dificuldade))
	opt_dificuldade.item_selected.connect(func(idx):
		ConfigLoader.dificuldade = ConfigLoader.DIFICULDADES[idx]
		ConfigLoader.salvar()
	)
	_refresh_match_settings()

	_p1_idx = maxi(0, PERSONAGENS.find(GameSession.personagem1))
	_p2_idx = maxi(0, PERSONAGENS.find(GameSession.personagem2))
	if _p2_idx == _p1_idx:
		_p2_idx = (_p1_idx + 1) % PERSONAGENS.size()

	for i in range(cards.size()):
		_setup_card(i)
		var idx := i
		cards[i].gui_input.connect(func(ev): _on_card_input(idx, ev))
		cards[i].mouse_entered.connect(func(): _on_card_hover(idx, true))
		cards[i].mouse_exited.connect(func(): _on_card_hover(idx, false))

	btn_confirmar.pressed.connect(_on_confirmar)
	btn_voltar.pressed.connect(_on_voltar)
	btn_confirmar.grab_focus()

	_selecting_p1 = true
	_update_ui()
	_animate_in()

func _setup_card(i: int) -> void:
	var personagem: String = PERSONAGENS[i]
	var card := cards[i]
	var name_lbl: Label = card.get_node("VBox/Name")
	var desc_lbl: Label = card.get_node("VBox/Desc")
	var stats_box: VBoxContainer = card.get_node("VBox/Stats")
	var preview = card.get_node("VBox/PreviewWrap/Preview")

	name_lbl.text = NOMES[personagem].to_upper()
	UIStyle.style_label(name_lbl, 24, UIStyle.char_color(personagem))
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.text = DESCS[personagem]
	UIStyle.style_label(desc_lbl, 13, UIStyle.COL_MUTED)
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	if preview and preview.has_method("set_character"):
		preview.call("set_character", personagem)

	_build_stats(stats_box, personagem)
	_style_card(card, false, UIStyle.char_color(personagem))

func _build_stats(box: VBoxContainer, personagem: String) -> void:
	for c in box.get_children():
		c.queue_free()
	var stats: Dictionary = STATS.get(personagem, {})
	var col := UIStyle.char_color(personagem)
	for stat in ["Vida", "Ataque", "Defesa", "Especial"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := Label.new()
		lbl.text = stat
		lbl.custom_minimum_size = Vector2(62, 0)
		UIStyle.style_label(lbl, 12, UIStyle.COL_MUTED)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.max_value = 100
		bar.value = int(stats.get(stat, 50))
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIStyle.style_progress(bar, col)
		row.add_child(lbl)
		row.add_child(bar)
		box.add_child(row)

func _on_card_input(idx: int, event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select(idx)
	elif event is InputEventScreenTouch and event.pressed:
		_select(idx)

func _on_card_hover(idx: int, entered: bool) -> void:
	var card := cards[idx]
	var selected := _is_selected(idx)
	var col := UIStyle.char_color(PERSONAGENS[idx])
	if entered and not selected:
		_style_card(card, false, col, true)
	elif not selected:
		_style_card(card, false, col)

func _select(idx: int) -> void:
	if _selecting_p1:
		_p1_idx = idx
	else:
		_p2_idx = idx
	# feedback na carta
	var card := cards[idx]
	card.pivot_offset = card.size / 2.0
	var tw := create_tween()
	tw.tween_property(card, "scale", Vector2(1.03, 1.03), 0.06)
	tw.tween_property(card, "scale", Vector2.ONE, 0.1)
	_update_ui()

func _is_selected(idx: int) -> bool:
	if GameSession.modo_1_jogador:
		return idx == _p1_idx
	if _selecting_p1:
		return idx == _p1_idx
	return idx == _p2_idx

func _is_p1_selected(idx: int) -> bool:
	return idx == _p1_idx

func _is_p2_selected(idx: int) -> bool:
	return not GameSession.modo_1_jogador and idx == _p2_idx

func _update_ui() -> void:
	for i in range(cards.size()):
		var sel := _is_selected(i)
		var p1_done := not GameSession.modo_1_jogador and not _selecting_p1 and i == _p1_idx
		_style_card(cards[i], sel or p1_done, UIStyle.char_color(PERSONAGENS[i]))

	# Visibilidade da etapa de configuração
	match_settings.visible = _settings_step
	$Center/Panel/VBox/Cards.visible = not _settings_step
	diff_row.visible = GameSession.modo_1_jogador

	if _settings_step:
		title.text = "CONFIGURAÇÃO DA PARTIDA"
		if GameSession.modo_1_jogador:
			status_label.text = "Personagem: %s" % NOMES[PERSONAGENS[_p1_idx]]
		else:
			status_label.text = "P1: %s  •  P2: %s" % [NOMES[PERSONAGENS[_p1_idx]], NOMES[PERSONAGENS[_p2_idx]]]
		btn_confirmar.text = "⚔  INICIAR BATALHA"
		_refresh_match_settings()
		return

	if GameSession.modo_1_jogador:
		title.text = "ESCOLHA SEU PERSONAGEM"
		status_label.text = "Selecionado: %s" % NOMES[PERSONAGENS[_p1_idx]]
		btn_confirmar.text = "✓  CONFIRMAR"
	else:
		if _selecting_p1:
			title.text = "ESCOLHA OS LUTADORES"
			status_label.text = "Jogador 1: %s — clique em um personagem e confirme" % GameSession.nome_jogador1
			btn_confirmar.text = "✓  CONFIRMAR P1"
		else:
			title.text = "ESCOLHA OS LUTADORES"
			status_label.text = "Jogador 2: %s — clique em um personagem e confirme" % GameSession.nome_jogador2
			btn_confirmar.text = "✓  CONFIRMAR P2"

func _refresh_match_settings() -> void:
	for pair in [[btn_md1, 1], [btn_md3, 3], [btn_md5, 5]]:
		var btn: Button = pair[0]
		var v: int = pair[1]
		var active = ConfigLoader.melhor_de == v
		UIStyle.style_button(btn, active, UIStyle.COL_CYAN)
		btn.custom_minimum_size = Vector2(80, 40)
		btn.text = "MD%d" % v
	var idx: int = int(max(0, ConfigLoader.DIFICULDADES.find(ConfigLoader.dificuldade)))
	if opt_dificuldade.item_count > 0:
		opt_dificuldade.selected = idx

func _set_melhor_de(v: int) -> void:
	ConfigLoader.melhor_de = v
	ConfigLoader.salvar()
	_refresh_match_settings()

func _style_card(card: PanelContainer, selected: bool, accent: Color, hover: bool = false) -> void:
	var sb := StyleBoxFlat.new()
	if selected:
		sb.bg_color = Color(accent, 0.18)
		sb.border_color = accent
		sb.set_border_width_all(3)
		sb.shadow_color = Color(accent, 0.28)
		sb.shadow_size = 10
	elif hover:
		sb.bg_color = Color(0.10, 0.14, 0.24, 0.96)
		sb.border_color = Color(accent, 0.75)
		sb.set_border_width_all(2)
		sb.shadow_color = Color(accent, 0.12)
		sb.shadow_size = 6
	else:
		sb.bg_color = Color(0.07, 0.10, 0.19, 0.92)
		sb.border_color = Color(accent, 0.35)
		sb.set_border_width_all(2)
		sb.shadow_color = Color(0, 0, 0, 0.2)
		sb.shadow_size = 4
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", sb)

func _on_confirmar() -> void:
	if _settings_step:
		_start_battle()
		return

	if GameSession.modo_1_jogador:
		GameSession.personagem1 = PERSONAGENS[_p1_idx]
		var choices = PERSONAGENS.filter(func(p): return p != GameSession.personagem1)
		GameSession.personagem2 = choices[randi() % choices.size()]
		_settings_step = true
		_update_ui()
		return

	if _selecting_p1:
		GameSession.personagem1 = PERSONAGENS[_p1_idx]
		_selecting_p1 = false
		if _p2_idx == _p1_idx:
			_p2_idx = (_p1_idx + 1) % PERSONAGENS.size()
		_update_ui()
		return

	# confirmar P2 -> etapa de configuração
	GameSession.personagem2 = PERSONAGENS[_p2_idx]
	if GameSession.personagem2 == GameSession.personagem1:
		status_label.text = "Jogador 2: escolha um personagem diferente de P1"
		return
	_settings_step = true
	_update_ui()

func _start_battle() -> void:
	GameSession.personagem1 = PERSONAGENS[_p1_idx]
	if GameSession.modo_1_jogador:
		var choices = PERSONAGENS.filter(func(p): return p != GameSession.personagem1)
		GameSession.personagem2 = choices[randi() % choices.size()]
	else:
		GameSession.personagem2 = PERSONAGENS[_p2_idx]
	get_tree().change_scene_to_file("res://scenes/3d/main_3d.tscn")

func _on_voltar() -> void:
	if _settings_step:
		_settings_step = false
		_update_ui()
		return
	if not GameSession.modo_1_jogador and not _selecting_p1:
		_selecting_p1 = true
		_update_ui()
		return
	get_tree().change_scene_to_file("res://scenes/nomes.tscn")

func _animate_in() -> void:
	panel.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(panel, "modulate:a", 1.0, 0.3)
