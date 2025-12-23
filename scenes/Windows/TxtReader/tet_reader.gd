extends PanelContainer

@onready var text_edit: TextEdit = $ScrollContainer/vb/TextEdit

var current_file_path: String = ""
var explorer_state: ExplorerState

func _ready() -> void:
	explorer_state = get_tree().get_first_node_in_group("explorer_state")

func set_content(file_name: String, file_icon: Texture2D, content: String, file_path: String = ""):
	text_edit.text = content
	current_file_path = file_path
	var window = get_parent() as Window
	if window:
		window.title = file_name
		window.icon = file_icon

func _on_text_edit_text_changed() -> void:
	"""当文本改变时保存"""
	# 可以选择自动保存或手动保存
	pass

func save_content() -> void:
	"""保存文件内容"""
	if current_file_path != "" and explorer_state:
		explorer_state.update_file_content(current_file_path, text_edit.text)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# 窗口关闭时保存
		save_content()
