extends Resource
class_name StageData3D

@export var nome: String = "Arena 3D"
@export var floor_size: Vector3 = Vector3(14, 1, 14)
@export var floor_color: Color = Color(0.16, 0.2, 0.28, 1.0)
@export var spawn_points: Array[Vector3] = [Vector3(-3, 1.5, 0), Vector3(3, 1.5, 0)]
@export var ring_out_y: float = -8.0
@export var ring_out_radius: float = 12.0
@export var platforms: Array[Dictionary] = [] # {pos:Vector3, size:Vector3, color:Color}