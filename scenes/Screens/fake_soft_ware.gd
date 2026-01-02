@tool
extends Control

@export var open_window:PackedScene
@export var icon:Texture2D
@export var text:String
@export var can_spawn_muti:bool
@export var start_in_recycle_bin: bool = false
@export var max_double_click_time: float = 300
@export var use_single_click: bool = false

@onready var color_rect: ColorRect = $ColorRect
@onready var label: Label = $VBoxContainer/Label
@onready var texture_rect: TextureRect = $VBoxContainer/TextureRect


var current_windows :Array[DefaultWindow]= []
var last_click_time: float = 0.0
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mouse_entered.connect(color_rect.show)
	mouse_exited.connect(color_rect.hide)
	if icon != null:
		texture_rect.texture = icon
	if text != "":
		# 使用翻译后的文本
		label.text = tr(text)
	
	# 连接语言切换信号（TranslationServer没有translation_changed信号，使用locale_changed）
	# 注意：TranslationServer.locale_changed 信号在语言切换时会自动触发 tr() 更新
	# 这里手动连接以确保图标文本也更新
	if TranslationServer.has_signal("locale_changed"):
		if not TranslationServer.is_connected("locale_changed", Callable(self, "_on_translation_changed")):
			TranslationServer.connect("locale_changed", Callable(self, "_on_translation_changed"))
	
	# 初始化回收站特殊功能
	if start_in_recycle_bin:
		call_deferred("_init_recycle_bin_features")

func _on_translation_changed() -> void:
	"""语言切换时更新文本"""
	if text != "":
		label.text = tr(text)
	DebugHelper.log("[FakeSoftWare] 语言切换，更新文本: %s" % label.text)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		if icon != null:
			texture_rect.texture = icon
		if text != "":
			# 使用翻译后的文本
			label.text = tr(text)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT && event.is_pressed():
		if use_single_click:
			# 单击，生成窗口
			if can_spawn_muti or current_windows.is_empty():
				spawn_window()
		else:
			var current_time = Time.get_ticks_msec()
			if current_time - last_click_time < max_double_click_time:
				# 双击，生成窗口
				if can_spawn_muti or current_windows.is_empty():
					spawn_window()
				last_click_time = 0.0  # 重置
			else:
				last_click_time = current_time

func spawn_window() -> void:
	var window :DefaultWindow= open_window.instantiate()
	window.spawner = self
	current_windows.append(window)
	window.close_requested.connect(current_windows.erase.bind(window))
	# 额外确保队列释放也能清空引用（例如达到进入次数限制由管理器直接销毁）
	window.tree_exited.connect(_on_window_freed.bind(window))
	
	# 如果是回收站窗口，连接关闭信号来检测玩家死亡
	if start_in_recycle_bin:
		window.close_requested.connect(_on_recycle_bin_window_closing.bind(window))
	
	# 注册到窗口管理器下
	var mgr = get_tree().get_first_node_in_group("window_manager")
	if mgr != null and mgr.has_method("add_managed_window"):
		mgr.add_managed_window(window)
	else:
		add_child(window)
	
	# 延迟设置窗口标题和图标，确保在 _ready() 之后执行
	# 这样假标题才能正确更新
	call_deferred("_setup_window_title_icon", window)
	
	# 设置文件管理器初始状态（若是该类型）
	var ctrl: Control = window.get_node_or_null("Control")
	if ctrl != null and ctrl.has_method("set_recycle_bin_state"):
		ctrl.set_recycle_bin_state(start_in_recycle_bin)
	
	# 如果是从 Screen 文件夹打开的文件夹，导航到指定位置
	if has_meta("folder_path"):
		var folder_path = get_meta("folder_path")
		# 需要找到 FolderManager 来调用 navigate_to
		if ctrl:
			# 延迟导航，等待文件管理器初始化完成
			call_deferred("_navigate_to_folder", ctrl, folder_path)
	
	# 如果是从 Screen 文件夹打开的文件，设置文件内容
	elif has_meta("file_resource"):
		var file_res = get_meta("file_resource")
		var file_path = get_meta("file_path")
		call_deferred("_setup_file_window", window, file_res, file_path)

