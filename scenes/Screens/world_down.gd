extends StaticBody2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var viewport_height = get_viewport_rect().size.y * 29/30
	global_position.y = viewport_height


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
