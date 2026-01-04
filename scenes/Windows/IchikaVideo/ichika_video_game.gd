extends Control

# ========================================
# Ichika Video 对话系统 - 主控制脚本
# ========================================
# 类似逆转裁判的证据反驳系统
# 玩家需要在证言中找出矛盾，用正确的证据揭示真相

# 预加载 UI 预制场景
const TestimonyPanelScene = preload("res://scenes/Windows/IchikaVideo/TestimonyPanel.tscn")
const EvidencePanelScene = preload("res://scenes/Windows/IchikaVideo/EvidencePanel.tscn")

# 状态枚举
enum GameState {
	OPENING,           # 开场对话
	TESTIMONY,         # 证言阶段
	EVIDENCE_SELECT,   # 证据选择
	REFUTATION,        # 反驳阶段
	LOOP,              # 循环对话
	ENDING             # 结局
}

# ========================================
# 证据配置
# ========================================
const EVIDENCE_CONFIG = {
	"admin_password": {
		"name_key": "evidence_admin_password_name",
		"description": "Ichika and Mio stay together forever",
		"valid_testimonies": {
			"testimony_1": [3]  # 可以反驳证言1的第4句（索引3）
		}
	},
	"readme_heartbeat": {
		"name_key": "evidence_readme_heartbeat_name",
		"description_key": "evidence_readme_heartbeat_desc",
		"valid_testimonies": {
			"testimony_2": [2]  # 可以反驳证言2的第3句（索引2）
		}
	},
	"readme_dream": {
		"name_key": "evidence_readme_dream_name",
		"description_key": "evidence_readme_dream_desc",
		"valid_testimonies": {
			"testimony_3": [2, 4]  # 可以反驳证言3的第3句和第5句
		}
	}
}

# ========================================
# 证言配置
# ========================================
const TESTIMONY_CONFIG = {
	"testimony_1": {
		"next_testimony": "testimony_2",
		"refute_dialogue": "testimony_1_refute"
	},
	"testimony_2": {
		"next_testimony": "testimony_3",
		"refute_dialogue": "testimony_2_refute"
	},
	"testimony_3": {
		"next_testimony": "ending",
		"refute_dialogue": "testimony_3_refute"
	}
}

# ========================================
# 状态变量
# ========================================
var current_state: GameState = GameState.OPENING
var current_testimony: String = ""
var testimony_sentences: Array[String] = []
var selected_sentence_index: int = -1
var selected_evidence: String = ""

# 对话资源
var dialogue_resource: DialogueResource

# ========================================
# 节点引用
# ========================================
@onready var window: Window = get_window()
@onready var texture_rect: TextureRect = $TextureRect

# UI 组件（稍后创建）
var testimony_panel: Control = null
var evidence_panel: Control = null
var effect_layer: Control = null

# 对话锚点（Node2D，用于气泡跟随）
var mio_anchor: Node2D = null
var ichika_anchor: Node2D = null


# ========================================
# 对话系统接口（供对话文件调用）
# ========================================
func set_testimony_data(testimony_id: String, sentences: Array) -> void:
	"""从对话系统设置证言数据"""
	DebugHelper.log("[IchikaVideo] ========== 开始设置证言数据 ==========")
	DebugHelper.log("[IchikaVideo] 证言ID: %s" % testimony_id)
	DebugHelper.log("[IchikaVideo] 接收到的句子数组: %s" % str(sentences))
	
	current_testimony = testimony_id
	testimony_sentences.clear()
	for sentence in sentences:
		testimony_sentences.append(str(sentence))
	
	DebugHelper.log("[IchikaVideo] 设置完成 - 证言ID: %s, 句子数: %d" % [current_testimony, testimony_sentences.size()])
	DebugHelper.log("[IchikaVideo] 证言内容:")
	for i in range(testimony_sentences.size()):
		DebugHelper.log("[IchikaVideo]   %d. %s" % [i + 1, testimony_sentences[i]])
	DebugHelper.log("[IchikaVideo] ==========================================")

func set_texture(tex: Texture2D) -> void:
	texture_rect.texture = tex
# ========================================
# 初始化
# ========================================
func _ready() -> void:
	await get_parent().ready
	
	DebugHelper.log("[IchikaVideo] 初始化对话系统")
	
	# 获取窗口引用
	window = get_window()
	if not window or not is_instance_valid(window):
		DebugHelper.log("[IchikaVideo] 错误: 无法获取窗口引用")
		return
	
	# 设置 Global.current_player_window
	Global.current_player_window = window
	DebugHelper.log("[IchikaVideo] 已设置 Global.current_player_window")
	
	# 设置窗口全屏（但不锁定）
	_setup_window_size()
	
	# 加载对话资源
	_load_dialogue_for_current_language()
	
	# 创建 UI 组件
	_create_ui_components()
	
	# 等待玩家进入窗口后再开始对话
	_wait_for_player_entry()

func _process(_delta: float) -> void:
	# 更新 Mio 锚点位置（跟随玩家）
	_update_mio_anchor()

