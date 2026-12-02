extends Control

const PERSONAGENS := ["guerreiro", "mago", "arqueiro"]
const NOMES_P := {"guerreiro":"Guerreiro","mago":"Mago","arqueiro":"Arqueiro"}

var panel: PanelContainer
var title: Label
var status_lbl: Label
var code_lbl: Label
var code_input: LineEdit
var btn_host: Button
var btn_join: Button
var btn_copy: Button
var btn_back: Button
var btn_ready: Button
var btn_start: Button

var host_name_edit: LineEdit
var client_name_edit: LineEdit
var host_char_opt: OptionButton
var client_char_opt: OptionButton
var host_ready_lbl: Label
var client_ready_lbl: Label
var md_row: HBoxContainer
var btn_md1: Button
var btn_md3: Button
var btn_md5: Button

var _local_ready := false
var _connected_lobby_visible := false

func _ready() -> void:
	UIStyle.make_bg(self)
	_build_ui()
	_connect_net()
	_refresh()

func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 0)
	UIStyle.style_ornate_panel(panel)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	title = Label.new()
	title.text = "1V1 ONLINE"
	UIStyle.style_title(title, 36)
	vb.add_child(title)

	status_lbl = Label.new()
	UIStyle.style_subtitle(status_lbl)
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(status_lbl)

	# Connection row
	var conn := HBoxContainer.new()
	conn.add_theme_constant_override("separation", 8)
	conn.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(conn)

	btn_host = Button.new()
	btn_host.text = "Criar Sala"
	UIStyle.style_button(btn_host, true, UIStyle.COL_ACCENT)
	UIStyle.wire_button_animations(btn_host)
	btn_host.pressed.connect(_on_host)
	conn.add_child(btn_host)

	code_input = LineEdit.new()
	code_input.placeholder_text = "Código da sala"
	code_input.custom_minimum_size = Vector2(260, 40)
	UIStyle.style_line_edit(code_input)
	conn.add_child(code_input)

	btn_join = Button.new()
	btn_join.text = "Entrar"
	UIStyle.style_button(btn_join, true, UIStyle.COL_ACCENT2)
	UIStyle.wire_button_animations(btn_join)
	btn_join.pressed.connect(_on_join)
	conn.add_child(btn_join)

	# Room code display
	var code_row := HBoxContainer.new()
	code_row.alignment = BoxContainer.ALIGNMENT_CENTER
	code_row.add_theme_constant_override("separation", 8)
	vb.add_child(code_row)
	code_lbl = Label.new()
	UIStyle.style_label(code_lbl, 16, UIStyle.COL_CYAN)
	code_lbl.text = "Código: -"
	code_row.add_child(code_lbl)
	btn_copy = Button.new()
	btn_copy.text = "Copiar"
	UIStyle.style_button(btn_copy, false, UIStyle.COL_CYAN)
	btn_copy.custom_minimum_size = Vector2(90, 36)
	UIStyle.wire_button_animations(btn_copy)
	btn_copy.pressed.connect(_on_copy)
	code_row.add_child(btn_copy)

	# Players
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 12)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(cards)

	var host_card = _build_player_card("HOST", true)
	cards.add_child(host_card)
	var client_card = _build_player_card("CLIENTE", false)
	cards.add_child(client_card)

	# MD row (host controls)
	md_row = HBoxContainer.new()
	md_row.alignment = BoxContainer.ALIGNMENT_CENTER
	md_row.add_theme_constant_override("separation", 8)
	vb.add_child(md_row)
	var md_lbl := Label.new()
	md_lbl.text = "Formato:"
	UIStyle.style_label(md_lbl, 14, UIStyle.COL_MUTED)
	md_row.add_child(md_lbl)
	btn_md1 = Button.new(); btn_md3 = Button.new(); btn_md5 = Button.new()
	for pair in [[btn_md1,1],[btn_md3,3],[btn_md5,5]]:
		var b: Button = pair[0]; var v: int = pair[1]
		b.text = "MD%d" % v
		b.custom_minimum_size = Vector2(64, 36)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		UIStyle.style_button(b, false, UIStyle.COL_CYAN)
		b.add_theme_font_size_override("font_size", 14)
		UIStyle.wire_button_animations(b)
		b.pressed.connect(func(): _on_md(v))
		md_row.add_child(b)

	# Actions
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 10)
	vb.add_child(actions)

	btn_back = Button.new()
	btn_back.text = "Voltar"
	UIStyle.style_button(btn_back, false, UIStyle.COL_MUTED)
	UIStyle.wire_button_animations(btn_back)
	btn_back.pressed.connect(_on_back)
	actions.add_child(btn_back)

	btn_ready = Button.new()
	btn_ready.text = "Pronto"
	UIStyle.style_button(btn_ready, true, UIStyle.COL_SUCCESS)
	UIStyle.wire_button_animations(btn_ready)
	btn_ready.pressed.connect(_on_ready)
	actions.add_child(btn_ready)

	btn_start = Button.new()
	btn_start.text = "Iniciar Partida"
	UIStyle.style_button(btn_start, true, UIStyle.COL_ACCENT)
	UIStyle.wire_button_animations(btn_start)
	btn_start.pressed.connect(_on_start)
	actions.add_child(btn_start)

	# push changes on edit
	host_name_edit.text_changed.connect(func(_t): if _net_connected() and NetworkManager.is_host: NetworkManager.rpc("rpc_set_name", host_name_edit.text.strip_edges()))
	client_name_edit.text_changed.connect(func(_t): if _net_connected() and not NetworkManager.is_host: NetworkManager.rpc("rpc_set_name", client_name_edit.text.strip_edges()))
	host_char_opt.item_selected.connect(func(i): if _net_connected() and NetworkManager.is_host: NetworkManager.rpc("rpc_set_character", PERSONAGENS[i]))
	client_char_opt.item_selected.connect(func(i): if _net_connected() and not NetworkManager.is_host: NetworkManager.rpc("rpc_set_character", PERSONAGENS[i]))

