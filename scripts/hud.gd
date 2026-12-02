extends CanvasLayer
class_name HUD

@export var fighter1_path: NodePath
@export var fighter2_path: NodePath

@onready var p1_name: Label = get_node_or_null("Top/P1Panel/VBox/Name")
@onready var p2_name: Label = get_node_or_null("Top/P2Panel/VBox/Name")
@onready var p1_hp_bar: ProgressBar = get_node_or_null("Top/P1Panel/VBox/HPBar")
@onready var p2_hp_bar: ProgressBar = get_node_or_null("Top/P2Panel/VBox/HPBar")
@onready var p1_hp_text: Label = get_node_or_null("Top/P1Panel/VBox/HPText")
@onready var p2_hp_text: Label = get_node_or_null("Top/P2Panel/VBox/HPText")
@onready var score_label: Label = get_node_or_null("Top/Center/VBox/Score")
@onready var state_label: Label = get_node_or_null("Top/Center/VBox/State")
@onready var victory_overlay: Control = get_node_or_null("VictoryOverlay")
@onready var victory_label: Label = get_node_or_null("VictoryOverlay/Panel/VBox/Title")
@onready var victory_sub: Label = get_node_or_null("VictoryOverlay/Panel/VBox/Sub")
@onready var victory_btn: Button = get_node_or_null("VictoryOverlay/Panel/VBox/BtnMenu")
@onready var winner_preview: SubViewportContainer = get_node_or_null("VictoryOverlay/Panel/VBox/Fighters/WinnerBox/PreviewWrap/Preview")
@onready var loser_preview: SubViewportContainer = get_node_or_null("VictoryOverlay/Panel/VBox/Fighters/LoserBox/PreviewWrap/Preview")
@onready var winner_name_lbl: Label = get_node_or_null("VictoryOverlay/Panel/VBox/Fighters/WinnerBox/Name")
@onready var loser_name_lbl: Label = get_node_or_null("VictoryOverlay/Panel/VBox/Fighters/LoserBox/Name")
@onready var winner_tag_lbl: Label = get_node_or_null("VictoryOverlay/Panel/VBox/Fighters/WinnerBox/WinnerLabel")
@onready var loser_tag_lbl: Label = get_node_or_null("VictoryOverlay/Panel/VBox/Fighters/LoserBox/LoserLabel")
@onready var p1_panel: PanelContainer = get_node_or_null("Top/P1Panel")
@onready var p2_panel: PanelContainer = get_node_or_null("Top/P2Panel")
@onready var center_panel: PanelContainer = get_node_or_null("Top/Center")

var fighter1
var fighter2
var arena_manager: Node
var _victory_configured: bool = false

var ability_bar: HBoxContainer
var player_hp_bar: ProgressBar
var player_hp_label: Label

func _ready() -> void:
	arena_manager = get_parent()
	if fighter1_path != NodePath():
		fighter1 = get_node_or_null(fighter1_path)
	if fighter2_path != NodePath():
		fighter2 = get_node_or_null(fighter2_path)
	_style()
	_connect_fighters()
	if victory_btn:
		victory_btn.pressed.connect(_voltar_menu)
		UIStyle.style_button(victory_btn, true)
		UIStyle.wire_button_animations(victory_btn)
	if victory_overlay:
		victory_overlay.visible = false
	# Barras de vida agora ficam acima da cabeça dos personagens (3D)
	if p1_panel: p1_panel.visible = false
	if p2_panel: p2_panel.visible = false
	_criar_player_hp_bar()
	_criar_ability_bar()
	_atualizar()

func _process(_delta: float) -> void:
	_atualizar_score()
	_atualizar_vitoria()
	_atualizar_ability_bar()
	_atualizar_player_hp()

func _criar_ability_bar() -> void:
	var script = load("res://scripts/3d/ability_bar.gd")
	if script == null:
		return
	ability_bar = HBoxContainer.new()
	ability_bar.set_script(script)
	ability_bar.name = "AbilityBar"
	ability_bar.anchor_left = 0.5
	ability_bar.anchor_right = 0.5
	ability_bar.anchor_top = 1.0
	ability_bar.anchor_bottom = 1.0
	ability_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	ability_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ability_bar.offset_left = -100
	ability_bar.offset_right = 100
	ability_bar.offset_top = -76
	ability_bar.offset_bottom = -12
	ability_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(ability_bar)
	_atualizar_ability_bar()