func _setup_window_size() -> void:
	"""设置窗口全屏大小（不锁定）"""
	if not window or not window is DefaultWindow:
		DebugHelper.log("[IchikaVideo] 警告: 窗口不是 DefaultWindow 类型")
		return
	
	# 获取主屏幕大小
	var screen_size = DisplayServer.screen_get_size()
	var screen_center = Vector2(screen_size) / 2.0
	
	# 调整窗口大小为全屏（主屏幕大小），中心点为屏幕中心
	window.resize(screen_size, screen_center)
	DebugHelper.log("[IchikaVideo] 窗口大小调整为全屏: %s，中心点: %s" % [screen_size, screen_center])
	
	# 设置窗口优先级
	window.priority = 100
	DebugHelper.log("[IchikaVideo] 窗口优先级设置为 100")

func _wait_for_player_entry() -> void:
	"""等待玩家进入窗口后再开始对话"""
	# 检查玩家是否已经在窗口内
	if _is_player_in_window():
		DebugHelper.log("[IchikaVideo] 玩家已在窗口内，立即开始对话")
		_lock_window_and_start()
		return
	
	# 等待玩家进入窗口
	DebugHelper.log("[IchikaVideo] 等待玩家进入窗口...")
	while not _is_player_in_window():
		await get_tree().create_timer(0.1).timeout
	
	DebugHelper.log("[IchikaVideo] 玩家已进入窗口，开始对话")
	_lock_window_and_start()

func _is_player_in_window() -> bool:
	"""检查玩家是否在窗口内"""
	if not Global.player or not is_instance_valid(Global.player):
		return false
	
	if not window or not is_instance_valid(window):
		return false
	
	# 获取玩家的窗口
	var player_window = Global.player.get_window()
	
	# 检查玩家是否在当前窗口内
	return player_window == window

func _lock_window_and_start() -> void:
	"""锁定窗口并开始对话"""
	if not window or not window is DefaultWindow:
		return
	
	# 锁定窗口（禁止穿越、退出、关闭）
	if window.has_method("set_window_locked"):
		window.set_window_locked(true)
		DebugHelper.log("[IchikaVideo] 窗口已锁定")
	
	# 锁定窗口大小调整
	window.lock_resize = true
	DebugHelper.log("[IchikaVideo] 窗口大小调整已锁定")
	
	# 开始对话
	start_dialogue()

func _load_dialogue_for_current_language() -> void:
	"""根据当前语言加载对应的对话文件"""
	var locale = TranslationServer.get_locale()
	var dialogue_path = ""
	
	match locale:
		"zh_CN":
			dialogue_path = "res://dialogue/ichika_video_zh_CN/ichika_video.dialogue"
		"zh_HK":
			dialogue_path = "res://dialogue/ichika_video_zh_HK/ichika_video.dialogue"
		"ja":
			dialogue_path = "res://dialogue/ichika_video_ja/ichika_video.dialogue"
		"en":
			dialogue_path = "res://dialogue/ichika_video_en/ichika_video.dialogue"
		_:
			dialogue_path = "res://dialogue/ichika_video_en/ichika_video.dialogue"
	
	if ResourceLoader.exists(dialogue_path):
		dialogue_resource = load(dialogue_path)
		DebugHelper.log("[IchikaVideo] 已加载对话文件: %s" % dialogue_path)
	else:
		DebugHelper.log("[IchikaVideo] 错误: 对话文件不存在: %s" % dialogue_path)

func _create_ui_components() -> void:
	"""创建 UI 组件"""
	# 创建效果层（用于显示反驳效果）
	effect_layer = Control.new()
	effect_layer.name = "EffectLayer"
	effect_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	effect_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect_layer.z_index = 1000
	add_child(effect_layer)
	
	# 创建对话锚点（Node2D，位于屏幕中央）
	_create_dialogue_anchors()
	
	# 实例化证言面板预制场景
	testimony_panel = TestimonyPanelScene.instantiate()
	testimony_panel.visible = false  # 初始隐藏
	testimony_panel.z_index = 1001   # 确保在最上层
	testimony_panel.mouse_filter = Control.MOUSE_FILTER_STOP  # 确保可以接收鼠标事件
	add_child(testimony_panel)
	DebugHelper.log("[IchikaVideo] 证言面板创建完成: visible=%s, z_index=%d" % [testimony_panel.visible, testimony_panel.z_index])
	
	# 实例化证据面板预制场景
	evidence_panel = EvidencePanelScene.instantiate()
	evidence_panel.visible = false  # 初始隐藏
	evidence_panel.z_index = 1002   # 确保在证言面板之上
	evidence_panel.mouse_filter = Control.MOUSE_FILTER_STOP  # 确保可以接收鼠标事件
	add_child(evidence_panel)
	DebugHelper.log("[IchikaVideo] 证据面板创建完成: visible=%s, z_index=%d" % [evidence_panel.visible, evidence_panel.z_index])
	
	# 连接信号
	_connect_ui_signals()
	
	DebugHelper.log("[IchikaVideo] UI 组件创建完成")

