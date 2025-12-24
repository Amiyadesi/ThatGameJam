extends VBoxContainer

@onready var prev: Button = %Prev
@onready var next: Button = %Next
@onready var screen: Button = %Screen
@onready var relode: Button = %Relode
@onready var search_line: LineEdit = %SearchLine
@onready var folder_hierarchy: HBoxContainer = %FolderHierarchy

const FileContainerScene := preload("uid://cr6586vv2suxt")
const SearchEngineScript = preload("res://scenes/Windows/FileExplorer/search_engine.gd")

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
var main_folder: FolderContainer

func _ready() -> void:
	# 初始化导航栈
	navigation_stack = NavigationStack.new()
	navigation_stack.push("root")
	
	# 获取全局状态
	explorer_state = get_tree().get_first_node_in_group("explorer_state")
	
	# 创建主文件夹容器
	main_folder = FileContainerScene.instantiate()
	main_folder.current_folder = preload("res://resources/file/folder.tres")
	containers.clear()
	containers.append(main_folder)
	main_folder.visible = true
	main_folder.connect("spawn_container", Callable(self, "_on_spawn_container"))
	add_child(main_folder)

	# 为容器注入依赖，设置当前路径并加载
	current_path = "root"
	if explorer_state and is_instance_valid(main_folder):
		# 用 explorer_state 的 root_folder 替换 preload 的 root，避免路径不一致
		if explorer_state.root_folder:
			main_folder.current_folder = explorer_state.root_folder
		# 注入依赖：容器需要访问 manager/explorer_state
		if main_folder.has_method("load_and_add_folder"):
			main_folder.folder_manager = self
			main_folder.explorer_state = explorer_state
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
	
	# 连接窗口的玩家进入事件
	_connect_to_window_events()

func _deposit_player_files() -> void:
	"""Deposit files from player's bag into the current folder"""
	# Get player reference
	var player = Global.player
	if not player:
		push_warning("Player reference not available, skipping file deposit")
		return
	
	# Check if player has files in bag
	if not player.has_files_in_bag():
		return
	
	# Get files from player's bag
	var files = player.take_files_from_bag()
	
	# Get current folder from explorer_state
	if not explorer_state:
		push_warning("ExplorerState not available, files remain in player bag")
		# Put files back in bag since we couldn't deposit them
		for file_res in files:
			player.add_file_to_bag(file_res)
		return
	
	var current_folder = explorer_state.get_item_at_path(current_path)
	if not (current_folder is FolderResource):
		push_warning("Current path is not a folder, files remain in player bag")
		# Put files back in bag since we couldn't deposit them
		for file_res in files:
			player.add_file_to_bag(file_res)
		return
	
	# Add each file to the current folder
	for file_res in files:
		current_folder.files.append(file_res)
		current_folder.modified_time = int(Time.get_unix_time_from_system())
		explorer_state.emit_signal("file_system_changed", "created", current_path + "/" + file_res.file_name)
	
	# Refresh the display if files were added
	if files.size() > 0:
		refresh_current_folder()

func _connect_to_window_events() -> void:
	"""Connect to the parent window's traveler enter event"""
	# 向上查找父窗口
	var window = _find_parent_window()
	if window and window is DefaultWindow:
		# 如果窗口已经有玩家在内，立即存入文件
		if not window._travelers_inside.is_empty():
			_deposit_player_files()
		# 注意：DefaultWindow 没有直接的信号，我们需要通过其他方式监听
		# 由于没有信号，我们使用轮询方式检查玩家是否进入
		_start_player_detection()
	else:
		push_warning("Could not find parent DefaultWindow for FolderManager")

func _find_parent_window() -> Node:
	"""Find the parent DefaultWindow"""
	var parent = get_parent()
	while parent != null:
		if parent is DefaultWindow:
			return parent
		parent = parent.get_parent()
	return null

var _player_detection_timer: Timer = null
var _player_was_inside: bool = false

func _start_player_detection() -> void:
	"""Start polling to detect when player enters the window"""
	if _player_detection_timer != null:
		return
	
	_player_detection_timer = Timer.new()
	_player_detection_timer.wait_time = 0.1  # 检查频率：每0.1秒
	_player_detection_timer.timeout.connect(_check_player_entered)
	add_child(_player_detection_timer)
	_player_detection_timer.start()

func _check_player_entered() -> void:
	"""Check if player has entered the window"""
	var window = _find_parent_window()
	if not window or not window is DefaultWindow:
		return
	
	var player_inside = not window._travelers_inside.is_empty()
	
	# 检测玩家从外部进入窗口的时刻
	if player_inside and not _player_was_inside:
		_on_player_entered_window()
	
	_player_was_inside = player_inside

