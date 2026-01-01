extends Resource
class_name FileResource

@export var icon: Texture2D
@export var file_name: String  # 内部名称（用于保存/查找）
@export var file_type: String = ""  # "txt", "mp3", "png", "software", etc.
@export var created_time: int = 0
@export var modified_time: int = 0

@export_group("Contents")
@export_multiline var text: String
@export var texture: Texture2D
@export var stream: AudioStream

@export_group("Executable")
@export var is_exe: bool = false
@export var exe_window_scene: String = ""  # Path to the window scene for exe files

func get_display_name() -> String:
	"""获取显示名称（翻译后的名称 + 扩展名）"""
	# 获取扩展名和基础名
	var ext = file_name.get_extension()
	var base_name = file_name.get_basename()
	
	# 尝试翻译基础名称
	var translated_base = tr(base_name)
	
	# 如果翻译后和原名相同，说明没有翻译键，直接返回原名
	if translated_base == base_name:
		return file_name
	
	# 如果有扩展名，添加回去
	if ext != "":
		return translated_base + "." + ext
	else:
		return translated_base

func validate_name(name: String) -> bool:
	"""验证文件名的合法性"""
	if name.strip_edges() == "":
		return false
	
	var invalid_chars = ['/', '\\', ':', '*', '?', '"', '<', '>', '|']
	for c in invalid_chars:
		if name.contains(c):
			return false
	
	return true