func _build_player_card(label_text: String, is_host_card: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(320, 0)
	UIStyle.style_panel(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	var lbl := Label.new()
	lbl.text = label_text
	UIStyle.style_label(lbl, 14, UIStyle.COL_ACCENT if is_host_card else UIStyle.COL_ACCENT2)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lbl)

	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "Nome"
	UIStyle.style_line_edit(name_edit)
	vb.add_child(name_edit)

	var opt := OptionButton.new()
	UIStyle.style_option(opt)
	for p in PERSONAGENS:
		opt.add_item(NOMES_P[p])
	vb.add_child(opt)

	var ready_lbl := Label.new()
	ready_lbl.text = "Não pronto"
	UIStyle.style_label(ready_lbl, 14, UIStyle.COL_DANGER)
	ready_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ready_lbl)

	if is_host_card:
		host_name_edit = name_edit
		host_char_opt = opt
		host_ready_lbl = ready_lbl
	else:
		client_name_edit = name_edit
		client_char_opt = opt
		client_ready_lbl = ready_lbl
	return card

func _net_connected() -> bool:
	return NetworkManager.is_online and NetworkManager.is_peer_connected

func _connect_net() -> void:
	if not NetworkManager.lobby_state_changed.is_connected(_refresh):
		NetworkManager.lobby_state_changed.connect(_refresh)
	if not NetworkManager.connected_as_server.is_connected(_refresh):
		NetworkManager.connected_as_server.connect(_refresh)
	if not NetworkManager.connected_as_client.is_connected(_refresh):
		NetworkManager.connected_as_client.connect(_refresh)
	if not NetworkManager.peer_joined.is_connected(_on_peer_joined):
		NetworkManager.peer_joined.connect(_on_peer_joined)
	if not NetworkManager.peer_left.is_connected(_refresh_unbound):
		NetworkManager.peer_left.connect(_refresh_unbound)
	if not NetworkManager.connection_failed.is_connected(_refresh):
		NetworkManager.connection_failed.connect(_refresh)
	if not NetworkManager.disconnected_from_server.is_connected(_on_disconnected):
		NetworkManager.disconnected_from_server.connect(_on_disconnected)

func _refresh_unbound(_id = 0) -> void:
	_refresh()

func _on_peer_joined(_id: int) -> void:
	# when peer joins, push our current selection
	_push_local_state()
	_refresh()

