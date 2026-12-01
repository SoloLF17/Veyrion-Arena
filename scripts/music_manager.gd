extends Node

const MENU_MUSIC := "res://assets/audio/music/menu.mp3"
const ARENA_MUSIC := "res://assets/audio/music/arena.mp3"

var _player: AudioStreamPlayer

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = &"Master"
	_player.volume_db = -8.0
	add_child(_player)
	_player.finished.connect(_on_finished)

func play_menu() -> void:
	_play(MENU_MUSIC)

func play_arena() -> void:
	_play(ARENA_MUSIC)

func stop_music() -> void:
	if _player:
		_player.stop()

func _play(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var stream = load(path)
	if not (stream is AudioStream):
		return
	if _player.stream == stream and _player.playing:
		return
	# garantir loop em MP3
	if stream is AudioStreamMP3:
		stream.loop = true
	elif stream is AudioStreamOggVorbis:
		stream.loop = true
	_player.stream = stream
	_player.play()

func _on_finished() -> void:
	if _player and _player.stream:
		_player.play()
