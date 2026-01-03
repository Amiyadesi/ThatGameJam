extends Node
class_name ExplorerState

# 增强的信号系统
signal file_system_changed(change_type: String, item_path: String)
signal navigation_changed()
signal recycle_bin_changed()
signal screen_folder_synced()
signal clipboard_changed()

# 剪贴板数据
class ClipboardData:
	var source_path: String = ""
	var is_cut: bool = false  # true = 剪切, false = 复制
	var item_resource: Resource = null
	
	func clear() -> void:
		source_path = ""
		is_cut = false
		item_resource = null
	
	func is_empty() -> bool:
		return source_path == "" or item_resource == null

var clipboard: ClipboardData = ClipboardData.new()

# 文件系统根节点
var root_folder: FolderResource

# 回收站（增强版）
class DeletedItem:
	var original_path: String
	var item_name: String
	var item_type: String  # "file", "folder", "software"
	var deleted_time: int
	var resource_data: Resource
	var parent_path: String
	
	func _init(path: String, type: String, data: Resource):
		original_path = path
		item_type = type
		resource_data = data
		deleted_time = int(Time.get_unix_time_from_system())
		
		var parts = path.rsplit("/", true, 1)
		if parts.size() == 2:
			parent_path = parts[0]
			item_name = parts[1]
		else:
			parent_path = ""
			item_name = path

var recycle_bin: Array[DeletedItem] = []

func _ready() -> void:
	add_to_group("explorer_state")
	_initialize_file_system()
	
	# 监听文件系统变化，自动同步 Screen 文件夹
	file_system_changed.connect(_on_file_system_changed)

func _initialize_file_system() -> void:
	# 创建根文件夹
	if root_folder == null:
		# 尝试从资源文件加载
		var folder_resource = load("res://resources/file/folder.tres")
		if folder_resource:
			root_folder = folder_resource
			# 确保所有文件和文件夹都有时间戳和类型
			_ensure_metadata(root_folder)
			# 确保 Screen 文件夹存在
			_ensure_screen_folder()
	
	# 不再自动调用 _delayed_sync_screen()
	# 改为由 fake_screen 主动调用 force_initial_sync()

func force_initial_sync() -> void:
	"""强制初始同步（由 fake_screen 主动调用）"""
	DebugHelper.log("[ExplorerState] 开始强制初始同步...")
	
	# 首次启动时，从桌面读取现有软件到 Screen 文件夹（仅添加桌面上的系统图标）
	_read_desktop_to_screen()
	
	# 添加调试控制台到 Screen 文件夹（如果不存在）
	_ensure_debug_console_in_screen()
	
	# 删除桌面上除了文件管理器之外的所有系统图标
	_remove_desktop_system_icons()
	
	# 然后同步 Screen 文件夹到桌面（这会显示 folder.tres 中的所有内容）
	sync_screen_folder()
	
	DebugHelper.log("[ExplorerState] 强制初始同步完成")

func _ensure_metadata(folder: FolderResource) -> void:
	"""递归确保所有文件和文件夹都有完整的元数据"""
	var current_time = int(Time.get_unix_time_from_system())
	
	# 确保文件夹有时间戳
	if folder.created_time == 0:
		folder.created_time = current_time
	if folder.modified_time == 0:
		folder.modified_time = current_time
	
	# 确保所有文件有完整元数据
	for file in folder.files:
		if file.created_time == 0:
			file.created_time = current_time
		if file.modified_time == 0:
			file.modified_time = current_time
		if file.file_type == "":
			file.file_type = file.file_name.get_extension()
	
	# 递归处理子文件夹
	for subfolder in folder.sub_folders:
		_ensure_metadata(subfolder)

# ============ 路径解析和验证 ============

func parse_path(path: String) -> Array:
	"""将路径字符串解析为路径组件数组"""
	if path == "" or path == "root":
		return []
	return path.replace("root/", "").split("/")

func path_exists(path: String) -> bool:
	"""检查路径是否存在"""
	return get_item_at_path(path) != null

# 提供从资源反推完整路径的工具方法，供 FolderManager 计算 current_path
func _dfs_find_path(folder: FolderResource, base_path: String, target: Resource) -> String:
	if folder == target:
		return base_path
	# 先找子文件夹
	for sub in folder.sub_folders:
		var sub_path := base_path + "/" + sub.folder_name if base_path != "root" else "root/" + sub.folder_name
		var found := _dfs_find_path(sub, sub_path, target)
		if found != "":
			return found
	# 再找文件
	for f in folder.files:
		if f == target:
			return base_path + "/" + f.file_name if base_path != "root" else "root/" + f.file_name
	return ""

func get_path_of_item(res: Resource) -> String:
	if res == null:
		return ""
	if res == root_folder:
		return "root"
	return _dfs_find_path(root_folder, "root", res)

