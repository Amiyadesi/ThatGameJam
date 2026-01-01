extends Node2D

const StartGameStream := preload("res://assets/music/piano.mp3")
const InGameStream := preload("res://assets/music/musicstage.wav")

@onready var audio_stream_player: AudioStreamPlayer = %AudioStreamPlayer
@onready var camera_2d: Camera2D = $Camera2D
@onready var audio_player: Control = %AudioPlayer
@onready var decibel_red_line: Area2D = $DecibelRedLine
@onready var level_audio_manager: Node2D = $LevelAudioManager
@onready var spawn_point: Node2D = $SpawnPoint

var is_in_game: bool = false
var enter_game_timer: Timer = null
var enter_game_flag: bool = false

# 游戏状态
var collected_samples: int = 0
var total_samples: int = 3
var note_projectile_scene_path = "res://scenes/Windows/AudioPlayer/NoteProjectile.tscn"

# 关卡完成奖励文件（在 Inspector 中配置）
@export var completion_reward_file: FileResource

# 内部玩家检测系统
var player_detector: Area2D
var landing_detector: Area2D
var last_player_y: float = 0.0
var fall_threshold: float = 300.0

func _ready() -> void:
	await get_parent().ready
	
	# 添加到游戏管理器组
	add_to_group("audio_game_manager")
	
	# 连接红线信号
	if decibel_red_line and decibel_red_line.has_signal("game_over"):
		decibel_red_line.game_over.connect(_on_game_over)
	
	# 设置内部玩家检测系统
	_setup_player_detection_system()
	
	# 检测当前音频是否是进入游戏音频
	if audio_stream_player.stream == StartGameStream:
		DebugHelper.log("[AudioPlayerGame] 检测到进入游戏音频，启动进入游戏序列")
		enter_game_flag = true
		start_enter_game_sequence()

func _setup_player_detection_system() -> void:
	"""设置内部玩家检测系统 - 通过检查窗口子节点"""
	# 不再创建Area2D，改为在_process中检查窗口子节点
	DebugHelper.log("[AudioPlayerGame] 玩家检测系统已设置（基于子节点检查）")

func _process(_delta: float) -> void:
	if is_in_game and Global.player:
		_check_player_landing_noise()
		_update_player_speed_boost()
	
	# 当音频是StartGameStream时，循环检测玩家是否在窗口中
	if audio_stream_player.stream == StartGameStream and not is_in_game:
		_check_player_in_window()
		
		# 双重保护：如果音乐播放时间超过60秒，直接开始游戏并删除计时器
		if audio_stream_player.playing and audio_stream_player.get_playback_position() > 60.0:
			DebugHelper.log("[AudioPlayerGame] 音乐时间超过60秒，强制开始游戏")
			if enter_game_timer and is_instance_valid(enter_game_timer):
				enter_game_timer.stop()
				enter_game_timer.queue_free()
				enter_game_timer = null
			_on_enter_game_timeout()

func _check_player_landing_noise() -> void:
	"""检查玩家落地噪声"""
	var player = Global.player
	if not player:
		return
	
	# 检测玩家是否刚刚着地
	if player.is_on_floor() and last_player_y < player.global_position.y:
		var fall_distance = player.global_position.y - last_player_y
		
		# 如果下降距离超过阈值，产生噪声
		if fall_distance > fall_threshold:
			_trigger_landing_noise(fall_distance, player.global_position)
	
	# 更新Y位置记录
	if not player.is_on_floor():
		last_player_y = player.global_position.y

func _trigger_landing_noise(fall_distance: float, player_pos: Vector2) -> void:
	"""触发落地噪声"""
	var noise_amount = (fall_distance / fall_threshold) * 10.0
	
	DebugHelper.log("[AudioPlayerGame] 检测到高空落地，距离: %s, 噪声: %s" % [fall_distance, noise_amount])
	
	# 检查是否踩在音符上（抵消噪声）
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(
		player_pos,
		player_pos + Vector2(0, 50)
	)
	query.collision_mask = 4  # 音符子弹层
	
	var result = space_state.intersect_ray(query)
	if result:
		var collider = result.get("collider")
		if collider and collider.get_parent().has_method("destroy"):
			DebugHelper.log("[AudioPlayerGame] 踩在音符上，抵消落地噪声")
			return  # 不产生噪声
	
	# 产生噪声
	add_noise(noise_amount)

var current_speed_tracks: Array[Node] = []

