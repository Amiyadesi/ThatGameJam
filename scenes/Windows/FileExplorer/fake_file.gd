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
	if icon != null:
		fileicon.texture = icon
	filename.text = file_name
	rename_line.text_submitted.connect(on_rename_submit)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		if icon != null:
			fileicon.texture = icon
		filename.text = file_name

func on_rename_submit(_new_text:String) -> void:
	"""处理重命名提交 - 只更新UI，实际重命名由 folder_container 处理"""
	rename_line.visible = false
	

func _gui_input(event: InputEvent) -> void:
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

#func _on_text_changed(new_text: String) -> void:
#
	#
	#var text_name = new_text.strip_edges()
	#
	## 基本验证
	#if text_name == "":
		#_show_error(tr("FileExplorer_NameEmpty"))
		#return
	#
	#if text_name == original_name:
		#return  # 和原名相同不算错误，只是不需要重命名
	#
	## 自定义验证
	#if validation_func.is_valid():
		#var result = validation_func.call(text_name)
		#if result is String and result != "":
			#_show_error(result)
			#return
#
#func _validate_name(text_name: String) -> bool:
	#"""验证名称合法性"""
	#if text_name == "":
		#if error_label:
			#_show_error(tr("FileExplorer_NameEmpty"))
		#return false
	#
	#if text_name == original_name:
		#return false  # 和原名相同不允许
	#
	## 检查非法字符
	#var invalid_chars = ['/', '\\', ':', '*', '?', '"', '<', '>', '|']
	#for c in invalid_chars:
		#if text_name.contains(c):
			#_show_error(tr("FileExplorer_InvalidChar") + ": " + c)
			#return false
	#
	#return true
func open_file():
	var ext = file_name.get_extension().to_lower()
	var window_scene: PackedScene
	
	# 处理 .exe 文件
	if ext == "exe":
		# 从 text 字段解析窗口路径和特殊标记
		var parts = text.split("|")
		var window_path = parts[0] if parts.size() > 0 else ""
		var is_recycle_bin = parts.size() > 1 and parts[1] == "recycle_bin"
		
		if window_path != "":
			window_scene = load(window_path)
			if window_scene:
				var window = window_scene.instantiate()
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
				
				# 如果是回收站，设置回收站状态
				if is_recycle_bin:
					var ctrl = window.get_node_or_null("Control")
					if ctrl and ctrl.has_method("set_recycle_bin_state"):
						ctrl.set_recycle_bin_state(true)
		return
	
	# 处理其他文件类型
	if ext == "txt":
		window_scene = txt_window
	elif ext == "mp3":
		window_scene = mp3_window
	elif ext == "png":
		window_scene = png_window
	else:
		_show_error("format is not supported")
		return
		
	
	if window_scene:
		var window = window_scene.instantiate()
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
	if icon:
		preview.texture = icon
	else:
		preview.texture = preload("res://assets/icon/webicon.png") if ResourceLoader.exists("res://assets/icon/file.png") else null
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
	
