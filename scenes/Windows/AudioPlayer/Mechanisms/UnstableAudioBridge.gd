extends StaticBody2D
class_name UnstableAudioBridge

## 不稳定音频桥 - 站立3秒后损坏，2-3秒后恢复

signal bridge_collapsed()
signal bridge_restored()

@export var collapse_time: float = 3.0
@export var restore_time: float = 2.5

@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var sprite: AnimatedSprite2D = $Sprite2D
@onready var player_detector: Area2D = $PlayerDetector
@onready var collapse_timer: Timer = $CollapseTimer
@onready var restore_timer: Timer = $RestoreTimer

var is_collapsed: bool = false
var player_on_bridge: bool = false
var original_color: Color

func _ready() -> void:
	# 保存原始颜色
	original_color = sprite.modulate
	
	# 连接信号
	player_detector.body_entered.connect(_on_player_entered)
	player_detector.body_exited.connect(_on_player_exited)
	collapse_timer.timeout.connect(_on_collapse_timeout)
	restore_timer.timeout.connect(_on_restore_timeout)
	
	# 设置计时器
	collapse_timer.wait_time = collapse_time
	restore_timer.wait_time = restore_time
	collapse_timer.one_shot = true
	restore_timer.one_shot = true

func _on_player_entered(body: Node2D) -> void:
	"""玩家进入桥面"""
	if body == Global.player and not is_collapsed:
		player_on_bridge = true
		collapse_timer.start()
		DebugHelper.log("[UnstableAudioBridge] 玩家踏上不稳定桥，开始倒计时")
		
		# 视觉警告效果
		_start_warning_effect()

func _on_player_exited(body: Node2D) -> void:
	"""玩家离开桥面"""
	if body == Global.player:
		player_on_bridge = false
		if not is_collapsed:
			collapse_timer.stop()
			_stop_warning_effect()
			DebugHelper.log("[UnstableAudioBridge] 玩家离开桥面，停止倒计时")

func _on_collapse_timeout() -> void:
	"""桥梁坍塌"""
	if is_collapsed:
		return
	
	is_collapsed = true
	bridge_collapsed.emit()
	DebugHelper.log("[UnstableAudioBridge] 桥梁坍塌")
	
	# 禁用碰撞
	collision_shape.disabled = true
	
	# 坍塌动画
	sprite.play("out")
	# 启动恢复计时器
	restore_timer.start()

func _on_restore_timeout() -> void:
	"""桥梁恢复"""
	is_collapsed = false
	bridge_restored.emit()
	DebugHelper.log("[UnstableAudioBridge] 桥梁恢复")
	
	# 启用碰撞
	collision_shape.disabled = false
	
	sprite.play("in")

func _start_warning_effect() -> void:
	"""开始警告效果"""
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(sprite, "modulate", Color.ORANGE, 0.3)
	tween.tween_property(sprite, "modulate", original_color, 0.3)

func _stop_warning_effect() -> void:
	"""停止警告效果"""
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", original_color, 0.2)
