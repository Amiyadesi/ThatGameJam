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

@onready var file_name: Label = $VBoxContainer/FileName
@onready var folder_icon: TextureRect = $VBoxContainer/FileIcon
@onready var rename_line: LineEdit = $VBoxContainer/FileName/RenameLine

var last_click_time:float
var max_double_click_time:float = 300
var is_drag_hover: bool = false

func _ready() -> void:
	# 使用翻译后的显示名称
	file_name.text = _get_display_name()
	if rename_line:
		rename_line.text_submitted.connect(_on_rename_submit)

func _get_display_name() -> String:
	"""获取显示名称（支持翻译）"""
	if folder_resource and folder_resource.has_method("get_display_name"):
		return folder_resource.get_display_name()
	return folder_name


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		file_name.text = _get_display_name()

func _on_rename_submit(_new_text: String) -> void:
	"""处理重命名提交 - 只更新UI，实际重命名由 folder_container 处理"""
	rename_line.visible = false

func rename() -> void:
	"""进入重命名模式"""
	if rename_line:
		rename_line.visible = true
		rename_line.text = folder_name
		rename_line.grab_focus()
		rename_line.select_all()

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
			# 双击打开文件夹
			folder_open.emit(folder_resource)
			
			# 如果是 Mio 文件夹，触发对话
			if folder_resource and folder_resource.folder_name == "Mio":
				_trigger_mio_folder_dialogue()
			
			last_click_time = 0.0
		else:
			last_click_time = current_time

func _trigger_mio_folder_dialogue() -> void:
	"""触发 mio_folder 对话"""
	var main_screen = get_tree().get_first_node_in_group("main_screen")
	if main_screen and main_screen.has_method("trigger_mio_folder_dialogue"):
		main_screen.trigger_mio_folder_dialogue()

# ============ 拖放支持 ============

func _get_drag_data(_at_position: Vector2) -> Variant:
	"""开始拖动时返回拖动数据"""
	# 创建拖动预览
	var preview = TextureRect.new()
	if folder_icon and folder_icon.texture:
		preview.texture = folder_icon.texture
	preview.custom_minimum_size = Vector2(48, 48)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.modulate = Color(1, 1, 1, 0.7)
	set_drag_preview(preview)
	
	# 返回拖动数据
	return {
		"type": "folder",
		"folder_name": folder_name,
		"folder_resource": folder_resource,
		"source_path": _get_folder_path()
	}

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	"""检查是否可以接受拖放"""
	if not data is Dictionary:
		return false
	
	if not data.has("type") or not data.has("source_path"):
		return false
	
	# 不能拖放到自身
	var my_path = _get_folder_path()
	if data.source_path == my_path:
		return false
	
	# 不能将文件夹拖放到其子文件夹
	if data.type == "folder" and my_path.begins_with(data.source_path + "/"):
		return false
	
	return true

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	"""处理拖放"""
	if not data is Dictionary:
		return
	
	var explorer_state = get_tree().get_first_node_in_group("explorer_state")
	if not explorer_state:
		return
	
	var target_path = _get_folder_path()
	var source_path = data.source_path
	
	if source_path != "" and target_path != "":
		explorer_state.move_item(source_path, target_path)

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_DRAG_BEGIN:
			pass
		NOTIFICATION_DRAG_END:
			if is_drag_hover:
				is_drag_hover = false
				modulate = Color.WHITE

func _get_folder_path() -> String:
	"""获取当前文件夹的完整路径"""
	var explorer_state = get_tree().get_first_node_in_group("explorer_state")
	if explorer_state and folder_resource:
		return explorer_state.get_path_of_item(folder_resource)
	return ""
