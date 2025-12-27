extends Node2D

const StartGameStream := preload("res://assets/music/snake.mp3")
const InGameStream := preload("res://assets/music/musicstage.wav")

@onready var audio_stream_player: AudioStreamPlayer = %AudioStreamPlayer
@onready var camera_2d: Camera2D = $Camera2D
@onready var audio_player: Control = %AudioPlayer

var is_in_game: bool = false
var enter_game_timer: Timer = null
var enter_game_flag: bool = false

func _ready() -> void:
	await get_parent().ready
	
	# 检测当前音频是否是进入游戏音频
	if audio_stream_player.stream == StartGameStream:
		DebugHelper.log("[AudioPlayerGame] 检测到进入游戏音频，启动进入游戏序列")
		enter_game_flag = true
		start_enter_game_sequence()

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
	camera_2d.player = Global.player
	# 3. 将音乐替换成游戏内音乐（使用淡入淡出）
	if audio_stream_player and is_instance_valid(audio_stream_player):
		# 停止当前音频
		audio_stream_player.stop()
		# 替换音频流
		audio_stream_player.stream = InGameStream
		# 播放新音频
		audio_stream_player.play()
		DebugHelper.log("[AudioPlayerGame] 已切换到游戏内音乐")
	
	# 4. 使用窗口resize函数调整大小为1920x1080，窗口中心点为屏幕中心点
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
		
		# 标记已进入游戏
		is_in_game = true
	else:
		DebugHelper.log("[AudioPlayerGame] 警告: 窗口不是DefaultWindow类型，无法使用resize方法")

func _exit_tree() -> void:
	"""清理资源"""
	if enter_game_timer and is_instance_valid(enter_game_timer):
		enter_game_timer.queue_free()
		enter_game_timer = null