func get_item_at_path(path: String) -> Resource:
	"""获取指定路径的文件或文件夹"""
	var debug_console = get_tree().get_first_node_in_group("debug_console")
	
	if path == "root" or path == "":
		return root_folder
	
	var parts = parse_path(path)
	var current: Resource = root_folder
	
	if debug_console:
		debug_console.add_info("[ExplorerState.get_item_at_path] Looking for: " + path)
		debug_console.add_info("[ExplorerState.get_item_at_path] Path parts: " + str(parts))
	
	for part in parts:
		if current is FolderResource:
			var found = false
			for subfolder in current.sub_folders:
				if subfolder.folder_name == part:
					current = subfolder
					found = true
					if debug_console:
						debug_console.add_info("[ExplorerState.get_item_at_path] Found folder: " + part)
					break
			
			if not found:
				for file in current.files:
					if file.file_name == part:
						current = file
						found = true
						if debug_console:
							debug_console.add_info("[ExplorerState.get_item_at_path] Found file: " + part)
							if file.file_type == "txt":
								debug_console.add_info("[ExplorerState.get_item_at_path] File text length: " + str(file.text.length()))
						break
			
			if not found:
				if debug_console:
					debug_console.add_error("[ExplorerState.get_item_at_path] Part not found: " + part)
				return null
		else:
			if debug_console:
				debug_console.add_error("[ExplorerState.get_item_at_path] Current is not a folder")
			return null
	
	return current

func get_parent_folder(path: String) -> FolderResource:
	"""获取指定路径的父文件夹"""
	var parts = parse_path(path)
	if parts.is_empty():
		return null
	
	parts.pop_back()
	var parent_path = "root"
	if not parts.is_empty():
		parent_path = "root/" + "/".join(parts)
	
	var parent = get_item_at_path(parent_path)
	if parent is FolderResource:
		return parent
	return null

func validate_name(item_name: String) -> bool:
	"""验证文件/文件夹名称的合法性"""
	if item_name.strip_edges() == "":
		return false
	
	var invalid_chars = ['/', '\\', ':', '*', '?', '"', '<', '>', '|']
	for c in invalid_chars:
		if item_name.contains(c):
			return false
	
	return true

func is_name_unique(parent_path: String, item_name: String) -> bool:
	"""检查名称在父文件夹中是否唯一"""
	var parent = get_item_at_path(parent_path)
	if parent is FolderResource:
		return not parent.has_item(item_name)
	return false

# ============ 文件系统操作 ============

func create_folder(parent_path: String, folder_name: String) -> bool:
	"""在指定路径创建新文件夹"""
	if not validate_name(folder_name):
		push_error("Invalid folder name: " + folder_name)
		return false
	
	var parent = get_item_at_path(parent_path)
	if not (parent is FolderResource):
		push_error("Parent path is not a folder: " + parent_path)
		return false
	
	if parent.has_item(folder_name):
		push_error("Item already exists: " + folder_name)
		return false
	
	var new_folder = FolderResource.new()
	new_folder.folder_name = folder_name
	new_folder.created_time = int(Time.get_unix_time_from_system())
	new_folder.modified_time = new_folder.created_time
	
	parent.sub_folders.append(new_folder)
	parent.modified_time = int(Time.get_unix_time_from_system())
	
	var full_path = parent_path + "/" + folder_name if parent_path != "root" else "root/" + folder_name
	emit_signal("file_system_changed", "created", full_path)
	
	
	return true

func delete_item(item_path: String) -> bool:
	"""删除指定路径的文件或文件夹（移动到回收站）"""
	var item = get_item_at_path(item_path)
	if item == null:
		push_error("Item not found: " + item_path)
		return false
	
	if item == root_folder:
		push_error("Cannot delete root folder")
		return false
	
	var parent = get_parent_folder(item_path)
	if parent == null:
		push_error("Parent folder not found")
		return false
	
	# 确定项目类型
	var item_type = "file"
	if item is FolderResource:
		item_type = "folder"
		parent.sub_folders.erase(item)
	elif item is FileResource:
		if item.file_type == "software":
			item_type = "software"
		parent.files.erase(item)
	
	# 添加到回收站
	var deleted = DeletedItem.new(item_path, item_type, item)
	recycle_bin.append(deleted)
	
	parent.modified_time = int(Time.get_unix_time_from_system())
	
	emit_signal("file_system_changed", "deleted", item_path)
	emit_signal("recycle_bin_changed")
	

	
	return true

