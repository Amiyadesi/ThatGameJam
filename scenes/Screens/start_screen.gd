extends Control
class_name StartScreen

# 开场对话场景 - 播放开场对话后进入主场景

const TRANSITION := preload("res://scenes/UI/TransitionScene.tscn")
const MAIN_SCENE_PATH = "res://scenes/Screens/fake_screen.tscn"
const ORIGINAL_VIEWPORT_SIZE = Vector2(1920, 1080)  # 原始视口大小

var dialogue_resource: DialogueResource
var current_dialogue_index: int = 0
var dialogue_titles: Array[String] = ["start"]  # 只播放开场对话
var has_completed_intro: bool = false

# 对话点节点（从场景中获取）
@onready var dialogue_point_1: Node2D = $DialoguePoint1  # Mio（右侧）
@onready var dialogue_point_2: Node2D = $DialoguePoint2  # Ichika（左侧）

func _ready() -> void:
	# 检查游戏是否已被破坏（IchikaVideo 结局）
	# 注意：编辑器模式下跳过检查，允许开发测试
	if not OS.has_feature("editor") and _check_game_corruption():
		print("[StartScreen] 游戏已被破坏，无法启动")
		_show_corruption_message()
		return
	
	# 检查是否已经完成过开场对话
	_check_intro_completion()
	
	if has_completed_intro:
		# 已完成开场，直接进入主场景
		get_tree().change_scene_to_file("res://scenes/Screens/fake_screen.tscn")
	else:
		# 首次进入，播放开场对话
		$AudioStreamPlayer.play()
		_setup_dialogue_points()
		_load_dialogue_for_current_language()
		_start_intro_dialogue()

func _check_intro_completion() -> void:
	"""检查是否已完成开场对话"""
	var saved_game = SaveManager.get_save_game()
	if saved_game != null:
		has_completed_intro = saved_game.intro_completed
	else:
		has_completed_intro = false

func _check_game_corruption() -> bool:
	"""检查游戏是否已被破坏（IchikaVideo 结局）"""
	var user_data_dir = OS.get_user_data_dir()
	
	# 只检查启动阻止文件
	var block_path = user_data_dir + "/.startup_blocked"
	if FileAccess.file_exists(block_path):
		print("[StartScreen] 检测到启动阻止文件: ", block_path)
		return true
	
	return false

func _show_corruption_message() -> void:
	"""显示游戏已被破坏的消息"""
	# 创建一个全屏黑色背景
	var bg = ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# 创建消息文本
	var message = Label.new()
	message.text = """游戏已结束 / Game Has Ended

这个游戏已经完成了它的使命。
This game has fulfilled its purpose.

请查看游戏目录中的 goodbye.txt 文件。
Please check the goodbye.txt file in the game directory.

感谢游玩。
Thank you for playing."""
	
	message.add_theme_font_size_override("font_size", 32)
	message.add_theme_color_override("font_color", Color.WHITE)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(message)
	
	# 3秒后退出游戏
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()

func _setup_dialogue_points() -> void:
	"""设置对话点位置和朝向（根据屏幕大小自适应）"""
	# 获取当前屏幕大小
	var current_screen_size = get_viewport_rect().size
	
	# 计算缩放比例
	var scale_ratio = current_screen_size / ORIGINAL_VIEWPORT_SIZE
	

	
	# 根据屏幕大小调整坐标
	dialogue_point_1.position *= scale_ratio
	dialogue_point_2.position *= scale_ratio
	
	# 设置朝向
	dialogue_point_1.scale.x = 1   # Mio朝右
	dialogue_point_2.scale.x = -1  # Ichika朝左（关键：这会让气球朝左）
	
	print("[StartScreen] 屏幕大小: %s, 缩放比例: %s" % [current_screen_size, scale_ratio])
	print("[StartScreen] 对话点1(Mio): 位置=%s, scale.x=%s" % [dialogue_point_1.position, dialogue_point_1.scale.x])
	print("[StartScreen] 对话点2(Ichika): 位置=%s, scale.x=%s" % [dialogue_point_2.position, dialogue_point_2.scale.x])

