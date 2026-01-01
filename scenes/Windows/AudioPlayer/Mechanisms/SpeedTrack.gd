extends Area2D
class_name SpeedTrack

## 加速音轨 - 需要音符命中激活，提供速度提升

signal track_activated()
signal track_deactivated()

@export var speed_multiplier: float = 1.5
@export var activation_duration: float = 10.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var sprite_2d: Sprite2D = $Sprite2D/Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var note_target: Area2D = $NoteTarget
@onready var activation_timer: Timer = $ActivationTimer

var is_active: bool = false
var players_in_track: Array[Node2D] = []
var original_color: Color

func _ready() -> void:
	# 保存原始颜色
	original_color = sprite.modulate
	
	# 连接信号
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	note_target.area_entered.connect(_on_note_hit)
	activation_timer.timeout.connect(_on_activation_timeout)
	
	# 设置计时器
	activation_timer.wait_time = activation_duration
	activation_timer.one_shot = true
	
	# 设置碰撞检测
	collision_layer = 0
	collision_mask = 2  # 检测玩家
	
	# 音符目标设置
	note_target.collision_layer = 0
	note_target.collision_mask = 32  # 检测音符子弹

func on_note_hit() -> void:
	"""音符命中处理（供外部调用）"""
	_activate_track()

func _on_note_hit(area: Area2D) -> void:
	"""音符子弹命中"""
	var projectile = area.get_parent()
	if projectile and projectile.has_method("destroy"):
		_activate_track()
		projectile.destroy()

func _activate_track() -> void:
	"""激活加速音轨"""
	if is_active:
		# 重置计时器
		activation_timer.start()
		return
	
	is_active = true
	track_activated.emit()
	DebugHelper.log("[SpeedTrack] 加速音轨激活，速度倍数: %s" % speed_multiplier)
	
	# 视觉效果
	var tween = create_tween()
	tween.set_parallel()
	tween.tween_property(sprite_2d.material, "shader_parameter/cutoff", -0.1, .3).from(1)
	tween.tween_property(sprite, "modulate", Color.MAGENTA, 0.3)
	
	# 对当前在轨道上的玩家应用加速
	for player in players_in_track:
		_apply_speed_boost(player)
	
	# 启动计时器
	activation_timer.start()

func _on_activation_timeout() -> void:
	"""激活时间结束"""
	is_active = false
	track_deactivated.emit()
	DebugHelper.log("[SpeedTrack] 加速音轨失效")
	
	# 恢复视觉效果
	var tween = create_tween()
	tween.tween_property(sprite_2d.material, "shader_parameter/cutoff", 1, .3).from(-0.1)
	tween.tween_property(sprite, "modulate", original_color, 0.3)
	
	# 移除所有玩家的加速效果
	for player in players_in_track:
		_remove_speed_boost(player)

func _on_body_entered(body: Node2D) -> void:
	"""玩家进入音轨"""
	if body == Global.player:
		players_in_track.append(body)
		if is_active:
			_apply_speed_boost(body)

func _on_body_exited(body: Node2D) -> void:
	"""玩家离开音轨"""
	if body == Global.player:
		players_in_track.erase(body)
		_remove_speed_boost(body)

func _apply_speed_boost(player: Node2D) -> void:
	"""应用速度提升"""
	if player.has_method("set_speed_multiplier"):
		player.set_speed_multiplier(speed_multiplier)
		DebugHelper.log("[SpeedTrack] 对玩家应用速度提升: %s" % speed_multiplier)

func _remove_speed_boost(player: Node2D) -> void:
	"""移除速度提升"""
	if player.has_method("set_speed_multiplier"):
		player.set_speed_multiplier(1.0)
		DebugHelper.log("[SpeedTrack] 移除玩家速度提升")
