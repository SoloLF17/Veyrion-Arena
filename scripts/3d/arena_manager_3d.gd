extends Node3D
class_name ArenaManager3D

enum GameState { ARENA, PAUSA, VITORIA }

@export var stocks_iniciais: int = 3
@export var ring_out_y: float = -8.0
@export var ring_out_radius: float = 12.0
@export var stage_path: String = "res://resources/stages/arena_padrao_3d.tres"

var estado_atual: GameState = GameState.ARENA
var stocks_jogador1: int = 3
var stocks_jogador2: int = 3
var escolha_personagem1: int = 0
var escolha_personagem2: int = 0
var menos_efetos: bool = false
var melhor_de: int = 3

const PERSONAGENS := ["mago", "guerreiro", "arqueiro"]

@onready var fighter1 = get_node_or_null("Fighter1")
@onready var fighter2 = get_node_or_null("Fighter2")
@onready var hud = get_node_or_null("HUD")
@onready var controls_hud = get_node_or_null("ControlsHUDLayer/ControlsHUD") if get_node_or_null("ControlsHUDLayer/ControlsHUD") else get_node_or_null("ControlsHUD")
@onready var pause_overlay = get_node_or_null("HUD/PauseOverlay")
@onready var pause_panel = get_node_or_null("HUD/PauseOverlay/Panel")
@onready var btn_continuar = get_node_or_null("HUD/PauseOverlay/Panel/VBox/BtnContinuar")
@onready var btn_opcoes = get_node_or_null("HUD/PauseOverlay/Panel/VBox/BtnOpcoes")
@onready var btn_menu = get_node_or_null("HUD/PauseOverlay/Panel/VBox/BtnMenu")
@onready var stage_manager_3d = get_node_or_null("StageManager3D")

var _options_instance: Node = null

func _ready() -> void:
	if get_node_or_null("/root/MusicManager"):
		get_node("/root/MusicManager").play_arena()
	var cfg = get_node_or_null("/root/ConfigLoader")
	if cfg:
		menos_efetos = bool(cfg.menos_efetos)
		if "stocks_iniciais" in cfg:
			stocks_iniciais = int(cfg.stocks_iniciais)
	var session = get_node_or_null("/root/GameSession")
	if session:
		escolha_personagem1 = max(0, PERSONAGENS.find(str(session.personagem1)))
		escolha_personagem2 = max(0, PERSONAGENS.find(str(session.personagem2)))
	var arena_base := get_node_or_null("ArenaBase")
	if arena_base:
		# Usar arena estática (grama/árvores)
		if stage_manager_3d and stage_manager_3d.has_method("clear_stage"):
			stage_manager_3d.clear_stage()
		ring_out_y = -10.0
		ring_out_radius = 22.0
	elif stage_manager_3d and stage_manager_3d.has_method("load_stage"):
		stage_manager_3d.load_stage(stage_path)
		ring_out_y = float(stage_manager_3d.get_ring_out_y())
		ring_out_radius = float(stage_manager_3d.get_ring_out_radius())
	_conectar_pause()
	_estilizar_pause()
	_setup_online()
	_iniciar_arena()



func _setup_online() -> void:
	var gs = get_node_or_null("/root/GameSession")
	if not gs or not gs.modo_online:
		return
	# Em online: p2 nunca é CPU
	if fighter2 and fighter2.has_method("set_cpu"):
		fighter2.set_cpu(false)
	# Autoridade: host controla fighter1, cliente controla fighter2
	var my_id := multiplayer.get_unique_id()
	var client_id := _get_client_peer_id()
	if client_id <= 1 and my_id != 1:
		client_id = my_id
	if fighter1:
		fighter1.set_multiplayer_authority(1)
	if fighter2 and client_id > 1:
		fighter2.set_multiplayer_authority(client_id)
	# Desabilita input local no fighter que não é nosso
	if fighter1:
		fighter1.set("net_local", my_id == 1)
		if my_id == 1:
			fighter1.input_prefix = "p1"
	if fighter2:
		var f2_local := my_id == client_id and client_id > 1
		fighter2.set("net_local", f2_local)
		if f2_local:
			fighter2.input_prefix = "p1" # cliente usa controles locais
	# Sincronização de estado
	_ensure_fighter_sync(fighter1)
	_ensure_fighter_sync(fighter2)
	# HUD: esconder controles do jogador remoto? manter simples
	if not multiplayer.peer_disconnected.is_connected(_on_net_peer_disconnected):
		multiplayer.peer_disconnected.connect(_on_net_peer_disconnected)
	if not multiplayer.server_disconnected.is_connected(_on_net_server_disconnected):
		multiplayer.server_disconnected.connect(_on_net_server_disconnected)