func _on_player_entered_window() -> void:
	"""Called when player enters the window"""
	print("Player entered file explorer window - depositing files from bag")
	_deposit_player_files()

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
		_update_navigation_buttons()
		_update_breadcrumb()
		return

	# 不存在则新建
	var container: FolderContainer = FileContainerScene.instantiate()
	container.current_folder = folder_res
	container.folder_manager = self
	container.explorer_state = explorer_state
	# 容器会在自己的_ready中创建context_menu
	
	container.visible = true
	# 连接spawn_container信号，这样子文件夹也能打开
	container.connect("spawn_container", Callable(self, "_on_spawn_container"))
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
	_update_navigation_buttons()
	_update_breadcrumb()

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
	
	# 解析当前路径
	var path_parts: Array[String] = []
	if current_path == "root" or current_path == "":
		path_parts = ["root"]
	else:
		var parts = current_path.split("/")
		for p in parts:
			if p != "":
				path_parts.append(p)
	
	# 获取现有子节点
	var existing_children = folder_hierarchy.get_children()
	var existing_count = existing_children.size()
	
	# 更新或创建按钮和分隔符
	var accumulated_path = ""
	var child_index = 0
	
	for i in range(path_parts.size()):
		# 添加分隔符（除了第一个）
		if i > 0:
			if child_index < existing_count:
				var separator = existing_children[child_index]
				if separator is Label:
					separator.text = " > "
				else:
					# 类型不对，替换
					separator.queue_free()
					var new_sep = Label.new()
					new_sep.text = " > "
					folder_hierarchy.add_child(new_sep)
					folder_hierarchy.move_child(new_sep, child_index)
			else:
				var separator = Label.new()
				separator.text = " > "
				folder_hierarchy.add_child(separator)
			child_index += 1
		
		# 计算路径
		if i == 0:
			accumulated_path = path_parts[i]
		else:
			accumulated_path += "/" + path_parts[i]
		
		var btn_path = accumulated_path if accumulated_path == "root" else accumulated_path
		var btn_text = path_parts[i] if path_parts[i] != "root" else "main"
		
		# 添加或更新按钮
		if child_index < existing_count:
			var btn = existing_children[child_index]
			if btn is Button:
				btn.text = btn_text
				# 断开旧连接，重新连接
				if btn.pressed.is_connected(_on_breadcrumb_pressed):
					btn.pressed.disconnect(_on_breadcrumb_pressed)
				btn.pressed.connect(_on_breadcrumb_pressed.bind(btn_path))
			else:
				# 类型不对，替换
				btn.queue_free()
				var new_btn = Button.new()
				new_btn.text = btn_text
				new_btn.pressed.connect(_on_breadcrumb_pressed.bind(btn_path))
				folder_hierarchy.add_child(new_btn)
				folder_hierarchy.move_child(new_btn, child_index)
		else:
			var btn = Button.new()
			btn.text = btn_text
			btn.pressed.connect(_on_breadcrumb_pressed.bind(btn_path))
			folder_hierarchy.add_child(btn)
		child_index += 1
	
	# 删除多余的子节点
	while child_index < existing_children.size():
		var extra = existing_children[child_index]
		extra.queue_free()
		child_index += 1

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

func _on_file_system_changed(_change_type: String, _item_path: String) -> void:
	# 文件系统变化时刷新当前视图
	refresh_current_folder()

func _on_navigation_changed() -> void:
	# 导航变化时同步UI
	_update_navigation_buttons()
	_update_breadcrumb()

func perform_search(query: String) -> void:
	if not explorer_state or not explorer_state.root_folder:
		return
	
	# 使用搜索引擎进行搜索
	var results = SearchEngineScript.search_recursive(query, explorer_state.root_folder)
	
	# 显示搜索结果
	_display_search_results(results)

func _display_search_results(results: Array[SearchEngineScript.SearchResult]) -> void:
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

func _display_search_result(container: FolderContainer, result: SearchEngineScript.SearchResult) -> void:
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

func _on_search_result_input(event: InputEvent, result: SearchEngineScript.SearchResult) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		# 点击搜索结果时导航到对应文件夹
		var target_path = result.item_path
		
		if result.item_type == "folder":
			navigate_to(target_path)
		else:
			# 对于文件，导航到其所在文件夹
			navigate_to(result.parent_path)

# ============ 键盘快捷键支持 ============

# 当前选中的项目路径
var selected_item_path: String = ""

func set_selected_item(path: String) -> void:
	selected_item_path = path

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
			# 在当前可见容器中创建新文件夹
			for container in containers:
				if container.visible:
					container._handle_new_folder_action()
					break
			handled = true
		
		# F5: 刷新
		elif event.keycode == KEY_F5:
			refresh_current_folder()
			handled = true
		
		# Ctrl + C: 复制
		elif event.keycode == KEY_C and event.ctrl_pressed:
			if selected_item_path != "" and explorer_state:
				explorer_state.copy_item(selected_item_path)
			handled = true
		
		# Ctrl + X: 剪切
		elif event.keycode == KEY_X and event.ctrl_pressed:
			if selected_item_path != "" and explorer_state:
				explorer_state.cut_item(selected_item_path)
			handled = true
		
		# Ctrl + V: 粘贴
		elif event.keycode == KEY_V and event.ctrl_pressed:
			# 在当前可见容器中粘贴
			for container in containers:
				if container.visible:
					container._handle_paste_action()
					break
			handled = true
		
		# Delete: 删除
		elif event.keycode == KEY_DELETE:
			if selected_item_path != "":
				if explorer_state:
					explorer_state.delete_item(selected_item_path)
					selected_item_path = ""
					refresh_current_folder()
			handled = true
		
		# F2: 重命名
		elif event.keycode == KEY_F2:
			if selected_item_path != "":
				_start_rename(selected_item_path)
			handled = true
		
		if handled:
			get_viewport().set_input_as_handled()

func _start_rename(path: String) -> void:
	"""开始重命名操作"""
	# 找到对应的容器和项目
	for container in containers:
		if container.visible and container.has_method("start_rename_for_path"):
			container.start_rename_for_path(path)
			break