func _create_dialogue_anchors() -> void:
	"""创建对话锚点（Node2D，用于气泡跟随）"""
	# 获取屏幕尺寸
	var screen_size = DisplayServer.screen_get_size()
	
	# Ichika 锚点：屏幕中心
	ichika_anchor = Node2D.new()
	ichika_anchor.name = "IchikaAnchor"
	ichika_anchor.position = Vector2(screen_size.x / 2.0, screen_size.y / 2.0)
	add_child(ichika_anchor)
	
	# Mio 锚点：屏幕中心偏下，或跟随玩家
	mio_anchor = Node2D.new()
	mio_anchor.name = "MioAnchor"
	mio_anchor.position = Vector2(screen_size.x / 2.0, screen_size.y * 0.6)
	add_child(mio_anchor)
	
	DebugHelper.log("[IchikaVideo] 对话锚点创建完成: Ichika=%s, Mio=%s" % [ichika_anchor.position, mio_anchor.position])

func _update_mio_anchor() -> void:
	"""更新 Mio 锚点位置（跟随玩家）"""
	if mio_anchor == null or not is_instance_valid(mio_anchor):
		return
	
	# 如果玩家存在，跟随玩家
	if Global.player and is_instance_valid(Global.player):
		mio_anchor.global_position = Global.player.global_position
	# 否则保持在屏幕中心偏下

func _connect_ui_signals() -> void:
	"""连接预制场景中的信号"""
	# 证言面板信号
	var present_btn = testimony_panel.get_node("VBoxContainer/ButtonContainer/PresentButton")
	var cancel_btn = testimony_panel.get_node("VBoxContainer/ButtonContainer/CancelButton")
	present_btn.pressed.connect(_on_present_button_pressed)
	cancel_btn.pressed.connect(_on_cancel_button_pressed)
	
	# 证据面板信号
	var close_btn = evidence_panel.get_node("VBoxContainer/CloseButton")
	close_btn.pressed.connect(_on_evidence_close_button_pressed)
	
	# 证据项信号
	var evidence_container = evidence_panel.get_node("VBoxContainer/EvidenceContainer")
	var admin_password_item = evidence_container.get_node("AdminPasswordItem")
	var readme_heartbeat_item = evidence_container.get_node("ReadmeHeartbeatItem")
	var readme_dream_item = evidence_container.get_node("ReadmeDreamItem")
	
	admin_password_item.pressed.connect(_on_evidence_selected.bind("admin_password"))
	readme_heartbeat_item.pressed.connect(_on_evidence_selected.bind("readme_heartbeat"))
	readme_dream_item.pressed.connect(_on_evidence_selected.bind("readme_dream"))
	
	DebugHelper.log("[IchikaVideo] UI 信号连接完成")


# ========================================
# 对话系统（使用标准 balloon，类似 fake_screen.gd）
# ========================================
func start_dialogue() -> void:
	"""开始对话"""
	DebugHelper.log("[IchikaVideo] 开始对话")
	
	# 冻结玩家
	if Global.player and Global.player.has_method("freeze"):
		Global.player.freeze()
		DebugHelper.log("[IchikaVideo] 已冻结玩家")
	
	# 播放开场对话
	current_state = GameState.OPENING
	play_dialogue("opening")

func play_dialogue(dialogue_title: String) -> void:
	"""播放指定对话节点（使用标准 balloon）"""
	DebugHelper.log("[IchikaVideo] 播放对话: %s" % dialogue_title)
	
	if not dialogue_resource:
		DebugHelper.log("[IchikaVideo] 错误: 对话资源未加载")
		return
	
	# 使用标准 balloon（与 fake_screen.gd 相同的方式）
	var balloon_scene = load("res://dialogue/balloon.tscn")
	var balloon = balloon_scene.instantiate()
	
	# 将气泡添加到当前场景
	add_child(balloon)
	
	# 设置多说话者映射（带自定义偏移）
	if balloon.has_method("set_speaker_map_with_offsets"):
		balloon.set_speaker_map_with_offsets(
			{
				"Mio": mio_anchor,
				"Ichika": ichika_anchor
			},
			{
				"Mio": Vector2(0, -100),
				"Ichika": Vector2(0, -100)
			},
			Vector2(0, -100)
		)
	
	# 启动对话
	if balloon.has_method("start"):
		balloon.start(dialogue_resource, dialogue_title, [])
	
	# 连接对话结束信号（不使用await，避免阻塞）
	# 注意：dialogue_ended 信号会传入 DialogueResource 参数，我们需要忽略它
	balloon.dialogue_ended.connect(func(_resource): _handle_dialogue_ended(dialogue_title), CONNECT_ONE_SHOT)

func start_dialogue_multi_with_offsets(
	dlg_resource: DialogueResource,
	title: String,
	speakers: Dictionary,
	offsets: Dictionary,
	default_offset: Vector2 = Vector2(0, -100),
	extra_game_states: Array = []
) -> void:
	"""启动对话，支持多个说话者，每个角色可以有不同的偏移量（与 fake_screen.gd 相同）"""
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
	
	DebugHelper.log("[IchikaVideo] 启动多人对话（带自定义偏移）: %s, %d 个说话者" % [title, speakers.size()])

