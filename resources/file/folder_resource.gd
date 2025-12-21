extends Resource
class_name FolderResource

@export var folder_name: String
@export var files: Array[FileResource] = []
@export var sub_folders: Array[FolderResource] = []
@export var created_time: int = 0
@export var modified_time: int = 0
@export var is_special: bool = false  # 标记特殊文件夹（如"屏幕"）

func find_item(name: String) -> Resource:
	"""查找指定名称的文件或文件夹"""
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
