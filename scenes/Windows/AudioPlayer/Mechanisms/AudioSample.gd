extends Area2D
class_name GameAudioSample

## 音频采样 - 可拾取的收集品

signal sample_collected(sample_id: int)

@export var sample_id: int = 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var is_collected: bool = false

func _ready() -> void:
	# 连接信号
	body_entered.connect(_on_body_entered)
	
	# 设置碰撞检测
	collision_layer = 0
	collision_mask = 2  # 检测玩家
	
	# 旋转动画
	_start_rotation_animation()

func _on_body_entered(body: Node2D) -> void:
	"""玩家收集采样"""
	if body == Global.player and not is_collected:
		_collect_sample()

func _collect_sample() -> void:
	"""收集采样"""
	if is_collected:
		return
	
	is_collected = true
	sample_collected.emit(sample_id)
	DebugHelper.log("[AudioSample] 收集音频采样 ID: %s" % sample_id)
	
	# 通知AudioPlayerGame
	var game_manager = get_tree().get_first_node_in_group("audio_game_manager")
	if game_manager and game_manager.has_method("collect_sample"):
		game_manager.collect_sample(sample_id)
	
	# 收集效果
	_play_collect_effect()

func _play_collect_effect() -> void:
	"""播放收集效果"""
	var tween = create_tween()
	tween.parallel().tween_property(sprite, "scale", Vector2(2.0, 2.0), 0.3)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)

func _start_rotation_animation() -> void:
	"""开始旋转动画"""
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(sprite, "rotation", sprite.rotation + TAU, 2.0)
