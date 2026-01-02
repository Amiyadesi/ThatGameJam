extends State
class_name PlayerStateFall

# 重构后的玩家下落状态 - 简化逻辑，优化预跳跃（支持蓄力）

const PREJUMP_TIME: float = 0.15  # 预跳跃时间窗口

var prejump_timer: float = 0.0
var has_prejump_input: bool = false
var prejump_charge_time: float = 0.0  # 预跳跃的蓄力时间
var input_handler: InputHandler

# 跳跃参数（与 PlayerStateJump 保持一致）
var min_jump_speed: float = 300.0
var max_jump_speed: float = 600.0
var jump_hold_time_max: float = 0.3

func enter(_data: Dictionary = {}) -> void:
	# 获取输入处理器
	input_handler = character.get_node("InputHandler") as InputHandler
	if input_handler:
		input_handler.movement_input.connect(_on_movement_input)
		input_handler.jump_pressed.connect(_on_jump_pressed)
		input_handler.jump_released.connect(_on_jump_released)
		input_handler.dash_pressed.connect(_on_dash_pressed)
	
	# 重置预跳跃状态
	prejump_timer = 0.0
	has_prejump_input = false
	prejump_charge_time = 0.0
	
	animation.play("fall")
	

func exit() -> void:
	# 断开信号连接
	if animation.animation_finished.is_connected(change_state):
		animation.animation_finished.disconnect(change_state)
	
	if input_handler:
		if input_handler.movement_input.is_connected(_on_movement_input):
			input_handler.movement_input.disconnect(_on_movement_input)
		if input_handler.jump_pressed.is_connected(_on_jump_pressed):
			input_handler.jump_pressed.disconnect(_on_jump_pressed)
		if input_handler.jump_released.is_connected(_on_jump_released):
			input_handler.jump_released.disconnect(_on_jump_released)
		if input_handler.dash_pressed.is_connected(_on_dash_pressed):
			input_handler.dash_pressed.disconnect(_on_dash_pressed)

func update(delta: float) -> void:
	_update_prejump(delta)
	_check_landing()

func physics_update(_delta: float) -> void:
	# 物理更新由移动输入处理
	pass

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

# 处理跳跃输入（预跳跃） - 按下时记录，着地时立即跳跃
func _on_jump_pressed() -> void:
	## 如果有二段跳能力，直接跳跃
	#if character.can_jump:
		#character.velocity.y = -min_jump_speed
		#character.can_jump = false
		#input_handler.consume_buffered_input("jump")
		#MusicPlayer.play_sfx_fade_in("Jump")
		#change_state("jump")
		#return
	
	# 否则开始预跳跃（记录按下时间）
	has_prejump_input = true
	prejump_timer = PREJUMP_TIME
	prejump_charge_time = 0.0
	DebugHelper.info("[Fall] 开始预跳跃")

# 处理跳跃释放 - 停止累积蓄力时间
func _on_jump_released() -> void:
	if has_prejump_input:
		DebugHelper.info("[Fall] 松开跳跃键，预跳跃蓄力时间: %.2fs" % prejump_charge_time)

# 处理冲刺输入
func _on_dash_pressed() -> void:
	if character.can_dash:
		change_state("dash")

# 更新预跳跃逻辑
func _update_prejump(delta: float) -> void:
	if has_prejump_input:
		prejump_timer -= delta
		
		# 如果还在按住跳跃键，累积蓄力时间（但不超过最大时间）
		if input_handler and input_handler.is_jump_being_held():
			prejump_charge_time += delta
			# 限制最大蓄力时间
			if prejump_charge_time >= jump_hold_time_max:
				prejump_charge_time = jump_hold_time_max
		
		# 如果着地了且还在预跳跃时间窗口内，立即执行跳跃
		if character.is_on_floor() and prejump_timer > 0:
			_execute_prejump()
			return
		
		# 预跳跃时间窗口结束
		if prejump_timer <= 0:
			has_prejump_input = false
			prejump_charge_time = 0.0
			DebugHelper.warning("[Fall] 预跳跃超时")

# 执行预跳跃 - 立即跳跃，使用累积的蓄力时间
func _execute_prejump() -> void:
	if character.current_dash_count < 1:
		character.restore_dash(1)
	
	# 计算跳跃力度（基于按住时间）
	var jump_power = _calculate_jump_power(prejump_charge_time)
	character.velocity.y = -jump_power
	
	character.can_jump = false
	input_handler.consume_buffered_input("jump")
	MusicPlayer.play_sfx_fade_in("Jump")
	
	DebugHelper.success("[Fall] 执行预跳跃，蓄力时间: %.2fs, 跳跃力度: %.1f" % [prejump_charge_time, jump_power])
	
	# 进入 jump 状态
	change_state("jump")

# 计算跳跃力度（基于蓄力时间）
func _calculate_jump_power(charge_time: float) -> float:
	var t = clamp(charge_time / jump_hold_time_max, 0.0, 1.0)
	return lerp(min_jump_speed, max_jump_speed, t)

# 检查着陆
func _check_landing() -> void:
	if character.is_on_floor() and character.velocity.y >= 0:
		change_state("move")
		

# 获取状态数据
func get_state_data() -> Dictionary:
	return {
		"velocity": character.velocity,
		"has_prejump": has_prejump_input,
		"prejump_timer": prejump_timer,
		"prejump_charge_time": prejump_charge_time,
		"is_falling": character.velocity.y > 0
	}

func _can_jump() -> bool:
	return character.can_jump && input_handler.has_buffered_input("jump")

## 调试信息
#func get_debug_info() -> String:
	#return "Fall State - Velocity: %s, PreJump: %s (%.2f)" % [
		#character.velocity,
		#has_prejump_input,
		#prejump_timer
	#]