func rename_item(old_path: String, new_name: String) -> bool:
	"""重命名文件或文件夹"""
	if not validate_name(new_name):
		push_error("Invalid name: " + new_name)
		return false
	
	var item = get_item_at_path(old_path)
	if item == null:
		push_error("Item not found: " + old_path)
		return false
	
	if item == root_folder:
		push_error("Cannot rename root folder")
		return false
	
	var parent = get_parent_folder(old_path)
	if parent == null:
		push_error("Parent folder not found")
		return false
	
	if parent.has_item(new_name):
		push_error("Name already exists: " + new_name)
		return false
	
	# 重命名
	if item is FolderResource:
		item.folder_name = new_name
	elif item is FileResource:
		item.file_name = new_name
	
	item.modified_time = int(Time.get_unix_time_from_system())
	parent.modified_time = int(Time.get_unix_time_from_system())
	
	var new_path = old_path.rsplit("/", true, 1)[0] + "/" + new_name
	emit_signal("file_system_changed", "renamed", new_path)
	
	
	return true

func move_item(from_path: String, to_path: String) -> bool:
	"""移动文件或文件夹到新位置"""
	var item = get_item_at_path(from_path)
	if item == null or item == root_folder:
		return false
	
	var target_folder = get_item_at_path(to_path)
	if not (target_folder is FolderResource):
		return false
	
	# 如果目标是 Screen 文件夹，检查是否允许
	if to_path == "root/Screen" or to_path.begins_with("root/Screen/"):
		if not can_add_to_screen(item):
			push_error("Cannot add File Explorer to Screen folder")
			return false
	
	var source_parent = get_parent_folder(from_path)
	if source_parent == null:
		return false
	
	var item_name = ""
	if item is FolderResource:
		item_name = item.folder_name
		if target_folder.has_item(item_name):
			return false
		source_parent.sub_folders.erase(item)
		target_folder.sub_folders.append(item)
	elif item is FileResource:
		item_name = item.file_name
		if target_folder.has_item(item_name):
			return false
		source_parent.files.erase(item)
		target_folder.files.append(item)
	
	source_parent.modified_time = int(Time.get_unix_time_from_system())
	target_folder.modified_time = int(Time.get_unix_time_from_system())
	
	# 发出变化事件并返回
	var new_full_path = (to_path + "/" + item_name) if to_path != "root" else ("root/" + item_name)
	emit_signal("file_system_changed", "moved", new_full_path)
	
	return true

# ============ 回收站操作 ============

func restore_from_bin(deleted_item: DeletedItem) -> bool:
	"""从回收站恢复文件"""
	if not recycle_bin.has(deleted_item):
		return false
	
	# 确保父文件夹存在
	var parent = get_item_at_path(deleted_item.parent_path)
	if parent == null:
		# 尝试重建父文件夹结构
		if not _rebuild_parent_path(deleted_item.parent_path):
			push_error("Cannot rebuild parent path: " + deleted_item.parent_path)
			return false
		parent = get_item_at_path(deleted_item.parent_path)
	
	if not (parent is FolderResource):
		return false
	
	# 检查名称冲突
	if parent.has_item(deleted_item.item_name):
		push_error("Item already exists: " + deleted_item.item_name)
		return false
	
	# 恢复项目
	if deleted_item.item_type == "folder":
		parent.sub_folders.append(deleted_item.resource_data)
	else:
		parent.files.append(deleted_item.resource_data)
	
	recycle_bin.erase(deleted_item)
	
	
	emit_signal("file_system_changed", "restored", deleted_item.original_path)
	emit_signal("recycle_bin_changed")

	
	
	return true

func _rebuild_parent_path(path: String) -> bool:
	"""重建不存在的父文件夹路径"""
	var parts = parse_path(path)
	var current_path = "root"
	
	for part in parts:
		var next_path = current_path + "/" + part if current_path != "root" else "root/" + part
		var next_folder = get_item_at_path(next_path)
		
		if next_folder == null:
			# 创建缺失的文件夹
			if not create_folder(current_path, part):
				return false
			next_folder = get_item_at_path(next_path)
		
		if not (next_folder is FolderResource):
			return false
		
		current_path = next_path
	
	return true

func empty_recycle_bin() -> void:
	"""清空回收站"""
	recycle_bin.clear()
	
	emit_signal("recycle_bin_changed")


# ============ 屏幕文件夹同步 ============

