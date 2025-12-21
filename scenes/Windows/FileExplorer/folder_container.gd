extends ScrollContainer
class_name FolderContainer

signal spawn_container(folder:FolderResource)

const FileScene := preload("uid://cetftgsyjefxx")
const FolderScene := preload("uid://3iuq1ssjsmu3")

@export var current_folder:FolderResource

@onready var h_flow_container: HFlowContainer = $HFlowContainer

func _ready() -> void:
	name = current_folder.folder_name
	load_and_add_folder()

func load_and_add_folder() -> void:
	# 只添加文件夹和文件控件，不递归生成子容器
	for sub_folder_res in current_folder.sub_folders:
		var folder: Folder = FolderScene.instantiate()
		if folder.has_method("load_from_resource"):
			folder.load_from_resource(sub_folder_res)
		h_flow_container.add_child(folder)
		# 监听双击事件，发送信号
		folder.connect("gui_input", Callable(self, "_on_folder_gui_input").bind(folder, sub_folder_res))
		folder.folder_resource = sub_folder_res
	for file_res in current_folder.flies:
		var file: File = FileScene.instantiate()
		if file.has_method("load_from_resource"):
			file.load_from_resource(file_res)
		h_flow_container.add_child(file)

func _on_folder_gui_input(event: InputEvent, folder: Folder, folder_res: FolderResource) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		var current_time = Time.get_ticks_msec()
		if not folder.has_meta("last_click_time"):
			folder.set_meta("last_click_time", 0.0)
		var last_click_time = folder.get_meta("last_click_time")
		if current_time - last_click_time < 300:
			emit_signal("spawn_container", folder_res)
			folder.set_meta("last_click_time", 0.0)
		else:
			folder.set_meta("last_click_time", current_time)
