extends Node

## MVP online 1v1: host/client direto via ENet.
## Código de sala = base64url("ip:port") para facilitar compartilhamento.

signal connected_as_server
signal connected_as_client
signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
signal connection_failed
signal disconnected_from_server
signal lobby_state_changed

const DEFAULT_PORT := 8910
const MAX_CLIENTS := 1

var peer: ENetMultiplayerPeer
var is_online: bool = false
var is_host: bool = false
var is_peer_connected: bool = false # true quando conectado (server ativo ou cliente conectado)
var room_code: String = ""
var host_address: String = ""
var host_port: int = DEFAULT_PORT
var status_text: String = ""

# Lobby state (replicado por RPC)
var lobby := {
	"host_ready": false,
	"client_ready": false,
	"host_character": "guerreiro",
	"client_character": "mago",
	"host_name": "Jogador 1",
	"client_name": "Jogador 2",
	"melhor_de": 3,
}

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func host_game(port: int = DEFAULT_PORT) -> Error:
	reset_connection()
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_CLIENTS)
	if err != OK:
		status_text = "Falha ao criar servidor (porta %d)" % port
		return err
	multiplayer.multiplayer_peer = peer
	is_online = true
	is_host = true
	is_peer_connected = true
	host_port = port
	var ip := _get_local_ip()
	host_address = "%s:%d" % [ip, port]
	room_code = _make_code(ip, port)
	status_text = "Sala criada. Código: %s" % room_code
	connected_as_server.emit()
	lobby_state_changed.emit()
	return OK

func join_by_code(code: String) -> Error:
	var raw := code.strip_edges()
	# aceita ip:port direto
	if ":" in raw and not " " in raw and raw.split(":").size() == 2 and raw.split(":")[1].is_valid_int():
		var parts := raw.split(":")
		return join_game(parts[0], int(parts[1]))
	var decoded := _decode_code(raw)
	if decoded.is_empty():
		status_text = "Código inválido"
		return ERR_INVALID_PARAMETER
	var parts := decoded.split(":")
	if parts.size() != 2:
		status_text = "Código inválido"
		return ERR_INVALID_PARAMETER
	return join_game(parts[0], int(parts[1]))

func join_game(ip: String, port: int = DEFAULT_PORT) -> Error:
	reset_connection()
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		status_text = "Falha ao conectar em %s:%d" % [ip, port]
		return err
	multiplayer.multiplayer_peer = peer
	is_online = true
	is_host = false
	is_peer_connected = false
	host_port = port
	status_text = "Conectando em %s:%d..." % [ip, port]
	return OK

func reset_connection() -> void:
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	peer = null
	is_online = false
	is_host = false
	is_peer_connected = false
	room_code = ""
	host_address = ""
	status_text = ""
	lobby = {
		"host_ready": false,
		"client_ready": false,
		"host_character": "guerreiro",
		"client_character": "mago",
		"host_name": "Jogador 1",
		"client_name": "Jogador 2",
		"melhor_de": 3,
	}

func _on_peer_connected(id: int) -> void:
	status_text = "Jogador conectado: %d" % id
	peer_joined.emit(id)
	if is_host:
		rpc_id(id, "rpc_sync_lobby", lobby)

func _on_peer_disconnected(id: int) -> void:
	status_text = "Jogador desconectado: %d" % id
	peer_left.emit(id)
	if is_host:
		lobby.client_ready = false
		lobby_state_changed.emit()

func _on_connected_to_server() -> void:
	is_peer_connected = true
	status_text = "Conectado! Aguardando lobby..."
	connected_as_client.emit()
	rpc_id(1, "rpc_client_hello", lobby.client_name, lobby.client_character)

func _on_connection_failed() -> void:
	status_text = "Falha na conexão"
	reset_connection()
	connection_failed.emit()

func _on_server_disconnected() -> void:
	status_text = "Servidor desconectou"
	reset_connection()
	disconnected_from_server.emit()

@rpc("any_peer", "call_local", "reliable")
func rpc_sync_lobby(state: Dictionary) -> void:
	lobby = state.duplicate(true)
	lobby_state_changed.emit()

@rpc("any_peer", "reliable")
func rpc_client_hello(pname: String, character: String) -> void:
	if not multiplayer.is_server():
		return
	lobby.client_name = pname
	lobby.client_character = character
	rpc("rpc_sync_lobby", lobby)

@rpc("any_peer", "call_local", "reliable")
func rpc_set_ready(ready: bool) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = multiplayer.get_unique_id()
	if multiplayer.is_server():
		if sender == 1:
			lobby.host_ready = ready
		else:
			lobby.client_ready = ready
		rpc("rpc_sync_lobby", lobby)

@rpc("any_peer", "call_local", "reliable")
func rpc_set_character(character: String) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = multiplayer.get_unique_id()
	if multiplayer.is_server():
		if sender == 1:
			lobby.host_character = character
		else:
			lobby.client_character = character
		rpc("rpc_sync_lobby", lobby)

@rpc("any_peer", "call_local", "reliable")
func rpc_set_name(pname: String) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender == 0:
		sender = multiplayer.get_unique_id()
	if multiplayer.is_server():
		if sender == 1:
			lobby.host_name = pname
		else:
			lobby.client_name = pname
		rpc("rpc_sync_lobby", lobby)

@rpc("any_peer", "call_local", "reliable")
func rpc_set_melhor_de(v: int) -> void:
	if not multiplayer.is_server():
		return
	lobby.melhor_de = clampi(v, 1, 5)
	if lobby.melhor_de not in [1, 3, 5]:
		lobby.melhor_de = 3
	rpc("rpc_sync_lobby", lobby)

@rpc("authority", "call_local", "reliable")
func rpc_start_match() -> void:
	# aplica sessão em todos os peers
	var gs = get_node_or_null("/root/GameSession")
	if gs:
		gs.modo_online = true
		gs.modo_1_jogador = false
		gs.online_slot = get_local_slot()
		gs.nome_jogador1 = str(lobby.get("host_name", "Jogador 1"))
		gs.nome_jogador2 = str(lobby.get("client_name", "Jogador 2"))
		gs.personagem1 = str(lobby.get("host_character", "guerreiro"))
		gs.personagem2 = str(lobby.get("client_character", "mago"))
	var cfg = get_node_or_null("/root/ConfigLoader")
	if cfg:
		cfg.melhor_de = int(lobby.get("melhor_de", 3))
		cfg.salvar()
	lobby_state_changed.emit()
	get_tree().change_scene_to_file("res://scenes/3d/main_3d.tscn")

func request_start_match() -> void:
	if not is_host:
		return
	if lobby.host_ready and lobby.client_ready:
		rpc("rpc_start_match")

func both_ready() -> bool:
	return lobby.host_ready and lobby.client_ready

func get_local_slot() -> String:
	return "host" if is_host else "client"

func _make_code(ip: String, port: int) -> String:
	var raw := "%s:%d" % [ip, port]
	return Marshalls.utf8_to_base64(raw).replace("+","-").replace("/","_").replace("=","")

func _decode_code(code: String) -> String:
	var b64 := code.replace("-","+").replace("_","/")
	while b64.length() % 4 != 0:
		b64 += "="
	var raw := Marshalls.base64_to_raw(b64)
	if raw.size() == 0:
		return ""
	return raw.get_string_from_utf8()

func _get_local_ip() -> String:
	var addrs := IP.get_local_addresses()
	for a in addrs:
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and "." in a):
			return a
	for a in addrs:
		if ":" not in a and a != "127.0.0.1":
			return a
	return "127.0.0.1"
