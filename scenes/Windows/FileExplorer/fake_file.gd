@tool
extends Control
class_name File

@export var icon:Texture2D
@export var file_name:String
@export_group("Contents")
@export_multiline var text:String
@export var texture:Texture2D
@export var stream:AudioStream
@export_group("Windows")
@export var txt_window: PackedScene
@export var mp3_window: PackedScene
@export var png_window: PackedScene
@export var exe_window: PackedScene  # 新增：exe 文件窗口
@export var err_window: PackedScene
@export var max_double_click_time: float = 300
@export var use_single_click: bool = false

var last_click_time: float = 0.0
var file_resource: FileResource = null
@onready var fileicon: TextureRect = $VBoxContainer/FileIcon
@onready var filename: Label = $VBoxContainer/FileName
@onready var rename_line: LineEdit = $VBoxContainer/FileName/RenameLine


func _ready() -> void:
	# 根据文件扩展名自动设置图标
	_update_icon_by_extension()
	
	# 显示文件名，使用翻译后的名称
	var display_name = _get_display_name()
	# 如果是 .exe 文件则隐藏后缀
	if file_name.get_extension().to_lower() == "exe":
		display_name = display_name.get_basename()  # 使用 get_basename() 去掉扩展名
	filename.text = display_name
	rename_line.text_submitted.connect(on_rename_submit)

func _get_display_name() -> String:
	"""获取显示名称（支持翻译）"""
	if file_resource and file_resource.has_method("get_display_name"):
		return file_resource.get_display_name()
	return file_name

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		# 根据文件扩展名自动设置图标
		_update_icon_by_extension()
		
		# 显示文件名，使用翻译后的名称
		var display_name = _get_display_name()
		# 如果是 .exe 文件则隐藏后缀
		if file_name.get_extension().to_lower() == "exe":
			display_name = display_name.get_basename()  # 使用 get_basename() 去掉扩展名
		filename.text = display_name

func _update_icon_by_extension() -> void:
	"""根据文件扩展名自动设置图标"""
	# 如果已经手动设置了图标，则不自动更新
	if icon != null:
		fileicon.texture = icon
		return
	
	# 根据扩展名选择图标
	var ext = file_name.get_extension().to_lower()
	var icon_path = ""
	
	match ext:
		"txt":
			icon_path = "res://assets/icon/text_file.png"
		"mp3":
			icon_path = "res://assets/icon/music_file.png"
		"png":
			icon_path = "res://assets/icon/picture_file.png"
		_:
			icon_path = "res://assets/icon/empty_file.png"
	
	# 加载并设置图标
	if ResourceLoader.exists(icon_path):
		var loaded_icon = load(icon_path)
		if loaded_icon:
			fileicon.texture = loaded_icon

func on_rename_submit(_new_text:String) -> void:
	"""处理重命名提交 - 只更新UI，实际重命名由 folder_container 处理"""
	rename_line.visible = false
	
	

func _gui_input(event: InputEvent) -> void:
	# 如果在回收站中，禁用所有交互
	if get_meta("in_recycle_bin", false):
		return
	
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT && event.is_pressed():
		if use_single_click:
			open_file()
		else:
			var current_time = Time.get_ticks_msec()
			if current_time - last_click_time < max_double_click_time:
				open_file()
				last_click_time = 0.0
			else:
				last_click_time = current_time

