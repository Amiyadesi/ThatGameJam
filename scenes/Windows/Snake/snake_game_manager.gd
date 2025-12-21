extends Node2D

@export var food_scene: PackedScene

const BODY_SEGMENT_SIZE = 50

@onready var snake: Area2D = $"../Game/snake"
@onready var window: Window = get_parent()
@onready var line_manager: Node2D = $"../Game/LineManager"
@onready var game: Node2D = $"../Game"

var food: Node2D
var player_size = Vector2(64, 64)  # 假设玩家大小
var player_inside = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	var has_player = window.has_node("Player")
	
	if has_player and not player_inside:
		player_inside = true
		line_manager.on_player_in_window()
	elif not has_player and player_inside:
		player_inside = false
		line_manager.on_player_out_window()
	
	if has_player:
		game.process_mode = PROCESS_MODE_INHERIT
	else:
		game.process_mode = PROCESS_MODE_DISABLED
		return
	
	var player = window.get_node("Player")
	
	# 检查蛇是否出界
	var window_rect = Rect2(Vector2.ZERO, window.size)
	if not window_rect.has_point(snake.position):
		close_window()
		return
	
	# 检查玩家与蛇碰撞
	var player_rect = Rect2(player.position - player_size / 2, player_size)
	
	# 蛇头
	var head_rect = Rect2(snake.head.position - Vector2(BODY_SEGMENT_SIZE / 2, BODY_SEGMENT_SIZE / 2), Vector2(BODY_SEGMENT_SIZE, BODY_SEGMENT_SIZE))
	if player_rect.intersects(head_rect):
		close_window()
		return
	
	# 蛇身体
	for body in snake.body_parts:
		var body_rect = Rect2(body.position - Vector2(BODY_SEGMENT_SIZE / 2, BODY_SEGMENT_SIZE / 2), Vector2(BODY_SEGMENT_SIZE, BODY_SEGMENT_SIZE))
		if player_rect.intersects(body_rect):
			close_window()
			return
	
	# 检查食物是否还存在
	if not is_instance_valid(food) or not food.is_inside_tree():
		spawn_food()

func spawn_food():
	if food_scene == null:
		return
	
	food = food_scene.instantiate()
	add_child(food)
	

	
	var attempts = 0
	var max_attempts = 100
	var valid_pos = false
	var food_pos: Vector2
	
	while not valid_pos and attempts < max_attempts:
		var x_pos = round(randi_range(0, window.size.x - BODY_SEGMENT_SIZE) / BODY_SEGMENT_SIZE) * BODY_SEGMENT_SIZE
		var y_pos = round(randi_range(0, window.size.y - BODY_SEGMENT_SIZE) / BODY_SEGMENT_SIZE) * BODY_SEGMENT_SIZE
		food_pos = Vector2(x_pos, y_pos)
		
		valid_pos = true
		
		# 检查不与蛇头重叠
		var head_rect = Rect2(snake.head.position - Vector2(BODY_SEGMENT_SIZE / 2, BODY_SEGMENT_SIZE / 2), Vector2(BODY_SEGMENT_SIZE, BODY_SEGMENT_SIZE))
		if head_rect.has_point(food_pos):
			valid_pos = false
		
		# 检查不与蛇身体重叠
		for body in snake.body_parts:
			var body_rect = Rect2(body.position - Vector2(BODY_SEGMENT_SIZE / 2, BODY_SEGMENT_SIZE / 2), Vector2(BODY_SEGMENT_SIZE, BODY_SEGMENT_SIZE))
			if body_rect.has_point(food_pos):
				valid_pos = false
				break
		
		# 检查不与玩家重叠，如果玩家存在
		if window.has_node("Player"):
			var player = window.get_node("Player")
			var player_rect = Rect2(player.position - player_size / 2, player_size)
			if player_rect.has_point(food_pos):
				valid_pos = false
		
		attempts += 1
	
	if valid_pos:
		food.position = food_pos
	else:
		# 如果找不到位置，放在角落
		food.position = Vector2(window.size.x - BODY_SEGMENT_SIZE, window.size.y - BODY_SEGMENT_SIZE)

func close_window():
	window.close_requested.emit()
