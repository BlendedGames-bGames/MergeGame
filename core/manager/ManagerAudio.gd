extends Node

var music_player : AudioStreamPlayer
var sfx_player : AudioStreamPlayer

func _ready():
	music_player = AudioStreamPlayer.new()
	sfx_player = AudioStreamPlayer.new()
	add_child(music_player)
	add_child(sfx_player)

	# Configurar música inicial
	music_player.stream = preload("res://assets/sound/stable-tone-vlog-bgm-495310.ogg")
	music_player.stream.loop = true
	music_player.volume_db = -6
	music_player.play()

func play_music(stream: AudioStream, volume: float = -6):
	music_player.stream = stream
	music_player.stream.loop = true
	music_player.volume_db = volume
	music_player.play()

func stop_music():
	music_player.stop()

func play_sfx(stream: AudioStream, volume: float = -6):
	sfx_player.stream = stream
	sfx_player.volume_db = volume
	sfx_player.play()
