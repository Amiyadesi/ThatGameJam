extends Control

@export var download_folder:FolderResource

@onready var down_load: Button = $VBoxContainer/DownLoad

func _ready() -> void:
	down_load.pressed.connect(_on_download_pressed)
	
	
func _on_download_pressed() -> void:
	var explorer_state :ExplorerState= get_tree().get_first_node_in_group("explorer_state")
	
	var root_folder :FolderResource= explorer_state.root_folder
	root_folder.sub_folders.append(download_folder)
	
	
	