func _get_local_fighter():
	var gs = get_node_or_null("/root/GameSession")
	if gs and bool(gs.get("modo_online")):
		var my_id := multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
		var want_pn := 1 if my_id == 1 else 2
		for f in [fighter1, fighter2]:
			if f and f.get("net_local") == true:
				return f
		for f in [fighter1, fighter2]:
			if f and int(f.get("player_number")) == want_pn:
				return f
		var nm = get_node_or_null("/root/NetworkManager")
		if nm and not bool(nm.get("is_host")):
			return fighter2
		return fighter1
	return fighter1
func _atualizar_ability_bar() -> void:
	var lf = _get_local_fighter()
	if not ability_bar or not lf:
		return
	if ability_bar.has_method("set_personagem"):
		var p := str(lf.get("personagem")) if lf.get("personagem") != null else "mago"
		ability_bar.set_personagem(p)

func _criar_player_hp_bar() -> void:
	var wrap := Control.new()
	wrap.name = "PlayerHPWrap"
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 1.0
	wrap.anchor_bottom = 1.0
	wrap.offset_left = -160
	wrap.offset_right = 160
	wrap.offset_top = -112
	wrap.offset_bottom = -82
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wrap)

	player_hp_bar = ProgressBar.new()
	player_hp_bar.name = "PlayerHPBar"
	player_hp_bar.anchor_right = 1.0
	player_hp_bar.anchor_bottom = 1.0
	player_hp_bar.offset_left = 0
	player_hp_bar.offset_right = 0
	player_hp_bar.offset_top = 12
	player_hp_bar.offset_bottom = 0
	player_hp_bar.max_value = 100.0
	player_hp_bar.value = 100.0
	player_hp_bar.show_percentage = false
	player_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(player_hp_bar)

	player_hp_label = Label.new()
	player_hp_label.name = "PlayerHPLabel"
	player_hp_label.anchor_right = 1.0
	player_hp_label.anchor_bottom = 0.0
	player_hp_label.offset_left = 0
	player_hp_label.offset_right = 0
	player_hp_label.offset_top = -2
	player_hp_label.offset_bottom = 12
	player_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	player_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	player_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.style_label(player_hp_label, 12, UIStyle.COL_TEXT)
	wrap.add_child(player_hp_label)

	# estilo da barra (fantasia)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.10, 0.18, 0.92)
	bg.border_color = Color(UIStyle.COL_ACCENT, 0.6)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(5)
	var fg := StyleBoxFlat.new()
	fg.bg_color = UIStyle.COL_ACCENT
	fg.set_corner_radius_all(5)
	player_hp_bar.add_theme_stylebox_override("background", bg)
	player_hp_bar.add_theme_stylebox_override("fill", fg)

func _atualizar_player_hp() -> void:
	var lf = _get_local_fighter()
	if not player_hp_bar or not lf:
		return
	var dano_atual := float(lf.call("get_dano_atual"))
	var dano_max := float(lf.call("get_dano_max"))
	if dano_max <= 0:
		dano_max = 100.0
	var vida_pct: float = clampf(100.0 - (dano_atual / dano_max) * 100.0, 0.0, 100.0)
	var dano_pct: float = (dano_atual / dano_max) * 100.0
	var cor := _cor_dano(dano_pct)
	player_hp_bar.value = vida_pct
	var fg := player_hp_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fg:
		fg.bg_color = cor
	if player_hp_label:
		player_hp_label.text = "HP %.0f%%" % vida_pct
		player_hp_label.add_theme_color_override("font_color", cor)

