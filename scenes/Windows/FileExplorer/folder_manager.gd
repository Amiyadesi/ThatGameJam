extends VBoxContainer

@onready var prev: Button = %Prev
@onready var next: Button = %Next
@onready var screen: Button = %Screen
@onready var relode: Button = %Relode
@onready var search_line: LineEdit = %SearchLine
@onready var folder_hierarchy: HBoxContainer = %FolderHierarchy

const FileContainerScene := preload("uid://cr6586vv2suxt")
const SearchEngine = preload("res://scenes/Windows/FileExplorer/search_engine.gd")

class NavigationStack:
	var history: Array[String] = []
	var current_index: int = -1
	
	func push(path: String) -> void:
		# 清除前进历史
		if current_index < history.size() - 1:
			history.resize(current_index + 1)
		history.append(path)
		current_index = history.size() - 1
	
	func can_go_back() -> bool:
		return current_index > 0
	
	func can_go_forward() -> bool:
		return current_index < history.size() - 1
	
	func go_back() -> String:
		if can_go_back():
			current_index -= 1
			return history[current_index]
		return ""
	
	func go_forward() -> String:
		if can_go_forward():
			current_index += 1
			return history[current_index]
		return ""
	
	func get_current() -> String:
		if current_index >= 0 and current_index < history.size():
			return history[current_index]
		return "root"

var containers:Array[FolderContainer]
var navigation_stack: NavigationStack
var current_path: String = "root"
var explorer_state: ExplorerState
var context_menu: ContextMenu
var main_folder: FolderContainer

func _ready() -> void:
	main_folder = FileContainerScene.instantiate()
	# 原先这里用 preload 的资源作为 root，改为使用 explorer_state.root_folder 保证一致
	main_folder.current_folder = preload("res://resources/file/folder.tres")
	main_folder.gui_input.connect(_on_container_gui_input.bind(main_folder))
	containers.clear()
	containers.append(main_folder)
	main_folder.visible = true
	main_folder.connect("spawn_container", Callable(self, "_on_spawn_container"))
	add_child(main_folder)
	# 初始化导航栈
	navigation_stack = NavigationStack.new()
	navigation_stack.push("root")
	
	# 获取全局状态
	explorer_state = get_tree().get_first_node_in_group("explorer_state")
	
	# 创建右键菜单
	context_menu = ContextMenu.new()
	add_child(context_menu)
	context_menu.action_selected.connect(_on_context_action)

	# 为容器注入依赖，设置当前路径并加载
	current_path = "root"
	if explorer_state and is_instance_valid(main_folder):
		# 用 explorer_state 的 root_folder 替换 preload 的 root，避免路径不一致
		if explorer_state.root_folder:
			main_folder.current_folder = explorer_state.root_folder
		# 注入依赖：容器需要访问 manager/explorer_state/context_menu
		if main_folder.has_method("load_and_add_folder"):
			main_folder.folder_manager = self
			main_folder.explorer_state = explorer_state
			main_folder.context_menu = context_menu
			main_folder.load_and_add_folder()

	# 连接按钮信号
	if prev:
		prev.pressed.connect(_on_prev_pressed)
	if next:
		next.pressed.connect(_on_next_pressed)
	if screen:
		screen.pressed.connect(_on_screen_pressed)
	if relode:
		relode.pressed.connect(_on_refresh_pressed)
	if search_line:
		search_line.text_changed.connect(_on_search_changed)
	
	# 连接文件系统变化信号
	if explorer_state:
		explorer_state.file_system_changed.connect(_on_file_system_changed)
		explorer_state.navigation_changed.connect(_on_navigation_changed)
	
	_update_breadcrumb()

func _on_spawn_container(folder_res: FolderResource) -> void:
	# 查找是否已存在该容器
	var target_container: FolderContainer = null
	for c in containers:
		if c.current_folder == folder_res:
			target_container = c
			break
	if target_container != null:
		# 只显示已存在的容器，隐藏其他
		for c in containers:
			c.visible = (c == target_container)
		# 更新路径
		if explorer_state and explorer_state.has_method("get_path_of_item"):
			var new_path := explorer_state.get_path_of_item(folder_res)
			if new_path != "":
				current_path = new_path
		# 更新导航栈
		if navigation_stack:
			navigation_stack.push(current_path)
		return

	# 不存在则新建
	var container: FolderContainer = FileContainerScene.instantiate()
	container.current_folder = folder_res
	container.folder_manager = self
	container.explorer_state = explorer_state
	container.context_menu = context_menu
	context_menu.action_selected.connect(container._on_context_action)
	
	container.visible = true
	add_child(container)
	containers.append(container)
	if container.has_method("load_and_add_folder"):
		container.load_and_add_folder()
	# 隐藏其他容器，仅显示目标容器
	for c in containers:
		if c != container:
			c.visible = false
	# 更新路径
	if explorer_state and explorer_state.has_method("get_path_of_item"):
		var new_path := explorer_state.get_path_of_item(folder_res)
		if new_path != "":
			current_path = new_path
	# 更新导航栈
	if navigation_stack:
		navigation_stack.push(current_path)