func _handle_dialogue_ended(dialogue_title: String) -> void:
	"""处理对话结束后的逻辑"""
	DebugHelper.log("[IchikaVideo] ========== 对话结束处理 ==========")
	DebugHelper.log("[IchikaVideo] 对话标题: %s" % dialogue_title)
	DebugHelper.log("[IchikaVideo] 当前证言ID: %s" % current_testimony)
	DebugHelper.log("[IchikaVideo] 当前证言句子数: %d" % testimony_sentences.size())
	
	match dialogue_title:
		"opening":
			# 开场对话结束，手动播放 testimony_1
			DebugHelper.log("[IchikaVideo] 开场对话结束，手动播放 testimony_1 对话")
			await get_tree().process_frame
			play_dialogue("testimony_1")
		
		"testimony_1":
			# testimony_1 对话结束，播放 probe_deeper
			DebugHelper.log("[IchikaVideo] testimony_1 对话结束，播放 probe_deeper")
			await get_tree().process_frame
			play_dialogue("probe_deeper")
		
		"probe_deeper":
			# probe_deeper 对话结束，显示证言面板
			DebugHelper.log("[IchikaVideo] probe_deeper 对话结束，准备显示证言面板")
			
			# 等待多帧，确保对话数据已设置
			await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().process_frame
			
			DebugHelper.log("[IchikaVideo] 等待后检查 - 当前证言ID: %s, 证言句子数: %d" % [current_testimony, testimony_sentences.size()])
			
			# 检查是否有证言数据，并且证言ID匹配
			if testimony_sentences.is_empty() or current_testimony != "testimony_1":
				DebugHelper.log("[IchikaVideo] 警告: 证言数据未就绪 (ID: %s, 期望: testimony_1, 句子数: %d)，开始等待..." % [current_testimony, testimony_sentences.size()])
				var wait_time = 0.0
				var max_wait = 2.0
				while (testimony_sentences.is_empty() or current_testimony != "testimony_1") and wait_time < max_wait:
					await get_tree().create_timer(0.1).timeout
					wait_time += 0.1
					DebugHelper.log("[IchikaVideo] 等待中... %.1f秒 / %.1f秒 (ID: %s, 句子数: %d)" % [wait_time, max_wait, current_testimony, testimony_sentences.size()])
				
				DebugHelper.log("[IchikaVideo] 等待结束 - 证言ID: %s, 证言句子数: %d" % [current_testimony, testimony_sentences.size()])
			
			# 显示证言面板
			if not testimony_sentences.is_empty() and current_testimony == "testimony_1":
				DebugHelper.log("[IchikaVideo] 证言数据已就绪，显示证言面板")
				show_testimony("testimony_1")
			else:
				DebugHelper.log("[IchikaVideo] 错误: 等待超时，证言数据仍未就绪！(ID: %s, 期望: testimony_1, 句子数: %d)" % [current_testimony, testimony_sentences.size()])
		
		"testimony_2", "testimony_3":
			# 证言对话结束，显示证言面板
			DebugHelper.log("[IchikaVideo] 证言对话 %s 结束，准备显示证言面板" % dialogue_title)
			
			# 等待多帧，确保对话数据已设置（对话系统的 do 命令可能需要时间）
			await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().process_frame
			
			DebugHelper.log("[IchikaVideo] 等待后检查 - 当前证言ID: %s, 证言句子数: %d" % [current_testimony, testimony_sentences.size()])
			
			# 检查是否有证言数据，并且证言ID匹配
			if testimony_sentences.is_empty() or current_testimony != dialogue_title:
				DebugHelper.log("[IchikaVideo] 警告: 证言数据未就绪 (ID: %s, 期望: %s, 句子数: %d)，开始等待..." % [current_testimony, dialogue_title, testimony_sentences.size()])
				var wait_time = 0.0
				var max_wait = 2.0
				while (testimony_sentences.is_empty() or current_testimony != dialogue_title) and wait_time < max_wait:
					await get_tree().create_timer(0.1).timeout
					wait_time += 0.1
					DebugHelper.log("[IchikaVideo] 等待中... %.1f秒 / %.1f秒 (ID: %s, 句子数: %d)" % [wait_time, max_wait, current_testimony, testimony_sentences.size()])
				
				DebugHelper.log("[IchikaVideo] 等待结束 - 证言ID: %s, 证言句子数: %d" % [current_testimony, testimony_sentences.size()])
			
			# 显示证言面板
			if not testimony_sentences.is_empty() and current_testimony == dialogue_title:
				DebugHelper.log("[IchikaVideo] 证言数据已就绪，显示证言面板")
				show_testimony(dialogue_title)
			else:
				DebugHelper.log("[IchikaVideo] 错误: 等待超时，证言数据仍未就绪！(ID: %s, 期望: %s, 句子数: %d)" % [current_testimony, dialogue_title, testimony_sentences.size()])
		
		"testimony_1_refute":
			# testimony_1 反驳对话结束，手动播放 testimony_2
			DebugHelper.log("[IchikaVideo] testimony_1 反驳对话结束，手动播放 testimony_2")
			await get_tree().process_frame
			play_dialogue("testimony_2")
		
		"testimony_2_refute":
			# testimony_2 反驳对话结束，手动播放 testimony_3
			DebugHelper.log("[IchikaVideo] testimony_2 反驳对话结束，手动播放 testimony_3")
			await get_tree().process_frame
			play_dialogue("testimony_3")
		
		"testimony_3_refute":
			# testimony_3 反驳对话结束，手动播放 ending
			DebugHelper.log("[IchikaVideo] testimony_3 反驳对话结束，手动播放 ending")
			await get_tree().process_frame
			play_dialogue("ending")
		
		"loop_dialogue":
			# 循环对话结束，手动播放 loop_transition
			DebugHelper.log("[IchikaVideo] 循环对话结束，手动播放 loop_transition")
			await get_tree().process_frame
			play_dialogue("loop_transition")
		
		"loop_transition":
			# 过渡对话结束，重新显示当前证言
			DebugHelper.log("[IchikaVideo] 过渡对话结束，重新显示证言: %s" % current_testimony)
			await get_tree().process_frame
			show_testimony(current_testimony)
		
		"ending":
			# 结局对话结束，播放最终结局（对话文件中有自动跳转到 final_ending）
			play_final_ending()
			
			DebugHelper.log("[IchikaVideo] 结局对话结束，等待自动跳转到 final_ending")
		
		"final_ending":
			# 最终结局对话结束
			DebugHelper.log("[IchikaVideo] 最终结局对话结束")
	
	DebugHelper.log("[IchikaVideo] ==========================================")

