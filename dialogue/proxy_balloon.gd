extends CanvasLayer
class_name ProxyBalloon

## 伪气球：主气球在子窗口中的镜像副本
## 用于解决子窗口遮挡主气球的问题
## 使用完整的 balloon.tscn 场景确保 100% 视觉一致性

var main_balloon: Balloon  # 主气球引用
var target_window: Window  # 此伪气球所在的窗口

# 节点引用（与主气球完全相同的结构）
@export var response_template: Node
@export var response_theme: Theme  # 响应按钮主题
@onready var talk_sound: AudioStreamPlayer = $TalkSound
@onready var balloon: ColorRect = $Balloon
@onready var margin: MarginContainer = $Balloon/Margin
@onready var character_label: RichTextLabel = %CharacterLabel
@onready var dialogue_label: DialogueLabel = %DialogueLabel
@onready var responses_menu: VBoxContainer = $Balloon/Margin/HBox/VBox/Responses
@onready var h_box: HBoxContainer = $Balloon/Margin/HBox
@onready var v_box: VBoxContainer = $Balloon/Margin/HBox/VBox
@onready var bg_texture: Panel = $Balloon/BGtexture

func _init():
	layer = 100  # 与主气球相同的层级
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup_proxy(main: Balloon, window: Window):
	"""设置伪气球的引用（在添加到场景树后调用）"""
	main_balloon = main
	target_window = window
	
	# 同步主题设置
	if main_balloon.response_theme:
		response_theme = main_balloon.response_theme
	
	DebugHelper.log("[ProxyBalloon] 设置伪气球引用: 主气球=%s, 目标窗口=%s" % [main, window.title if window else "无"])

func _ready():
	_setup_proxy_behavior()
	var window_title = target_window.title if target_window else "未知"
	DebugHelper.log("[ProxyBalloon] 在窗口中创建: %s" % window_title)

func _setup_proxy_behavior():
	"""设置伪气球的行为（输入转发等）"""
	# 检查信号是否已经连接，避免重复连接
	if not balloon.gui_input.is_connected(_on_balloon_gui_input):
		balloon.gui_input.connect(_on_balloon_gui_input)
	
	balloon.mouse_filter = Control.MOUSE_FILTER_STOP
	balloon.focus_mode = Control.FOCUS_ALL
	
	# 禁用音频（避免重复播放）
	if talk_sound:
		talk_sound.volume_db = -80  # 静音
	
	# 初始隐藏
	balloon.hide()

func sync_from_state(state: Dictionary):
	"""从主气球同步状态"""
	if not is_instance_valid(balloon):
		return
	
	# 转换坐标：从主窗口坐标转换到目标窗口坐标
	var local_pos = _convert_to_local_coords(state.position)
	balloon.position = local_pos
	balloon.size = state.size
	balloon.visible = state.visible
	
	# 同步对话内容 - 使用 visible_ratio 而不是直接设置 text
	if dialogue_label:
		# 只在文本改变时更新
		if dialogue_label.text != state.dialogue_text:
			dialogue_label.text = state.dialogue_text
		
		# 同步打字进度（使用主气球的 visible_ratio）
		if state.has("dialogue_visible_ratio"):
			dialogue_label.visible_ratio = state.dialogue_visible_ratio
		if state.has("dialogue_visible_characters"):
			dialogue_label.visible_characters = state.dialogue_visible_characters
	
	# 同步角色标签
	if character_label:
		character_label.text = state.character
		character_label.visible = state.character_visible
		if state.has("character_position"):
			character_label.position = state.character_position
	
	# 同步背景
	if bg_texture:
		bg_texture.size = state.bg_size
		bg_texture.pivot_offset = state.bg_pivot
		# 同步翻转方向
		if state.heading == Vector2.RIGHT:
			bg_texture.scale.x = 1
		else:
			bg_texture.scale.x = -1
	
	# 同步主题
	if state.has("response_theme") and state.response_theme:
		response_theme = state.response_theme
	
	# 同步响应选项
	_sync_responses(state.responses)

