extends Area2D

signal cover(type:String)
signal discover(type:String)



@export var type:String

func _ready() -> void:
	if type == "Green":
		modulate = Color.GREEN
	else:
		modulate = Color.RED
	body_entered.connect(on_body_entered)