func _ensure_fighter_sync(_f: Node) -> void:
	# Sync manual via RPC (evita MultiplayerSynchronizer/cache issues no MVP)
	pass

func _on_net_peer_disconnected(_id: int) -> void:
	if not is_inside_tree(): return
	var gs = get_node_or_null("/root/GameSession")
	var nm = get_node_or_null("/root/NetworkManager")
	var sou_host := nm != null and bool(nm.get("is_host"))
	if gs and bool(gs.get("modo_online")) and sou_host:
		# Cliente saiu: somente o boneco dele sai; host permanece
		if fighter2 and is_instance_valid(fighter2):
			fighter2.vivo = false
			fighter2.visible = false
			fighter2.set_physics_process(false)
			fighter2.global_position = Vector3(0, -100, 0)
		# encerra partida dando vitória ao host
		stocks_jogador2 = 0
		_aplicar_stocks()
		_mostrar_vitoria()
		return
	# fallback (ex: caso inesperado)
	if gs: gs.modo_online = false
	if nm: nm.reset_connection()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _on_net_server_disconnected() -> void:
	if not is_inside_tree(): return
	var gs = get_node_or_null("/root/GameSession")
	if gs: gs.modo_online = false
	if get_node_or_null("/root/NetworkManager"):
		get_node("/root/NetworkManager").reset_connection()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _get_client_peer_id() -> int:
	var peers := multiplayer.get_peers()
	for p in peers:
		if p != 1:
			return p
	return 0

func _estilizar_pause() -> void:
	if pause_panel and pause_panel is PanelContainer:
		UIStyle.style_ornate_panel(pause_panel, UIStyle.COL_ACCENT)
	for b in [btn_continuar, btn_opcoes, btn_menu]:
		if b and b is Button:
			var primary = b == btn_continuar
			UIStyle.style_button(b, primary, UIStyle.COL_ACCENT)
			UIStyle.wire_button_animations(b)
	var title = get_node_or_null("HUD/PauseOverlay/Panel/VBox/Title")
	if title and title is Label:
		UIStyle.style_title(title, 36)
		title.text = "PAUSADO"
func _conectar_pause() -> void:
	if btn_continuar and not btn_continuar.pressed.is_connected(_on_btn_continuar):
		btn_continuar.pressed.connect(_on_btn_continuar)
	if btn_opcoes and not btn_opcoes.pressed.is_connected(_on_btn_opcoes):
		btn_opcoes.pressed.connect(_on_btn_opcoes)
	if btn_menu and not btn_menu.pressed.is_connected(_on_btn_menu):
		btn_menu.pressed.connect(_on_btn_menu)

