@tool
extends Node3D
class_name ArenaBuilderTool

## Gera uma arena de combate coesa com personagens KayKit/low-poly.
## No editor: marque "Rebuild Arena" no inspetor para gerar/atualizar.

@export_group("Layout")
@export var arena_size: Vector2 = Vector2(28.0, 28.0)
@export var wall_height: float = 4.8
@export var wall_thickness: float = 1.6
@export var floor_thickness: float = 1.0
@export var tree_count: int = 5

@export_group("Visual")
@export var floor_color: Color = Color(0.28, 0.52, 0.28, 1.0) # grama
@export var wall_color: Color = Color(0.42, 0.40, 0.38, 1.0)  # pedra de castelo
@export var trunk_color: Color = Color(0.45, 0.30, 0.18, 1.0)
@export var leaves_color: Color = Color(0.18, 0.46, 0.22, 1.0)
@export var accent_color: Color = Color(0.32, 0.62, 0.85, 1.0)

@export_group("Options")
@export var include_lighting: bool = true

@export_group("Actions")
@export var rebuild_arena: bool = false : set = _set_rebuild

func _set_rebuild(v: bool) -> void:
	if v:
		rebuild()
	rebuild_arena = false

func rebuild() -> void:
	_clear_generated()
	var geometry := _ensure_node(self, "Geometry", Node3D)
	var walls := _ensure_node(geometry, "Walls", Node3D)
	var obstacles := _ensure_node(geometry, "Obstacles", Node3D)
	var lighting := _ensure_node(self, "Lighting", Node3D)
	var spawns := _ensure_node(self, "SpawnPoints", Node3D)
	_ensure_node(self, "CollisionBounds", Node3D)

	_build_floor(geometry)
	_build_walls(walls)
	_build_trees(obstacles)
	if include_lighting:
		_build_lighting(lighting)
	_build_spawns(spawns)

func _clear_generated() -> void:
	for nname in ["Geometry", "Lighting", "CollisionBounds", "SpawnPoints"]:
		var n := get_node_or_null(nname)
		if n:
			n.free() # no editor/tool, free() é imediato

func _ensure_node(parent: Node, node_name: String, type) -> Node:
	var existing := parent.get_node_or_null(node_name)
	if existing:
		return existing
	var n: Node = type.new()
	n.name = node_name
	parent.add_child(n)
	_set_owner(n)
	return n

