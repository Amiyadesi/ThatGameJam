extends RigidBody2D
class_name NoteProjectile

## 音符子弹 - 特殊射击机制
## 不增加分贝红线压力，可作为临时平台使用

signal hit_mechanism(mechanism: Node2D)
signal became_platform()

@export var speed: float = 800.0
@export var platform_duration: float = 3.0
@export var gravity_scale_override: float = 0.5

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var area_detector: Area2D = $AreaDetector
@onready var platform_timer: Timer = $PlatformTimer

var is_platform: bool = false
var original_collision_layer: int
var original_collision_mask: int
var velocity_direction: Vector2

func _ready() -> void:
	# 保存原始碰撞设置
	original_collision_layer = collision_layer
	original_collision_mask = collision_mask
	
	# 设置音符的碰撞层为32（按用户要求）
	collision_layer = 32
	
	# 连接信号 - 只让区域检测其他物体，不让音符主动检测
	# 移除 area_detector 的信号连接，改为让其他物体的 Area2D 检测音符
	area_detector.body_entered.connect(_on_body_entered)
	# 移除 area_entered 连接，让机关的 Area2D 检测音符
	# area_detector.area_entered.connect(_on_area_entered)
	platform_timer.timeout.connect(_on_platform_timeout)
	
	# 设置重力
	gravity_scale = gravity_scale_override
	
	# 设置初始速度
	if velocity_direction != Vector2.ZERO:
		linear_velocity = velocity_direction * speed

func launch(direction: Vector2) -> void:
	"""发射音符子弹"""
	velocity_direction = direction.normalized()
	linear_velocity = velocity_direction * speed
	
	# 设置旋转
	rotation = direction.angle()

func _on_body_entered(body: Node2D) -> void:
	"""检测到碰撞体 - 只检测碰撞层1的固体"""
	if body.collision_layer & 1:  # 碰撞层1（地形/固体）
		# 检查是否是 ScaleElevator 的平台，如果是则不变成平台
		if body.get_parent() is ScaleElevator:
			DebugHelper.log("[NoteProjectile] 命中ScaleElevator，不变成平台")
			return
		_become_platform()

func _become_platform() -> void:
	"""变成临时平台"""
	if is_platform:
		return
	
	is_platform = true
	became_platform.emit()
	
	# 改变碰撞设置，让玩家可以站立（先变成平台）
	collision_layer = 1  # 平台层
	collision_mask = 0   # 不检测任何碰撞
	area_detector.queue_free()
	
	# 然后停止物理运动
	gravity_scale = 0
	linear_velocity = Vector2.ZERO
	set_deferred("freeze",true)
	
	# 视觉反馈
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color.CYAN, 0.2)
	
	# 启动平台计时器
	platform_timer.wait_time = platform_duration
	platform_timer.start()
	
	DebugHelper.log("[NoteProjectile] 音符变成临时平台，持续时间: %s秒" % platform_duration)

func _on_platform_timeout() -> void:
	"""平台时间结束"""
	DebugHelper.log("[NoteProjectile] 临时平台消失")
	
	# 淡出效果
	var tween = create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.5)
	tween.tween_callback(queue_free)

func destroy() -> void:
	"""销毁音符子弹"""
	queue_free()
