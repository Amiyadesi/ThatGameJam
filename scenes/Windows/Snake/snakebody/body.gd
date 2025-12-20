extends Area2D

@onready var sprite_2d: Sprite2D = $Sprite2D


func _on_body_entered(body: Area2D) -> void:
	body.die.emit()