func _on_disconnected() -> void:
	_local_ready = false
	_refresh()

func _push_local_state() -> void:
	if not _net_connected():
		return
	var slot = NetworkManager.get_local_slot()
	if slot == "host":
		NetworkManager.rpc("rpc_set_name", host_name_edit.text.strip_edges() if host_name_edit.text.strip_edges() != "" else "Jogador 1")
		NetworkManager.rpc("rpc_set_character", PERSONAGENS[host_char_opt.selected])
	else:
		NetworkManager.rpc("rpc_set_name", client_name_edit.text.strip_edges() if client_name_edit.text.strip_edges() != "" else "Jogador 2")
		NetworkManager.rpc("rpc_set_character", PERSONAGENS[client_char_opt.selected])

func _refresh() -> void:
	var online := NetworkManager.is_online
	var is_host := NetworkManager.is_host
	var st := NetworkManager.status_text if NetworkManager.status_text != "" else "Crie uma sala ou entre com um código."
	if NetworkManager.is_online and not _net_connected():
		st += " (aguardando conexão...)"
	status_lbl.text = st
	var code_txt := NetworkManager.room_code if NetworkManager.room_code != "" else "-"
	if NetworkManager.host_address != "":
		code_txt += "  |  IP: %s" % NetworkManager.host_address
	code_lbl.text = "Código: %s" % code_txt

	btn_host.disabled = online
	btn_join.disabled = online
	code_input.editable = not online
	btn_copy.disabled = NetworkManager.room_code == ""

	# reflect lobby state
	var L = NetworkManager.lobby
	host_name_edit.text = str(L.get("host_name","Jogador 1"))
	client_name_edit.text = str(L.get("client_name","Jogador 2"))
	host_char_opt.selected = max(0, PERSONAGENS.find(str(L.get("host_character","guerreiro"))))
	client_char_opt.selected = max(0, PERSONAGENS.find(str(L.get("client_character","mago"))))
	host_ready_lbl.text = "Pronto" if L.get("host_ready", false) else "Não pronto"
	host_ready_lbl.add_theme_color_override("font_color", UIStyle.COL_SUCCESS if L.get("host_ready", false) else UIStyle.COL_DANGER)
	client_ready_lbl.text = "Pronto" if L.get("client_ready", false) else "Não pronto"
	client_ready_lbl.add_theme_color_override("font_color", UIStyle.COL_SUCCESS if L.get("client_ready", false) else UIStyle.COL_DANGER)

	# only local slot editable
	var local_slot = NetworkManager.get_local_slot() if online else ""
	host_name_edit.editable = (local_slot == "host")
	host_char_opt.disabled = (local_slot != "host")
	client_name_edit.editable = (local_slot == "client")
	client_char_opt.disabled = (local_slot != "client")

	# MD host only
	for b in [btn_md1, btn_md3, btn_md5]:
		b.disabled = not (online and is_host)
	_refresh_md_buttons(int(L.get("melhor_de", 3)))

	var connected := _net_connected()
	var can_ready := NetworkManager.is_online and (NetworkManager.is_host or NetworkManager.is_peer_connected)
	btn_ready.disabled = not can_ready
	btn_start.visible = online and is_host
	btn_start.disabled = not NetworkManager.both_ready()

	# keep local ready in sync with UI
	if online:
		_local_ready = bool(L.get("host_ready", false)) if is_host else bool(L.get("client_ready", false))
		btn_ready.text = "Cancelar" if _local_ready else "Pronto"
		UIStyle.style_button(btn_ready, true, UIStyle.COL_DANGER if _local_ready else UIStyle.COL_SUCCESS)

func _refresh_md_buttons(v: int) -> void:
	for pair in [[btn_md1,1],[btn_md3,3],[btn_md5,5]]:
		var b: Button = pair[0]; var md: int = pair[1]
		UIStyle.style_button(b, md == v, UIStyle.COL_CYAN)
		b.custom_minimum_size = Vector2(64, 36)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size", 14)

func _on_host() -> void:
	var err := NetworkManager.host_game()
	if err != OK:
		status_lbl.text = NetworkManager.status_text
		return
	host_name_edit.text = GameSession.nome_jogador1
	if _net_connected():
		NetworkManager.rpc("rpc_set_name", host_name_edit.text)
	_refresh()