func advance_to_next_testimony() -> void:
	"""进入下一个证言阶段（已废弃，改为在 _handle_dialogue_ended 中手动控制）"""
	DebugHelper.log("[IchikaVideo] 警告: advance_to_next_testimony 已废弃，不应该被调用")
	pass


# ========================================
# 证言系统
# ========================================
func show_testimony(testimony_id: String) -> void:
	"""显示证言"""
	DebugHelper.log("[IchikaVideo] ========== 显示证言 ==========")
	DebugHelper.log("[IchikaVideo] 证言ID: %s" % testimony_id)
	DebugHelper.log("[IchikaVideo] 证言句子数: %d" % testimony_sentences.size())
	
	current_testimony = testimony_id
	current_state = GameState.TESTIMONY
	
	if testimony_sentences.is_empty():
		DebugHelper.log("[IchikaVideo] 错误: 证言句子为空")
		return
	
	# 检查 testimony_panel 是否有效
	if not testimony_panel or not is_instance_valid(testimony_panel):
		DebugHelper.log("[IchikaVideo] 错误: testimony_panel 无效")
		return
	
	DebugHelper.log("[IchikaVideo] testimony_panel 有效，开始设置")
	DebugHelper.log("[IchikaVideo] testimony_panel 初始 visible: %s" % testimony_panel.visible)
	DebugHelper.log("[IchikaVideo] testimony_panel 初始 z_index: %d" % testimony_panel.z_index)
	DebugHelper.log("[IchikaVideo] testimony_panel 初始 position: %s" % testimony_panel.position)
	DebugHelper.log("[IchikaVideo] testimony_panel 初始 size: %s" % testimony_panel.size)
	
	# 清空句子容器
	var sentences_container = testimony_panel.get_node("VBoxContainer/SentencesContainer")
	if not sentences_container:
		DebugHelper.log("[IchikaVideo] 错误: 找不到 SentencesContainer")
		return
	
	DebugHelper.log("[IchikaVideo] 清空句子容器，当前子节点数: %d" % sentences_container.get_child_count())
	for child in sentences_container.get_children():
		child.queue_free()
	
	# 创建句子按钮
	DebugHelper.log("[IchikaVideo] 开始创建句子按钮")
	for i in range(testimony_sentences.size()):
		var sentence_btn = Button.new()
		sentence_btn.name = "Sentence_%d" % i
		sentence_btn.text = "%d. %s" % [i + 1, testimony_sentences[i]]
		sentence_btn.custom_minimum_size = Vector2(700, 60)
		sentence_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sentence_btn.pressed.connect(_on_sentence_selected.bind(i))
		sentences_container.add_child(sentence_btn)
		DebugHelper.log("[IchikaVideo] 创建按钮 %d: %s" % [i, sentence_btn.text])
	
	DebugHelper.log("[IchikaVideo] 句子按钮创建完成，容器子节点数: %d" % sentences_container.get_child_count())
	
	# 设置面板 z_index 确保在最上层
	testimony_panel.z_index = 1001
	DebugHelper.log("[IchikaVideo] 设置 z_index 为 1001")
	
	# 显示证言面板
	testimony_panel.visible = true
	DebugHelper.log("[IchikaVideo] 设置 visible = true")
	
	# 等待一帧，确保 UI 更新
	await get_tree().process_frame
	
	DebugHelper.log("[IchikaVideo] 等待一帧后检查:")
	DebugHelper.log("[IchikaVideo] testimony_panel visible: %s" % testimony_panel.visible)
	DebugHelper.log("[IchikaVideo] testimony_panel z_index: %d" % testimony_panel.z_index)
	DebugHelper.log("[IchikaVideo] testimony_panel position: %s" % testimony_panel.position)
	DebugHelper.log("[IchikaVideo] testimony_panel size: %s" % testimony_panel.size)
	DebugHelper.log("[IchikaVideo] testimony_panel global_position: %s" % testimony_panel.global_position)
	DebugHelper.log("[IchikaVideo] 句子容器子节点数: %d" % sentences_container.get_child_count())
	
	# 重置选择状态
	selected_sentence_index = -1
	clear_highlight()
	
	DebugHelper.log("[IchikaVideo] 证言面板已显示，共 %d 句" % testimony_sentences.size())
	DebugHelper.log("[IchikaVideo] ==========================================")


