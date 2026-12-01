@tool
extends MultiMeshInstance3D
class_name GrassField

## Campo de grama 3D estilo pixel art com vento e interação.
## Use o botão "Popular Grama" no inspetor ou chame popular_grama().

@export_group("Grama")
@export var quantidade_grama: int = 2000
@export var area_tamanho: Vector2 = Vector2(20.0, 20.0)
@export var altura_grama: float = 0.5
@export var largura_grama: float = 0.5
@export var seed_grama: int = 1337
@export var textura_grama: Texture2D : set = _set_textura_grama
@export var auto_popular_no_ready: bool = true

@export_group("Ações")
@export_tool_button("Popular Grama") var _btn_popular = popular_grama

var _material: ShaderMaterial

func _ready() -> void:
	_ensure_setup()
	if auto_popular_no_ready and (multimesh == null or multimesh.instance_count == 0):
		popular_grama()

func _ensure_setup() -> void:
	if multimesh == null:
		multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_ensure_mesh()
	_ensure_material()

func _ensure_mesh() -> void:
	var mesh := _criar_mesh_cruzada(largura_grama, altura_grama)
	multimesh.mesh = mesh

func _ensure_material() -> void:
	var shader: Shader = load("res://shaders/grass_pixel.gdshader")
	if shader == null:
		return
	if _material == null or _material.shader != shader:
		_material = ShaderMaterial.new()
		_material.shader = shader
	var tex := textura_grama
	if tex == null:
		tex = _gerar_textura_placeholder()
	_material.set_shader_parameter("textura_grama", tex)
	if multimesh and multimesh.mesh:
		multimesh.mesh.surface_set_material(0, _material)

func _set_textura_grama(v: Texture2D) -> void:
	textura_grama = v
	_ensure_setup()

func _criar_mesh_cruzada(largura: float, altura: float) -> ArrayMesh:
	# 2 planos cruzados em "X", origem na base (Y=0), V=0 topo, V=1 base
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw := largura * 0.5
	# Plano 1: ao longo X
	_add_quad(st,
		Vector3(-hw, 0.0, 0.0), Vector3(hw, 0.0, 0.0),
		Vector3(hw, altura, 0.0), Vector3(-hw, altura, 0.0),
		Vector3(0, 0, 1))
	# Plano 2: ao longo Z (cruzado 90 graus)
	_add_quad(st,
		Vector3(0.0, 0.0, -hw), Vector3(0.0, 0.0, hw),
		Vector3(0.0, altura, hw), Vector3(0.0, altura, -hw),
		Vector3(1, 0, 0))

	st.index()
	var mesh := st.commit()
	return mesh

func _add_quad(st: SurfaceTool, bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, normal: Vector3) -> void:
	# UVs: V=0 topo, V=1 base
	var uv_bl := Vector2(0.0, 1.0)
	var uv_br := Vector2(1.0, 1.0)
	var uv_tr := Vector2(1.0, 0.0)
	var uv_tl := Vector2(0.0, 0.0)

	# tri 1: bl, br, tr
	st.set_normal(normal); st.set_uv(uv_bl); st.add_vertex(bl)
	st.set_normal(normal); st.set_uv(uv_br); st.add_vertex(br)
	st.set_normal(normal); st.set_uv(uv_tr); st.add_vertex(tr)
	# tri 2: bl, tr, tl
	st.set_normal(normal); st.set_uv(uv_bl); st.add_vertex(bl)
	st.set_normal(normal); st.set_uv(uv_tr); st.add_vertex(tr)
	st.set_normal(normal); st.set_uv(uv_tl); st.add_vertex(tl)

func _gerar_textura_placeholder() -> Texture2D:
	# 16x16 pixel art RGBA8, filtro Nearest, lâminas verdes com fundo transparente
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var greens := [
		Color(0.20, 0.55, 0.20, 1.0),
		Color(0.28, 0.68, 0.28, 1.0),
		Color(0.18, 0.45, 0.18, 1.0),
		Color(0.35, 0.75, 0.30, 1.0),
	]
	# Desenha algumas lâminas simples
	var blades := [Vector2i(2,15), Vector2i(5,15), Vector2i(8,15), Vector2i(11,15), Vector2i(14,15), Vector2i(3,15), Vector2i(9,15)]
	for b: Vector2i in blades:
		var h: int = 8 + int((b.x * 3) % 7)
		var col: Color = greens[b.x % greens.size()]
		for y in range(16 - h, 16):
			var sway := int(round(sin(float(15 - y) * 0.35 + float(b.x)) * 1.0))
			var x := clampi(b.x + sway, 0, 15)
			img.set_pixel(x, y, col)
			if y < 15 - h / 2 and x + 1 < 16:
				img.set_pixel(x + 1, y, col.darkened(0.15))
	var tex := ImageTexture.create_from_image(img)
	return tex

func popular_grama() -> void:
	_ensure_setup()
	var mm := multimesh
	if mm == null:
		return
	mm.instance_count = max(0, quantidade_grama)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_grama

	var half := area_tamanho * 0.5
	var transforms: Array[Transform3D] = []
	var attempts := 0
	var max_attempts := mm.instance_count * 8
	while transforms.size() < mm.instance_count and attempts < max_attempts:
		attempts += 1
		var x := rng.randf_range(-half.x, half.x)
		var z := rng.randf_range(-half.y, half.y)
		var y := _altura_no_ponto(x, z)
		if y > 0.25:
			continue
		var rot := rng.randf_range(0.0, TAU)
		var sc := rng.randf_range(0.85, 1.15)
		var basis := Basis(Vector3.UP, rot).scaled(Vector3(sc, sc, sc))
		transforms.append(Transform3D(basis, Vector3(x, y, z)))
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

func _altura_no_ponto(local_x: float, local_z: float) -> float:
	# Tenta raycast no chão se houver mundo de física; caso contrário plano base y=0
	if not is_inside_tree():
		return 0.0
	var world := get_world_3d()
	if world == null:
		return 0.0
	var space := world.direct_space_state
	if space == null:
		return 0.0
	var from := global_transform * Vector3(local_x, 5.0, local_z)
	var to := global_transform * Vector3(local_x, -5.0, local_z)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return 0.0
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	if normal.y < 0.7:
		return 1.0
	var hit_pos: Vector3 = hit.position
	var local_hit := global_transform.affine_inverse() * hit_pos
	return local_hit.y
