extends PanelContainer

@onready var text_edit: TextEdit = $ScrollContainer/vb/TextEdit

var current_file_path: String = ""
var explorer_state: ExplorerState
var content_modified: bool = false

func _ready() -> void:
	explorer_state = get_tree().get_first_node_in_group("explorer_state")
	
	# 使用 tree_exiting 信号而不是 close_requested
	# 因为 transition_window_manager 会拦截 close_requested 并直接删除窗口
	if not is_connected("tree_exiting", Callable(self, "_on_tree_exiting")):
		connect("tree_exiting", Callable(self, "_on_tree_exiting"))
	
	# 连接文本改变信号
	if text_edit and not text_edit.is_connected("text_changed", Callable(self, "_on_text_edit_text_changed")):
		text_edit.connect("text_changed", Callable(self, "_on_text_edit_text_changed"))
	
	# InputBlocker 会自动处理焦点管理，无需手动连接
	
	var debug_console = get_tree().get_first_node_in_group("debug_console")
	if debug_console:
		debug_console.add_info("[TxtReader] _ready() called, connected to tree_exiting signal")

func set_content(file_name: String, file_icon: Texture2D, content: String, file_path: String = ""):
	var debug_console = get_tree().get_first_node_in_group("debug_console")
	if debug_console:
		debug_console.add_info("[TxtReader] Opening file: " + file_name)
		debug_console.add_info("[TxtReader] File path: " + file_path)
		debug_console.add_info("[TxtReader] Content length: " + str(content.length()))
	
	print("TxtReader.set_content called:")
	print("  file_name: ", file_name)
	print("  file_path: ", file_path)
	print("  content length: ", content.length())
	
	# 尝试加载本地化版本的文件内容
	var localized_content = _load_localized_content(file_name, content)
	text_edit.text = localized_content
	current_file_path = file_path
	content_modified = false  # 重置修改标记
	var window = get_parent() as Window
	if window:
		window.title = file_name
		window.icon = file_icon

func _on_text_edit_text_changed() -> void:
	"""当文本改变时标记为已修改"""
	content_modified = true

func save_content() -> void:
	"""保存文件内容"""
	var debug_console = get_tree().get_first_node_in_group("debug_console")
	
	if current_file_path == "":
		var msg = "Cannot save: file path is empty"
		push_error(msg)
		if debug_console:
			debug_console.add_error("[TxtReader] " + msg)
		return
	
	if not explorer_state:
		var msg = "Cannot save: explorer_state not found"
		push_error(msg)
		if debug_console:
			debug_console.add_error("[TxtReader] " + msg)
		return
	
	if not content_modified:
		var msg = "Content not modified, skipping save"
		print(msg)
		if debug_console:
			debug_console.add_info("[TxtReader] " + msg)
		return
	
	if debug_console:
		debug_console.add_info("[TxtReader] Attempting to save: " + current_file_path)
		debug_console.add_info("[TxtReader] New content length: " + str(text_edit.text.length()))
	
	print("Attempting to save file: ", current_file_path)
	print("New content length: ", text_edit.text.length())
	
	var success = explorer_state.update_file_content(current_file_path, text_edit.text)
	if success:
		content_modified = false
		print("Successfully saved file: ", current_file_path)
		if debug_console:
			debug_console.add_success("[TxtReader] File saved successfully!")
	else:
		var msg = "Failed to save file: " + current_file_path
		push_error(msg)
		if debug_console:
			debug_console.add_error("[TxtReader] " + msg)

func _load_localized_content(file_name: String, default_content: String) -> String:
	"""
	根据文件名和当前语言加载本地化内容
	支持的文件: README.txt, decrypt_log.txt
	"""
	# 获取当前语言
	var current_locale = TranslationServer.get_locale()
	
	# 定义支持多语言的文件映射
	var localized_files = {
		"README.txt": {
			"zh_CN": "res://resources/file/readme_zh_CN.txt",
			"en": "res://resources/file/readme_en.txt",
			"ja": "res://resources/file/readme_ja.txt",
			"zh_HK": "res://resources/file/readme_zh_HK.txt"
		},
		"password3.txt": {
			"zh_CN": "res://resources/file/decrypt_log_zh_CN.txt",
			"en": "res://resources/file/decrypt_log_en.txt",
			"ja": "res://resources/file/decrypt_log_ja.txt",
			"zh_HK": "res://resources/file/decrypt_log_zh_HK.txt"
		}
	}
	
	# 检查文件是否支持多语言
	if not localized_files.has(file_name):
		return default_content
	
	var file_map = localized_files[file_name]
	
	# 尝试加载当前语言的文件
	var file_path = ""
	if file_map.has(current_locale):
		file_path = file_map[current_locale]
	elif current_locale.begins_with("zh"):
		# 如果是中文但没有精确匹配，尝试简体中文
		file_path = file_map.get("zh_CN", "")
	elif current_locale.begins_with("en"):
		# 如果是英文但没有精确匹配，使用英文
		file_path = file_map.get("en", "")
	else:
		# 默认使用英文
		file_path = file_map.get("en", "")
	
	# 如果没有找到合适的文件路径，返回默认内容
	if file_path == "":
		return default_content
	
	# 尝试加载文件
	if FileAccess.file_exists(file_path):
		var file = FileAccess.open(file_path, FileAccess.READ)
		if file:
			var content = file.get_as_text()
			file.close()
			print("[TxtReader] Loaded localized content from: ", file_path)
			return content
		else:
			push_error("[TxtReader] Failed to open file: " + file_path)
	else:
		push_error("[TxtReader] Localized file not found: " + file_path)
	
	# 如果加载失败，返回默认内容
	return default_content

func _on_tree_exiting() -> void:
	"""节点即将从场景树移除时保存内容"""
	var debug_console = get_tree().get_first_node_in_group("debug_console")
	if debug_console:
		debug_console.add_warning("[TxtReader] tree_exiting signal received!")
		debug_console.add_info("[TxtReader] content_modified: " + str(content_modified))
		debug_console.add_info("[TxtReader] current_file_path: " + current_file_path)
	
	print("[TxtReader] _on_tree_exiting called")
	print("[TxtReader] content_modified: ", content_modified)
	print("[TxtReader] current_file_path: ", current_file_path)
	
	# 保存内容
	save_content()
