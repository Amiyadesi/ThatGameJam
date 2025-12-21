extends Node
class_name ExplorerState

# 增强的信号系统
signal file_system_changed(change_type: String, item_path: String)
signal navigation_changed()
signal recycle_bin_changed()
signal screen_folder_synced()

# 向后兼容的信号
signal files_changed
signal bin_changed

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

# 屏幕文件夹镜像
var screen_folder_mirror: Array = []

# 向后兼容的数据
@export var initial_files: Array[String] = ["readme.txt", "owo.mp3", "todo.txt"]
var files: Array[String] = []
var bin: Array[String] = []

func _ready() -> void:
	files = initial_files.duplicate()
	add_to_group("explorer_state")
	_initialize_file_system()

func _initialize_file_system() -> void:
	# 创建根文件夹
	if root_folder == null:
		# 尝试从资源文件加载
		var folder_resource = load("res://resources/file/folder.tres")
		if folder_resource:
			root_folder = folder_resource
		else:
			# 如果加载失败，创建默认结构
			root_folder = FolderResource.new()
			root_folder.folder_name = "root"
			root_folder.created_time = int(Time.get_unix_time_from_system())
			root_folder.modified_time = root_folder.created_time
			
			# 创建一些默认文件夹
			var documents = FolderResource.new()
			documents.folder_name = "Documents"
			documents.created_time = int(Time.get_unix_time_from_system())
			documents.modified_time = documents.created_time
			root_folder.sub_folders.append(documents)
			
			var screen = FolderResource.new()
			screen.folder_name = "Screen"
			screen.is_special = true
			screen.created_time = int(Time.get_unix_time_from_system())
			screen.modified_time = screen.created_time
			root_folder.sub_folders.append(screen)
			
			# 迁移旧的文件数据
			for file_name in initial_files:
				var file_res = FileResource.new()
				file_res.file_name = file_name
				file_res.file_type = file_name.get_extension()
				file_res.created_time = int(Time.get_unix_time_from_system())
				file_res.modified_time = file_res.created_time
				documents.files.append(file_res)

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
	if path == "root" or path == "":
		return root_folder
	
	var parts = parse_path(path)
	var current: Resource = root_folder
	
	for part in parts:
		if current is FolderResource:
			var found = false
			for subfolder in current.sub_folders:
				if subfolder.folder_name == part:
					current = subfolder
					found = true
					break
			
			if not found:
				for file in current.files:
					if file.file_name == part:
						current = file
						found = true
						break
			
			if not found:
				return null
		else:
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
	emit_signal("files_changed")  # 向后兼容
	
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
	
	# 向后兼容：添加到旧的bin数组
	var item_name = item_path.rsplit("/", true, 1)[-1]
	bin.append(item_name)
	
	parent.modified_time = int(Time.get_unix_time_from_system())
	
	emit_signal("file_system_changed", "deleted", item_path)
	emit_signal("recycle_bin_changed")
	emit_signal("files_changed")  # 向后兼容
	emit_signal("bin_changed")  # 向后兼容
	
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
	emit_signal("files_changed")  # 向后兼容
	
	return true

func move_item(from_path: String, to_path: String) -> bool:
	"""移动文件或文件夹到新位置"""
	var item = get_item_at_path(from_path)
	if item == null or item == root_folder:
		return false
	
	var target_folder = get_item_at_path(to_path)
	if not (target_folder is FolderResource):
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
	emit_signal("files_changed")  # 向后兼容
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
	
	# 向后兼容
	bin.erase(deleted_item.item_name)
	files.append(deleted_item.item_name)
	
	emit_signal("file_system_changed", "restored", deleted_item.original_path)
	emit_signal("recycle_bin_changed")
	emit_signal("bin_changed")  # 向后兼容
	emit_signal("files_changed")  # 向后兼容
	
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
	bin.clear()  # 向后兼容
	
	emit_signal("recycle_bin_changed")
	emit_signal("bin_changed")  # 向后兼容

# ============ 屏幕文件夹同步 ============

func sync_screen_folder() -> void:
	"""同步屏幕文件夹与主屏幕软件"""
	var screen_folder = get_item_at_path("root/Screen")
	if not (screen_folder is FolderResource):
		return
	
	# 获取主屏幕软件列表
	var main_screen = get_tree().get_first_node_in_group("main_screen")
	if main_screen == null:
		return
	
	# TODO: 实现与主屏幕的同步逻辑
	# 这需要访问主屏幕的软件容器
	
	emit_signal("screen_folder_synced")

# ============ 向后兼容方法 ============

func add_file(file_name: String) -> void:
	"""向后兼容：添加文件到Documents文件夹"""
	file_name = file_name.strip_edges()
	if file_name == "":
		return
	if file_name in files:
		return
	
	var file_res = FileResource.new()
	file_res.file_name = file_name
	file_res.file_type = file_name.get_extension()
	file_res.created_time = int(Time.get_unix_time_from_system())
	file_res.modified_time = file_res.created_time
	
	var documents = get_item_at_path("root/Documents")
	if documents is FolderResource:
		documents.files.append(file_res)
	
	files.append(file_name)
	emit_signal("files_changed")

func delete_file(file_name: String) -> void:
	"""向后兼容：删除文件"""
	if file_name in files:
		# 尝试在Documents文件夹中找到并删除
		var path = "root/Documents/" + file_name
		if path_exists(path):
			delete_item(path)
		else:
			# 如果找不到，只更新旧数据
			files.erase(file_name)
			bin.append(file_name)
			emit_signal("files_changed")
			emit_signal("bin_changed")

func restore_file(file_name: String) -> void:
	"""向后兼容：恢复文件"""
	if file_name in bin:
		# 尝试找到对应的DeletedItem
		for item in recycle_bin:
			if item.item_name == file_name:
				restore_from_bin(item)
				return
		
		# 如果找不到，只更新旧数据
		bin.erase(file_name)
		files.append(file_name)
		emit_signal("bin_changed")
		emit_signal("files_changed")

func empty_bin() -> void:
	"""向后兼容：清空回收站"""
	empty_recycle_bin()