func _on_join() -> void:
	var code := code_input.text.strip_edges()
	if code == "":
		status_lbl.text = "Digite o código da sala."
		return
	var desired_name := client_name_edit.text.strip_edges()
	if desired_name == "":
		desired_name = GameSession.nome_jogador2 if GameSession.nome_jogador2 != "" else "Jogador 2"
	var desired_char: String = str(PERSONAGENS[client_char_opt.selected]) if client_char_opt else "mago"
	var err := NetworkManager.join_by_code(code)
	if err != OK:
		status_lbl.text = NetworkManager.status_text
		return
	NetworkManager.lobby.client_name = desired_name
	NetworkManager.lobby.client_character = desired_char
	client_name_edit.text = desired_name
	_refresh()

func _on_copy() -> void:
	if NetworkManager.room_code != "":
		DisplayServer.clipboard_set(NetworkManager.room_code)
		status_lbl.text = "Código copiado!"

func _on_ready() -> void:
	if not NetworkManager.is_online:
		status_lbl.text = "Crie ou entre em uma sala primeiro."
		return
	if not NetworkManager.is_host and not NetworkManager.is_peer_connected:
		status_lbl.text = "Aguarde a conexão ser estabelecida..."
		return
	var L = NetworkManager.lobby
	var currently_ready := bool(L.get("host_ready", false)) if NetworkManager.is_host else bool(L.get("client_ready", false))
	_local_ready = not currently_ready
	if NetworkManager.is_host:
		# host é servidor: aplica direto e sincroniza
		NetworkManager.lobby.host_name = host_name_edit.text.strip_edges() if host_name_edit.text.strip_edges() != "" else "Jogador 1"
		NetworkManager.lobby.host_character = PERSONAGENS[host_char_opt.selected]
		NetworkManager.lobby.host_ready = _local_ready
		NetworkManager.rpc("rpc_sync_lobby", NetworkManager.lobby)
	else:
		NetworkManager.rpc_id(1, "rpc_set_name", client_name_edit.text.strip_edges() if client_name_edit.text.strip_edges() != "" else "Jogador 2")
		NetworkManager.rpc_id(1, "rpc_set_character", PERSONAGENS[client_char_opt.selected])
		NetworkManager.rpc_id(1, "rpc_set_ready", _local_ready)
		NetworkManager.lobby.client_ready = _local_ready
	# feedback UI
	btn_ready.text = "Cancelar" if _local_ready else "Pronto"
	UIStyle.style_button(btn_ready, true, UIStyle.COL_DANGER if _local_ready else UIStyle.COL_SUCCESS)
	if NetworkManager.is_host:
		host_ready_lbl.text = "Pronto" if _local_ready else "Não pronto"
		host_ready_lbl.add_theme_color_override("font_color", UIStyle.COL_SUCCESS if _local_ready else UIStyle.COL_DANGER)
	else:
		client_ready_lbl.text = "Pronto" if _local_ready else "Não pronto"
		client_ready_lbl.add_theme_color_override("font_color", UIStyle.COL_SUCCESS if _local_ready else UIStyle.COL_DANGER)
	btn_start.disabled = not NetworkManager.both_ready()
	_refresh()

func _on_start() -> void:
	_push_local_state()
	NetworkManager.request_start_match()

func _on_md(v: int) -> void:
	if NetworkManager.is_host and _net_connected():
		NetworkManager.rpc("rpc_set_melhor_de", v)

func _on_back() -> void:
	NetworkManager.reset_connection()
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

var _connect_wait: float = 0.0

func _process(delta: float) -> void:
	if NetworkManager.is_online and not NetworkManager.is_host and not NetworkManager.is_peer_connected:
		_connect_wait += delta
		if _connect_wait > 12.0:
			status_lbl.text = "Não conectou. Verifique o IP:porta/código, firewall e se o host criou a sala. Tente 127.0.0.1:8910 na mesma máquina."
			_connect_wait = 0.0
	else:
		_connect_wait = 0.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		# don't hard reset on scene change to match start; only if leaving intentionally?
		pass
