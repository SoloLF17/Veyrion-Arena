extends CharacterBody3D
class_name Fighter3D

signal ataque_realizado
signal round_vitoria(vencedor: int)
signal dano_alterado(dano_atual: float, dano_max: float)

@export var player_number: int = 1
@export var input_prefix: String = "p1"
@export var personagem: String = "mago"
@export var cpu: bool = false
@export var stocks: int = 3
@export var dano_max: float = 300.0
@export var dano_atual: float = 0.0
@export var dano_base: int = 12
@export var alcance_ataque: float = 1.6
@export var attack_range: float = 1.6 # alias/export para ranged/melee
@export var knockback_base: float = 8.0
@export var cooldown_ataque: float = 0.5
@export var cooldown_especial: float = 2.0
@export var cooldown_cura: float = 4.0
@export var velocidade: float = 5.5
@export var offset_altura_pes: float = 0.0
@export var jump_force: float = 7.5
@export var gravity: float = 22.0
@export var max_air_jumps: int = 2
@export var dash_speed: float = 12.0
@export var dash_duration: float = 0.12
@export var dodge_duration: float = 0.25
@export var dodge_invuln: float = 0.2
@export var debug_hitbox: bool = true
@export var projectile_speed: float = 16.0
@export var projectile_max_distance: float = 10.0
@export var projectile_spawn_offset: Vector3 = Vector3(0.35, 1.15, 0.7) # x=lado, y=altura, z=frente (distância)

var vivo: bool = true
var em_stun: float = 0.0
var cooldowns: Dictionary = {"ataque": 0.0, "especial": 0.0, "cura": 0.0}
var atacando: bool = false
var direcao_facing: Vector3 = Vector3.FORWARD
var _seq_ataque: int = 0

# Online
var net_local: bool = true
var _net_pos_history: Array = [] # [{t:float, pos:Vector3}]
const NET_HISTORY_MAX := 30
var _air_jumps: int = 0
var _dash_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.ZERO
var _dash_cd: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_invuln_timer: float = 0.0
var _dodge_cd: float = 0.0
var _step_timer: float = 0.0
var _was_on_floor: bool = false
var _ai_timer: float = 0.0
var _ai_move: Vector2 = Vector2.ZERO
var _ai_attack: bool = false
var _ai_special: bool = false
var _ai_jump: bool = false
var _lock_target: Node3D = null
var _hurtbox: Area3D
var _hitbox: Area3D
var _hitbox_shape: CollisionShape3D
var _hitbox_active: bool = false
var _hit_targets: Array = []
var _hitbox_dano: int = 0
var _hitbox_especial: bool = false
var _hitbox_seq: int = 0
var _hitbox_debug: MeshInstance3D
var ability_slot: int = 0
const ABILITY_SLOTS := ["ataque", "especial"]
var _lmb_was_pressed: bool = false
var _rmb_was_pressed: bool = false
var bloqueando: bool = false
var _projectile_spawn: Marker3D
var _ranged_release_pending_seq: int = -1

const PROJECTILE_SCENES := {
	"magic": "res://scenes/3d/projectiles/magic_projectile.tscn",
	"arrow": "res://scenes/3d/projectiles/arrow_projectile.tscn",
}

const SFX := {
	"mage_attack": "res://assets/audio/sfx/mage_attack.mp3",
	"mage_special": "res://assets/audio/sfx/mage_special.mp3",
	"mage_hit": "res://assets/audio/sfx/mage_hit.mp3",
	"mage_heal": "res://assets/audio/sfx/mage_heal.mp3",
	"shield_block": "res://assets/audio/sfx/shield_block.mp3",
	"arrow_attack": "res://assets/audio/sfx/arrow_attack.mp3",
	"arrow_special": "res://assets/audio/sfx/mage_special_cast.mp3",
	"arrow_hit": "res://assets/audio/sfx/arrow_hit.mp3",
	"arrow_special_hit": "res://assets/audio/sfx/mage_special_hit.mp3",
	"warrior_attack": "res://assets/audio/sfx/warrior_attack.mp3",
	"warrior_hit": "res://assets/audio/sfx/warrior_hit.mp3",
	"warrior_special_attack": "res://assets/audio/sfx/warrior_special_attack.mp3",
	"warrior_special_hit": "res://assets/audio/sfx/warrior_special_hit.mp3",
	"potion_drink": "res://assets/audio/sfx/potion_drink.mp3",
	"walk_grass": "res://assets/audio/sfx/walk_grass.mp3",
	"run_grass": "res://assets/audio/sfx/run_grass.mp3",
	"dodge": "res://assets/audio/sfx/dodge.mp3",
	"jump": "res://assets/audio/sfx/jump.mp3",
	"land": "res://assets/audio/sfx/land.mp3",
	"hit_generic": "res://assets/audio/sfx/hit_generic.mp3",
}

# Config por personagem: modo, alcance, projétil, velocidade, dano extra
const RANGED_CONFIG := {
	"mago": {
		"mode": "ranged",
		"attack_range": 9.0,
		"special_range": 11.0,
		"projectile": "magic",
		"projectile_speed": 15.0,
		"special_speed": 18.0,
		"spawn_offset": Vector3(0.25, 1.25, 0.85),
		"attack_anim": "Spellcast_Shoot",
		"special_anim": "Spellcast_Long",
		"attack_profile": {"startup": 0.22, "active": 0.10, "recovery": 0.28},
		"special_profile": {"startup": 0.35, "active": 0.12, "recovery": 0.35},
	},
	"arqueiro": {
		"mode": "ranged",
		"attack_range": 10.0,
		"special_range": 12.0,
		"projectile": "arrow",
		"projectile_speed": 24.0,
		"special_speed": 30.0,
		"spawn_offset": Vector3(0.2, 1.2, 0.9),
		"attack_anim": "2H_Ranged_Shoot",
		"special_anim": "1H_Ranged_Shoot",
		"attack_profile": {"startup": 0.30, "active": 0.08, "recovery": 0.25},
		"special_profile": {"startup": 0.20, "active": 0.08, "recovery": 0.20},
	},
}

@onready var renderer = get_node_or_null("CharacterRenderer3D")

const MODELOS := {
	"mago": "res://assets/models/characters/Mage.glb",
	"guerreiro": "res://assets/models/characters/Knight.glb",
	"barbarian": "res://assets/models/characters/Barbarian.glb",
	"arqueiro": "res://assets/models/characters/Rogue.glb",
}

const ATTACK_PROFILES := {
	"ataque": {"startup": 0.16, "active": 0.12, "recovery": 0.20},
	"especial": {"startup": 0.32, "active": 0.14, "recovery": 0.28},
}

func _ready() -> void:
	add_to_group("fighters_3d")
	collision_layer = 2
	collision_mask = 1 | 2
	if not MODELOS.has(personagem):
		personagem = "mago"
	_setup_combat_areas()
	_setup_projectile_spawn()
	_carregar_modelo()
	_aplicar_config_ranged()
	_tocar_anim("idle")