func _load_dialogue_for_current_language() -> void:
	"""根据当前语言加载对应的对话文件"""
	var current_locale = TranslationServer.get_locale()
	var dialogue_path = ""
	
	match current_locale:
		"zh_CN":
			dialogue_path = "res://dialogue/intro_zh_CN/intro.dialogue"
		"zh_HK":
			dialogue_path = "res://dialogue/intro_zh_HK/intro.dialogue"
		"ja":
			dialogue_path = "res://dialogue/intro_ja/intro.dialogue"
		"en":
			dialogue_path = "res://dialogue/intro_en/intro.dialogue"
		_:
			# 默认使用英文
			dialogue_path = "res://dialogue/intro_en/intro.dialogue"
	
	if ResourceLoader.exists(dialogue_path):
		dialogue_resource = load(dialogue_path)
		print("[StartScreen] 已加载对话文件: %s" % dialogue_path)
	else:
		DebugHelper.error("[StartScreen] 对话文件不存在: %s" % dialogue_path)

func _start_intro_dialogue() -> void:
	"""开始播放开场对话"""
	if dialogue_resource == null:
		DebugHelper.error("[StartScreen] 对话资源为空，跳过开场")
		_complete_intro()
		return
	
	current_dialogue_index = 0
	_play_next_dialogue()

func _play_next_dialogue() -> void:
	"""播放下一段对话"""
	if current_dialogue_index >= dialogue_titles.size():
		# 所有对话播放完毕
		_complete_intro()
		return
	
	var title = dialogue_titles[current_dialogue_index]
	print("[StartScreen] 播放对话: %s" % title)
	
	# 使用对话点作为说话者（固定位置）
	start_dialogue_multi_with_offsets(
		dialogue_resource,
		title,
		{
			"Mio": dialogue_point_2,      # Mio使用对话点1（右侧，scale.x=1）
			"Ichika": dialogue_point_1    # Ichika使用对话点2（左侧，scale.x=-1）
		},
		{
			"Mio": Vector2(0, -100),      # Mio气球在上方100像素
			"Ichika": Vector2(0, -100)    # Ichika气球在上方100像素
		},
		Vector2(0, -100)  # 默认偏移
	)
	
	# 注意：不要在这里等待，对话结束时会自动调用 _on_dialogue_ended

func start_dialogue_multi_with_offsets(
	dialogue_res: DialogueResource,
	title: String,
	speakers: Dictionary,
	offsets: Dictionary,
	default_offset: Vector2 = Vector2(0, -50),
	extra_game_states: Array = []
) -> void:
	"""
	启动对话，支持多个说话者，每个角色可以有不同的偏移量
	（从fake_screen.gd复制的方法）
	"""
	var balloon_scene = load("res://dialogue/balloon.tscn")
	var balloon = balloon_scene.instantiate()
	
	# 将气泡添加到场景树
	add_child(balloon)
	
	# 设置多说话者映射（带自定义偏移）
	if balloon.has_method("set_speaker_map_with_offsets"):
		balloon.set_speaker_map_with_offsets(speakers, offsets, default_offset)
	
	# 启动对话
	if balloon.has_method("start"):
		balloon.start(dialogue_res, title, extra_game_states)
	
	# 连接对话结束信号
	if balloon.has_signal("dialogue_ended"):
		balloon.dialogue_ended.connect(_on_dialogue_ended)
	
	print("[StartScreen] 启动多人对话（带自定义偏移）: %s, %d 个说话者, %d 个自定义偏移" % [title, speakers.size(), offsets.size()])

func _on_dialogue_ended(_resource: DialogueResource) -> void:
	"""对话结束回调"""
	print("[StartScreen] 对话 %d 结束" % current_dialogue_index)
	
	# 播放下一段对话
	current_dialogue_index += 1
	
	# 短暂延迟后播放下一段
	await get_tree().create_timer(0.5).timeout
	_play_next_dialogue()

func _complete_intro() -> void:
	"""完成开场对话，保存进度并进入主场景"""
	print("[StartScreen] 开场对话完成，保存进度")
	
	# 标记开场已完成
	SaveManager.update_save_field("intro_completed", true)
	
	# 短暂延迟后切换场景
	await get_tree().create_timer(1.0).timeout
	_go_to_main_scene()

func _go_to_main_scene() -> void:
	"""切换到主场景"""
	print("[StartScreen] 切换到主场景")
	var transition :Transition= TRANSITION.instantiate()
	transition.next_scene_path = MAIN_SCENE_PATH
	add_child(transition)
