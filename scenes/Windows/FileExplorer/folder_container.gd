extends ScrollContainer
class_name FolderContainer

signal spawn_container(folder:FolderResource)

const FileScene := preload("uid://cetftgsyjefxx")
const FolderScene := preload("uid://3iuq1ssjsmu3")
const RenameDialog = preload("res://scenes/Windows/FileExplorer/rename_dialog.gd")

@export var current_folder:FolderResource

@onready var h_flow_container: HFlowContainer = $HFlowContainer

var explorer_state: ExplorerState
var context_menu: ContextMenu
var folder_manager: VBoxContainer
var rename_dialog: RenameDialog

func _ready() -> void:
	name = current_folder.folder_name
	
	# 获取全局状态和管理器
	explorer_state = get_tree().get_first_node_in_group("explorer_state")
	folder_manager = get_parent()  # 获取FolderManager
	
	# 创建右键菜单
	context_menu = ContextMenu.new()
	add_child(context_menu)
	context_menu.action_selected.connect(_on_context_action)
	
	load_and_add_folder()

func load_and_add_folder() -> void:

	if is_instance_valid(h_flow_container) && h_flow_container.get_child_count() > 0:
		for child in h_flow_container.get_children():
			child.queue_free()

	# 添加文件夹和文件控件
	for sub_folder_res in current_folder.sub_folders:
		var folder: Folder = FolderScene.instantiate()
		if folder.has_method("load_from_resource"):
			folder.load_from_resource(sub_folder_res)
		h_flow_container.add_child(folder)
		# 监听双击事件，发送信号
		folder.connect("gui_input", Callable(self, "_on_folder_gui_input").bind(folder, sub_folder_res))
		folder.folder_resource = sub_folder_res
		
	for file_res in current_folder.files:
		var file: File = FileScene.instantiate()
		if file.has_method("load_from_resource"):
			file.load_from_resource(file_res)
		h_flow_container.add_child(file)
		# 监听文件输入事件
		file.connect("gui_input", Callable(self, "_on_file_gui_input").bind(file, file_res))

func _on_folder_gui_input(event: InputEvent, folder: Folder, folder_res: FolderResource) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
			var current_time = Time.get_ticks_msec()
			if not folder.has_meta("last_click_time"):
				folder.set_meta("last_click_time", 0.0)
			var last_click_time = folder.get_meta("last_click_time")
			if current_time - last_click_time < 300:
				emit_signal("spawn_container", folder_res)
				folder.set_meta("last_click_time", 0.0)
			else:
				folder.set_meta("last_click_time", current_time)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.is_pressed():
			_show_item_context_menu(event.global_position, folder_res, "folder")

func _on_file_gui_input(event: InputEvent, file: File, file_res: FileResource) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.is_pressed():
		# 直接在文件上显示右键菜单
		if context_menu:
			var item_path = _get_item_path(file_res)
			context_menu.show_for_item(item_path, DisplayServer.mouse_get_position())

func _show_item_context_menu(position: Vector2, item_resource: Resource, item_type: String) -> void:
	if not context_menu or not explorer_state:
		return
	
	# 构建项目路径
	var item_path = _get_item_path(item_resource)
	
	# 显示右键菜单
	context_menu.show_for_item(item_path,DisplayServer.mouse_get_position())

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
		"properties":
			_handle_properties_action(target_path)
		"new_folder":
			_handle_new_folder_action()
		"paste":
			_handle_paste_action()
		"refresh":
			_handle_refresh_action()

func _handle_open_action(path: String) -> void:
	var item = explorer_state.get_item_at_path(path)
	if item is FolderResource:
		emit_signal("spawn_container", item)
	elif item is FileResource:
		# 文件打开逻辑已在File组件中处理
		pass

# 新增：记录当前重命名的目标路径，避免误用当前路径
var pending_rename_path: String = ""

func _ensure_no_exclusive_child_window() -> void:
	var win := get_window()
	if win:
		for child in win.get_children():
			if child is AcceptDialog and child.visible:
				child.hide()

func _handle_rename_action(path: String) -> void:
	if not explorer_state:
		return
	
	# 记录待重命名的目标路径
	pending_rename_path = path
	
	# 获取当前项目信息
	var item = explorer_state.get_item_at_path(path)
	if not item:
		return
	
	# 获取当前项目名称
	var current_name = ""
	if item is FolderResource:
		current_name = item.folder_name
	elif item is FileResource:
		current_name = item.file_name
	
	# 创建重命名对话框
	if not rename_dialog:
		rename_dialog = RenameDialog.new()
		add_child(rename_dialog)
		rename_dialog.rename_confirmed.connect(_on_rename_confirmed)
	
	# 设置验证函数
	var validate_func = func(new_name: String) -> String:
		if not explorer_state:
			return "验证失败"
		
		# 检查名称唯一性
		var parent_path = explorer_state.get_parent_folder(path)
		if parent_path:
			# 构建父路径字符串
			var parent_path_str = ""
			if parent_path == explorer_state.root_folder:
				parent_path_str = "root"
			elif folder_manager and folder_manager.has_method("_get_folder_path"):
				parent_path_str = folder_manager._get_folder_path(parent_path)
			
			if not explorer_state.is_name_unique(parent_path_str, new_name):
				return "名称已存在"
		
		return ""
	
	# 弹窗前，关闭当前窗口的其它可见 AcceptDialog，避免“exclusive child”冲突
	_ensure_no_exclusive_child_window()
	
	# 设置并显示对话框
	rename_dialog.setup_rename(current_name, validate_func)
	rename_dialog.popup_centered()

func _handle_delete_action(path: String) -> void:
	# 禁止删除根目录或空路径，避免报错
	if path == "root" or path == "":
		return
	if explorer_state:
		explorer_state.delete_item(path)

func _handle_properties_action(path: String) -> void:
	# TODO: 实现属性对话框
	print("属性: ", path)

func _handle_new_folder_action() -> void:
	if folder_manager and folder_manager.has_method("_create_new_folder"):
		folder_manager._create_new_folder()

func _handle_paste_action() -> void:
	# TODO: 实现粘贴功能
	print("粘贴")

func _handle_refresh_action() -> void:
	if folder_manager and folder_manager.has_method("refresh_current_folder"):
		folder_manager.refresh_current_folder()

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