func _setup_window_title_icon(window: DefaultWindow) -> void:
	"""延迟设置窗口标题和图标"""
	if not is_instance_valid(window):
		return
	
	var _debug_console = get_tree().get_first_node_in_group("debug_console")
	
	# 设置窗口图标和标题
	# 如果是回收站，使用回收站的标题和图标
	if start_in_recycle_bin:
		var recycle_title = tr("回收站")
		var recycle_icon_tex = icon if icon else load("res://assets/icon/RecycleBin.png")
		
		# 使用新的方法同时设置标题和图标
		if window.has_method("set_window_title_and_icon"):
			window.set_window_title_and_icon(recycle_title, recycle_icon_tex)
		else:
			# 回退方案
			window.title = recycle_title
			window.icon = recycle_icon_tex
			if window.has_method("set_window_icon"):
				window.set_window_icon(recycle_icon_tex)
		
		if _debug_console:
			_debug_console.add_info("[FakeSoftWare] Set recycle bin window title and icon")
			_debug_console.add_info("[FakeSoftWare] Title: " + recycle_title)
	else:
		# 普通窗口：使用图标的 text 和 icon 属性（翻译后）
		var window_title = tr(text).get_basename()
		# 使用新的方法同时设置标题和图标
		if window.has_method("set_window_title_and_icon"):
			window.set_window_title_and_icon(window_title, icon)
		else:
			# 回退方案
			window.title = window_title
			window.icon = icon
			if window.has_method("set_window_icon"):
				window.set_window_icon(icon)
		
		if _debug_console:
			_debug_console.add_info("[FakeSoftWare] Set window title and icon")
			_debug_console.add_info("[FakeSoftWare] Title: " + window_title)
			_debug_console.add_info("[FakeSoftWare] Has icon: " + str(icon != null))

func _navigate_to_folder(ctrl: Control, folder_path: String) -> void:
	"""导航到指定文件夹"""
	if not is_instance_valid(ctrl):
		return
	
	var debug_console = get_tree().get_first_node_in_group("debug_console")
	
	# 查找 FolderManager（在 Tabs/FolderManager 路径下）
	var tabs = ctrl.get_node_or_null("Tabs")
	if tabs:
		var folder_manager = tabs.get_node_or_null("FolderManager")
		if folder_manager and folder_manager.has_method("navigate_to"):
			folder_manager.navigate_to(folder_path)
			print("Navigating to folder: ", folder_path)
			
			if debug_console:
				debug_console.add_info("[FakeSoftWare._navigate_to_folder] Navigating to: " + folder_path)

func _setup_file_window(window: DefaultWindow, file_res: FileResource, file_path: String) -> void:
	"""设置文件窗口内容"""
	if not is_instance_valid(window):
		return
	
	var _debug_console = get_tree().get_first_node_in_group("debug_console")
	
	# 设置窗口标题和图标（使用文件资源的信息）
	# 使用新的方法同时设置标题和图标
	if window.has_method("set_window_title_and_icon"):
		var window_name = file_res.file_name.get_basename()
		window.set_window_title_and_icon(window_name, file_res.icon)
	else:
		# 回退方案
		window.title = file_res.file_name
		window.icon = file_res.icon
		if window.has_method("set_window_icon"):
			window.set_window_icon(file_res.icon)
	
	#if debug_console:
		#debug_console.add_info("[FakeSoftWare._setup_file_window] Setting up file window")
		#debug_console.add_info("[FakeSoftWare._setup_file_window] Title: " + file_res.file_name)
		#debug_console.add_info("[FakeSoftWare._setup_file_window] Has icon: " + str(file_res.icon != null))
	
	match file_res.file_type:
		"txt":
			var reader = window.get_node_or_null("TetReader")
			if reader and reader.has_method("set_content"):
				reader.set_content(file_res.file_name, file_res.icon, file_res.text, file_path)
		"mp3":
			var player = window.get_node_or_null("AudioPlayer")
			if player and player.has_method("set_content"):
				player.set_content(file_res.file_name, file_res.icon, file_res.stream)
		"png":
			var viewer = window.get_node_or_null("PhotoLook")
			if viewer and viewer.has_method("set_content"):
				viewer.set_content(file_res.file_name, file_res.texture)

func _on_window_freed(win: DefaultWindow) -> void:
	# 安全清理：若窗口已释放，确保不阻塞单实例再次生成
	if win in current_windows:
		current_windows.erase(win)


