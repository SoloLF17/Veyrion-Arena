extends SubViewportContainer
class_name CharacterPreview3D

## Preview 3D de personagem jogável (KayKit) para menus/HUD.
## Usa CharacterRenderer3D para carregar o GLB e tocar animações.

@export var personagem: String = "guerreiro"
@export var auto_rotate: bool = false
@export var rotate_speed: float = 0.6
@export var camera_distance: float = 3.8
@export var camera_height: float = 1.15
@export var camera_look_y: float = 0.85
@export var model_scale: float = 0.85

const MODELOS := {
	"mago": "res://assets/models/characters/Mage.glb",
	"guerreiro": "res://assets/models/characters/Knight.glb",
	"arqueiro": "res://assets/models/characters/Rogue.glb",
	"barbarian": "res://assets/models/characters/Barbarian.glb",
}

var _viewport: SubViewport
var _pivot: Node3D
var _renderer: Node3D
var _camera: Camera3D
var _last_anim: String = "attack"

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_scene()
	if personagem != "":
		set_character(personagem)

func _build_scene() -> void:
	# Reaproveita SubViewport se já existir como filho (cena)
	_viewport = get_node_or_null("SubViewport") as SubViewport
	if _viewport == null:
		_viewport = SubViewport.new()
		_viewport.name = "SubViewport"
		add_child(_viewport)
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	if not stretch:
		_viewport.size = Vector2i(maxi(64, int(size.x)), maxi(64, int(size.y)))

	var root3d := _viewport.get_node_or_null("Root3D") as Node3D
	if root3d == null:
		root3d = Node3D.new()
		root3d.name = "Root3D"
		_viewport.add_child(root3d)

	_camera = root3d.get_node_or_null("Camera3D") as Camera3D
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "Camera3D"
		root3d.add_child(_camera)
	_camera.position = Vector3(0, camera_height, camera_distance)
	_camera.look_at(Vector3(0, camera_look_y, 0), Vector3.UP)
	_camera.current = true
	_camera.fov = 35.0

	var light := root3d.get_node_or_null("DirectionalLight3D") as DirectionalLight3D
	if light == null:
		light = DirectionalLight3D.new()
		light.name = "DirectionalLight3D"
		root3d.add_child(light)
	light.rotation_degrees = Vector3(-45, -30, 0)
	light.light_energy = 1.4
	light.shadow_enabled = false

	var fill := root3d.get_node_or_null("FillLight") as OmniLight3D
	if fill == null:
		fill = OmniLight3D.new()
		fill.name = "FillLight"
		root3d.add_child(fill)
	fill.position = Vector3(-1.5, 1.5, 2.0)
	fill.light_energy = 0.8
	fill.omni_range = 6.0

	var env_node := root3d.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node == null:
		env_node = WorldEnvironment.new()
		env_node.name = "WorldEnvironment"
		root3d.add_child(env_node)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.95)
	env.ambient_light_energy = 0.7
	env_node.environment = env

	_pivot = root3d.get_node_or_null("Pivot") as Node3D
	if _pivot == null:
		_pivot = Node3D.new()
		_pivot.name = "Pivot"
		root3d.add_child(_pivot)

	_renderer = _pivot.get_node_or_null("CharacterRenderer3D")
	if _renderer == null:
		var script := load("res://scripts/3d/character_renderer_3d.gd")
		if script:
			_renderer = Node3D.new()
			_renderer.name = "CharacterRenderer3D"
			_renderer.set_script(script)
			_pivot.add_child(_renderer)

	resized.connect(_on_resized)

func _on_resized() -> void:
	if _viewport and not stretch:
		_viewport.size = Vector2i(maxi(64, int(size.x)), maxi(64, int(size.y)))

func set_character(p: String) -> void:
	personagem = p
	if not is_node_ready():
		return
	_ensure_renderer()
	var path: String = MODELOS.get(p, MODELOS["guerreiro"])
	if _renderer and _renderer.has_method("set_model"):
		if "character_scale" in _renderer:
			_renderer.character_scale = model_scale
		_renderer.call("set_model", path)
		_connect_renderer_signals()
		play_anim("attack")

func _ensure_renderer() -> void:
	if _renderer and is_instance_valid(_renderer):
		return
	_build_scene()

func play_anim(anim: String) -> void:
	_last_anim = anim
	_connect_renderer_signals()
	if _renderer and _renderer.has_method("play_anim"):
		_renderer.call("play_anim", anim, true)

func _connect_renderer_signals() -> void:
	if not _renderer:
		return
	if _renderer.has_signal("animation_finished") and not _renderer.animation_finished.is_connected(_on_preview_anim_finished):
		_renderer.animation_finished.connect(_on_preview_anim_finished)

func _on_preview_anim_finished(_anim_name: String) -> void:
	# Menus: loop de ataque; vitória: loop comemoração; derrota: mantém queda
	if _last_anim in ["attack", "especial", "victory"]:
		if _renderer and _renderer.has_method("play_anim"):
			_renderer.call("play_anim", _last_anim, true)
	# "defeat" (Death_A) não repete - mantém no final

func _process(delta: float) -> void:
	if auto_rotate and _pivot and is_visible_in_tree():
		_pivot.rotate_y(rotate_speed * delta)