func navigate_to(path: String, add_to_history: bool = true) -> void:
	# 打开指定路径的文件夹，显示其容器
	if not explorer_state:
		return
	var target := explorer_state.get_item_at_path(path)
	if not (target is FolderResource):
		return
	# 找现有容器（复用）
	var target_container: FolderContainer = null
	for c in containers:
		if c.current_folder == target:
			target_container = c
			break
	if target_container == null:
		_on_spawn_container(target)
		# _on_spawn_container 已经处理了导航栈，直接返回
		_update_navigation_buttons()
		_update_breadcrumb()
		return
	# 显示目标容器、隐藏其他容器
	for c in containers:
		c.visible = (c == target_container)
	# 更新路径并刷新目标容器
	current_path = path
	if add_to_history and navigation_stack:
		navigation_stack.push(path)
	if target_container.has_method("load_and_add_folder"):
		target_container.load_and_add_folder()
	# 更新UI
	_update_navigation_buttons()
	_update_breadcrumb()

func refresh_current_folder() -> void:
	if not explorer_state:
		return
	var folder := explorer_state.get_item_at_path(current_path)
	if not (folder is FolderResource):
		return
	# 找容器并刷新，不存在则创建
	var target_container: FolderContainer = null
	for c in containers:
		if c.current_folder == folder:
			target_container = c
			break
	if target_container == null:
		_on_spawn_container(folder)
		return
	if target_container.has_method("load_and_add_folder"):
		target_container.load_and_add_folder()
	target_container.visible = true
	for c in containers:
		if c != target_container:
			c.visible = false

func _get_folder_path(folder_res: FolderResource) -> String:
	"""获取文件夹的完整路径"""
	if not explorer_state or not explorer_state.root_folder:
		return "root"  # 如果没有根文件夹，返回root
		
	if explorer_state.root_folder == folder_res:
		return "root"
	
	# 递归查找路径
	return _find_path_recursive(folder_res, explorer_state.root_folder, "")

func _find_path_recursive(target: FolderResource, current: FolderResource, path: String) -> String:
	if not current:
		return ""
		
	if current == target:
		return "root/" + path if path != "" else "root"
	
	for subfolder in current.sub_folders:
		var new_path = path + "/" + subfolder.folder_name if path != "" else subfolder.folder_name
		var result = _find_path_recursive(target, subfolder, new_path)
		if result != "":
			return result
	
	return ""



func _update_navigation_buttons() -> void:
	if navigation_stack:
		if prev:
			prev.disabled = not navigation_stack.can_go_back()
		if next:
			next.disabled = not navigation_stack.can_go_forward()

func _update_breadcrumb() -> void:
	if not folder_hierarchy:
		return
	
	# 清除现有按钮
	for child in folder_hierarchy.get_children():
		child.queue_free()
	
	# 分割路径并创建按钮
	var parts = current_path.replace("root/", "").split("/")
	var accumulated_path = ""
	
	for i in range(parts.size()):
		if i > 0:
			var separator = Label.new()
			separator.text = " > "
			folder_hierarchy.add_child(separator)
		
		var btn = Button.new()
		btn.text = parts[i] if parts[i] != "" else "main"
		accumulated_path += parts[i] if i == 0 else "/" + parts[i]
		btn.pressed.connect(_on_breadcrumb_pressed.bind("root/" + accumulated_path if accumulated_path != "" else "root"))
		folder_hierarchy.add_child(btn)

func _on_breadcrumb_pressed(path: String) -> void:
	navigate_to(path)

func _on_prev_pressed() -> void:
	if navigation_stack and navigation_stack.can_go_back():
		var path = navigation_stack.go_back()
		if path != "":
			navigate_to(path, false)  # 不添加到历史

func _on_next_pressed() -> void:
	if navigation_stack and navigation_stack.can_go_forward():
		var path = navigation_stack.go_forward()
		if path != "":
			navigate_to(path, false)  # 不添加到历史

func _on_screen_pressed() -> void:
	# 向上按钮：导航到父文件夹
	if current_path == "root":
		return
	var parent = explorer_state.get_parent_folder(current_path)
	if parent:
		var parent_path = explorer_state.get_path_of_item(parent)
		if parent_path != "":
			navigate_to(parent_path)

