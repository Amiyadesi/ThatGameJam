@tool
extends Area2D
class_name ActFile

@export var icon:Texture2D
@export var file_name:String
@export_group("Contents")
@export_multiline var text:String
@export var texture:Texture2D
@export var stream:AudioStream

@onready var fileicon: Sprite2D = $FileIcon
@onready var filename: Label = $FileName

func _ready() -> void:
	if icon != null:
		fileicon.texture = icon
	filename.text = file_name
	body_entered.connect(on_player_entered)


func on_player_entered(body: Player) -> void:
	monitoring = false
	_add_file()
	die()

func _add_file() -> void:
	var explorer_state = get_tree().get_first_node_in_group("explorer_state")
	if not explorer_state:
		return
	
	# 确定文件类型和目标文件夹
	var file_type = ""
	var target_folder_path = "root/Documents"  # 默认
	
	if text != "":
		file_type = "txt"
		target_folder_path = "root/Documents"
	elif texture != null:
		file_type = "png"
		target_folder_path = "root/Pictures"
	elif stream != null:
		file_type = "mp3"
		target_folder_path = "root/Music"
	else:
		file_type = "err"  # 默认
	
	# 创建 FileResource
	var file_res = FileResource.new()
	file_res.file_name = file_name
	file_res.file_type = file_type
	file_res.icon = icon
	file_res.text = text
	file_res.texture = texture
	file_res.stream = stream
	file_res.created_time = int(Time.get_unix_time_from_system())
	file_res.modified_time = file_res.created_time
	
	# 获取目标文件夹
	var target_folder = explorer_state.get_item_at_path(target_folder_path)
	if target_folder and target_folder is FolderResource:
		target_folder.files.append(file_res)
		target_folder.modified_time = int(Time.get_unix_time_from_system())
		explorer_state.emit_signal("file_system_changed", "created", target_folder_path + "/" + file_name)

func die() -> void:
	var tween := create_tween()
	tween.tween_property(self,"modulate:a",0,.3)
	tween.tween_callback(queue_free)
