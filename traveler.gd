extends CharacterBody2D

@export var move_speed: float = 180.0
@export var accel: float = 6.0
@export var gravity: float = 900.0
@export var damping: float = 8.0

func _ready() -> void:
	add_to_group("traveler_group")

func _physics_process(delta: float) -> void:
	var target_vel := Vector2.ZERO
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var mouse_pos := get_global_mouse_position()
		var dir := mouse_pos - global_position
		var dist := dir.length()
		if dist > 1.0:
			dir /= dist
			target_vel = dir * move_speed
		else:
			target_vel = Vector2.ZERO
	else:
		# Gravity when not right-click moving
		target_vel = Vector2(velocity.x, velocity.y + gravity * delta)

	velocity.x = lerp(velocity.x, target_vel.x, accel * delta)
	velocity.y = lerp(velocity.y, target_vel.y, accel * delta)

	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		velocity.x = lerp(velocity.x, 0.0, delta * (damping * 0.2))

	move_and_slide()
