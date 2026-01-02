extends Node2D
class_name ScaleElevator

## 音阶电梯 - 音符命中后在两个高度间切换


@export var move_distance: float = 200.0
@export var move_duration: float = 2.0
@export var move_direction: Vector2 = Vector2.UP

@onready var platform: StaticBody2D = $Platform
@onready var sprite: Sprite2D = $Platform/Sprite2D
@onready var collision_shape: CollisionShape2D = $Platform/CollisionShape2D
@onready var note_target: Area2D = $NoteTarget
@onready var move_tween: Tween

var is_moving: bool = false
var is_in_original:bool = true  # 初始状态为原始位置
var original_position: Vector2

func _ready() -> void:
	# 保存原始位置
	original_position = platform.position
	# 连接信号
	note_target.area_entered.connect(_on_note_hit)
	
	# 初始状态：禁用碰撞（只有激活后才有碰撞）
	collision_shape.disabled = true


func on_note_hit() -> void:
	"""音符命中处理（供外部调用）"""
	_toggle_elevator()

func _on_note_hit(area: Area2D) -> void:
	"""音符子弹命中"""
	var projectile = area.get_parent()
	if projectile is NoteProjectile:
		_toggle_elevator()
		projectile.destroy()

func _toggle_elevator() -> void:
	"""切换电梯位置"""
	if is_moving:
		return
	
	is_moving = true
	
	var target_position = original_position
	
	# 移动动画
	if move_tween:
		move_tween.kill()
	
	move_tween = create_tween()
	if is_in_original:
		# 从原始位置移动到目标位置
		move_tween.tween_property(platform, "position", target_position + move_distance*move_direction, move_duration)
		# 激活碰撞
		collision_shape.set_deferred("disabled",false)
	else:
		# 从目标位置移回原始位置
		move_tween.tween_property(platform, "position", target_position, move_duration)
		# 禁用碰撞
		collision_shape.set_deferred("disabled",true)
	
	# 视觉反馈
	move_tween.tween_callback(_on_move_complete)
	var color_tween = create_tween()
	color_tween.tween_property(sprite, "modulate", Color.YELLOW, 0.2)
	color_tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
	
	is_in_original = not is_in_original

func _on_move_complete() -> void:
	"""移动完成"""
	is_moving = false

func reset_position() -> void:
	"""重置到初始位置"""
	if is_moving:
		return
	
	platform.position = original_position
