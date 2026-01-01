@tool
extends StaticBody2D

@export var color:Color = Color.BLACK

@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var color_rect: ColorRect = $ColorRect

var is_start = false

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if is_start:
			collision_shape_2d.shape.size = color_rect.size
			collision_shape_2d.position = color_rect.size/2
			color_rect.color = color
		else:
			is_start = true
			collision_shape_2d.shape = RectangleShape2D.new()
