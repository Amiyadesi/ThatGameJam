extends Area2D
class_name DecibelRedLine

## 死亡红线系统 - 从上到下移动的危险区域
## 玩家射击静音气泡会让红线上升
## 玩家碰到钢琴按键会让红线加速下落
## 碰到玩家就游戏结束

signal game_over()
signal red_line_position_changed(y_position: float)

@export var descent_speed: float = 20.0  # 每秒下降速度（像素）
@export var acceleration_on_piano: float = 50.0  # 踩到钢琴键时的加速下降
@export var rise_on_bubble: float = 100.0  # 射击静音气泡时的上升距离

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var visual: ColorRect = $Visual

var current_speed: float = 0.0
var is_game_over: bool = false
var game_area_height: float = 1080.0  # 游戏区域高度
var start_y: float = -100.0  # 起始Y位置（屏幕上方）
var can_move: bool = false  # 是否可以移动（游戏开始后才能移动）

func _ready() -> void:
	# 设置碰撞层和掩码
	collision_layer = 0  # 不在任何层
	collision_mask = 2   # 检测玩家层
	
	# 连接信号
	body_entered.connect(_on_body_entered)
	
	# 设置初始位置
	global_position.y = start_y
	current_speed = descent_speed
	
	# 设置视觉样式
	_setup_visual_style()
	
	DebugHelper.log("[DecibelRedLine] 死亡红线初始化，起始位置: %s" % start_y)

func _process(delta: float) -> void:
	if is_game_over or not can_move:
		return
	
	# 红线持续下降
	global_position.y += current_speed * delta
	
	# 红线的x坐标跟随玩家
	if Global.player and is_instance_valid(Global.player):
		global_position.x = Global.player.global_position.x
	
	# 发出位置变化信号
	red_line_position_changed.emit(global_position.y)
	
	# 检查是否超出游戏区域底部（可选：自动重置或游戏结束）
	if global_position.y > game_area_height + 100:
		DebugHelper.log("[DecibelRedLine] 红线超出游戏区域底部")

func _setup_visual_style() -> void:
	"""设置视觉样式"""
	if not visual:
		visual = ColorRect.new()
		visual.name = "Visual"
		add_child(visual)
	
	# 设置为红色横线
	visual.color = Color.RED
	visual.size = Vector2(2000, 5)  # 宽度足够覆盖屏幕，高度为5像素
	visual.position = Vector2(-1000, -2.5)  # 居中
	
	# 设置碰撞形状
	if collision_shape and collision_shape.shape is RectangleShape2D:
		collision_shape.shape.size = Vector2(2000, 10)
		collision_shape.position = Vector2(0, 0)

func accelerate_descent(additional_speed: float = 0.0) -> void:
	"""加速下降（踩到钢琴键）"""
	var speed_boost = additional_speed if additional_speed > 0.0 else acceleration_on_piano
	current_speed += speed_boost
	
	DebugHelper.log("[DecibelRedLine] 加速下降: +%s, 当前速度: %s" % [speed_boost, current_speed])
	
	# 视觉反馈
	_show_acceleration_effect()
	
	# 一段时间后恢复正常速度
	await get_tree().create_timer(2.0).timeout
	current_speed = descent_speed
	DebugHelper.log("[DecibelRedLine] 恢复正常下降速度: %s" % current_speed)

func rise_up(amount: float = 0.0) -> void:
	"""上升（射击静音气泡）"""
	var rise_distance = amount if amount > 0.0 else rise_on_bubble
	global_position.y -= rise_distance
	
	# 限制不要超出屏幕上方太多
	global_position.y = max(start_y, global_position.y)
	
	DebugHelper.log("[DecibelRedLine] 红线上升: -%s, 当前位置: %s" % [rise_distance, global_position.y])
	
	# 视觉反馈
	_show_rise_effect()

func _show_acceleration_effect() -> void:
	"""显示加速效果"""
	if not visual:
		return
	
	var tween = create_tween()
	tween.tween_property(visual, "color", Color.DARK_RED, 0.1)
	tween.tween_property(visual, "color", Color.RED, 0.3)

func _show_rise_effect() -> void:
	"""显示上升效果"""
	if not visual:
		return
	
	var tween = create_tween()
	tween.tween_property(visual, "color", Color.ORANGE, 0.1)
	tween.tween_property(visual, "color", Color.RED, 0.3)

func _on_body_entered(body: Node2D) -> void:
	"""碰到物体"""
	if is_game_over:
		return
	
	# 检查是否是玩家
	if body == Global.player:
		_trigger_game_over()

func _trigger_game_over() -> void:
	"""触发Game Over"""
	if is_game_over:
		return
	
	is_game_over = true
	current_speed = 0.0  # 停止移动
	
	DebugHelper.log("[DecibelRedLine] Game Over - 红线碰到玩家")
	
	# 视觉效果
	if visual:
		var tween = create_tween()
		tween.tween_property(visual, "modulate", Color(2.0, 0.5, 0.5), 0.3)
		tween.tween_callback(func(): game_over.emit())
	else:
		game_over.emit()

func reset(start_position: float = -100.0) -> void:
	"""重置红线"""
	global_position.y = start_position
	start_y = start_position
	current_speed = descent_speed
	is_game_over = false
	can_move = false  # 重置时停止移动
	
	if visual:
		visual.color = Color.RED
		visual.modulate = Color.WHITE
	
	DebugHelper.log("[DecibelRedLine] 红线重置，位置: %s" % start_position)

func start_moving() -> void:
	"""开始移动红线（游戏开始时调用）"""
	can_move = true
	DebugHelper.log("[DecibelRedLine] 红线开始移动")