func _setup_combat_areas() -> void:
	# Hurtbox: recebe dano
	_hurtbox = Area3D.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = 4
	_hurtbox.collision_mask = 0
	_hurtbox.monitorable = true
	_hurtbox.monitoring = false
	var hshape := CollisionShape3D.new()
	var hcap := CapsuleShape3D.new()
	hcap.radius = 0.45
	hcap.height = 1.8
	hshape.shape = hcap
	hshape.position = Vector3(0, 0.9, 0)
	_hurtbox.add_child(hshape)
	add_child(_hurtbox)
	if OS.is_debug_build() and debug_hitbox:
		var hdebug := MeshInstance3D.new()
		var hmesh := CapsuleMesh.new()
		hmesh.radius = hcap.radius
		hmesh.height = hcap.height
		hdebug.mesh = hmesh
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.2, 1.0, 0.4, 0.15)
		hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hdebug.material_override = hmat
		hdebug.position = hshape.position
		_hurtbox.add_child(hdebug)
	
	# Hitbox: causa dano
	_hitbox = Area3D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 4
	_hitbox.monitoring = false
	_hitbox.monitorable = false
	_hitbox_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 1.2, 1.2)
	_hitbox_shape.shape = box
	_hitbox_shape.position = Vector3(0, 1.0, -0.8)
	_hitbox.add_child(_hitbox_shape)
	_hitbox_debug = MeshInstance3D.new()
	var dmesh := BoxMesh.new()
	dmesh.size = box.size
	_hitbox_debug.mesh = dmesh
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(1.0, 0.3, 0.2, 0.2)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hitbox_debug.material_override = dmat
	_hitbox_debug.position = _hitbox_shape.position
	_hitbox_debug.visible = false
	_hitbox.add_child(_hitbox_debug)
	add_child(_hitbox)
	_hitbox.area_entered.connect(_on_hitbox_area_entered)

func _setup_projectile_spawn() -> void:
	_projectile_spawn = get_node_or_null("ProjectileSpawn") as Marker3D
	if not _projectile_spawn:
		_projectile_spawn = Marker3D.new()
		_projectile_spawn.name = "ProjectileSpawn"
		add_child(_projectile_spawn)
	_atualizar_spawn_offset()

func _atualizar_spawn_offset() -> void:
	if not _projectile_spawn:
		return
	var cfg := _get_ranged_cfg()
	var off: Vector3 = cfg.get("spawn_offset", projectile_spawn_offset)
	# Convenção: +Z local é para trás em Godot (-Z é frente). off.z = distância para frente.
	_projectile_spawn.position = Vector3(off.x, off.y, -absf(off.z))

func _get_ranged_cfg() -> Dictionary:
	return RANGED_CONFIG.get(personagem, {})

func _is_ranged() -> bool:
	return _get_ranged_cfg().get("mode", "melee") == "ranged"

func _is_ranged_attack(tipo: String) -> bool:
	if not _is_ranged():
		return false
	# Mago e arqueiro: ataque e especial são à distância
	return tipo in ["ataque", "especial"]

func _get_projectile_kind() -> String:
	return str(_get_ranged_cfg().get("projectile", "magic"))

func _get_attack_anim_key(tipo: String) -> String:
	if _is_ranged_attack(tipo):
		var cfg := _get_ranged_cfg()
		var key := "special_anim" if tipo == "especial" else "attack_anim"
		var anim_name := str(cfg.get(key, "special" if tipo == "especial" else "attack"))
		if renderer and renderer.has_method("resolve_anim_name"):
			return renderer.resolve_anim_name(anim_name)
		return anim_name
	return "special" if tipo == "especial" else "attack"

func _get_attack_range_for(tipo: String) -> float:
	if _is_ranged_attack(tipo):
		var cfg := _get_ranged_cfg()
		if tipo == "especial":
			return float(cfg.get("special_range", attack_range))
		return float(cfg.get("attack_range", attack_range))
	return alcance_ataque

func _aplicar_config_ranged() -> void:
	_atualizar_spawn_offset()
	# expõe alcance atual para debug/IA
	if _is_ranged():
		attack_range = float(_get_ranged_cfg().get("attack_range", attack_range))
		alcance_ataque = attack_range

func _unhandled_input(event: InputEvent) -> void:
	pass

func _carregar_modelo() -> void:
	if not renderer:
		renderer = get_node_or_null("CharacterRenderer3D")
	if renderer:
		renderer.set_model(MODELOS.get(personagem, ""))
		if not renderer.animation_finished.is_connected(_on_anim_finished):
			renderer.animation_finished.connect(_on_anim_finished)
		if renderer.has_signal("ranged_release") and not renderer.ranged_release.is_connected(_on_ranged_release):
			renderer.ranged_release.connect(_on_ranged_release)
		_configurar_trilhas_ranged()

func _configurar_trilhas_ranged() -> void:
	if not renderer or not renderer.has_method("add_ranged_release_track"):
		return
	if not _is_ranged():
		return
	for tipo in ["ataque", "especial"]:
		var profile := _get_attack_profile(tipo)
		var anim_key := _get_attack_anim_key(tipo)
		var release_time := float(profile.get("startup", 0.18))
		var logical := "special" if tipo == "especial" else "attack"
		renderer.add_ranged_release_track(anim_key, release_time, logical)

func _on_ranged_release(anim_key: String) -> void:
	# Disparo sincronizado pela Call Method Track da animação
	if not vivo or not atacando:
		return
	if _ranged_release_pending_seq != _seq_ataque:
		return
	var especial := anim_key == "special" or str(anim_key) == "Spellcast_Shoot"
	# Evita disparo duplo (timer de fallback já disparou)
	_ranged_release_pending_seq = -1
	_disparar_projetil(especial)

func _process(_delta: float) -> void:
	# Atualiza posição global para interação de grama/shaders (jogador principal)
	if player_number == 1:
		RenderingServer.global_shader_parameter_set("posicao_jogador", global_position + Vector3(0, offset_altura_pes, 0))

func _is_online_match() -> bool:
	var gs = get_node_or_null("/root/GameSession")
	return gs != null and bool(gs.get("modo_online"))

func _is_net_authority() -> bool:
	if not _is_online_match():
		return true
	return is_multiplayer_authority()

func _record_net_pos() -> void:
	_net_pos_history.append({"t": Time.get_ticks_msec() / 1000.0, "pos": global_position})
	if _net_pos_history.size() > NET_HISTORY_MAX:
		_net_pos_history.remove_at(0)

func get_net_pos_at(t: float) -> Vector3:
	if _net_pos_history.is_empty():
		return global_position
	var best: Vector3 = _net_pos_history[0].pos
	for e in _net_pos_history:
		if float(e.t) <= t:
			best = e.pos
		else:
			break
	return best

