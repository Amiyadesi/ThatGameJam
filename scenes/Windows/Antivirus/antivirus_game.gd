extends Node2D


@onready var camera_2d: Camera2D = $Camera2D

var is_player_in:bool = false
var win:DefaultWindow

func _ready() -> void:
	win = get_window()

func _process(delta: float) -> void:
	var player = get_window().get_node_or_null("Player")
	
	if is_player_in == false && player != null:
		camera_2d.player = player
		is_player_in = true
	