# ============ 回收站特殊功能 ============

var dialogue_resource: DialogueResource
var first_die_shown: bool = false
var is_shaking: bool = false

func _init_recycle_bin_features() -> void:
	"""初始化回收站特殊功能（振动和对话）"""
	if not start_in_recycle_bin:
		return
	
	# 加载对话资源
	_load_dialogue_for_current_language()
	
	# 连接玩家的 in_close_window 信号来检测窗口关闭死亡
	if Global.player and is_instance_valid(Global.player):
		if Global.player.has_signal("in_close_window"):
			if not Global.player.in_close_window.is_connected(_on_player_in_close_window):
				Global.player.in_close_window.connect(_on_player_in_close_window)
				DebugHelper.log("[FakeSoftWare] 已连接玩家 in_close_window 信号")
	
	DebugHelper.log("[FakeSoftWare] 回收站特殊功能已初始化")

func _on_player_in_close_window(window: Window) -> void:
	"""玩家所在窗口关闭时触发（窗口关闭且玩家在窗口内）"""
	if not Global.player or not is_instance_valid(Global.player):
		return
	
	DebugHelper.log("[FakeSoftWare] 检测到玩家窗口关闭: %s" % window.name)
	_on_player_died(window)

func _on_recycle_bin_window_closing(window: Window) -> void:
	"""回收站窗口关闭时检查玩家是否在其中"""
	if not Global.player or not is_instance_valid(Global.player):
		return
	
	# 检查玩家是否在窗口中
	var player_in_window = false
	for child in window.get_children():
		if child == Global.player:
			player_in_window = true
			break
	
	# 只有当玩家在窗口内时才触发死亡效果
	if player_in_window:
		DebugHelper.log("[FakeSoftWare] 回收站窗口关闭且玩家在其中，触发死亡效果")
		_on_player_died(window)
	else:
		DebugHelper.log("[FakeSoftWare] 回收站窗口关闭但玩家不在其中，不触发死亡效果")

func _load_dialogue_for_current_language() -> void:
	"""根据当前语言加载对话文件"""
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

func _on_player_died(_window: Window) -> void:
	"""玩家死亡时触发（仅当窗口关闭且玩家在窗口内时）"""
	if not Global.player or not is_instance_valid(Global.player):
		return
	
	DebugHelper.log("[FakeSoftWare] 玩家死亡，触发振动和对话")
	
	# 触发振动
	shake_icon()
	
	# 触发first_die对话（仅第一次）
	if not first_die_shown:
		first_die_shown = true
		call_deferred("_trigger_first_die_dialogue")

func shake_icon() -> void:
	"""回收站图标振动效果"""
	if is_shaking:
		return
	
	is_shaking = true
	var original_pos = position
	var tween = create_tween()
	tween.set_loops(6)  # 振动6次
	tween.tween_property(self, "position:x", original_pos.x - 5, 0.05)
	tween.tween_property(self, "position:x", original_pos.x + 5, 0.05)
	tween.tween_property(self, "position:x", original_pos.x, 0.05)
	tween.finished.connect(func(): 
		is_shaking = false
		position = original_pos
	)

func _trigger_first_die_dialogue() -> void:
	"""触发first_die对话（显示在回收站图标上）"""
	if not dialogue_resource:
		return
	
	var main_screen = get_tree().get_first_node_in_group("main_screen")
	if not main_screen:
		return
	
	DebugHelper.log("[FakeSoftWare] 触发first_die对话")
	
	# 创建一个临时的Node2D作为对话锚点（因为Control不是Node2D）
	var dialogue_anchor = Node2D.new()
	dialogue_anchor.global_position = global_position + Vector2(size.x / 2, 0)  # 在图标中心上方
	main_screen.add_child(dialogue_anchor)
	
	# 使用临时锚点作为说话者位置
	if main_screen.has_method("start_dialogue"):
		main_screen.start_dialogue(
			dialogue_resource,
			"first_die",
			dialogue_anchor,  # 使用Node2D锚点
			Vector2(0, -50)
		)
	
	# 对话结束后清理锚点
	await get_tree().create_timer(10.0).timeout
	if is_instance_valid(dialogue_anchor):
		dialogue_anchor.queue_free()