func _build_floor(parent: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "Floor"
	body.position = Vector3(0, -floor_thickness / 2.0, 0)
	parent.add_child(body)
	_set_owner(body)

	var shape := BoxShape3D.new()
	shape.size = Vector3(arena_size.x, floor_thickness, arena_size.y)
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.shape = shape
	body.add_child(col)
	_set_owner(col)

	var mesh := BoxMesh.new()
	mesh.size = shape.size
	var mi := MeshInstance3D.new()
	mi.name = "MeshInstance3D"
	mi.mesh = mesh
	mi.material_override = _make_floor_material()
	body.add_child(mi)
	_set_owner(mi)

func _build_walls(parent: Node3D) -> void:
	var hx := arena_size.x / 2.0
	var hz := arena_size.y / 2.0
	var y := wall_height / 2.0
	var t := wall_thickness
	var defs := [
		{"name":"WallNorth","pos":Vector3(0, y, -hz - t/2.0), "size":Vector3(arena_size.x + t*2.0, wall_height, t), "axis":"x", "len":arena_size.x + t*2.0},
		{"name":"WallSouth","pos":Vector3(0, y,  hz + t/2.0), "size":Vector3(arena_size.x + t*2.0, wall_height, t), "axis":"x", "len":arena_size.x + t*2.0},
		{"name":"WallEast", "pos":Vector3( hx + t/2.0, y, 0), "size":Vector3(t, wall_height, arena_size.y + t*2.0), "axis":"z", "len":arena_size.y + t*2.0},
		{"name":"WallWest", "pos":Vector3(-hx - t/2.0, y, 0), "size":Vector3(t, wall_height, arena_size.y + t*2.0), "axis":"z", "len":arena_size.y + t*2.0},
	]
	for d in defs:
		_build_box_static(parent, d["name"], d["pos"], d["size"], _make_wall_material())
		_build_battlements(parent, d["name"] + "_Merlons", d["pos"], d["size"], d["axis"], d["len"])

func _build_battlements(parent: Node3D, node_name: String, wall_pos: Vector3, wall_size: Vector3, axis: String, length: float) -> void:
	var merlon_h := 0.9
	var merlon_w := 0.9
	var merlon_d := wall_size.z if axis == "x" else wall_size.x
	var spacing := 1.8
	var count := int(floor(length / spacing))
	if count < 2:
		return
	var start_offset := - (float(count - 1) * spacing) / 2.0
	var base_y := wall_pos.y + wall_size.y / 2.0 + merlon_h / 2.0
	for i in range(count):
		# alterna merlon/abertura para efeito de ameia
		if i % 2 == 1:
			continue
		var offset := start_offset + float(i) * spacing
		var pos := wall_pos
		pos.y = base_y
		if axis == "x":
			pos.x = wall_pos.x + offset
			pos.z = wall_pos.z
			_build_box_static(parent, "%s_%d" % [node_name, i], pos, Vector3(merlon_w, merlon_h, merlon_d), _make_wall_material())
		else:
			pos.z = wall_pos.z + offset
			pos.x = wall_pos.x
			_build_box_static(parent, "%s_%d" % [node_name, i], pos, Vector3(merlon_d, merlon_h, merlon_w), _make_wall_material())

func _build_trees(parent: Node3D) -> void:
	# posições espalhadas (determinísticas) substituindo pilares
	var positions: Array[Vector3] = [
		Vector3(-6.5, 0, -5.5),
		Vector3( 7.0, 0, -4.0),
		Vector3(-5.0, 0,  6.5),
		Vector3( 6.0, 0,  5.0),
		Vector3( 0.5, 0, -7.5),
		Vector3(-8.0, 0,  1.0),
	]
	var count := clampi(tree_count, 0, positions.size())
	for i in range(count):
		var pos: Vector3 = positions[i]
		var tree_scale := 0.9 + float(i % 3) * 0.12
		_build_tree(parent, "Tree%d" % (i + 1), pos, tree_scale)

func _build_tree(parent: Node3D, node_name: String, pos: Vector3, s: float = 1.0) -> void:
	var tree := StaticBody3D.new()
	tree.name = node_name
	tree.position = pos
	parent.add_child(tree)
	_set_owner(tree)

	var trunk_h := 1.8 * s
	var trunk_r := 0.28 * s
	var canopy_h := 2.6 * s
	var canopy_r := 1.25 * s

	# Colisão simples (tronco)
	var shape := CylinderShape3D.new()
	shape.radius = trunk_r * 1.2
	shape.height = trunk_h + canopy_h * 0.5
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.shape = shape
	col.position = Vector3(0, shape.height / 2.0, 0)
	tree.add_child(col)
	_set_owner(col)

	# Tronco
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = trunk_r * 0.8
	trunk_mesh.bottom_radius = trunk_r
	trunk_mesh.height = trunk_h
	trunk_mesh.radial_segments = 8
	var trunk_mi := MeshInstance3D.new()
	trunk_mi.name = "Trunk"
	trunk_mi.mesh = trunk_mesh
	trunk_mi.position = Vector3(0, trunk_h / 2.0, 0)
	trunk_mi.material_override = _make_trunk_material()
	tree.add_child(trunk_mi)
	_set_owner(trunk_mi)

	# Copa (cone low-poly)
	var leaves_mesh := CylinderMesh.new()
	leaves_mesh.top_radius = 0.0
	leaves_mesh.bottom_radius = canopy_r
	leaves_mesh.height = canopy_h
	leaves_mesh.radial_segments = 8
	var leaves_mi := MeshInstance3D.new()
	leaves_mi.name = "Leaves"
	leaves_mi.mesh = leaves_mesh
	leaves_mi.position = Vector3(0, trunk_h + canopy_h / 2.0 - 0.2, 0)
	leaves_mi.material_override = _make_leaves_material()
	tree.add_child(leaves_mi)
	_set_owner(leaves_mi)

	# Copa extra para volume
	var leaves2_mesh := CylinderMesh.new()
	leaves2_mesh.top_radius = 0.0
	leaves2_mesh.bottom_radius = canopy_r * 0.75
	leaves2_mesh.height = canopy_h * 0.7
	leaves2_mesh.radial_segments = 8
	var leaves2_mi := MeshInstance3D.new()
	leaves2_mi.name = "LeavesTop"
	leaves2_mi.mesh = leaves2_mesh
	leaves2_mi.position = Vector3(0, trunk_h + canopy_h * 0.75, 0)
	leaves2_mi.material_override = _make_leaves_material()
	tree.add_child(leaves2_mi)
	_set_owner(leaves2_mi)

func _build_box_static(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	parent.add_child(body)
	_set_owner(body)

	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.shape = shape
	body.add_child(col)
	_set_owner(col)

	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = "MeshInstance3D"
	mi.mesh = mesh
	mi.material_override = mat
	body.add_child(mi)
	_set_owner(mi)

func _build_lighting(parent: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "DirectionalLight3D"
	sun.shadow_enabled = true
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 1.0
	parent.add_child(sun)
	_set_owner(sun)

	var env_node := WorldEnvironment.new()
	env_node.name = "WorldEnvironment"
	env_node.environment = _make_environment()
	parent.add_child(env_node)
	_set_owner(env_node)

func _build_spawns(parent: Node3D) -> void:
	var points := [
		Vector3(-6, 1.2, 0),
		Vector3( 6, 1.2, 0),
		Vector3( 0, 1.2, -6),
		Vector3( 0, 1.2,  6),
	]
	for i in range(points.size()):
		var m := Marker3D.new()
		m.name = "Spawn%d" % (i + 1)
		m.position = points[i]
		parent.add_child(m)
		_set_owner(m)

# --- Materiais (KayKit-friendly: fosco, limpo, sem PBR pesado) ---

func _make_floor_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = floor_color
	m.roughness = 0.95
	m.metallic = 0.0
	m.specular_mode = StandardMaterial3D.SPECULAR_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	return m

func _make_wall_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = wall_color
	m.roughness = 0.9
	m.metallic = 0.0
	m.specular_mode = StandardMaterial3D.SPECULAR_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	return m

func _make_trunk_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = trunk_color
	m.roughness = 0.95
	m.metallic = 0.0
	m.specular_mode = StandardMaterial3D.SPECULAR_DISABLED
	return m

func _make_leaves_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = leaves_color
	m.roughness = 0.9
	m.metallic = 0.0
	m.specular_mode = StandardMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _make_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.20, 0.38, 0.72)
	sky_mat.sky_horizon_color = Color(0.58, 0.72, 0.88)
	sky_mat.ground_bottom_color = Color(0.10, 0.12, 0.18)
	sky_mat.ground_horizon_color = Color(0.25, 0.30, 0.42)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.ssao_enabled = false
	env.glow_enabled = false
	return env

func _set_owner(n: Node) -> void:
	if Engine.is_editor_hint():
		var root := get_tree().edited_scene_root
		if root:
			n.owner = root