func _physics_process(delta: float) -> void:
	if not vivo:
		bloqueando = false
		return
	_record_net_pos()
	# Online: só a autoridade simula este fighter
	if _is_online_match() and not _is_net_authority():
		_atualizar_cooldowns(delta)
		if em_stun > 0.0:
			em_stun = max(0.0, em_stun - delta)
		return
	_atualizar_cooldowns(delta)
	if em_stun > 0.0:
		em_stun = max(0.0, em_stun - delta)
	if _dash_cd > 0.0: _dash_cd = max(0.0, _dash_cd - delta)
	if _dodge_cd > 0.0: _dodge_cd = max(0.0, _dodge_cd - delta)
	if _dodge_invuln_timer > 0.0: _dodge_invuln_timer = max(0.0, _dodge_invuln_timer - delta)
	if _dodge_timer > 0.0:
		_dodge_timer = max(0.0, _dodge_timer - delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		if velocity.y < 0: velocity.y = 0.0
		_air_jumps = 0
	
	bloqueando = false
	var input_dir := Vector2.ZERO
	var wants_jump := false
	var wants_attack := false
	var wants_special := false
	var wants_heal := false
	var wants_dash := false
	var wants_dodge := false
	var wants_lock := false
	
	var can_move := em_stun <= 0.0 and _dash_timer <= 0.0 and _dodge_timer <= 0.0
	var can_act := can_move and not atacando
	if can_move:
		if cpu:
			_atualizar_ia(delta)
			input_dir = _ai_move
			wants_jump = _ai_jump
			if can_act:
				wants_attack = _ai_attack
				wants_special = _ai_special
		elif net_local:
			input_dir = _ler_movimento()
			wants_jump = _acao_just("jump")
			wants_lock = _acao_just("lockon")
			# Cura (E) e Dodge (F) por ação
			if can_act and _acao_just("heal"):
				wants_heal = true
			if can_act and _acao_just("dodge") and _dodge_cd <= 0.0:
				wants_dodge = true
			# Mouse: LMB ataque, RMB especial ou bloqueio (guerreiro)
			if can_act and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not _lmb_was_pressed:
				_lmb_was_pressed = true
				wants_attack = true
			elif not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				_lmb_was_pressed = false
			var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
			if personagem == "guerreiro":
				bloqueando = rmb and can_act and not wants_attack and not wants_dodge and not wants_heal
			else:
				if rmb and not _rmb_was_pressed and can_act and not wants_attack and not wants_heal:
					wants_special = true
				_rmb_was_pressed = rmb
	
	if wants_lock:
		_toggle_lock()
	_atualizar_lock_target()
	
	if bloqueando:
		input_dir = Vector2.ZERO
	
	if wants_jump:
		_tentar_pular()
	if wants_attack:
		executar_ataque("ataque")
	if wants_special:
		executar_ataque("especial")
	if wants_heal:
		curar(20)
	if wants_dash and _dash_cd <= 0.0 and is_on_floor() and input_dir.length() > 0.1:
		_iniciar_dash(input_dir)
	if wants_dodge:
		_iniciar_dodge(input_dir)
	
	# movimento horizontal
	var move_vec := _camera_relative(input_dir)
	if _dash_timer > 0.0:
		_dash_timer = max(0.0, _dash_timer - delta)
		velocity.x = _dash_dir.x * dash_speed
		velocity.z = _dash_dir.z * dash_speed
	elif _dodge_timer > 0.0:
		velocity.x = _dash_dir.x * dash_speed * 0.7
		velocity.z = _dash_dir.z * dash_speed * 0.7
	else:
		# Permite mover durante ataque (sem travar o jogador)
		var speed_mult := 0.75 if atacando else 1.0
		var target_vel := move_vec * velocidade * speed_mult
		velocity.x = move_toward(velocity.x, target_vel.x, 40.0 * delta)
		velocity.z = move_toward(velocity.z, target_vel.z, 40.0 * delta)
	
	# facing - mira pela câmera quando jogador local; CPU mira no alvo
	var face_dir := Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if cpu:
		var alvo_face = _encontrar_alvo_proximo()
		if alvo_face and is_instance_valid(alvo_face):
			face_dir = alvo_face.global_position - global_position
		elif move_vec.length() > 0.1:
			face_dir = move_vec
	elif cam and cam.has_method("get_aim_direction"):
		face_dir = cam.get_aim_direction()
	elif is_instance_valid(_lock_target) and _lock_target.is_inside_tree():
		face_dir = _lock_target.global_position - global_position
	elif move_vec.length() > 0.1:
		face_dir = move_vec
	face_dir.y = 0
	if face_dir.length() > 0.01:
		direcao_facing = face_dir.normalized()
		var target_yaw := atan2(direcao_facing.x, direcao_facing.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(12.0 * delta, 0.0, 1.0))
	
	var was_on_floor := is_on_floor()
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		_play_sfx("land", global_position, -4.0)
	_was_on_floor = is_on_floor()
	_atualizar_animacao_movimento(delta)

func _camera_relative(input_dir: Vector2) -> Vector3:
	if input_dir.length() < 0.01:
		return Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	var basis := Basis.IDENTITY
	if cam:
		basis = cam.global_transform.basis
	var forward := -basis.z
	var right := basis.x
	forward.y = 0
	right.y = 0
	forward = forward.normalized()
	right = right.normalized()
	var move := (right * input_dir.x + forward * input_dir.y)
	if move.length() > 1.0:
		move = move.normalized()
	return move

func _ler_movimento() -> Vector2:
	var x := Input.get_action_strength("%s_right" % input_prefix) - Input.get_action_strength("%s_left" % input_prefix)
	var y := Input.get_action_strength("%s_forward" % input_prefix) - Input.get_action_strength("%s_back" % input_prefix)
	# fallback para 2D actions (guardado para projetos que removeram inputs legados)
	if x == 0 and y == 0:
		var r_act := "player_%s_right" % str(player_number)
		var l_act := "player_%s_left" % str(player_number)
		var right_v := Input.get_action_strength(r_act) if InputMap.has_action(r_act) else 0.0
		var left_v := Input.get_action_strength(l_act) if InputMap.has_action(l_act) else 0.0
		x = right_v - left_v
		# sem forward/back antigos, usa up/down como forward/back no 3D
		var up_action := "player_%s_up" % str(player_number)
		var down_action := "player_%s_down" % str(player_number)
		var up := Input.get_action_strength(up_action) if InputMap.has_action(up_action) else 0.0
		var down := Input.get_action_strength(down_action) if InputMap.has_action(down_action) else 0.0
		y = up - down
	return Vector2(x, y)

func _acao_just(sufixo: String) -> bool:
	var a := "%s_%s" % [input_prefix, sufixo]
	if InputMap.has_action(a) and Input.is_action_just_pressed(a):
		return true
	var b := "player_%s_%s" % [str(player_number), sufixo]
	if InputMap.has_action(b) and Input.is_action_just_pressed(b):
		return true
	return false

func _acao_pressed(sufixo: String) -> bool:
	var a := "%s_%s" % [input_prefix, sufixo]
	if InputMap.has_action(a) and Input.is_action_pressed(a):
		return true
	var b := "player_%s_%s" % [str(player_number), sufixo]
	if InputMap.has_action(b) and Input.is_action_pressed(b):
		return true
	return false

func _tentar_pular() -> void:
	if is_on_floor():
		velocity.y = jump_force
		_air_jumps = 0
		_play_sfx("jump", global_position)
	elif _air_jumps < max_air_jumps:
		velocity.y = jump_force
		_air_jumps += 1
		_play_sfx("jump", global_position)

func _iniciar_dash(input_dir: Vector2) -> void:
	_dash_dir = _camera_relative(input_dir).normalized()
	if _dash_dir.length() < 0.1:
		_dash_dir = direcao_facing
	_dash_timer = dash_duration
	_dash_cd = 0.8
	_tocar_anim("dodge", true)

func _iniciar_dodge(input_dir: Vector2) -> void:
	if _dodge_cd > 0.0:
		return
	var dir := _camera_relative(input_dir)
	if dir.length() < 0.1:
		dir = -direcao_facing
	_dash_dir = dir.normalized()
	_dodge_timer = dodge_duration
	_dodge_invuln_timer = dodge_invuln
	_dodge_cd = 1.2
	_tocar_anim("dodge", true)
	_play_sfx("dodge", global_position)

func _atualizar_cooldowns(delta: float) -> void:
	for k in cooldowns.keys():
		cooldowns[k] = max(0.0, float(cooldowns[k]) - delta)

func pode_atacar(tipo: String) -> bool:
	return vivo and em_stun <= 0.0 and not atacando and _dodge_timer <= 0.0 and cooldowns.get(tipo, 0.0) <= 0.0

func iniciar_cooldown(tipo: String, dur: float) -> void:
	cooldowns[tipo] = dur

func executar_ataque(tipo: String) -> void:
	if not pode_atacar(tipo):
		return
	var especial := tipo == "especial"
	var dano := dano_base * 2 if especial else dano_base
	atacando = true
	_seq_ataque += 1
	var profile := _get_attack_profile(tipo)
	var anim_key := _get_attack_anim_key(tipo)
	_tocar_anim(anim_key, true)
	iniciar_cooldown(tipo, cooldown_especial if especial else cooldown_ataque)
	_resolver_golpe(tipo, especial, dano, _seq_ataque, profile)

func _get_attack_profile(tipo: String) -> Dictionary:
	var p: Dictionary = ATTACK_PROFILES.get(tipo, ATTACK_PROFILES["ataque"]).duplicate()
	if _is_ranged_attack(tipo):
		var cfg := _get_ranged_cfg()
		var prof_key := "special_profile" if tipo == "especial" else "attack_profile"
		if cfg.has(prof_key) and typeof(cfg[prof_key]) == TYPE_DICTIONARY:
			p = (cfg[prof_key] as Dictionary).duplicate()
	var anim_name := _get_attack_anim_key(tipo)
	if renderer:
		var ap = renderer.get("_anim_player") if renderer.get("_anim_player") != null else null
		if ap == null and renderer.has_method("get_anim_player"):
			ap = renderer.get_anim_player()
		if ap and ap is AnimationPlayer:
			var resolved: String = anim_name
			if renderer.has_method("resolve_anim_name"):
				resolved = renderer.resolve_anim_name(anim_name)
			if ap.has_animation(resolved):
				var anim_len: float = float(ap.get_animation(resolved).length)
				var total := float(p.startup) + float(p.active) + float(p.recovery)
				if anim_len > 0.1 and total > 0.0:
					var scale := clampf(anim_len / total, 0.7, 1.6)
					p.startup = float(p.startup) * scale
					p.active = float(p.active) * scale
					p.recovery = float(p.recovery) * scale
	return p

func _resolver_golpe(tipo: String, especial: bool, dano: int, seq: int, profile: Dictionary) -> void:
	var startup := float(profile.get("startup", 0.18))
	var active := float(profile.get("active", 0.12))
	var recovery := float(profile.get("recovery", 0.2))
	var ranged := _is_ranged_attack(tipo)
	if ranged:
		_ranged_release_pending_seq = seq
	await get_tree().create_timer(startup).timeout
	if not vivo or seq != _seq_ataque:
		if ranged and _ranged_release_pending_seq == seq:
			_ranged_release_pending_seq = -1
		return
	if ranged:
		# Fallback: se a Call Method Track não disparou, dispara aqui
		if _ranged_release_pending_seq == seq:
			_ranged_release_pending_seq = -1
			_disparar_projetil(especial)
	else:
		_spawn_slash(especial)
		if personagem == "guerreiro":
			_play_sfx("warrior_special_attack" if especial else "warrior_attack")
		_hitbox_dano = dano
		_hitbox_especial = especial
		_hitbox_seq = seq
		_hit_targets.clear()
		_ativar_hitbox(especial)
		# shapecast imediato para robustez
		var hits := _detectar_hits(especial)
		for alvo in hits:
			_aplicar_hit_alvo(alvo, dano, especial)
	await get_tree().create_timer(active).timeout
	if seq == _seq_ataque:
		_desativar_hitbox()
	await get_tree().create_timer(recovery).timeout
	if seq == _seq_ataque:
		atacando = false

func _disparar_projetil(especial: bool) -> void:
	var kind := _get_projectile_kind()
	var scene_path: String = PROJECTILE_SCENES.get(kind, PROJECTILE_SCENES["magic"])
	var ps = load(scene_path)
	if not (ps is PackedScene):
		return
	var proj = ps.instantiate()
	var facing_dir := direcao_facing
	# SFX disparo
	if personagem == "mago":
		_play_sfx("mage_special" if especial else "mage_attack")
	elif personagem == "arqueiro":
		_play_sfx("arrow_special" if especial else "arrow_attack")
	facing_dir.y = 0
	if facing_dir.length() < 0.01:
		facing_dir = Vector3.FORWARD
	facing_dir = facing_dir.normalized()
	var cfg := _get_ranged_cfg()
	var speed := float(cfg.get("special_speed" if especial else "projectile_speed", projectile_speed))
	var max_dist := _get_attack_range_for("especial" if especial else "ataque")
	var dmg := int(round(float(dano_base) * (1.8 if especial else 1.0)))
	var kb := 1.25 if especial else 0.9
	var spawn_pos := global_position + Vector3(0, projectile_spawn_offset.y, 0) + facing_dir * projectile_spawn_offset.z
	var right := Vector3(-facing_dir.z, 0, facing_dir.x)
	spawn_pos += right * projectile_spawn_offset.x
	if _projectile_spawn and is_instance_valid(_projectile_spawn):
		# usa o marker, mas mantém orientação relativa ao facing atual
		spawn_pos = _projectile_spawn.global_position

	var fire_dir := facing_dir
	var cam := get_viewport().get_camera_3d()
	if cam and cam.has_method("get_aim_point"):
		var exclude: Array = [self]
		if _hurtbox: exclude.append(_hurtbox)
		if _hitbox: exclude.append(_hitbox)
		var aim_point: Vector3 = cam.get_aim_point(max_dist + 20.0, exclude)
		var to_aim := aim_point - spawn_pos
		if to_aim.length() > 0.05:
			fire_dir = to_aim.normalized()

	var parent := get_tree().current_scene if get_tree().current_scene else get_parent()
	parent.add_child(proj)
	proj.global_position = spawn_pos
	if proj.has_method("setup"):
		proj.setup(fire_dir, dmg, max_dist, self, especial)
	if "speed" in proj:
		proj.speed = speed
	if "knockback_force" in proj:
		proj.knockback_force = kb
	_spawn_muzzle_fx(kind, spawn_pos, fire_dir, especial)
	if _is_online_match() and is_multiplayer_authority():
		rpc("rpc_spawn_projectile_visual", kind, spawn_pos, fire_dir, speed, max_dist, especial)

@rpc("any_peer", "reliable")
func rpc_spawn_projectile_visual(kind: String, spawn_pos: Vector3, fire_dir: Vector3, speed_v: float, max_dist: float, especial: bool) -> void:
	var scene_path: String = PROJECTILE_SCENES.get(kind, PROJECTILE_SCENES.get("magic", ""))
	var ps = load(scene_path)
	if not (ps is PackedScene):
		return
	var proj = ps.instantiate()
	proj.visual_only = true
	var parent := get_tree().current_scene if get_tree().current_scene else get_parent()
	parent.add_child(proj)
	proj.global_position = spawn_pos
	if proj.has_method("setup"):
		proj.setup(fire_dir, 0, max_dist, self, especial)
	if "speed" in proj:
		proj.speed = speed_v
	if "knockback_force" in proj:
		proj.knockback_force = 0.0
	_spawn_muzzle_fx(kind, spawn_pos, fire_dir, especial)

func _ativar_hitbox(especial: bool) -> void:
	if not _hitbox or not _hitbox_shape:
		return
	var box: BoxShape3D = _hitbox_shape.shape
	box.size = Vector3(1.4, 1.4, 1.6) if especial else Vector3(1.1, 1.2, 1.3)
	_hitbox_shape.position = Vector3(0, 1.0, -(1.0 if especial else 0.85))
	if _hitbox_debug and _hitbox_debug.mesh is BoxMesh:
		_hitbox_debug.mesh.size = box.size
		_hitbox_debug.position = _hitbox_shape.position
		_hitbox_debug.visible = debug_hitbox and OS.is_debug_build()
	_hitbox.monitoring = true
	_hitbox_active = true
	# pega overlaps já existentes
	for area in _hitbox.get_overlapping_areas():
		_on_hitbox_area_entered(area)

func _desativar_hitbox() -> void:
	if _hitbox:
		_hitbox.monitoring = false
	_hitbox_active = false
	if _hitbox_debug:
		_hitbox_debug.visible = false

func _on_hitbox_area_entered(area: Area3D) -> void:
	if not _hitbox_active or not vivo:
		return
	var alvo = area.get_parent()
	if not alvo or alvo == self or not alvo.is_in_group("fighters_3d"):
		return
	if not alvo.get("vivo"):
		return
	# Garante que o alvo está na frente (mesma lógica direcional para todos)
	var forward := direcao_facing
	forward.y = 0
	if forward.length() < 0.01:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var to_t: Vector3 = alvo.global_position - global_position
	to_t.y = 0
	var dist := to_t.length()
	if dist > 0.001:
		var dir_n := to_t.normalized()
		if forward.dot(dir_n) < 0.5:
			return
	_aplicar_hit_alvo(alvo, _hitbox_dano, _hitbox_especial)

func _aplicar_hit_alvo(alvo, dano: int, especial: bool) -> void:
	if _hit_targets.has(alvo):
		return
	var to_target: Vector3 = alvo.global_position - global_position
	to_target.y = 0
	var dist := to_target.length()
	var tipo := "especial" if especial else "ataque"
	if not _is_ranged_attack(tipo):
		var max_reach := alcance_ataque * (1.35 if especial else 1.2)
		if dist > max_reach:
			return
	_hit_targets.append(alvo)
	var dir := to_target.normalized() if dist > 0.001 else direcao_facing
	var acertou: bool = alvo.tomar_dano(dano, dir, 1.5 if especial else 1.0, especial)
	if acertou and personagem == "guerreiro":
		_play_sfx("warrior_special_hit" if especial else "warrior_hit", alvo.global_position)
	_spawn_numero_dano(dano, alvo.global_position)
	_spawn_impacto(alvo.global_position + Vector3(0, 1.0, 0), especial)

func _detectar_hits(especial: bool) -> Array:
	var resultados: Array = []
	var shape := SphereShape3D.new()
	shape.radius = 0.9 if especial else 0.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	var forward := direcao_facing
	forward.y = 0
	if forward.length() < 0.01:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	var reach := alcance_ataque * (1.2 if especial else 1.0)
	var center := global_position + Vector3(0, 0.9, 0) + forward * (reach * 0.55)
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [self.get_rid()]
	var space := get_world_3d().direct_space_state
	var hits := space.intersect_shape(query, 8)
	_debug_hitbox(center, shape.radius, especial)
	var min_dot := 0.5
	for h in hits:
		var col = h.get("collider")
		if col and col != self and col.is_in_group("fighters_3d") and col.get("vivo"):
			var to_t: Vector3 = col.global_position - global_position
			to_t.y = 0
			var dist := to_t.length()
			if dist > reach + 0.2:
				continue
			var dir_n := to_t.normalized() if dist > 0.001 else forward
			if forward.dot(dir_n) < min_dot:
				continue
			if not resultados.has(col):
				resultados.append(col)
	# fallback por distância/ângulo (robusto para MVP)
	if resultados.is_empty():
		for n in get_tree().get_nodes_in_group("fighters_3d"):
			if n == self or not n.get("vivo"):
				continue
			var to_t: Vector3 = n.global_position - global_position
			to_t.y = 0
			var dist := to_t.length()
			if dist > reach:
				continue
			var dir_n := to_t.normalized() if dist > 0.001 else forward
			if forward.dot(dir_n) >= min_dot:
				resultados.append(n)
	return resultados

func _debug_hitbox(center: Vector3, radius: float, especial: bool) -> void:
	if not debug_hitbox or not OS.is_debug_build():
		return
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.3, 0.2, 0.25) if especial else Color(0.3, 0.8, 1.0, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	get_tree().current_scene.add_child(mi)
	mi.global_position = center
	var tw := mi.create_tween()
	tw.tween_interval(0.12)
	tw.tween_callback(mi.queue_free)

func _encontrar_alvo_proximo():
	var best = null
	var best_dist := 9999.0
	for n in get_tree().get_nodes_in_group("fighters_3d"):
		if n == self or not n.get("vivo"):
			continue
		var d: float = global_position.distance_to(n.global_position)
		if d < best_dist:
			best_dist = d
			best = n
	return best

func tomar_dano(dano: int, knockback_dir: Vector3 = Vector3.FORWARD, forca: float = 1.0, especial: bool = false) -> bool:
	if not vivo or em_stun > 0.0 or _dodge_invuln_timer > 0.0:
		return false
	if _is_online_match() and not multiplayer.is_server():
		# Cliente pede ao servidor para validar/aplicar (servidor autoritativo)
		rpc_id(1, "rpc_request_dano", dano, knockback_dir, forca, especial, Time.get_ticks_msec() / 1000.0)
		return true # otimista para feedback local de quem bateu
	return _aplicar_dano_autoritativo(dano, knockback_dir, forca, especial)

@rpc("any_peer", "reliable")
func rpc_request_dano(dano: int, knockback_dir: Vector3, forca: float, especial: bool, t_atacante: float) -> void:
	if not multiplayer.is_server():
		return
	# Lag compensation simples: se o atacante tinha visão atrasada, aceita janela de tolerância
	# (rewind completo de hurtbox pode ser adicionado depois; aqui validamos plausibilidade)
	var now := Time.get_ticks_msec() / 1000.0
	var dt: float = clamp(now - t_atacante, 0.0, 0.3)
	# Tolerância de distância baseada em latência (evita vantagem do host por processar local)
	var tol := 1.5 + dt * 6.0
	var sender := multiplayer.get_remote_sender_id()
	var atacante: Node3D = null
	for f in get_tree().get_nodes_in_group("fighters_3d"):
		if f is Node3D and f.get_multiplayer_authority() == sender:
			atacante = f as Node3D
			break
	if atacante and is_instance_valid(atacante):
		var dist: float = atacante.global_position.distance_to(global_position)
		var max_reach := 16.0
		if "projectile_max_distance" in atacante:
			max_reach = max(max_reach, float(atacante.get("projectile_max_distance")) + 4.0)
		if dist > max_reach + tol:
			return # rejeita hit implausível
	_aplicar_dano_autoritativo(dano, knockback_dir, forca, especial)
	rpc("rpc_sync_dano", dano_atual, vivo, em_stun)

@rpc("any_peer", "call_local", "reliable")
func rpc_sync_dano(novo_dano: float, novo_vivo: bool, novo_stun: float) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if _is_online_match() and sender != 0 and sender != 1:
		return
	dano_atual = novo_dano
	vivo = novo_vivo
	em_stun = novo_stun
	dano_alterado.emit(dano_atual, dano_max)

@rpc("any_peer", "unreliable_ordered")
func rpc_net_state(pos: Vector3, rot: Vector3, vel: Vector3, dano: float, is_vivo: bool, stun: float, atk: bool, facing: Vector3, anim_name: String = "") -> void:
	if not _is_online_match():
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender != get_multiplayer_authority():
		return
	if is_multiplayer_authority():
		return
	global_position = pos
	rotation = rot
	velocity = vel
	if dano != dano_atual or is_vivo != vivo or stun != em_stun:
		dano_atual = dano
		vivo = is_vivo
		em_stun = stun
		dano_alterado.emit(dano_atual, dano_max)
	atacando = atk
	if facing.length() > 0.01:
		direcao_facing = facing
	if anim_name != "" and renderer:
		var cur := ""
		if renderer.has_method("get_current_animation"):
			cur = str(renderer.get_current_animation())
		if cur != anim_name:
			if renderer.has_method("play_anim"):
				renderer.play_anim(anim_name, true)

func _aplicar_dano_autoritativo(dano: int, knockback_dir: Vector3, forca: float, especial: bool) -> bool:
	if not vivo or em_stun > 0.0 or _dodge_invuln_timer > 0.0:
		return false
	# Bloqueio (guerreiro com escudo/RMB)
	if bloqueando and personagem == "guerreiro":
		knockback_dir.y = 0
		var dir_atk := knockback_dir
		if dir_atk.length() < 0.01:
			dir_atk = -direcao_facing
		dir_atk = dir_atk.normalized()
		var facing := direcao_facing
		facing.y = 0
		if facing.length() < 0.01:
			facing = Vector3.FORWARD
		facing = facing.normalized()
		# bloqueia se o ataque vem pela frente
		if facing.dot(-dir_atk) > 0.3:
			_play_sfx("shield_block", global_position)
			if not especial:
				_spawn_numero_bloqueio(global_position)
				return false
			else:
				dano = max(1, int(round(float(dano) * 0.7)))
				forca *= 0.35
	atacando = false
	_seq_ataque += 1
	_desativar_hitbox()
	dano_atual = clamp(dano_atual + dano, 0.0, dano_max)
	dano_alterado.emit(dano_atual, dano_max)
	var kb_mult := 1.0 + dano_atual / 100.0
	var kb := knockback_base * forca * kb_mult
	em_stun = 0.25
	knockback_dir.y = 0
	if knockback_dir.length() < 0.01:
		knockback_dir = -direcao_facing
	knockback_dir = knockback_dir.normalized()
	velocity.x = knockback_dir.x * kb
	velocity.z = knockback_dir.z * kb
	velocity.y = max(velocity.y, kb * 0.25)
	_tocar_anim("hit", true)
	_play_sfx("hit_generic", global_position, -2.0)
	var cam = get_tree().get_first_node_in_group("camera_3d")
	if cam and cam.has_method("add_trauma"):
		cam.add_trauma(0.25 if forca >= 1.5 else 0.15)
	# HP tradicional: morre ao chegar em 0 HP (dano_atual >= dano_max)
	if dano_atual >= dano_max and vivo:
		vivo = false
		velocity = Vector3.ZERO
		if _is_online_match() and multiplayer.is_server():
			rpc("rpc_sync_dano", dano_atual, vivo, em_stun)
		var vencedor := 2 if player_number == 1 else 1
		round_vitoria.emit(vencedor)
		return true
	if _is_online_match() and multiplayer.is_server():
		rpc("rpc_sync_dano", dano_atual, vivo, em_stun)
	return true

func curar(quantidade: int) -> void:
	if not vivo or not pode_atacar("cura"):
		return
	dano_atual = max(0.0, dano_atual - quantidade)
	dano_alterado.emit(dano_atual, dano_max)
	iniciar_cooldown("cura", cooldown_cura)
	if personagem in ["guerreiro", "arqueiro"]:
		_tocar_anim("Use_Item", true)
		_play_sfx("potion_drink", global_position)
		_spawn_potion_drink()
	else:
		_tocar_anim("heal", true)
		_play_sfx("mage_heal", global_position)
	_spawn_numero_cura(quantidade)

func _toggle_lock() -> void:
	if is_instance_valid(_lock_target):
		_lock_target = null
	else:
		_lock_target = _encontrar_alvo_proximo()

func _atualizar_lock_target() -> void:
	if is_instance_valid(_lock_target) and (not _lock_target.is_inside_tree() or not _lock_target.vivo):
		_lock_target = null

func _atualizar_animacao_movimento(delta: float) -> void:
	if not renderer or not vivo:
		_step_timer = 0.0
		return
	if atacando:
		_step_timer = 0.0
		return
	if bloqueando:
		_step_timer = 0.0
		_tocar_anim("block")
		return
	var cur: String = str(renderer.get_current_animation())
	var is_block_anim := cur == "Block" or cur == "Blocking" or cur == "block" or cur.contains("Block")
	var blocking := ["attack","special","heal","hit","dodge","victory","defeat","1H_Melee_Attack_Chop","Spellcast_Shoot","Spellcast_Raise","Spellcast_Long","1H_Ranged_Shoot","2H_Ranged_Shoot","2H_Ranged_Shoot_Rapid","2H_Ranged_Aimed_Shoot","Hit_A","Dodge_Right","Death_A","Cheer","Use_Item"]
	if not is_block_anim and (cur in blocking or cur.contains("Attack") or cur.contains("Shoot") or cur.contains("Spellcast") or cur.contains("Hit") or cur.contains("Dodge") or cur.contains("Use_Item")):
		_step_timer = 0.0
		return
	if is_block_anim and not bloqueando:
		# sai do block para idle/run abaixo
		pass
	if not is_on_floor():
		_step_timer = 0.0
		_tocar_anim("fall" if velocity.y < -0.5 else "jump")
		return
	var horiz := Vector2(velocity.x, velocity.z).length()
	if horiz > 0.3:
		var correndo := horiz > velocidade * 0.75
		_tocar_anim("run")
		_step_timer -= delta
		if _step_timer <= 0.0:
			_play_sfx("run_grass" if correndo else "walk_grass", global_position, -6.0)
			_step_timer = 0.32 if correndo else 0.5
	else:
		_step_timer = 0.0
		_tocar_anim("idle")

func _tocar_anim(nome: String, force: bool = false) -> void:
	if renderer:
		renderer.play_anim(nome, force)

func _on_anim_finished(anim_name: String) -> void:
	var recovery_anims := [
		"1H_Melee_Attack_Chop","Spellcast_Shoot","Spellcast_Raise","Spellcast_Long",
		"1H_Ranged_Shoot","2H_Ranged_Shoot","2H_Ranged_Shoot_Rapid","2H_Ranged_Aimed_Shoot",
		"Hit_A","Dodge_Right","Dodge_Left","Dodge_Forward","Dodge_Backward","Use_Item"
	]
	if anim_name in recovery_anims or anim_name.contains("Attack") or anim_name.contains("Shoot") or anim_name.contains("Spellcast") or anim_name.contains("Hit") or anim_name.contains("Dodge") or anim_name.contains("Use_Item"):
		# atacando é controlado pelo perfil de recovery no _resolver_golpe
		if vivo:
			_tocar_anim("idle")
		ataque_realizado.emit()

func _spawn_numero_dano(valor: int, pos: Vector3) -> void:
	var lbl := Label3D.new()
	lbl.text = str(valor)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(1,0.9,0.3)
	lbl.font_size = 48
	lbl.position = pos + Vector3(0, 2.2, 0)
	get_tree().current_scene.add_child(lbl)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y + 0.8, 0.6)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.6)
	tw.tween_callback(lbl.queue_free)

