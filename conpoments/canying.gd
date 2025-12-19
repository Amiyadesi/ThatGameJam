extends Node2D

func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(self,"modulate:a", 0, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_callback(queue_free)
