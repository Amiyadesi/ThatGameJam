extends Control
class_name Main

const ORIGINAL_VIEWPORT_SIZE = Vector2(1920, 1080)  # 原始视口大小

# 对话系统
var dialogue_resource: DialogueResource
var awakening_shown: bool = false
var mio_folder_shown: bool = false

@onready var foreground: Node2D = %Foreground
@onready var soft_ware_container: VFlowContainer = %SoftWareContainer
@onready var fake_soft_ware_6: Control = $FakeSoftWare6

func _ready() -> void:
	# 添加到 main_screen 组，供 explorer_state 查找
	add_to_group("main_screen")
	
	Global.main = self
	# 加载设置
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(Global.current_setting["MASTER"]))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("BGM"), linear_to_db(Global.current_setting["BGM"]))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(Global.current_setting["SFX"]))
	# 应用音频设置
	
	set_body_initailize_pos()
	
	# 加载对话资源
	_load_dialogue_for_current_language()
	
	# 等待 explorer_state 初始化完成
	await get_tree().process_frame
	await get_tree().process_frame
	
	# 主动调用桌面同步（确保首次进入时桌面文件正确显示）
	_force_sync_desktop()
	
	# 触发awakening对话（首次进入）
	call_deferred("_check_awakening_dialogue")

func _force_sync_desktop() -> void:
	"""强制同步桌面文件（首次进入时调用）"""
	var explorer_state = get_tree().get_first_node_in_group("explorer_state")
	if explorer_state and explorer_state.has_method("force_initial_sync"):
		explorer_state.force_initial_sync()
		DebugHelper.log("[FakeScreen] 已强制同步桌面文件")
	else:
		DebugHelper.log("[FakeScreen] 警告: 无法找到 explorer_state 或 force_initial_sync 方法")

func set_body_initailize_pos():
	# 获取当前屏幕大小
	var current_screen_size = get_viewport_rect().size
	
	# 计算缩放比例
	var scale_ratio = current_screen_size / ORIGINAL_VIEWPORT_SIZE
	
	for i in get_children():
		if i is PhysicsBody2D:
			i.position *= scale_ratio
	
	fake_soft_ware_6.position.y -= 130


func start_dialogue(
	_dlg_resource: DialogueResource,
	title: String,
	speaker: Node2D,
	anchor_offset: Vector2 = Vector2(0, -50),
	extra_game_states: Array = []
) -> void:
	"""
	启动对话，气泡会跟随说话者（单个说话者）
	
	参数:
	- dialogue_resource: 对话资源
	- title: 对话标题
	- speaker: 说话者节点（用于定位气泡，必须是Node2D）
	- anchor_offset: 相对于说话者的偏移量（默认在头顶上方50像素）
	- extra_game_states: 额外的游戏状态
	"""
	# 类型检查：确保speaker是Node2D
	if not (speaker is Node2D):
		DebugHelper.log("[FakeScreen] 错误: speaker必须是Node2D类型，当前类型: %s" % speaker.get_class())
		return
	
	var balloon_scene = load("res://dialogue/balloon.tscn")
	var balloon = balloon_scene.instantiate()
	
	# 将气泡添加到场景树
	add_child(balloon)
	
	# 设置气泡跟随说话者
	if balloon.has_method("set_follow_target"):
		balloon.set_follow_target(speaker, anchor_offset)
	
	# 启动对话
	if balloon.has_method("start"):
		balloon.start(dialogue_resource, title, extra_game_states)
	
	var speaker_name = "无" if speaker == null else str(speaker.name)
	DebugHelper.log("[FakeScreen] 启动对话: %s, 说话者: %s" % [title, speaker_name])


func start_dialogue_multi(
	dlg_resource: DialogueResource,
	title: String,
	speakers: Dictionary,
	anchor_offset: Vector2 = Vector2(0, -50),
	extra_game_states: Array = []
) -> void:
	"""
	启动对话，支持多个说话者（气泡会根据当前对话角色自动切换跟随目标）
	所有角色使用相同的偏移量
	
	参数:
	- dialogue_resource: 对话资源
	- title: 对话标题
	- speakers: 说话者映射 Dictionary，键为角色名，值为Node2D节点
	  例如: {"Anchor": player_node, "Lucien": npc1_node, "Creep": npc2_node}
	- anchor_offset: 相对于说话者的偏移量（默认在头顶上方50像素）
	- extra_game_states: 额外的游戏状态
	"""
	var balloon_scene = load("res://dialogue/balloon.tscn")
	var balloon = balloon_scene.instantiate()
	
	# 将气泡添加到场景树
	add_child(balloon)
	
	# 设置多说话者映射
	if balloon.has_method("set_speaker_map"):
		balloon.set_speaker_map(speakers, anchor_offset)
	
	# 启动对话
	if balloon.has_method("start"):
		balloon.start(dlg_resource, title, extra_game_states)
	
	DebugHelper.log("[FakeScreen] 启动多人对话: %s, %d 个说话者" % [title, speakers.size()])


