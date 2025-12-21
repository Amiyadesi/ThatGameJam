extends VBoxContainer

@onready var prev: Button = %Prev
@onready var next: Button = %Next
@onready var screen: Button = %Screen
@onready var relode: Button = %Relode
@onready var search_line: LineEdit = %SearchLine
@onready var main_folder: FolderContainer = %MainFolder

const FileContainerScene := preload("uid://cr6586vv2suxt")

class FolderList:
	var folder:FolderResource
	var next_list:FolderList
	
	func _init(current:FolderResource, next:FolderList) -> void:
		folder = current
		next_list = next
	

var containers:Array[FolderContainer]
var current_folder_list:FolderList

func _ready() -> void:
	containers.clear()
	containers.append(main_folder)
	main_folder.visible = true
	main_folder.connect("spawn_container", Callable(self, "_on_spawn_container"))

func _on_spawn_container(folder_res: FolderResource) -> void:
	# 生成新的FolderContainer并显示
	var container: FolderContainer = FolderContainer.new()
	container.current_folder = folder_res
	container.load_and_add_folder()
	container.visible = true
	add_child(container)
	containers.append(container)
	# 隐藏其他容器
	for c in containers:
		if c != container:
			c.visible = false
	# 监听新容器的spawn_container信号，实现递归
	container.connect("spawn_container", Callable(self, "_on_spawn_container"))
