extends ScrollContainer
class_name FolderContainer

signal spawn_container(folder:FolderResource)
signal item_selected(item_path: String)

const FileScene := preload("uid://cetftgsyjefxx")
const FolderScene := preload("uid://3iuq1ssjsmu3")

@export var current_folder:FolderResource

@onready var h_flow_container: HFlowContainer = $HFlowContainer

var explorer_state: ExplorerState
var context_menu: ContextMenu
var folder_manager: VBoxContainer
var selected_item: Control = null
var selected_item_path: String = ""

func _ready() -> void:
	name = current_folder.folder_name
	
	# 获取全局状态和管理器
	explorer_state = get_tree().get_first_node_in_group("explorer_state")
	folder_manager = get_parent()  # 获取FolderManager
	
	# 每个容器创建自己的右键菜单
	context_menu = ContextMenu.new()
	add_child(context_menu)
	context_menu.action_selected.connect(_on_context_action)
	
	# 监听容器本身的输入事件（用于空白区域右键菜单）
	gui_input.connect(_on_container_gui_input)
	
	load_and_add_folder()

func _on_container_gui_input(event: InputEvent) -> void:
	"""处理容器空白区域的输入"""
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.is_pressed():
		# 检查是否点击在空白区域（不在任何子节点上）
		var local_pos = get_local_mouse_position()
		var clicked_on_item = false
		
		for child in h_flow_container.get_children():
			if child is Control:
				var child_rect = Rect2(child.position, child.size)
				if child_rect.has_point(local_pos - h_flow_container.position):
					clicked_on_item = true
					break
		
		if not clicked_on_item and context_menu:
			var has_clipboard = explorer_state and explorer_state.has_clipboard_data()
			context_menu.show_for_empty_space(DisplayServer.mouse_get_position(), has_clipboard)

func load_and_add_folder() -> void:

	if is_instance_valid(h_flow_container) && h_flow_container.get_child_count() > 0:
		for child in h_flow_container.get_children():
			child.queue_free()
	
	# 清除选中状态
	selected_item = null
	selected_item_path = ""

	var _debug_console = get_tree().get_first_node_in_group("debug_console")
	if _debug_console:
		_debug_console.add_info("[FolderContainer] Loading folder: " + current_folder.folder_name)

	# 添加文件夹和文件控件
	for sub_folder_res in current_folder.sub_folders:
		var folder: Folder = FolderScene.instantiate()
		if folder.has_method("load_from_resource"):
			folder.load_from_resource(sub_folder_res)
		h_flow_container.add_child(folder)
		# 监听双击事件，发送信号到 folder_manager
		folder.folder_open.connect(_on_folder_double_clicked)
		folder.connect("gui_input", Callable(self, "_on_folder_gui_input").bind(folder, sub_folder_res))
		folder.folder_resource = sub_folder_res
		
	for file_res in current_folder.files:
		var file: File = FileScene.instantiate()
		if file.has_method("load_from_resource"):
			file.load_from_resource(file_res)
		h_flow_container.add_child(file)
		# 监听文件输入事件
		file.connect("gui_input", Callable(self, "_on_file_gui_input").bind(file, file_res))
		
		# 调试：显示加载的文件信息
		if _debug_console and file_res.file_type == "txt":
			_debug_console.add_info("[FolderContainer] Loaded TXT file: " + file_res.file_name)
			_debug_console.add_info("[FolderContainer] Content length: " + str(file_res.text.length()))
			_debug_console.add_info("[FolderContainer] file_resource reference: " + str(file.file_resource))
	
	# 如果当前是 Screen 文件夹，监听变化并同步
	if current_folder.is_special and current_folder.folder_name == "Screen":
		if explorer_state and not explorer_state.file_system_changed.is_connected(_on_screen_folder_changed):
			explorer_state.file_system_changed.connect(_on_screen_folder_changed)

func _on_folder_double_clicked(folder_res: FolderResource) -> void:
	"""处理文件夹双击，发送信号到 folder_manager"""
	emit_signal("spawn_container", folder_res)

func _on_folder_gui_input(event: InputEvent, folder: Folder, folder_res: FolderResource) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_show_item_context_menu(DisplayServer.mouse_get_position(), folder_res, "folder")
			# 阻止事件继续传播
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_select_item(folder, _get_item_path(folder_res))

func _on_file_gui_input(event: InputEvent, file: File, file_res: FileResource) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_RIGHT:
			# 直接在文件上显示右键菜单
			if context_menu:
				var item_path = _get_item_path(file_res)
				context_menu.show_for_item(item_path, DisplayServer.mouse_get_position())
				# 阻止事件继续传播
				get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_select_item(file, _get_item_path(file_res))

