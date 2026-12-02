extends Camera3D
class_name Camera3DArena

@export var distancia: float = 7.0
@export var altura_alvo: float = 1.4
@export var shoulder_offset: float = 0.8
@export var first_person_height: float = 1.55
@export var sensibilidade_mouse: float = 0.003
@export var pitch_min: float = -1.5
@export var pitch_max: float = 1.2
@export var suavidade_pos: float = 10.0
@export var suavidade_rot: float = 12.0
@export var trauma_decay: float = 2.5
@export var trauma_max: float = 0.35
@export var camera_mode: String = "terceira_pessoa" # "terceira_pessoa" | "primeira_pessoa"

var yaw: float = 0.0
var pitch: float = -0.25
var _trauma: float = 0.0
var _rng := RandomNumberGenerator.new()
var mouse_captured: bool = true

func _ready() -> void:
	_rng.randomize()
	add_to_group("camera_3d")
	add_to_group("camera")
	current = true
	_aplicar_config()
	_capture_mouse(true)

var _fp_hidden_target: Node = null

func _aplicar_config() -> void:
	var cfg = get_node_or_null("/root/ConfigLoader")
	if cfg:
		if "mouse_sensibilidade" in cfg:
			sensibilidade_mouse = float(cfg.mouse_sensibilidade)
		if "camera_distancia" in cfg:
			distancia = float(cfg.camera_distancia)
		if "camera_modo" in cfg:
			camera_mode = str(cfg.camera_modo)
		if "camera_fov" in cfg:
			fov = clampf(float(cfg.camera_fov), 60.0, 110.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and mouse_captured:
		yaw -= event.relative.x * sensibilidade_mouse
		pitch -= event.relative.y * sensibilidade_mouse
		pitch = clampf(pitch, pitch_min, pitch_max)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		_toggle_camera_mode()
		get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		# ArenaManager handles pause; mouse release handled in set_capture
		pass

func _capture_mouse(capture: bool) -> void:
	mouse_captured = capture
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE

func set_mouse_captured(capture: bool) -> void:
	_capture_mouse(capture)

func _toggle_camera_mode() -> void:
	camera_mode = "primeira_pessoa" if camera_mode != "primeira_pessoa" else "terceira_pessoa"
	var cfg = get_node_or_null("/root/ConfigLoader")
	if cfg:
		cfg.camera_modo = camera_mode
		if cfg.has_method("salvar"):
			cfg.salvar()

func _physics_process(delta: float) -> void:
	var cfg = get_node_or_null("/root/ConfigLoader")
	if cfg:
		if "camera_modo" in cfg:
			camera_mode = str(cfg.camera_modo)
		if "camera_fov" in cfg:
			fov = clampf(float(cfg.camera_fov), 60.0, 110.0)
		if "camera_distancia" in cfg:
			distancia = float(cfg.camera_distancia)
		if "mouse_sensibilidade" in cfg:
			sensibilidade_mouse = float(cfg.mouse_sensibilidade)
	var target := _get_target()
	if not target:
		_restaurar_visibilidade_fp()
		return
	_aplicar_visibilidade_fp(target)
	var basis_rot := Basis.from_euler(Vector3(pitch, yaw, 0))
	var desired_pos: Vector3
	var target_basis: Basis

	if camera_mode == "primeira_pessoa":
		desired_pos = target.global_position + Vector3(0, first_person_height, 0)
		target_basis = basis_rot
	else:
		var focus: Vector3 = target.global_position + Vector3(0, altura_alvo, 0) + basis_rot.x * shoulder_offset
		var offset := basis_rot * Vector3(0, 0, distancia)
		desired_pos = focus + offset
		var look_dir := (focus - global_position)
		if look_dir.length() > 0.001:
			target_basis = Transform3D(Basis.IDENTITY, global_position).looking_at(focus, Vector3.UP).basis
		else:
			target_basis = basis

	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - trauma_decay * delta)
		var s := _trauma * _trauma * trauma_max
		desired_pos += Vector3(_rng.randf_range(-s,s), _rng.randf_range(-s,s)*0.5, _rng.randf_range(-s,s))

	global_position = global_position.lerp(desired_pos, 1.0 - exp(-suavidade_pos * delta))
	basis = basis.slerp(target_basis, 1.0 - exp(-suavidade_rot * delta))

func _aplicar_visibilidade_fp(target: Node) -> void:
	if camera_mode == "primeira_pessoa":
		if _fp_hidden_target != target:
			_restaurar_visibilidade_fp()
			_fp_hidden_target = target
		var renderer = target.get("renderer") if target.get("renderer") != null else target.get_node_or_null("CharacterRenderer3D")
		if renderer is Node3D:
			renderer.visible = false
	else:
		_restaurar_visibilidade_fp()

func _restaurar_visibilidade_fp() -> void:
	if _fp_hidden_target and is_instance_valid(_fp_hidden_target):
		var renderer = _fp_hidden_target.get("renderer") if _fp_hidden_target.get("renderer") != null else _fp_hidden_target.get_node_or_null("CharacterRenderer3D")
		if renderer is Node3D:
			renderer.visible = true
	_fp_hidden_target = null

func get_aim_direction() -> Vector3:
	var b := global_transform.basis
	var f := -b.z
	f.y = 0
	if f.length() < 0.001:
		return Vector3.FORWARD
	return f.normalized()

func get_aim_point(max_dist: float = 100.0, exclude: Array = []) -> Vector3:
	var origin := global_position
	var dir := -global_transform.basis.z
	if dir.length() < 0.001:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var to := origin + dir * max_dist
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origin, to)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.collision_mask = 0x7FFFFFFF
	var exclude_rids: Array[RID] = []
	for e in exclude:
		if e is CollisionObject3D:
			exclude_rids.append(e.get_rid())
		elif e is RID:
			exclude_rids.append(e)
	query.exclude = exclude_rids
	var hit := space.intersect_ray(query)
	if hit.has("position"):
		return hit["position"]
	return to

func _get_target() -> Node3D:
	var gs = get_node_or_null("/root/GameSession")
	if gs and bool(gs.get("modo_online")):
		var my_is_host := true
		var nm = get_node_or_null("/root/NetworkManager")
		if nm:
			my_is_host = bool(nm.get("is_host"))
		var want_pn := 1 if my_is_host else 2
		for n in get_tree().get_nodes_in_group("fighters_3d"):
			if n.get("player_number") == want_pn:
				return n
		for n in get_tree().get_nodes_in_group("fighters_3d"):
			if n.get("net_local") == true:
				return n
	# Prioriza P1 (jogador local)
	for n in get_tree().get_nodes_in_group("fighters_3d"):
		if n.get("player_number") == 1 and n.get("cpu") == false:
			return n
	for n in get_tree().get_nodes_in_group("fighters_3d"):
		if n.get("cpu") == false:
			return n
	var all := get_tree().get_nodes_in_group("fighters_3d")
	return all[0] if all.size() > 0 else null

func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)