func select_sentence(index: int) -> void:
	"""选择句子"""
	if index < 0 or index >= testimony_sentences.size():
		DebugHelper.log("[IchikaVideo] 错误: 句子索引越界: %d" % index)
		return
	
	selected_sentence_index = index
	DebugHelper.log("[IchikaVideo] 选择句子: %d" % index)
	highlight_sentence(index)

func highlight_sentence(index: int) -> void:
	"""高亮句子"""
	if not testimony_panel or not is_instance_valid(testimony_panel):
		DebugHelper.log("[IchikaVideo] 错误: testimony_panel 无效")
		return
	
	var sentences_container = testimony_panel.get_node("VBoxContainer/SentencesContainer")
	if not sentences_container:
		DebugHelper.log("[IchikaVideo] 错误: 找不到 SentencesContainer")
		return
	
	# 先清除所有高亮
	for child in sentences_container.get_children():
		if child is Button:
			child.modulate = Color.WHITE
	
	# 高亮指定句子（使用索引而不是名称）
	if index >= 0 and index < sentences_container.get_child_count():
		var sentence_btn = sentences_container.get_child(index)
		if sentence_btn and is_instance_valid(sentence_btn) and sentence_btn is Button:
			sentence_btn.modulate = Color.YELLOW
			DebugHelper.log("[IchikaVideo] 高亮句子: %d" % index)
		else:
			DebugHelper.log("[IchikaVideo] 错误: 句子按钮无效或不是 Button 类型")
	else:
		DebugHelper.log("[IchikaVideo] 错误: 句子索引越界: %d (总数: %d)" % [index, sentences_container.get_child_count()])

func clear_highlight() -> void:
	"""清除高亮"""
	if not testimony_panel or not is_instance_valid(testimony_panel):
		return
	
	var sentences_container = testimony_panel.get_node("VBoxContainer/SentencesContainer")
	if not sentences_container:
		return
	
	for child in sentences_container.get_children():
		if child is Button and is_instance_valid(child):
			child.modulate = Color.WHITE

func _on_sentence_selected(index: int) -> void:
	"""句子被选中"""
	select_sentence(index)

func _on_present_button_pressed() -> void:
	"""出示证据按钮被按下"""
	if selected_sentence_index < 0:
		DebugHelper.log("[IchikaVideo] 请先选择一个句子")
		return
	
	DebugHelper.log("[IchikaVideo] 出示证据按钮被按下")
	testimony_panel.visible = false
	show_evidence_list()

func _on_cancel_button_pressed() -> void:
	"""取消选择按钮被按下"""
	DebugHelper.log("[IchikaVideo] 取消选择")
	selected_sentence_index = -1
	clear_highlight()


# ========================================
# 证据系统
# ========================================
func show_evidence_list() -> void:
	"""显示证据列表"""
	DebugHelper.log("[IchikaVideo] 显示证据列表")
	current_state = GameState.EVIDENCE_SELECT
	evidence_panel.visible = true

func hide_evidence_list() -> void:
	"""隐藏证据列表"""
	DebugHelper.log("[IchikaVideo] 隐藏证据列表")
	evidence_panel.visible = false
	testimony_panel.visible = true
	current_state = GameState.TESTIMONY

func select_evidence(evidence_id: String) -> void:
	"""选择证据"""
	DebugHelper.log("[IchikaVideo] 选择证据: %s" % evidence_id)
	selected_evidence = evidence_id

func present_evidence(evidence_id: String) -> void:
	"""出示证据"""
	DebugHelper.log("[IchikaVideo] 出示证据: %s 对句子 %d" % [evidence_id, selected_sentence_index])
	
	hide_evidence_list()
	testimony_panel.visible = false
	
	var is_correct = check_contradiction(evidence_id, selected_sentence_index)
	
	if is_correct:
		DebugHelper.log("[IchikaVideo] 反驳成功！")
		play_refutation_success()
	else:
		DebugHelper.log("[IchikaVideo] 反驳失败")
		play_refutation_failed()

func _on_evidence_selected(evidence_id: String) -> void:
	"""证据被选中"""
	select_evidence(evidence_id)
	present_evidence(evidence_id)