func _iniciar_arena() -> void:
	stocks_jogador1 = stocks_iniciais
	stocks_jogador2 = stocks_iniciais
	estado_atual = GameState.ARENA
	_esconder_pause()
	var session = get_node_or_null("/root/GameSession")
	var cpu := false
	if session and "modo_1_jogador" in session:
		cpu = bool(session.modo_1_jogador)
	var s1 := Vector3(-6, 1.5, 0)
	var s2 := Vector3(6, 1.5, 0)
	var arena_base := get_node_or_null("ArenaBase")
	if arena_base:
		var sp1 := arena_base.get_node_or_null("SpawnPoints/Spawn1")
		var sp2 := arena_base.get_node_or_null("SpawnPoints/Spawn2")
		if sp1 is Node3D: s1 = sp1.global_position
		if sp2 is Node3D: s2 = sp2.global_position
	elif stage_manager_3d and stage_manager_3d.has_method("get_spawn_point"):
		s1 = stage_manager_3d.get_spawn_point(0)
		s2 = stage_manager_3d.get_spawn_point(1)
	_spawn_fighter(fighter1, 1, "p1", PERSONAGENS[escolha_personagem1], false, s1)
	_spawn_fighter(fighter2, 2, "p2", PERSONAGENS[escolha_personagem2], cpu, s2)
	_criar_barras_vida_overhead()
	_set_mouse_capture(true)
	var cam = get_tree().get_first_node_in_group("camera_3d")
	if cam and "yaw" in cam:
		var dir := (s2 - s1)
		dir.y = 0
		if dir.length() > 0.01:
			dir = dir.normalized()
			cam.yaw = atan2(dir.x, dir.z) + PI
	if controls_hud and controls_hud.has_method("set_player_names"):
		var n1 = session.nome_jogador1 if session else "Jogador 1"
		var n2 = session.nome_jogador2 if session else "Jogador 2"
		controls_hud.set_player_names(n1, n2)
		if controls_hud.has_method("refresh_from_input_map"):
			controls_hud.refresh_from_input_map("p1", "p2")


var _overhead_bars: Array = []

func _criar_barras_vida_overhead() -> void:
	for b in _overhead_bars:
		if is_instance_valid(b):
			b.queue_free()
	_overhead_bars.clear()
	var script = load("res://scripts/3d/overhead_health_bar.gd")
	if script == null:
		return
	for f in [fighter1, fighter2]:
		if not f:
			continue
		var bar = Node3D.new()
		bar.set_script(script)
		bar.name = "OverheadHealthBar_%s" % str(f.name)
		add_child(bar)
		if bar.has_method("set_fighter"):
			bar.set_fighter(f)
		_overhead_bars.append(bar)
func _spawn_fighter(f, num: int, prefix: String, pers: String, cpu: bool, pos: Vector3) -> void:
	if not f: return
	f.player_number = num
	f.input_prefix = prefix
	f.cpu = cpu
	f.stocks = stocks_iniciais
	f.dano_atual = 0.0
	f.vivo = true
	f.global_position = pos
	f.velocity = Vector3.ZERO
	f.set_physics_process(true)
	f.set_personagem(pers)
	if f.has_signal("round_vitoria") and not f.round_vitoria.is_connected(registrar_vitoria):
		f.round_vitoria.connect(registrar_vitoria)

func registrar_vitoria(jogador: int) -> void:
	if _is_online() and not multiplayer.is_server():
		return
	if jogador == 1:
		stocks_jogador2 -= 1
	else:
		stocks_jogador1 -= 1
	if _is_online():
		rpc("rpc_sync_stocks", stocks_jogador1, stocks_jogador2)
		if stocks_jogador1 <= 0 or stocks_jogador2 <= 0:
			rpc("rpc_mostrar_vitoria")
		else:
			rpc("rpc_respawn_loser", jogador)
	else:
		_aplicar_stocks()
		if stocks_jogador1 <= 0 or stocks_jogador2 <= 0:
			_mostrar_vitoria()
		else:
			_respawn_loser(jogador)

@rpc("authority", "call_local", "reliable")
func rpc_sync_stocks(s1: int, s2: int) -> void:
	stocks_jogador1 = s1
	stocks_jogador2 = s2
	_aplicar_stocks()

func _aplicar_stocks() -> void:
	if fighter1: fighter1.set_stocks(stocks_jogador1)
	if fighter2: fighter2.set_stocks(stocks_jogador2)