func start_dialogue_multi_with_offsets(
	dlg_resource: DialogueResource,
	title: String,
	speakers: Dictionary,
	offsets: Dictionary,
	default_offset: Vector2 = Vector2(0, -50),
	extra_game_states: Array = []
) -> void:
	"""
	启动对话，支持多个说话者，每个角色可以有不同的偏移量
	
	参数:
	- dialogue_resource: 对话资源
	- title: 对话标题
	- speakers: 说话者映射 Dictionary，键为角色名，值为Node2D节点
	  例如: {"Anchor": player_node, "Lucien": npc1_node, "Creep": npc2_node}
	- offsets: 偏移量映射 Dictionary，键为角色名，值为Vector2偏移量
	  例如: {"Anchor": Vector2(0, -60), "Lucien": Vector2(20, -50), "Creep": Vector2(-20, -40)}
	- default_offset: 默认偏移量（如果某个角色没有指定偏移）
	- extra_game_states: 额外的游戏状态
	
	示例:
	fake_screen.start_dialogue_multi_with_offsets(
		dialogue_resource,
		"start",
		{
			"Anchor": player_node,
			"Lucien": npc1_node,
			"Creep": npc2_node
		},
		{
			"Anchor": Vector2(0, -60),    # 玩家气泡在头顶上方60像素
			"Lucien": Vector2(20, -50),   # Lucien气泡在右上方
			"Creep": Vector2(-20, -40)    # Creep气泡在左上方
		}
	)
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
		balloon.start(dlg_resource, title, extra_game_states)
	
	DebugHelper.log("[FakeScreen] 启动多人对话（带自定义偏移）: %s, %d 个说话者, %d 个自定义偏移" % [title, speakers.size(), offsets.size()])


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
			dialogue_path = "res://dialogue/intro_en/intro.dialogue"
	
	if ResourceLoader.exists(dialogue_path):
		dialogue_resource = load(dialogue_path)
		DebugHelper.log("[FakeScreen] 已加载对话文件: %s" % dialogue_path)

func _check_awakening_dialogue() -> void:
	"""检查是否需要触发awakening对话"""
	# 从存档检查是否已经显示过
	var saved_game = SaveManager.get_save_game()
	if saved_game:
		awakening_shown = saved_game.awakening_shown
		mio_folder_shown = saved_game.mio_folder_shown
	
	if not awakening_shown and dialogue_resource and Global.player:
		awakening_shown = true
		SaveManager.update_save_field("awakening_shown", true)
		_trigger_awakening_dialogue()

func _trigger_awakening_dialogue() -> void:
	"""触发awakening对话"""
	if not Global.player:
		return
	
	DebugHelper.log("[FakeScreen] 触发awakening对话")
	
	start_dialogue_multi_with_offsets(
		dialogue_resource,
		"awakening",
		{"Mio": Global.player},
		{"Mio": Vector2(0, -100)},
		Vector2(0, -100)
	)
	
	# 冻结玩家
	if Global.player.has_method("freeze"):
		Global.player.freeze()

func trigger_mio_folder_dialogue() -> void:
	"""触发mio_folder_open对话（由文件夹打开时调用）"""
	if mio_folder_shown or not dialogue_resource or not Global.player:
		return
	
	mio_folder_shown = true
	SaveManager.update_save_field("mio_folder_shown", true)
	
	DebugHelper.log("[FakeScreen] 触发mio_folder_open对话")
	
	start_dialogue_multi_with_offsets(
		dialogue_resource,
		"mio_folder_open",
		{"Mio": Global.player},
		{"Mio": Vector2(0, -100)},
		Vector2(0, -100)
	)
	
	# 冻结玩家
	if Global.player.has_method("freeze"):
		Global.player.freeze()
