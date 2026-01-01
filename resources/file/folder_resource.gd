extends Resource
class_name FolderResource

@export var folder_name: String  # 内部名称（用于保存/查找）
@export var files: Array[FileResource] = []
@export var sub_folders: Array[FolderResource] = []
@export var created_time: int = 0
@export var modified_time: int = 0
@export var is_special: bool = false  # 标记特殊文件夹（如"屏幕"）

func get_display_name() -> String:
	"""获取显示名称（翻译后的名称）"""
	# 尝试翻译文件夹名
	var translated = tr(folder_name)
	
	# 如果翻译后和原名相同，说明没有翻译键，直接返回原名
	if translated == folder_name:
		return folder_name
	
	return translated

func find_item(name: String) -> Resource:
	"""查找指定名称的文件或文件夹（使用内部名称）"""
	for file in files:
		if file.file_name == name:
			return file
	for folder in sub_folders:
		if folder.folder_name == name:
			return folder
	return null

func has_item(name: String) -> bool:
	"""检查是否存在指定名称的项目"""
	return find_item(name) != null