func _spawn_numero_cura(valor: int) -> void:
	var lbl := Label3D.new()
	lbl.text = "+%d" % valor
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(0.4,1,0.5)
	lbl.font_size = 42
	lbl.position = global_position + Vector3(0, 2.2, 0)
	get_tree().current_scene.add_child(lbl)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y + 0.8, 0.6)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.6)
	tw.tween_callback(lbl.queue_free)

func _spawn_numero_bloqueio(pos: Vector3) -> void:
	var lbl := Label3D.new()
	lbl.text = "BLOCK"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(0.7, 0.85, 1.0)
	lbl.font_size = 40
	lbl.position = pos + Vector3(0, 2.2, 0)
	get_tree().current_scene.add_child(lbl)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y + 0.6, 0.45)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.45)
	tw.tween_callback(lbl.queue_free)

func _spawn_slash(especial: bool) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.8 if especial else 1.2, 0.05, 0.4)
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.85, 1.0, 0.7) if not especial else Color(1.0, 0.7, 0.3, 0.8)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 3.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	get_tree().current_scene.add_child(mi)
	var forward := direcao_facing
	forward.y = 0
	if forward.length() < 0.01:
		forward = Vector3.FORWARD
	forward = forward.normalized()
	mi.global_position = global_position + Vector3(0, 1.0, 0) + forward * 1.0
	mi.look_at(mi.global_position + forward, Vector3.UP)
	mi.rotate_y(PI * 0.5)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(1.4, 1.0, 1.4), 0.12)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(mi.queue_free)

