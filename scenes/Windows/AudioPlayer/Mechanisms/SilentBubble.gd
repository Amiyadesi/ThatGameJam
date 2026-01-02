extends Area2D
class_name SilentBubble

## 静音气泡 - 射击后恢复红线值，消失后可刷新

signal bubble_popped(recovery_amount: float)

@export var recovery_amount: float = 15.0
@export var respawn_time: float = 8.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var respawn_timer: Timer = $RespawnTimer

var is_popped: bool = false

func _ready() -> void:
	# 连接信号 - 改为检测body而不是area
	body_entered.connect(_on_body_entered)
	respawn_timer.timeout.connect(_on_respawn_timeout)
	
	# 设置计时器
	respawn_timer.wait_time = respawn_time
	respawn_timer.one_shot = true
	
	# 设置碰撞检测 - 检测音符的body（碰撞层32）
	collision_layer = 0
	collision_mask = 32  # 检测音符子弹的body
	
	# 浮动动画
	_start_floating_animation()

func on_note_hit() -> void:
	"""音符命中处理（供外部调用）"""
	_pop_bubble()

func _on_body_entered(body: Node2D) -> void:
	"""音符子弹命中 - 检测body而不是area"""
	if body is NoteProjectile and not is_popped:
		_pop_bubble()
		body.destroy()

func _pop_bubble() -> void:
	"""气泡破裂"""
	if is_popped:
		return
	
	is_popped = true
	bubble_popped.emit(recovery_amount)
	DebugHelper.log("[SilentBubble] 静音气泡破裂，恢复红线: %s" % recovery_amount)
	
	# 通知AudioPlayerGame恢复红线
	var game_manager = get_tree().get_first_node_in_group("audio_game_manager")
	if game_manager and game_manager.has_method("recover_red_line"):
		game_manager.recover_red_line(recovery_amount)
	
	# 破裂效果
	_play_pop_effect()
	
	# 隐藏气泡
	sprite.hide()
	collision_shape.disabled = true
	
	# 启动重生计时器
	respawn_timer.start()

func _on_respawn_timeout() -> void:
	"""重生气泡"""
	is_popped = false
	DebugHelper.log("[SilentBubble] 静音气泡重生")
	
	# 显示气泡
	sprite.show()
	collision_shape.disabled = false
	
	# 重生动画
	sprite.scale = Vector2.ZERO
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2.ONE, 0.5)
	tween.tween_callback(_start_floating_animation)

func _play_pop_effect() -> void:
	"""播放破裂效果"""
	var tween = create_tween()
	tween.parallel().tween_property(sprite, "scale", Vector2(1.5, 1.5), 0.2)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.2)

func _start_floating_animation() -> void:
	"""开始浮动动画"""
	if is_popped:
		return
	
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(sprite, "position:y", sprite.position.y - 10, 1.0)
	tween.tween_property(sprite, "position:y", sprite.position.y + 10, 1.0)
