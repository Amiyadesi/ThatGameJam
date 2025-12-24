@tool
extends Control

@export var opes_window:PackedScene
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
		label.text = text

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		if icon != null:
			texture_rect.texture = icon
		if text != "":
			label.text = text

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
	var window :DefaultWindow= opes_window.instantiate()
	window.spawner = self
	current_windows.append(window)
	window.close_requested.connect(current_windows.erase.bind(window))
	# 额外确保队列释放也能清空引用（例如达到进入次数限制由管理器直接销毁）
	window.tree_exited.connect(_on_window_freed.bind(window))
	
	var debug_console = get_tree().get_first_node_in_group("debug_console")
	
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
		var recycle_title = "回收站"
		var recycle_icon_tex = icon if icon else load("res://assets/icon/RecycleBin.png")
		
		# 使用新的方法同时设置标题和图标
		if window.has_method("set_window_title_and_icon"):
			var window_title = text.get_slice(".",0)
			window.set_window_title_and_icon(window_title, recycle_icon_tex)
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
		# 普通窗口：使用图标的 text 和 icon 属性
		# 使用新的方法同时设置标题和图标
		if window.has_method("set_window_title_and_icon"):
			var window_title = text.get_basename()
			window.set_window_title_and_icon(window_title, icon)
		else:
			# 回退方案
			window.title = text
			window.icon = icon
			if window.has_method("set_window_icon"):
				window.set_window_icon(icon)
		
		if _debug_console:
			_debug_console.add_info("[FakeSoftWare] Set window title and icon")
			_debug_console.add_info("[FakeSoftWare] Title: " + text)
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
	
	var debug_console = get_tree().get_first_node_in_group("debug_console")
	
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
	
	if debug_console:
		debug_console.add_info("[FakeSoftWare._setup_file_window] Setting up file window")
		debug_console.add_info("[FakeSoftWare._setup_file_window] Title: " + file_res.file_name)
		debug_console.add_info("[FakeSoftWare._setup_file_window] Has icon: " + str(file_res.icon != null))
	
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
