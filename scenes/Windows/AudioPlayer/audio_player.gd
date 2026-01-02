extends Control

const PAUSE := preload("res://assets/icon/pause.png")
const PLAYING := preload("res://assets/icon/playing.png")

@onready var audio_stream_player: AudioStreamPlayer = %AudioStreamPlayer
@onready var button: Button = %Playing
@onready var name_label: Label = %NameLabel
@onready var start_time: Label = %StartTime
@onready var music_slider: HSlider = %MusicSlider
@onready var end_time: Label = %EndTime
@onready var music_text: Label = %music_text
@onready var left: Button = %Left
@onready var right: Button = %Right
@onready var disc: Panel = %Disc

var current_stream: AudioStream
var is_dragging: bool = false
var rotation_speed: float = 180.0  # 每秒旋转180度（0.5圈/秒）
var is_rotating: bool = false  # 控制disc是否旋转

func _ready() -> void:
	button.pressed.connect(_on_button_pressed)
	left.pressed.connect(_on_left_pressed)
	right.pressed.connect(_on_right_pressed)
	music_slider.value_changed.connect(_on_slider_changed)
	music_slider.drag_started.connect(_on_drag_started)
	music_slider.drag_ended.connect(_on_drag_ended)
	audio_stream_player.finished.connect(_on_finished)
	
	# 设置disc的旋转中心
	
	await get_parent().ready
	
	position = Vector2.ZERO

func set_content(file_name: String, file_icon: Texture2D, stream: AudioStream):
	name_label.text = file_name
	
	# 检查是否是游戏音乐且游戏已完成
	var piano_stream = preload("res://assets/music/piano.mp3")
	if stream == piano_stream and _is_audio_game_completed():
		DebugHelper.log("[AudioPlayer] 音频游戏已完成，跳过游戏音乐，使用普通音乐播放器")
		# 不设置游戏音乐，保持音频播放器为空或使用默认音乐
		return
	
	audio_stream_player.stream = stream
	current_stream = stream
	var window = get_parent() as Window
	if window:
		window.title = file_name
		window.icon = file_icon
	
	# 设置音频相关参数
	if stream:
		var length = stream.get_length()
		end_time.text = format_time(length)
		music_slider.max_value = length
		music_slider.value = 0
		start_time.text = "0:00"
	
	# 如果是开始游戏音乐且游戏未完成，启用窗口边界
	if stream == piano_stream and not _is_audio_game_completed():
		_enable_window_boundaries()

func _enable_window_boundaries() -> void:
	"""启用窗口边界（左、右、上）"""
	var window = get_parent()
	if window and window is DefaultWindow:
		if window.has_method("set_side_boundaries_enabled"):
			window.set_side_boundaries_enabled(true)
			DebugHelper.log("[AudioPlayer] 已启用窗口边界")
		else:
			DebugHelper.warning("[AudioPlayer] 窗口没有 set_side_boundaries_enabled 方法")
	else:
		DebugHelper.warning("[AudioPlayer] 窗口不是 DefaultWindow 类型")

func _is_audio_game_completed() -> bool:
	"""检查音频游戏是否已完成"""
	var saved_game = SaveManager.get_save_game()
	if saved_game and saved_game.saved_data.size() > 0:
		var player_data = saved_game.saved_data[0]
		return player_data.audio_game_completed
	return false

func _on_left_pressed() -> void:
	var pos = audio_stream_player.get_playback_position()
	audio_stream_player.seek(clampf(pos - 10,0,audio_stream_player.stream.get_length()))

func _on_right_pressed() -> void:
	var pos = audio_stream_player.get_playback_position()
	audio_stream_player.seek(clampf(pos + 10,0,audio_stream_player.stream.get_length()))

func pause_logic() -> void:
	"""暂停所有音频播放器的交互逻辑（用于游戏进入序列）"""
	DebugHelper.log("[AudioPlayer] 暂停所有交互逻辑")
	
	# 断开所有信号连接
	if button.pressed.is_connected(_on_button_pressed):
		button.pressed.disconnect(_on_button_pressed)
	
	if left.pressed.is_connected(_on_left_pressed):
		left.pressed.disconnect(_on_left_pressed)
	
	if right.pressed.is_connected(_on_right_pressed):
		right.pressed.disconnect(_on_right_pressed)
	
	if music_slider.value_changed.is_connected(_on_slider_changed):
		music_slider.value_changed.disconnect(_on_slider_changed)
	
	if music_slider.drag_started.is_connected(_on_drag_started):
		music_slider.drag_started.disconnect(_on_drag_started)
	
	if music_slider.drag_ended.is_connected(_on_drag_ended):
		music_slider.drag_ended.disconnect(_on_drag_ended)
	
	if audio_stream_player.finished.is_connected(_on_finished):
		audio_stream_player.finished.disconnect(_on_finished)
	
	# 禁用所有交互控件
	button.disabled = true
	left.disabled = true
	right.disabled = true
	music_slider.editable = false
	
	DebugHelper.log("[AudioPlayer] 所有交互逻辑已暂停")

func _process(delta: float) -> void:
	# 更新播放进度
	if audio_stream_player.playing and not is_dragging:
		var pos = audio_stream_player.get_playback_position()
		music_slider.value = pos
		start_time.text = format_time(pos)
	
	# 旋转disc（使用角速度）
	if is_rotating:
		disc.pivot_offset = disc.size / 2
		disc.rotation_degrees += rotation_speed * delta
		# 保持角度在0-360范围内（可选，防止数值过大）
		if disc.rotation_degrees >= 360:
			disc.rotation_degrees -= 360

func _on_button_pressed() -> void:
	if audio_stream_player.playing:
		# 暂停播放和disc旋转
		audio_stream_player.stream_paused = true
		is_rotating = false
		button.icon = PAUSE
	else:
		# 开始/恢复播放和disc旋转
		if audio_stream_player.stream_paused:
			# 从暂停状态恢复
			audio_stream_player.stream_paused = false
		else:
			# 首次播放
			audio_stream_player.play()
		is_rotating = true
		button.icon = PLAYING    

func _on_slider_changed(value: float) -> void:
	start_time.text = format_time(value)

func _on_drag_started() -> void:
	is_dragging = true
	# 拖拽时暂停disc旋转
	is_rotating = false

func _on_drag_ended(_changed: bool) -> void:
	is_dragging = false
	# 拖拽结束后，跳转到新位置
	audio_stream_player.seek(music_slider.value)
	
	# 如果音频正在播放，恢复disc旋转（从当前角度继续）
	if audio_stream_player.playing:
		is_rotating = true    


func _on_finished() -> void:
	# 音频播放完成时停止disc旋转
	is_rotating = false
	button.icon = PAUSE
	music_slider.value = 0
	start_time.text = "0:00"

func format_time(seconds: float) -> String:
	var mins = int(seconds / 60)
	var secs = int(seconds) % 60
	var ms = int((seconds - int(seconds)) * 100)
	return "%d:%02d.%02d" % [mins, secs, ms]