func _select_item(item: Control, path: String) -> void:
	"""选中一个项目"""
	# 取消之前的选中
	if selected_item and is_instance_valid(selected_item):
		selected_item.modulate = Color.WHITE
	
	# 选中新项目
	selected_item = item
	selected_item_path = path
	item.modulate = Color(0.8, 0.9, 1.0)  # 轻微高亮
	
	# 通知 folder_manager
	if folder_manager and folder_manager.has_method("set_selected_item"):
		folder_manager.set_selected_item(path)
	
	emit_signal("item_selected", path)

func _show_item_context_menu(menu_position: Vector2, item_resource: Resource, _item_type: String) -> void:
	if not context_menu or not explorer_state:
		return
	
	# 构建项目路径
	var item_path = _get_item_path(item_resource)
	
	# 显示右键菜单，使用传入的位置
	context_menu.show_for_item(item_path, menu_position)

func _get_item_path(item_resource: Resource) -> String:
	"""获取文件或文件夹的完整路径"""
	if not explorer_state or not folder_manager:
		return ""
	
	# 从FolderManager获取当前路径
	var current_path = folder_manager.current_path if folder_manager else "root"
	var item_name = ""
	
	if item_resource is FolderResource:
		item_name = item_resource.folder_name
	elif item_resource is FileResource:
		item_name = item_resource.file_name
	
	if current_path == "root":
		return "root/" + item_name
	else:
		return current_path + "/" + item_name

func _on_context_action(action: String, target_path: String) -> void:
	if not explorer_state:
		return
	
	match action:
		"open":
			_handle_open_action(target_path)
		"rename":
			_handle_rename_action(target_path)
		"delete":
			_handle_delete_action(target_path)
		"new_folder":
			_handle_new_folder_action()
		"new_file":
			_handle_new_file_action()
		"paste":
			_handle_paste_action()
		"refresh":
			_handle_refresh_action()
		"copy":
			_handle_copy_action(target_path)
		"cut":
			_handle_cut_action(target_path)

func _handle_copy_action(path: String) -> void:
	if explorer_state and path != "":
		explorer_state.copy_item(path)

func _handle_cut_action(path: String) -> void:
	if explorer_state and path != "":
		explorer_state.cut_item(path)

func _handle_open_action(path: String) -> void:
	"""处理打开操作 - 调用UI节点的打开方法"""
	if path == "":
		return
	
	var item_resource = explorer_state.get_item_at_path(path)
	if not item_resource:
		return
	
	# 在UI中找到对应的节点并调用其打开方法
	for child in h_flow_container.get_children():
		if child is Folder and child.folder_resource == item_resource:
			# 文件夹：触发双击打开
			child.folder_open.emit(item_resource)
			break
		elif child is File and child.file_resource == item_resource:
			# 文件：调用打开方法
			child.open_file()
			break

# 新增：记录当前重命名的目标路径，避免误用当前路径
var pending_rename_path: String = ""

func start_rename_for_path(path: String) -> void:
	"""从外部触发重命名"""
	_handle_rename_action(path)

func _handle_rename_action(path: String) -> void:
	"""处理重命名操作 - 调用UI节点的重命名方法"""
	if not explorer_state:
		return
	
	# 记录待重命名的目标路径
	pending_rename_path = path
	
	# 获取资源
	var resource = explorer_state.get_item_at_path(path)
	if not resource:
		return
	
	# 在UI中找到对应的节点并调用其重命名方法
	for child in h_flow_container.get_children():
		if child is Folder and child.folder_resource == resource:
			if child.has_method("rename"):
				child.rename()
				# 连接重命名提交信号
				if child.get("rename_line"):
					var rename_line = child.get("rename_line")
					if rename_line.text_submitted.is_connected(_on_rename_submitted):
						rename_line.text_submitted.disconnect(_on_rename_submitted)
					rename_line.text_submitted.connect(_on_rename_submitted)
					rename_line.text = child.folder_name
					rename_line.select_all()
					rename_line.grab_focus()
			break
		elif child is File and child.file_resource == resource:
			if child.has_method("rename"):
				child.rename()
				# 连接重命名提交信号
				if child.get("rename_line"):
					var rename_line = child.get("rename_line")
					if rename_line.text_submitted.is_connected(_on_rename_submitted):
						rename_line.text_submitted.disconnect(_on_rename_submitted)
					rename_line.text_submitted.connect(_on_rename_submitted)
					rename_line.text = child.file_name
					rename_line.select_all()
					rename_line.grab_focus()
			break