func sync_screen_folder() -> void:
	"""同步屏幕文件夹与主屏幕软件"""
	var screen_folder = get_item_at_path("root/Screen")
	if not (screen_folder is FolderResource):
		DebugHelper.warning("[ExplorerState] Screen folder not found!")
		return
	
	DebugHelper.log("[ExplorerState] Syncing Screen folder - %d folders, %d files" % [screen_folder.sub_folders.size(), screen_folder.files.size()])
	
	# 获取主屏幕软件列表
	var main_screen = get_tree().get_first_node_in_group("main_screen")
	if main_screen == null:
		DebugHelper.warning("[ExplorerState] Main screen not found!")
		return
	
	# 获取软件容器
	var software_container = main_screen.soft_ware_container
	if software_container == null:
		DebugHelper.warning("[ExplorerState] Software container not found!")
		return
	
	# 收集现有的系统图标和 Screen 文件夹图标
	var system_icons: Array[Node] = []
	var screen_icons: Array[Node] = []
	
	for child in software_container.get_children():
		if child.has_meta("system_icon") and child.get_meta("system_icon"):
			# 系统图标（文件管理器、回收站等）
			system_icons.append(child)
		elif child.has_meta("item_type"):
			# Screen 文件夹中的图标
			screen_icons.append(child)
	
	DebugHelper.log("[ExplorerState] Removing %d screen icons, keeping %d system icons" % [screen_icons.size(), system_icons.size()])
	
	# 删除所有 Screen 文件夹图标（但保留系统图标）
	for icon in screen_icons:
		icon.queue_free()
	
	# 按顺序添加 Screen 文件夹中的项目
	for folder in screen_folder.sub_folders:
		DebugHelper.log("[ExplorerState] Creating desktop icon for folder: %s" % folder.folder_name)
		_create_desktop_icon(folder, software_container)
	
	for file in screen_folder.files:
		DebugHelper.log("[ExplorerState] Creating desktop icon for file: %s" % file.file_name)
		_create_desktop_icon(file, software_container)
	
	emit_signal("screen_folder_synced")
	DebugHelper.log("[ExplorerState] Screen folder sync complete")

func _create_desktop_icon(item: Resource, container: Control) -> void:
	"""创建桌面图标"""
	var icon_scene = load("res://scenes/Screens/fake_soft_ware.tscn")
	if not icon_scene:
		push_error("Cannot load fake_soft_ware.tscn")
		return
	
	var icon_node = icon_scene.instantiate()
	
	if item is FolderResource:
		# 文件夹图标 - 使用 FileExplorer 图标
		var folder_icon = load("res://assets/icon/FileExplorer.png")
		icon_node.icon = folder_icon if folder_icon else load("res://icon.svg")
		icon_node.text = item.folder_name
		# 使用正确的文件管理器窗口场景路径
		icon_node.open_window = load("res://scenes/Windows/FileExplorer/file_explorer.tscn")
		# 设置元数据，用于打开时定位到该文件夹
		icon_node.set_meta("folder_path", get_path_of_item(item))
		icon_node.set_meta("item_type", "folder")
		icon_node.can_spawn_muti = true
		
	elif item is FileResource:
		# 处理 .exe 文件（桌面应用）
		if item.file_type == "exe" or item.is_exe:
			icon_node.icon = item.icon if item.icon else load("res://icon.svg")
			icon_node.text = item.file_name.replace(".exe", "")  # 移除 .exe 后缀显示
			
			# 优先使用 exe_window_scene 字段，如果为空则使用 text 字段
			var window_path = ""
			var is_recycle_bin = false
			
			if item.exe_window_scene != "":
				window_path = item.exe_window_scene
			elif item.text != "":
				# 从 text 字段解析窗口路径和特殊标记
				var parts = item.text.split("|")
				window_path = parts[0] if parts.size() > 0 else ""
				is_recycle_bin = parts.size() > 1 and parts[1] == "recycle_bin"
			
			# 设置窗口场景
			if window_path != "":
				var window_scene = load(window_path)
				if window_scene:
					icon_node.open_window = window_scene
					DebugHelper.log("[ExplorerState] Loaded exe window: %s for %s" % [window_path, item.file_name])
				else:
					DebugHelper.warning("[ExplorerState] Failed to load exe window: %s" % window_path)
			
			# 设置回收站标记
			if is_recycle_bin:
				icon_node.start_in_recycle_bin = true
			
			icon_node.can_spawn_muti = true
			icon_node.set_meta("item_type", "exe")
			icon_node.set_meta("file_path", get_path_of_item(item))
			icon_node.set_meta("file_resource", item)
		else:
			# 普通文件图标 - 使用文件资源中的图标，如果没有则使用默认图标
			if item.icon:
				icon_node.icon = item.icon
			else:
				# 根据文件类型设置默认图标
				match item.file_type:
					"txt":
						icon_node.icon = load("res://assets/icon/webicon.png")
					"mp3":
						icon_node.icon = load("res://assets/icon/Audio.png")
					"png":
						icon_node.icon = load("res://assets/icon/disc.png")
					_:
						icon_node.icon = load("res://icon.svg")
			
			icon_node.text = item.file_name
			
			# 根据文件类型设置窗口（使用正确的场景路径）
			match item.file_type:
				"txt":
					icon_node.open_window = load("res://scenes/Windows/TxtReader/txt_reader.tscn")
				"mp3":
					icon_node.open_window = load("res://scenes/Windows/AudioPlayer/audio_player.tscn")
				"png":
					# PhotoLook 目录为空，暂时不设置窗口
					pass
			
			# 设置元数据
			icon_node.set_meta("file_path", get_path_of_item(item))
			icon_node.set_meta("file_resource", item)
			icon_node.set_meta("item_type", "file")
			icon_node.can_spawn_muti = true
	
	container.add_child(icon_node)

