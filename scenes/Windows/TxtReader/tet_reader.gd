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
	text_edit.text = content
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
