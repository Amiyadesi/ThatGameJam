extends Resource
class_name FileResource

@export var icon: Texture2D
@export var file_name: String
@export var file_type: String = ""  # "txt", "mp3", "png", "software", etc.
@export var created_time: int = 0
@export var modified_time: int = 0

@export_group("Contents")
@export_multiline var text: String
@export var texture: Texture2D
@export var stream: AudioStream

func validate_name(name: String) -> bool:
	"""验证文件名的合法性"""
	if name.strip_edges() == "":
		return false
	
	var invalid_chars = ['/', '\\', ':', '*', '?', '"', '<', '>', '|']
	for c in invalid_chars:
		if name.contains(c):
			return false
	
	return true