func _on_refresh_pressed() -> void:
	refresh_current_folder()

func _on_search_changed(text: String) -> void:
	if text.strip_edges() == "":
		refresh_current_folder()
	else:
		perform_search(text.strip_edges())

func _on_file_system_changed(change_type: String, item_path: String) -> void:
	# 文件系统变化时刷新当前视图
	refresh_current_folder()

func _on_navigation_changed() -> void:
	# 导航变化时同步UI
	_update_navigation_buttons()
	_update_breadcrumb()

func _on_container_gui_input(event: InputEvent, container: FolderContainer) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.is_pressed():
		var global_pos = DisplayServer.mouse_get_position()
		context_menu.show_for_empty_space(global_pos)

func _on_context_action(action: String, target_path: String) -> void:
	match action:
		"new_folder":
			_create_new_folder()
		"refresh":
			refresh_current_folder()
		"paste":
			# TODO: 实现粘贴功能
			pass

func _create_new_folder() -> void:
	if not explorer_state:
		return
	
	# 生成唯一的文件夹名称
	var base_name = "新建文件夹"
	var folder_name = base_name
	var counter = 1
	
	while not explorer_state.is_name_unique(current_path, folder_name):
		folder_name = base_name + str(counter)
		counter += 1
	
	# 创建文件夹
	if explorer_state.create_folder(current_path, folder_name):
		refresh_current_folder()
		# TODO: 进入重命名模式



func perform_search(query: String) -> void:
	if not explorer_state or not explorer_state.root_folder:
		return
	
	# 使用搜索引擎进行搜索
	var results = SearchEngine.search_recursive(query, explorer_state.root_folder)
	
	# 显示搜索结果
	_display_search_results(results)

func _display_search_results(results: Array[SearchEngine.SearchResult]) -> void:
	# 清除当前显示的容器
	for container in containers:
		if container.visible:
			# 清除现有内容
			for child in container.h_flow_container.get_children():
				child.queue_free()
			
			# 显示搜索结果
			if results.is_empty():
				var no_result_label = Label.new()
				no_result_label.text = tr("FileExplorer_NoResults")
				no_result_label.add_theme_font_size_override("font_size", 16)
				container.h_flow_container.add_child(no_result_label)
			else:
				for result in results:
					_display_search_result(container, result)
			break

func _display_search_result(container: FolderContainer, result: SearchEngine.SearchResult) -> void:
	var item_node: Control
	
	if result.item_type == "folder":
		var folder_node = preload("uid://3iuq1ssjsmu3").instantiate()
		if folder_node.has_method("load_from_resource"):
			folder_node.load_from_resource(result.item_resource)
		item_node = folder_node
	else:  # file
		var file_node = preload("uid://cetftgsyjefxx").instantiate()
		if file_node.has_method("load_from_resource"):
			file_node.load_from_resource(result.item_resource)
		item_node = file_node
	
	# 添加点击事件处理
	item_node.gui_input.connect(_on_search_result_input.bind(result))
	
	container.h_flow_container.add_child(item_node)

func _on_search_result_input(event: InputEvent, result: SearchEngine.SearchResult) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		# 点击搜索结果时导航到对应文件夹
		var target_path = result.item_path
		
		if result.item_type == "folder":
			navigate_to(target_path)
		else:
			# 对于文件，导航到其所在文件夹
			navigate_to(result.parent_path)

# ============ 键盘快捷键支持 ============

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	
	if event is InputEventKey and event.is_pressed():
		var handled = false
		
		# Alt + Left: 后退
		if event.keycode == KEY_LEFT and event.alt_pressed:
			_on_prev_pressed()
			handled = true
		
		# Alt + Right: 前进
		elif event.keycode == KEY_RIGHT and event.alt_pressed:
			_on_next_pressed()
			handled = true
		
		# Alt + Up: 向上导航
		elif event.keycode == KEY_UP and event.alt_pressed:
			_on_screen_pressed()
			handled = true
		
		# Ctrl + F: 聚焦搜索框
		elif event.keycode == KEY_F and event.ctrl_pressed:
			if search_line:
				search_line.grab_focus()
				search_line.select_all()
			handled = true
		
		# Ctrl + N: 新建文件夹
		elif event.keycode == KEY_N and event.ctrl_pressed:
			_create_new_folder()
			handled = true
		
		# F5: 刷新
		elif event.keycode == KEY_F5:
			refresh_current_folder()
			handled = true
		
		if handled:
			get_viewport().set_input_as_handled()