func _on_evidence_close_button_pressed() -> void:
	"""证据面板关闭按钮被按下"""
	hide_evidence_list()


# ========================================
# 反驳逻辑
# ========================================
func check_contradiction(evidence_id: String, sentence_index: int) -> bool:
	"""检查证据是否与证言矛盾匹配"""
	var evidence_data = EVIDENCE_CONFIG.get(evidence_id)
	if not evidence_data:
		DebugHelper.log("[IchikaVideo] 错误: 无法找到证据: %s" % evidence_id)
		return false
	
	var valid_testimonies = evidence_data.get("valid_testimonies", {})
	if not valid_testimonies.has(current_testimony):
		DebugHelper.log("[IchikaVideo] 证据 %s 不能反驳证言 %s" % [evidence_id, current_testimony])
		return false
	
	var valid_sentences = valid_testimonies[current_testimony]
	var is_valid = sentence_index in valid_sentences
	
	DebugHelper.log("[IchikaVideo] 证据检查: %s, 句子: %d, 结果: %s" % [evidence_id, sentence_index, is_valid])
	return is_valid

func play_refutation_success() -> void:
	"""播放反驳成功效果"""
	DebugHelper.log("[IchikaVideo] 播放反驳成功效果")
	
	current_state = GameState.REFUTATION
	_play_flash_effect(Color.WHITE, 0.8)
	_show_center_text(tr("IchikaVideo_RefutationSuccess"), Color.YELLOW)
	
	await get_tree().create_timer(1.5).timeout
	
	var testimony_data = TESTIMONY_CONFIG.get(current_testimony)
	if testimony_data:
		var refute_dialogue = testimony_data["refute_dialogue"]
		play_dialogue(refute_dialogue)

func play_refutation_failed() -> void:
	"""播放反驳失败效果"""
	DebugHelper.log("[IchikaVideo] 播放反驳失败效果")
	
	current_state = GameState.LOOP
	_play_darken_effect()
	_show_center_text(tr("IchikaVideo_RefutationFailed"), Color.RED)
	
	await get_tree().create_timer(1.5).timeout
	play_loop_dialogue()

func _play_flash_effect(color: Color, intensity: float) -> void:
	"""播放闪光效果"""
	var flash = ColorRect.new()
	flash.color = color
	flash.modulate.a = 0.0
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	effect_layer.add_child(flash)
	
	var tween = create_tween()
	tween.tween_property(flash, "modulate:a", intensity, 0.1)
	tween.tween_property(flash, "modulate:a", 0.0, 0.3)
	tween.tween_callback(flash.queue_free)

func _play_darken_effect() -> void:
	"""播放变暗效果"""
	var overlay = ColorRect.new()
	overlay.color = Color.BLACK
	overlay.modulate.a = 0.0
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	effect_layer.add_child(overlay)
	
	var tween = create_tween()
	tween.tween_property(overlay, "modulate:a", 0.3, 0.2)
	tween.tween_property(overlay, "modulate:a", 0.0, 0.3)
	tween.tween_callback(overlay.queue_free)

func _show_center_text(text: String, color: Color, font_size: int = 64) -> void:
	"""显示屏幕中央文字"""
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	effect_layer.add_child(label)
	
	var tween = create_tween()
	tween.tween_property(label, "modulate:a", 0.0, 1.0).set_delay(1.0)
	tween.tween_callback(label.queue_free)


# ========================================
# 循环对话机制
# ========================================
func play_loop_dialogue() -> void:
	"""播放循环对话"""
	DebugHelper.log("[IchikaVideo] 播放循环对话")
	play_dialogue("loop_dialogue")


# ========================================
# 结局逻辑
# ========================================
func play_final_ending() -> void:
	"""播放最终结局并自毁游戏"""
	DebugHelper.log("[IchikaVideo] 播放最终结局")
	
	current_state = GameState.ENDING
	_show_center_text("深入追究 / Probe Deeper", Color.WHITE, 60)
	
	await get_tree().create_timer(3.0).timeout
	
	# 解冻玩家
	if Global.player and Global.player.has_method("set_paused"):
		Global.player.set_paused(false)
		DebugHelper.log("[IchikaVideo] 已解冻玩家")
	
	# 解锁窗口
	if window and window is DefaultWindow:
		if window.has_method("set_window_locked"):
			window.set_window_locked(false)
			DebugHelper.log("[IchikaVideo] 窗口已解锁")
	
	# 触发游戏结局事件
	if GameEvents.has_signal("game_ending_triggered"):
		GameEvents.emit_signal("game_ending_triggered")
		DebugHelper.log("[IchikaVideo] 已触发游戏结局事件")
	
	# 等待一下，让玩家看到结局文字
	await get_tree().create_timer(2.0).timeout
	
	# 自毁游戏
	_self_destruct()
	
	DebugHelper.log("[IchikaVideo] 对话系统完成")