func open_file():
	var ext = file_name.get_extension().to_lower()
	var window_scene: PackedScene
	
	# 处理 .exe 文件
	if ext == "exe":
		var window_path = ""
		var is_recycle_bin = false
		
		# 优先从 file_resource 获取窗口路径
		if file_resource and file_resource.is_exe and file_resource.exe_window_scene != "":
			window_path = file_resource.exe_window_scene
		# 回退到 text 字段（兼容旧格式）
		elif text != "":
			var parts = text.split("|")
			window_path = parts[0] if parts.size() > 0 else ""
			is_recycle_bin = parts.size() > 1 and parts[1] == "recycle_bin"
		
		if window_path != "" and ResourceLoader.exists(window_path):
			window_scene = load(window_path)
			if window_scene:
				var window :DefaultWindow= window_scene.instantiate()
				window.spawner = self
				var mgr = get_tree().get_first_node_in_group("window_manager")
				if mgr != null:
					window.position = DisplayServer.mouse_get_position()
					# 调整位置使其在屏幕内
					var screen_size = DisplayServer.screen_get_size()
					if window.position.x < 0:
						window.position.x = 0
					elif window.position.x + window.size.x > screen_size.x:
						window.position.x = screen_size.x - window.size.x
					if window.position.y < 0:
						window.position.y = 0
					elif window.position.y + window.size.y > screen_size.y:
						window.position.y = screen_size.y - window.size.y
					mgr.add_managed_window(window)
					# 设置窗口标题和图标，.exe 文件去掉后缀
					var window_title = file_name.get_basename()  # 去掉 .exe 后缀
					window.set_window_title_and_icon(window_title, icon)
					DebugHelper.log("[FakeFile] 打开 .exe 文件: %s" % window_path)
				else:
					add_child(window)
			
				# 如果是回收站，设置回收站状态
				if is_recycle_bin:
					var recycle_icon_tex = icon if icon else load("res://assets/icon/RecycleBin.png")
					window.set_window_icon(recycle_icon_tex)
					var ctrl = window.get_node_or_null("Control")
					if ctrl and ctrl.has_method("set_recycle_bin_state"):
						ctrl.set_recycle_bin_state(true)
		else:
			DebugHelper.log("[FakeFile] 无法打开 .exe 文件: 路径无效或不存在 - %s" % window_path)
		return
	
	# 处理其他文件类型
	if ext == "txt":
		window_scene = txt_window
	elif ext == "mp3":
		window_scene = mp3_window
	#elif ext == "png":
		#window_scene = png_window
	else:
		_show_error("format is not supported")
		return
		
	
	if window_scene:
		var window :DefaultWindow= window_scene.instantiate()
		window.spawner = self
		var mgr = get_tree().get_first_node_in_group("window_manager")
		if mgr != null:
			window.position = DisplayServer.mouse_get_position()
			# 调整位置使其在屏幕内
			var screen_size = DisplayServer.screen_get_size()
			if window.position.x < 0:
				window.position.x = 0
			elif window.position.x + window.size.x > screen_size.x:
				window.position.x = screen_size.x - window.size.x
			if window.position.y < 0:
				window.position.y = 0
			elif window.position.y + window.size.y > screen_size.y:
				window.position.y = screen_size.y - window.size.y
			mgr.add_managed_window(window)
			
		else:
			add_child(window)
		
		# 设置内容
		if ext == "txt":
			var reader = window.get_node("TetReader")
			if reader and reader.has_method("set_content"):
				# 获取文件路径
				var file_path = _get_file_path()
				reader.set_content(file_name, icon, text, file_path)
		elif ext == "mp3":
			var player = window.get_node("AudioPlayer")
			if player and player.has_method("set_content"):
				player.set_content(file_name, icon, stream)

func _get_file_path() -> String:
	"""获取当前文件的完整路径"""
	var explorer_state = get_tree().get_first_node_in_group("explorer_state")
	if explorer_state:
		# 尝试从父容器获取当前路径
		var container = get_parent()
		while container:
			if container is FolderContainer and container.folder_manager:
				var current_path = container.folder_manager.current_path
				if current_path == "root":
					return "root/" + file_name
				else:
					return current_path + "/" + file_name
			container = container.get_parent()
	return ""


func rename() -> void:
	rename_line.visible = true
	filename.text = ""
	
func _show_error(new_text:String) -> void:
	var window :DefaultWindow= err_window.instantiate()
	window.spawner = self
	window.set_meta("text",new_text)
	var mgr = get_tree().get_first_node_in_group("window_manager")
	if mgr != null:
		window.position = DisplayServer.mouse_get_position()
		# 调整位置使其在屏幕内
		var screen_size = DisplayServer.screen_get_size()
		if window.position.x < 0:
			window.position.x = 0
		elif window.position.x + window.size.x > screen_size.x:
			window.position.x = screen_size.x - window.size.x
		if window.position.y < 0:
			window.position.y = 0
		elif window.position.y + window.size.y > screen_size.y:
			window.position.y = screen_size.y - window.size.y
		mgr.add_managed_window(window)
	else:
		add_child(window)
	
	

# 加载 FileResource 资源到 File
func load_from_resource(res: FileResource) -> void:
	if res == null:
		return
	file_resource = res
	icon = res.icon
	file_name = res.file_name
	text = res.text
	texture = res.texture
	stream = res.stream

# ============ 拖放支持 ============

func _get_drag_data(_at_position: Vector2) -> Variant:
	"""开始拖动时返回拖动数据"""
	# 创建拖动预览
	var preview = TextureRect.new()
	
	# 使用当前显示的图标（fileicon.texture）
	if fileicon and fileicon.texture:
		preview.texture = fileicon.texture
	else:
		# 如果没有图标，使用默认图标
		preview.texture = load("res://assets/icon/webicon.png") if ResourceLoader.exists("res://assets/icon/webicon.png") else null
	
	preview.custom_minimum_size = Vector2(48, 48)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.modulate = Color(1, 1, 1, 0.7)
	set_drag_preview(preview)
	
	# 返回拖动数据
	return {
		"type": "file",
		"file_name": file_name,
		"file_resource": file_resource,
		"source_path": _get_file_path()
	}
	