func _handle_delete_action(path: String) -> void:
	"""处理删除操作 - 删除UI节点并从资源中移除"""
	# 禁止删除根目录或空路径，避免报错
	if path == "root" or path == "":
		return
	
	if not explorer_state:
		return
	
	# 获取资源
	var resource = explorer_state.get_item_at_path(path)
	if not resource:
		return
	
	# 在UI中找到对应的节点并删除
	for child in h_flow_container.get_children():
		if (child is Folder and child.folder_resource == resource) or \
		   (child is File and child.file_resource == resource):
			# 先从资源中删除（移到回收站）
			if explorer_state.delete_item(path):
				# 然后删除UI节点
				child.queue_free()
				# 清除选中状态
				if selected_item == child:
					selected_item = null
					selected_item_path = ""
			break

func _handle_properties_action(path: String) -> void:
	# TODO: 实现属性对话框
	print("属性: ", path)

func _handle_new_folder_action() -> void:
	"""创建新文件夹"""
	if not explorer_state or not folder_manager:
		return
	
	var current_path = folder_manager.current_path
	
	# 生成唯一的文件夹名称
	var base_name = "新建文件夹"
	var folder_name = base_name
	var counter = 1
	
	while not explorer_state.is_name_unique(current_path, folder_name):
		folder_name = base_name + str(counter)
		counter += 1
	
	# 创建文件夹
	if explorer_state.create_folder(current_path, folder_name):
		# 刷新当前容器
		load_and_add_folder()

func _handle_new_file_action() -> void:
	"""创建新文件"""
	if not explorer_state or not folder_manager:
		return
	
	var current_path = folder_manager.current_path
	
	# 生成唯一的文件名称
	var base_name = "新建文本文档"
	var file_name = base_name + ".txt"
	var counter = 1
	
	while not explorer_state.is_name_unique(current_path, file_name):
		file_name = base_name + str(counter) + ".txt"
		counter += 1
	
	# 创建文件
	if explorer_state.create_file(current_path, file_name, "txt"):
		# 刷新当前容器
		load_and_add_folder()

func _handle_paste_action() -> void:
	"""粘贴操作"""
	if not explorer_state or not folder_manager:
		return
	
	var current_path = folder_manager.current_path
	
	if explorer_state.paste_item(current_path):
		# 刷新当前容器
		load_and_add_folder()

func _handle_refresh_action() -> void:
	"""刷新当前文件夹"""
	load_and_add_folder()

func _on_rename_confirmed(new_name: String) -> void:
	"""处理重命名确认"""
	if not explorer_state or not folder_manager:
		return
	
	# 使用待重命名的目标路径，避免误用当前路径
	if pending_rename_path == "":
		return
	
	# 执行重命名操作
	if explorer_state.rename_item(pending_rename_path, new_name):
		# 刷新当前文件夹显示
		if folder_manager.has_method("refresh_current_folder"):
			folder_manager.refresh_current_folder()
	
	# 清除待重命名路径
	pending_rename_path = ""

func _on_rename_submitted(new_name: String) -> void:
	"""处理重命名输入框提交"""
	new_name = new_name.strip_edges()
	
	if new_name == "" or pending_rename_path == "":
		return
	
	# 验证名称
	if not explorer_state.validate_name(new_name):
		push_error("Invalid name: " + new_name)
		return
	
	# 获取当前项目的资源
	var current_resource = explorer_state.get_item_at_path(pending_rename_path)
	if not current_resource:
		return
	
	# 获取当前项目的显示名称（用于比较）
	var current_display_name = ""
	if current_resource is FileResource:
		current_display_name = current_resource.get_display_name() if current_resource.has_method("get_display_name") else current_resource.file_name
	elif current_resource is FolderResource:
		current_display_name = current_resource.get_display_name() if current_resource.has_method("get_display_name") else current_resource.folder_name
	
	# 如果新名称和当前显示名称相同，直接返回（不是重命名）
	if new_name == current_display_name:
		return
	
	# 检查名称唯一性
	var parent = explorer_state.get_parent_folder(pending_rename_path)
	if parent:
		var parent_path = explorer_state.get_path_of_item(parent)
		if not explorer_state.is_name_unique(parent_path, new_name):
			push_error("Name already exists: " + new_name)
			return
	
	# 执行重命名
	_on_rename_confirmed(new_name)

func _on_screen_folder_changed(_change_type: String, item_path: String) -> void:
	"""处理 Screen 文件夹变化"""
	# 如果变化在 Screen 文件夹中，触发同步
	if item_path.begins_with("root/Screen/"):
		if explorer_state:
			explorer_state.sync_screen_folder()
