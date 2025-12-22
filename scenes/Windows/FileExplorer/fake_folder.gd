@tool
extends Control
# 添加folder_resource参数
class_name Folder

signal folder_open(folder:FolderResource)

@export var folder_name:String
@export var file:PackedScene
@export var files:Array[FileResource]
@export var sub_folders:Array[FolderResource]
var folder_resource: FolderResource = null
# Called when the node enters the scene tree for the first time.

@onready var file_name: Label = $VBoxContainer/FileName

var last_click_time:float
var max_double_click_time:float = 300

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
	files = res.files
	sub_folders = res.sub_folders


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT && event.is_pressed():
		var current_time = Time.get_ticks_msec()
		if current_time - last_click_time < max_double_click_time:
			folder_open.emit(folder_resource)
			last_click_time = 0.0
		else:
			last_click_time = current_time
