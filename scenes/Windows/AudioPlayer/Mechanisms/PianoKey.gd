extends Area2D
class_name PianoKey

const PressSprite := preload("res://assets/mechanisms/piano (2).png")
const UnpressSprite := preload("res://assets/mechanisms/piano (1).png")

## 钢琴键 - 危险地面，踩到会增加噪声

signal player_stepped()

@export var noise_amount: float = 20.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var is_triggered: bool = false

func _ready() -> void:
	# 连接信号
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited.unbind(1))
	
	# 设置碰撞检测
	collision_layer = 0
	collision_mask = 2  # 只检测玩家

func _on_body_entered(body: Node2D) -> void:
	"""玩家踩到钢琴键"""
	sprite.texture = PressSprite
	if body == Global.player and not is_triggered:
		_trigger_piano_key()

func _on_body_exited() -> void:
	sprite.texture = UnpressSprite
	is_triggered = false

func _trigger_piano_key() -> void:
	"""触发钢琴键效果"""
	is_triggered = true
	player_stepped.emit()
	
	DebugHelper.log("[PianoKey] 玩家踩到钢琴键，产生噪声: %s" % noise_amount)
	
	# 通知AudioPlayerGame增加噪声
	var game_manager = get_tree().get_first_node_in_group("audio_game_manager")
	if game_manager and game_manager.has_method("add_noise"):
		game_manager.add_noise(noise_amount)
	
	# 视觉和音效反馈
	_play_key_effect()
	
	# 重置触发状态（短暂延迟）
	await get_tree().create_timer(0.5).timeout
	is_triggered = false

func _play_key_effect() -> void:
	"""播放按键效果"""
	# 视觉效果
	var original_color = sprite.modulate
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color.RED, 0.1)
	tween.tween_property(sprite, "scale", Vector2(1.2, 0.8), 0.1)
	tween.tween_property(sprite, "modulate", original_color, 0.3)
	tween.tween_property(sprite, "scale", Vector2.ONE, 0.3)
	
	# 可以在这里添加音效
	# AudioManager.play_sfx("piano_key_hit")