func _ensure_screen_folder() -> void:
	"""确保 Screen 文件夹存在"""
	if not root_folder:
		return
	
	var screen_folder = null
	for folder in root_folder.sub_folders:
		if folder.folder_name == "Screen":
			screen_folder = folder
			break
	
	if screen_folder == null:
		# 创建 Screen 文件夹
		screen_folder = FolderResource.new()
		screen_folder.folder_name = "Screen"
		screen_folder.is_special = true
		screen_folder.created_time = int(Time.get_unix_time_from_system())
		screen_folder.modified_time = screen_folder.created_time
		root_folder.sub_folders.insert(0, screen_folder)  # 插入到最前面
		print("Created Screen folder")
	else:
		# 标记为特殊文件夹
		screen_folder.is_special = true

func can_add_to_screen(item: Resource) -> bool:
	"""检查项目是否可以添加到 Screen 文件夹"""
	if item is FileResource:
		# 检查是否是文件管理器
		if item.file_type == "software":
			# 检查软件场景是否是文件管理器
			if item.has("software_scene") and item.software_scene:
				var scene_path = item.software_scene.resource_path
				if scene_path.contains("FileExplorer") or scene_path.contains("file_explorer"):
					return false
	return true

func _on_file_system_changed(_change_type: String, item_path: String) -> void:
	"""当文件系统变化时，检查是否需要同步 Screen 文件夹"""
	# 如果变化发生在 Screen 文件夹中，重新同步桌面
	if item_path.begins_with("root/Screen"):
		print("[ExplorerState] Screen folder changed, syncing desktop...")
		call_deferred("sync_screen_folder")

func _delayed_sync_screen() -> void:
	"""延迟同步 Screen 文件夹，等待主屏幕准备好"""
	await get_tree().process_frame
	await get_tree().process_frame  # 等待两帧确保主屏幕完全准备好
	
	# 首次启动时，从桌面读取现有软件到 Screen 文件夹（仅添加桌面上的系统图标）
	_read_desktop_to_screen()
	
	# 添加调试控制台到 Screen 文件夹（如果不存在）
	_ensure_debug_console_in_screen()
	
	# 删除桌面上除了文件管理器之外的所有系统图标
	_remove_desktop_system_icons()
	
	# 然后同步 Screen 文件夹到桌面（这会显示 folder.tres 中的所有内容）
	sync_screen_folder()
	
	DebugHelper.log("[ExplorerState] Screen folder synced to desktop")

func _ensure_debug_console_in_screen() -> void:
	"""确保调试控制台在 Screen 文件夹中（仅在编辑器中）"""
	# 只在编辑器中添加调试控制台
	if not OS.is_debug_build():
		return
	
	var screen_folder = get_item_at_path("root/Screen")
	if not (screen_folder is FolderResource):
		return
	
	# 检查是否已经存在调试控制台
	for file in screen_folder.files:
		if file.file_name == "DebugConsole.exe":
			return  # 已存在，不需要添加
	
	# 创建调试控制台 .exe 文件
	var debug_console = FileResource.new()
	debug_console.file_name = "DebugConsole.exe"
	debug_console.file_type = "exe"
	debug_console.icon = load("res://assets/icon/webicon.png")
	debug_console.created_time = int(Time.get_unix_time_from_system())
	debug_console.modified_time = debug_console.created_time
	debug_console.text = "res://scenes/Windows/DebugConsole/debug_console_window.tscn"
	
	screen_folder.files.append(debug_console)
	print("Added DebugConsole to Screen folder (Debug mode only)")

func _remove_desktop_system_icons() -> void:
	"""删除桌面上除了文件管理器之外的所有系统图标"""
	var main_screen = get_tree().get_first_node_in_group("main_screen")
	if main_screen == null:
		return
	
	var software_container = main_screen.get_node_or_null("VBoxContainer/SoftWareContainer")
	if software_container == null:
		return
	
	# 收集要删除的图标
	var icons_to_remove: Array[Node] = []
	
	for child in software_container.get_children():
		if not child is Control:
			continue
		
		# 检查是否是系统图标
		if child.has_meta("system_icon") and child.get_meta("system_icon"):
			var item_name = child.get("text") if child.get("text") != null else ""
			# 保留文件管理器，删除其他系统图标
			if item_name != "文件管理器" and item_name != "FileExplorer":
				icons_to_remove.append(child)
	
	# 删除收集的图标
	for icon in icons_to_remove:
		icon.queue_free()
	
	print("Removed ", icons_to_remove.size(), " system icons from desktop")