func _style() -> void:
	if p1_panel: _style_panel(p1_panel, UIStyle.COL_ACCENT)
	if p2_panel: _style_panel(p2_panel, UIStyle.COL_ACCENT2)
	if center_panel: _style_panel(center_panel, Color("9fb3d1"))
	for bar in [p1_hp_bar, p2_hp_bar]:
		if bar:
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(280, 22)
	if p2_hp_bar:
		p2_hp_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	if p1_hp_bar: _style_bar(p1_hp_bar, UIStyle.COL_ACCENT)
	if p2_hp_bar: _style_bar(p2_hp_bar, UIStyle.COL_ACCENT2)
	for lbl in [p1_name, p2_name]:
		if lbl: UIStyle.style_label(lbl, 18, UIStyle.COL_TEXT)
	for lbl in [p1_hp_text, p2_hp_text]:
		if lbl: UIStyle.style_label(lbl, 14, UIStyle.COL_MUTED)
	if score_label:
		UIStyle.style_label(score_label, 28, UIStyle.COL_TEXT)
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if state_label:
		UIStyle.style_label(state_label, 14, UIStyle.COL_MUTED)
		state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var overlay_panel: PanelContainer = get_node_or_null("VictoryOverlay/Panel")
	if overlay_panel:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.08, 0.16, 0.96)
		sb.border_color = UIStyle.COL_ACCENT
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(14)
		sb.shadow_color = Color(UIStyle.COL_ACCENT, 0.2)
		sb.shadow_size = 10
		sb.content_margin_left = 30
		sb.content_margin_right = 30
		sb.content_margin_top = 26
		sb.content_margin_bottom = 26
		overlay_panel.add_theme_stylebox_override("panel", sb)
	if victory_label:
		UIStyle.style_title(victory_label, 44)
	if victory_sub:
		UIStyle.style_subtitle(victory_sub)
	if winner_tag_lbl:
		UIStyle.style_label(winner_tag_lbl, 16, UIStyle.COL_SUCCESS)
		winner_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if loser_tag_lbl:
		UIStyle.style_label(loser_tag_lbl, 16, UIStyle.COL_DANGER)
		loser_tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for lbl in [winner_name_lbl, loser_name_lbl]:
		if lbl:
			UIStyle.style_label(lbl, 20, UIStyle.COL_TEXT)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _style_panel(panel: PanelContainer, accent: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.18, 0.82)
	sb.border_color = Color(UIStyle.COL_ACCENT, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)

func _style_bar(bar: ProgressBar, fill: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.10, 0.13, 0.20, 0.95)
	bg.border_color = Color(UIStyle.COL_ACCENT, 0.35)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(6)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)

func _connect_fighters() -> void:
	for f in [fighter1, fighter2]:
		if f and f.has_signal("dano_alterado"):
			if not f.dano_alterado.is_connected(_on_dano_alterado):
				f.dano_alterado.connect(_on_dano_alterado.bind(f))
	_atualizar()

func _on_dano_alterado(_dano: float, _dano_max: float, f) -> void:
	_atualizar()
	if f == fighter1:
		_flash_bar(p1_hp_bar)
	elif f == fighter2:
		_flash_bar(p2_hp_bar)

func _flash_bar(bar: ProgressBar) -> void:
	if not bar:
		return
	var t := create_tween()
	t.tween_property(bar, "modulate", Color(1.6, 1.6, 1.6), 0.06)
	t.tween_property(bar, "modulate", Color.WHITE, 0.18)

func _atualizar() -> void:
	_set_fighter(fighter1, p1_name, p1_hp_bar, p1_hp_text, GameSession.nome_jogador1 if Engine.has_singleton("GameSession") or get_node_or_null("/root/GameSession") else "Jogador 1")
	_set_fighter(fighter2, p2_name, p2_hp_bar, p2_hp_text, GameSession.nome_jogador2 if get_node_or_null("/root/GameSession") else "Jogador 2")

func _cor_dano(pct: float) -> Color:
	# Gradiente estilo Brawlhalla: branco → amarelo → laranja → vermelho → vermelho escuro → preto
	# pct = % de dano (0-300), cor muda conforme dano aumenta
	if pct < 50.0:
		return Color(1.0, 1.0, 1.0)           # branco
	elif pct < 100.0:
		return Color(1.0, 1.0, 0.0)           # amarelo
	elif pct < 150.0:
		return Color(1.0, 0.6, 0.0)           # laranja
	elif pct < 200.0:
		return Color(1.0, 0.0, 0.0)           # vermelho
	elif pct < 250.0:
		return Color(0.75, 0.0, 0.0)          # vermelho escuro
	elif pct < 300.0:
		return Color(0.55, 0.0, 0.0)          # mais escuro
	else:
		return Color(0.29, 0.0, 0.0)          # preto/roxão