func _self_destruct() -> void:
	"""自毁游戏"""
	print("[IchikaVideo] ========== 开始自毁程序 ==========")
	
	# 检查是否在编辑器中运行
	if OS.has_feature("editor"):
		print("[IchikaVideo] 检测到编辑器模式")
		# 在编辑器中，删除存档
		_delete_save_files()
		
		# 显示提示信息
		_show_center_text("存档已删除 / Save Deleted", Color.RED)
		
		# 使用 call_deferred 延迟退出，确保消息显示
		get_tree().create_timer(2.0).timeout.connect(func():
			print("[IchikaVideo] 编辑器模式：准备退出")
			get_tree().quit()
		)
	else:
		print("[IchikaVideo] 检测到独立运行模式")
		
		# 显示提示信息
		_show_center_text("游戏即将自毁 / Game Self-Destructing", Color.RED, 60)
		
		# 删除存档
		_delete_save_files()
		
		# 创建彩蛋文本文件
		_create_easter_egg_file()
		
		# 破坏游戏文件，让游戏无法再次启动
		_corrupt_game_files()
		
		# 使用 call_deferred 延迟退出，确保文件操作完成
		get_tree().create_timer(2.0).timeout.connect(func():
			print("[IchikaVideo] 独立模式：准备退出")
			print("[IchikaVideo] ========== 自毁程序完成 ==========")
			get_tree().quit()
		)

func _delete_save_files() -> void:
	"""删除存档文件"""
	# 获取用户数据目录的绝对路径
	var user_data_dir = OS.get_user_data_dir()
	var save_file_path = user_data_dir + "/savegame.tres"
	var settings_file_path = user_data_dir + "/saveset.data"
	
	print("[IchikaVideo] 用户数据目录: ", user_data_dir)
	print("[IchikaVideo] 尝试删除存档文件: ", save_file_path)
	print("[IchikaVideo] 尝试删除设置文件: ", settings_file_path)
	
	# 删除存档文件
	if FileAccess.file_exists(save_file_path):
		var err = DirAccess.remove_absolute(save_file_path)
		if err == OK:
			print("[IchikaVideo] ✓ 存档文件已删除: ", save_file_path)
		else:
			print("[IchikaVideo] ✗ 删除存档文件失败: ", save_file_path, " 错误码: ", err)
	else:
		print("[IchikaVideo] 存档文件不存在: ", save_file_path)
	
	# 删除设置文件
	if FileAccess.file_exists(settings_file_path):
		var err = DirAccess.remove_absolute(settings_file_path)
		if err == OK:
			print("[IchikaVideo] ✓ 设置文件已删除: ", settings_file_path)
		else:
			print("[IchikaVideo] ✗ 删除设置文件失败: ", settings_file_path, " 错误码: ", err)
	else:
		print("[IchikaVideo] 设置文件不存在: ", settings_file_path)
	
	print("[IchikaVideo] 存档删除流程完成")

func _create_easter_egg_file() -> void:
	"""创建彩蛋文本文件"""
	var executable_path = OS.get_executable_path()
	var game_dir = executable_path.get_base_dir()
	var easter_egg_path = game_dir + "/goodbye.txt"
	
	print("[IchikaVideo] 游戏目录: ", game_dir)
	print("[IchikaVideo] 彩蛋文件路径: ", easter_egg_path)
	
	# 彩蛋文本内容
	var easter_egg_content = """致找到这封信的你：

如果你看到这个文件，说明游戏已经结束了。

这个故事，讲的是关于失去与放手的故事。
一花用三年时间，在数字世界里重建了她最爱的姐姐。
但她心里其实一直都知道——那只是一个影子，一个永远不会醒来的梦。

有时候，我们会为了留住某个人，而把自己困在过去。
但真正的爱，不是占有，而是放手。
让逝去的人安息，让活着的人继续前行。

谢谢你陪伴一花和澪走完这段旅程。
希望你在现实中，也能珍惜身边的人。

——游戏制作者

P.S. 这个文件是游戏自毁后留下的唯一痕迹。
就像记忆一样，有些东西会消失，但有些东西会永远留下。
"""
	
	var file = FileAccess.open(easter_egg_path, FileAccess.WRITE)
	if file:
		file.store_string(easter_egg_content)
		file.close()
		print("[IchikaVideo] ✓ 彩蛋文件已创建: ", easter_egg_path)
	else:
		var error = FileAccess.get_open_error()
		print("[IchikaVideo] ✗ 无法创建彩蛋文件，错误码: ", error)

func _corrupt_game_files() -> void:
	"""破坏游戏文件，让游戏无法再次启动"""
	print("[IchikaVideo] 开始破坏游戏文件...")
	
	var user_data_dir = OS.get_user_data_dir()
	
	# 只创建启动阻止文件（在用户数据目录）
	var block_path = user_data_dir + "/.startup_blocked"
	var block_file = FileAccess.open(block_path, FileAccess.WRITE)
	if block_file:
		block_file.store_string("Game startup has been blocked by the ending sequence.")
		block_file.close()
		print("[IchikaVideo] ✓ 已创建启动阻止文件: ", block_path)
	else:
		print("[IchikaVideo] ✗ 无法创建启动阻止文件，错误码: ", FileAccess.get_open_error())
	
	print("[IchikaVideo] 游戏文件破坏流程完成")