@rpc("authority", "call_local", "reliable")
func rpc_respawn_loser(vencedor: int) -> void:
	_respawn_loser(vencedor)

func _respawn_loser(vencedor: int) -> void:
	var loser = fighter2 if vencedor == 1 else fighter1
	var pos := Vector3(3, 2.0, 0) if vencedor == 1 else Vector3(-3, 2.0, 0)
	if not loser:
		return
	if _is_online():
		if loser.has_method("rpc_respawn"):
			loser.rpc("rpc_respawn", pos)
		else:
			loser.global_position = pos
			loser.velocity = Vector3.ZERO
			loser.dano_atual = 0.0
			loser.vivo = true
			loser.em_stun = 0.0
			loser.atacando = false
			loser.dano_alterado.emit(loser.dano_atual, loser.dano_max)
	else:
		loser.global_position = pos
		loser.velocity = Vector3.ZERO
		loser.dano_atual = 0.0
		loser.vivo = true
		loser.em_stun = 0.0
		loser.atacando = false
		loser.dano_alterado.emit(loser.dano_atual, loser.dano_max)

@rpc("authority", "call_local", "reliable")
func rpc_mostrar_vitoria() -> void:
	_mostrar_vitoria()

func _mostrar_vitoria() -> void:
	estado_atual = GameState.VITORIA
	_set_mouse_capture(false)
	for f in [fighter1, fighter2]:
		if f:
			f.velocity = Vector3.ZERO
			f.set_physics_process(false)

func _set_mouse_capture(capture: bool) -> void:
	var cam = get_tree().get_first_node_in_group("camera_3d")
	if cam and cam.has_method("set_mouse_captured"):
		cam.set_mouse_captured(capture)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE

func _mostrar_pause() -> void:
	if pause_overlay: pause_overlay.visible = true
	if pause_panel: pause_panel.visible = true
	_set_mouse_capture(false)

func _esconder_pause() -> void:
	_fechar_opcoes_pause()
	if pause_overlay: pause_overlay.visible = false
	_set_mouse_capture(true)

func _set_pause_state(paused: bool) -> void:
	if paused:
		if estado_atual == GameState.ARENA:
			estado_atual = GameState.PAUSA
			_mostrar_pause()
	else:
		if estado_atual == GameState.PAUSA:
			estado_atual = GameState.ARENA
			_esconder_pause()
			for f in [fighter1, fighter2]:
				if f and f.vivo: f.set_physics_process(true)

@rpc("any_peer", "call_local", "reliable")
func rpc_set_pause(paused: bool) -> void:
	if _is_online():
		# em online, aceita pausa/despausa de qualquer peer (1v1)
		pass
	_set_pause_state(paused)

func _toggle_pause() -> void:
	var want_pause := estado_atual == GameState.ARENA
	if _is_online():
		rpc("rpc_set_pause", want_pause)
	else:
		_set_pause_state(want_pause)

func _on_btn_continuar() -> void:
	if _is_online():
		rpc("rpc_set_pause", false)
	else:
		_set_pause_state(false)

func _on_btn_opcoes() -> void:
	if _options_instance and is_instance_valid(_options_instance):
		return
	var scene = load("res://scenes/opcoes.tscn")
	if not (scene is PackedScene):
		return
	GameSession.pause_overlay_mode = true
	_options_instance = scene.instantiate()
	_options_instance.set_anchors_preset(Control.PRESET_FULL_RECT)
	if pause_overlay:
		pause_overlay.add_child(_options_instance)
	else:
		add_child(_options_instance)
	if pause_panel:
		pause_panel.visible = false
	if _options_instance.has_signal("close_requested"):
		_options_instance.close_requested.connect(_on_options_closed)
	_options_instance.tree_exited.connect(_on_options_closed)