func _spawn_muzzle_fx(kind: String, pos: Vector3, dir: Vector3, especial: bool) -> void:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.18 if especial else 0.13
	mesh.height = mesh.radius * 2.0
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	var col := Color(0.45, 0.6, 1.0) if kind == "magic" else Color(1.0, 0.9, 0.6)
	mat.albedo_color = Color(col.r, col.g, col.b, 0.8)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 4.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	get_tree().current_scene.add_child(mi)
	mi.global_position = pos + dir * 0.15
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * (2.0 if especial else 1.6), 0.12)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(mi.queue_free)

func _spawn_impacto(pos: Vector3, especial: bool) -> void:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.35 if especial else 0.22
	mesh.height = mesh.radius * 2.0
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.9, 0.4, 0.9) if especial else Color(1.0, 0.7, 0.5, 0.85)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	get_tree().current_scene.add_child(mi)
	mi.global_position = pos
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * (2.2 if especial else 1.8), 0.15)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.15)
	tw.tween_callback(mi.queue_free)

func _atualizar_ia(delta: float) -> void:
	_ai_attack = false
	_ai_special = false
	_ai_jump = false
	_ai_timer -= delta
	var alvo: Node3D = _encontrar_alvo_proximo()
	if not alvo:
		_ai_move = Vector2.ZERO
		return
	var to_target: Vector3 = alvo.global_position - global_position
	to_target.y = 0
	var dist: float = to_target.length()
	var dir_xz: Vector3 = to_target.normalized() if dist > 0.001 else Vector3.FORWARD
	var cam := get_viewport().get_camera_3d()
	var move_world := Vector3.ZERO
	var alvo_atacando: bool = bool(alvo.get("atacando"))
	var alvo_stun: float = float(alvo.get("em_stun")) if alvo.get("em_stun") != null else 0.0
	var strafe_dir := Vector3(-dir_xz.z, 0, dir_xz.x)
	var strafe_sign := 1.0 if fmod(Time.get_ticks_msec() / 700.0, 2.0) < 1.0 else -1.0
	var ranged := _is_ranged()

	if ranged:
		var pref_dist: float = _get_attack_range_for("ataque") * 0.65
		var keep_away: float = 3.5
		var pos2 := Vector2(global_position.x, global_position.z)
		var ring_limit := 22.0
		var am = get_tree().get_first_node_in_group("arena_manager")
		if am and am.get("ring_out_radius") != null:
			ring_limit = float(am.get("ring_out_radius"))
		var near_edge := pos2.length() > (ring_limit - 3.5)
		var recuo := -dir_xz
		var recuaria_para_fora := (pos2 + Vector2(recuo.x, recuo.z) * 2.0).length() > (ring_limit - 1.5)
		if dist > pref_dist + 1.0:
			move_world = dir_xz * 0.8 + strafe_dir * 0.35 * strafe_sign
		elif dist < keep_away:
			if near_edge or recuaria_para_fora:
				# não foge infinito para fora da arena
				move_world = strafe_dir * 0.8 * strafe_sign
				if dist < 2.0:
					move_world += dir_xz * 0.35
			else:
				move_world = -dir_xz * 0.9 + strafe_dir * 0.45 * strafe_sign
		else:
			move_world = strafe_dir * 0.55 * strafe_sign
			if alvo_atacando and not near_edge:
				move_world += -dir_xz * 0.25
	else:
		if dist > 3.0:
			move_world = dir_xz + strafe_dir * 0.25 * strafe_sign
		elif dist < 1.4:
			move_world = -dir_xz * 0.8 + strafe_dir * 0.35 * strafe_sign
		else:
			if alvo_atacando and dist < 2.2:
				move_world = -dir_xz * 0.6 + strafe_dir * 0.5 * strafe_sign
			else:
				move_world = strafe_dir * 0.4 * strafe_sign

	if cam:
		var f = -cam.global_transform.basis.z; f.y=0; f=f.normalized()
		var r = cam.global_transform.basis.x; r.y=0; r=r.normalized()
		_ai_move = Vector2(move_world.dot(r), move_world.dot(f))
		if _ai_move.length() > 1.0: _ai_move = _ai_move.normalized()
	else:
		_ai_move = Vector2(move_world.x, move_world.z)

	var pode_decidir := _ai_timer <= 0.0
	if pode_decidir:
		_ai_timer = randf_range(0.18, 0.35)

	var facing_dot := direcao_facing.dot(dir_xz)
	if ranged:
		var atk_range := _get_attack_range_for("ataque")
		var sp_range := _get_attack_range_for("especial")
		if dist <= atk_range and facing_dot > 0.35:
			# Opção B: tenta atacar de forma consistente quando em alcance
			if dist <= sp_range and alvo_stun > 0.0 and pode_atacar("especial") and (pode_decidir or randf() < 0.15):
				_ai_special = true
			elif dist <= sp_range and pode_atacar("especial") and pode_decidir and randf() < 0.2:
				_ai_special = true
			elif pode_atacar("ataque"):
				_ai_attack = true
	else:
		if dist < 2.8 and facing_dot > 0.25:
			if alvo_stun > 0.0 and pode_atacar("especial") and (pode_decidir or randf() < 0.2):
				_ai_special = true
			elif pode_atacar("especial") and pode_decidir and randf() < 0.25:
				_ai_special = true
			elif pode_atacar("ataque"):
				_ai_attack = true

	# salto defensivo/ofensivo simples
	if is_on_floor() and dist > 4.5 and randf() < 0.08:
		_ai_jump = true
	elif not is_on_floor() and global_position.y < alvo.global_position.y and _air_jumps < max_air_jumps and randf() < 0.2:
		_ai_jump = true

