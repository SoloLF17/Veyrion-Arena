extends Node3D
class_name CharacterRenderer3D

signal animation_finished(anim_name: String)
signal ranged_release(anim_key: String)

@export var character_scale: float = 0.7

const ANIM_MAP := {
	"idle": "Idle",
	"run": "Running_A",
	"walk": "Walking_A",
	"attack": "1H_Melee_Attack_Chop",
	"special": "Spellcast_Shoot",
	"heal": "Spellcast_Raise",
	"victory": "Cheer",
	"defeat": "Death_A",
	"jump": "Jump_Start",
	"fall": "Jump_Idle",
	"land": "Jump_Land",
	"dodge": "Dodge_Right",
	"hit": "Hit_A",
	"block": "Block",
}

var _anim_player: AnimationPlayer
var _model_root: Node3D
var _current_anim: String = ""

func set_model(model_path: String) -> void:
	if _model_root:
		_model_root.queue_free()
		_model_root = null
		_anim_player = null
	if model_path == "":
		return
	var scene = load(model_path)
	if not (scene is PackedScene):
		return
	var root = scene.instantiate()
	root.scale = Vector3.ONE * character_scale
	root.rotation = Vector3.ZERO
	add_child(root)
	_model_root = root
	_anim_player = _find_anim_player(root)
	_setup_equipment(model_path)
	if _anim_player:
		if not _anim_player.animation_finished.is_connected(_on_anim_finished):
			_anim_player.animation_finished.connect(_on_anim_finished)
		if not _anim_player.is_inside_tree():
			_anim_player.autoplay = ""
		play_anim("idle")

func _setup_equipment(model_path: String) -> void:
	if not _model_root:
		return
	var lower := model_path.to_lower()
	# Esconde todos os equipamentos conhecidos e depois habilita o conjunto certo
	var all_equip := [
		"1H_Sword","2H_Sword","1H_Sword_Offhand","2H_Sword_Offhand",
		"Badge_Shield","Rectangle_Shield","Round_Shield","Spike_Shield",
		"1H_Wand","2H_Staff","Spellbook","Spellbook_open",
		"1H_Dagger","2H_Bow","2H_Crossbow","Quiver","Knife","Knife_Offhand",
		"1H_Axe","2H_Axe","1H_Axe_Offhand",
	]
	for n in all_equip:
		_set_node_visible_by_name(n, false)
	if "knight" in lower:
		_set_node_visible_by_name("1H_Sword", true)
		_set_node_visible_by_name("Rectangle_Shield", true)
	elif "mage" in lower:
		_set_node_visible_by_name("1H_Wand", true)
		_set_node_visible_by_name("Spellbook", true)
	elif "rogue" in lower:
		_set_node_visible_by_name("1H_Dagger", true)
		_set_node_visible_by_name("Knife_Offhand", true)
	elif "barbarian" in lower:
		_set_node_visible_by_name("1H_Axe", true)

func _set_node_visible_by_name(node_name: String, visible: bool) -> void:
	var n := _find_node_by_name(_model_root, node_name)
	if n and n is Node3D:
		n.visible = visible

func _find_node_by_name(root: Node, node_name: String) -> Node:
	if root.name == node_name:
		return root
	for c in root.get_children():
		var found := _find_node_by_name(c, node_name)
		if found:
			return found
	return null

func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var found = _find_anim_player(c)
		if found:
			return found
	return null

func play_anim(anim_key: String, force: bool = false) -> void:
	if not _anim_player:
		return
	var target: String = resolve_anim_name(anim_key)
	if _current_anim == target and _anim_player.is_playing() and not force:
		return
	if _anim_player.has_animation(target):
		_anim_player.play(target)
		_current_anim = target
	elif _anim_player.has_animation("Idle"):
		_anim_player.play("Idle")
		_current_anim = "Idle"

func get_current_animation() -> String:
	return _current_anim

func is_playing() -> bool:
	return _anim_player != null and _anim_player.is_playing()

func get_anim_player() -> AnimationPlayer:
	return _anim_player

func notify_ranged_release(anim_key: String = "") -> void:
	ranged_release.emit(anim_key)

func resolve_anim_name(anim_key: String) -> String:
	if not _anim_player:
		return ANIM_MAP.get(anim_key, anim_key)
	if _anim_player.has_animation(anim_key):
		return anim_key
	var mapped: String = ANIM_MAP.get(anim_key, anim_key)
	if _anim_player.has_animation(mapped):
		return mapped
	# Fallbacks comuns KayKit
	var fallbacks := {
		"2H_Ranged_Shoot": ["1H_Ranged_Shoot", "Spellcast_Shoot", "1H_Melee_Attack_Chop"],
		"1H_Ranged_Shoot": ["2H_Ranged_Shoot", "Spellcast_Shoot", "1H_Melee_Attack_Chop"],
		"Spellcast_Long": ["Spellcast_Shoot", "Spellcast_Raise"],
		"Spellcast_Shoot": ["Spellcast_Long", "Spellcast_Raise"],
		"Block": ["Blocking", "1H_Melee_Attack_Chop"],
		"Blocking": ["Block"],
	}
	for fb in fallbacks.get(anim_key, []):
		if _anim_player.has_animation(fb):
			return fb
	return mapped

func add_ranged_release_track(anim_key: String, release_time: float, logical_key: String = "") -> bool:
	if not _anim_player:
		return false
	var target := resolve_anim_name(anim_key)
	if not _anim_player.has_animation(target):
		return false
	var anim: Animation = _anim_player.get_animation(target)
	if anim == null:
		return false
	var lkey := logical_key if logical_key != "" else anim_key
	# Evita duplicar trilha
	for i in range(anim.get_track_count()):
		if anim.track_get_type(i) == Animation.TYPE_METHOD:
			for k in range(anim.track_get_key_count(i)):
				var v = anim.track_get_key_value(i, k)
				if typeof(v) == TYPE_DICTIONARY and str(v.get("method", "")) == "notify_ranged_release":
					return true
	var ap_root = _anim_player.get_node_or_null(_anim_player.root_node)
	var rel_path: NodePath = NodePath(".")
	if ap_root and ap_root != self:
		rel_path = ap_root.get_path_to(self)
	elif ap_root == self:
		rel_path = NodePath(".")
	var track := anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(track, rel_path)
	anim.track_insert_key(track, maxf(0.0, release_time), {
		"method": "notify_ranged_release",
		"args": [lkey],
	})
	return true

func _on_anim_finished(anim_name: String) -> void:
	animation_finished.emit(anim_name)