func _read_desktop_to_screen() -> void:
	"""从桌面读取现有软件图标到 Screen 文件夹（仅添加桌面系统图标，不影响 folder.tres 中已有的内容）"""
	var screen_folder = get_item_at_path("root/Screen")
	if not (screen_folder is FolderResource):
		DebugHelper.warning("[ExplorerState] Screen folder not found in _read_desktop_to_screen")
		return
	
	# 获取主屏幕软件列表
	var main_screen = get_tree().get_first_node_in_group("main_screen")
	if main_screen == null:
		DebugHelper.warning("[ExplorerState] Main screen not found in _read_desktop_to_screen")
		return
	
	# 获取软件容器
	var software_container = main_screen.get_node_or_null("VBoxContainer/SoftWareContainer")
	if software_container == null:
		DebugHelper.warning("[ExplorerState] Software container not found in _read_desktop_to_screen")
		return
	
	# 创建一个集合来跟踪已存在的文件名（避免重复）
	var existing_names: Array[String] = []
	for file in screen_folder.files:
		existing_names.append(file.file_name)
	for folder in screen_folder.sub_folders:
		existing_names.append(folder.folder_name)
	
	DebugHelper.log("[ExplorerState] Screen folder already has %d items: %s" % [existing_names.size(), str(existing_names)])
	
	var added_count = 0
	
	# 读取所有桌面图标（仅系统图标，不包括文件管理器）
	for child in software_container.get_children():
		if not child is Control:
			continue
		
		# 只处理系统图标
		var is_system_icon = child.has_meta("system_icon") and child.get_meta("system_icon")
		if not is_system_icon:
			continue
		
		# 获取图标信息
		var item_name = child.get("text") if child.get("text") != null else "Unknown"
		var item_icon = child.get("icon") if child.get("icon") != null else null
		var open_window = child.get("open_window") if child.get("open_window") != null else null
		var is_recycle_bin = child.get("start_in_recycle_bin") if child.get("start_in_recycle_bin") != null else false
		
		# 跳过文件管理器图标（避免递归）
		if item_name == "文件管理器" or item_name == "FileExplorer":
			DebugHelper.log("[ExplorerState] 跳过文件管理器图标")
			continue
		
		# 检查是否已存在（避免重复）
		var exe_name = item_name + ".exe"
		if exe_name in existing_names:
			DebugHelper.log("[ExplorerState] 跳过已存在的桌面图标: %s" % exe_name)
			continue
		
		# 创建 .exe 文件来代表桌面应用
		var exe_file = FileResource.new()
		exe_file.file_name = exe_name
		exe_file.file_type = "exe"
		exe_file.is_exe = true
		exe_file.icon = item_icon if item_icon else load("res://icon.svg")
		exe_file.created_time = int(Time.get_unix_time_from_system())
		exe_file.modified_time = exe_file.created_time
		
		# 存储窗口场景路径和回收站标记到文本字段（用于后续打开）
		if open_window:
			exe_file.text = open_window.resource_path
		
		# 如果是回收站，添加特殊标记
		if is_recycle_bin:
			exe_file.text += "|recycle_bin"
		
		screen_folder.files.append(exe_file)
		existing_names.append(exe_name)
		added_count += 1
		DebugHelper.log("[ExplorerState] 添加桌面应用到 Screen 文件夹: %s" % exe_name)
	
	DebugHelper.log("[ExplorerState] 从桌面添加了 %d 个系统图标到 Screen 文件夹（总共 %d 个项目）" % [added_count, screen_folder.files.size() + screen_folder.sub_folders.size()])

# ============ 剪贴板操作 ============

func copy_item(item_path: String) -> bool:
	"""复制文件或文件夹到剪贴板"""
	var item = get_item_at_path(item_path)
	if item == null or item == root_folder:
		return false
	
	clipboard.source_path = item_path
	clipboard.is_cut = false
	clipboard.item_resource = item
	
	emit_signal("clipboard_changed")
	return true

func cut_item(item_path: String) -> bool:
	"""剪切文件或文件夹到剪贴板"""
	var item = get_item_at_path(item_path)
	if item == null or item == root_folder:
		return false
	
	clipboard.source_path = item_path
	clipboard.is_cut = true
	clipboard.item_resource = item
	
	emit_signal("clipboard_changed")
	return true

func paste_item(target_folder_path: String) -> bool:
	"""粘贴剪贴板中的文件或文件夹到目标文件夹"""
	if clipboard.is_empty():
		push_error("Clipboard is empty")
		return false
	
	var target_folder = get_item_at_path(target_folder_path)
	if not (target_folder is FolderResource):
		push_error("Target is not a folder: " + target_folder_path)
		return false
	
	var source_item = clipboard.item_resource
	var source_path = clipboard.source_path
	
	# 检查是否粘贴到自身或子文件夹
	if source_item is FolderResource:
		if target_folder_path == source_path or target_folder_path.begins_with(source_path + "/"):
			push_error("Cannot paste folder into itself or its subfolder")
			return false
	
	if clipboard.is_cut:
		# 剪切操作：移动文件
		var result = move_item(source_path, target_folder_path)
		if result:
			clipboard.clear()
			emit_signal("clipboard_changed")
		return result
	else:
		# 复制操作：创建副本
		return _copy_item_to_folder(source_item, target_folder, target_folder_path)

