extends Area2D

const BODY_SEGMENT_SIZE = 50
const BODY = preload("uid://bm3nrvxpds1je")

@onready var timer: Timer = $Timer
@onready var head: Sprite2D = $snakeparts/head
@onready var snakeparts: Node = $snakeparts
var move_direction : Vector2 = Vector2.RIGHT
var body_parts = []
var score:int

func _ready() -> void:
	body_parts.append(head)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	get_direction()
	timer.wait_time = clampf(timer.wait_time,0.1,1)
	

func get_direction() -> void:
	if Input.is_action_just_pressed("up") and move_direction != Vector2.DOWN:
		move_direction = Vector2.UP
	elif Input.is_action_just_pressed("down") and move_direction != Vector2.UP:
		move_direction = Vector2.DOWN
	elif Input.is_action_just_pressed("left") and move_direction != Vector2.RIGHT:
		move_direction = Vector2.LEFT
	elif Input.is_action_just_pressed("right") and move_direction != Vector2.LEFT:
		move_direction = Vector2.RIGHT
	

func die() -> void:
	get_window().close_requested.emit()

func _on_timer_timeout() -> void:
	var new_head_position = position + move_direction * BODY_SEGMENT_SIZE
	move_to_position(new_head_position)

func move_to_position(new_position:Vector2):
	var head_old_position = body_parts[0].position
	
	position = new_position
	body_parts[0].position = new_position + Vector2(0,40)
	
	
	if body_parts.size() > 1:
		var last_element = body_parts.pop_back()
		last_element.position = head_old_position
		body_parts.insert(1, last_element)

func _on_eat_area_area_entered(area: Area2D) -> void:
	$AudioStreamPlayer2D.play()
	area.get_parent().queue_free()
	call_deferred("add_body_part")
	timer.wait_time = timer.wait_time - 0.04

func add_body_part():
	var new_part = BODY.instantiate()
	snakeparts.add_child(new_part)
	new_part.position = body_parts[-1].position - move_direction * BODY_SEGMENT_SIZE
	body_parts.append(new_part)