func _on_options_closed() -> void:
	if not is_inside_tree():
		return
	if _options_instance and is_instance_valid(_options_instance):
		# vai fechar via queue_free; deixa tree_exited lidar
		return
	_options_instance = null
	GameSession.pause_overlay_mode = false
	if estado_atual == GameState.PAUSA:
		if pause_panel:
			pause_panel.visible = true
		_set_mouse_capture(false)
		if btn_continuar:
			btn_continuar.grab_focus()

func _fechar_opcoes_pause() -> void:
	GameSession.pause_overlay_mode = false
	if _options_instance and is_instance_valid(_options_instance):
		_options_instance.queue_free()
	_options_instance = null
	if pause_panel:
		pause_panel.visible = true

func _on_btn_menu() -> void:
	GameSession.pause_overlay_mode = false
	_set_mouse_capture(false)
	var gs = get_node_or_null("/root/GameSession")
	var nm = get_node_or_null("/root/NetworkManager")
	if gs and bool(gs.get("modo_online")) and nm:
		# Host saindo fecha a sala; cliente saindo apenas se desconecta
		if bool(nm.get("is_host")):
			nm.reset_connection()
			gs.modo_online = false
		else:
			nm.reset_connection()
			gs.modo_online = false
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _physics_process(_delta: float) -> void:
	if estado_atual == GameState.PAUSA:
		for f in [fighter1, fighter2]:
			if f: f.set_physics_process(false)
		return
	if estado_atual != GameState.ARENA:
		return
	for f in [fighter1, fighter2]:
		if f: f.set_physics_process(true)
	_net_sync_state()
	_check_ring_out()

func _net_sync_state() -> void:
	if not _is_online():
		return
	for f in [fighter1, fighter2]:
		if not f or not is_instance_valid(f):
			continue
		if not f.is_multiplayer_authority():
			continue
		if f.has_method("rpc_net_state"):
			var anim_name := ""
			var rend = f.get("renderer") if f.get("renderer") != null else f.get_node_or_null("CharacterRenderer3D")
			if rend and rend.has_method("get_current_animation"):
				anim_name = str(rend.get_current_animation())
			f.rpc("rpc_net_state", f.global_position, f.rotation, f.velocity, f.dano_atual, f.vivo, f.em_stun, f.atacando, f.direcao_facing, anim_name)

func _is_online() -> bool:
	var gs = get_node_or_null("/root/GameSession")
	return gs != null and bool(gs.get("modo_online"))

func _check_ring_out() -> void:
	if _is_online() and not multiplayer.is_server():
		return
	var fighters = [fighter1, fighter2]
	for i in range(fighters.size()):
		var f = fighters[i]
		if not f or not f.vivo:
			continue
		var p: Vector3 = f.global_position
		var out: bool = p.y < ring_out_y or Vector2(p.x, p.z).length() > ring_out_radius
		if out:
			_play_sfx_global("res://assets/audio/sfx/death.mp3", -1.0)
			f.set_vivo(false)
			var vencedor := 2 if i == 0 else 1
			registrar_vitoria(vencedor)
			break

func _unhandled_input(event: InputEvent) -> void:
	if estado_atual == GameState.VITORIA and event.is_action_pressed("ui_accept"):
		GameSession.pause_overlay_mode = false
		_set_mouse_capture(false)
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
	if event.is_action_pressed("ui_cancel"):
		if estado_atual == GameState.ARENA:
			_toggle_pause()
		elif estado_atual == GameState.PAUSA:
			if _options_instance and is_instance_valid(_options_instance):
				_fechar_opcoes_pause()
				if pause_panel:
					pause_panel.visible = true
				_set_mouse_capture(false)
				if btn_continuar:
					btn_continuar.grab_focus()
				return
			_toggle_pause()
	if estado_atual == GameState.PAUSA and event.is_action_pressed("ui_accept"):
		if _options_instance and is_instance_valid(_options_instance):
			return
		# sair para menu (atalho). No online, usa fluxo de saída adequado.
		_on_btn_menu()
func _play_sfx_global(path: String, volume_db: float = 0.0) -> void:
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