# --- compat ---
func get_vivo() -> bool: return vivo
func set_vivo(v: bool) -> void:
	vivo = v
	if not vivo: velocity = Vector3.ZERO

@rpc("any_peer", "call_local", "reliable")
func rpc_respawn(pos: Vector3) -> void:
	if _is_online_match() and not is_multiplayer_authority():
		return
	global_position = pos
	velocity = Vector3.ZERO
	dano_atual = 0.0
	vivo = true
	em_stun = 0.0
	atacando = false
	_seq_ataque += 1
	dano_alterado.emit(dano_atual, dano_max)
func get_player_number() -> int: return player_number
func set_player_number(n: int) -> void: player_number = n
func get_personagem() -> String: return personagem
func set_personagem(nome: String) -> void:
	if nome == "": return
	personagem = nome
	_carregar_modelo()
	_aplicar_config_ranged()
	_configurar_trilhas_ranged()
func get_dano_atual() -> float: return dano_atual
func get_dano_max() -> float: return dano_max
func get_stocks() -> int: return stocks
func set_stocks(v: int) -> void: stocks = v
func set_cpu(v: bool) -> void: cpu = v
func set_input_group(_g: String) -> void: pass
func get_sprite(): return null
var sprite = null
func _play_sfx(key: String, at_pos: Variant = null, volume_db: float = 0.0) -> void:
	var path: String = SFX.get(key, "")
	if path == "" or not ResourceLoader.exists(path):
		return
	var stream = load(path)
	if not (stream is AudioStream):
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = volume_db
	p.bus = &"Master"
	get_tree().current_scene.add_child(p)
	if at_pos is Vector3:
		p.global_position = at_pos
	else:
		p.global_position = global_position
	p.finished.connect(p.queue_free)
	p.play()

