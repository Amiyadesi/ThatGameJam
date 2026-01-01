extends StaticBody2D

@export var direction:Vector2 = Vector2.DOWN
# Called when the node enters the scene tree for the first time.

func _ready() -> void:
	await get_parent().ready
	var viewport_rect = get_viewport_rect()
	if direction == Vector2.RIGHT:
		global_position.x = viewport_rect.size.x
	elif direction == Vector2.DOWN:
		global_position.y = viewport_rect.size.y * 57.0/60


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