func _set_fighter(f, name_lbl: Label, bar: ProgressBar, hp_lbl: Label, fallback: String) -> void:
	if not f:
		return
	var pnome := fallback
	var player_num = f.call("get_player_number")
	if player_num == 1 and get_node_or_null("/root/GameSession"):
		pnome = GameSession.nome_jogador1
	elif player_num == 2 and get_node_or_null("/root/GameSession"):
		pnome = GameSession.nome_jogador2
	if name_lbl:
		name_lbl.text = "%s - %s" % [pnome, f.call("get_personagem").capitalize()]
	if bar:
		# Mostra VIDA (100% -> 0%) em vez de dano
		var dano_atual = f.call("get_dano_atual")
		var dano_max = f.call("get_dano_max")
		var vida_pct = max(0.0, 100.0 - (dano_atual / dano_max) * 100.0)
		bar.max_value = 100.0
		bar.value = vida_pct
		# cor baseada no % de dano (inverso da vida)
		var dano_pct = (dano_atual / dano_max) * 100.0
		var cor = _cor_dano(dano_pct)
		bar.add_theme_color_override("fill_color", cor)
	if hp_lbl:
		var dano_atual = f.call("get_dano_atual")
		var dano_max = f.call("get_dano_max")
		var vida_pct = max(0.0, 100.0 - (dano_atual / dano_max) * 100.0)
		var dano_pct = (dano_atual / dano_max) * 100.0
		var cor = _cor_dano(dano_pct)
		hp_lbl.text = "%.0f%%" % vida_pct
		hp_lbl.add_theme_color_override("font_color", cor)

func _atualizar_score() -> void:
	if arena_manager and "stocks_jogador1" in arena_manager:
		if score_label:
			score_label.text = "%d  x  %d" % [arena_manager.stocks_jogador1, arena_manager.stocks_jogador2]
		var estado = arena_manager.estado_atual if "estado_atual" in arena_manager else null
		if state_label:
			if estado != null and arena_manager.GameState.keys()[estado] == "VITORIA":
				state_label.text = "Pressione Enter para voltar ao menu"
			else:
				state_label.text = "Stocks: %d" % arena_manager.stocks_iniciais if "stocks_iniciais" in arena_manager else ""

func _atualizar_vitoria() -> void:
	if not arena_manager or not ("estado_atual" in arena_manager):
		return
	var vitoria = arena_manager.GameState.keys()[arena_manager.estado_atual] == "VITORIA"
	if victory_overlay:
		victory_overlay.visible = vitoria
	if not vitoria:
		_victory_configured = false
		return
	if _victory_configured:
		return
	_victory_configured = true

	var p1w: int = int(arena_manager.stocks_jogador1)
	var p2w: int = int(arena_manager.stocks_jogador2)
	var p1_venceu := p1w > p2w
	var play_defeat := GameSession.modo_1_jogador and not p1_venceu
	_play_ui_sfx("res://assets/audio/sfx/defeat.mp3" if play_defeat else "res://assets/audio/sfx/victory.mp3", -2.0)
	var vencedor_nome := GameSession.nome_jogador1 if p1_venceu else GameSession.nome_jogador2
	var perdedor_nome := GameSession.nome_jogador2 if p1_venceu else GameSession.nome_jogador1
	var vencedor_fighter = fighter1 if p1_venceu else fighter2
	var perdedor_fighter = fighter2 if p1_venceu else fighter1

	if victory_label:
		victory_label.text = "%s VENCEU A PARTIDA!" % vencedor_nome.to_upper()
	if victory_sub:
		victory_sub.text = "Melhor de %d - %d x %d" % [int(arena_manager.melhor_de), p1w, p2w]
	if winner_name_lbl:
		var pnome = vencedor_fighter.personagem.capitalize() if vencedor_fighter else ""
		winner_name_lbl.text = "%s\n%s" % [vencedor_nome, pnome]
	if loser_name_lbl:
		var pnome = perdedor_fighter.personagem.capitalize() if perdedor_fighter else ""
		loser_name_lbl.text = "%s\n%s" % [perdedor_nome, pnome]

	_set_victory_preview(winner_preview, vencedor_fighter, "victory")
	_set_victory_preview(loser_preview, perdedor_fighter, "defeat")

func _set_victory_preview(preview: SubViewportContainer, fighter, anim: String) -> void:
	if not preview or not fighter:
		return
	var pers = fighter.personagem if "personagem" in fighter else ""
	if pers != "" and preview.has_method("set_character"):
		preview.call("set_character", pers)
	if preview.has_method("play_anim"):
		preview.call("play_anim", anim)


func _voltar_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _play_ui_sfx(path: String, volume_db: float = 0.0) -> void:
	if path == "" or not ResourceLoader.exists(path):
		return
	var stream = load(path)
	if not (stream is AudioStream):
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.bus = &"Master"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
