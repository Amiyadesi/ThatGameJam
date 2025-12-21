@tool
extends Control
# 添加folder_resource参数
class_name Folder

@export var folder_name:String
@export var file:PackedScene
@export var files:Array[FileResource]
@export var sub_folders:Array[FolderResource]
var folder_resource: FolderResource = null
# Called when the node enters the scene tree for the first time.

@onready var file_name: Label = $VBoxContainer/FileName

func _ready() -> void:
	file_name.text = folder_name


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		file_name.text = folder_name

# 加载 FolderResource 资源到 Folder
func load_from_resource(res: FolderResource) -> void:
	if res == null:
		return
	folder_resource = res
	folder_name = res.folder_name
	files = res.flies
	sub_folders = res.sub_folders
