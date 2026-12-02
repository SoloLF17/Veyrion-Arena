extends Area3D
class_name Projectile3D

@export var speed: float = 14.0
@export var max_distance: float = 9.0
@export var damage: int = 12
@export var knockback_force: float = 1.0
@export var is_special: bool = false
@export var projectile_kind: String = "magic" # "magic" | "arrow"
@export var gravity_scale: float = 0.0

const SFX := {
	"mage_hit": "res://assets/audio/sfx/mage_hit.mp3",
	"arrow_hit": "res://assets/audio/sfx/arrow_hit.mp3",
	"arrow_special_hit": "res://assets/audio/sfx/mage_special_hit.mp3",
}

var direction: Vector3 = Vector3.FORWARD
var owner_fighter: Node = null
var _traveled: float = 0.0
var _active: bool = true
var _velocity_y: float = 0.0
var visual_only: bool = false

@onready var _visual: Node3D = get_node_or_null("Visual")
@onready var _anim: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var _trail: GPUParticles3D = get_node_or_null("Visual/Trail")

func _ready() -> void:
	add_to_group("projectiles_3d")
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 5 # layer 1 (world) + layer 4 (hurtbox)
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	if _anim and _anim.has_animation("fly"):
		_anim.play("fly")
	_update_orientation()

func setup(dir: Vector3, dmg: int, max_dist: float, owner_node: Node, special: bool = false) -> void:
	direction = dir.normalized()
	if direction.length() < 0.001:
		direction = Vector3.FORWARD
	damage = dmg
	max_distance = max_dist
	owner_fighter = owner_node
	is_special = special
	_update_orientation()

func _physics_process(delta: float) -> void:
	if not _active:
		return
	var move_vec := direction * speed * delta
	if gravity_scale > 0.0:
		_velocity_y -= 9.8 * gravity_scale * delta
		move_vec.y += _velocity_y * delta
		if move_vec.length() > 0.001:
			var look_dir := move_vec.normalized()
			_look_along(look_dir)
	var step := move_vec.length()
	global_position += move_vec
	_traveled += step
	if _traveled >= max_distance:
		_expire()

func _update_orientation() -> void:
	_look_along(direction)

func _look_along(dir: Vector3) -> void:
	var d := dir
	if d.length() < 0.001:
		return
	var up := Vector3.UP
	if abs(d.dot(up)) > 0.98:
		up = Vector3.RIGHT
	look_at(global_position + d, up)

func _on_area_entered(area: Area3D) -> void:
	if not _active:
		return
	var alvo = area.get_parent()
	if alvo == owner_fighter:
		return
	if alvo and alvo.is_in_group("fighters_3d") and alvo.get("vivo"):
		_hit_fighter(alvo)
	elif area.is_in_group("fighters_3d") and area.get("vivo"):
		_hit_fighter(area)

func _on_body_entered(body: Node) -> void:
	if not _active:
		return
	if body == owner_fighter:
		return
	if body.is_in_group("fighters_3d") and body.get("vivo"):
		_hit_fighter(body)
		return
	# parede/chão
	_impact(false)

func _hit_fighter(alvo: Node) -> void:
	if not _active:
		return
	_active = false
	if visual_only:
		_impact(true)
		return
	var dir := direction
	dir.y = 0
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var acertou := true
	if alvo.has_method("tomar_dano"):
		acertou = bool(alvo.tomar_dano(damage, dir, knockback_force, is_special))
	if acertou:
		if projectile_kind == "magic":
			_play_sfx("mage_hit", global_position)
		elif projectile_kind == "arrow":
			_play_sfx("arrow_special_hit" if is_special else "arrow_hit", global_position)
	_spawn_hit_number(alvo)
	_impact(true)

func _spawn_hit_number(alvo: Node) -> void:
	var lbl := Label3D.new()
	lbl.text = str(damage)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(1.0, 0.55, 0.2) if projectile_kind == "arrow" else Color(0.7, 0.6, 1.0)
	lbl.font_size = 44
	var pos: Vector3 = alvo.global_position if alvo is Node3D else global_position
	lbl.position = pos + Vector3(0, 2.2, 0)
	get_tree().current_scene.add_child(lbl)
	var tw := lbl.create_tween()
	tw.tween_property(lbl, "position:y", lbl.position.y + 0.8, 0.55)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.55)
	tw.tween_callback(lbl.queue_free)

func _impact(hit_target: bool) -> void:
	_active = false
	set_deferred("monitoring", false)
	if _trail:
		_trail.emitting = false
	_spawn_impact_vfx(hit_target)
	if _anim and _anim.has_animation("impact"):
		_anim.play("impact")
		await _anim.animation_finished
	queue_free()

func _expire() -> void:
	if not _active:
		return
	_impact(false)

func _spawn_impact_vfx(hit_target: bool) -> void:
	# VFX simples por código (funciona sem assets externos)
	var root := Node3D.new()
	get_tree().current_scene.add_child(root)
	root.global_position = global_position

	# flash
	var flash := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22 if projectile_kind == "arrow" else 0.28
	sm.height = sm.radius * 2.0
	flash.mesh = sm
	var fm := StandardMaterial3D.new()
	var base_col := Color(1.0, 0.85, 0.4) if projectile_kind == "arrow" else Color(0.55, 0.45, 1.0)
	if hit_target:
		base_col = base_col.lightened(0.2)
	fm.albedo_color = Color(base_col.r, base_col.g, base_col.b, 0.9)
	fm.emission_enabled = true
	fm.emission = base_col
	fm.emission_energy_multiplier = 4.0
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash.material_override = fm
	root.add_child(flash)

	# sparks/ring
	for i in range(6 if projectile_kind == "magic" else 4):
		var p := MeshInstance3D.new()
		var pmsh := BoxMesh.new()
		var sz := 0.08 if projectile_kind == "arrow" else 0.1
		pmsh.size = Vector3(sz, sz, sz * (2.2 if projectile_kind == "arrow" else 1.0))
		p.mesh = pmsh
		var pm := fm.duplicate()
		p.material_override = pm
		root.add_child(p)
		var ang := TAU * float(i) / 6.0
		var dir := Vector3(cos(ang), randf_range(0.2, 1.0), sin(ang)).normalized()
		var twp := p.create_tween()
		twp.tween_property(p, "position", dir * randf_range(0.4, 0.8), 0.22)
		twp.parallel().tween_property(pm, "albedo_color:a", 0.0, 0.22)

	var tw := root.create_tween()
	tw.tween_property(flash, "scale", Vector3.ONE * (2.0 if hit_target else 1.5), 0.18)
	tw.parallel().tween_property(fm, "albedo_color:a", 0.0, 0.18)
	tw.tween_callback(root.queue_free)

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
