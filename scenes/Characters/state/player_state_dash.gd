extends State
class_name PlayerStateDash

const DASH_DURATION: float = 0.1    # 冲刺持续时间

var dash_timer: Timer
var dash_direction: Vector2 = Vector2.ZERO
var is_dashing: bool = false

func enter(_data: Dictionary = {}) -> void:
	character.velocity = Vector2.ZERO
	character.low_gravity = true
	
	# 创建冲刺计时器
	dash_timer = Timer.new()
	dash_timer.wait_time = DASH_DURATION
	dash_timer.one_shot = true
	dash_timer.timeout.connect(_on_dash_timeout)
	add_child(dash_timer)
	
	# 根据角色朝向设置冲刺方向（只左右）
	dash_direction = character.heading
	
	# 直接执行冲刺
	_execute_dash()

func _execute_dash() -> void:
	is_dashing = true
	var dash_speed = character.dash_speed
	character.velocity = dash_direction * dash_speed
	character.is_dash = true
	dash_timer.start()
	
	animation.play("dash_front")

# 冲刺结束
func _on_dash_timeout() -> void:
	character.start_dash_cooldown()
	if character.velocity.y != 0:
		if character.velocity.y < 0:
			character.velocity.y *= 0.6
		change_state("fall")
		return
	change_state("move")

func exit() -> void:
	# 清理状态
	if character.low_gravity:
		character.low_gravity = false
	elif character.no_gravity:
		character.no_gravity = false
	character.is_dash = false
	
	# 清理计时器
	if dash_timer:
		dash_timer.queue_free()

func update(_delta: float) -> void:
	# 状态更新逻辑
	pass

func physics_update(_delta: float) -> void:
	# 物理更新由冲刺逻辑处理
	pass