func _update_player_speed_boost() -> void:
	"""更新玩家速度提升"""
	var player = Global.player
	if not player:
		return
	
	# 检查玩家是否在激活的加速音轨中
	var in_active_track = false
	for track in current_speed_tracks:
		if track and track.has_method("is_player_in_track") and track.is_player_in_track(player):
			in_active_track = true
			break
	
	# 应用或移除速度提升
	if in_active_track and player.has_method("set_speed_multiplier"):
		# 这里可以根据需要设置速度倍数
		pass

func _on_player_entered_game(body: Node2D) -> void:
	"""玩家进入游戏区域"""
	if body == Global.player:
		DebugHelper.log("[AudioPlayerGame] 玩家进入游戏区域")

func _on_player_exited_game(body: Node2D) -> void:
	"""玩家离开游戏区域"""
	if body == Global.player:
		DebugHelper.log("[AudioPlayerGame] 玩家离开游戏区域")

func _check_player_in_window() -> void:
	"""检查玩家是否在窗口中（通过检查子节点）"""
	var window = get_window()
	if not window or not is_instance_valid(window):
		return
	
	# 检查窗口的子节点中是否有玩家
	var player_in_window = false
	for child in window.get_children():
		if child == Global.player:
			player_in_window = true
			break
	
	# 如果玩家在窗口中且还没开始进入游戏序列
	if player_in_window and not enter_game_flag:
		DebugHelper.log("[AudioPlayerGame] 检测到玩家在窗口中，启动进入游戏序列")
		enter_game_flag = true
		start_enter_game_sequence()

func _input(event: InputEvent) -> void:
	if not is_in_game:
		return
	
	# 射击音符子弹
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		_shoot_note_projectile()

func _shoot_note_projectile() -> void:
	"""射击音符子弹"""
	if not Global.player:
		return
	
	var note_projectile_scene = load(note_projectile_scene_path)
	if not note_projectile_scene:
		DebugHelper.log("[AudioPlayerGame] 无法加载音符子弹场景")
		return
	
	var projectile = note_projectile_scene.instantiate()
	level_audio_manager.add_child(projectile)
	
	# 设置发射位置和方向
	projectile.global_position = Global.player.global_position
	var mouse_pos = get_global_mouse_position()
	var direction = (mouse_pos - Global.player.global_position).normalized()
	projectile.launch(direction)
	
	DebugHelper.log("[AudioPlayerGame] 发射音符子弹")

func add_noise(amount: float) -> void:
	"""添加噪声（钢琴键、落地等）- 让红线加速下降"""
	if decibel_red_line and decibel_red_line.has_method("accelerate_descent"):
		decibel_red_line.accelerate_descent(amount)

func recover_red_line(amount: float) -> void:
	"""恢复红线（静音气泡等）- 让红线上升"""
	if decibel_red_line and decibel_red_line.has_method("rise_up"):
		decibel_red_line.rise_up(amount)

func collect_sample(_sample_id: int) -> void:
	"""收集音频采样"""
	collected_samples += 1
	
	DebugHelper.log("[AudioPlayerGame] 收集采样 %s/%s" % [collected_samples, total_samples])
	
	# 检查是否收集完成
	if collected_samples >= total_samples:
		_complete_level()

func _complete_level() -> void:
	"""完成关卡"""
	DebugHelper.log("[AudioPlayerGame] 关卡完成！")
	
	# 添加配置好的奖励文件到玩家背包
	if Global.player and completion_reward_file:
		# 复制一份资源，避免修改原始资源
		var file_copy = completion_reward_file.duplicate()
		
		# 更新时间戳
		file_copy.created_time = int(Time.get_unix_time_from_system())
		file_copy.modified_time = file_copy.created_time
		
		# 添加到玩家背包
		Global.player.add_file_to_bag(file_copy)
		DebugHelper.log("[AudioPlayerGame] 已添加奖励文件到玩家背包: %s" % file_copy.file_name)
	elif not completion_reward_file:
		DebugHelper.log("[AudioPlayerGame] 警告: 未配置 completion_reward_file")
	
	# 保存进度
	_save_completion_progress()

func _save_completion_progress() -> void:
	"""保存完成进度"""
	# 使用 SaveManager 的正确方法保存进度
	# 这里假设 SaveManager 有一个方法来设置特定的进度标志
	DebugHelper.log("[AudioPlayerGame] 保存关卡完成进度")

