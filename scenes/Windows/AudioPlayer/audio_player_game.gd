extends Node2D

const GameStream := preload("res://assets/music/snake.mp3")


@onready var audio_stream_player: AudioStreamPlayer = %AudioStreamPlayer

var is_in_game:bool

func _ready() -> void:
	await get_parent().ready
	if audio_stream_player.stream == GameStream:
		is_in_game = true