func _convert_to_local_coords(main_pos: Vector2) -> Vector2:
	"""将主窗口坐标转换为目标窗口的本地坐标"""
	if not target_window or not is_instance_valid(target_window):
		DebugHelper.log("[ProxyBalloon] 警告: 目标窗口无效")
		return main_pos
	
	var main_window = main_balloon.get_window()
	if not main_window or not is_instance_valid(main_window):
		DebugHelper.log("[ProxyBalloon] 警告: 主窗口无效")
		return main_pos
	
	# 获取两个窗口的屏幕位置
	var main_window_pos = Vector2(main_window.position)
	var target_window_pos = Vector2(target_window.position)
	
	# 转换：主窗口本地坐标 → 屏幕坐标 → 目标窗口本地坐标
	var screen_pos = main_pos + main_window_pos
	var local_pos = screen_pos - target_window_pos
	
	DebugHelper.log("[ProxyBalloon] 坐标转换: 主窗口位置=%s, 目标窗口位置=%s, 主气球位置=%s, 伪气球位置=%s" % [
		main_window_pos, target_window_pos, main_pos, local_pos
	])
	
	return local_pos

func _sync_responses(responses: Array):
	"""同步响应选项"""
	if not responses_menu:
		return
	
	# 清除现有响应（保留模板）
	for child in responses_menu.get_children():
		if child != response_template:
			child.queue_free()
	
	# 等待清理完成
	await get_tree().process_frame
	
	# 创建新响应
	for i in range(responses.size()):
		var response_data = responses[i]
		var item = response_template.duplicate()
		item.name = "Response%d" % i
		item.text = response_data.text
		item.visible = true
		item.mouse_filter = Control.MOUSE_FILTER_STOP
		item.focus_mode = Control.FOCUS_ALL
		
		# 应用响应主题
		if response_theme:
			item.theme = response_theme
		
		if not response_data.enabled:
			item.name += "Disallowed"
			item.modulate.a = 0.4
		
		# 连接信号
		item.gui_input.connect(_on_response_gui_input.bind(i))
		item.mouse_entered.connect(_on_response_mouse_entered.bind(item))
		
		responses_menu.add_child(item)
	
	DebugHelper.log("[ProxyBalloon] 同步了 %d 个响应选项" % responses.size())

func _on_balloon_gui_input(event: InputEvent):
	"""气球输入事件 - 转发到主气球"""
	if not main_balloon or not is_instance_valid(main_balloon):
		return
	
	DebugHelper.log("[ProxyBalloon] 接收到气球输入事件: %s" % event)
	
	# 转发点击事件
	if event is InputEventMouseButton and event.is_pressed() and event.button_index == 1:
		main_balloon._handle_proxy_click(self)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		main_balloon._handle_proxy_click(self)
		get_viewport().set_input_as_handled()

func _on_response_gui_input(event: InputEvent, index: int):
	"""响应选项输入 - 转发到主气球"""
	if not main_balloon or not is_instance_valid(main_balloon):
		return
	
	DebugHelper.log("[ProxyBalloon] 接收到响应输入事件: %s, 索引: %d" % [event, index])
	
	if event is InputEventMouseButton and event.is_pressed() and event.button_index == 1:
		main_balloon._handle_proxy_response(index, self)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact"):
		main_balloon._handle_proxy_response(index, self)
		get_viewport().set_input_as_handled()

func _on_response_mouse_entered(item: Control):
	"""响应选项鼠标悬停"""
	if "Disallowed" in item.name:
		return
	item.grab_focus()

func cleanup():
	"""清理资源"""
	DebugHelper.log("[ProxyBalloon] 清理伪气球")
	queue_free()


func _on_margin_resized() -> void:
	"""边距调整回调（从场景文件连接）"""
	# 伪气球不需要处理resize，由主气球控制
	pass


func _on_dialogue_label_spoke(_letter: String, _letter_index: int, _speed: float) -> void:
	"""对话标签说话回调（从场景文件连接）"""
	# 伪气球已经静音，不需要处理音频
	pass