func _copy_item_to_folder(source: Resource, target_folder: FolderResource, target_path: String) -> bool:
	"""复制文件或文件夹到目标文件夹"""
	var item_name = ""
	var new_item: Resource
	
	if source is FolderResource:
		item_name = source.folder_name
		# 生成唯一名称
		var unique_name = _get_unique_name(target_folder, item_name)
		# 深度复制文件夹
		new_item = _deep_copy_folder(source, unique_name)
		target_folder.sub_folders.append(new_item)
	elif source is FileResource:
		item_name = source.file_name
		# 生成唯一名称
		var unique_name = _get_unique_name(target_folder, item_name)
		# 复制文件
		new_item = _copy_file(source, unique_name)
		target_folder.files.append(new_item)
	else:
		return false
	
	target_folder.modified_time = int(Time.get_unix_time_from_system())
	
	var new_path = target_path + "/" + (new_item.folder_name if new_item is FolderResource else new_item.file_name)
	if target_path == "root":
		new_path = "root/" + (new_item.folder_name if new_item is FolderResource else new_item.file_name)
	
	emit_signal("file_system_changed", "created", new_path)
	return true

func _get_unique_name(folder: FolderResource, base_name: String) -> String:
	"""在文件夹中生成唯一名称"""
	if not folder.has_item(base_name):
		return base_name
	
	# 分离文件名和扩展名
	var ext = base_name.get_extension()
	var name_without_ext = base_name.get_basename() if ext != "" else base_name
	
	var counter = 1
	var new_name = ""
	while true:
		if ext != "":
			new_name = name_without_ext + " (" + str(counter) + ")." + ext
		else:
			new_name = name_without_ext + " (" + str(counter) + ")"
		
		if not folder.has_item(new_name):
			return new_name
		counter += 1
	
	return base_name  # 不应该到达这里

func _deep_copy_folder(source: FolderResource, new_name: String) -> FolderResource:
	"""深度复制文件夹"""
	var new_folder = FolderResource.new()
	new_folder.folder_name = new_name
	new_folder.is_special = false  # 复制的文件夹不是特殊文件夹
	new_folder.created_time = int(Time.get_unix_time_from_system())
	new_folder.modified_time = new_folder.created_time
	
	# 复制子文件夹
	for sub in source.sub_folders:
		var copied_sub = _deep_copy_folder(sub, sub.folder_name)
		new_folder.sub_folders.append(copied_sub)
	
	# 复制文件
	for file in source.files:
		var copied_file = _copy_file(file, file.file_name)
		new_folder.files.append(copied_file)
	
	return new_folder

func _copy_file(source: FileResource, new_name: String) -> FileResource:
	"""深度复制文件资源"""
	var new_file = FileResource.new()
	new_file.file_name = new_name
	new_file.file_type = source.file_type
	# 深度复制资源（创建新的资源实例）
	if source.icon:
		new_file.icon = source.icon.duplicate() if source.icon.has_method("duplicate") else source.icon
	new_file.text = source.text
	if source.texture:
		new_file.texture = source.texture.duplicate() if source.texture.has_method("duplicate") else source.texture
	if source.stream:
		new_file.stream = source.stream.duplicate() if source.stream.has_method("duplicate") else source.stream
	new_file.created_time = int(Time.get_unix_time_from_system())
	new_file.modified_time = new_file.created_time
	return new_file

func has_clipboard_data() -> bool:
	"""检查剪贴板是否有数据"""
	return not clipboard.is_empty()

func create_file(parent_path: String, file_name: String, file_type: String = "txt") -> bool:
	"""在指定路径创建新文件"""
	if not validate_name(file_name):
		push_error("Invalid file name: " + file_name)
		return false
	
	var parent = get_item_at_path(parent_path)
	if not (parent is FolderResource):
		push_error("Parent path is not a folder: " + parent_path)
		return false
	
	if parent.has_item(file_name):
		push_error("Item already exists: " + file_name)
		return false
	
	var new_file = FileResource.new()
	new_file.file_name = file_name
	new_file.file_type = file_type
	new_file.text = ""
	new_file.created_time = int(Time.get_unix_time_from_system())
	new_file.modified_time = new_file.created_time
	
	# 根据文件类型设置默认图标
	# 使用现有的图标资源，如果不存在则使用 Godot 默认图标
	match file_type:
		"txt":
			# 尝试加载文本文件图标，如果不存在使用默认
			var txt_icon = load("res://assets/icon/webicon.png")
			new_file.icon = txt_icon if txt_icon else load("res://icon.svg")
		"mp3":
			# 使用音频图标
			var audio_icon = load("res://assets/icon/Audio.png")
			new_file.icon = audio_icon if audio_icon else load("res://icon.svg")
		"png":
			# 使用图片图标（可以使用 disc 图标作为占位符）
			var img_icon = load("res://assets/icon/disc.png")
			new_file.icon = img_icon if img_icon else load("res://icon.svg")
		"exe":
			# exe 文件使用默认图标（可以在创建时指定）
			new_file.icon = load("res://icon.svg")
		_:
			# 默认文件图标
			new_file.icon = load("res://icon.svg")
	
	parent.files.append(new_file)
	parent.modified_time = int(Time.get_unix_time_from_system())
	
	var full_path = parent_path + "/" + file_name if parent_path != "root" else "root/" + file_name
	emit_signal("file_system_changed", "created", full_path)
	
	return true

