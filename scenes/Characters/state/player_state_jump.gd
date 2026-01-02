extends State
class_name PlayerStateJump

# 可变高度跳跃状态 - 蓄力跳跃：按下开始蓄力，松开时跳跃

var input_handler: InputHandler

# 跳跃参数
@export var min_jump_speed: float = 600.0  # 最小跳跃速度（轻按）
@export var max_jump_speed: float = 1200 # 最大跳跃速度（长按）
@export var jump_hold_time_max: float = 0.06  # 达到最大跳跃高度所需的按键时间
@export var early_release_gravity_multiplier: float = 2.0  # 提前释放按键时的重力倍数

var is_jump_released: bool = false  # 跳跃键是否已释放
var jump_start_time: float = 0.0  # 跳跃开始时间

func enter(_data: Dictionary = {}) -> void:
	# 获取输入处理器
	input_handler = character.get_node("InputHandler") as InputHandler
	if input_handler:
		input_handler.jump_pressed.connect(_on_jump_pressed)
		input_handler.jump_released.connect(_on_jump_released)
		input_handler.movement_input.connect(_on_movement_input)
		input_handler.dash_pressed.connect(_on_dash_pressed)
	
	# 初始化跳跃状态
	is_jump_released = false
	jump_start_time = 0.0
	animation.play("jump")
	# 立即应用初始跳跃速度（最小跳跃力度）
	character.velocity.y = -min_jump_speed
	MusicPlayer.play_sfx_fade_in("Jump")
	DebugHelper.info("[Jump] 开始跳跃，初始速度: %.1f" % min_jump_speed)

func exit() -> void:
	# 断开信号连接
	if input_handler:
		if input_handler.movement_input.is_connected(_on_movement_input):
			input_handler.movement_input.disconnect(_on_movement_input)
		if input_handler.dash_pressed.is_connected(_on_dash_pressed):
			input_handler.dash_pressed.disconnect(_on_dash_pressed)
		if input_handler.jump_pressed.is_connected(_on_jump_pressed):
			input_handler.jump_pressed.disconnect(_on_jump_pressed)
		if input_handler.jump_released.is_connected(_on_jump_released):
			input_handler.jump_released.disconnect(_on_jump_released)

func update(delta: float) -> void:
	_check_fall_transition()
	_update_jump_velocity(delta)

func physics_update(_delta: float) -> void:
	# 物理更新由移动输入处理
	pass

# 更新跳跃速度（根据按键状态）
func _update_jump_velocity(delta: float) -> void:
	if not is_jump_released and input_handler:
		# 按键仍然按住，累积跳跃时间并增加速度
		jump_start_time += delta
		
		# 检查是否达到最大按住时间
		if jump_start_time >= jump_hold_time_max:
			is_jump_released = true
			DebugHelper.warning("[Jump] 达到最大按住时间 (%.2fs)，停止加速" % jump_hold_time_max)
			return
		
		# 根据按住时间动态调整跳跃速度
		var target_speed = _calculate_jump_power(jump_start_time)
		
		# 只在上升阶段且速度小于目标速度时增加速度
		if character.velocity.y < 0 and abs(character.velocity.y) < target_speed:
			character.velocity.y = -target_speed
		
		# 检查是否仍在按住跳跃键
		if not input_handler.is_jump_being_held():
			is_jump_released = true
			DebugHelper.info("[Jump] 松开跳跃键，总按住时间: %.2fs, 最终速度: %.1f" % [jump_start_time, abs(character.velocity.y)])

# 计算跳跃力度（基于按键时间）
func _calculate_jump_power(hold_time: float) -> float:
	# 根据按键时间线性插值计算跳跃力度
	var t = clamp(hold_time / jump_hold_time_max, 0.0, 1.0)
	return lerp(min_jump_speed, max_jump_speed, t)

# 处理移动输入
func _on_movement_input(direction: Vector2) -> void:
	if not character.can_move:
		return
	
	# 应用速度倍数（用于加速音轨等）
	var speed_multiplier = 1.0
	if "speed_multiplier" in character:
		speed_multiplier = character.speed_multiplier
	
	# 空中移动控制
	var target_velocity = direction.x * character.speed * speed_multiplier
	character.velocity.x = move_toward(
		character.velocity.x, 
		target_velocity, 
		character.acceleation * get_physics_process_delta_time() * 0.7
	)

# 跳跃输入（二段跳或其他跳跃）
func _on_jump_pressed() -> void:
	# 在跳跃状态中按跳跃键不做任何事
	pass

# 跳跃键释放 - 停止增加跳跃速度
func _on_jump_released() -> void:
	is_jump_released = true
	
	# 如果正在上升，可以选择减缓上升速度（实现更明显的短跳）
	if character.velocity.y < 0:
		# 减缓上升速度，让短跳更明显
		character.velocity.y *= 0.5
		DebugHelper.info("[Jump] 提前释放，减缓上升速度")

# 处理冲刺输入
func _on_dash_pressed() -> void:
	if character.can_dash:
		input_handler.consume_buffered_input("dash")
		change_state("dash")

# 检查是否应该转换到下落状态或着地
func _check_fall_transition() -> void:
	# 如果着地了且 y 速度接近 0（停止上升），切换到 move 状态
	# 这样可以处理向上跳跃时碰到地面的情况
	if character.is_on_floor() and abs(character.velocity.y) < 10.0:
		change_state("move")
		return
	
	# 如果开始下落，切换到 fall 状态
	if character.velocity.y > 0:
		change_state("fall")

# 获取状态数据
func get_state_data() -> Dictionary:
	return {
		"velocity": character.velocity,
		"is_ascending": character.velocity.y < 0,
		"jump_released": is_jump_released,
		"jump_time": jump_start_time
	}

func _can_jump() -> bool:
	return character.can_jump && input_handler.has_buffered_input("jump")

## 调试信息
func get_debug_info() -> String:
	var hold_time = input_handler.get_jump_hold_time() if input_handler else 0.0
	var jump_power = _calculate_jump_power(hold_time)
	return "Jump State - Velocity: %.1f, Released: %s, HoldTime: %.2fs, Power: %.1f" % [
		character.velocity.y,
		is_jump_released,
		hold_time,
		jump_power
	]
