extends Node3D
class_name StageManager3D

var current_stage
var _stage_root: Node3D

func load_stage(path: String):
	var res = load(path)
	if res == null:
		push_error("StageManager3D: recurso inválido " + path)
		return null
	current_stage = res
	_build_stage()
	return current_stage

func clear_stage() -> void:
	if is_instance_valid(_stage_root):
		_stage_root.queue_free()
	_stage_root = Node3D.new()
	_stage_root.name = "StageRoot"
	add_child(_stage_root)

func _build_stage() -> void:
	clear_stage()
	if not current_stage:
		return
	# floor
	var floor := StaticBody3D.new()
	floor.name = "Floor"
	floor.position = Vector3(0, -current_stage.floor_size.y / 2.0, 0)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = current_stage.floor_size
	col.shape = box
	floor.add_child(col)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = current_stage.floor_size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = current_stage.floor_color
	mi.material_override = mat
	floor.add_child(mi)
	_stage_root.add_child(floor)
	# platforms
	for p in current_stage.platforms:
		_create_platform(p)

func _create_platform(data: Dictionary) -> void:
	var pos: Vector3 = data.get("pos", Vector3.ZERO)
	var size: Vector3 = data.get("size", Vector3(3, 0.4, 3))
	var color: Color = data.get("color", Color(0.2,0.25,0.35,1))
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.material_override = mat
	body.add_child(mi)
	_stage_root.add_child(body)

func get_spawn_point(index: int) -> Vector3:
	if current_stage and index >= 0 and index < current_stage.spawn_points.size():
		return current_stage.spawn_points[index]
	return Vector3(-3 + index * 6, 1.5, 0)

func get_ring_out_y() -> float:
	return current_stage.ring_out_y if current_stage else -8.0

func get_ring_out_radius() -> float:
	return current_stage.ring_out_radius if current_stage else 12.0