func update_file_content(file_path: String, new_content: String) -> bool:
	"""更新文件内容"""
	var debug_console = get_tree().get_first_node_in_group("debug_console")
	
	if debug_console:
		debug_console.add_info("[ExplorerState] Updating file: " + file_path)
		debug_console.add_info("[ExplorerState] New content length: " + str(new_content.length()))
	
	print("ExplorerState.update_file_content called:")
	print("  file_path: ", file_path)
	print("  new_content length: ", new_content.length())
	
	var item = get_item_at_path(file_path)
	if not (item is FileResource):
		var msg = "Item is not a file: " + file_path
		push_error(msg)
		if debug_console:
			debug_console.add_error("[ExplorerState] " + msg)
		return false
	
	print("  Found file resource, updating content")
	if debug_console:
		debug_console.add_info("[ExplorerState] Found FileResource, updating...")
	
	item.text = new_content
	item.modified_time = int(Time.get_unix_time_from_system())
	
	emit_signal("file_system_changed", "modified", file_path)
	print("  File content updated successfully")
	if debug_console:
		debug_console.add_success("[ExplorerState] File content updated in resource!")
	
	return true

# ============ 存档系统支持 ============

func save_file_system() -> Dictionary:
	"""保存文件系统状态到字典"""
	var data = {
		"root_folder": _deep_copy_folder_for_save(root_folder),
		"recycle_bin": _serialize_recycle_bin()
	}
	return data

func load_file_system(saved_root: FolderResource, saved_recycle_bin: Array) -> void:
	"""从保存的数据加载文件系统"""
	if saved_root != null:
		root_folder = saved_root
		_ensure_metadata(root_folder)
		_ensure_screen_folder()
	
	# 加载回收站
	recycle_bin.clear()
	for item_data in saved_recycle_bin:
		if item_data is Dictionary:
			var deleted_item = _deserialize_deleted_item(item_data)
			if deleted_item:
				recycle_bin.append(deleted_item)
	
	# 重新同步 Screen 文件夹
	call_deferred("_delayed_sync_screen")
	
	emit_signal("file_system_changed", "loaded", "root")
	print("File system loaded from save")

func _deep_copy_folder_for_save(folder: FolderResource) -> FolderResource:
	"""为保存创建文件夹的深度副本"""
	var new_folder = FolderResource.new()
	new_folder.folder_name = folder.folder_name
	new_folder.is_special = folder.is_special
	new_folder.created_time = folder.created_time
	new_folder.modified_time = folder.modified_time
	
	# 复制子文件夹
	for sub in folder.sub_folders:
		var copied_sub = _deep_copy_folder_for_save(sub)
		new_folder.sub_folders.append(copied_sub)
	
	# 复制文件
	for file in folder.files:
		var copied_file = _copy_file(file, file.file_name)
		new_folder.files.append(copied_file)
	
	return new_folder

func _serialize_recycle_bin() -> Array:
	"""序列化回收站数据"""
	var serialized: Array = []
	for item in recycle_bin:
		var item_dict = {
			"original_path": item.original_path,
			"item_name": item.item_name,
			"item_type": item.item_type,
			"deleted_time": item.deleted_time,
			"parent_path": item.parent_path,
			"resource_data": item.resource_data
		}
		serialized.append(item_dict)
	return serialized

func _deserialize_deleted_item(data: Dictionary) -> DeletedItem:
	"""反序列化回收站项目"""
	if not data.has("original_path") or not data.has("item_type") or not data.has("resource_data"):
		return null
	
	var deleted_item = DeletedItem.new(
		data.get("original_path", ""),
		data.get("item_type", "file"),
		data.get("resource_data", null)
	)
	
	if data.has("item_name"):
		deleted_item.item_name = data["item_name"]
	if data.has("deleted_time"):
		deleted_item.deleted_time = data["deleted_time"]
	if data.has("parent_path"):
		deleted_item.parent_path = data["parent_path"]
	
	return deleted_item