func _spawn_potion_drink() -> void:
	# Poção simples procedural (garrafa + rolha + líquido)
	var holder := Node3D.new()
	holder.name = "PotionDrink"
	holder.position = Vector3(0.28, 1.0, -0.35)
	add_child(holder)

	# garrafa
	var bottle := MeshInstance3D.new()
	var bmesh := CylinderMesh.new()
	bmesh.top_radius = 0.07
	bmesh.bottom_radius = 0.09
	bmesh.height = 0.22
	bmesh.radial_segments = 8
	bottle.mesh = bmesh
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.85, 0.25, 0.25, 0.9)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.roughness = 0.2
	bmat.emission_enabled = true
	bmat.emission = Color(0.9, 0.2, 0.2)
	bmat.emission_energy_multiplier = 0.6
	bottle.material_override = bmat
	holder.add_child(bottle)

	# gargalo
	var neck := MeshInstance3D.new()
	var nmesh := CylinderMesh.new()
	nmesh.top_radius = 0.035
	nmesh.bottom_radius = 0.05
	nmesh.height = 0.08
	nmesh.radial_segments = 8
	neck.mesh = nmesh
	neck.position = Vector3(0, 0.14, 0)
	var nmat := StandardMaterial3D.new()
	nmat.albedo_color = Color(0.6, 0.45, 0.3, 1.0)
	nmat.roughness = 0.7
	neck.material_override = nmat
	holder.add_child(neck)

	# rolha
	var cork := MeshInstance3D.new()
	var cmesh := CylinderMesh.new()
	cmesh.top_radius = 0.038
	cmesh.bottom_radius = 0.038
	cmesh.height = 0.04
	cmesh.radial_segments = 8
	cork.mesh = cmesh
	cork.position = Vector3(0, 0.19, 0)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.45, 0.30, 0.18, 1.0)
	cmat.roughness = 0.9
	cork.material_override = cmat
	holder.add_child(cork)

	# animação: sobe até "boca" e some
	var tw := create_tween()
	tw.tween_property(holder, "position", Vector3(0.18, 1.35, -0.25), 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "rotation_degrees:x", -35.0, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.35)
	tw.tween_property(holder, "position", Vector3(0.25, 1.05, -0.3), 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(bmat, "albedo_color:a", 0.0, 0.2)
	tw.parallel().tween_property(bmat, "emission_energy_multiplier", 0.0, 0.2)
	tw.tween_callback(holder.queue_free)