func _on_game_over() -> void:
	"""游戏结束"""
	DebugHelper.log("[AudioPlayerGame] Game Over - 重新开始关卡")
	
	# 重置游戏状态
	collected_samples = 0
	
	# 重置红线
	if decibel_red_line and decibel_red_line.has_method("reset"):
		decibel_red_line.reset()
	
	# 重置玩家位置到spawn_point
	if Global.player and spawn_point:
		Global.player.global_position = spawn_point.global_position
		DebugHelper.log("[AudioPlayerGame] 玩家位置重置到spawn_point: %s" % spawn_point.global_position)

func start_enter_game_sequence() -> void:
	"""启动进入游戏序列"""
	DebugHelper.log("[AudioPlayerGame] 开始进入游戏序列")
	
	# 1. 调用audioplayer里的pause_logic暂停所有可以调整的有关的逻辑
	if audio_player and audio_player.has_method("pause_logic"):
		audio_player.pause_logic()
		DebugHelper.log("[AudioPlayerGame] 已暂停音频播放器控制逻辑")
	
	# 2. 窗口lock_resize=true
	var window = get_window()
	if window and window is DefaultWindow:
		window.lock_resize = true
		DebugHelper.log("[AudioPlayerGame] 已锁定窗口大小调整")
	
	# 3. 自动运行音频
	if not audio_stream_player.playing:
		audio_stream_player.play()
		DebugHelper.log("[AudioPlayerGame] 开始播放进入游戏音频")
	
	# 4. 加载计时器，当过了60秒后进入游戏
	enter_game_timer = Timer.new()
	enter_game_timer.name = "EnterGameTimer"
	enter_game_timer.one_shot = true
	enter_game_timer.wait_time = 60.0
	enter_game_timer.timeout.connect(_on_enter_game_timeout)
	add_child(enter_game_timer)
	enter_game_timer.start()
	DebugHelper.log("[AudioPlayerGame] 启动60秒倒计时")

func _on_enter_game_timeout() -> void:
	"""60秒倒计时结束，进入游戏"""
	DebugHelper.log("[AudioPlayerGame] 倒计时结束，进入游戏")
	
	# 1. 删除计时器
	if enter_game_timer and is_instance_valid(enter_game_timer):
		enter_game_timer.queue_free()
		enter_game_timer = null
		DebugHelper.log("[AudioPlayerGame] 已删除计时器")
	
	# 2. 隐藏音频播放器UI
	if audio_player and is_instance_valid(audio_player):
		audio_player.hide()
		DebugHelper.log("[AudioPlayerGame] 已隐藏音频播放器UI")
	
	# 3. 设置相机跟随玩家
	camera_2d.enabled = true
	camera_2d.player = Global.player
	
	# 4. 将音乐替换成游戏内音乐（使用淡入淡出）
	if audio_stream_player and is_instance_valid(audio_stream_player):
		# 停止当前音频
		audio_stream_player.stop()
		# 替换音频流
		audio_stream_player.stream = InGameStream
		# 播放新音频
		audio_stream_player.play()
		DebugHelper.log("[AudioPlayerGame] 已切换到游戏内音乐")
	
	# 5. 使用窗口resize函数调整大小为1920x1080，窗口中心点为屏幕中心点
	var window = get_window()
	if window and window is DefaultWindow:
		# 计算屏幕中心点
		var screen_size = DisplayServer.screen_get_size()
		var screen_center = Vector2(screen_size) / 2.0
		
		# 使用resize方法，保持屏幕中心点固定
		window.resize(
			Vector2i(1920, 1080),
			screen_center,
			0.5,  # 0.5秒动画
			Tween.TRANS_CUBIC,
			Tween.EASE_IN_OUT
		)
		DebugHelper.log("[AudioPlayerGame] 开始调整窗口大小到1920x1080，中心点: %s" % screen_center)
		level_audio_manager.process_mode = Node.PROCESS_MODE_INHERIT
		visible = true
		Global.player.global_position = spawn_point.global_position
		
		# 启动红线移动
		if decibel_red_line and decibel_red_line.has_method("start_moving"):
			decibel_red_line.start_moving()
			DebugHelper.log("[AudioPlayerGame] 红线开始移动")
		
		# 标记已进入游戏
		is_in_game = true
	else:
		DebugHelper.log("[AudioPlayerGame] 警告: 窗口不是DefaultWindow类型，无法使用resize方法")

func _exit_tree() -> void:
	"""清理资源"""
	if enter_game_timer and is_instance_valid(enter_game_timer):
		enter_game_timer.queue_free()
		enter_game_timer = null
